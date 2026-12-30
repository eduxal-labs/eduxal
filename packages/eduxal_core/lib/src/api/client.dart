// HTTP client for the Eduxal System API (https://api.eduxal.com).
// Ids are 24-char hex strings, times are Unix ms, errors are { error, message },
// paged lists are { items, next }. Bodies are decoded into plain JSON maps (see json.dart).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'read_cache.dart';
import 'tokens.dart';

typedef Json = Map<String, dynamic>;

/// One file part of a multipart/form-data upload.
class FormFile {
  const FormFile(this.field, this.bytes, this.name);
  final String field;
  final Uint8List bytes;
  final String name;
}

class ApiError implements Exception {
  ApiError(this.status, this.code, this.message, {this.data = const {}});
  final int status;
  final String code;
  final String message;

  /// The whole error body, for fields beyond error/message (e.g. `retry` on 429).
  final Map data;
  @override
  String toString() => 'ApiError($status, $code, $message)';
}

/// Human text for an error from any source.
String errorText(Object? e) {
  if (e is String) return e;
  if (e is ApiError) {
    if (e.code == 'sent_back') return 'Reviewers sent this version back. Save a new version with the changes to submit again.';
    if (e.code == 'school_not_opened') return "The school's owner must open the school in the app once first.";
    if (e.code == 'school_unavailable') return "The school can't be reached right now. Try again in a moment.";
    if (e.code == 'channel_exists') return 'That number is already set up for payments.';
    // Removes refused because something still uses the item (System, Dec 26).
    const inUse = {
      'country_in_use': 'Schools or curriculums still use this country.',
      'department_in_use': 'This department still has departments inside, tickets or openings. Move or remove those first.',
      'opening_in_use': 'People have applied to this opening. Close it instead.',
      'plan_in_use': 'Schools are subscribed to this plan. Retire it instead.',
      'not_draft': 'Only a draft can be deleted. Void an issued invoice instead.',
      'has_payments': 'This invoice has payments recorded, so it cannot be deleted.',
      'not_adjustment': 'Only adjustment lines can be removed.',
      'media_in_use': 'A version of the lesson or a question still uses this file.',
      'in_use': 'Schools already use this. Retire it instead.',
      // Exam papers and grading scales (System, Dec 26).
      'code_taken': 'Another paper of this subject already has that code.',
      'weights_over': 'Papers that apply in the same term can add up to 100% at most.',
      'overlap': 'Two grades overlap. Each score can fall in one grade only.',
      'label_taken': 'Another grade in this scale already has that label.',
      'own_scale': 'This subject uses its own scale. Change it there.',
      'invalid_range': 'The lowest score must not be above the highest, and both from 0 to 100.',
    };
    if (inUse[e.code] != null) return inUse[e.code]!;
    if (e.code == 'submitted') return 'The applicant has already handed this trial in, so it stays.';
    if (e.code == 'credentials_rejected') return 'Safaricom rejected these keys. Check the consumer key, secret and passkey.';
    // Joining a recorded voice to a lesson video (System voice route).
    if (e.code == 'not_h264_mp4') return 'This video cannot be given a voice: it must be an MP4 with an H.264 picture.';
    if (e.code == 'bad_clip') {
      final l = e.data['line'];
      return 'One recording could not be used${l is num ? ' (line ${l.toInt() + 1})' : ''}. Record it again.';
    }
    if (e.code == 'mixed_clips') return 'The recordings do not match each other. Record them all again on the same microphone.';
    if (e.code == 'too_large') return 'The voice and video together are too big. Use fewer or shorter lines.';
    if (e.code == 'invalid_content') return 'Not saved: ${e.message}';
    if (e.code == 'last_admin') {
      return 'Not changed: nobody else could manage roles afterwards. Give another active staff member role management first.';
    }
    // The server's 403 text names internal resources ("may not view on jobs"): say it plainly.
    if (e.status == 403 && e.message.startsWith('you may not ')) return 'Your roles do not allow this. Ask an Admin if you need it.';
    final m = e.message.isNotEmpty ? e.message : e.code.replaceAll('_', ' ');
    return m.isEmpty ? 'Something went wrong. Try again.' : m[0].toUpperCase() + m.substring(1);
  }
  if (e is ApiError && e.code == 'offline') return 'You are offline. Connect to the internet to do this.';
  if (e is http.ClientException || e is TimeoutException) {
    return 'Could not reach Eduxal. Check your connection and try again.';
  }
  return 'Something went wrong. Try again.';
}

class ApiClient {
  ApiClient({required this.base, required this.tokens, http.Client? client}) : _http = client ?? http.Client();

  final String base;
  final TokenStore tokens;
  final http.Client _http;
  Future<bool>? _refreshing;

  /// What pages read, kept so they open at once and offline (null = every read goes to the server).
  ReadCache? cache;

  /// False after the network failed, true after any answer. Writes are refused while false, never queued.
  final online = ValueNotifier<bool>(true);

  /// Told after every successful write (method, path), so the app can mark what it changed as stale.
  void Function(String method, String path)? onWrote;
  final _inflight = <String, Future<Json>>{};

  /// Asks the server for nothing but a yes: finds out whether the network is back.
  Future<bool> probe() async {
    try {
      await _send('GET', '/');
      return true;
    } catch (_) {
      return false;
    }
  }

  Uri uri(String path, [Map<String, Object?>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v != '') q[k] = '$v';
    });
    return Uri.parse('$base$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<http.Response> _send(String method, String path, {Map<String, Object?>? query, Object? body, Uint8List? raw, String? rawType, String? bearer, Map<String, String>? fields, List<FormFile>? form}) {
    final http.BaseRequest req;
    if (form != null) {
      // Files are read once by a request, so a retry builds a new one; the content type is multipart's own.
      req = http.MultipartRequest(method, uri(path, query))
        ..fields.addAll(fields ?? const {})
        ..files.addAll([for (final f in form) http.MultipartFile.fromBytes(f.field, f.bytes, filename: f.name)]);
    } else {
      final r = http.Request(method, uri(path, query));
      if (raw != null) {
        r.bodyBytes = raw;
        r.headers['content-type'] = rawType ?? 'application/octet-stream';
      } else if (body != null) {
        r.body = jsonEncode(body);
        r.headers['content-type'] = 'application/json';
      }
      req = r;
    }
    if (bearer != null) req.headers['authorization'] = 'Bearer $bearer';
    return _http.send(req).then(http.Response.fromStream).timeout(Duration(seconds: form != null ? 300 : 45)).then((r) {
      if (!online.value) online.value = true;
      return r;
    }, onError: (Object e) {
      if (online.value && e is! ApiError) online.value = false;
      throw e;
    });
  }

  T _parse<T>(http.Response res) {
    if (res.statusCode == 204 || res.body.isEmpty && res.statusCode < 300) return null as T;
    Object? data;
    try {
      data = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      data = null;
    }
    if (res.statusCode >= 400) {
      final e = data is Map ? data : const {};
      throw ApiError(res.statusCode, (e['error'] as String?) ?? 'http_${res.statusCode}', (e['message'] as String?) ?? res.reasonPhrase ?? '', data: e);
    }
    return data as T;
  }

  /// One refresh at a time: POST /auth/refresh with the refresh token as the bearer. Rotates both tokens.
  Future<bool> refresh() {
    final pending = _refreshing;
    if (pending != null) return pending;
    final current = tokens.value;
    if (current == null) return Future.value(false);
    final f = () async {
      try {
        final res = await _send('POST', '/auth/refresh', bearer: current.refresh);
        if (res.statusCode >= 400) {
          if (res.statusCode == 401 || res.statusCode == 403) await tokens.set(null);
          return false;
        }
        await tokens.set(Tokens.fromJson(jsonDecode(res.body) as Json));
        return true;
      } catch (_) {
        return false;
      } finally {
        _refreshing = null;
      }
    }();
    _refreshing = f;
    return f;
  }

  /// Sends a request; with auth, refreshes once on 401 and retries.
  Future<T> request<T>(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    Uint8List? raw,
    String? rawType,
    String? bearer,
    bool auth = true,
    Map<String, String>? fields,
    List<FormFile>? form,
  }) async {
    if (!auth || bearer != null) {
      return _parse<T>(await _send(method, path, query: query, body: body, raw: raw, rawType: rawType, fields: fields, form: form, bearer: bearer));
    }
    var t = tokens.value;
    if (t == null) throw ApiError(401, 'missing_token', 'sign in first');
    final write = method != 'GET' && method != 'HEAD';
    if (write && cache != null && !online.value) throw ApiError(0, 'offline', 'You are offline');
    if (t.expires > 0 && t.expires - DateTime.now().millisecondsSinceEpoch < 30000 && await refresh()) t = tokens.value!;
    var res = await _send(method, path, query: query, body: body, raw: raw, rawType: rawType, fields: fields, form: form, bearer: t.access);
    if (res.statusCode == 401 && await refresh()) {
      res = await _send(method, path, query: query, body: body, raw: raw, rawType: rawType, fields: fields, form: form, bearer: tokens.value!.access);
    }
    final out = _parse<T>(res);
    if (write) onWrote?.call(method, path);
    return out;
  }

  /// Raw bytes of an authenticated GET (photos, CVs). Throws ApiError on failure.
  Future<Uint8List> bytes(String path) async {
    final c = cache;
    final saved = c != null && c.saveContent && c.isContent(path) ? c.row(path) : null;
    if (saved?.data != null && !saved!.stale) return saved.data!;
    try {
      final b = await _bytes(path);
      if (c != null && c.saveContent && c.isContent(path)) c.put(path, data: b);
      return b;
    } catch (e) {
      if (saved?.data != null && (e is! ApiError)) return saved!.data!;
      rethrow;
    }
  }

  Future<Uint8List> _bytes(String path) async {
    var t = tokens.value;
    if (t == null) throw ApiError(401, 'missing_token', 'sign in first');
    var res = await _send('GET', path, bearer: t.access);
    if (res.statusCode == 401 && await refresh()) res = await _send('GET', path, bearer: tokens.value!.access);
    if (res.statusCode >= 400) _parse<Object?>(res);
    return res.bodyBytes;
  }

  Future<Json> get(String path, [Map<String, Object?>? query]) {
    final c = cache;
    if (c == null || !c.wants(path)) return _get(path, query);
    final key = ReadCache.keyFor(path, query);
    final row = c.row(key);
    c.shown.add(key);
    if (row != null && row.body != null && c.fresh(row)) return Future.value(c.json(row));
    // Known to be offline: what was saved opens at once instead of waiting for a timeout.
    if (row != null && row.body != null && !online.value) return Future.value(c.json(row));
    // One request at a time per page of answers, however many widgets ask.
    final epoch = c.epoch;
    return _inflight['$epoch|$key'] ??= () async {
      try {
        final r = await _get(path, query);
        // Not after a wipe (sign-out, another account): that answer belongs to someone else.
        if (c.epoch == epoch) c.put(key, body: jsonEncode(r));
        return r;
      } catch (e) {
        // Offline: what was saved is better than an error. A refusal (403, 404) drops what was saved.
        if (e is ApiError) {
          if (e.status == 403 || e.status == 404 || e.status == 401) c.remove(key);
          rethrow;
        }
        if (row?.body != null) return c.json(row!)!;
        rethrow;
      } finally {
        _inflight.remove('$epoch|$key');
      }
    }();
  }

  Future<Json> _get(String path, Map<String, Object?>? query) async => (await request<Json?>('GET', path, query: query)) ?? {};
  Future<Json> post(String path, [Object? body]) async => (await request<Json?>('POST', path, body: body ?? const {})) ?? {};
  Future<Json> patch(String path, Object body) async => (await request<Json?>('PATCH', path, body: body)) ?? {};
  Future<Json> put(String path, [Object? body]) async => (await request<Json?>('PUT', path, body: body ?? const {})) ?? {};
  Future<Json> delete(String path, [Map<String, Object?>? query]) async => (await request<Json?>('DELETE', path, query: query)) ?? {};

  /// GET of a list answer `{ items }`.
  Future<List<Json>> items(String path, [Map<String, Object?>? query]) async => listOf((await get(path, query))['items']);
}

/// A JSON list as maps.
List<Json> listOf(Object? v) => v is List ? v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList() : <Json>[];

/// For debug prints without leaking tokens.
void apiLog(String s) {
  if (kDebugMode) debugPrint(s);
}

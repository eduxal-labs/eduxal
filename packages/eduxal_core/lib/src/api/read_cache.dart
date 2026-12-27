// A cache of what pages read (GET answers), so pages open at once, offline too, and update quietly.
// It keeps no tokens and no lessons by default: only paths `shouldKeep` accepts. Rows live in memory and, when a
// `ReadBacking` is given, on disk (one file per user and server; see apps/staff). A change signal marks rows
// stale (`stale`); a stale row is fetched again on the next read, a fresh one costs no request at all.

import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'client.dart' show Json;

class CacheRow {
  CacheRow(this.key, this.at, {this.body, this.data, this.stale = false, this.content = false});
  final String key;

  /// Unix ms when it was fetched.
  int at;

  /// A JSON answer (as text) or raw bytes (saved lesson media).
  String? body;
  Uint8List? data;
  bool stale;

  /// Lesson, question or media content kept by "Save lessons offline" (counted in `contentBytes`).
  final bool content;
  int get size => (body?.length ?? 0) + (data?.length ?? 0) + key.length;
}

/// Where rows are kept on disk. All calls are quick and synchronous on the device (SQLite).
abstract class ReadBacking {
  List<CacheRow> loadAll();
  void put(CacheRow row);
  void setStale(Iterable<String> keys, bool stale);
  void remove(Iterable<String> keys);
  void clear({bool contentOnly = false});
}

class ReadCache extends ChangeNotifier {
  ReadCache({ReadBacking? backing, this.maxBytes = 40 << 20, this.contentLimit = 300 << 20}) {
    if (backing != null) attach(backing);
  }

  ReadBacking? backing;

  /// Starts keeping rows on disk through `b`, first taking what it already holds.
  void attach(ReadBacking b) {
    backing = b;
    for (final r in b.loadAll()) {
      _rows[r.key] = r;
    }
  }
  final int maxBytes;

  /// Most bytes of saved lesson content.
  int contentLimit;
  final _rows = <String, CacheRow>{};

  /// Rows are fresh while younger than this: long while the change signal is connected (it marks changes), short
  /// when it is not, so the app still works with no signal at all.
  Duration ttl = const Duration(seconds: 60);

  /// Counts of rows touched since the page changed: which keys the visible page is showing.
  final shown = <String>{};

  /// Bumps when stale rows are marked, so the visible page can load again.
  int generation = 0;

  /// Counts wipes: an answer that arrives after one (an earlier account's request) is never stored.
  int epoch = 0;

  /// Accepts a path for the default store. Set by the app; lessons and files are never accepted here.
  bool Function(String path) shouldKeep = (_) => true;

  /// Accepts content paths (lessons, questions, media); used only when `saveContent` is on.
  bool Function(String path) isContent = (_) => false;
  bool saveContent = false;

  static String keyFor(String path, [Map<String, Object?>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v != '') q[k] = '$v';
    });
    if (q.isEmpty) return path;
    final keys = q.keys.toList()..sort();
    return '$path?${keys.map((k) => '$k=${Uri.encodeQueryComponent(q[k]!)}').join('&')}';
  }

  String pathOf(String key) => key.contains('?') ? key.substring(0, key.indexOf('?')) : key;

  bool wants(String path) => shouldKeep(path) || (saveContent && isContent(path));

  CacheRow? row(String key) => _rows[key];
  int get count => _rows.length;
  Iterable<String> get keys => _rows.keys;

  bool fresh(CacheRow r) => !r.stale && DateTime.now().millisecondsSinceEpoch - r.at < ttl.inMilliseconds;

  Json? json(CacheRow r) => r.body == null ? null : (jsonDecode(r.body!) as Map).cast<String, dynamic>();

  void put(String key, {String? body, Uint8List? data}) {
    final content = isContent(pathOf(key));
    if (content && !saveContent) return;
    final r = CacheRow(key, DateTime.now().millisecondsSinceEpoch, body: body, data: data, content: content);
    _rows[key] = r;
    backing?.put(r);
    _trim();
  }

  void _trim() {
    var plain = 0, kept = 0;
    for (final r in _rows.values) {
      if (r.content) {
        kept += r.size;
      } else {
        plain += r.size;
      }
    }
    if (plain <= maxBytes && kept <= contentLimit) return;
    final old = _rows.values.toList()..sort((a, b) => a.at.compareTo(b.at));
    final drop = <String>[];
    for (final r in old) {
      if (!r.content && plain > maxBytes) {
        plain -= r.size;
        drop.add(r.key);
      } else if (r.content && kept > contentLimit) {
        kept -= r.size;
        drop.add(r.key);
      }
    }
    for (final k in drop) {
      _rows.remove(k);
    }
    backing?.remove(drop);
  }

  void remove(String key) {
    if (_rows.remove(key) != null) backing?.remove([key]);
  }

  /// Marks rows stale: `test` decides per key. Pages showing one of them are told through `generation`.
  int markStale(bool Function(String key, String path) test, {bool quiet = false}) {
    final hit = <String>[];
    for (final r in _rows.values) {
      if (!r.stale && !r.content && test(r.key, pathOf(r.key))) hit.add(r.key);
    }
    // Saved content is marked too, so it is fetched again when opened online.
    for (final r in _rows.values) {
      if (!r.stale && r.content && test(r.key, pathOf(r.key))) hit.add(r.key);
    }
    for (final k in hit) {
      _rows[k]!.stale = true;
    }
    if (hit.isNotEmpty) backing?.setStale(hit, true);
    if (!quiet && hit.any(shown.contains)) {
      generation++;
      notifyListeners();
    }
    return hit.length;
  }

  void markAllStale() => markStale((_, _) => true);

  /// Unix ms of the last answer kept (for the "updated" sign).
  int get lastAt => _rows.values.fold(0, (a, r) => r.at > a ? r.at : a);

  /// Everything gone: sign-out, a new account, access that changed.
  void wipe() {
    _rows.clear();
    shown.clear();
    backing?.clear();
    epoch++;
    generation++;
    notifyListeners();
  }

  /// Saved lessons gone; the rest stays.
  void clearContent() {
    final drop = _rows.values.where((r) => r.content).map((r) => r.key).toList();
    for (final k in drop) {
      _rows.remove(k);
    }
    backing?.clear(contentOnly: true);
    notifyListeners();
  }

  int get contentBytes => _rows.values.where((r) => r.content).fold(0, (a, r) => a + r.size);

  /// Detaches from disk (the file is deleted by the owner of the backing).
  void detach() => backing = null;
}

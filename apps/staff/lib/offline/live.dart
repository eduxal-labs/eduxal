// The change signal client. One WebSocket to System says WHAT changed (type, id, action); this marks the matching
// saved answers stale, and the page showing them loads again - only those answers, through the normal
// permission-checked API. No polling while connected. Without a socket it asks `/system/signals/poll` slowly, backing
// off while nothing changes; without that route (an older server) answers simply expire after a minute.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'rules.dart';
import 'store.dart';

/// A connection to the signal socket; tests give their own.
abstract class SignalLink {
  Stream<String> get messages;
  void send(String s);
  Future<void> close();
}

class _WsLink implements SignalLink {
  _WsLink(this.ch);
  final WebSocketChannel ch;
  @override
  Stream<String> get messages => ch.stream.where((e) => e is String).cast<String>();
  @override
  void send(String s) => ch.sink.add(s);
  @override
  Future<void> close() async => ch.sink.close();
}

Future<SignalLink> dialWebSocket(Uri uri) async {
  final ch = WebSocketChannel.connect(uri);
  await ch.ready.timeout(const Duration(seconds: 15));
  return _WsLink(ch);
}

enum LiveMode { off, socket, polling }

class Live {
  Live(this.client, this.cache, {Future<SignalLink> Function(Uri)? dial, this.onAccess, this.persistSeq = true, this.pollStart = const Duration(seconds: 60)})
    : _dial = dial ?? dialWebSocket;

  final ApiClient client;
  final ReadCache cache;
  final Future<SignalLink> Function(Uri) _dial;

  /// Called when roles, permissions or staff status changed: the saved answers are already gone.
  final Future<void> Function()? onAccess;
  final bool persistSeq;
  final Duration pollStart;

  LiveMode mode = LiveMode.off;
  int? seq;
  SignalLink? _link;
  Timer? _timer, _ping;
  int _failures = 0;
  bool _running = false;
  int _generation = 0;
  Duration _poll = const Duration(seconds: 60);
  DateTime _heard = DateTime.now();

  bool get running => _running;

  Future<void> start() async {
    if (_running) return;
    _running = true;
    _failures = 0;
    seq = persistSeq ? ConsoleStore.seq : null;
    unawaited(_connect(++_generation));
  }

  Future<void> stop() async {
    _running = false;
    _generation++;
    _timer?.cancel();
    _ping?.cancel();
    final l = _link;
    _link = null;
    mode = LiveMode.off;
    cache.ttl = const Duration(seconds: 60);
    seq = null;
    try {
      await l?.close();
    } catch (_) {}
  }

  Uri _wsUri(String path, String ticket) {
    final base = Uri.parse(client.base);
    return Uri(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: path,
      queryParameters: {'ticket': ticket, if (seq != null) 'since': '$seq'},
    );
  }

  Future<void> _connect(int gen) async {
    if (!_running || gen != _generation) return;
    try {
      // Offline writes are refused, and the ticket is one: find out first whether the network is back.
      if (!client.online.value && !await client.probe()) return _failed(gen);
      final t = await client.post('/system/signals/ticket');
      if (!_running || gen != _generation) return;
      final link = await _dial(_wsUri(t['path'] as String? ?? '/signals/ws', t['ticket'] as String));
      if (!_running || gen != _generation) {
        unawaited(link.close());
        return;
      }
      _link = link;
      _failures = 0;
      _heard = DateTime.now();
      mode = LiveMode.socket;
      cache.ttl = const Duration(hours: 12);
      _timer?.cancel();
      link.messages.listen(
        (m) => _onMessage(m, gen),
        onDone: () => _lost(gen),
        onError: (_) => _lost(gen),
        cancelOnError: true,
      );
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 50), (_) {
        if (DateTime.now().difference(_heard) > const Duration(seconds: 160)) return _lost(gen);
        try {
          link.send('ping');
        } catch (_) {
          _lost(gen);
        }
      });
    } on ApiError catch (e) {
      // No such route (an older server) or not available: slow polling, or nothing.
      if (e.status == 401 || e.status == 403) return stop();
      _failed(gen, socketPossible: e.status != 404 && e.status != 503);
    } catch (_) {
      _failed(gen);
    }
  }

  void _lost(int gen) {
    if (gen != _generation || !_running) return;
    _ping?.cancel();
    _link = null;
    mode = LiveMode.off;
    cache.ttl = const Duration(seconds: 60);
    _failed(gen);
  }

  void _failed(int gen, {bool socketPossible = true}) {
    if (!_running || gen != _generation) return;
    _failures++;
    // After a few failures, or when there is no socket route at all, fall back to slow polling.
    if (!socketPossible || _failures >= 3) {
      _startPolling(gen);
      return;
    }
    final wait = Duration(seconds: min(30, 2 << _failures) + Random().nextInt(3));
    _timer?.cancel();
    _timer = Timer(wait, () => _connect(gen));
  }

  void _startPolling(int gen) {
    if (!_running || gen != _generation) return;
    mode = LiveMode.polling;
    _poll = pollStart;
    cache.ttl = const Duration(minutes: 10);
    _schedulePoll(gen);
  }

  void _schedulePoll(int gen) {
    _timer?.cancel();
    _timer = Timer(_poll, () => _pollOnce(gen));
  }

  Future<void> _pollOnce(int gen) async {
    if (!_running || gen != _generation) return;
    try {
      final r = await client.get('/system/signals/poll', {'since': seq ?? -1});
      if (r['stale'] == true) {
        cache.markAllStale();
      } else if ((r['events'] as List?)?.isNotEmpty ?? false) {
        apply(listOf(r['events']));
        _poll = pollStart;
      } else {
        // Nothing changed: ask less often, up to every ten minutes.
        _poll = Duration(seconds: min(600, _poll.inSeconds * 2));
      }
      _setSeq((r['seq'] as num?)?.toInt());
      // The socket may work again; try it once the slow poll has a quiet moment.
      if (_failures >= 3 && _poll.inSeconds >= 240) {
        _failures = 0;
        unawaited(_connect(gen));
        return;
      }
    } on ApiError catch (e) {
      if (e.status == 401 || e.status == 403) return stop();
      if (e.status == 404 || e.status == 503) {
        // No signal on this server: answers expire after a minute.
        mode = LiveMode.off;
        cache.ttl = const Duration(seconds: 60);
        _poll = const Duration(minutes: 10);
      }
    } catch (_) {
      _poll = Duration(seconds: min(600, _poll.inSeconds * 2));
    }
    _schedulePoll(gen);
  }

  void _setSeq(int? n) {
    if (n == null) return;
    seq = n;
    if (persistSeq) ConsoleStore.setSeq(n);
  }

  void _onMessage(String raw, int gen) {
    if (gen != _generation) return;
    _heard = DateTime.now();
    Object? m;
    try {
      m = jsonDecode(raw);
    } catch (_) {
      return; // "pong"
    }
    if (m is! Map) return;
    switch (m['t']) {
      case 'hello':
        if (m['stale'] == true) cache.markAllStale();
        apply(listOf(m['events']));
        _setSeq((m['seq'] as num?)?.toInt());
      case 'change':
        apply(listOf(m['events']));
        _setSeq((m['seq'] as num?)?.toInt());
    }
  }

  /// Marks what the events name as stale. A change of access wipes everything saved: it may no longer be allowed.
  void apply(List<Json> events) {
    var access = false;
    final hits = <(String, String)>[];
    for (final e in events) {
      final ty = e['ty'] as String? ?? '', id = e['id'] as String? ?? '';
      if (ty == 'access') {
        access = true;
      } else {
        hits.add((ty, id));
      }
    }
    if (access) {
      cache.wipe();
      onAccess?.call();
      // The socket was opened under the old roles; the server stops sending on it. Open a new one.
      _reopen();
      return;
    }
    if (hits.isEmpty) return;
    cache.markStale((key, path) => hits.any((h) => touches(h.$1, h.$2, path)));
  }

  void _reopen() {
    final l = _link;
    _link = null;
    _ping?.cancel();
    try {
      l?.close();
    } catch (_) {}
    if (!_running) return;
    final gen = ++_generation;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), () => _connect(gen));
  }

  /// The device is back online or the app came to the front: look again now.
  void nudge() {
    if (!_running) return;
    if (mode == LiveMode.socket) return;
    _failures = 0;
    unawaited(_connect(++_generation));
  }
}

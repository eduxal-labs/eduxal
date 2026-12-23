// The live classroom on this device (services school/docs/protocol.md, "The classroom"): one
// WebSocket to the lesson's room, one connection that sends (microphone, camera, screen) and one that
// receives what the others send. After a lost line it comes back by itself and starts both again.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../env.dart';

class Person {
  Person(this.id, this.name, this.role, {this.hand = false, this.speak = false, this.sends = const {}});
  factory Person.of(Map<String, dynamic> j) =>
      Person(j['id'] as String, (j['name'] as String?) ?? '', j['role'] as String, hand: j['hand'] == true, speak: j['speak'] == true, sends: {for (final s in j['sends'] as List) s as String});
  final String id;
  final String name;
  final String role;
  final bool hand;
  final bool speak;

  /// What they send now: mic, camera, screen.
  final Set<String> sends;
  bool get teacher => role == 'teacher';
  bool get student => role == 'student';
}

class ChatLine {
  ChatLine(this.id, this.name, this.text, this.at);
  factory ChatLine.of(Map<String, dynamic> j) => ChatLine(j['id'] as String, (j['name'] as String?) ?? '', j['text'] as String, j['at'] as int);
  final String id;
  final String name;
  final String text;
  final int at;
}

/// Why someone is not (or no longer) in the room: ended, removed, elsewhere, or what the door said
/// (too_early, no_teacher, lesson_over, room_full, unpaid, not_found).
class Refusal implements Exception {
  Refusal(this.why);
  final String why;
  @override
  String toString() => why;
}

enum RoomState { joining, inside, lost, out }

/// A picture on the screen: someone's camera or shared screen (or my own).
class Picture {
  Picture(this.person, this.name, this.renderer);
  final String person;
  final String name;
  final RTCVideoRenderer renderer;
}

class _Received {
  _Received(this.person, this.name, this.mid);
  final String person;
  final String name;
  final String mid;
  Picture? picture;
}

class _Sent {
  _Sent(this.stream, this.track, this.transceiver, this.picture);
  final MediaStream stream;
  final MediaStreamTrack track;
  RTCRtpTransceiver? transceiver;
  final Picture? picture;
}

class Classroom extends ChangeNotifier {
  Classroom({required this.url, required this.token});

  /// The room's address, and how to get a token that still works.
  final Uri url;
  final Future<String> Function() token;

  static Uri address(String school, String meeting, [String? student]) => Uri.parse('$syncBase/schools/$school/live/$meeting${student == null ? '' : '?student=$student'}');

  RoomState state = RoomState.joining;
  String? why;
  String you = '';
  String role = 'student';
  bool live = false;

  /// What the teacher sends in this lesson is kept to watch again.
  bool record = false;
  bool chat = true;
  final people = <String, Person>{};
  final lines = <ChatLine>[];

  Person? get me => people[you];
  Person? get teacher => people.values.where((p) => p.teacher).firstOrNull;
  bool get teaching => role == 'teacher';

  /// May send sound: the teacher, and a student the teacher lets speak.
  bool get maySpeak => me?.speak ?? false;
  bool sending(String name) => _sent.containsKey(name);

  /// What the others show, and my own camera or screen.
  List<Picture> get pictures => [for (final s in _sent.values) ?s.picture, for (final r in _received.values) ?r.picture];
  Picture? picture(String name) => pictures.where((p) => p.name == name).firstOrNull;

  WebSocket? _ws;
  Timer? _ping, _retry, _repull;
  int _tries = 0, _n = 0, _heard = 0;
  bool _over = false;
  List<Map<String, dynamic>> _ice = const [];
  final _asked = <int, Completer<Map<String, dynamic>>>{};

  RTCPeerConnection? _up, _down;
  final _sent = <String, _Sent>{};
  final _received = <String, _Received>{}; // person/name
  final _tracks = <String, RTCTrackEvent>{}; // mid -> what came on it
  Future<void> _sendQueue = Future.value(), _receiveQueue = Future.value();

  void _changed() {
    if (!_over || state == RoomState.out) notifyListeners();
  }

  // ---------- the line ----------

  Future<void> join() async {
    if (_over) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final key = base64.encode([for (var i = 0; i < 16; i++) Random.secure().nextInt(256)]);
      final req = await client.openUrl('GET', url.replace(scheme: url.scheme == 'wss' ? 'https' : 'http'));
      req.headers
        ..set('authorization', 'Bearer ${await token()}')
        ..set('connection', 'Upgrade')
        ..set('upgrade', 'websocket')
        ..set('sec-websocket-version', '13')
        ..set('sec-websocket-key', key);
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 101) {
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode == 404 || res.statusCode == 409) {
          final j = jsonDecode(body);
          return _leave((j is Map ? j['error'] as String? : null) ?? 'not_found');
        }
        throw HttpException('HTTP ${res.statusCode}');
      }
      final ws = WebSocket.fromUpgradedSocket(await res.detachSocket(), serverSide: false);
      if (_over) {
        await ws.close();
        return;
      }
      _ws = ws;
      _heard = DateTime.now().millisecondsSinceEpoch;
      ws.listen((m) => _hear(ws, m), onDone: () => _lost(ws), onError: (_) => _lost(ws));
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 15), (_) {
        if (DateTime.now().millisecondsSinceEpoch - _heard > 40000) return _lost(ws);
        ws.add('ping');
      });
    } catch (_) {
      _again();
    } finally {
      client.close();
    }
  }

  void _lost(WebSocket ws) {
    if (_ws != ws) return;
    _ws = null;
    _ping?.cancel();
    unawaited(ws.close().catchError((_) {}));
    for (final c in _asked.values) {
      c.completeError(Refusal('lost'));
    }
    _asked.clear();
    _again();
  }

  /// As when the network drops.
  @visibleForTesting
  void cut() => _lost(_ws!);

  void _again() {
    if (_over) return;
    state = RoomState.lost;
    _changed();
    _retry?.cancel();
    _retry = Timer(Duration(seconds: min(15, 1 << min(4, _tries++))), join);
  }

  Future<Map<String, dynamic>> ask(Map<String, dynamic> m) {
    final ws = _ws;
    if (ws == null) return Future.error(Refusal('lost'));
    final id = ++_n, c = _asked[id] = Completer<Map<String, dynamic>>();
    ws.add(jsonEncode({'id': id, ...m}));
    return c.future.timeout(const Duration(seconds: 20), onTimeout: () {
      _asked.remove(id);
      throw Refusal('lost');
    });
  }

  void _hear(WebSocket ws, Object? raw) {
    if (_ws != ws || raw is! String) return;
    _heard = DateTime.now().millisecondsSinceEpoch;
    if (raw != 'pong') hear(jsonDecode(raw) as Map<String, dynamic>);
  }

  /// One message from the room.
  @visibleForTesting
  void hear(Map<String, dynamic> m) {
    if (m['id'] case final int id) {
      final c = _asked.remove(id);
      m['ok'] == true ? c?.complete(m) : c?.completeError(Refusal((m['error'] as String?) ?? 'failed'));
      return;
    }
    switch (m['what']) {
      case 'welcome':
        _tries = 0;
        state = RoomState.inside;
        you = m['you'] as String;
        role = m['role'] as String;
        live = m['live'] == true;
        record = m['record'] == true;
        chat = m['chat'] != false;
        _ice = [for (final i in m['ice'] as List) Map<String, dynamic>.from(i as Map)];
        people
          ..clear()
          ..addAll({for (final p in m['people'] as List) (p as Map)['id'] as String: Person.of(Map<String, dynamic>.from(p))});
        lines
          ..clear()
          ..addAll([for (final l in m['lines'] as List) ChatLine.of(Map<String, dynamic>.from(l as Map))]);
        // a new place in the room: what was sent and received before is gone, start both again
        _receive(fresh: true);
        if (!maySpeak && _sent.containsKey('mic')) _stopLocal('mic');
        if (_sent.isNotEmpty) _resend();
      case 'person':
        final p = Person.of(Map<String, dynamic>.from(m['person'] as Map));
        people[p.id] = p;
        // the teacher took the word back
        if (p.id == you && !p.speak && _sent.containsKey('mic')) _stopLocal('mic');
        _receive();
      case 'left':
        people.remove(m['id']);
        _receive();
      case 'live':
        live = m['live'] == true;
        record = m['record'] == true;
      case 'line':
        lines.add(ChatLine.of(Map<String, dynamic>.from(m['line'] as Map)));
      case 'chat':
        chat = m['on'] == true;
      case 'bye':
        return _leave(m['why'] as String);
    }
    _changed();
  }

  void _leave(String reason) {
    if (_over) return;
    why = reason;
    state = RoomState.out;
    _over = true;
    _changed();
    unawaited(_clear());
  }

  // ---------- receiving ----------

  void _receive({bool fresh = false}) {
    _repull?.cancel();
    _receiveQueue = _receiveQueue.then((_) => _pull(fresh)).catchError((Object e) {
      debugPrint('classroom: receiving failed: $e');
      if (!_over && state == RoomState.inside) _repull = Timer(const Duration(seconds: 2), () => _receive(fresh: true));
    });
  }

  Future<void> _pull(bool fresh) async {
    if (_over || state != RoomState.inside) return;
    var again = fresh || _down == null;
    if (fresh) await _dropDown();
    // stopped or gone
    final gone = [for (final e in _received.entries) if (!(people[e.value.person]?.sends.contains(e.value.name) ?? false)) e.key];
    if (gone.isNotEmpty) {
      final mids = <String>[];
      for (final k in gone) {
        final r = _received.remove(k)!;
        mids.add(r.mid);
        _tracks.remove(r.mid);
        await _close(r.picture);
      }
      _changed();
      if (_down != null) unawaited(ask({'do': 'drop', 'mids': mids}).then((_) {}, onError: (_) {}));
    }
    final want = [
      for (final p in people.values)
        if (p.id != you)
          for (final name in p.sends)
            if (!_received.containsKey('${p.id}/$name')) (p.id, name),
    ];
    if (want.isEmpty) return;
    if (_down == null) {
      final pc = _down = await createPeerConnection(_config);
      pc.onTrack = (e) => unawaited(_arrived(pc, e));
      pc.onConnectionState = (s) {
        if (s == RTCPeerConnectionState.RTCPeerConnectionStateFailed && pc == _down) _receive(fresh: true);
      };
      again = true;
    }
    final pc = _down!;
    final Map<String, dynamic> out;
    try {
      out = await ask({'do': 'pull', 'tracks': [for (final (person, name) in want.take(20)) {'person': person, 'name': name}], if (again) 'fresh': true});
    } on Refusal catch (e) {
      // they stopped just now: the room says so next, and that pulls again
      if (e.why == 'not_sending' || e.why == 'lost') return;
      rethrow;
    }
    for (final t in out['tracks'] as List) {
      final mid = (t as Map)['mid'] as String?;
      if (mid == null) continue;
      _received['${t['person']}/${t['name']}'] = _Received(t['person'] as String, t['name'] as String, mid);
    }
    if (out['sdp'] case final String sdp) {
      await pc.setRemoteDescription(RTCSessionDescription(sdp, 'offer'));
      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      await ask({'do': 'answer', 'sdp': answer.sdp});
    }
    for (final e in [..._tracks.values]) {
      await _show(e);
    }
    if (want.length > 20) _receive();
  }

  Future<void> _arrived(RTCPeerConnection pc, RTCTrackEvent e) async {
    final mid = e.transceiver?.mid;
    if (pc != _down || mid == null) return;
    _tracks[mid] = e;
    await _show(e);
  }

  /// Puts a picture on the screen; sound plays by itself.
  Future<void> _show(RTCTrackEvent e) async {
    final mid = e.transceiver!.mid;
    final r = _received.values.where((r) => r.mid == mid).firstOrNull;
    if (r == null || r.picture != null || e.track.kind != 'video') return;
    final p = r.picture = Picture(r.person, r.name, RTCVideoRenderer());
    await p.renderer.initialize();
    MediaStream stream;
    if (e.streams.isNotEmpty) {
      stream = e.streams.first;
    } else {
      stream = await createLocalMediaStream('picture-${r.person}-$mid');
      await stream.addTrack(e.track);
    }
    await p.renderer.setSrcObject(stream: stream, trackId: e.track.id);
    _changed();
  }

  Future<void> _dropDown() async {
    final pc = _down, old = [..._received.values];
    _down = null;
    _received.clear();
    _tracks.clear();
    for (final r in old) {
      await _close(r.picture);
    }
    await pc?.close();
    await pc?.dispose();
  }

  // ---------- sending ----------

  Map<String, dynamic> get _config => {'iceServers': _ice, 'bundlePolicy': 'max-bundle', 'sdpSemantics': 'unified-plan'};

  static const _bitrate = {'camera': 600000, 'screen': 1500000};

  Future<T> _queued<T>(Future<T> Function() run) {
    final next = _sendQueue.then((_) => run());
    _sendQueue = next.then((_) {}, onError: (_) {});
    return next;
  }

  /// Starts sending my microphone, camera or screen. Throws when the device refuses it.
  /// `source`: the screen or window to share, on computers.
  Future<void> start(String name, {String? source}) => _queued(() async {
    if (_sent.containsKey(name) || _over) return;
    final stream = switch (name) {
      'mic' => await navigator.mediaDevices.getUserMedia({'audio': {'echoCancellation': true, 'noiseSuppression': true, 'autoGainControl': true}, 'video': false}),
      'camera' => await navigator.mediaDevices.getUserMedia({
        'audio': false,
        'video': {'facingMode': 'user', 'width': 640, 'height': 360, 'frameRate': 24, 'mandatory': {'minWidth': '640', 'minHeight': '360', 'minFrameRate': '15'}},
      }),
      _ => await navigator.mediaDevices.getDisplayMedia({
        'audio': false,
        'video': source == null ? true : {'deviceId': {'exact': source}, 'mandatory': {'frameRate': 12.0}},
      }),
    };
    final track = stream.getTracks().first;
    Picture? picture;
    if (name != 'mic') {
      picture = Picture(you, name, RTCVideoRenderer());
      await picture.renderer.initialize();
      await picture.renderer.setSrcObject(stream: stream, trackId: track.id);
      // the window that was shared is closed, or sharing was stopped from the system's own bar
      track.onEnded = () => unawaited(stop(name));
    }
    _sent[name] = _Sent(stream, track, null, picture);
    _changed();
    if (state != RoomState.inside) return; // sent once the line is back
    try {
      await _publish([name]);
    } on Refusal catch (e) {
      if (e.why == 'lost') return;
      await _stopLocal(name);
      rethrow;
    } catch (_) {
      await _stopLocal(name);
      rethrow;
    }
  });

  Future<void> stop(String name) => _queued(() async {
    if (!_sent.containsKey(name)) return;
    await _stopLocal(name);
    try {
      await ask({'do': 'unpublish', 'names': [name]});
    } on Refusal {
      // the room forgets it with the line
    }
  });

  Future<void> _stopLocal(String name) async {
    final s = _sent.remove(name);
    if (s == null) return;
    _changed();
    try {
      await s.transceiver?.sender.replaceTrack(null);
      await s.transceiver?.setDirection(TransceiverDirection.Inactive);
    } catch (_) {
      // its connection is already gone
    }
    await _close(s.picture);
    await s.track.stop();
    await s.stream.dispose();
  }

  void _resend() => unawaited(_queued(() async {
    await _dropUp();
    final names = [..._sent.keys];
    if (names.isNotEmpty) await _publish(names, fresh: true);
  }).catchError((Object e) {
    debugPrint('classroom: sending failed: $e');
    if (!_over && state == RoomState.inside) Timer(const Duration(seconds: 3), () => _over || state != RoomState.inside ? null : _resend());
  }));

  Future<void> _publish(List<String> names, {bool fresh = false}) async {
    if (_up == null) {
      final pc = _up = await createPeerConnection(_config);
      pc.onConnectionState = (s) {
        if (s == RTCPeerConnectionState.RTCPeerConnectionStateFailed && pc == _up) _resend();
      };
      fresh = true;
    }
    final pc = _up!;
    for (final n in names) {
      final s = _sent[n];
      if (s == null) continue;
      s.transceiver = await pc.addTransceiver(
        track: s.track,
        kind: n == 'mic' ? RTCRtpMediaType.RTCRtpMediaTypeAudio : RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.SendOnly, streams: [s.stream], sendEncodings: n == 'mic' ? null : [RTCRtpEncoding(maxBitrate: _bitrate[n], active: true)]),
      );
    }
    final offer = await pc.createOffer({});
    await pc.setLocalDescription(offer);
    // the numbers the description gave each new track
    final mids = <String, String>{};
    final all = await pc.getTransceivers();
    for (final n in names) {
      final id = _sent[n]?.track.id;
      final mid = all.where((t) => id != null && t.sender.track?.id == id).firstOrNull?.mid;
      if (mid != null) mids[n] = mid;
    }
    final out = await ask({'do': 'publish', 'sdp': offer.sdp, 'tracks': [for (final e in mids.entries) {'mid': e.value, 'name': e.key}], if (fresh) 'fresh': true});
    await pc.setRemoteDescription(RTCSessionDescription(out['sdp'] as String, 'answer'));
  }

  Future<void> _dropUp() async {
    final pc = _up;
    _up = null;
    for (final s in _sent.values) {
      s.transceiver = null;
    }
    await pc?.close();
    await pc?.dispose();
  }

  Future<void> flipCamera() async {
    final t = _sent['camera']?.track;
    if (t != null) await Helper.switchCamera(t);
  }

  // ---------- the end ----------

  Future<void> _close(Picture? p) async {
    if (p == null) return;
    // the picture leaves the screen first, then its texture goes
    _changed();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    p.renderer.srcObject = null;
    await p.renderer.dispose();
  }

  Future<void> _clear() async {
    _ping?.cancel();
    _retry?.cancel();
    _repull?.cancel();
    final ws = _ws;
    _ws = null;
    unawaited(ws?.close().catchError((_) {}));
    for (final c in _asked.values) {
      c.completeError(Refusal('lost'));
    }
    _asked.clear();
    await _sendQueue;
    await _receiveQueue;
    for (final n in [..._sent.keys]) {
      await _stopLocal(n);
    }
    await _dropUp();
    await _dropDown();
  }

  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Leaves the room (it goes on for the others).
  @override
  void dispose() {
    final first = !_over;
    _over = true;
    _disposed = true;
    if (first) unawaited(_clear());
    super.dispose();
  }
}

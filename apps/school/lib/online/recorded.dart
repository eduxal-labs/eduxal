// Lessons to watch again (services school/docs/protocol.md, "Recordings"): the teacher's sound with the
// pictures of the screen or the camera, one now and then. Every student who takes the subject can watch
// the lessons of all its classes. Needs the internet.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../api.dart';
import '../data/ids.dart';
import '../env.dart';
import '../screens/children.dart' show openPay;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'online_data.dart';
import 'pay.dart';

class Recorded {
  Recorded(this.id, this.topic, this.teacher, this.starts, this.length);
  Recorded.of(Json j) : this(j['id'] as String, (j['topic'] as String?) ?? '', (j['teacher'] as String?) ?? '', j['starts'] as int, j['length'] as int);
  final String id;
  final String topic;
  final String teacher;
  final int starts;
  final int length;
}

String _plain(Object e) => e is ApiError && e.code == 'unpaid'
    ? 'This month is not paid yet.'
    : e is ApiError && e.status == 404
    ? 'You cannot watch these lessons.'
    : 'Recorded lessons need the internet. Check the connection and try again.';

/// All recorded lessons of a subject.
class RecordedPage extends StatefulWidget {
  const RecordedPage({super.key, required this.subject, this.student});
  final Subject subject;
  final String? student;
  @override
  State<RecordedPage> createState() => _RecordedPageState();
}

class _RecordedPageState extends State<RecordedPage> {
  Future<List<Recorded>>? _list;

  Future<List<Recorded>> _load() async {
    final s = School.of(context);
    if (demoMode) return _demo;
    return [
      for (final j in listOf((await api.c.get('/schools/${s.id}/recordings', {'subject': widget.subject.id, 'student': ?widget.student}))['items'])) Recorded.of(j),
    ];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _list ??= _load(),
    builder: (context, v) => DrillPage(
      title: widget.subject.name,
      subtitle: 'Recorded lessons',
      children: [
        if (v.hasError) ...[
          const SizedBox(height: 14),
          Note(_plain(v.error!), tint: Tint.amber),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => setState(() => _list = _load()), child: const Text('Retry')),
        ] else if (!v.hasData)
          const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Group(
            title: '',
            empty: 'None yet. Lessons show here after they are taught.',
            children: [for (final r in v.data!) RecordedRow(r, subject: widget.subject, student: widget.student)],
          ),
      ],
    ),
  );
}

class RecordedRow extends StatelessWidget {
  const RecordedRow(this.r, {super.key, required this.subject, this.student, this.trailing});
  final Recorded r;
  final Subject subject;
  final String? student;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => item(context);

  /// The row itself, for a list that wraps it to be chosen.
  Item item(BuildContext context) => Item(
    icon: LucideIcons.circlePlay,
    tint: Tint.teal,
    title: r.topic.isEmpty ? subject.name : r.topic,
    meta: [whenWords(r.starts), if (r.teacher.isNotEmpty) r.teacher].join(' · '),
    right: '${(r.length / 60000).ceil()} min',
    trailing: trailing,
    onTap: () => watchLesson(context, r, subject, student: student),
  );
}

/// The latest recorded lessons among those synced here: a student's own classes, or all for management.
List<(Recorded, Subject)> recordedHere(SchoolCtx s, {String? student, int limit = 3}) => [
  for (final m in s.db.select(
    '''SELECT m.id, m.item, m.kind, m.teacher, m.starts, m.began, m.ended, st.subject FROM meetings m JOIN streams st ON st.id = m.stream
       WHERE m.recording IS NOT NULL ${student == null ? '' : 'AND EXISTS (SELECT 1 FROM placements p WHERE p.stream = m.stream AND p.student = ? AND p."left" IS NULL)'}
       ORDER BY m.starts DESC LIMIT $limit''',
    [if (student != null) bytesOf(student)],
  ))
    (
      Recorded(
        hexOf(m['id']),
        m['item'] == null ? '' : (s.db.value('SELECT name FROM ${m['kind'] == 1 ? 'lessons' : 'topics'} WHERE id = ?', [m['item']]) as String?) ?? '',
        personOf(s.db, m['teacher']),
        m['starts'] as int,
        ((m['ended'] as int?) ?? 0) - ((m['began'] as int?) ?? 0),
      ),
      subjectOf(s.db, m['subject']),
    ),
];

void watchLesson(BuildContext context, Recorded r, Subject subject, {String? student}) {
  final s = School.of(context);
  final bill = student == null ? null : billOf(s.db, student, subject.id);
  if (bill?.late() ?? false) return openPay(context, invoice: bill!.id);
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => WatchPage(
        id: r.id,
        title: r.topic.isEmpty ? subject.name : r.topic,
        subtitle: [whenWords(r.starts), r.teacher].where((x) => x.isNotEmpty).join(' · '),
        open: () async => Tape.load(Uri.parse((await api.c.get('/schools/${s.id}/recordings/${r.id}', {'student': ?student}))['base'] as String)),
      ),
    ),
  );
}

/// A recording: how long it is, and which picture shows when.
class Tape {
  Tape(this.base, this.length, this.pictures);
  factory Tape.of(Uri base, Json j) =>
      Tape(base, j['length'] as int, [for (final p in j['pictures'] as List) (at: (p as List)[0] as int, pack: p[1] as int, start: p[2] as int, size: p[3] as int)]);
  final Uri base;
  final int length;
  final List<({int at, int pack, int start, int size})> pictures;
  final _packs = <int, Future<Uint8List>>{};

  static Future<Tape> load(Uri base) async => Tape.of(base, jsonDecode(utf8.decode(await _fetch(base, 'index.json'))) as Json);

  String get sound => '$base/sound.mp3';

  /// The picture on show at a moment: the last one before it (−1 before the first).
  int at(int ms) {
    var low = 0, high = pictures.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (pictures[mid].at <= ms) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low - 1;
  }

  Future<Uint8List> picture(int i) async {
    final p = pictures[i];
    // the few packs around the place being watched; an hour can have a hundred megabytes of them
    while (_packs.length > 4) {
      _packs.remove(_packs.keys.first);
    }
    final pack = _packs[p.pack] ??= _fetch(base, 'pictures/${p.pack}');
    try {
      return Uint8List.sublistView(await pack, p.start, p.start + p.size);
    } catch (_) {
      _packs.remove(p.pack)?.ignore();
      rethrow;
    }
  }

  static Future<Uint8List> _fetch(Uri base, String file) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final res = await (await client.getUrl(Uri.parse('$base/$file'))).close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}', uri: base);
      final out = BytesBuilder(copy: false);
      await for (final part in res.timeout(const Duration(seconds: 30))) {
        out.add(part);
      }
      return out.takeBytes();
    } finally {
      client.close();
    }
  }
}

class WatchPage extends StatefulWidget {
  const WatchPage({super.key, required this.id, required this.title, this.subtitle = '', required this.open});
  final String id;
  final String title;
  final String subtitle;
  final Future<Tape> Function() open;
  @override
  State<WatchPage> createState() => _WatchPageState();
}

class _WatchPageState extends State<WatchPage> {
  final _player = AudioPlayer();
  final _subs = <StreamSubscription<Object?>>[];
  Tape? _tape;
  Object? _error;
  Uint8List? _picture;
  int _showing = -1, _wanted = -1;
  int _at = 0;
  double? _drag;
  double _speed = 1;
  bool _playing = false, _ended = false, _full = false;

  bool get _phone => Platform.isAndroid || Platform.isIOS;
  String get _place => 'watched:${widget.id}';

  @override
  void initState() {
    super.initState();
    _subs
      ..add(_player.onPositionChanged.listen((d) => _moved(d.inMilliseconds)))
      ..add(
        _player.onPlayerStateChanged.listen((s) {
          if (!mounted) return;
          setState(() => _playing = s == PlayerState.playing);
          unawaited(WakelockPlus.toggle(enable: _playing).catchError((_) {}));
        }),
      )
      ..add(_player.onPlayerComplete.listen((_) => setState(() => _ended = true)));
    _open();
  }

  Future<void> _open() async {
    setState(() => _error = null);
    try {
      final tape = await widget.open();
      final kept = (await SharedPreferences.getInstance()).getInt(_place) ?? 0;
      if (!mounted) return;
      final from = kept < tape.length - 15000 ? kept : 0;
      setState(() => (_tape = tape, _at = from));
      _show(from);
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setSource(UrlSource(tape.sound, mimeType: 'audio/mpeg')).timeout(const Duration(seconds: 40));
      if (from > 0) await _player.seek(Duration(milliseconds: from));
      if (mounted) await _player.resume();
    } catch (e) {
      debugPrint('recording: $e');
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    final at = _ended ? 0 : _at;
    if (_tape != null) unawaited(SharedPreferences.getInstance().then((p) => p.setInt(_place, at)));
    unawaited(_player.dispose());
    unawaited(WakelockPlus.disable().catchError((_) {}));
    if (_full && _phone) unawaited(SystemChrome.setPreferredOrientations(const []));
    super.dispose();
  }

  void _moved(int ms) {
    if (!mounted || _drag != null) return;
    setState(() => _at = ms);
    _show(ms);
  }

  /// The picture for a moment; the one before it stays until it is here.
  Future<void> _show(int ms) async {
    final tape = _tape!, i = tape.at(ms);
    if (i < 0 || i == _wanted) return;
    _wanted = i;
    try {
      final p = await tape.picture(i);
      if (mounted && i == _wanted) setState(() => (_picture = p, _showing = i));
    } catch (_) {
      // tried again with the next move
      if (i == _wanted) _wanted = _showing;
    }
  }

  Future<void> _seek(int ms) async {
    final to = ms.clamp(0, _tape!.length);
    setState(() => (_at = to, _ended = false));
    unawaited(_show(to));
    await _player.seek(Duration(milliseconds: to));
  }

  Future<void> _toggle() async {
    if (_playing) return _player.pause();
    if (_ended) await _seek(0);
    await _player.resume();
  }

  void _fill() {
    setState(() => _full = !_full);
    if (_phone) unawaited(SystemChrome.setPreferredOrientations(_full ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : const []));
  }

  static String clock(int ms) {
    final s = ms ~/ 1000, h = s ~/ 3600, m = s ~/ 60 % 60;
    return '${h > 0 ? '$h:${m.toString().padLeft(2, '0')}' : m}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), wide = isWide(context), filled = _full || (!wide && size.width > size.height);
    final stage = _error != null
        ? _failed()
        : ColoredBox(
            color: const Color(0xFF10131F),
            child: _tape == null
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : _picture == null
                ? Center(child: Icon(LucideIcons.audioLines, size: 44, color: Colors.white.withValues(alpha: .7)))
                : InteractiveViewer(
                    maxScale: 5,
                    child: Center(
                      child: Image.memory(_picture!, gaplessPlayback: true, fit: BoxFit.contain, width: double.infinity, height: double.infinity),
                    ),
                  ),
          );
    if (filled) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: stage),
              if (_tape != null && _error == null) _controls(dark: true),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: const Padding(
          padding: EdgeInsets.only(left: 14),
          child: Center(child: BackSquare()),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.heading(size: 17)),
            if (widget.subtitle.isNotEmpty)
              Text(
                widget.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ex.text(size: 12.5, color: kMuted),
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(wide ? 20 : 12),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox.expand(child: stage),
                ),
              ),
              if (_tape != null && _error == null) _controls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _failed() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Note(_plain(_error!), tint: Tint.amber),
          const SizedBox(height: 14),
          FilledButton(onPressed: _open, child: const Text('Retry')),
        ],
      ),
    ),
  );

  Widget _controls({bool dark = false}) {
    final ink = dark ? Colors.white : Ex.ink, muted = dark ? Colors.white70 : kMuted, length = _tape!.length;
    IconButton button(IconData icon, String tip, VoidCallback go) => IconButton(tooltip: tip, onPressed: go, color: ink, icon: Icon(icon, size: 22));
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Slider(
            value: (_drag ?? _at.toDouble()).clamp(0, length.toDouble()),
            max: length.toDouble(),
            activeColor: Tint.teal.fg,
            onChanged: (v) {
              setState(() => _drag = v);
              _show(v.round());
            },
            onChangeEnd: (v) {
              _drag = null;
              _seek(v.round());
            },
          ),
          Row(
            children: [
              Expanded(
                child: Text('${clock((_drag ?? _at).round())} / ${clock(length)}', style: Ex.text(size: 13, color: muted)),
              ),
              button(LucideIcons.rotateCcw, 'Back 10 seconds', () => _seek(_at - 10000)),
              IconButton.filled(
                tooltip: _playing ? 'Pause' : 'Play',
                onPressed: _toggle,
                style: IconButton.styleFrom(backgroundColor: Tint.teal.fg, foregroundColor: Colors.white, minimumSize: const Size(52, 52)),
                icon: Icon(_playing ? LucideIcons.pause : LucideIcons.play, size: 24),
              ),
              button(LucideIcons.rotateCw, 'On 10 seconds', () => _seek(_at + 10000)),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        const all = [1.0, 1.25, 1.5, 2.0, .75];
                        setState(() => _speed = all[(all.indexOf(_speed) + 1) % all.length]);
                        _player.setPlaybackRate(_speed);
                      },
                      child: Text(
                        '${_speed == _speed.roundToDouble() ? _speed.round() : _speed}×',
                        style: Ex.text(size: 14, weight: FontWeight.w600, color: ink),
                      ),
                    ),
                    button(_full ? LucideIcons.minimize : LucideIcons.maximize, _full ? 'Make the picture smaller' : 'Fill the screen', _fill),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final _demo = [
  for (final (i, t) in ['Ratio and proportion', 'Fractions', 'Fractions', 'Decimals'].indexed)
    Recorded(
      '64c00000000000000000000$i',
      t,
      i == 3 ? 'Ruth Chebet' : 'Peter Otieno',
      DateTime.now().subtract(Duration(days: 2 + 2 * i)).millisecondsSinceEpoch,
      (54 + 2 * i) * 60000,
    ),
];

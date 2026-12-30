// Record voice: a lesson video's words, said by a teacher line by line. The silent video is on top; below it
// each line of the script (words you can edit, where it starts) has one big Record / Stop button with a 3-2-1
// countdown, a level meter and a timer, while the silent video plays that line's part without sound.
// When every line is recorded the server joins the voice and the picture (System voice route), the result is
// previewed in the player, and "Save to lesson" hands it back to the lesson page, which saves it through the
// ordinary lesson save and review flow. Leaving with recordings asks first.

import 'dart:async';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart' as cx;
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../voice/mic.dart';

/// What the page needs from the server (tests give a fake).
abstract class VoiceApi {
  /// { silent, script | null }: the untouched silent video and the script on its times.
  Future<Json> info(String lesson, String media);
  Future<Uint8List> bytes(String lesson, String media);

  /// Joins one clip per script line to the video: { id, type, size, width, height, seconds, silent, script }.
  Future<Json> join(String lesson, String media, List<Json> script, List<Uint8List> clips);
}

class LiveVoiceApi implements VoiceApi {
  const LiveVoiceApi();
  @override
  Future<Json> info(String lesson, String media) => api.voiceInfo(lesson, media);
  @override
  Future<Uint8List> bytes(String lesson, String media) => api.media(lesson, media);
  @override
  Future<Json> join(String lesson, String media, List<Json> script, List<Uint8List> clips) => api.joinVoice(lesson, media, script, clips);
}

/// Opens the recorder as a page. True when the new version was saved.
Future<bool?> openVoice(
  BuildContext context, {
  required String lesson,
  required String media,
  required String title,
  required bool canSubmit,
  required Future<void> Function(Json joined, bool submit) onSave,
  bool inReview = false,
  List<cx.ScriptLine> words = const [],
}) => Navigator.of(context, rootNavigator: true).push<bool>(
  MaterialPageRoute(
    builder: (_) => VoicePage(lesson: lesson, media: media, title: title, canSubmit: canSubmit, onSave: onSave, inReview: inReview, words: words),
  ),
);

class _Line {
  _Line(this.at, String words) : say = TextEditingController(text: words);
  double at;
  final TextEditingController say;
  Uint8List? take;
  double secs = 0;
  final key = UniqueKey();
}

enum _Phase { idle, count, rec, listen }

class VoicePage extends StatefulWidget {
  const VoicePage({
    super.key,
    required this.lesson,
    required this.media,
    required this.title,
    required this.canSubmit,
    required this.onSave,
    this.inReview = false,
    this.words = const [],
    this.api = const LiveVoiceApi(),
    this.mic,
    this.open = cx.openPlayer,
  });
  final String lesson;
  final String media;
  final String title;
  final bool canSubmit;
  final Future<void> Function(Json joined, bool submit) onSave;
  final bool inReview;

  /// Words prepared for a video nobody has narrated yet (its times are this video's own).
  final List<cx.ScriptLine> words;
  final VoiceApi api;
  final VoiceMic Function()? mic;
  final cx.PlayerOpener open;

  @override
  State<VoicePage> createState() => _VoicePageState();
}

String _t(num s) {
  final m = s ~/ 60, r = s - m * 60;
  return '$m:${r.toStringAsFixed(1).padLeft(4, '0')}';
}

class _VoicePageState extends State<VoicePage> {
  late final VoiceMic _mic = (widget.mic ?? RecordMic.new)();
  final List<_Line> _lines = [];
  cx.PlayerHandle? _video;
  cx.PlayerHandle? _audio;
  Object? _error;
  bool _loaded = false;
  bool _supported = true;
  String? _warn;
  _Phase _phase = _Phase.idle;
  int? _active;
  int _count = 3;
  int _ticks = 0;
  double _level = 0;
  Timer? _timer;
  StreamSubscription<double>? _levelSub;
  double? _partEnd;
  int _takes = 0;
  bool _joining = false;
  bool _saving = false;
  bool _leaving = false;
  Json? _joined;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _levelSub?.cancel();
    _mic.dispose();
    _video?.removeListener(_videoTick);
    _video?.dispose();
    _audio?.dispose();
    for (final l in _lines) {
      l.say.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _loaded = false;
    });
    try {
      final info = await widget.api.info(widget.lesson, widget.media);
      final silent = (info['silent'] is String && (info['silent'] as String).isNotEmpty) ? info['silent'] as String : widget.media;
      var script = cx.ScriptLine.listOf(info['script']);
      if (script.isEmpty && silent == widget.media) script = widget.words;
      final bytes = await widget.api.bytes(widget.lesson, silent);
      cx.PlayerHandle p;
      try {
        p = await widget.open(cx.Media(silent, 'video', 'video/mp4'), bytes, null);
      } on cx.PlayerFailed {
        throw 'This device cannot play the video, so the voice cannot be recorded here.';
      }
      await p.setVolume(0);
      final ok = await _mic.supported();
      if (!mounted) {
        await p.dispose();
        return;
      }
      p.addListener(_videoTick);
      for (final l in _lines) {
        l.say.dispose();
      }
      setState(() {
        _video?.dispose();
        _video = p;
        _lines
          ..clear()
          ..addAll(script.isEmpty ? [_Line(0, '')] : [for (final l in script) _Line(l.at, l.say)]);
        _lines.first.at = 0;
        _supported = ok;
        _warn = ok ? null : micMessage(MicProblem.unsupported);
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// The silent video stops where the line's part ends; the voice may go on.
  void _videoTick() {
    final end = _partEnd, v = _video;
    if (end != null && v != null && v.value.position.inMilliseconds / 1000 >= end) {
      _partEnd = null;
      v.pause();
    }
    if (mounted) setState(() {});
  }

  double get _duration => (_video?.value.duration.inMilliseconds ?? 0) / 1000;
  double get _position => (_video?.value.position.inMilliseconds ?? 0) / 1000;
  double _endOf(int i) => i + 1 < _lines.length ? _lines[i + 1].at : (_duration > 0 ? _duration : _lines[i].at + 600);
  bool get _dirty => _lines.any((l) => l.take != null) || _joined != null;
  int get _done => _lines.where((l) => l.take != null).length;

  void _changed() => setState(() {
    _joined = null;
    _saveError = null;
  });

  Future<void> _playPart(int i) async {
    final v = _video;
    if (v == null) return;
    await v.seekTo(Duration(milliseconds: (_lines[i].at * 1000).round()));
    _partEnd = _endOf(i);
    await v.play();
  }

  // ---------- recording ----------

  Future<void> _record(int i) async {
    if (_phase != _Phase.idle) return;
    setState(() {
      _warn = null;
      _active = i;
    });
    try {
      await _mic.prepare();
    } on MicException catch (e) {
      if (mounted) {
        setState(() {
          _warn = micMessage(e.problem);
          _active = null;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _phase = _Phase.count;
      _count = 3;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_count > 1) {
        setState(() => _count--);
      } else {
        t.cancel();
        _begin(i);
      }
    });
  }

  void _cancelCount() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.idle;
      _active = null;
    });
  }

  Future<void> _begin(int i) async {
    try {
      await _mic.start();
    } on MicException catch (e) {
      if (mounted) {
        setState(() {
          _warn = micMessage(e.problem);
          _phase = _Phase.idle;
          _active = null;
        });
      }
      return;
    }
    if (!mounted || _phase != _Phase.count) {
      await _mic.cancel();
      return;
    }
    _levelSub = _mic.level.listen((v) {
      if (mounted) setState(() => _level = v);
    });
    await _playPart(i);
    if (!mounted) return;
    setState(() {
      _phase = _Phase.rec;
      _ticks = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      _ticks++;
      if (_ticks >= 1180) {
        _stop();
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _stop() async {
    final i = _active;
    if (i == null || _phase != _Phase.rec) return;
    _timer?.cancel();
    final secs = _ticks / 10;
    // The microphone stops first, so no more than the tap is recorded.
    final taken = _mic.stop();
    _partEnd = null;
    unawaited(_levelSub?.cancel());
    _levelSub = null;
    unawaited(_video?.pause());
    String? warn;
    Uint8List? bytes;
    try {
      bytes = await taken;
    } on MicException catch (e) {
      warn = micMessage(e.problem);
    } catch (_) {
      warn = 'The recording could not be saved. Try again.';
    }
    if (!mounted) return;
    if (bytes != null && secs < 0.3) {
      warn = 'That was too short. Record the line again.';
      bytes = null;
    }
    setState(() {
      _phase = _Phase.idle;
      _active = null;
      _level = 0;
      _warn = warn;
      if (bytes != null) {
        _lines[i].take = bytes;
        _lines[i].secs = secs;
        _joined = null;
      }
    });
  }

  // ---------- listening ----------

  Future<void> _listen(int i) async {
    final bytes = _lines[i].take;
    if (bytes == null || _phase != _Phase.idle) return;
    setState(() {
      _phase = _Phase.listen;
      _active = i;
    });
    try {
      final a = await widget.open(cx.Media('take${++_takes}', 'video', 'audio/mp4'), bytes, null);
      if (!mounted) {
        await a.dispose();
        return;
      }
      _audio = a;
      a.addListener(_audioTick);
      await a.play();
      await _playPart(i);
    } catch (_) {
      if (mounted) _warn = 'This device cannot play the recording back.';
      await _endListen();
    }
  }

  void _audioTick() {
    final a = _audio;
    if (a == null) return;
    final v = a.value;
    if (v.duration > Duration.zero && v.position >= v.duration - const Duration(milliseconds: 120)) _endListen();
  }

  Future<void> _endListen() async {
    final a = _audio;
    _audio = null;
    a?.removeListener(_audioTick);
    _partEnd = null;
    await _video?.pause();
    await a?.dispose();
    if (mounted) {
      setState(() {
        _phase = _Phase.idle;
        _active = null;
      });
    }
  }

  // ---------- lines ----------

  void _addLine() {
    final at = (_position * 100).round() / 100;
    if (_lines.any((l) => (l.at - at).abs() < 0.1)) {
      setState(() => _warn = 'Play the video to where the new part begins, then add the line there.');
      return;
    }
    final l = _Line(at, '');
    var i = _lines.indexWhere((x) => x.at > at);
    if (i < 0) i = _lines.length;
    setState(() {
      _warn = null;
      _lines.insert(i, l);
      _joined = null;
    });
  }

  void _remove(int i) {
    if (_lines.length < 2) {
      setState(() => _warn = 'A video needs at least one line.');
      return;
    }
    setState(() {
      _warn = null;
      _lines.removeAt(i).say.dispose();
      _lines.first.at = 0;
      _joined = null;
    });
  }

  void _setStart(int i) {
    final at = (_position * 100).round() / 100;
    final before = _lines[i - 1].at, after = i + 1 < _lines.length ? _lines[i + 1].at : double.infinity;
    if (at <= before + 0.1 || at >= after - 0.1) {
      setState(() => _warn = 'Play the video to where this part begins first. It must start after the line before and before the line after.');
      return;
    }
    setState(() {
      _warn = null;
      _lines[i].at = at;
      _joined = null;
    });
  }

  // ---------- join and save ----------

  String? get _problem {
    for (final (i, l) in _lines.indexed) {
      final w = l.say.text.trim();
      if (w.isEmpty) return 'Line ${i + 1} has no words.';
      if (w.length > 600) return 'Line ${i + 1} is too long: at most 600 letters.';
      if (_duration > 0 && l.at >= _duration) return 'Line ${i + 1} starts after the video ends.';
    }
    return null;
  }

  Future<void> _join() async {
    final p = _problem;
    if (p != null) {
      setState(() => _warn = p);
      return;
    }
    setState(() {
      _joining = true;
      _warn = null;
      _saveError = null;
    });
    try {
      final r = await widget.api.join(widget.lesson, widget.media, [
        for (final l in _lines) {'at': l.at, 'say': l.say.text.trim()},
      ], [
        for (final l in _lines) l.take!,
      ]);
      if (mounted) setState(() => _joined = r);
    } catch (e) {
      if (mounted) setState(() => _warn = errorText(e));
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  Future<void> _save(bool submit) async {
    final j = _joined;
    if (j == null || _saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.onSave(j, submit);
      if (!mounted) return;
      setState(() => _leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = errorText(e);
        });
      }
    }
  }

  Future<void> _leave() async {
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text('Leave without saving?', style: Ex.heading(size: 18)),
            content: Text('Your recordings are not saved to the lesson yet. If you leave, they are lost.', style: Ex.text(size: 14, color: Ex.muted, height: 1.45)),
            actions: [
              TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Keep recording')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Ex.redInk),
                onPressed: () => Navigator.of(c).pop(true),
                child: const Text('Leave'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(false);
    });
  }

  // ---------- build ----------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty || _leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: Ex.paper,
        appBar: AppBar(title: const Text('Record voice')),
        body: SafeArea(child: _body(context)),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_error != null) {
      return SingleChildScrollView(child: ErrorState(error: _error, retry: _load));
    }
    if (!_loaded) return const Padding(padding: EdgeInsets.all(16), child: Skeleton(rows: 3, height: 64));
    final h = MediaQuery.sizeOf(context).height;
    return Column(
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: (h * 0.3).clamp(120.0, 300.0)),
          child: _videoBox(),
        ),
        _transport(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            children: [
              if (_warn != null) _Banner(_warn!),
              _progress(),
              if (_lines.length == 1 && _lines.first.say.text.trim().isEmpty && _lines.first.take == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'This video has no words yet. Write what is said in the first part. For the next parts, play the video to where each begins and add a line there.',
                    style: Ex.mutedSmall,
                  ),
                ),
              for (final (i, l) in _lines.indexed) _card(i, l),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _phase == _Phase.idle && !_joining ? _addLine : null,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Add a line at the video position'),
                ),
              ),
              const SizedBox(height: 16),
              _finish(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _videoBox() {
    final v = _video!;
    final ratio = v.value.aspectRatio > 0 ? v.value.aspectRatio : 16 / 9;
    return Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: ColoredBox(color: Colors.black, child: v.view()),
      ),
    );
  }

  Widget _transport() {
    final v = _video!.value;
    final dur = _duration;
    final busy = _phase != _Phase.idle;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: v.isPlaying ? 'Pause the video' : 'Play the video',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: busy
                ? null
                : () {
                    _partEnd = null;
                    v.isPlaying ? _video!.pause() : _video!.play();
                  },
            icon: Icon(v.isPlaying ? LucideIcons.pause : LucideIcons.play),
          ),
          Expanded(
            child: Semantics(
              label: 'Video position',
              child: Slider(
                value: dur <= 0 ? 0 : (_position / dur).clamp(0.0, 1.0),
                onChanged: busy || dur <= 0 ? null : (f) => _video!.seekTo(Duration(milliseconds: (f * dur * 1000).round())),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 84),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(_t(_position), style: Ex.mutedSmall)),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _progress() => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$_done of ${_lines.length} recorded', style: Ex.text(weight: FontWeight.w700)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: _lines.isEmpty ? 0 : _done / _lines.length, minHeight: 6, color: Ex.teal, backgroundColor: Ex.paper3),
        ),
      ],
    ),
  );

  Widget _card(int i, _Line l) {
    final mine = _active == i;
    final recorded = l.take != null;
    final locked = _phase != _Phase.idle && !mine;
    final recording = mine && _phase == _Phase.rec;
    final counting = mine && _phase == _Phase.count;
    final listening = mine && _phase == _Phase.listen;
    return Container(
      key: l.key,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: recorded ? Ex.teal : Ex.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Line ${i + 1}', style: Ex.text(weight: FontWeight.w700)),
                      TextSpan(text: '  starts ${_t(l.at)}', style: Ex.mutedSmall),
                    ],
                  ),
                ),
              ),
              if (i > 0)
                IconButton(
                  tooltip: 'Set start to the video position',
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  onPressed: _phase == _Phase.idle ? () => _setStart(i) : null,
                  icon: const Icon(LucideIcons.clock, size: 20),
                ),
              IconButton(
                tooltip: 'Remove line',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _phase == _Phase.idle ? () => _remove(i) : null,
                icon: const Icon(LucideIcons.trash2, size: 20),
              ),
            ],
          ),
          TextField(
            controller: l.say,
            enabled: _phase == _Phase.idle,
            minLines: 2,
            maxLines: 6,
            inputFormatters: [LengthLimitingTextInputFormatter(600)],
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: 'Words for line ${i + 1}', alignLabelWithHint: true),
            onChanged: (_) => _changed(),
          ),
          const SizedBox(height: 10),
          if (counting)
            Semantics(
              liveRegion: true,
              label: 'Starting in $_count',
              child: Center(child: Text('$_count', style: Ex.heading(size: 44, weight: FontWeight.w800, color: Ex.redInk))),
            ),
          if (recording) ...[
            Center(child: Text(_t(_ticks / 10), style: Ex.heading(size: 22, weight: FontWeight.w800, color: Ex.redInk))),
            const SizedBox(height: 6),
            Semantics(
              label: 'Microphone level',
              value: '${(_level * 100).round()} percent',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(value: _level, minHeight: 10, color: _level > 0.92 ? Ex.red : Ex.teal, backgroundColor: Ex.paper3),
              ),
            ),
            const SizedBox(height: 10),
          ],
          FilledButton.icon(
            onPressed: locked || _joining || !_supported || listening
                ? null
                : recording
                ? _stop
                : counting
                ? _cancelCount
                : () => _record(i),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: recording || counting ? Ex.red : Ex.ink,
              foregroundColor: Colors.white,
            ),
            icon: Icon(recording ? LucideIcons.square : (counting ? LucideIcons.x : LucideIcons.mic), size: 22),
            label: Text(recording ? 'Stop' : (counting ? 'Cancel' : (recorded ? 'Record again' : 'Record'))),
          ),
          if (recorded && !recording && !counting) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: locked && !listening ? null : (listening ? _endListen : () => _listen(i)),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: Icon(listening ? LucideIcons.square : LucideIcons.headphones, size: 18),
                  label: Text(listening ? 'Stop listening' : 'Listen'),
                ),
                Text('Recorded · ${_t(l.secs)}', style: Ex.mutedSmall),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _finish() {
    final j = _joined;
    if (j == null) {
      final ready = _done == _lines.length && _lines.isNotEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: ready && _phase == _Phase.idle && !_joining ? _join : null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: _joining
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(LucideIcons.audioLines, size: 20),
            label: Text(_joining ? 'Joining…' : 'Join voice and video'),
          ),
          if (!ready && !_joining) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Record every line to join them to the video.', style: Ex.mutedSmall)),
        ],
      );
    }
    final id = '${j['id']}';
    final video = cx.Media(
      id,
      'video',
      (j['type'] as String?) ?? 'video/mp4',
      size: (j['size'] as num?)?.toInt(),
      width: (j['width'] as num?)?.toInt(),
      height: (j['height'] as num?)?.toInt(),
      seconds: (j['seconds'] as num?)?.toInt(),
      script: cx.ScriptLine.listOf(j['script']),
      silent: j['silent'] as String?,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Listen to the result', style: Ex.heading(size: 16)),
        const SizedBox(height: 8),
        cx.LessonPlayer(
          key: ValueKey('preview:$id'),
          load: (l, m) async {
            try {
              return await widget.api.bytes(l, m);
            } catch (_) {
              return null;
            }
          },
          lesson: widget.lesson,
          video: video,
          title: widget.title,
          open: widget.open,
        ),
        const SizedBox(height: 12),
        if (_saveError != null) _Banner(_saveError!),
        FilledButton.icon(
          onPressed: _saving ? null : () => _save(false),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: const Icon(LucideIcons.save, size: 20),
          label: Text(_saving ? 'Saving…' : 'Save to lesson'),
        ),
        if (widget.canSubmit) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _saving ? null : () => _save(true),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(LucideIcons.send, size: 18),
            label: const Text('Save and send for review'),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Saving makes a new version of the lesson. It goes to review like any other change.${widget.inReview ? ' This lesson is in review: saving takes it out, and the approvals so far no longer count.' : ''}',
          style: Ex.mutedSmall,
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Ex.redSoft, borderRadius: BorderRadius.circular(10)),
    child: Semantics(
      liveRegion: true,
      child: Text(text, style: Ex.text(size: 14, color: Ex.redInk, height: 1.4)),
    ),
  );
}

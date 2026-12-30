// A lesson video, shared by the customer app and Console: the poster (or a designed thumbnail) with a play
// button, then the video plays in place at its own shape (full width, at most ~70% of the screen high), with
// controls that hide while it plays, and a full-screen view. Controls: 10 seconds back and forward (buttons,
// and a double tap on the left or right side), speed, mute, a progress bar to drag, the words of a narrated
// video, a Replay at the end, a spinner while it buffers, and keys on a keyboard (space, left, right, m, f).
// Where the device can't play it (no player for the platform, or a missing system library) it opens in the
// device's own player instead, never a dead box. Windows and Linux need a video_player backend registered by
// the app in main() (the customer app uses fvp).

import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:video_player/video_player.dart';

import '../theme.dart';
import 'model.dart';
import 'player_file.dart' if (dart.library.io) 'player_file_io.dart';
import 'views.dart' show ContentImage, MediaLoader, VideoTitle;

/// What the player needs from a playing video. The real one wraps video_player; tests give a fake.
abstract class PlayerHandle implements Listenable {
  VideoPlayerValue get value;
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> setPlaybackSpeed(double speed);
  Future<void> setVolume(double volume);

  /// The picture itself (no controls).
  Widget view();
  Future<void> dispose();
}

/// The video could not be started here; [path] is where it was kept, for the device's own player (null on the web).
class PlayerFailed implements Exception {
  const PlayerFailed(this.path);
  final String? path;
}

/// Opens a video from its bytes; throws [PlayerFailed] when this device cannot play it.
typedef PlayerOpener = Future<PlayerHandle> Function(Media video, Uint8List bytes, String? cacheDir);

/// The usual opener: video_player (fvp on Windows and Linux).
Future<PlayerHandle> openPlayer(Media video, Uint8List bytes, String? cacheDir) async {
  String? path;
  VideoPlayerController? c;
  try {
    final got = await videoController(video, bytes, cacheDir);
    c = got.$1;
    path = got.$2;
    await c.initialize();
    return _Controller(c);
  } catch (_) {
    unawaited(c?.dispose());
    throw PlayerFailed(path);
  }
}

class _Controller implements PlayerHandle {
  _Controller(this.c);
  final VideoPlayerController c;
  @override
  VideoPlayerValue get value => c.value;
  @override
  Future<void> play() => c.play();
  @override
  Future<void> pause() => c.pause();
  @override
  Future<void> seekTo(Duration position) => c.seekTo(position);
  @override
  Future<void> setPlaybackSpeed(double speed) => c.setPlaybackSpeed(speed);
  @override
  Future<void> setVolume(double volume) => c.setVolume(volume);
  @override
  Widget view() => VideoPlayer(c);
  @override
  Future<void> dispose() => c.dispose();
  @override
  void addListener(VoidCallback listener) => c.addListener(listener);
  @override
  void removeListener(VoidCallback listener) => c.removeListener(listener);
}

/// The line of the words being said at [at]: the last one that has started (null before the first).
ScriptLine? lineAt(List<ScriptLine> script, Duration at) {
  final t = at.inMilliseconds / 1000;
  ScriptLine? found;
  for (final l in script) {
    if (l.at <= t) found = l;
  }
  return found;
}

const _speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
const _jump = 10;
const _touch = 44.0;
const _barPad = 8.0;

String _speedLabel(double s) => '${s == s.roundToDouble() ? s.toInt() : s}×';

bool _ended(VideoPlayerValue v) => v.duration > Duration.zero && v.position >= v.duration - const Duration(milliseconds: 250) && !v.isPlaying;

/// True while a text field has the keyboard: keys then belong to it.
bool _typing() {
  final c = FocusManager.instance.primaryFocus?.context;
  return c != null && (c.widget is EditableText || c.findAncestorWidgetOfExactType<EditableText>() != null);
}

/// Plays one lesson video. [load] fetches its bytes (null when not on the device and offline);
/// [cacheDir] is where the app keeps played videos (system temp when left out); [title] names the video on
/// the thumbnail when it has no poster (its description is used otherwise); [open] starts the player (tests).
class LessonPlayer extends StatefulWidget {
  const LessonPlayer({super.key, required this.load, required this.lesson, required this.video, this.poster, this.cacheDir, this.title, this.open = openPlayer});
  final MediaLoader load;
  final String lesson;
  final Media video;
  final Media? poster;
  final String? cacheDir;
  final String? title;
  final PlayerOpener open;

  @override
  State<LessonPlayer> createState() => _LessonPlayerState();
}

class _LessonPlayerState extends State<LessonPlayer> with WidgetsBindingObserver {
  PlayerHandle? _c;
  bool _loading = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _c?.pause();
  }

  @override
  void deactivate() {
    _c?.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c?.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    setState(() {
      _loading = true;
      _note = null;
    });
    final b = await widget.load(widget.lesson, widget.video.id);
    if (!mounted) return;
    if (b == null) {
      setState(() {
        _loading = false;
        _note = 'The video needs the internet the first time.';
      });
      return;
    }
    try {
      final c = await widget.open(widget.video, b, widget.cacheDir);
      if (!mounted) {
        await c.dispose();
        return;
      }
      await c.play();
      setState(() {
        _c = c;
        _loading = false;
      });
    } catch (e) {
      // no player for this platform, or a system library missing: hand it to the device's player
      final opened = await openInSystemPlayer(e is PlayerFailed ? e.path : null);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _note = opened ? 'Opened in your video player.' : 'This device can\'t play the video.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final maxH = MediaQuery.sizeOf(context).height * 0.7;
    if (c != null) {
      final ratio = c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9;
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: AspectRatio(
            aspectRatio: ratio,
            child: _Screen(player: c, script: widget.video.script, onFull: () => _full(c)),
          ),
        ),
      );
    }
    final v = widget.video;
    final ratio = (v.width != null && v.height != null && v.height! > 0) ? v.width! / v.height! : 16 / 9;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: AspectRatio(
          aspectRatio: ratio,
          child: Thumbnail(
            load: widget.load,
            lesson: widget.lesson,
            video: v,
            poster: widget.poster,
            title: widget.title ?? VideoTitle.of(context),
            loading: _loading,
            note: _note,
            onPlay: _loading ? null : _play,
          ),
        ),
      ),
    );
  }

  Future<void> _full(PlayerHandle c) async {
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => _FullScreen(player: c, script: widget.video.script),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    if (mounted) setState(() {});
  }
}

/// The video before it plays: its poster, or when it has none a designed tile in the brand colours (the title,
/// a play button, the length); with a "With voice" mark when it has a narration. Fills the box it is given.
class Thumbnail extends StatelessWidget {
  const Thumbnail({super.key, required this.load, required this.lesson, required this.video, this.poster, this.title, this.loading = false, this.note, this.onPlay});
  final MediaLoader load;
  final String lesson;
  final Media video;
  final Media? poster;
  final String? title;
  final bool loading;
  final String? note;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final secs = video.seconds;
    final name = (title ?? video.alt ?? '').trim();
    final hasPoster = poster != null;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPoster)
            ContentImage(load: load, lesson: lesson, media: poster!, zoom: false)
          else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Ex.ink, Ex.ink2]),
              ),
            ),
          if (!hasPoster) ...[
            Positioned(right: -40, top: -40, child: _Disc(150, Ex.teal.withValues(alpha: 0.22))),
            Positioned(left: -30, bottom: -50, child: _Disc(120, Ex.teal.withValues(alpha: 0.12))),
          ],
          if (hasPoster) Container(color: Colors.black26),
          if (!hasPoster && name.isNotEmpty)
            Positioned(
              left: 14,
              right: 14,
              top: 12,
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Ex.heading(size: 16, weight: FontWeight.w800, color: Colors.white),
              ),
            ),
          Center(
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPlay,
                child: Tooltip(
                  message: 'Play',
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: loading
                        ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(strokeWidth: 2.5))
                        : const Icon(LucideIcons.play, color: Ex.ink, size: 26),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Row(
              children: [
                if (video.narrated) Flexible(child: const _Pill('With voice', icon: LucideIcons.mic)),
                const Spacer(),
                if (secs != null) _Pill(_clock(Duration(seconds: secs))),
              ],
            ),
          ),
          if (note != null) Positioned(left: 10, right: 10, top: 10, child: Center(child: _Pill(note!))),
        ],
      ),
    );
  }
}

class _Disc extends StatelessWidget {
  const _Disc(this.size, this.color);
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

String _clock(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '${d.inMinutes}:$s';
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.icon});
  final String text;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 13, color: Ex.teal), const SizedBox(width: 5)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}

/// A control the size of a finger: an icon (or any child) in at least 44 x 44.
class _Btn extends StatelessWidget {
  const _Btn({required this.tip, required this.onTap, this.icon, this.child, this.size = _touch});
  final String tip;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? child;
  final double size;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      minimumSize: Size(size, size),
      fixedSize: Size(size, size),
      padding: EdgeInsets.zero,
      foregroundColor: Colors.white,
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    icon: child ?? Icon(icon, size: 22),
  );
}

/// An arrow with the seconds in it.
class _Jump extends StatelessWidget {
  const _Jump(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Icon(icon, size: 28),
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text('$_jump', style: Ex.text(size: 9, weight: FontWeight.w800, color: Colors.white)),
      ),
    ],
  );
}

/// The playing video with its controls: tap shows them, they hide after a few seconds of playing.
class _Screen extends StatefulWidget {
  const _Screen({required this.player, this.script = const [], this.onFull, this.full = false});
  final PlayerHandle player;
  final List<ScriptLine> script;
  final VoidCallback? onFull;
  final bool full;
  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  bool _shown = true;
  bool _words = false;
  Duration? _scrub;
  String? _flash;
  double _flashSide = 0;
  double _tapX = 0;
  double _volume = 1;
  Timer? _hide, _flashTimer;
  final _node = FocusNode(debugLabel: 'lesson player');

  PlayerHandle get c => widget.player;

  @override
  void initState() {
    super.initState();
    c.addListener(_tick);
    _later();
    // Keys work at once, unless somebody is typing in a field.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_typing()) _node.requestFocus();
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    _flashTimer?.cancel();
    c.removeListener(_tick);
    _node.dispose();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    // A player can report from inside a frame (when the page is being taken down, it is paused): wait for the next.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  void _later() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && c.value.isPlaying && _scrub == null) setState(() => _shown = false);
    });
  }

  void _show() {
    setState(() => _shown = true);
    _later();
  }

  void _toggle() {
    final v = c.value;
    if (v.isPlaying) {
      c.pause();
    } else {
      if (_ended(v) || (v.duration > Duration.zero && v.position >= v.duration)) c.seekTo(Duration.zero);
      c.play();
    }
    _show();
  }

  void _skip(int seconds, {double side = 0}) {
    final v = c.value;
    var to = v.position + Duration(seconds: seconds);
    if (to < Duration.zero) to = Duration.zero;
    if (v.duration > Duration.zero && to > v.duration) to = v.duration;
    c.seekTo(to);
    setState(() {
      _flash = seconds < 0 ? '−${-seconds} s' : '+$seconds s';
      _flashSide = side;
    });
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _flash = null);
    });
    _later();
  }

  void _mute() {
    final v = c.value.volume;
    if (v > 0) {
      _volume = v;
      c.setVolume(0);
    } else {
      c.setVolume(_volume > 0 ? _volume : 1);
    }
    _show();
  }

  void _doubleTap(double width) {
    final x = _tapX;
    if (x < width / 3) {
      _skip(-_jump, side: -1);
    } else if (x > width * 2 / 3) {
      _skip(_jump, side: 1);
    } else {
      _toggle();
    }
  }

  void _leave() {
    if (widget.full) {
      Navigator.of(context).maybePop();
    } else {
      widget.onFull?.call();
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (_typing()) return KeyEventResult.ignored;
    final h = HardwareKeyboard.instance;
    if (h.isControlPressed || h.isMetaPressed || h.isAltPressed) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.space) {
      if (e is KeyRepeatEvent) return KeyEventResult.handled;
      _toggle();
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _skip(-_jump, side: -1);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _skip(_jump, side: 1);
    } else if (k == LogicalKeyboardKey.keyM) {
      _mute();
    } else if (k == LogicalKeyboardKey.keyF) {
      if (e is KeyRepeatEvent) return KeyEventResult.handled;
      _leave();
    } else if (k == LogicalKeyboardKey.escape && widget.full) {
      _leave();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final v = c.value;
    final ended = _ended(v);
    final shown = _shown || !v.isPlaying || _scrub != null;
    final line = _words && widget.script.isNotEmpty ? lineAt(widget.script, v.position) : null;
    final shownTime = _scrub ?? v.position;
    return Focus(
      focusNode: _node,
      onKeyEvent: _key,
      child: MouseRegion(
        onHover: (_) => _show(),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 520;
            return MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                    ColoredBox(color: Colors.black, child: c.view()),
                    // Taps on the picture itself (the buttons are above it, so they act at once): tap shows the
                    // controls or pauses, a double tap on the left or right side jumps.
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) {
                          _tapX = d.localPosition.dx;
                          _node.requestFocus();
                        },
                        onDoubleTapDown: (d) => _tapX = d.localPosition.dx,
                        onDoubleTap: () => _doubleTap(box.maxWidth),
                        onTap: shown ? _toggle : _show,
                      ),
                    ),
                    if (_flash != null)
                      IgnorePointer(
                        child: Align(
                          alignment: Alignment(_flashSide * 0.6, 0),
                          child: _Pill(_flash!),
                        ),
                      ),
                    if (line != null && line.say.trim().isNotEmpty)
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: shown ? (wide ? 52 : 96) : 10,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                line.say,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: Ex.text(size: 14, weight: FontWeight.w600, color: Colors.white, height: 1.3),
                              ),
                            ),
                          ),
                        ),
                      ),
                    IgnorePointer(
                      ignoring: !shown,
                      child: AnimatedOpacity(
                        opacity: shown ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54], stops: [0.5, 1]),
                                ),
                              ),
                            ),
                            Column(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: FittedBox(fit: BoxFit.scaleDown, child: _centre(v, ended)),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(8, 0, 4, 0),
                                  child: wide ? _wideBar(v, shownTime) : _narrowBar(v, shownTime),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (v.isBuffering)
                      IgnorePointer(
                        child: Center(
                          child: Semantics(
                            label: 'Buffering',
                            child: SizedBox(width: 40, height: 40, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
                          ),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Back 10, play / pause (Replay at the end), forward 10.
  Widget _centre(VideoPlayerValue v, bool ended) {
    final busy = v.isBuffering && v.isPlaying;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Btn(tip: 'Back $_jump seconds', size: 48, onTap: () => _skip(-_jump), child: const _Jump(LucideIcons.rotateCcw)),
        const SizedBox(width: 10),
        if (ended)
          FilledButton.icon(
            onPressed: _toggle,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52), backgroundColor: Colors.white, foregroundColor: Ex.ink),
            icon: const Icon(LucideIcons.rotateCcw, size: 20),
            label: const Text('Replay'),
          )
        else
          Opacity(
            opacity: busy ? 0 : 1,
            child: IconButton(
              tooltip: v.isPlaying ? 'Pause' : 'Play',
              style: IconButton.styleFrom(
                backgroundColor: Colors.black38,
                foregroundColor: Colors.white,
                fixedSize: const Size(56, 56),
                minimumSize: const Size(56, 56),
                padding: EdgeInsets.zero,
              ),
              onPressed: busy ? null : _toggle,
              icon: Icon(v.isPlaying ? LucideIcons.pause : LucideIcons.play, size: 30),
            ),
          ),
        const SizedBox(width: 10),
        _Btn(tip: 'Forward $_jump seconds', size: 48, onTap: () => _skip(_jump), child: const _Jump(LucideIcons.rotateCw)),
      ],
    );
  }

  Widget _time(VideoPlayerValue v, Duration at) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      '${_clock(at)} / ${_clock(v.duration)}',
      style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white),
    ),
  );

  Widget _bar(VideoPlayerValue v) => _Bar(
    position: v.position,
    duration: v.duration,
    buffered: v.buffered.isEmpty ? Duration.zero : v.buffered.last.end,
    onScrub: (d) => setState(() => _scrub = d),
    onSeek: (d) {
      c.seekTo(d);
      setState(() => _scrub = null);
      _later();
    },
  );

  List<Widget> _tools(VideoPlayerValue v) => [
    PopupMenuButton<double>(
      tooltip: 'Speed',
      initialValue: v.playbackSpeed,
      onSelected: (s) {
        c.setPlaybackSpeed(s);
        _show();
      },
      itemBuilder: (_) => [
        for (final s in _speeds)
          PopupMenuItem<double>(
            value: s,
            height: _touch,
            child: Text(_speedLabel(s), style: Ex.text(weight: s == v.playbackSpeed ? FontWeight.w800 : FontWeight.w400)),
          ),
      ],
      child: SizedBox(
        width: _touch,
        height: _touch,
        child: Center(
          child: Text(_speedLabel(v.playbackSpeed), style: Ex.text(size: 13, weight: FontWeight.w700, color: Colors.white)),
        ),
      ),
    ),
    _Btn(tip: v.volume > 0 ? 'Mute' : 'Unmute', onTap: _mute, icon: v.volume > 0 ? LucideIcons.volume2 : LucideIcons.volumeX),
    if (widget.script.isNotEmpty)
      _Btn(
        tip: _words ? 'Hide words' : 'Show words',
        onTap: () {
          setState(() => _words = !_words);
          _show();
        },
        icon: _words ? LucideIcons.captions : LucideIcons.captionsOff,
      ),
    _Btn(tip: widget.full ? 'Exit' : 'Fullscreen', onTap: _leave, icon: widget.full ? LucideIcons.minimize : LucideIcons.maximize),
  ];

  Widget _narrowBar(VideoPlayerValue v, Duration at) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _bar(v),
      Row(children: [Expanded(child: _time(v, at)), ..._tools(v)]),
    ],
  );

  Widget _wideBar(VideoPlayerValue v, Duration at) => Row(
    children: [
      SizedBox(width: 120, child: _time(v, at)),
      Expanded(child: _bar(v)),
      ..._tools(v),
    ],
  );
}

/// The progress bar: tap or drag to move; a 44 px high touch area around a thin line.
class _Bar extends StatefulWidget {
  const _Bar({required this.position, required this.duration, required this.buffered, required this.onScrub, required this.onSeek});
  final Duration position, duration, buffered;
  final ValueChanged<Duration?> onScrub;
  final ValueChanged<Duration> onSeek;
  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  double? _drag; // 0..1 while a finger is on it

  double _frac(Duration d) => widget.duration.inMilliseconds <= 0 ? 0 : (d.inMilliseconds / widget.duration.inMilliseconds).clamp(0.0, 1.0);

  Duration _at(double f) => Duration(milliseconds: (widget.duration.inMilliseconds * f.clamp(0.0, 1.0)).round());

  void _move(double x, double width) {
    final f = ((x - _barPad) / (width - _barPad * 2)).clamp(0.0, 1.0);
    setState(() => _drag = f);
    widget.onScrub(_at(f));
  }

  void _end() {
    final f = _drag;
    setState(() => _drag = null);
    if (f != null) widget.onSeek(_at(f));
  }

  @override
  Widget build(BuildContext context) {
    final now = _drag ?? _frac(widget.position);
    return Semantics(
      slider: true,
      label: 'Progress',
      value: '${_clock(_at(now))} of ${_clock(widget.duration)}',
      increasedValue: _clock(_at(_frac(widget.position + const Duration(seconds: _jump)))),
      decreasedValue: _clock(_at(_frac(widget.position - const Duration(seconds: _jump)))),
      onIncrease: () => widget.onSeek(_at(_frac(widget.position + const Duration(seconds: _jump)))),
      onDecrease: () => widget.onSeek(_at(_frac(widget.position - const Duration(seconds: _jump)))),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              _move(d.localPosition.dx, w);
              _end();
            },
            onHorizontalDragStart: (d) => _move(d.localPosition.dx, w),
            onHorizontalDragUpdate: (d) => _move(d.localPosition.dx, w),
            onHorizontalDragEnd: (_) => _end(),
            onHorizontalDragCancel: _end,
            child: SizedBox(
              height: _touch,
              width: double.infinity,
              child: CustomPaint(
                painter: _BarPainter(played: now, buffered: _frac(widget.buffered), dragging: _drag != null),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter({required this.played, required this.buffered, required this.dragging});
  final double played, buffered;
  final bool dragging;
  @override
  void paint(Canvas canvas, Size size) {
    const pad = _barPad;
    final w = size.width - pad * 2, y = size.height / 2, h = dragging ? 6.0 : 4.0;
    RRect bar(double from, double to) => RRect.fromLTRBR(pad + from * w, y - h / 2, pad + to * w, y + h / 2, Radius.circular(h / 2));
    canvas.drawRRect(bar(0, 1), Paint()..color = Colors.white24);
    canvas.drawRRect(bar(0, buffered), Paint()..color = Colors.white38);
    canvas.drawRRect(bar(0, played), Paint()..color = Ex.teal);
    canvas.drawCircle(Offset(pad + played * w, y), dragging ? 9 : 6.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BarPainter o) => o.played != played || o.buffered != buffered || o.dragging != dragging;
}

/// Full screen: black page, the video as large as fits, any orientation; leaves things as they were.
class _FullScreen extends StatefulWidget {
  const _FullScreen({required this.player, this.script = const []});
  final PlayerHandle player;
  final List<ScriptLine> script;
  @override
  State<_FullScreen> createState() => _FullScreenState();
}

class _FullScreenState extends State<_FullScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.player;
    final ratio = c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: _Screen(player: c, script: widget.script, full: true),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: IconButton(
                tooltip: 'Close',
                style: IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white, minimumSize: const Size(_touch, _touch)),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(LucideIcons.x),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

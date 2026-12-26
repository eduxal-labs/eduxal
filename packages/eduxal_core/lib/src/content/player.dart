// A lesson video, shared by the customer app and Console: the poster with a play button, then the video
// plays in place at its own shape (full width, at most ~70% of the screen high), with controls that hide
// while it plays, and a full-screen view. Where the device can't play it (no player for the platform,
// or a missing system library) it opens in the device's own player instead, never a dead box.
// Windows and Linux need a video_player backend registered by the app in main() (the customer app uses fvp).

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:video_player/video_player.dart';

import '../theme.dart';
import 'model.dart';
import 'player_file.dart' if (dart.library.io) 'player_file_io.dart';
import 'views.dart' show ContentImage, MediaLoader;

/// Plays one lesson video. [load] fetches its bytes (null when not on the device and offline);
/// [cacheDir] is where the app keeps played videos (system temp when left out).
class LessonPlayer extends StatefulWidget {
  const LessonPlayer({super.key, required this.load, required this.lesson, required this.video, this.poster, this.cacheDir});
  final MediaLoader load;
  final String lesson;
  final Media video;
  final Media? poster;
  final String? cacheDir;

  @override
  State<LessonPlayer> createState() => _LessonPlayerState();
}

class _LessonPlayerState extends State<LessonPlayer> with WidgetsBindingObserver {
  VideoPlayerController? _c;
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
    String? path;
    VideoPlayerController? c;
    try {
      final got = await videoController(widget.video, b, widget.cacheDir);
      c = got.$1;
      path = got.$2;
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      await c.play();
      setState(() {
        _c = c;
        _loading = false;
      });
    } catch (_) {
      // no player for this platform, or a system library missing: hand it to the device's player
      unawaited(c?.dispose());
      final opened = await openInSystemPlayer(path);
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
            child: _Screen(controller: c, onFull: () => _full(c)),
          ),
        ),
      );
    }
    final v = widget.video;
    final ratio = (v.width != null && v.height != null && v.height! > 0) ? v.width! / v.height! : 16 / 9;
    final secs = v.seconds;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: AspectRatio(
          aspectRatio: ratio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.poster != null) ContentImage(load: widget.load, lesson: widget.lesson, media: widget.poster!, zoom: false) else Container(color: Ex.ink),
              Container(color: Colors.black26),
              Center(
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _loading ? null : _play,
                    child: Tooltip(
                      message: 'Play',
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: _loading
                            ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(strokeWidth: 2.5))
                            : const Icon(LucideIcons.play, color: Ex.ink, size: 26),
                      ),
                    ),
                  ),
                ),
              ),
              if (secs != null) Positioned(right: 10, bottom: 10, child: _Pill(_clock(Duration(seconds: secs)))),
              if (_note != null) Positioned(left: 10, right: 10, top: 10, child: Center(child: _Pill(_note!))),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _full(VideoPlayerController c) async {
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => _FullScreen(controller: c),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    if (mounted) setState(() {});
  }
}

String _clock(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
    child: Text(
      text,
      style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white),
    ),
  );
}

/// The playing video with its controls: tap shows them, they hide after a few seconds of playing.
class _Screen extends StatefulWidget {
  const _Screen({required this.controller, this.onFull, this.full = false});
  final VideoPlayerController controller;
  final VoidCallback? onFull;
  final bool full;
  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  bool _shown = true;
  Timer? _hide;

  VideoPlayerController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_tick);
    _later();
  }

  @override
  void dispose() {
    _hide?.cancel();
    c.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  void _later() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && c.value.isPlaying) setState(() => _shown = false);
    });
  }

  void _show() {
    setState(() => _shown = true);
    _later();
  }

  void _toggle() {
    if (c.value.isPlaying) {
      c.pause();
    } else {
      if (c.value.position >= c.value.duration && c.value.duration > Duration.zero) c.seekTo(Duration.zero);
      c.play();
    }
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final v = c.value;
    final shown = _shown || !v.isPlaying;
    return MouseRegion(
      onHover: (_) => _show(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: shown ? _toggle : _show,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Colors.black, child: VideoPlayer(c)),
            IgnorePointer(
              ignoring: !shown,
              child: AnimatedOpacity(
                opacity: shown ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54], stops: [0.6, 1]),
                      ),
                    ),
                    Center(
                      child: IconButton(
                        tooltip: v.isPlaying ? 'Pause' : 'Play',
                        iconSize: 34,
                        style: IconButton.styleFrom(backgroundColor: Colors.black38, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)),
                        onPressed: _toggle,
                        icon: Icon(v.isPlaying ? LucideIcons.pause : LucideIcons.play),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      right: 4,
                      bottom: 4,
                      child: Row(
                        children: [
                          Text(
                            '${_clock(v.position)} / ${_clock(v.duration)}',
                            style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 18,
                              child: VideoProgressIndicator(
                                c,
                                allowScrubbing: true,
                                padding: const EdgeInsets.symmetric(vertical: 7),
                                colors: const VideoProgressColors(playedColor: Ex.teal, bufferedColor: Colors.white38, backgroundColor: Colors.white24),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: widget.full ? 'Exit' : 'Fullscreen',
                            color: Colors.white,
                            iconSize: 20,
                            onPressed: widget.full ? () => Navigator.of(context).maybePop() : widget.onFull,
                            icon: Icon(widget.full ? LucideIcons.minimize : LucideIcons.maximize),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full screen: black page, the video as large as fits, any orientation; leaves things as they were.
class _FullScreen extends StatefulWidget {
  const _FullScreen({required this.controller});
  final VideoPlayerController controller;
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
    final c = widget.controller;
    final ratio = c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: _Screen(controller: c, full: true),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: IconButton(
                tooltip: 'Close',
                style: IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white),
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

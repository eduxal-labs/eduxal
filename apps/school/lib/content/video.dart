// Lesson videos in the app: plays in place on Android, iOS and macOS (video_player); elsewhere the
// file opens in the device's own player. Kept for offline use once fetched.

import 'dart:io';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../session.dart';
import 'store.dart';

/// A lesson video: its poster with a play button; plays in place where the platform can, else
/// opens in the device's player.
class ContentVideo extends StatefulWidget {
  const ContentVideo({super.key, required this.store, required this.lesson, required this.media, this.poster});
  final ContentStore store;
  final String lesson;
  final Media media;
  final Media? poster;
  @override
  State<ContentVideo> createState() => _ContentVideoState();
}

class _ContentVideoState extends State<ContentVideo> {
  VideoPlayerController? _c;
  bool _loading = false;

  bool get _inPlace => Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  Future<void> _play() async {
    setState(() => _loading = true);
    final b = await widget.store.media(widget.lesson, widget.media.id);
    if (!mounted) return;
    if (b == null) {
      setState(() => _loading = false);
      toast('The video needs the internet the first time.', bad: true);
      return;
    }
    final ext = widget.media.type.endsWith('webm') ? 'webm' : 'mp4';
    final f = File('${session.dir}/content/video-${widget.media.id}.$ext');
    if (!await f.exists()) await f.writeAsBytes(b);
    if (!_inPlace) {
      setState(() => _loading = false);
      await launchUrl(Uri.file(f.path));
      return;
    }
    final c = VideoPlayerController.file(f);
    await c.initialize();
    await c.play();
    if (!mounted) return c.dispose();
    setState(() {
      _c = c;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c != null) {
      return AspectRatio(
        aspectRatio: c.value.aspectRatio,
        child: GestureDetector(
          onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              VideoPlayer(c),
              VideoProgressIndicator(c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Ex.teal)),
            ],
          ),
        ),
      );
    }
    final secs = widget.media.seconds;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.poster != null) ContentImage(load: widget.store.media, lesson: widget.lesson, media: widget.poster!) else Container(color: Ex.ink),
          Container(color: Colors.black26),
          Center(
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _loading ? null : _play,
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
          if (secs != null)
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
                  style: Ex.text(size: 12, weight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

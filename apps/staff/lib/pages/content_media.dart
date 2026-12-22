// Lesson media: images and videos uploaded to a lesson (shared by its questions), shown in lesson blocks and
// question figures. Files never change (design/content-format.md), so bytes are cached by id.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import 'curriculum_files.dart' show fileSize;

/// The lesson whose media the content below shows (a question's lesson for questions).
class MediaScope extends InheritedWidget {
  const MediaScope({super.key, required this.lesson, required super.child});
  final String? lesson;
  static String? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<MediaScope>()?.lesson;
  @override
  bool updateShouldNotify(MediaScope old) => old.lesson != lesson;
}

const _imageTypes = {'png': 'image/png', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'webp': 'image/webp', 'gif': 'image/gif', 'svg': 'image/svg+xml'};
const _videoTypes = {'mp4': 'video/mp4', 'webm': 'video/webm'};
const _maxImage = 10 * 1024 * 1024, _maxVideo = 100 * 1024 * 1024;

/// Picks an image (or a video) and uploads it to the lesson. Answers (id, info for the content's media map),
/// or null when cancelled. Throws a readable message when the file can't be used.
Future<(String, Json)?> pickMedia(String lesson, {required bool video}) async {
  final types = video ? _videoTypes : _imageTypes;
  FilePickerResult? r;
  try {
    r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: types.keys.toList(), withData: true);
  } catch (_) {
    throw 'Could not open the file picker here.';
  }
  final f = r?.files.firstOrNull;
  if (f == null) return null;
  final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
  if (bytes == null || bytes.isEmpty) throw 'That file is empty.';
  final ext = (f.extension ?? f.name.split('.').last).toLowerCase();
  final mime = types[ext];
  if (mime == null) throw 'Pick ${video ? 'an MP4 or WebM video' : 'a PNG, JPEG, WebP, GIF or SVG image'}.';
  if (bytes.length > (video ? _maxVideo : _maxImage)) throw video ? 'A video can be at most 100 MB.' : 'An image can be at most 10 MB.';
  final up = await api.uploadMedia(lesson, bytes, mime);
  final id = up.str('id');
  final info = <String, dynamic>{'kind': up.s('kind') ?? (video ? 'video' : 'image'), 'type': up.s('type') ?? mime, 'size': up.n('size') ?? bytes.length};
  if (!video && mime != 'image/svg+xml') {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      info['width'] = frame.image.width;
      info['height'] = frame.image.height;
      frame.image.dispose();
    } catch (_) {}
  }
  return (id, info);
}

/// One image from the lesson's media, keeping its shape while it loads.
class MediaImage extends StatelessWidget {
  const MediaImage({super.key, required this.id, this.info, this.maxHeight = 420, this.fit = BoxFit.contain});
  final String id;
  final Json? info;
  final double maxHeight;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final lesson = MediaScope.of(context);
    final w = info?.n('width'), h = info?.n('height');
    final ratio = w != null && h != null && w > 0 && h > 0 ? w / h : 4 / 3;
    final alt = info?.s('alt') ?? '';
    Widget box(Widget child) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: AspectRatio(aspectRatio: ratio, child: child),
    );
    if (lesson == null) return box(const _Missing('Image'));
    return Semantics(
      image: true,
      label: alt.isEmpty ? null : alt,
      child: FutureBuilder<Uint8List>(
        future: api.media(lesson, id),
        builder: (context, snap) {
          if (snap.hasError) return box(const _Missing('Image could not be loaded'));
          if (!snap.hasData) return box(const ColoredBox(color: Ex.paper3));
          final bytes = snap.data!;
          if (info?.s('type') == 'image/svg+xml') return box(SvgPicture.memory(bytes, fit: fit));
          return box(Image.memory(bytes, fit: fit, gaplessPlayback: true, errorBuilder: (_, _, _) => const _Missing('Image could not be shown')));
        },
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(12)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.imageOff, color: Ex.muted),
        const SizedBox(height: 6),
        Text(text, style: Ex.mutedSmall),
      ],
    ),
  );
}

String seconds(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

/// A video: its cover (or a dark tile) with a play button; tapping opens it in the device's player.
class MediaVideo extends StatefulWidget {
  const MediaVideo({super.key, required this.id, this.info, this.media = const {}});
  final String id;
  final Json? info;
  final Map<String, Json> media;
  @override
  State<MediaVideo> createState() => _MediaVideoState();
}

class _MediaVideoState extends State<MediaVideo> {
  bool _opening = false;

  Future<void> _open(String lesson) async {
    setState(() => _opening = true);
    try {
      final bytes = await api.media(lesson, widget.id);
      final ext = widget.info?.s('type') == 'video/webm' ? 'webm' : 'mp4';
      final name = 'eduxal-${widget.id}.$ext';
      try {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$name');
        if (!await file.exists() || await file.length() != bytes.length) await file.writeAsBytes(bytes, flush: true);
        if (await launchUrl(Uri.file(file.path))) return;
      } catch (_) {}
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Save the video', fileName: name, bytes: bytes);
      if (path != null) toast('Video saved');
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = MediaScope.of(context);
    final poster = widget.info?.s('poster');
    final secs = widget.info?.n('seconds');
    final size = widget.info?.n('size');
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Material(
          color: Ex.ink,
          child: InkWell(
            onTap: lesson == null || _opening ? null : () => _open(lesson),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (poster != null) MediaImage(id: poster, info: widget.media[poster], fit: BoxFit.cover),
                if (poster != null) const ColoredBox(color: Color(0x55141A4A)),
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: _opening
                        ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(strokeWidth: 2.5))
                        : const Icon(LucideIcons.play, color: Ex.ink, size: 24),
                  ),
                ),
                if (secs != null || size != null)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xAA000000), borderRadius: BorderRadius.circular(6)),
                      child: Text(
                        [if (secs != null) seconds(secs), if (secs == null && size != null) fileSize(size)].join(),
                        style: Ex.text(size: 12, color: Colors.white, weight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Device side of LessonPlayer: the video is kept as a file (offline after the first play) and can open
// in the device's own player when the app can't play it in place.

import 'dart:io';
import 'dart:typed_data';

import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import 'model.dart';

Future<(VideoPlayerController, String?)> videoController(Media video, Uint8List bytes, String? dir) async {
  final folder = Directory(dir ?? '${Directory.systemTemp.path}/eduxal-videos');
  if (!await folder.exists()) await folder.create(recursive: true);
  final ext = video.type.endsWith('webm') ? 'webm' : 'mp4';
  final f = File('${folder.path}/video-${video.id}.$ext');
  if (!await f.exists() || await f.length() != bytes.length) await f.writeAsBytes(bytes, flush: true);
  return (VideoPlayerController.file(f), f.path);
}

Future<bool> openInSystemPlayer(String? path) async {
  if (path == null) return false;
  try {
    return await launchUrl(Uri.file(path));
  } catch (_) {
    return false;
  }
}

// Web side of LessonPlayer: no files; the video plays from its bytes, and there is no system player.

import 'dart:typed_data';

import 'package:video_player/video_player.dart';

import 'model.dart';

/// The controller for a video's bytes, and the place they were kept (null on the web).
Future<(VideoPlayerController, String?)> videoController(Media video, Uint8List bytes, String? dir) async =>
    (VideoPlayerController.networkUrl(Uri.dataFromBytes(bytes, mimeType: video.type)), null);

/// Opens a kept video in the device's own player; false when there is none.
Future<bool> openInSystemPlayer(String? path) async => false;

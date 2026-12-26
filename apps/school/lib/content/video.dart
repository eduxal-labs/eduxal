// Lesson videos in the app: the shared core LessonPlayer (plays in place on every platform: video_player
// on Android, iOS and macOS, fvp on Windows and Linux, registered in main), fetched through the
// content store and kept under the app's folder for offline use.

import 'package:eduxal_core/content.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../session.dart';
import 'store.dart';

/// A lesson video: its poster with a play button, then the player.
class ContentVideo extends StatelessWidget {
  const ContentVideo({super.key, required this.store, required this.lesson, required this.media, this.poster});
  final ContentStore store;
  final String lesson;
  final Media media;
  final Media? poster;

  @override
  Widget build(BuildContext context) => LessonPlayer(load: store.media, lesson: lesson, video: media, poster: poster, cacheDir: '${session.dir}/content');
}

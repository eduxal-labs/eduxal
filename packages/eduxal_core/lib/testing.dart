/// A stand-in for a playing video, for tests of screens that use the lesson player (no platform needed).
library;

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import 'content.dart';

class FakePlayer extends ChangeNotifier implements PlayerHandle {
  FakePlayer({Duration duration = const Duration(seconds: 60), bool playing = false})
    : value = VideoPlayerValue(duration: duration, size: const Size(1280, 720), isInitialized: true, isPlaying: playing);

  @override
  VideoPlayerValue value;

  /// What was asked of it, in order: 'play', 'pause', 'seek 10.0', 'speed 1.5', 'volume 0.0'.
  final calls = <String>[];
  bool disposed = false;

  void set(VideoPlayerValue v) {
    value = v;
    notifyListeners();
  }

  /// The player moves on by itself: playing, at [seconds].
  void at(double seconds) => set(value.copyWith(position: Duration(milliseconds: (seconds * 1000).round())));

  @override
  Future<void> play() async {
    calls.add('play');
    set(value.copyWith(isPlaying: true));
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    set(value.copyWith(isPlaying: false));
  }

  @override
  Future<void> seekTo(Duration position) async {
    calls.add('seek ${position.inMilliseconds / 1000}');
    set(value.copyWith(position: position));
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    calls.add('speed $speed');
    set(value.copyWith(playbackSpeed: speed));
  }

  @override
  Future<void> setVolume(double volume) async {
    calls.add('volume $volume');
    set(value.copyWith(volume: volume));
  }

  @override
  Widget view() => const SizedBox.expand(key: Key('picture'));

  @override
  Future<void> dispose() async {
    disposed = true;
    super.dispose();
  }
}

// The microphone for Record voice. The page talks to VoiceMic only, so tests use a fake; RecordMic is the
// `record` package (AAC-LC in an MP4/M4A file, 48 kHz, mono, noise suppression and automatic gain on where
// the platform has them, echo cancellation off so the voice is not thinned).
//
// Where it can record: Android, iOS, macOS and Windows (built in); Linux (needs parecord, pactl and ffmpeg
// installed); the browser when its MediaRecorder writes AAC in MP4 (Chrome and Edge, Safari; not Firefox).

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:record/record.dart';

import 'take_bytes.dart';

/// Why the microphone cannot be used.
enum MicProblem {
  /// The person (or the system) refused it.
  denied,

  /// No microphone, or it could not be started.
  missing,

  /// This browser or device cannot record AAC in MP4.
  unsupported,
}

class MicException implements Exception {
  const MicException(this.problem);
  final MicProblem problem;
  @override
  String toString() => 'MicException($problem)';
}

/// The plain words for each problem.
String micMessage(MicProblem p) => switch (p) {
  MicProblem.denied =>
    'The microphone is blocked. Allow it for Console (in a browser: the lock icon next to the address; in the app: the system privacy settings for the microphone), then try again.',
  MicProblem.missing => 'No microphone was found, or it could not be started. Plug one in or turn it on, then try again.',
  MicProblem.unsupported => 'This browser cannot record the voice in the format Eduxal needs. Use Chrome or Edge, or the Eduxal Console app.',
};

abstract class VoiceMic {
  /// Can this device record AAC in MP4 at all? (No permission asked.)
  Future<bool> supported();

  /// Asks for the microphone if needed. Throws [MicException].
  Future<void> prepare();

  /// Starts one take. Throws [MicException].
  Future<void> start();

  /// How loud it is now, 0 to 1, while a take runs.
  Stream<double> get level;

  /// Ends the take: its bytes (AAC in MP4/M4A).
  Future<Uint8List> stop();

  /// Throws the take away.
  Future<void> cancel();
  Future<void> dispose();
}

class RecordMic implements VoiceMic {
  final _r = AudioRecorder();
  final _level = StreamController<double>.broadcast();
  StreamSubscription<Amplitude>? _amp;

  static const config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    sampleRate: 48000,
    numChannels: 1,
    bitRate: 96000,
    autoGain: true,
    echoCancel: false,
    noiseSuppress: true,
  );

  @override
  Future<bool> supported() async {
    try {
      return await _r.isEncoderSupported(AudioEncoder.aacLc);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> prepare() async {
    if (!await supported()) throw const MicException(MicProblem.unsupported);
    try {
      if (!await _r.hasPermission()) throw const MicException(MicProblem.denied);
      final devices = await _r.listInputDevices();
      if (devices.isEmpty) throw const MicException(MicProblem.missing);
    } on MicException {
      rethrow;
    } catch (_) {
      throw const MicException(MicProblem.missing);
    }
  }

  @override
  Future<void> start() async {
    try {
      await _r.start(config, path: await newTakePath());
    } catch (_) {
      throw const MicException(MicProblem.missing);
    }
    _amp = _r.onAmplitudeChanged(const Duration(milliseconds: 80)).listen((a) {
      // dBFS: -60 or quieter is silence, 0 is the loudest
      _level.add(math.max(0, math.min(1, (a.current + 60) / 60)));
    }, onError: (_) {});
  }

  @override
  Stream<double> get level => _level.stream;

  @override
  Future<Uint8List> stop() async {
    await _amp?.cancel();
    _amp = null;
    final path = await _r.stop();
    if (path == null || path.isEmpty) throw const MicException(MicProblem.missing);
    return readTake(path);
  }

  @override
  Future<void> cancel() async {
    await _amp?.cancel();
    _amp = null;
    try {
      await _r.cancel();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await cancel();
    await _level.close();
    await _r.dispose();
  }
}

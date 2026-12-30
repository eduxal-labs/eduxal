import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Where a new take is written (the browser needs no path).
Future<String> newTakePath() async {
  final dir = await getTemporaryDirectory();
  return '${dir.path}${Platform.pathSeparator}eduxal-voice-${DateTime.now().microsecondsSinceEpoch}.m4a';
}

/// The bytes of a finished take; the file is deleted after reading.
Future<Uint8List> readTake(String path) async {
  final f = File(path);
  try {
    return await f.readAsBytes();
  } finally {
    try {
      await f.delete();
    } catch (_) {}
  }
}

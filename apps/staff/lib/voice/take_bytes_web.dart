import 'dart:typed_data';

import 'package:http/http.dart' as http;

Future<String> newTakePath() async => '';

/// The bytes behind the blob address the browser gave for a take.
Future<Uint8List> readTake(String url) => http.readBytes(Uri.parse(url));

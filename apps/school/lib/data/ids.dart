// 12-byte ObjectId-style ids: raw bytes in SQLite and on the wire, 24-char hex on screen and in the
// System API. Ids made on the device (rows created offline) use the same layout as the server:
// 4-byte seconds, 5 random bytes fixed per install, 3-byte counter.

import 'dart:math';
import 'dart:typed_data';

String hexOf(Object? v) {
  if (v is String) return v.toLowerCase();
  if (v is! List<int>) return '';
  final b = StringBuffer();
  for (final x in v) {
    b.write(x.toRadixString(16).padLeft(2, '0'));
  }
  return b.toString();
}

Uint8List bytesOf(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

bool sameId(Object? a, Object? b) => hexOf(a) == hexOf(b) && hexOf(a).isNotEmpty;

final _rand = Random.secure();
final _machine = Uint8List.fromList(List.generate(5, (_) => _rand.nextInt(256)));
var _counter = _rand.nextInt(0xFFFFFF);

Uint8List newId() {
  final b = Uint8List(12);
  final s = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  b[0] = s >> 24 & 0xFF;
  b[1] = s >> 16 & 0xFF;
  b[2] = s >> 8 & 0xFF;
  b[3] = s & 0xFF;
  b.setRange(4, 9, _machine);
  _counter = (_counter + 1) & 0xFFFFFF;
  b[9] = _counter >> 16 & 0xFF;
  b[10] = _counter >> 8 & 0xFF;
  b[11] = _counter & 0xFF;
  return b;
}

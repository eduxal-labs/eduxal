import 'dart:typed_data';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/sync/frames.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('up frame header is 12 raw bytes then the args', () {
    final f = upFrame(Up.action, 0x0102030405060708, 7, 3, [9, 9]);
    expect(f.length, 14);
    expect(f.sublist(0, 12), [1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 7, 3]);
    expect(f.sublist(12), [9, 9]);
  });

  test('down frame parses version, kind, seq and body', () {
    final b = Uint8List.fromList([1, Down.ack, 0, 0, 0, 0, 0, 0, 1, 0, 42]);
    final d = DownFrame.parse(b)!;
    expect((d.version, d.kind, d.seq), (1, Down.ack, 256));
    expect(d.body, [42]);
    expect(DownFrame.parse(Uint8List(4)), isNull);
  });

  test('ids are 12 bytes and round-trip through hex', () {
    final id = newId();
    expect(id.length, 12);
    expect(bytesOf(hexOf(id)), id);
  });
}

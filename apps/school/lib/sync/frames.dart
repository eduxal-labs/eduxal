// Binary frames between the device and its school's Durable Object
// (services/school/docs/protocol.md). Bodies are protobuf (proto/sync.proto, proto/actions.proto).
//
// Device -> DO:  version u8 | kind u8 | u64 | resource u8 | action u8 | body
//                kind 0 action: u64 = client change id, body = the action's args message
//                kind 1 resume: u64 = last seq (0 on first sync), resource = action = 0, body = Resume{token}
// DO -> device:  version u8 | kind u8 | seq u64 | body
//                kind 0 changes (Batch), 1 ack (Result), 2 reject (Result), 3 reset, 4 ready (Ready)
// Integers in the header are big-endian.

import 'dart:typed_data';

const protocolVersion = 1;

abstract final class Up {
  static const action = 0;
  static const resume = 1;
}

abstract final class Down {
  static const changes = 0;
  static const ack = 1;
  static const reject = 2;
  static const reset = 3;
  static const ready = 4;
}

Uint8List upFrame(int kind, int u64, int resource, int action, List<int> body) {
  final out = Uint8List(12 + body.length);
  ByteData.sublistView(out)
    ..setUint8(0, protocolVersion)
    ..setUint8(1, kind)
    ..setUint64(2, u64)
    ..setUint8(10, resource)
    ..setUint8(11, action);
  out.setRange(12, out.length, body);
  return out;
}

class DownFrame {
  DownFrame(this.version, this.kind, this.seq, this.body);
  final int version;
  final int kind;
  final int seq;
  final Uint8List body;

  static DownFrame? parse(Uint8List b) {
    if (b.length < 10) return null;
    final d = ByteData.sublistView(b);
    return DownFrame(d.getUint8(0), d.getUint8(1), d.getUint64(2), Uint8List.sublistView(b, 10));
  }
}

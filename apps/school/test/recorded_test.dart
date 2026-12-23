import 'dart:convert';
import 'dart:io';
import 'package:eduxal_school/online/recorded.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the picture on show at each moment, cut out of its pack, fetched once', () async {
    final asked = <String>[];
    final server = await HttpServer.bind('localhost', 0);
    server.listen((r) {
      asked.add(r.uri.path);
      final body = switch (r.uri.pathSegments.last) {
        'index.json' => utf8.encode(jsonEncode({'length': 60000, 'pictures': [[1000, 1000, 0, 3, 0], [6000, 1000, 3, 2, 0], [30000, 30000, 0, 4, 1]]})),
        '1000' => [1, 1, 1, 2, 2],
        _ => [3, 3, 3, 3],
      };
      r.response.add(body);
      r.response.close();
    });
    HttpOverrides.global = null;
    final tape = await Tape.load(Uri.parse('http://localhost:${server.port}/w'));
    expect([for (final t in [0, 999, 1000, 5999, 6000, 29999, 30000, 60000]) tape.at(t)], [-1, -1, 0, 0, 1, 1, 2, 2]);
    expect([await tape.picture(0), await tape.picture(1), await tape.picture(2)], [[1, 1, 1], [2, 2], [3, 3, 3, 3]]);
    expect(asked, ['/w/index.json', '/w/pictures/1000', '/w/pictures/30000']);
    await server.close(force: true);
  });
}

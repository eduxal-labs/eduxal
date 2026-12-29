// A school question written on this device is kept under the name a version file has, questions-{id}-{version}.json, at once, so it can
// be read and printed before the school has it; and a picture is kept as the school's media file.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('keepOwn writes the body at once under the version file name and reads it back', () async {
    final dir = Directory.systemTemp.createTempSync('own');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    session = await Session.open(await TokenStore.open('cache'));
    final store = ContentStore('school1');
    final body = {
      'stem': 'Add 1/2 and 1/4',
      'parts': [
        {'marks': 3, 'answer': '3/4', 'rubric': [{'marks': 3, 'point': 'three quarters'}], 'mistakes': ['2/6']},
      ],
    };
    const id = '6763a1f0a1b2c3d4e5f60090', version = '6763a1f0a1b2c3d4e5f60091';
    await store.keepOwn(id, version, body);
    final f = File('${session.dir}/content/school1/questions-$id-$version.json');
    expect(f.existsSync(), isTrue);
    expect(jsonDecode(f.readAsStringSync()), body);
    expect(f.path.contains('-part'), isFalse, reason: 'staff copy: the whole question, never the student copy');
    // read back through the store as the lists and papers do
    final q = await ContentStore('school1').question(id, version);
    expect(q.stem, 'Add 1/2 and 1/4');
    expect(q.parts.single.rubric.single.point, 'three quarters');
    expect(q.parts.single.mistakes, ['2/6']);
    await store.keepMedia('6763a1f0a1b2c3d4e5f60092', Uint8List.fromList([1, 2, 3]));
    expect(File('${session.dir}/content/school1/media-6763a1f0a1b2c3d4e5f60092').readAsBytesSync(), [1, 2, 3]);
  });
}

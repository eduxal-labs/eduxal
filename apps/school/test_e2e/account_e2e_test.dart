// The account page's calls (name, email, photo, phone, sessions) through the app's own code, against
// a local System API. Not part of `flutter test`: start `wrangler dev --port 8787` in
// services/system (DEV=1) and run from apps/school:
//   flutter test --dart-define=API=http://localhost:8787 test_e2e/account_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/photo.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = String.fromEnvironment('API', defaultValue: 'http://localhost:8787');

final _rand = Random();
String randomPhone() => '+2547${List.generate(8, (_) => _rand.nextInt(10)).join()}';

/// A picture of [w] x [h] px, as PNG.
Future<Uint8List> picture(int w, int h) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..color = const ui.Color(0xFF00695C));
  c.drawCircle(ui.Offset(w / 2, h / 2), h / 3, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
  final img = await rec.endRecording().toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

Future<(int, int)> size(Uint8List png) async {
  final f = await (await ui.instantiateImageCodec(png)).getNextFrame();
  return (f.image.width, f.image.height);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // the test binding answers every request with 400 otherwise
  assert(Uri.parse(base).host == 'localhost', 'local API only');
  late Directory tmp;
  final device = {'name': 'Test phone', 'platform': 1};

  setUpAll(() async {
    tmp = await Directory.systemTemp.createTemp('acct');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tmp.path,
    );
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('test.tokens');
    api = SchoolApi(ApiClient(base: base, tokens: tokens));
    session = await Session.open(tokens);
  });

  tearDownAll(() => tmp.delete(recursive: true));

  test('sign in as a new person with the app\'s calls', () async {
    final phone = randomPhone();
    final code = (await api.login(phone)).str('code');
    expect(code, hasLength(6));
    final v = await api.verify(phone, code, device);
    expect(v['next'], 'setup');
    final r = await api.setup(v.str('setup'), name: 'Amina Yusuf', device: device);
    await session.tokens.set(Tokens.fromJson(r));
    session.setAccount(await api.account());
    expect(session.account.str('name'), 'Amina Yusuf');
    expect(session.account.str('phone'), phone);
  });

  test('edit name and email, and clear the email', () async {
    session.setAccount(await api.updateAccount(name: 'Amina Y. Hassan'));
    final email = 'amina${_rand.nextInt(1 << 30)}@example.com';
    session.setAccount(await api.updateAccount(email: email));
    var a = await api.account();
    expect(a.str('name'), 'Amina Y. Hassan');
    expect(a.str('email'), email);
    expect(session.account.str('name'), 'Amina Y. Hassan');
    session.setAccount(await api.updateAccount(email: null));
    a = await api.account();
    expect(a['email'], isNull);
    expect(session.account['email'], isNull);
  });

  test('a big picture is shrunk to 512 px before upload', () async {
    final big = await picture(1600, 1200);
    final small = await shrinkPhoto(big, max: 512);
    expect(await size(small), (512, 384));
  });

  test('change, show and remove your photo', () async {
    final png = await shrinkPhoto(await picture(900, 900), max: 512);
    expect(await saveMyPhoto(png), isTrue);
    final stamp = session.account['photo'] as int?;
    expect(stamp, isNotNull);
    // kept on the device so it shows offline, and the server has the same bytes
    expect(File('${session.dir}/photos/me-$stamp').readAsBytesSync(), png);
    expect(await api.photo(session.myId), png);
    expect((await api.account())['photo'], stamp);

    await api.deletePhoto();
    session.setAccount({'photo': null});
    expect((await api.account())['photo'], isNull);
  });

  test('change phone number with the code sent to the new number', () async {
    final next = randomPhone();
    final r = await api.changePhone(next);
    expect(r.str('code'), hasLength(6));
    session.setAccount(await api.verifyPhone(next, r.str('code')));
    expect(session.account.str('phone'), next);
    expect((await api.account()).str('phone'), next);
  });

  test('sessions: list them and sign another device out', () async {
    final phone = session.account.str('phone');
    var code = (await api.login(phone)).str('code');
    if (code.isEmpty) {
      await Future<void>.delayed(const Duration(seconds: 61));
      code = (await api.login(phone)).str('code');
    }
    await api.verify(phone, code, {'name': 'Second laptop', 'platform': 3});
    var list = await api.sessions();
    expect(list.length, 2);
    final other = list.firstWhere((d) => d['current'] != true);
    expect(other.str('name'), 'Second laptop');
    await api.revokeSession(other.str('id'));
    list = await api.sessions();
    expect(list.length, 1);
    expect(list.single['current'], isTrue);
  }, timeout: const Timeout(Duration(minutes: 3)));
}

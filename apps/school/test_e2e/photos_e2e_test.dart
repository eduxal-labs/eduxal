// The photo queue against the real school engine on localhost: a receipt on an expense and evidence on a
// discipline case, sent while online, and queued offline and sent after reconnecting; the bytes read back
// equal; refused for a guardian; and a retry after a lost answer (the school answers 409 file_exists) neither
// sends twice nor shows a failure. Needs the engine on localhost:8790, see test_e2e/README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/photos_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, ApiError;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/file_queue.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show base, adminPhone, call, randomPhone, signIn, until, Device;

late String school, student, home;
late Device owner;
late Device guardian;
late SchoolApi guardApi;
final rnd = Random(7);
List<int> b(String hex) => bytesOf(hex);
Uint8List bytes(int n) => Uint8List.fromList([for (var i = 0; i < n; i++) rnd.nextInt(256)]);

Future<void> ok(Device d, String table, String action, dynamic args) async {
  d.sync.act(table, action, args, what: '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code FROM changes ORDER BY rowid DESC LIMIT 1');
  expect(row!['status'] == 3 ? row['code'] : null, isNull, reason: '$table.$action should apply');
}

Future<String> newExpense() async {
  final e = hexOf(newId());
  final cat = owner.sync.db.value('SELECT id FROM categories WHERE name = ?', ['Food']);
  final day = DateTime.now().millisecondsSinceEpoch ~/ 86400000 * 86400000;
  await ok(owner, 'expenses', 'post', ExpensesPost(id: b(e), category: cat as List<int>, day: Int64(day), amount: Int64(1000), payee: 'Mama', method: Int64(0)));
  return e;
}

Future<String> newCase() async {
  final c = hexOf(newId());
  await ok(owner, 'cases', 'open', CasesOpen(id: b(c), what: 'Broke a window', happened: Int64(DateTime.now().millisecondsSinceEpoch), category: Int64(0), severity: Int64(0), ids: [newId()], students: [b(student)], parts: [Int64(0)]));
  return c;
}

Future<void> sent(Device d, String path) => until(() => queuedFor(d.sync, under: path).isEmpty, what: '$path sent', seconds: 30);

void main() {
  setUpAll(() async {
    expect(base, startsWith('http://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    home = (await Directory.systemTemp.createTemp('photos_home')).path;
    final a = (await signIn(adminPhone, 'Admin Person'))['access'] as String;
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Photos $stamp', 'description': 'test'});
    final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': 'Grade 7'});
    await call('POST', '/system/grades/${g['id']}/subjects', token: a, json: {'name': 'Mathematics'});
    final ownerPhone = randomPhone(), guardPhone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Photos School', 'slug': 'photos-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    school = sch['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/${cur['id']}', token: a);
    final so = await signIn(ownerPhone, 'Olive Owner');
    owner = await Device.make(school, so);
    owner.sync.connect();
    await owner.live();
    api = SchoolApi(ApiClient(base: base, tokens: owner.tokens));
    student = hexOf(newId());
    await ok(owner, 'students', 'admit', StudentsAdmit(id: b(student), name: 'Amina Ali', number: Int64(0), gender: Int64(1)));
    await ok(owner, 'guardians', 'link', GuardiansLink(student: b(student), phone: guardPhone, name: 'Pat Parent', kind: Int64(0), primary: true, fees: true, pickup: true));
    final sg = await signIn(guardPhone, 'Pat Parent');
    guardian = await Device.make(school, sg);
    guardian.sync.connect();
    await guardian.live();
    final me = guardian.sync.db.value('SELECT id FROM users WHERE phone = ?', [guardPhone]);
    if (guardian.count('memberships', 'status = 0 AND user = ?', [me]) > 0) {
      guardian.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
      await until(() => guardian.count('memberships', 'status = 1 AND user = ?', [me]) > 0, what: 'guardian joined', seconds: 20);
      await until(() => guardian.sync.link == Link.live && !guardian.sync.downloading, what: 'guardian ready');
    }
    guardApi = SchoolApi(ApiClient(base: base, tokens: guardian.tokens));
  });

  tearDownAll(() async {
    await owner.sync.close();
    await guardian.sync.close();
  });

  test('online: a receipt on an expense and evidence on a case are sent and read back equal', () async {
    final e = await newExpense(), c = await newCase();
    final receipt = bytes(3000), photo = bytes(4500);
    await queuePhoto(owner.sync, 'expenses/$e/receipt', receipt, name: 'Receipt.png', home: home);
    await queuePhoto(owner.sync, 'cases/$c/evidence/${hexOf(newId())}', photo, name: 'Window.png', home: home);
    await sent(owner, 'expenses/$e');
    await sent(owner, 'cases/$c');
    expect(await api.getFile(school, 'expenses/$e/receipt'), receipt);
    final file = (jsonDecode(owner.sync.db.value('SELECT files FROM cases WHERE id = ?', [b(c)]) as String) as List).single['id'];
    expect(await api.getFile(school, 'cases/$c/evidence/$file'), photo);
    expect(owner.sync.db.value('SELECT photo FROM expenses WHERE id = ?', [b(e)]), isNotNull, reason: 'the expense row says it has a receipt');
    expect(queuedFor(owner.sync), isEmpty);
  });

  test('offline: queued on the device, nothing sent, and sent by itself after reconnecting', () async {
    final e = await newExpense(), c = await newCase();
    await owner.settled();
    final d = owner.restarted(); // the app reopened with no connection
    expect(d.sync.online, isFalse);
    final receipt = bytes(2500), photo = bytes(3500), fid = hexOf(newId());
    await queuePhoto(d.sync, 'expenses/$e/receipt', receipt, name: 'Receipt.png', home: home);
    await queuePhoto(d.sync, 'cases/$c/evidence/$fid', photo, name: 'Window.png', home: home);
    await Future<void>.delayed(const Duration(seconds: 2));
    expect([for (final q in queuedFor(d.sync)) q.up], [FileUp.waiting, FileUp.waiting], reason: 'kept on the device, waiting');
    await expectLater(api.getFile(school, 'expenses/$e/receipt'), throwsA(isA<ApiError>()), reason: 'the school has nothing yet');
    d.sync.connect();
    await d.live();
    await sent(d, 'expenses/$e');
    await sent(d, 'cases/$c');
    expect(await api.getFile(school, 'expenses/$e/receipt'), receipt);
    expect(await api.getFile(school, 'cases/$c/evidence/$fid'), photo);
    await d.sync.close();
  });

  test('a guardian is refused: nothing is stored and nothing of it shows to others', () async {
    final e = await newExpense(), c = await newCase();
    await owner.settled();
    final fid = hexOf(newId());
    for (final path in ['expenses/$e/receipt', 'cases/$c/evidence/$fid']) {
      Object? err;
      try {
        await guardApi.putFile(school, path, bytes(1200), 'image/png');
      } catch (x) {
        err = x;
      }
      expect(err, isA<ApiError>(), reason: path);
      expect([403, 404], contains((err as ApiError).status), reason: '$path refused (${err.status} ${err.code})');
    }
    await expectLater(api.getFile(school, 'expenses/$e/receipt'), throwsA(isA<ApiError>()));
    expect(owner.sync.db.value('SELECT files FROM cases WHERE id = ?', [b(c)]), isNull);
    // and the owner still can, once, so the refusals left nothing behind
    await queuePhoto(owner.sync, 'cases/$c/evidence/$fid', bytes(800), name: 'W.png', home: home);
    await sent(owner, 'cases/$c');
  });

  test('a retry after a lost answer: the school says 409 file_exists, nothing is sent twice and no failure shows', () async {
    final e = await newExpense(), c = await newCase();
    final receipt = bytes(2000), photo = bytes(2100), fid = hexOf(newId());
    // the first try reached the school but its answer never came back
    await api.putFile(school, 'expenses/$e/receipt', receipt, 'image/png');
    await api.putFile(school, 'cases/$c/evidence/$fid', photo, 'image/png');
    await owner.settled();
    // the school really does answer 409 to a second send
    for (final (path, code) in [('expenses/$e/receipt', 'receipt_exists'), ('cases/$c/evidence/$fid', 'file_exists')]) {
      try {
        await api.putFile(school, path, bytes(50), 'image/png');
        fail('a second send must be refused');
      } on ApiError catch (x) {
        expect([x.status, x.code], [409, code]);
      }
    }
    // the app still has both queued (it never saw the answer): it sends them again
    final otherBytes = bytes(2200);
    await queuePhoto(owner.sync, 'expenses/$e/receipt', otherBytes, name: 'Receipt.png', home: home);
    await queuePhoto(owner.sync, 'cases/$c/evidence/$fid', otherBytes, name: 'Window.png', home: home);
    await sent(owner, 'expenses/$e');
    await sent(owner, 'cases/$c');
    expect(queuedFor(owner.sync), isEmpty, reason: 'no Failed card left behind');
    // the first copy stands: not replaced, not added again
    expect(await api.getFile(school, 'expenses/$e/receipt'), receipt);
    expect(await api.getFile(school, 'cases/$c/evidence/$fid'), photo);
    await until(() => owner.sync.db.value('SELECT files FROM cases WHERE id = ?', [b(c)]) != null, what: 'case row lists the file');
    expect((jsonDecode(owner.sync.db.value('SELECT files FROM cases WHERE id = ?', [b(c)]) as String) as List).length, 1);
  });

  test('a thirteenth file on a case is a real refusal, shown as Failed, not taken for "already sent"', () async {
    final c = await newCase();
    for (var i = 0; i < 12; i++) {
      await api.putFile(school, 'cases/$c/evidence/${hexOf(newId())}', bytes(100), 'image/png');
    }
    final path = 'cases/$c/evidence/${hexOf(newId())}';
    await queuePhoto(owner.sync, path, bytes(100), name: 'x.png', home: home);
    await until(() => queuedFor(owner.sync, under: path).any((q) => q.up == FileUp.failed), what: 'shown as failed', seconds: 20);
    final q = queuedFor(owner.sync, under: path).single;
    expect(q.final_, isTrue);
    expect(q.error, 'This case already has 12 files. Remove one first.');
  });
}

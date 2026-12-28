// The Test flag on either school type, through the app's own code against a real school engine on localhost: the type stays 0 or 1
// while Test is its own 0 or 1 in the app's Ready data; Generate (preview with {}, start, steps) fills the school and the app's synced
// data holds it; Clear empties it and Test can be switched off; a device that saved a school as kind 2 before the change is corrected.
// Not part of `flutter test`: see test_e2e/README.md (engine on localhost:8790, with services school/scripts/dev-vars.sh).
//   flutter test --dart-define=SYNC=ws://localhost:8790 --dart-define=API=http://localhost:8790 test_e2e/test_flag_e2e_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, readSchoolKind;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/online/online_data.dart' show isTestSchool, schoolKind, schoolKindOf;
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/testing/test_school.dart';
import 'package:eduxal_school/ui/shell.dart' show destsFor;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show adminPhone, base, call, randomPhone, signIn, until, Device;

late String adminToken;
late SchoolApi api;

class Made {
  Made(this.id, this.name, this.device);
  final String id, name;
  final Device device;
  Map<String, dynamic> get ready => device.sync.ready!;
}

/// A school of the given type with its owner's device live, a curriculum with one grade and three subjects.
Future<Made> makeSchool(int kind) async {
  final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final (_, cur) = await call('POST', '/system/curriculums', token: adminToken, json: {'name': 'Flag $stamp', 'description': 'test'});
  final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: adminToken, json: {'name': 'Grade 7'});
  for (final s in ['Mathematics', 'English', 'Science']) {
    await call('POST', '/system/grades/${g['id']}/subjects', token: adminToken, json: {'name': s});
  }
  final phone = randomPhone();
  final name = 'Flag ${kind == 1 ? 'Online' : 'Offline'} $stamp';
  final (s, sch) = await call('POST', '/system/schools', token: adminToken, json: {'name': name, 'slug': 'flag-$stamp', 'country': 'KE', 'kind': kind, 'owner': {'phone': phone, 'name': 'Olive Owner'}});
  expect(s, 201, reason: '$sch');
  final sid = sch['id'] as String;
  await call('PUT', '/system/schools/$sid/curriculums/${cur['id']}', token: adminToken);
  final signed = await signIn(phone, 'Olive Owner');
  final d = await Device.make(sid, signed);
  d.sync.connect();
  await d.live();
  api = SchoolApi(ApiClient(base: base, tokens: d.tokens));
  await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);
  return Made(sid, name, d);
}

/// What the app works out from its saved Ready data and rows, as the school shell does.
({int? kind, bool test, bool online, Access access, Set<String> sections}) view(Made m) {
  final d = m.device, ready = d.sync.ready!;
  final k = readSchoolKind(ready);
  final online = k.kind == 1;
  final access = Access.compute(d.sync.db, ready['user'] as String, Catalogue.current!, ready, online, k.kind == 0, k.test);
  return (kind: k.kind, test: k.test, online: online, access: access, sections: {for (final x in destsFor(access)) x.key});
}

Future<void> waitFlag(Made m, {required int kind, required int test}) =>
    until(() => m.device.sync.ready?['kind'] == kind && m.device.sync.ready?['test'] == test && m.device.sync.link == Link.live && !m.device.sync.downloading, what: 'Ready says kind $kind test $test', seconds: 30);

Future<void> setTest(Made m, bool on) async {
  final (s, b) = on
      ? await call('POST', '/system/schools/${m.id}/test', token: adminToken, json: {'confirm': m.name})
      : await call('POST', '/system/schools/${m.id}/test/revert', token: adminToken);
  expect(s, 200, reason: '$b');
}

Future<Map<String, dynamic>> gen(Made m, String method, String path, [Map<String, dynamic>? body]) => api.testCall(m.id, method, path, body);

/// The Generate page's own steps: preview with {}, start with {}, then step until the run is no longer making.
Future<Map<String, dynamic>> fill(Made m) async {
  final preview = await gen(m, 'POST', 'generate/preview', const {});
  expect(previewReady(preview), isTrue, reason: previewNeeds(preview).join('; '));
  final words = previewLines(preview);
  expect(words, isNotEmpty);
  expect(words.join(' '), contains('teacher'));
  await gen(m, 'POST', 'generate/start', const {});
  Map<String, dynamic> last = {};
  for (var i = 0; i < 400; i++) {
    last = await gen(m, 'POST', 'generate/step');
    final f = stepFraction(last);
    if (f != null) expect(f, inInclusiveRange(0.0, 1.0));
    if ((last['status'] as num?)?.toInt() != 0) break;
  }
  expect(runWord(last), 'Done', reason: '$last');
  return preview;
}

int n(Made m, String table, [String where = '1', List<Object?> args = const []]) => m.device.count(table, where, args);

int classTeachers(Made m) => m.device.sync.db.count(
    "SELECT count(*) FROM relations WHERE resource = 2 AND role IN (SELECT id FROM roles WHERE name = 'Class teacher')");

void main() {
  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    adminToken = (await signIn(adminPhone, 'Admin Person'))['access'] as String;
  });

  test('an Offline school switched to Test keeps kind 0 with test 1, shows no online sections and gives its owner the Test tools', () async {
    final m = await makeSchool(0);
    var v = view(m);
    expect((m.ready['kind'], m.ready['test']), (0, 0));
    expect(v.sections, isNot(contains('test')), reason: 'not a Test school yet');
    await setTest(m, true);
    await waitFlag(m, kind: 0, test: 1);
    v = view(m);
    expect((v.kind, v.test, v.online), (0, true, false));
    expect(v.access.test, isTrue);
    expect(v.access.owner, isTrue);
    expect(v.sections, contains('test'), reason: 'the owner sees the Test tools');
    expect(v.sections.intersection({'lessons', 'online'}), isEmpty, reason: 'no online sections');
    expect(schoolKindOf(m.id, m.ready), (kind: 0, test: true));
    expect(schoolKind(m.id, m.ready), 0);
    expect(isTestSchool(m.id, m.ready), isTrue);
    await m.device.sync.close();
  });

  test('Offline Test: Generate with {} fills the whole school, Clear empties it, Test goes off with the type unchanged', () async {
    final m = await makeSchool(0);
    await setTest(m, true);
    await waitFlag(m, kind: 0, test: 1);
    final preview = await fill(m);
    int p(String k) => (preview[k] as num?)?.toInt() ?? 0;
    expect(p('teachers'), greaterThan(0));
    expect(p('students'), greaterThan(0));
    await until(() => n(m, 'students') >= p('students') && n(m, 'exams') > 0 && n(m, 'slots') > 0 && n(m, 'homeworks') > 0, what: 'the generated school reaches the app', seconds: 60);
    await m.device.settled();
    final teachers = n(m, 'teachers');
    expect(teachers, p('teachers'), reason: 'teachers');
    final otherStaff = n(m, 'staff', 'user NOT IN (SELECT user FROM teachers) AND user NOT IN (SELECT user FROM memberships WHERE owner = 1)');
    expect(otherStaff, greaterThanOrEqualTo(1), reason: 'other staff');
    expect(otherStaff, p('otherStaff'));
    // a class teacher for each class
    final classes = n(m, 'streams');
    expect(classes, greaterThan(0));
    expect(classTeachers(m), classes, reason: 'one class teacher for each class');
    for (final s in m.device.sync.db.select('SELECT id FROM streams')) {
      expect(m.device.sync.db.count("SELECT count(*) FROM relations WHERE resource = 2 AND object = ? AND role IN (SELECT id FROM roles WHERE name = 'Class teacher')", [s['id']]), 1, reason: 'class ${hexOf(s['id'])}');
    }
    // a subject teacher for each allocation
    final allocs = n(m, 'allocations');
    expect(allocs, greaterThan(0));
    expect(n(m, 'allocations', 'teacher IN (SELECT user FROM teachers)'), allocs, reason: 'every allocation has a subject teacher');
    // every student in exactly one class
    final students = n(m, 'students');
    expect(students, p('students'));
    expect(m.device.sync.db.count('SELECT count(*) FROM students s WHERE (SELECT count(*) FROM placements p WHERE p.student = s.id AND p.left IS NULL) = 1'), students, reason: 'one class each');
    expect(n(m, 'placements'), students, reason: 'no student in two classes');
    expect(n(m, 'timetables'), greaterThan(0));
    expect(n(m, 'slots'), greaterThan(0));
    expect(n(m, 'homeworks'), greaterThan(0));
    expect(n(m, 'exams'), greaterThan(0));
    expect(n(m, 'enrolments'), 0, reason: 'no online rows in an Offline school');
    expect(view(m).sections.intersection({'lessons', 'online'}), isEmpty);

    // Clear
    var left = 1;
    for (var i = 0; i < 200 && left != 0; i++) {
      left = ((await gen(m, 'POST', 'generate/clear'))['left'] as num?)?.toInt() ?? 0;
    }
    expect(left, 0);
    await until(() => n(m, 'students') == 0 && n(m, 'teachers') == 0 && n(m, 'exams') == 0 && n(m, 'slots') == 0 && n(m, 'homeworks') == 0, what: 'the app is emptied', seconds: 60);
    expect(n(m, 'allocations'), 0);
    expect(n(m, 'placements'), 0);
    expect(classTeachers(m), 0);
    expect(n(m, 'streams'), 0);
    expect((await gen(m, 'GET', 'generate'))['rows'] ?? 0, 0);
    // Test off, the type unchanged
    await setTest(m, false);
    await waitFlag(m, kind: 0, test: 0);
    final v = view(m);
    expect((v.kind, v.test), (0, false));
    expect(v.sections, isNot(contains('test')));
    await m.device.sync.close();
  });

  test('Online Test: online sections and enrolments, no offline-only rows; Clear; Test off with the type unchanged', () async {
    final m = await makeSchool(1);
    expect((m.ready['kind'], m.ready['test']), (1, 0));
    await setTest(m, true);
    await waitFlag(m, kind: 1, test: 1);
    var v = view(m);
    expect((v.kind, v.test, v.online), (1, true, true));
    expect(v.sections, containsAll(['online', 'test']), reason: 'online sections and the Test tools for the owner');
    final preview = await fill(m);
    int p(String k) => (preview[k] as num?)?.toInt() ?? 0;
    expect(p('enrolments'), greaterThan(0));
    await until(() => n(m, 'enrolments') >= p('enrolments') && n(m, 'students') >= p('students'), what: 'enrolments reach the app', seconds: 60);
    await m.device.settled();
    expect(n(m, 'enrolments'), p('enrolments'));
    expect(n(m, 'teachers'), p('teachers'));
    expect(n(m, 'students'), p('students'));
    expect(n(m, 'allocations'), greaterThan(0));
    expect(n(m, 'allocations', 'teacher IN (SELECT user FROM teachers)'), n(m, 'allocations'));
    expect(n(m, 'streams', 'subject IS NOT NULL'), n(m, 'streams'), reason: 'an online class has one subject');
    // what only an Offline school has
    expect(n(m, 'placements'), p('enrolments'), reason: 'an online student is placed only in the groups they enrolled in, not in a form class');
    expect(n(m, 'slots'), 0, reason: 'no timetable');
    expect(n(m, 'timetables'), 0);
    expect(classTeachers(m), 0, reason: 'no class teachers');
    expect(n(m, 'invoices'), 0, reason: 'no school fees');

    var left = 1;
    for (var i = 0; i < 200 && left != 0; i++) {
      left = ((await gen(m, 'POST', 'generate/clear'))['left'] as num?)?.toInt() ?? 0;
    }
    expect(left, 0);
    await until(() => n(m, 'students') == 0 && n(m, 'teachers') == 0 && n(m, 'enrolments') == 0, what: 'the app is emptied', seconds: 60);
    expect(n(m, 'allocations'), 0);
    expect(n(m, 'streams'), 0);
    await setTest(m, false);
    await waitFlag(m, kind: 1, test: 0);
    v = view(m);
    expect((v.kind, v.test, v.online), (1, false, true));
    expect(v.sections, isNot(contains('test')));
    expect(v.sections, contains('online'));
    await m.device.sync.close();
  });

  for (final type in [0, 1]) {
    test('a device that saved the school as kind 2 before the change opens, reads it as a Test school, and is corrected to ${type == 1 ? 'Online' : 'Offline'}', () async {
      final m = await makeSchool(type);
      await setTest(m, true);
      await waitFlag(m, kind: type, test: 1);
      final dir = m.device.dir;
      await m.device.sync.close();
      // as the old app saved it: the school list row and the stored Ready say kind 2, with no test flag
      final u = UserStore.open(dir);
      u.setSchools([
        {'school': m.id, 'name': m.name, 'kind': type, 'test': 1, 'membership': 1, 'status': 1, 'owner': 1},
      ]);
      u.db.execute("UPDATE schools SET kind = 2, test = NULL WHERE id = ?", [m.id]);
      final saved = Map<String, dynamic>.from(u.getJson('ready:${m.id}')!)
        ..['kind'] = 2
        ..remove('test');
      u.putJson('ready:${m.id}', saved);
      expect(u.db.first('SELECT kind, test FROM schools WHERE id = ?', [m.id]), {'kind': 2, 'test': null});

      final d = m.device.restarted();
      final old = Made(m.id, m.name, d);
      expect(d.sync.ready?['kind'], 2);
      var v = view(old);
      // Old data says only kind 2: it is a Test school for certain; its type was not saved, so it reads as Offline until the school answers.
      expect((v.kind, v.test, v.online), (0, true, false), reason: 'opened from saved data, before any server answer');
      expect(v.sections, contains('test'));
      expect(v.sections, isNot(contains('online')));
      expect(d.store.school(m.id)!['test'], 1);
      // the list from System corrects the saved row
      d.store.setSchools([
        {'school': m.id, 'name': m.name, 'kind': type, 'test': 1, 'membership': 1, 'status': 1, 'owner': 1},
      ]);
      expect((d.store.school(m.id)!['kind'], d.store.school(m.id)!['test']), (type, 1));
      // and the school's own Ready corrects the stored one
      d.sync.connect();
      await waitFlag(old, kind: type, test: 1);
      v = view(old);
      expect((v.kind, v.test, v.online), (type, true, type == 1), reason: 'corrected by the school');
      expect(v.sections.contains('online'), type == 1);
      expect(v.sections, contains('test'));
      await d.sync.close();
    });
  }
}

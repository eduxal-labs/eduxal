// The app's sync client (lib/sync/school.dart) against a local sync engine. Not part of
// `flutter test`: see test_e2e/README.md for how to start the engine and run this.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = String.fromEnvironment('API', defaultValue: 'http://localhost:8790');
const adminPhone = String.fromEnvironment('ADMIN', defaultValue: '+254700000001');

final _http = HttpClient();

Future<(int, dynamic)> call(String method, String path, {String? token, Object? json}) async {
  final req = await _http.openUrl(method, Uri.parse('$base$path'));
  if (token != null) req.headers.set('authorization', 'Bearer $token');
  if (json != null) {
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(json));
  }
  final res = await req.close();
  final text = await res.transform(utf8.decoder).join();
  return (res.statusCode, text.isEmpty ? null : jsonDecode(text));
}

final _rand = Random();
String randomPhone() => '+2547${List.generate(8, (_) => _rand.nextInt(10)).join()}';

/// Signs in under DEV=1 (login answers with the code). Waits out the one-code-a-minute limit.
Future<Map> signIn(String phone, String name) async {
  var (s, b) = await call('POST', '/auth/login', json: {'phone': phone});
  if (s == 429) {
    await Future<void>.delayed(const Duration(seconds: 61));
    (s, b) = await call('POST', '/auth/login', json: {'phone': phone});
  }
  expect(s, 200, reason: 'login $b');
  final (_, v) = await call(
    'POST',
    '/auth/verify',
    json: {
      'phone': phone,
      'code': b['code'],
      'device': {'name': 'Test', 'platform': 2},
    },
  );
  if (v['next'] == 'signed_in') return v as Map;
  final (s2, set) = await call(
    'POST',
    '/auth/setup',
    token: v['setup'] as String,
    json: {
      'name': name,
      'terms': true,
      'device': {'name': 'Test', 'platform': 2},
    },
  );
  expect(s2, 201, reason: 'setup $set');
  return set as Map;
}

Future<void> until(bool Function() ok, {String what = 'condition', int seconds = 15}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (!ok()) {
    if (DateTime.now().isAfter(end)) fail('timed out waiting for $what');
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

/// One device: its own folder (user file + school file) and token store.
class Device {
  Device(this.dir, this.tokens, this.store, this.school);
  final String dir;
  final TokenStore tokens;
  final UserStore store;
  final String school;
  late SchoolSync sync = SchoolSync.open(school, dir, tokens, store);

  static int _n = 0;
  static Future<Device> make(String school, Map signedIn) async {
    final dir = (await Directory.systemTemp.createTemp('e2e_dev')).path;
    final tokens = await TokenStore.open('tokens${_n++}');
    await tokens.set(Tokens(access: signedIn['access'] as String, refresh: signedIn['refresh'] as String? ?? '', expires: 0));
    return Device(dir, tokens, UserStore.open(dir), school);
  }

  /// The same folder opened again, as after an app restart.
  Device restarted() => Device(dir, tokens, UserStore.open(dir), school);

  int count(String table, [String where = '1', List<Object?> args = const []]) => sync.db.count('SELECT count(*) FROM "$table" WHERE $where', args);
  Future<void> live() => until(() => sync.link == Link.live && !sync.downloading, what: 'ready');
  Future<void> settled() => until(() => sync.waiting == 0, what: 'acks');
}

void main() {
  late String school;
  late Map owner, teacher;
  late String grade, teacherPhone;

  setUpAll(() async {
    // never against the live service
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Dart $stamp', 'description': 'test'});
    final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': 'Grade 7'});
    grade = g['id'] as String;
    await call('POST', '/system/grades/$grade/subjects', token: a, json: {'name': 'Mathematics'});
    final ownerPhone = randomPhone();
    final (s, sch) = await call(
      'POST',
      '/system/schools',
      token: a,
      json: {
        'name': 'Dart Test School',
        'slug': 'dart-$stamp',
        'country': 'KE',
        'owner': {'phone': ownerPhone, 'name': 'Olive Owner'},
      },
    );
    expect(s, 201, reason: '$sch');
    school = sch['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/${cur['id']}', token: a);
    owner = await signIn(ownerPhone, 'Olive Owner');
    teacherPhone = randomPhone();
    teacher = await signIn(teacherPhone, 'Tom Teacher');
  });

  test('first download: reset, rows, ready; cursor stored', () async {
    final d = await Device.make(school, owner);
    expect(d.sync.downloading, isTrue);
    d.sync.connect();
    await d.live();
    expect(d.sync.ready?['owner'], isTrue);
    expect(d.count('roles'), greaterThanOrEqualTo(17));
    expect(d.count('memberships'), 1);
    expect(d.count('grades'), 1);
    expect(d.store.getJson('sync:$school')?['token'], isNotEmpty);
    await d.sync.close();
  });

  test('actions are acked; rows come back; restart resumes without a fresh download', () async {
    final d = await Device.make(school, owner);
    d.sync.connect();
    await d.live();
    final stream = newId();
    d.sync.act(
      'streams',
      'create',
      StreamsCreate(id: stream, grade: bytesOf(grade), name: 'Blue', year: Int64(2026)),
      what: 'Opened 7 Blue',
      local: (l) {
        l.put('streams', {'id': stream, 'grade': bytesOf(grade), 'name': 'Blue', 'year': 2026});
      },
    );
    expect(d.count('streams', 'id = ?', [stream]), 1, reason: 'optimistic row is there at once');
    await d.settled();
    expect(d.count('changes', 'status = 2'), 1);
    final seq = d.store.getJson('sync:$school')!['seq'] as int;
    await d.sync.close();

    // Another device changes something while this one is away.
    final other = await Device.make(school, owner);
    other.sync.connect();
    await other.live();
    other.sync.act(
      'streams',
      'rename',
      StreamsRename(id: stream, name: 'Blue A'),
      what: 'Renamed',
    );
    await other.settled();
    await other.sync.close();

    final again = d.restarted();
    var wiped = false;
    again.sync.db.changes.listen((t) {
      if (t.contains('streams') && again.count('streams') == 0) wiped = true;
    });
    again.sync.connect();
    await again.live();
    expect(wiped, isFalse, reason: 'a resume must not start the device over');
    expect(again.sync.db.value('SELECT name FROM streams WHERE id = ?', [stream]), 'Blue A');
    expect(again.store.getJson('sync:$school')!['seq'] as int, greaterThan(seq));
    await again.sync.close();
  });

  test('timetable rules, daily limits and short-day bell times sync to every device', () async {
    final a = await Device.make(school, owner);
    final b = await Device.make(school, owner);
    a.sync.connect();
    b.sync.connect();
    await a.live();
    await b.live();
    await until(() => a.count('subjects') > 0, what: 'subjects');
    final subject = a.sync.db.value('SELECT id FROM subjects LIMIT 1') as List<int>;
    // a rule: never on Friday in the first lesson (position 1 = bit 0), must hold
    final id = newId();
    a.sync.act(
      'limits',
      'add',
      LimitsAdd(id: id, subject: subject, mode: Int64(0), days: Int64(16), periods: Int64(1), strong: true),
      what: 'Add a rule',
      local: (l) => l.put('limits', {'id': id, 'subject': subject, 'mode': 0, 'days': 16, 'periods': 1, 'strong': 1, 'created': 0, 'updated': 0}),
    );
    await a.settled();
    await until(() => b.count('limits', 'id = ?', [id]) == 1, what: 'rule on the other device');
    expect(b.sync.db.value('SELECT periods FROM limits WHERE id = ?', [id]), 1);
    // edit replaces the rule: try, whole day
    a.sync.act(
      'limits',
      'edit',
      LimitsEdit(id: id, subject: subject, mode: Int64(1), days: Int64(3), strong: false),
      what: 'Change a rule',
    );
    await a.settled();
    await until(() => b.sync.db.value('SELECT mode FROM limits WHERE id = ?', [id]) == 1, what: 'edited rule');
    expect(b.sync.db.value('SELECT periods FROM limits WHERE id = ?', [id]), isNull);
    // a rule for someone who is not a teacher is refused and rolled back
    final bad = newId();
    a.sync.act(
      'limits',
      'add',
      LimitsAdd(id: bad, teacher: newId(), mode: Int64(0), days: Int64(1), strong: true),
      what: 'Add a rule for a non-teacher',
      local: (l) => l.put('limits', {'id': bad, 'teacher': newId(), 'mode': 0, 'days': 1, 'strong': 1, 'created': 0, 'updated': 0}),
    );
    await until(() => a.count('changes', 'status = 3') > 0, what: 'refusal');
    expect(a.count('limits', 'id = ?', [bad]), 0, reason: 'rolled back');
    a.sync.db.execute('DELETE FROM changes WHERE status = 3');
    a.sync.act(
      'limits',
      'remove',
      LimitsRemove(id: id),
      what: 'Remove a rule',
      local: (l) => l.remove('limits', {'id': id}),
    );
    await a.settled();
    await until(() => b.count('limits', 'id = ?', [id]) == 0, what: 'removed rule');
    // daily limits
    a.sync.act(
      'settings',
      'caps',
      SettingsCaps(load: Int64(6), lessons: Int64(8)),
      what: 'Daily limits',
    );
    await a.settled();
    await until(() => b.sync.db.value('SELECT load FROM settings') == 6 && b.sync.db.value('SELECT lessons FROM settings') == 8, what: 'caps');
    // short Friday
    final full = newId(), short = newId();
    a.sync.act(
      'schedules',
      'create',
      SchedulesCreate(id: full, name: 'Main'),
      what: 'Bells',
    );
    a.sync.act(
      'schedules',
      'create',
      SchedulesCreate(id: short, name: 'Main · Friday', base: full, days: Int64(16)),
      what: 'Short Friday',
    );
    a.sync.act(
      'periods',
      'create',
      PeriodsCreate(id: newId(), schedule: short, name: 'Period 1', starts: Int64(480), ends: Int64(520), kind: Int64(0), position: Int64(1)),
      what: 'Period',
    );
    await a.settled();
    await until(() => b.count('schedules', 'id = ?', [short]) == 1, what: 'short schedule');
    expect(b.sync.db.value('SELECT days FROM schedules WHERE id = ?', [short]), 16);
    expect(hexOf(b.sync.db.value('SELECT base FROM schedules WHERE id = ?', [short])), hexOf(full));
    a.sync.act(
      'schedules',
      'days',
      SchedulesDays(id: short, days: Int64(48)),
      what: 'Short Friday and Saturday',
    );
    await a.settled();
    await until(() => b.sync.db.value('SELECT days FROM schedules WHERE id = ?', [short]) == 48, what: 'days changed');
    await a.sync.close();
    await b.sync.close();
  });

  test('live: a change from one device reaches another that is connected', () async {
    final a = await Device.make(school, owner), b = await Device.make(school, owner);
    a.sync.connect();
    b.sync.connect();
    await a.live();
    await b.live();
    final term = newId();
    a.sync.act(
      'terms',
      'create',
      TermsCreate(id: term, year: Int64(2031), number: Int64(1), name: 'Term 1 2031', starts: Int64(1924992000000), ends: Int64(1932000000000)),
      what: 'Added a term',
    );
    await until(() => b.count('terms', 'id = ?', [term]) == 1, what: 'term on the other device');
    await a.sync.close();
    await b.sync.close();
  });

  test('offline: actions queue, go out on connect, a refusal rolls back and can be retried or discarded', () async {
    final d = await Device.make(school, owner);
    d.sync.connect();
    await d.live();
    final stream = d.sync.db.value('SELECT id FROM streams LIMIT 1');
    await d.sync.close();

    final off = d.restarted();
    // not connected: everything waits
    final s1 = newId();
    off.sync.act(
      'students',
      'admit',
      StudentsAdmit(id: s1, name: 'Amina Ali', number: Int64(0), gender: Int64(1), stream: stream as List<int>),
      what: 'Admitted Amina Ali',
      local: (l) {
        l.put('students', {'id': s1, 'name': 'Amina Ali', 'number': 0, 'gender': 1, 'status': 0});
      },
    );
    // a duplicate id: the school refuses it
    off.sync.act(
      'students',
      'admit',
      StudentsAdmit(id: s1, name: 'Amina Again', number: Int64(0), gender: Int64(1)),
      what: 'Admitted Amina Again',
      local: (l) {
        l.put('students', {'id': s1, 'name': 'Amina Again'});
      },
    );
    expect(off.sync.waiting, 2);
    expect(off.sync.online, isFalse);
    expect(off.sync.db.value('SELECT name FROM students WHERE id = ?', [s1]), 'Amina Again');

    off.sync.connect();
    await off.live();
    await off.settled();
    final bad = off.sync.db.first('SELECT id, code, error FROM changes WHERE status = 3');
    expect(bad, isNotNull, reason: 'the duplicate is refused');
    expect(bad!['code'], 'students_exists');
    expect(off.sync.db.value('SELECT name FROM students WHERE id = ?', [s1]), 'Amina Ali', reason: 'rolled back to what the school has');
    final r = off.sync.rejected(hexOf(bad['id']))!;
    expect(r['what'], 'Admitted Amina Again');
    expect((r['why'] as String), isNot(contains('_')), reason: 'plain words');

    off.sync.retry(hexOf(bad['id']));
    await until(() => off.sync.waiting == 0, what: 'retry answered');
    final bad2 = off.sync.db.first('SELECT id FROM changes WHERE status = 3');
    expect(bad2, isNotNull, reason: 'refused again');
    off.sync.discard(hexOf(bad2!['id']));
    expect(off.count('changes', 'status = 3'), 0);
    await off.sync.close();
  });

  test('access change: an invited teacher sees only the invite, then everything after accepting', () async {
    final o = await Device.make(school, owner);
    o.sync.connect();
    await o.live();
    o.sync.act(
      'staff',
      'add',
      StaffAdd(phone: teacherPhone, name: '', title: 'Teacher', teacher: true),
      what: 'Added Tom',
    );
    await o.settled();
    expect(o.count('changes', 'status = 3'), 0, reason: 'staff.add applied');

    final t = await Device.make(school, teacher);
    t.sync.connect();
    await t.live();
    expect(t.count('streams'), 0);
    expect(t.count('memberships'), 1);
    expect(t.sync.ready?['owner'], isFalse);
    t.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
    await until(() => t.count('grades') > 0 && t.count('streams') > 0, what: 'school rows after accepting');
    await until(() => t.sync.link == Link.live, what: 'ready after reset');
    expect(t.sync.waiting, 0);
    expect((t.sync.ready?['can'] as List).isNotEmpty, isTrue);
    await o.sync.close();
    await t.sync.close();
  });

  test('an expired access token is refreshed and the socket connects', () async {
    final d = await Device.make(school, owner);
    final fresh = await signIn(randomPhone(), 'Someone');
    expect(fresh['access'], isNotEmpty);
    // the owner's real refresh token, a dead access token that has expired
    await d.tokens.set(Tokens(access: 'expired.token.x', refresh: owner['refresh'] as String, expires: DateTime.now().millisecondsSinceEpoch - 1000));
    final client = ApiClient(base: base, tokens: d.tokens);
    d.sync.onTokenExpired = client.refresh;
    d.sync.connect();
    await until(() => d.sync.link == Link.live, what: 'live after refresh', seconds: 20);
    expect(d.tokens.value!.access, isNot('expired.token.x'));
    owner = {...owner, 'access': d.tokens.value!.access, 'refresh': d.tokens.value!.refresh};
    await d.sync.close();
  });

  test('exams: create, papers, schedule, open marking, marks; reports follow', () async {
    final d = await Device.make(school, owner);
    d.sync.connect();
    await d.live();
    final now = DateTime.now().millisecondsSinceEpoch;
    final term = d.sync.db.value('SELECT id FROM terms LIMIT 1') as List<int>;
    final stream = d.sync.db.value('SELECT id FROM streams LIMIT 1') as List<int>;
    final subject = newId();
    // a subject of the school's grade, from the curriculum copy
    final sub = d.sync.db.first('SELECT id, grade FROM subjects LIMIT 1');
    final exam = newId(), paper = newId(), kid = newId();
    d.sync.act(
      'students',
      'admit',
      StudentsAdmit(id: kid, name: 'Exam Kid', number: Int64(0), gender: Int64(0), stream: stream),
      what: 'Admit',
    );
    d.sync.act(
      'exams',
      'create',
      ExamsCreate(id: exam, name: 'Opener', term: term, starts: Int64(now), ends: Int64(now + 86400000)),
      what: 'Exam',
    );
    if (sub != null) {
      d.sync.act(
        'papers',
        'add',
        PapersAdd(id: paper, exam: exam, grade: sub['grade'] as List<int>, subject: sub['id'] as List<int>, marks: Int64(50)),
        what: 'Paper',
      );
      d.sync.act('exams', 'schedule', ExamsSchedule(id: exam), what: 'Schedule');
      d.sync.act('exams', 'mark', ExamsMark(id: exam), what: 'Mark');
      d.sync.act(
        'results',
        'score',
        ResultsScore(student: kid, item: paper, score: Int64(40)),
        what: 'Score',
      );
    }
    await d.settled();
    expect(d.count('changes', 'status = 3'), 0, reason: '${d.sync.db.select('SELECT code, error FROM changes WHERE status = 3')}');
    expect(d.sync.db.value('SELECT status FROM exams WHERE id = ?', [exam]), sub == null ? 0 : 3);
    expect(subject.length, 12);
    expect(sub, isNotNull, reason: 'the curriculum copy has a subject');
    if (sub != null) {
      await until(() => d.count('reports', 'student = ? AND exam = ?', [kid, exam]) == 1, what: 'report derived', seconds: 10);
      // A scan the school cannot read comes back as a page that needs a person, and can be thrown away.
      final client = SchoolApi(ApiClient(base: base, tokens: d.tokens));
      await client.putScan(school, hexOf(newId()), Uint8List.fromList('not a picture'.codeUnits), 'image/jpeg', item: hexOf(paper));
      await until(() => d.count('sheets', 'item = ? AND status = 3 AND problem = 1', [paper]) == 1, what: 'the page is reported', seconds: 10);
      d.sync.act('results', 'discard', ResultsDiscard(sheet: d.sync.db.value('SELECT id FROM sheets WHERE item = ?', [paper]) as List<int>), what: 'Discard');
      await until(() => d.count('sheets', 'item = ?', [paper]) == 0, what: 'and thrown away');
      await d.settled();
      expect(d.count('changes', 'status = 3'), 0);
    }
    await d.sync.close();
  });

  test('notice files: upload to a draft, listed on the row, fetched back', () async {
    final d = await Device.make(school, owner);
    d.sync.connect();
    await d.live();
    final notice = newId();
    d.sync.act(
      'notices',
      'draft',
      NoticesDraft(
        id: notice,
        title: 'Trip',
        body: 'Forms attached',
        audience: Int64(3),
        targets: [NoticesDraft_TargetsItem(scope: Int64(0))],
      ),
      what: 'Draft',
    );
    await d.settled();
    final client = SchoolApi(ApiClient(base: base, tokens: d.tokens));
    final pdf = Uint8List.fromList('%PDF-1.4 test'.codeUnits);
    final file = hexOf(newId());
    await client.putNoticeFile(school, hexOf(notice), file, pdf, 'application/pdf');
    await until(() => (d.sync.db.value('SELECT files FROM notices WHERE id = ?', [notice]) as String? ?? '').contains(file), what: 'files on the row');
    final back = await client.noticeFile(school, hexOf(notice), file);
    expect(back, pdf);
    await expectLater(client.putNoticeFile(school, hexOf(notice), hexOf(newId()), pdf, 'text/plain'), throwsA(isA<ApiError>()));
    await d.sync.close();
  });

  test('HTTP: memberships list, lookup and its limit, invite accept/decline', () async {
    final (s, list) = await call('GET', '/account/memberships', token: owner['access'] as String);
    expect(s, 200);
    expect((list['items'] as List).any((m) => m['school'] == school && m['status'] == 1), isTrue);
    final (s2, hit) = await call('POST', '/schools/$school/lookup', token: owner['access'] as String, json: {'phone': teacherPhone});
    expect(s2, 200);
    expect(hit['found'], isTrue);
    (int, dynamic) last = (0, null);
    for (var i = 0; i < 11; i++) {
      last = await call('POST', '/schools/$school/lookup', token: owner['access'] as String, json: {'phone': randomPhone()});
    }
    expect(last.$1, 429);
    expect(last.$2['error'], 'lookup_limit');
  });
}

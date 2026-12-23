// The online school, app against the real engine: a parent signs up children, gives free times and
// takes a subject; a teacher is offered the class and accepts; both see the lessons. Checks the
// app's own reading of the synced rows and what each person's app shows. See test_e2e/README.md.

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/online/online_data.dart';
import 'package:eduxal_school/online/times.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/children_data.dart' show invoiceById, kidOf;
import 'package:eduxal_school/ui/shell.dart' show destsFor;
import 'package:eduxal_school/ui/today_items.dart' show computeToday, Go;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show base, adminPhone, call, randomPhone, signIn, until, Device;

const day = 86400000;

Future<String?> send(Device d, String table, String action, GeneratedMessage args) async {
  d.sync.act(table, action, args, what: '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async => expect(await send(d, table, action, args), isNull, reason: '$table.$action should apply');

HoursSet free(String holder, int kind, String zone, int from, int to) =>
    HoursSet(holder: bytesOf(holder), kind: Int64(kind), zone: zone, rows: [for (var d = 1; d <= 5; d++) HoursSet_RowsItem(day: Int64(d), starts: Int64(from * 60), ends: Int64(to * 60))]);

void main() {
  late String school, maths, me;
  late Device owner, teacher, parent;
  late Map parentIn;
  late List<String> kids;

  Access access(Device d, String user) => Access.compute(d.sync.db, user, Catalogue.current!, d.sync.ready, true);

  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    await loadZone();
    final a = (await signIn(adminPhone, 'Admin Person'))['access'] as String;
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Dart $stamp', 'description': 'test'});
    final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': 'Grade 7'});
    final (_, sub) = await call('POST', '/system/grades/${g['id']}/subjects', token: a, json: {'name': 'Mathematics'});
    maths = sub['id'] as String;
    final phone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Dart Online', 'slug': 'dart-on-$stamp', 'country': 'KE', 'kind': 1, 'owner': {'phone': phone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    school = sch['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/${cur['id']}', token: a);
    await call('PATCH', '/system/schools/$school', token: a, json: {'status': 1});
    owner = await Device.make(school, await signIn(phone, 'Olive Owner'));
    owner.sync.connect();
    await owner.live();
  });

  String userOf(String name) => hexOf(owner.sync.db.value('SELECT id FROM users WHERE name = ?', [name]));

  test('management: the Online section, sizes, prices and what teachers earn', () async {
    final a = access(owner, userOf('Olive Owner'));
    expect(destsFor(a).map((d) => d.key), contains('online'));
    await ok(owner, 'settings', 'online', SettingsOnline(low: Int64(2), high: Int64(4), minutes: Int64(60), daily: false, weekly: Int64(2)));
    await ok(owner, 'prices', 'set', PricesSet(subject: bytesOf(maths), kind: Int64(1), amount: Int64(150000)));
    await ok(owner, 'rates', 'set', RatesSet(id: newId(), amount: Int64(80000)));
  });

  test('a teacher sets subjects and free times', () async {
    final phone = randomPhone();
    await ok(owner, 'staff', 'add', StaffAdd(phone: phone, name: 'Tom Teacher', title: 'Teacher', teacher: true));
    final t = await signIn(phone, 'Tom Teacher');
    await call('POST', '/schools/$school/memberships/accept', token: t['access'] as String);
    teacher = await Device.make(school, t);
    teacher.sync.connect();
    await teacher.live();
    me = userOf('Tom Teacher');
    expect(destsFor(access(teacher, me)).map((d) => d.key), allOf(contains('lessons'), isNot(contains('online'))));
    await ok(teacher, 'skills', 'add', SkillsAdd(teacher: bytesOf(me), subject: bytesOf(maths)));
    await ok(teacher, 'hours', 'set', free(me, 1, 'Africa/Nairobi', 18, 21));
    expect(spansOf(teacher.sync.db, bytesOf(me)), onMyClock([for (var d = 1; d <= 5; d++) {'day': d, 'starts': 1080, 'ends': 1260, 'zone': 'Africa/Nairobi'}]));
  });

  test('anyone finds the school; a parent signs up two children and may act for them', () async {
    final (_, listed) = await call('GET', '/schools/online');
    expect([for (final x in listed['items'] as List) x['id']], contains(school));
    parentIn = await signIn(randomPhone(), 'Mary Mother');
    kids = [];
    for (final n in ['Amina', 'Brian']) {
      final (s, r) = await call('POST', '/schools/$school/join', token: parentIn['access'] as String, json: {'name': n, 'kind': 0, 'gender': 1, 'born': DateTime.now().millisecondsSinceEpoch - 12 * 365 * day});
      expect(s, 201, reason: '$r');
      kids.add(r['student'] as String);
    }
    parent = await Device.make(school, parentIn);
    parent.sync.connect();
    await parent.live();
    final a = access(parent, userOf('Mary Mother'));
    expect(a.children.toSet(), kids.toSet());
    expect(destsFor(a).map((d) => d.key), allOf(contains('lessons'), contains('children'), isNot(contains('online'))));
    for (final (t, act) in [('enrolments', 'join'), ('enrolments', 'pause'), ('enrolments', 'resume'), ('enrolments', 'stop'), ('hours', 'set')]) {
      expect(a.can(t, act, [(scope: Scope.student, object: kids.first)]), isTrue, reason: 'the app offers $t.$act');
    }
    expect(subjectsOf(parent.sync.db).map((s) => s.id), contains(maths));
  });

  test('free times and a subject make a class, offered to the teacher, who accepts', () async {
    for (final k in kids) {
      await ok(parent, 'hours', 'set', free(k, 0, 'Africa/Nairobi', 17, 21));
      await ok(parent, 'enrolments', 'join', EnrolmentsJoin(student: bytesOf(k), subject: bytesOf(maths), kind: Int64(1)));
    }
    await until(() => offersFor(teacher.sync.db, bytesOf(me)).isNotEmpty, what: 'the offer');
    final offer = offersFor(teacher.sync.db, bytesOf(me)).single;
    expect((offer.subject.name, offer.students, offer.amount, offer.times.length), ('Mathematics', 2, 80000, 2));
    expect(computeToday(teacher.sync.db, access(teacher, me)).needs.where((n) => n.go == Go.lessons).map((n) => n.title), ['New class: Mathematics']);
    await until(() => takingOf(parent.sync.db, kids.first).single.status == Enrolled.forming, what: 'the class to form');
    await ok(teacher, 'offers', 'accept', OffersAccept(id: bytesOf(offer.id)));
    await until(() => takingOf(parent.sync.db, kids.first).single.status == Enrolled.active, what: 'the class to start');
    final t = takingOf(parent.sync.db, kids.first).single;
    expect(t.teacher, 'Tom Teacher');
    expect(t.times, offer.times);
  });

  test('the first month is billed, and paying it clears the subject', () async {
    final k = kids.first;
    expect(takingOf(parent.sync.db, k).single.bill, isNull, reason: 'no price yet');
    await ok(owner, 'prices', 'set', PricesSet(subject: bytesOf(maths), kind: Int64(1), amount: Int64(150000)));
    await until(() => takingOf(parent.sync.db, k).single.bill != null, what: 'the bill');
    final t = takingOf(parent.sync.db, k).single, kid = kidOf(parent.sync.db, k)!;
    expect((t.bill!.late(), t.until! > t.bill!.due), (false, true));
    final inv = invoiceById(parent.sync.db, t.bill!.id)!;
    expect((inv.name, inv.balance), ('Mathematics', 150000));
    expect(computeToday(parent.sync.db, access(parent, userOf('Mary Mother'))).needs.where((n) => n.go == Go.pay).map((n) => (n.title, n.tag)), contains(('Mathematics', kid.first)));
    await ok(owner, 'payments', 'cash', PaymentsCash(id: newId(), student: bytesOf(k), amount: Int64(150000), paid: Int64(DateTime.now().millisecondsSinceEpoch)));
    await until(() => takingOf(parent.sync.db, k).single.bill == null, what: 'the subject to be paid');
    expect(takingOf(parent.sync.db, kids.last).single.bill, isNotNull, reason: 'the other child has their own');
  });

  test('both sides see the coming lessons', () async {
    await until(() => studentLessons(parent.sync.db, kids.first).isNotEmpty && lessonsOf(teacher.sync.db, where: 'm.teacher = ?', args: [bytesOf(me)]).isNotEmpty, what: 'the lessons');
    final mine = studentLessons(parent.sync.db, kids.last).first;
    expect((mine.subject.name, mine.teacherName, mine.ends - mine.starts), ('Mathematics', 'Tom Teacher', 3600000));
    final at = DateTime.fromMillisecondsSinceEpoch(mine.starts);
    expect(takingOf(parent.sync.db, kids.last).single.times.map((s) => (s.day, s.starts)), contains((at.weekday, at.hour * 60 + at.minute)), reason: 'lessons fall on the class\'s times on this clock');
  });

  test('a subject can be paused, started again and stopped', () async {
    final k = kids.first, a = bytesOf(k), b = bytesOf(maths);
    await ok(parent, 'enrolments', 'pause', EnrolmentsPause(student: a, subject: b));
    await until(() => takingOf(parent.sync.db, k).single.status == Enrolled.paused && studentLessons(parent.sync.db, k).isEmpty, what: 'paused');
    await ok(parent, 'enrolments', 'resume', EnrolmentsResume(student: a, subject: b));
    await until(() => takingOf(parent.sync.db, k).single.status == Enrolled.active, what: 'a place in the class again');
    await ok(parent, 'enrolments', 'stop', EnrolmentsStop(student: a, subject: b));
    await until(() => takingOf(parent.sync.db, k).isEmpty, what: 'stopped');
    expect(access(parent, userOf('Mary Mother')).anywhere('settings', 'online'), isFalse);
  });

  tearDownAll(() async {
    for (final d in [owner, teacher, parent]) {
      await d.sync.close();
    }
  });
}

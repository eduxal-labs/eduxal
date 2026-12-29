// Bell times saved by the app's own plan (lib/timetable/bell_plan.dart, sent by bell_store.dart through the same `sync.act` the screens use)
// to a real school engine on localhost: every action list must be accepted, also with a draft and a published timetable that has
// lessons in the periods. Then a timetable is made on this device from classes with different times and the engine's referee accepts it.
// Not part of `flutter test`: see test_e2e/README.md (engine on localhost:8790).
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/bells_e2e_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/timetable/bell_plan.dart';
import 'package:eduxal_school/timetable/bell_store.dart';
import 'package:eduxal_school/timetable/generate_page.dart' show loadGenData;
import 'package:eduxal_school/timetable/solver.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/clash.dart';
import 'sync_e2e_test.dart' show adminPhone, base, call, randomPhone, signIn, until, Device;

BDay day(int start, List<BSlot> slots) => BDay(start, slots);
BSlot lesson(int m) => BSlot(kLesson, m);
BSlot brk([int m = 10]) => BSlot(kBreak, m);
BSlot lunch([int m = 40]) => BSlot(kLunch, m);

final full = day(480, [lesson(40), lesson(40), brk(), lesson(40), lesson(40), lunch(), lesson(40), lesson(40)]);
final shortFri = day(480, [lesson(40), lesson(40), brk(), lesson(40), lesson(40)]);

late Device owner;
late String school, term, ownerAccess, ownerPhone;
late List<String> gradeIds;
final classes = <String, String>{}; // name -> id hex

String id() => hexOf(newId());

/// Plans what the classes should have, sends it, waits for the engine, and says what it did.
Future<BellPlan> setBells(Map<String, BWeek> byClass, {String label = 'Bells'}) async {
  final t = readBells(owner.sync.db);
  final plan = planBells(t, [for (final e in byClass.entries) ClassWant(classes[e.key]!, e.value, label)], teaching: 31, newId: id);
  final refusedBefore = owner.count('changes', 'status = 3');
  if (plan.actions.isNotEmpty) sendBells(owner.sync, plan.actions, what: 'e2e');
  await owner.settled();
  expect(owner.count('changes', 'status = 3'), refusedBefore, reason: 'the engine refused: ${owner.sync.db.select('SELECT "values", error, code FROM changes WHERE status = 3')}');
  return plan;
}

BWeek week(String cls) {
  final t = readBells(owner.sync.db);
  return t.weekOf(t.streams[classes[cls]!]!.schedule)!;
}

String tables(Device d) {
  final t = readBells(d.sync.db);
  return [
    for (final s in t.schedules.values) '${s.id} ${s.name} ${s.base} ${s.days}',
    for (final p in t.periods.values) '${p.id} ${p.schedule} ${p.name} ${p.kind} ${p.starts} ${p.ends} ${p.position}',
    for (final s in t.streams.values) '${s.id} ${s.schedule}',
  ].join('\n');
}

/// The set of lines, order aside.
Set<String> lines(Device d) => tables(d).split('\n').toSet();

/// Makes a timetable here from the school's classes, sends it, and publishes it when [publish].
Future<String> makeTimetable(String name, {bool publish = false}) async {
  final data = loadGenData(owner.sync.db);
  final r = solve(TtInput(streams: data.input.streams, allocations: data.input.allocations, days: data.input.days, budgetMs: 5000, restarts: 3));
  expect(r.placements, isNotEmpty);
  expectNoClash(data.input, r);
  final tid = newId();
  owner.sync.act(
    'timetables',
    'generate',
    TimetablesGenerate(
      id: tid,
      term: bytesOf(term),
      name: name,
      slots: [for (final p in r.placements) TimetablesGenerate_SlotsItem(id: newId(), day: Int64(p.day), period: bytesOf(p.period), span: Int64(p.span), week: Int64.ZERO, allocation: bytesOf(p.allocation))],
    ),
    what: 'e2e generate',
  );
  await owner.settled();
  expect(owner.count('changes', 'status = 3'), 0, reason: 'the engine refused the timetable: ${owner.sync.db.select('SELECT error, code FROM changes WHERE status = 3')}');
  if (publish) {
    owner.sync.act('timetables', 'publish', TimetablesPublish(id: tid), what: 'e2e publish');
    await owner.settled();
    expect(owner.count('changes', 'status = 3'), 0, reason: 'the engine refused to publish: ${owner.sync.db.select('SELECT error, code FROM changes WHERE status = 3')}');
  }
  return hexOf(tid);
}

void main() {
  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Bells $stamp', 'description': 'test'});
    gradeIds = [];
    for (final g in ['Grade 1', 'Grade 2', 'Grade 3']) {
      final (_, r) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': g});
      gradeIds.add(r['id'] as String);
      for (final s in ['Mathematics', 'English']) {
        await call('POST', '/system/grades/${r['id']}/subjects', token: a, json: {'name': s});
      }
    }
    ownerPhone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Bells School', 'slug': 'bells-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    school = sch['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/${cur['id']}', token: a);
    final signed = await signIn(ownerPhone, 'Olive Owner');
    ownerAccess = signed['access'] as String;
    owner = await Device.make(school, signed);
    owner.sync.connect();
    await owner.live();
    await call('POST', '/schools/$school/refresh', token: ownerAccess);
    await until(() => owner.count('grades') >= 3 && owner.count('subjects') >= 6, what: 'the curriculum', seconds: 30);
  });

  test('bell times saved step by step, with draft and published timetables, are accepted by the engine', () async {
    final year = DateTime.now().year, day0 = DateTime.now().millisecondsSinceEpoch ~/ 86400000 * 86400000;
    term = id();
    owner.sync.act('terms', 'create', TermsCreate(id: bytesOf(term), year: Int64(year), number: Int64(1), name: 'Term 1', starts: Int64(day0 - 30 * 86400000), ends: Int64(day0 + 60 * 86400000)), what: 'term');
    // classes: Grade 1 Blue, Grade 2 East and West, Grade 3 Blue
    final grades = [for (final r in owner.sync.db.select('SELECT id, name FROM grades ORDER BY name')) (hexOf(r['id']), r['name'] as String)];
    for (final (g, name) in [(grades[0].$1, 'Blue'), (grades[1].$1, 'East'), (grades[1].$1, 'West'), (grades[2].$1, 'Blue')]) {
      final sid = id();
      owner.sync.act('streams', 'create', StreamsCreate(id: bytesOf(sid), grade: bytesOf(g), name: name, year: Int64(year)), what: 'class');
      classes['${grades.indexWhere((x) => x.$1 == g) + 1} $name'] = sid;
    }
    // two teachers, and what each class learns
    final ph = [randomPhone(), randomPhone()];
    for (final (i, n) in ['Tom Teacher', 'Tina Teacher'].indexed) {
      owner.sync.act('staff', 'add', StaffAdd(phone: ph[i], name: n, title: 'Teacher', teacher: true), what: 'teacher');
    }
    await owner.settled();
    await until(() => owner.sync.db.count('SELECT count(*) FROM teachers') >= 2, what: 'teachers', seconds: 20);
    final teachers = [for (final r in owner.sync.db.select('SELECT user FROM teachers')) hexOf(r['user'])];
    for (final e in classes.entries) {
      final grade = e.key.substring(0, 1);
      final gid = grades[int.parse(grade) - 1].$1;
      var k = 0;
      for (final r in owner.sync.db.select('SELECT id FROM subjects WHERE grade = ? ORDER BY name', [bytesOf(gid)])) {
        owner.sync.act(
          'allocations',
          'allocate',
          AllocationsAllocate(id: newId(), stream: bytesOf(e.value), subject: r['id'] as List<int>, teacher: bytesOf(teachers[k++ % 2]), weekly: Int64(6), doubles: Int64(1)),
          what: 'allocation',
        );
      }
    }
    await owner.settled();
    expect(owner.count('changes', 'status = 3'), 0, reason: '${owner.sync.db.select('SELECT error, code FROM changes WHERE status = 3')}');
    expect(owner.count('allocations'), 8);

    // 1 the first grade by hand, with a short Friday; the others take it as it is
    final w1 = BWeek.same(full).with_(5, shortFri);
    var p = await setBells({'1 Blue': w1});
    expect(p.actions.whereType<ScheduleCreate>(), hasLength(2));
    p = await setBells({'2 East': w1, '2 West': w1, '3 Blue': w1});
    expect(p.actions.every((a) => a is ClassSchedule), isTrue, reason: 'a copy only gives its classes the times');
    expect(owner.count('schedules'), 2);

    // 2 the first grade changes its times: in place, the copies follow
    final w2 = BWeek.same(full.withStart(465)).with_(5, shortFri.withStart(465));
    p = await setBells({'1 Blue': w2});
    expect(p.actions.every((a) => a is PeriodEdit), isTrue);
    for (final c in classes.keys) {
      expect(week(c), w2, reason: c);
    }

    // 3 another grade changes its times: a schedule of its own; 4 a class of a grade too
    final w3 = BWeek.same(day(480, [lesson(35), lesson(35), lesson(35), brk(15), lesson(35), lesson(35), lesson(35), lunch(30), lesson(35), lesson(35)]));
    p = await setBells({'3 Blue': w3}, label: 'Grade 3');
    expect(p.actions.whereType<ScheduleCreate>().single.name, 'Grade 3');
    p = await setBells({'2 West': BWeek.same(full.withStart(495))}, label: '2 West');
    expect(week('2 East'), w2);
    expect(week('2 West'), BWeek.same(full.withStart(495)));
    expect(owner.count('schedules'), 2 + 1 + 1);

    // 5 a timetable from classes with four different kinds of days: the engine's referee accepts it
    final draft = await makeTimetable('Draft one');
    expect(owner.count('slots', 'timetable = ?', [bytesOf(draft)]), greaterThan(30));
    final published = await makeTimetable('Published one', publish: true);
    final slotsBefore = owner.count('slots', 'timetable = ?', [bytesOf(published)]);
    final used = {for (final r in owner.sync.db.select('SELECT DISTINCT period FROM slots')) hexOf(r['period'])};
    expect(used, isNotEmpty);
    final oldPeriods = {for (final r in owner.sync.db.select('SELECT id, name, kind, starts, ends, position, schedule FROM periods WHERE id IN (SELECT period FROM slots)')) hexOf(r['id']): '${r['name']} ${r['kind']} ${r['position']} ${hexOf(r['schedule'])}'};

    // 6 with lessons in the periods: only times change, in place
    p = await setBells({'1 Blue': BWeek.same(full.withStart(450)).with_(5, shortFri.withStart(450))});
    expect(p.actions.whereType<ScheduleCreate>(), isEmpty, reason: 'times only: in place');
    expect(p.actions.whereType<PeriodDelete>(), isEmpty);
    // a break before lessons that sit there: a new schedule, the old one untouched
    final withBreak = day(450, [lesson(40), brk(), lesson(40), lesson(40), brk(), lesson(40), lesson(40), lunch(), lesson(40), lesson(40)]);
    p = await setBells({'1 Blue': BWeek.same(withBreak)}, label: 'Grade 1');
    expect(p.actions.whereType<ScheduleCreate>(), hasLength(1));
    expect(week('1 Blue'), BWeek.same(withBreak));
    // a short Friday where there was none, for a class whose lessons sit in the full periods: no stand-in on the old schedule
    p = await setBells({'2 East': BWeek.same(full.withStart(465)).with_(4, shortFri.withStart(465))}, label: '2 East');
    expect(week('2 East'), BWeek.same(full.withStart(465)).with_(4, shortFri.withStart(465)));
    // the lessons of the published timetable are where they were
    expect(owner.count('slots', 'timetable = ?', [bytesOf(published)]), slotsBefore);
    for (final r in owner.sync.db.select('SELECT id, name, kind, position, schedule FROM periods WHERE id IN (SELECT period FROM slots)')) {
      final was = oldPeriods[hexOf(r['id'])];
      if (was != null) expect('${r['name']} ${r['kind']} ${r['position']} ${hexOf(r['schedule'])}', was, reason: 'a period a lesson sits in is not renamed or moved');
    }
    // 7 another timetable from the changed times is accepted too
    final later = await makeTimetable('After the change');
    expect(owner.count('slots', 'timetable = ?', [bytesOf(later)]), greaterThan(30));

    // the engine does say no where it should (so a pass above means something): a period a lesson sits in cannot go
    final usedPeriod = owner.sync.db.value('SELECT period FROM slots LIMIT 1');
    owner.sync.act('periods', 'delete', PeriodsDelete(id: usedPeriod as List<int>), what: 'refused on purpose', local: (l) => l.remove('periods', {'id': usedPeriod}));
    await owner.settled();
    expect(owner.sync.db.first('SELECT code FROM changes WHERE status = 3')!['code'], 'period_in_use');
    expect(owner.count('periods', 'id = ?', [usedPeriod]), 1, reason: 'put back when the engine refused');

    // 8 what the engine holds is what this device holds: a device that downloads the school now sees the same
    final fresh = await Device.make(school, await signIn(ownerPhone, 'Olive Owner'));
    fresh.sync.connect();
    await fresh.live();
    await until(() => fresh.count('periods') == owner.count('periods') && fresh.count('schedules') == owner.count('schedules'), what: 'the same tables', seconds: 30);
    expect(lines(fresh), lines(owner));
    expect(owner.count('changes', 'status = 3'), 1, reason: 'only the one refused on purpose');
  }, timeout: const Timeout(Duration(minutes: 5)));
}

// A school in memory with the people of the person-page tests: a teacher (class teacher of 7 Blue, with work and exam marks to give), a bursar,
// a guardian of two children (invited, not in yet; owes fees; has a notice unread), a person who is both teacher and guardian, and an owner.
// [viewer] is who looks: owner, head (may list staff and roles, not pay), teacher (their own page), bursar (pay only), guardian.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const viewerHex = '0a0a0a0a0a0a0a0a0a0a0a0a';
Uint8List pid(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n & 255 : (i == 10 ? (n >> 8) & 255 : 0)]);
String phex(int n) => hexOf(pid(n));
const dayMs = 86400000;

/// Who is who in the school.
final teacher = phex(3), bursar = phex(4), guardian = phex(5), both = phex(6), owner = phex(7), newcomer = phex(8);

void put(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? pid(0) : t.contains('TEXT') ? '' : 0;
    }
  }
  db.execute('INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

Future<SchoolCtx> peopleSchool({String viewer = 'owner', List<(String, String)> grants = const [], bool test = false, int kidsInClass = 6}) async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('people$viewer');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final year = DateTime.now().year;
  void user(String id, String name, String? phone, {String? email}) => put(db, 'users', {'id': bytesOf(id), 'name': name, 'phone': phone, 'email': email});
  // whoever looks is one of these people (their own page), or somebody else
  final me = switch (viewer) { 'teacher' => teacher, 'guardian' => guardian, 'bursar' => bursar, _ => viewerHex };
  if (me == viewerHex) user(viewerHex, 'Vera Viewer', '+254700000001');
  user(teacher, 'Mary Teacher', '+254711000003', email: 'mary@example.org');
  user(bursar, 'Peter Bursar', '+254711000004');
  user(guardian, 'Jane Guardian', '+254711000005');
  user(both, 'Bella Both', '+254711000006');
  user(owner, 'Olive Owner', '+254711000007');
  user(newcomer, 'Nia Newcomer', '+254711000008');
  // the school
  put(db, 'curriculums', {'id': pid(1), 'name': 'CBC'});
  put(db, 'grades', {'id': pid(10), 'curriculum': pid(1), 'name': 'Grade 7', 'position': 7});
  put(db, 'terms', {'id': pid(2), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 60 * dayMs, 'ends': now + 60 * dayMs, 'created': now});
  put(db, 'streams', {'id': pid(20), 'grade': pid(10), 'name': 'Blue', 'year': year, 'created': now, 'updated': now});
  put(db, 'streams', {'id': pid(21), 'grade': pid(10), 'name': 'Red', 'year': year, 'created': now, 'updated': now});
  put(db, 'subjects', {'id': pid(30), 'grade': pid(10), 'name': 'Mathematics', 'position': 1});
  put(db, 'subjects', {'id': pid(31), 'grade': pid(10), 'name': 'English', 'position': 2});
  for (final (i, t) in ['Fractions', 'Decimals', 'Geometry', 'Algebra'].indexed) {
    put(db, 'topics', {'id': pid(40 + i), 'subject': pid(30), 'name': t, 'position': i});
  }
  // a published timetable: four lessons a day on every weekday, Mathematics of 7 Blue (Mary) and English of 7 Red (Mary), Mathematics of 7 Red (Bella)
  put(db, 'schedules', {'id': pid(150), 'name': 'Day', 'created': now});
  for (final (i, (a, b, kind, name)) in [(480, 520, 0, 'Lesson 1'), (520, 560, 0, 'Lesson 2'), (560, 580, 1, 'Break'), (580, 620, 0, 'Lesson 3'), (620, 660, 0, 'Lesson 4')].indexed) {
    put(db, 'periods', {'id': pid(151 + i), 'schedule': pid(150), 'name': name, 'starts': a, 'ends': b, 'kind': kind, 'position': i + 1});
  }
  db.execute('UPDATE streams SET schedule = ?', [pid(150)]);
  put(db, 'timetables', {'id': pid(160), 'term': pid(2), 'name': 'Term 1', 'status': 1, 'created': now, 'updated': now});
  var slot = 0;
  for (var day = 1; day <= 5; day++) {
    for (final (allocation, period) in [(50, 151), (51, 152), (52, 154), (50, 155)]) {
      if ((day + period) % 3 == 0) continue;
      put(db, 'slots', {'id': pid(200 + slot++), 'timetable': pid(160), 'day': day, 'period': pid(period), 'span': 1, 'week': 0, 'allocation': pid(allocation)});
    }
  }
  // staff
  put(db, 'staff', {'user': bytesOf(teacher), 'title': 'Mathematics teacher', 'status': 0, 'created': now - 300 * dayMs, 'updated': now});
  put(db, 'teachers', {'user': bytesOf(teacher), 'license': 'TSC-4471', 'issuer': 'TSC', 'created': now});
  put(db, 'memberships', {'user': bytesOf(teacher), 'owner': 0, 'status': 1, 'created': now - 300 * dayMs, 'updated': now});
  put(db, 'staff', {'user': bytesOf(bursar), 'title': 'Bursar', 'status': 1, 'created': now - 200 * dayMs, 'updated': now});
  put(db, 'memberships', {'user': bytesOf(bursar), 'owner': 0, 'status': 1, 'created': now - 200 * dayMs, 'updated': now});
  put(db, 'memberships', {'user': bytesOf(owner), 'owner': 1, 'status': 1, 'created': now - 400 * dayMs, 'updated': now});
  put(db, 'memberships', {'user': bytesOf(newcomer), 'owner': 0, 'status': 0, 'created': now - 2 * dayMs, 'updated': now});
  put(db, 'staff', {'user': bytesOf(newcomer), 'title': 'Cook', 'status': 0, 'created': now - 2 * dayMs, 'updated': now});
  put(db, 'staff', {'user': bytesOf(both), 'title': 'Teacher', 'status': 0, 'created': now - 100 * dayMs, 'updated': now});
  put(db, 'teachers', {'user': bytesOf(both), 'license': 'TSC-9', 'issuer': 'TSC', 'created': now});
  put(db, 'memberships', {'user': bytesOf(both), 'owner': 0, 'status': 1, 'created': now - 100 * dayMs, 'updated': now});
  put(db, 'allocations', {'id': pid(50), 'stream': pid(20), 'subject': pid(30), 'teacher': bytesOf(teacher), 'weekly': 4, 'doubles': 0});
  put(db, 'allocations', {'id': pid(51), 'stream': pid(21), 'subject': pid(31), 'teacher': bytesOf(teacher), 'weekly': 3, 'doubles': 0});
  put(db, 'allocations', {'id': pid(52), 'stream': pid(21), 'subject': pid(30), 'teacher': bytesOf(both), 'weekly': 2, 'doubles': 0});
  put(db, 'roles', {'id': bytesOf('000000000000000000000007'), 'name': 'Class teacher', 'locked': 0, 'enabled': 1, 'source': 0, 'created': now});
  put(db, 'relations', {'role': bytesOf('000000000000000000000007'), 'resource': 2, 'object': pid(20), 'kind': 0, 'holder': bytesOf(teacher), 'created': now});
  put(db, 'departments', {'id': pid(60), 'name': 'Sciences', 'created': now});
  put(db, 'assignments', {'staff': bytesOf(teacher), 'department': pid(60), 'head': 1, 'created': now});
  put(db, 'specialties', {'teacher': bytesOf(teacher), 'name': 'Mathematics', 'created': now});
  // students, guardians, money
  for (var i = 0; i < kidsInClass; i++) {
    put(db, 'students', {'id': pid(100 + i), 'name': 'Student ${i + 1}', 'number': 1000 + i, 'gender': i % 2, 'status': 0, 'created': now, 'updated': now});
    put(db, 'placements', {'stream': pid(20), 'student': pid(100 + i), 'joined': now - 50 * dayMs});
  }
  put(db, 'guardians', {'student': pid(100), 'user': bytesOf(guardian), 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 0, 'created': now, 'updated': now});
  put(db, 'guardians', {'student': pid(101), 'user': bytesOf(guardian), 'kind': 0, 'primary': 0, 'fees': 0, 'pickup': 1, 'created': now, 'updated': now});
  put(db, 'guardians', {'student': pid(102), 'user': bytesOf(both), 'kind': 1, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': now, 'updated': now});
  put(db, 'memberships', {'user': bytesOf(guardian), 'owner': 0, 'status': 0, 'created': now - 3 * dayMs, 'updated': now});
  put(db, 'structures', {'id': pid(70), 'name': 'Term fees', 'term': pid(2), 'resource': 0, 'due': now + dayMs, 'status': 1, 'staff': bytesOf(owner), 'created': now, 'updated': now});
  put(db, 'invoices', {'id': pid(71), 'student': pid(100), 'structure': pid(70), 'number': 1, 'total': 5000000, 'waived': 500000, 'due': now + dayMs, 'status': 1, 'created': now, 'updated': now, 'settled': 1000000});
  put(db, 'payments', {'id': pid(72), 'student': pid(100), 'amount': 1000000, 'method': 0, 'payer': 'Jane Guardian', 'paid': now - dayMs, 'status': 1, 'created': now});
  put(db, 'settlements', {'payment': pid(72), 'invoice': pid(71), 'amount': 1000000, 'created': now});
  put(db, 'notices', {'id': pid(80), 'title': 'Sports day', 'body': 'Friday', 'audience': 2, 'pinned': 0, 'published': now - 2 * dayMs, 'staff': bytesOf(owner), 'created': now, 'updated': now});
  put(db, 'notices', {'id': pid(81), 'title': 'Fees reminder', 'body': 'Pay', 'audience': 2, 'pinned': 0, 'published': now - dayMs, 'staff': bytesOf(owner), 'created': now, 'updated': now});
  put(db, 'notices', {'id': pid(82), 'title': 'Staff meeting', 'body': 'Monday', 'audience': 1, 'pinned': 0, 'published': now - dayMs, 'staff': bytesOf(owner), 'created': now, 'updated': now});
  put(db, 'reads', {'notice': pid(80), 'user': bytesOf(guardian), 'read': now - dayMs});
  // work and marks
  put(db, 'assessments', {'id': pid(90), 'allocation': pid(50), 'item': pid(91), 'kind': 0, 'title': 'Fractions test', 'marks': 20, 'due': now + 2 * dayMs, 'created': now, 'updated': now, 'accepted': now});
  put(db, 'homeworks', {'id': pid(92), 'allocation': pid(50), 'title': 'Decimals at home', 'marks': 10, 'due': now + 3 * dayMs, 'created': now, 'updated': now, 'accepted': now, 'shared': 1});
  put(db, 'coverage', {'homework': pid(92), 'item': pid(40), 'kind': 0});
  for (var i = 0; i < 4; i++) {
    put(db, 'results', {'student': pid(100 + i), 'item': pid(90), 'kind': 0, 'score': 10 + i, 'marker': 1, 'status': 1, 'updated': now});
  }
  put(db, 'exams', {'id': pid(95), 'name': 'Midterm', 'term': pid(2), 'starts': now, 'ends': now + 3 * dayMs, 'status': 2, 'staff': bytesOf(owner), 'created': now, 'updated': now});
  put(db, 'papers', {'id': pid(96), 'exam': pid(95), 'grade': pid(10), 'subject': pid(30), 'marks': 100});
  for (var i = 0; i < 2; i++) {
    put(db, 'results', {'student': pid(100 + i), 'item': pid(96), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': now});
  }
  for (var k = 1; k <= 3; k++) {
    put(db, 'registers', {'stream': pid(20), 'day': now - k * dayMs, 'staff': bytesOf(teacher), 'created': now});
  }
  Map<String, Object?> g(String table, String action) => {'r': cat.table(table)!.id, 'a': cat.table(table)!.action(action)!.id, 's': 0, 'o': null, 'g': null, 'u': null};
  final lines = <(String, String)>[
    if (viewer == 'head') ...[('staff', 'list'), ('staff', 'view'), ('teachers', 'list'), ('relations', 'list'), ('memberships', 'view'), ('memberships', 'resend'), ('staff', 'status'), ('assessments', 'list'), ('homeworks', 'list'), ('registers', 'view'), ('students', 'view'), ('invoices', 'list'), ('notices', 'list')],
    if (viewer == 'bursar') ...[('pay', 'list'), ('pay', 'view'), ('pay', 'set'), ('payslips', 'list'), ('staff', 'list'), ('invoices', 'list'), ('payments', 'list')],
    if (viewer == 'teacher') ...[('payslips', 'mine'), ('advances', 'request')],
    if (viewer == 'guardian') ...[('notices', 'list')],
    ...grants,
  ];
  final access = Access.compute(db, me, cat, {'owner': viewer == 'owner', 'can': [for (final x in lines) g(x.$1, x.$2)]}, false, true, test);
  db.touch({for (final t in ['users', 'staff', 'teachers', 'memberships', 'streams', 'grades', 'subjects', 'allocations', 'students', 'placements', 'guardians', 'relations', 'roles', 'assignments', 'departments', 'specialties', 'invoices', 'payments', 'settlements', 'notices', 'reads', 'assessments', 'homeworks', 'results', 'exams', 'papers', 'registers', 'coverage', 'topics', 'schedules', 'periods', 'timetables', 'slots']) t});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

/// A tab of a person's page by its name: a word in the bar, or an icon with the name as its tooltip.
Finder personTab(String name) {
  final icons = find.byKey(const Key('person-tabs-icons'));
  return icons.evaluate().isNotEmpty ? find.descendant(of: icons, matching: find.byTooltip(name)) : find.descendant(of: find.byType(Segments<String>), matching: find.text(name));
}

Future<void> openPersonTab(WidgetTester t, String name) async {
  await t.ensureVisible(personTab(name));
  await t.pumpAndSettle();
  await t.tap(personTab(name));
  await t.pumpAndSettle();
}

// Extra sample rows for Sunrise Academy, one function per area so sections can add what their
// screens need without touching demo.dart. Called inside the seeding transaction.

import 'dart:typed_data';

import 'catalogue.dart';
import 'demo.dart';
import 'ids.dart';

void seedMore(Seed s, Uint8List me) {
  seedChildren(s, me);
  seedClasses(s, me);
  seedOfficeA(s, me);
  seedOfficeB(s, me);
}

void seedChildren(Seed s, Uint8List me) {}
void seedClasses(Seed s, Uint8List me) {}
/// People, roles and access, students, terms: what each role allows (with relation guards), a
/// department, more invites and guardians, an official learner number, a draft timetable.
void seedOfficeA(Seed s, Uint8List me) {
  final db = s.db;
  final cat = Catalogue.current;
  if (cat == null) return;
  Uint8List? role(String n) => db.value('SELECT id FROM roles WHERE name = ?', [n]) as Uint8List?;
  Uint8List? user(String n) => db.value('SELECT id FROM users WHERE name = ?', [n]) as Uint8List?;
  void allow(String r, String table, List<String> actions, [int? guard]) {
    final rid = role(r);
    final res = cat.table(table);
    if (rid == null || res == null) return;
    for (final a in actions) {
      final act = res.action(a);
      if (act != null) s.ins('permissions', {'role': rid, 'resource': res.id, 'action': act.id, 'guard': guard, 'created': s.ms});
    }
  }

  // what each role allows (guards: 1 guardian, 2 teaches, 3 class, 4 author, 9 colleague)
  for (final t in ['staff', 'memberships', 'students', 'guardians', 'placements', 'terms', 'streams', 'timetables', 'notices', 'roles', 'relations', 'structures', 'invoices', 'payments']) {
    final res = cat.table(t)!;
    allow('Manager', t, [for (final a in res.actions) if (a.kind != 'local') a.name]);
  }
  allow('Class teacher', 'students', ['list', 'view']);
  allow('Class teacher', 'registers', ['view', 'take', 'reopen'], 3);
  allow('Class teacher', 'attendance', ['view', 'mark', 'excuse', 'reason'], 3);
  allow('Class teacher', 'reports', ['view', 'comment'], 3);
  allow('Class teacher', 'guardians', ['list', 'contact'], 3);
  allow('Subject teacher', 'assessments', ['list', 'view', 'create', 'edit', 'questions'], 2);
  allow('Subject teacher', 'homeworks', ['list', 'view', 'set', 'edit'], 2);
  allow('Subject teacher', 'results', ['view', 'scan', 'score', 'review'], 2);
  allow('Subject teacher', 'students', ['list'], 2);
  allow('Guardian', 'students', ['view'], 1);
  allow('Guardian', 'invoices', ['list', 'view'], 1);
  allow('Guardian', 'payments', ['list', 'view', 'receipt'], 1);
  allow('Guardian', 'reports', ['view'], 1);
  allow('Guardian', 'attendance', ['view', 'reason'], 1);
  allow('Bursar', 'structures', ['list', 'create', 'edit', 'publish', 'close']);
  allow('Bursar', 'invoices', ['list', 'view', 'charge', 'cancel', 'send', 'export']);
  allow('Bursar', 'payments', ['list', 'view', 'cash', 'bank', 'apply', 'reverse', 'receipt']);
  allow('Bursar', 'waivers', ['list', 'create']);
  allow('Bursar', 'requests', ['view', 'push', 'cancel']);
  allow('Bursar', 'students', ['list']);
  allow('Bursar', 'guardians', ['list', 'contact']);
  allow('Nurse', 'visits', ['list', 'view', 'log', 'edit', 'home']);
  allow('Nurse', 'conditions', ['critical', 'view', 'add', 'edit']);
  allow('Nurse', 'students', ['list', 'view']);
  allow('Nurse', 'guardians', ['contact']);
  allow('Register cover', 'registers', ['view', 'take'], 3);
  allow('Register cover', 'attendance', ['view', 'mark'], 3);

  // a custom role, a department that holds a role, temporary roles
  final exams = s.id('66');
  s.ins('roles', {'id': exams, 'name': 'Exams officer', 'description': 'Runs exams and publishes report cards', 'locked': 0, 'enabled': 1, 'source': 0, 'created': s.ms});
  allow('Exams officer', 'exams', ['list', 'create', 'edit', 'schedule', 'publish']);
  allow('Exams officer', 'papers', ['view', 'add', 'edit']);
  allow('Exams officer', 'reports', ['view', 'publish', 'print']);
  s.ins('roles', {'id': s.id('66'), 'name': 'Accounts clerk', 'locked': 0, 'enabled': 0, 'source': 0, 'created': s.ms});
  final sci = s.id();
  s.ins('departments', {'id': sci, 'name': 'Sciences', 'description': 'Science and Maths teachers', 'created': s.ms});
  for (final n in ['Grace Achieng', 'Ruth Chebet']) {
    final u = user(n);
    if (u != null) s.ins('assignments', {'staff': u, 'department': sci, 'head': n == 'Ruth Chebet' ? 1 : 0, 'created': s.ms});
  }
  final esther = user('Esther Wambui'), ruth = user('Ruth Chebet');
  final school = bytesOf(demoSunrise);
  if (esther != null) {
    s.ins('relations', {'role': role('Manager'), 'resource': 0, 'object': school, 'kind': 0, 'holder': esther, 'grantor': me, 'created': s.ms});
    s.ins('relations', {'role': exams, 'resource': 0, 'object': school, 'kind': 0, 'holder': esther, 'grantor': me, 'expires': s.ms + 40 * 86400000, 'created': s.ms});
  }
  if (ruth != null) s.ins('relations', {'role': role('Bursar'), 'resource': 0, 'object': school, 'kind': 0, 'holder': ruth, 'grantor': me, 'expires': s.ms + 25 * 86400000, 'created': s.ms});
  s.ins('relations', {'role': exams, 'resource': 5, 'object': sci, 'kind': 1, 'holder': sci, 'grantor': me, 'created': s.ms});

  // people: a staff member on leave, another invite (older), a cook with no role
  final lydia = s.id();
  s.ins('users', {'id': lydia, 'name': 'Lydia Barasa', 'phone': '+254700000201'});
  s.ins('memberships', {'user': lydia, 'owner': 0, 'status': 1, 'created': s.ms - 400 * 86400000, 'updated': s.ms});
  s.ins('staff', {'user': lydia, 'title': 'Teacher', 'status': 1, 'created': s.ms, 'updated': s.ms});
  s.ins('teachers', {'user': lydia, 'license': 'TSC 551208', 'issuer': 'TSC', 'created': s.ms});
  final joseph = s.id();
  s.ins('users', {'id': joseph, 'name': 'Joseph Ndungu', 'phone': '+254700000202'});
  s.ins('memberships', {'user': joseph, 'owner': 0, 'status': 1, 'created': s.ms - 300 * 86400000, 'updated': s.ms});
  s.ins('staff', {'user': joseph, 'title': 'Cook', 'status': 0, 'created': s.ms, 'updated': s.ms});
  final mary = s.id();
  s.ins('users', {'id': mary, 'name': 'Mary Njeri', 'phone': '+254712000440'});
  s.ins('memberships', {'user': mary, 'owner': 0, 'status': 0, 'inviter': me, 'created': s.ms - 4 * 86400000, 'updated': s.ms});
  s.ins('staff', {'user': mary, 'title': 'Teacher', 'status': 0, 'created': s.ms, 'updated': s.ms});

  // guardians: most of 7 Blue have one in the app; a few only invited
  final blue = db.value("SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name = 'Grade 7' AND s.name = 'Blue'");
  final kids = db.select('SELECT st.id, st.name FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? ORDER BY st.number', [blue]);
  var k = 0;
  for (final c in kids.skip(1).take(16)) {
    final gid = s.id();
    final last = (c['name'] as String).split(' ').last;
    final first = ['Agnes', 'Peter', 'Wanjiru', 'James', 'Mary', 'Hussein', 'Lilian', 'Paul'][k % 8];
    s.ins('users', {'id': gid, 'name': '$first $last', 'phone': '+2547220${(10000 + k).toString()}'});
    s.ins('memberships', {'user': gid, 'owner': 0, 'status': k % 5 == 4 ? 0 : 1, 'created': s.ms - 200 * 86400000, 'updated': s.ms});
    s.ins('guardians', {'student': c['id'], 'user': gid, 'kind': k % 2, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
    k++;
  }
  final amina = db.value("SELECT id FROM students WHERE name = 'Amina Achieng'");
  if (amina != null) {
    final dad = s.id();
    s.ins('users', {'id': dad, 'name': 'Peter Achieng', 'phone': '+254722111222'});
    s.ins('memberships', {'user': dad, 'owner': 0, 'status': 1, 'created': s.ms, 'updated': s.ms});
    s.ins('guardians', {'student': amina, 'user': dad, 'kind': 1, 'primary': 0, 'fees': 1, 'pickup': 1, 'created': s.ms, 'updated': s.ms});
    s.ins('identifiers', {'student': amina, 'scheme': 'UPI', 'value': 'K4Q7-2231-0091', 'created': s.ms});
    // she started the year in 7 Red and moved to 7 Blue
    final red = db.value("SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE g.name = 'Grade 7' AND s.name = 'Red'");
    if (red != null) s.ins('placements', {'stream': red, 'student': amina, 'joined': s.ms - 330 * 86400000, 'left': s.ms - 300 * 86400000});
  }

  // terms and timetable: last year's term 3, a second bell schedule, a draft timetable
  final y = s.now.year;
  s.ins('terms', {'id': s.id(), 'year': y - 1, 'number': 3, 'name': 'Term 3 ${y - 1}', 'starts': s.ms - 150 * 86400000, 'ends': s.ms - 90 * 86400000, 'created': s.ms});
  final lower = s.id();
  s.ins('schedules', {'id': lower, 'name': 'Lower primary', 'created': s.ms});
  final times = [(480, 515, 0, 'Period 1'), (515, 550, 0, 'Period 2'), (550, 580, 1, 'Break'), (580, 615, 0, 'Period 3'), (615, 650, 0, 'Period 4'), (650, 720, 2, 'Lunch'), (720, 755, 0, 'Period 5')];
  for (var i = 0; i < times.length; i++) {
    s.ins('periods', {'id': s.id(), 'schedule': lower, 'name': times[i].$4, 'starts': times[i].$1, 'ends': times[i].$2, 'kind': times[i].$3, 'position': i});
  }
  final term = db.value('SELECT id FROM terms WHERE starts <= ? AND ends >= ? LIMIT 1', [s.ms, s.ms]);
  if (term != null) s.ins('timetables', {'id': s.id(), 'term': term, 'name': 'Term 1 $y (draft 2)', 'status': 0, 'staff': me, 'created': s.ms - 86400000, 'updated': s.ms - 3600000});
}
void seedOfficeB(Seed s, Uint8List me) {}

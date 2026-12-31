// A department with people of every rank, meetings of every kind and minutes written as entries and as one text, for the tests and pictures of the
// Departments pages. Built on the school of shell_kit (department Sciences, idOf(150); people idOf(130..132); me, myHex).
import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'harness.dart' show idOf;
import 'shell_kit.dart' show Who, insertRow, myHex, schoolOf, shellCat, whos;

/// The ids the tests look for.
abstract final class D {
  static final dept = idOf(150);
  static final head = idOf(130), deputy = idOf(131), member = idOf(132), guest = idOf(133), scribe = idOf(134);
  static final coming = idOf(200), held = idOf(201), oldText = idOf(202), calledOff = idOf(203);
  static final v1 = idOf(210), v2 = idOf(211), oldV = idOf(212);
  static final task = idOf(224);
  static List<int> e(int n) => idOf(220 + n);
}

const _day = 86400000;

/// [meetings] false leaves the department with its people only.
void fillDepartment(Db db, {bool meetings = true, bool records = true}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final me = bytesOf(myHex);
  for (final (id, name) in [(D.guest, 'Grace Guest'), (D.scribe, 'Sam Scribe')]) {
    insertRow(db, 'users', {'id': id, 'name': name, 'phone': '+2547200001${id[11]}'});
    insertRow(db, 'staff', {'user': id, 'title': 'Teacher', 'status': 0, 'created': now, 'updated': now});
    insertRow(db, 'memberships', {'user': id, 'status': 1, 'created': now});
  }
  db.execute('UPDATE users SET name = ? WHERE id = ?', ['Hana Head', D.head]);
  db.execute('UPDATE users SET name = ? WHERE id = ?', ['Dan Deputy', D.deputy]);
  db.execute('UPDATE users SET name = ? WHERE id = ?', ['Mia Member', D.member]);
  for (final (u, head, deputy) in [(D.head, 1, 0), (D.deputy, 0, 1), (D.member, 0, 0), (D.scribe, 0, 0)]) {
    insertRow(db, 'assignments', {'staff': u, 'department': D.dept, 'head': head, 'deputy': deputy, 'created': now});
  }
  insertRow(db, 'assignments', {'staff': me, 'department': D.dept, 'head': 0, 'deputy': 0, 'created': now});
  if (records) {
    insertRow(db, 'dept_records', {'id': idOf(240), 'department': D.dept, 'title': 'Lab rules', 'body': 'Goggles on.', 'day': now - 40 * _day, 'open': 1, 'staff': D.head, 'created': now, 'updated': now});
  }
  if (!meetings) return;
  void meeting(List<int> id, String title, int starts, int status, {String? place, String? agenda, List<int>? scribe}) {
    insertRow(db, 'dept_meetings', {'id': id, 'department': D.dept, 'title': title, 'starts': starts, 'ends': starts + 3600000, 'place': place, 'agenda': agenda, 'status': status, 'scribe': scribe, 'staff': D.head, 'created': now, 'updated': now});
    for (final u in [D.head, D.deputy, D.member, D.scribe, D.guest, me]) {
      if (u == D.guest && id != D.held && id != D.coming) continue;
      insertRow(db, 'dept_invites', {'meeting': id, 'user': u, 'attendance': status == 1 ? (u == D.member ? 3 : 1) : 0, 'created': now, 'updated': now});
    }
  }

  meeting(D.coming, 'Review of the term', now + 6 * _day, 0, place: 'Lab', agenda: 'Marks and the end of term', scribe: D.scribe);
  meeting(D.held, 'Term planning', now - 5 * _day, 1, place: 'Staff room', agenda: 'Timetable and subjects', scribe: D.scribe);
  meeting(D.oldText, 'Budget meeting', now - 40 * _day, 1, place: 'Library');
  meeting(D.calledOff, 'Equipment check', now + 12 * _day, 2);
  void minutes(List<int> id, List<int> meet, int version, int status, String body, String? decisions) =>
      insertRow(db, 'dept_minutes', {'id': id, 'meeting': meet, 'version': version, 'body': body, 'decisions': decisions, 'status': status, 'author': D.scribe, 'created': now, 'updated': now, 'published': status == 1 ? now - 4 * _day : null});
  void entry(int n, List<int> minutesId, List<int> meet, int pos, List<int>? person, String said, {int kind = 0, List<int>? who, int? due, int mins = 0}) => insertRow(db, 'dept_entries', {
    'id': D.e(n),
    'minutes': minutesId,
    'meeting': meet,
    'pos': pos,
    'person': person,
    'said': said,
    'kind': kind,
    'who': who,
    'due': due,
    'at': now - 5 * _day + mins * 60000,
    'created': now,
    'updated': now,
  });
  minutes(D.v1, D.held, 1, 1, 'Hana Head: The timetable was agreed.', 'Publish the timetable on Friday');
  entry(1, D.v1, D.held, 0, null, 'The meeting began with the minutes of the last one.', mins: 1);
  entry(2, D.v1, D.held, 1, D.head, 'The timetable was agreed. Music is an optional subject in every grade, and practical studies are taken jointly by all classes.', mins: 4);
  entry(3, D.v1, D.held, 2, D.deputy, 'Publish the timetable on Friday', kind: 1, mins: 9);
  entry(4, D.v1, D.held, 3, D.head, 'Put the timetable on the notice board', kind: 2, who: D.member, due: now + 3 * _day, mins: 12);
  insertRow(db, 'dept_tasks', {'id': D.e(4), 'meeting': D.held, 'minutes': D.v1, 'what': 'Put the timetable on the notice board', 'who': D.member, 'due': now + 3 * _day, 'created': now, 'updated': now});
  entry(5, D.v1, D.held, 4, D.deputy, 'The labs need new goggles before March.', mins: 16);
  minutes(D.v2, D.held, 2, 0, 'draft', null);
  entry(6, D.v2, D.held, 0, D.head, 'A draft entry of the next version.', mins: 1);
  minutes(D.oldV, D.oldText, 1, 1, 'We agreed to **order chemicals** and goggles.\n\n- Chemicals first\n- Goggles in March', 'Order chemicals');
  insertRow(db, 'dept_tasks', {'id': idOf(230), 'meeting': D.oldText, 'minutes': D.oldV, 'what': 'Get three quotes', 'who': D.member, 'due': now - 30 * _day, 'created': now, 'updated': now});
}

// ---------- pages and people for the tests ----------

/// One line of what a person may do; [rule] is the relationship it is conditioned on (Rel.heads, Rel.deputies ...).
Grant grantOf(String table, String action, {int? rule}) => Grant(shellCat.table(table)!.id, shellCat.table(table)!.action(action)!.id, Scope.school, null, null, rule);

/// The school as a person with these lines of access (or the owner) sees it.
SchoolCtx ctxFor(SchoolSync sync, {bool owner = true, List<Grant> grants = const []}) => SchoolCtx(
  id: 'a' * 24,
  name: 'Test School',
  sync: sync,
  access: Access.compute(sync.db, myHex, shellCat, {'owner': owner, 'can': [for (final g in grants) g.toJson()]}, false, true, false),
  currency: 'KES',
  openSection: (_) {},
);

/// A page in the app's own theme and fonts, at a size and text scale.
Future<void> pumpThemed(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 844), double text = 1}) async {
  forgetOpenDialogs();
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(School(
    ctx: s,
    child: MaterialApp(
      theme: schoolTheme(),
      debugShowCheckedModeBanner: false,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
      home: page,
    ),
  ));
  await t.pump(const Duration(milliseconds: 600));
  await t.pump(const Duration(milliseconds: 600));
}

/// A school for the Departments tests: the shell's full school with the department filled in.
SchoolSync deptSync({bool meetings = true, bool records = true, Who? who}) {
  final sync = schoolOf(who ?? whos.first, full: true);
  fillDepartment(sync.db, meetings: meetings, records: records);
  return sync;
}

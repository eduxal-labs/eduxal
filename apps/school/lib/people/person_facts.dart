// One person's page: what the head and the choice of tabs need, read once; and which tabs the person has and the viewer may see.
//
// A person can be several things at once (a teacher who is also a guardian, an owner who teaches): the tabs of all of them are shown, each once.
// A tab is there only when it means something for this person AND the viewer may see what it holds; a tab never shows what the school
// did not send to this device (the rows on the device are what the viewer may see), it only says so when nothing is there.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart' show Scope;
import '../data/db.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart' show streamName;
import '../ui/scope.dart';

/// What a person is in this school.
enum PersonRole { teacher, staff, guardian }

class PersonFacts {
  PersonFacts({required this.user, required this.p, required this.classes, required this.kids, required this.depts, required this.leads, required this.lessons, required this.owners, required this.teachesNow});
  final String user;

  /// users + staff + memberships + teachers in one row; null when the person is not on this device.
  final Map<String, Object?>? p;

  /// The classes they teach (distinct), and the lessons a week they are given.
  final int classes, lessons;

  /// How many owners the school has (the last one cannot stop being one), and how many classes they teach now (a teacher who still teaches cannot stop).
  final int owners, teachesNow;

  /// Children they are guardian of, departments they belong to, classes they are class teacher of.
  final int kids, depts;

  /// The classes they are class teacher of, by name.
  final List<String> leads;
  int get classTeacherOf => leads.length;

  bool get here => p != null;
  String get name => (p?['name'] as String?) ?? '';
  bool get owner => p?['owner'] == 1;
  bool get isTeacher => p?['teacher'] != null || classes > 0;
  bool get isStaff => p?['staffUser'] != null || owner;
  bool get isGuardian => kids > 0;

  /// They are none of these yet (invited to the school, with no job or child): they are treated as staff, so they have a page.
  bool get isMember => !isTeacher && !isStaff && !isGuardian;

  /// The kinds this person is, in the order the page reads them.
  Set<PersonRole> get roles => {if (isTeacher) PersonRole.teacher, if (isStaff || isMember) PersonRole.staff, if (isGuardian) PersonRole.guardian};

  /// Works at the school (staff or teacher), as opposed to only being somebody's guardian.
  bool get works => isTeacher || isStaff || isMember;
  String? get phone => p?['phone'] as String?;
  int get status => (p?['status'] as int?) ?? 0;
  String get title => (p?['title'] as String?) ?? '';
  bool get waitingInvite => p?['member'] == 0;
}

/// Read the facts of [user] from the device.
PersonFacts readFacts(Db db, String user) {
  final id = bytesOf(user);
  final p = db.first(
    'SELECT u.name, u.phone, u.email, u.photo, st.user AS staffUser, st.title, st.status, st.created, m.owner, m.status AS member, m.created AS joined, m.expires, t.license, t.issuer, t.user AS teacher '
    'FROM users u LEFT JOIN staff st ON st.user = u.id LEFT JOIN memberships m ON m.user = u.id LEFT JOIN teachers t ON t.user = u.id WHERE u.id = ?',
    [id],
  );
  final rows = db.select('SELECT a.stream, a.weekly FROM allocations a WHERE a.teacher = ? AND a.stream NOT IN (SELECT id FROM streams WHERE closed IS NOT NULL)', [id]);
  return PersonFacts(
    user: user,
    p: p,
    classes: {for (final r in rows) hexOf(r['stream'])}.length,
    lessons: rows.fold<int>(0, (n, r) => n + ((r['weekly'] as int?) ?? 0)),
    owners: db.count('SELECT count(*) FROM memberships WHERE owner = 1 AND status = 1'),
    teachesNow: rows.length,
    kids: db.count('SELECT count(*) FROM guardians WHERE user = ?', [id]),
    depts: db.count('SELECT count(*) FROM assignments WHERE staff = ?', [id]),
    leads: [
      for (final r in db.select(
        'SELECT object FROM relations WHERE role = ? AND resource = ? AND kind = 0 AND holder = ? AND (expires IS NULL OR expires > ?)',
        [bytesOf(classTeacherRoleHex), Scope.stream, id, DateTime.now().millisecondsSinceEpoch],
      ))
        streamName(db, hexOf(r['object'])),
    ],
  );
}

/// The Class teacher role of a school's defaults (the same fixed id as in class_teacher.dart).
const classTeacherRoleHex = '000000000000000000000007';

/// The tables a person's page follows.
const personTables = {'users', 'staff', 'memberships', 'teachers', 'allocations', 'streams', 'guardians', 'assignments', 'relations', 'roles', 'departments', 'specialties'};

// ---------- the tabs ----------

typedef PersonTabDef = ({String key, String label, IconData icon});

const _tabs = <String, PersonTabDef>{
  'overview': (key: 'overview', label: 'Overview', icon: LucideIcons.layoutGrid),
  'classes': (key: 'classes', label: 'Classes and subjects', icon: LucideIcons.bookOpen),
  'timetable': (key: 'timetable', label: 'Timetable', icon: LucideIcons.calendarDays),
  'work': (key: 'work', label: 'Work', icon: LucideIcons.clipboardCheck),
  'departments': (key: 'departments', label: 'Departments and specialties', icon: LucideIcons.building2),
  'duties': (key: 'duties', label: 'Duties', icon: LucideIcons.listTodo),
  'children': (key: 'children', label: 'Children', icon: LucideIcons.baby),
  'fees': (key: 'fees', label: 'Fees and payments', icon: LucideIcons.wallet),
  'notices': (key: 'notices', label: 'Notices', icon: LucideIcons.megaphone),
  'leave': (key: 'leave', label: 'Attendance and leave', icon: LucideIcons.calendarCheck),
  'pay': (key: 'pay', label: 'Pay', icon: LucideIcons.banknote),
  'docs': (key: 'docs', label: 'Documents and ID', icon: LucideIcons.idCard),
  'access': (key: 'access', label: 'Roles and access', icon: LucideIcons.keyRound),
};

/// The name of a tab (for the bar, its tooltip and the heading above a tab's content).
String personTabLabel(String key, {PersonFacts? facts}) {
  // a teacher has specialties as well; other staff only departments; a guardian's access is only an app and an invite
  if (key == 'departments' && facts != null && !facts.isTeacher) return 'Departments';
  if (key == 'access' && facts != null && !facts.works) return 'Access';
  return _tabs[key]?.label ?? key;
}

/// May [s]'s user see this person's pay? Their own always; others' by the finance rights the school gave them.
bool mayShowPay(SchoolCtx s, String user) => user == s.me ? s.access.staff && (s.access.anywhere('payslips', 'mine') || s.access.anywhere('advances', 'request')) : s.access.anywhere('pay', 'view') || s.access.anywhere('payslips', 'list');

/// The tabs of this person that this viewer may open, in reading order.
List<PersonTabDef> personTabs(SchoolCtx s, PersonFacts f) {
  final a = s.access, self = f.user == s.me;
  final keys = <String>['overview'];
  if (f.isTeacher) {
    keys.add('classes');
    if (self || a.wholeTimetable() || a.anywhere('slots', 'view')) keys.add('timetable');
    if (self || a.anywhere('assessments', 'list') || a.anywhere('homeworks', 'list')) keys.add('work');
  }
  if (f.works) keys.add('departments');
  // other staff (and anyone not teaching): what they are given to do besides
  if (f.works && !f.isTeacher) keys.add('duties');
  if (f.isGuardian) {
    keys.add('children');
    if (a.anywhere('invoices', 'list') || a.anywhere('payments', 'list')) keys.add('fees');
    if (a.anywhere('notices', 'list') || a.anywhere('notices', 'view')) keys.add('notices');
  }
  if (f.works && (self || a.anywhere('staff', 'view') || a.anywhere('staff', 'list') || a.anywhere('registers', 'view'))) keys.add('leave');
  if (f.works && mayShowPay(s, f.user)) keys.add('pay');
  if (f.isTeacher || (f.works && self)) keys.add('docs');
  if (self || a.anywhere('relations', 'list') || a.anywhere('memberships', 'view') || a.anywhere('memberships', 'list') || a.owner) keys.add('access');
  return [for (final k in keys) _tabs[k]!];
}

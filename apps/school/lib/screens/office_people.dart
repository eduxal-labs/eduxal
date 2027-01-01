// What People reads about staff: the rows of staff, teachers and invites (people_tabs.dart shows them; the invites tab is in staff_invites.dart).
// The invite form and one person's page are in office_a_people.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart' show Scope;
import '../data/db.dart';
import '../data/ids.dart';
import '../data/people.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_people.dart';
import 'office_departments.dart';
import 'specialties.dart';
import 'staff_invites.dart' show InviteRow, invitesOf, notGuardian;

const staffStatus = {0: 'Active', 1: 'On leave', 2: 'Left'};

class StaffRow {
  const StaffRow(this.id, this.name, this.phone, this.title, this.status, this.roles, this.waiting);
  final String id;
  final String name;
  final String phone;
  final String title;
  final int status;
  final String roles;
  final bool waiting;
}

class TeacherRow {
  const TeacherRow(this.id, this.name, this.license, this.status, this.teaches, this.waiting, {this.specialties = const []});
  final String id;
  final String name;
  final String? license;
  final int status;

  /// "Mathematics 7 Blue, 8 Red · English 7 Blue", or empty when they teach no class yet.
  final String teaches;
  final bool waiting;

  /// The subjects they are trained to teach (what rows show instead of their classes).
  final List<String> specialties;
}

class PeopleData {
  const PeopleData(this.staff, this.invites, this.guardians, this.guardiansIn, this.owners, this.teachers, {this.teacherRows = const [], this.departments = const []});
  final List<StaffRow> staff;
  final List<InviteRow> invites;
  final int guardians;
  final int guardiansIn;
  final List<String> owners;
  final int teachers;
  final List<TeacherRow> teacherRows;
  final List<DeptRow> departments;
}

/// A person's roles in plain words: "Owner · Class teacher 7 Blue · Teaches Mathematics".
String rolesOf(Db db, Object user) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final parts = <String>[];
  if (db.count('SELECT count(*) FROM memberships WHERE user = ? AND owner = 1', [user]) > 0) parts.add('Owner');
  for (final r in db.select(
    'SELECT ro.name, re.resource, re.object, re.expires FROM relations re JOIN roles ro ON ro.id = re.role '
    'WHERE ro.enabled = 1 AND (re.expires IS NULL OR re.expires > ?) AND ((re.kind = 0 AND re.holder = ?) '
    'OR (re.kind = 1 AND re.holder IN (SELECT department FROM assignments WHERE staff = ?))) ORDER BY ro.name',
    [now, user, user],
  )) {
    final scope = r['resource'] as int;
    final where = scope == 0 ? '' : ' ${placeName(db, scope, r['object'])}';
    final until = r['expires'] == null ? '' : ' until ${date(r['expires'] as int)}';
    parts.add('${r['name']}$where$until');
  }
  final subjects = [
    for (final r in db.select('SELECT DISTINCT s.name FROM allocations a JOIN subjects s ON s.id = a.subject WHERE a.teacher = ? AND $openClass ORDER BY s.name', [user])) r['name'] as String,
  ];
  if (subjects.isNotEmpty) parts.add('Teaches ${subjects.join(', ')}');
  return parts.isEmpty ? 'No role' : parts.join(' · ');
}

PeopleData peopleData(Db db) {
  final waitUsers = {...waitingIds(db, 'staff'), ...waitingIds(db, 'memberships')};
  final staff = [
    for (final r in db.select(
      'SELECT u.id, u.name, u.phone, st.title, st.status FROM staff st JOIN users u ON u.id = st.user '
      'LEFT JOIN memberships m ON m.user = st.user WHERE m.status IS NULL OR m.status = 1 '
      // owners run the school even when they were never added as staff, so they are listed too
      "UNION SELECT u.id, u.name, u.phone, '' AS title, 0 AS status FROM memberships m JOIN users u ON u.id = m.user "
      'WHERE m.user IN ($ownersWithoutStaff) ORDER BY 2',
    ))
      StaffRow(
        hexOf(r['id']),
        r['name'] as String,
        (r['phone'] as String?) ?? '',
        (r['title'] as String?) ?? '',
        (r['status'] as int?) ?? 0,
        rolesOf(db, r['id']!),
        waitUsers.contains(hexOf(r['id'])),
      ),
  ];
  final invites = invitesOf(db);
  return PeopleData(
    staff,
    invites,
    db.count('SELECT count(DISTINCT user) FROM guardians'),
    db.count('SELECT count(DISTINCT g.user) FROM guardians g JOIN memberships m ON m.user = g.user WHERE m.status = 1'),
    [for (final r in db.select('SELECT u.name FROM memberships m JOIN users u ON u.id = m.user WHERE m.owner = 1 AND m.status = 1 ORDER BY u.name')) r['name'] as String],
    db.count('SELECT count(*) FROM teachers'),
    teacherRows: [
      for (final r in db.select(
        'SELECT u.id, u.name, t.license, st.status FROM teachers t JOIN users u ON u.id = t.user LEFT JOIN staff st ON st.user = t.user '
        'LEFT JOIN memberships m ON m.user = t.user WHERE m.status IS NULL OR m.status = 1 ORDER BY u.name',
      ))
        TeacherRow(hexOf(r['id']), r['name'] as String, r['license'] as String?, (r['status'] as int?) ?? 0, teachesOf(db, r['id']!), waitUsers.contains(hexOf(r['id'])), specialties: specialtiesOf(db, r['id']!)),
    ],
    departments: departmentsOf(db),
  );
}

/// Leaves out classes that were deleted: the school keeps who taught them for the record.
const openClass = 'a.stream NOT IN (SELECT id FROM streams WHERE closed IS NOT NULL)';

/// What a teacher teaches, by subject: "Mathematics 7 Blue, 8 Red · English 7 Blue".
String teachesOf(Db db, Object user) {
  final by = <String, List<String>>{};
  for (final r in db.select('SELECT s.name, a.stream FROM allocations a JOIN subjects s ON s.id = a.subject WHERE a.teacher = ? AND $openClass ORDER BY s.name', [user])) {
    (by[r['name'] as String] ??= []).add(placeName(db, Scope.stream, r['stream']));
  }
  return [for (final e in by.entries) '${e.key} ${e.value.join(', ')}'].join(' · ');
}

const peopleTables = {'specialties', 'streams', 'staff', 'users', 'memberships', 'relations', 'roles', 'assignments', 'allocations', 'guardians', 'teachers', 'departments', 'changes'};

AreaSummary peopleSummary(SchoolCtx s) {
  final staff = s.db.count('SELECT count(*) FROM staff st LEFT JOIN memberships m ON m.user = st.user WHERE m.status IS NULL OR m.status = 1') + s.db.count(ownersWithoutStaffCount);
  final inv = s.db.count('SELECT count(*) FROM memberships m WHERE m.status = 0 AND $notGuardian');
  return AreaSummary('${plural(staff, 'staff member')}${inv > 0 ? ' · ${plural(inv, 'invite')} waiting' : ''}', s.access.anywhere('memberships', 'resend') ? inv : 0);
}

/// START screens for this area.
void devPeople(BuildContext c, SchoolCtx s, String key) {
  switch (key) {
    case 'invite':
      devGo(c, s, const InvitePage());
    case 'person':
      final r = s.db.first("SELECT st.user FROM staff st JOIN users u ON u.id = st.user WHERE u.name = 'Peter Otieno'") ?? s.db.first('SELECT user FROM staff LIMIT 1');
      if (r != null) devGo(c, s, PersonPage(user: hexOf(r['user'])));
  }
}

/// One staff member.
void openPersonPage(BuildContext context, String user) => go(context, PersonPage(user: user));

// Who is in a department and as what: Head, Deputy or Member. One place for every way of adding someone to a department (the department's own page, one
// person's page, several people at once), for changing it later and for taking someone out. Making a head or a deputy needs the right to set a head
// (`assignments.head`), a person without it only adds members; the school checks the same again.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show Local;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'dept_kit.dart';

Place _at(String dept) => (scope: Scope.department, object: dept);

/// One person of a department, with the rank they have in it.
class DeptMember {
  const DeptMember(this.id, this.name, this.title, this.rank);
  final String id;
  final String name;
  final String? title;
  final Rank rank;
}

/// The people of a department: the head first, then the deputies, then the members by name.
List<DeptMember> deptMembers(Db db, String dept) => [
  for (final r in db.select(
    'SELECT a.staff, a.head, a.deputy, u.name, st.title FROM assignments a JOIN users u ON u.id = a.staff LEFT JOIN staff st ON st.user = a.staff '
    'WHERE a.department = ? ORDER BY a.head DESC, coalesce(a.deputy, 0) DESC, u.name',
    [bytesOf(dept)],
  ))
    DeptMember(hexOf(r['staff']), (r['name'] as String?) ?? '', r['title'] as String?, Rank.of(r['head'], r['deputy'])),
];

/// May this person make heads and deputies in [dept] (null: in any department, for a page that is not about one)?
bool mayRank(SchoolCtx s, [String? dept]) => dept == null ? s.access.anywhere('assignments', 'head') : s.access.can('assignments', 'head', [_at(dept)]);

/// May they take [m] out? A head or a deputy only goes with the right to rank.
bool mayTakeOut(SchoolCtx s, String dept, DeptMember m) => s.access.can('assignments', 'remove', [_at(dept)]) && (m.rank == Rank.member || mayRank(s, dept));

/// Who heads [dept] now, other than [except].
DeptMember? headOf(Db db, String dept, {String? except}) => deptMembers(db, dept).where((m) => m.rank == Rank.head && m.id != except).firstOrNull;

/// The choices of a rank for a form: only Member when the person may not rank.
List<(String, String)> rankOptions(bool may) => [for (final r in Rank.values) if (may || r == Rank.member) ('${r.index}', r.label)];

/// Says what the present head becomes (deputy or member); null when they chose to stop.
Future<int?> askAboutHead(BuildContext context, {required String head, required String newHead, required String dept}) => pickOne<int>(
  context,
  title: '$dept has a head already',
  options: [
    (1, '$head becomes a deputy', '$newHead becomes the head'),
    (0, '$head becomes a member', '$newHead becomes the head'),
  ],
);

void _put(SchoolCtx s, Local l, String user, String dept, Rank rank, {Rank? demote}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  if (rank == Rank.head && demote != null) {
    for (final h in s.db.select('SELECT staff FROM assignments WHERE department = ? AND head = 1 AND staff <> ?', [bytesOf(dept), bytesOf(user)])) {
      l.put('assignments', {'staff': h['staff'], 'department': bytesOf(dept), 'head': 0, 'deputy': demote == Rank.deputy ? 1 : 0});
    }
  }
  l.put('assignments', {'staff': bytesOf(user), 'department': bytesOf(dept), 'head': rank == Rank.head ? 1 : 0, 'deputy': rank == Rank.deputy ? 1 : 0, 'created': now});
}

/// Adds [users] to [dept] at [rank]. A head where there is one asks what the present head becomes first; false when they stopped there.
Future<bool> addPeople(BuildContext context, {required List<({String id, String name})> users, required String dept, required String deptName, required Rank rank}) async {
  final s = School.of(context);
  if (rank != Rank.member && !mayRank(s, dept)) return false;
  Rank? demote;
  if (rank == Rank.head) {
    if (users.length != 1) return false;
    final old = headOf(s.db, dept, except: users.first.id);
    if (old != null) {
      final to = await askAboutHead(context, head: old.name, newHead: users.first.name, dept: deptName);
      if (to == null) return false;
      demote = to == 1 ? Rank.deputy : Rank.member;
    }
  }
  for (final u in users) {
    s.sync.act(
      'assignments',
      'add',
      AssignmentsAdd(staff: bytesOf(u.id), department: bytesOf(dept), rank: rank == Rank.member ? null : Int64(rank.index), demote: demote == null ? null : Int64(demote.index)),
      what: rank == Rank.member ? 'Add ${u.name} to $deptName' : 'Add ${u.name} to $deptName as ${rank.label.toLowerCase()}',
      local: (l) => _put(s, l, u.id, dept, rank, demote: demote),
    );
  }
  final who = users.length == 1 ? users.first.name : '${users.length} people';
  done(rank == Rank.member ? '$who ${users.length == 1 ? 'is' : 'are'} now in $deptName.' : '$who is now ${rank == Rank.head ? 'head' : 'deputy'} of $deptName.', offline: !s.sync.online);
  return true;
}

/// Changes what someone is in a department (and asks what the present head becomes when it makes a new head).
Future<void> setRank(BuildContext context, {required String user, required String name, required String dept, required String deptName, required Rank rank}) async {
  final s = School.of(context);
  Rank? demote;
  if (rank == Rank.head) {
    final old = headOf(s.db, dept, except: user);
    if (old != null) {
      final to = await askAboutHead(context, head: old.name, newHead: name, dept: deptName);
      if (to == null || !context.mounted) return;
      demote = to == 1 ? Rank.deputy : Rank.member;
    }
  }
  s.sync.act(
    'assignments',
    'rank',
    AssignmentsRank(staff: bytesOf(user), department: bytesOf(dept), rank: Int64(rank.index), demote: demote == null ? null : Int64(demote.index)),
    what: rank == Rank.member ? '$name is a member of $deptName' : '$name is ${rank.label.toLowerCase()} of $deptName',
    local: (l) {
      if (rank == Rank.head && demote != null) {
        for (final h in s.db.select('SELECT staff FROM assignments WHERE department = ? AND head = 1 AND staff <> ?', [bytesOf(dept), bytesOf(user)])) {
          l.put('assignments', {'staff': h['staff'], 'department': bytesOf(dept), 'head': 0, 'deputy': demote == Rank.deputy ? 1 : 0});
        }
      }
      l.put('assignments', {'staff': bytesOf(user), 'department': bytesOf(dept), 'head': rank == Rank.head ? 1 : 0, 'deputy': rank == Rank.deputy ? 1 : 0});
    },
  );
  done(rank == Rank.member ? '$name is a member of $deptName.' : '$name is now ${rank == Rank.head ? 'head' : 'deputy'} of $deptName.', offline: !s.sync.online);
}

/// Takes someone out of a department (after asking).
Future<void> takeOut(BuildContext context, {required String user, required String name, required String dept, required String deptName}) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Take $name out of $deptName?', body: 'They stay on the staff. Roles given to $deptName stop reaching them.', yes: 'Take out', danger: true);
  if (!ok) return;
  s.sync.act(
    'assignments',
    'remove',
    AssignmentsRemove(staff: bytesOf(user), department: bytesOf(dept)),
    what: 'Take $name out of $deptName',
    local: (l) => l.remove('assignments', {'staff': bytesOf(user), 'department': bytesOf(dept)}),
  );
  done('$name is no longer in $deptName.', offline: !s.sync.online);
}

/// What can be done with one member of a department: make them head, deputy or member, or take them out. Only what this person may do is offered.
Future<void> departmentMember(BuildContext context, {required String user, required String name, required String dept, required String deptName, required Rank rank}) async {
  final s = School.of(context);
  final canRank = mayRank(s, dept);
  final canOut = s.access.can('assignments', 'remove', [_at(dept)]) && (rank == Rank.member || canRank);
  if (!canRank && !canOut) return;
  final pick = await pickOne<int>(
    context,
    title: '$name in $deptName',
    options: [
      if (canRank)
        for (final r in Rank.values)
          if (r != rank) (r.index, r == Rank.member ? (rank == Rank.member ? 'Member' : 'Make a member') : 'Make ${r.label.toLowerCase()}', r.hint),
      if (canOut) (9, 'Take out of $deptName', 'Roles given to the department stop reaching them'),
    ],
  );
  if (pick == null || !context.mounted) return;
  if (pick == 9) return takeOut(context, user: user, name: name, dept: dept, deptName: deptName);
  await setRank(context, user: user, name: name, dept: dept, deptName: deptName, rank: Rank.values[pick]);
}

/// Adds people to one department: choose them (several at once), choose Member, Deputy or Head, and it is done.
Future<void> addToThisDepartment(BuildContext context, {required String dept, required String deptName}) async {
  final s = School.of(context);
  final people = s.db.select(
    'SELECT st.user, u.name FROM staff st JOIN users u ON u.id = st.user LEFT JOIN memberships m ON m.user = st.user '
    'WHERE (m.status IS NULL OR m.status IN (0, 1)) AND st.user NOT IN (SELECT staff FROM assignments WHERE department = ?) ORDER BY u.name',
    [bytesOf(dept)],
  );
  if (people.isEmpty) return toast('Everyone on the staff is in $deptName already.');
  final may = mayRank(s, dept);
  var users = <({String id, String name})>[];
  var rank = Rank.member;
  final ok = await openForm(
    context,
    title: 'Add to $deptName',
    intro: may ? 'Choose the people, then what they are: a member, a deputy or the head.' : 'Choose the people. They join as members.',
    submit: 'Add',
    fields: [
      FieldSpec('who', 'Who', type: FieldType.multi, required: true, options: [for (final p in people) (hexOf(p['user']), p['name'] as String)]),
      if (may) FieldSpec('rank', 'They are', type: FieldType.select, required: true, value: '0', options: rankOptions(true), hint: 'A department has one head, and may have several deputies.'),
    ],
    onSubmit: (v) async {
      final names = {for (final p in people) hexOf(p['user']): p['name'] as String};
      users = [for (final id in v.many('who')) (id: id, name: names[id] ?? '')];
      rank = may ? Rank.values[int.tryParse(v.text('rank') ?? '0') ?? 0] : Rank.member;
      if (users.isEmpty) throw 'Choose who to add.';
      if (rank == Rank.head && users.length > 1) throw 'A department has one head. Choose one person, or make the others deputies.';
    },
  );
  if (!ok || !context.mounted) return;
  await addPeople(context, users: users, dept: dept, deptName: deptName, rank: rank);
}

/// From a person's page: choose the departments (one or several) and what they are in them.
Future<void> addToDepartments(BuildContext context, {required String user, required String name, required List<({String id, String name, String path})> choices}) async {
  final s = School.of(context);
  if (choices.isEmpty) return toast('$name is in every department already.');
  final may = mayRank(s);
  var picked = <String>[];
  var rank = Rank.member;
  final ok = await openForm(
    context,
    title: 'Add $name to departments',
    intro: may ? 'Choose the departments, then what they are in them.' : 'Choose the departments. They join as a member.',
    submit: 'Add',
    fields: [
      FieldSpec('depts', 'Departments', type: FieldType.multi, required: true, options: [for (final c in choices) (c.id, c.path)]),
      if (may) FieldSpec('rank', 'They are', type: FieldType.select, required: true, value: '0', options: rankOptions(true)),
    ],
    onSubmit: (v) async {
      picked = v.many('depts');
      rank = may ? Rank.values[int.tryParse(v.text('rank') ?? '0') ?? 0] : Rank.member;
      if (picked.isEmpty) throw 'Choose a department.';
    },
  );
  if (!ok || !context.mounted) return;
  for (final d in picked) {
    if (!context.mounted) return;
    final c = choices.firstWhere((x) => x.id == d);
    if (rank != Rank.member && !mayRank(s, d)) {
      toast('You may not make a head or a deputy of ${c.path}. $name was added as a member.', bad: true);
      await addPeople(context, users: [(id: user, name: name)], dept: d, deptName: c.path, rank: Rank.member);
      continue;
    }
    await addPeople(context, users: [(id: user, name: name)], dept: d, deptName: c.path, rank: rank);
  }
}

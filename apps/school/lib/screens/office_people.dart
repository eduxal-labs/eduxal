// Office > People: content and actions only (the numbers are on Home). Tabs: Staff (titles and
// roles in plain words; phone rows, desktop table), Teachers (what each teaches and their licence),
// Departments (office_departments.dart) and Invites waiting (resend or cancel), shown while any
// wait. The + adds what the open tab lists.
// The invite form and one person's page are in office_a_people.dart.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart' show Scope;
import '../data/db.dart';
import '../data/ids.dart';
import '../data/people.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/selection.dart';
import '../ui/managed_list.dart';
import '../ui/filters.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_people.dart';
import 'office_departments.dart';
import 'specialties.dart';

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

class InviteRow {
  const InviteRow(this.id, this.name, this.phone, this.title, this.created, this.waiting);
  final String id;
  final String name;
  final String phone;
  final String? title;
  final int created;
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
  final invites = [
    for (final r in db.select(
      "SELECT u.id, u.name, u.phone, coalesce(st.title, CASE WHEN m.owner = 1 THEN 'Owner' END) AS title, m.created FROM memberships m JOIN users u ON u.id = m.user "
      'LEFT JOIN staff st ON st.user = m.user WHERE m.status = 0 AND $notGuardian ORDER BY m.created',
    ))
      InviteRow(hexOf(r['id']), r['name'] as String, (r['phone'] as String?) ?? '', r['title'] as String?, (r['created'] as int?) ?? 0, waitUsers.contains(hexOf(r['id']))),
  ];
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

/// Invites listed here are for staff and members; guardians' invites belong to their student.
const notGuardian = '(m.user IN (SELECT user FROM staff) OR m.user NOT IN (SELECT user FROM guardians))';

const peopleTables = {'specialties', 'streams', 'staff', 'users', 'memberships', 'relations', 'roles', 'assignments', 'allocations', 'guardians', 'teachers', 'departments', 'changes'};

class PeopleArea extends StatefulWidget {
  const PeopleArea({super.key, this.tab = 'staff', this.only = false});

  /// The list to open on; [only] shows it by itself, as a part of People > Staff.
  final String tab;
  final bool only;
  @override
  State<PeopleArea> createState() => _PeopleAreaState();
}

class _PeopleAreaState extends State<PeopleArea> {
  late String _tab = widget.tab;
  StreamSubscription<Set<String>>? _sub;
  Db? _db;

  /// Invites made on this device are matched to the school's rows when they arrive.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = School.of(context);
    if (_db == s.db) return;
    _db = s.db;
    _sub?.cancel();
    _sub = s.db.changes.listen((t) {
      if ((t.contains('users') || t.contains('memberships')) && mounted) reconcileInvites(School.of(context));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => reconcileInvites(s));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canInvite = s.access.anywhere('staff', 'add') || s.access.anywhere('memberships', 'invite');
    return SchoolWatch<PeopleData>(
      tables: peopleTables,
      query: (db, s) => peopleData(db),
      builder: (context, d) {
        final wide = isWide(context);
        void invite() => go(context, const InvitePage());
        final weekAgo = DateTime.now().millisecondsSinceEpoch - 7 * 86400000;
        final titles = {for (final i in d.invites) if ((i.title ?? '').isNotEmpty) i.title!};
        final invites = ManagedList<InviteRow>(
          id: 'invites',
          what: 'invites',
          specs: [
            const FilterSpec('sent', 'Sent', [('week', 'In the last 7 days'), ('old', 'More than 7 days ago')]),
            if (titles.length > 1) FilterSpec('title', 'Job title', [for (final t in titles.toList()..sort()) (t, t)]),
          ],
          rowsFor: (f) => [
            for (final i in d.invites)
              if ((f['sent'] == null || (f['sent'] == 'week') == (i.created >= weekAgo)) && (f['title'] == null || i.title == f['title'])) i,
          ],
          keyOf: (i) => i.id,
          actions: [
            if (s.access.anywhere('memberships', 'resend'))
              BulkAction<InviteRow>(
                icon: LucideIcons.send,
                label: 'Resend',
                done: 'sent again',
                reason: (i) => i.waiting ? 'still waiting to reach the school' : null,
                ask: BulkAsk(title: 'Resend the invites?', yes: 'Resend', names: (i) => i.name),
                run: (i) async {
                  sendInviteAgain(s, i);
                  return null;
                },
              ),
            if (s.access.anywhere('memberships', 'cancel'))
              BulkAction<InviteRow>(
                icon: Icons.close,
                label: 'Cancel',
                danger: true,
                done: 'cancelled',
                ask: BulkAsk(title: 'Cancel these invites?', yes: 'Withdraw', names: (i) => i.name),
                run: (i) async {
                  withdrawInvite(s, i);
                  return null;
                },
              ),
          ],
          builder: (context, rows, sel) => Group(
            title: 'Invites waiting',
            top: 18,
            empty: 'No invites waiting.',
            children: [for (final i in rows) SelectableItem(id: i.id, item: _inviteItem(context, i))],
          ),
        );
        final staff = wide
            ? Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ATable(
                      columns: const [('Name', 14), ('Title', 10), ('Roles', 18), ('Status', 6)],
                      rows: [
                        for (final p in d.staff)
                          ARow([
                            nameCell(p.name, waiting: p.waiting),
                            cell(p.title, muted: true),
                            cell(p.roles),
                            cell(staffStatus[p.status] ?? 'Active', tint: p.status == 0 ? null : Tint.amber),
                          ], onTap: () => openPersonPage(context, p.id)),
                      ],
                    ),
                  ],
                ),
              )
            : Group(
                title: '${plural(d.staff.length, 'member')} of staff',
                top: 18,
                children: [
                  for (final p in d.staff)
                    Item(
                      icon: Icons.person_outline,
                      leading: PersonPhoto(kind: PersonKind.user, id: p.id, name: p.name, size: 36),
                      title: p.name,
                      waiting: p.waiting,
                      tag: p.status == 0 ? null : staffStatus[p.status],
                      tagTint: Tint.amber,
                      meta: p.title.isEmpty ? p.roles : '${p.title} · ${p.roles}',
                      onTap: () => openPersonPage(context, p.id),
                    ),
                ],
              );
        // nobody yet (a new school, or only invites from before): say so, never a blank page
        final none = d.staff.isEmpty && (d.invites.isEmpty || widget.only);
        final nobody = EmptyPage(
                icon: Icons.badge_outlined,
                title: 'No staff yet',
                body: canInvite
                    ? 'Add teachers and staff by their phone number. They see this school once they accept.'
                    : 'Teachers and staff show here once the school adds them.',
                addIcon: LucideIcons.userPlus,
                addLabel: 'Add a teacher or staff',
                onAdd: canInvite ? invite : null,
                make: const Make('staff'),
              );
        if (none && !widget.only) return SectionPage(children: [AreaHead('People', quiet: true), nobody]);
        final rawTab = _tab;
        final showDepts = d.departments.isNotEmpty || s.access.anywhere('departments', 'create');
        final tabs = <(String, String)>[
          ('staff', 'Staff'),
          ('teachers', 'Teachers'),
          if (showDepts) ('departments', 'Departments'),
          if (d.invites.isNotEmpty) ('invites', 'Invites · ${d.invites.length}'),
        ];
        final tab = widget.only || tabs.any((t) => t.$1 == rawTab) ? rawTab : 'staff';
        final teachers = d.teacherRows.isEmpty
            ? EmptyPage(
                icon: LucideIcons.graduationCap,
                title: 'No teachers yet',
                body: canInvite ? 'Add a teacher by their phone number, or open someone on the staff and make them a teacher.' : 'Teachers show here once the school adds them.',
                addIcon: LucideIcons.userPlus,
                addLabel: 'Add a teacher',
                onAdd: canInvite ? () => go(context, const InvitePage(teacher: true)) : null,
                make: const Make('teachers'),
              )
            : wide
            ? Padding(
                padding: const EdgeInsets.only(top: 18),
                child: ATable(
                  columns: const [('Name', 14), ('Specialties', 18), ('Licence', 10), ('Status', 6)],
                  rows: [
                    for (final t in d.teacherRows)
                      ARow([
                        nameCell(t.name, waiting: t.waiting),
                        cell(t.specialties.isEmpty ? 'None set' : specialtyWords(t.specialties), muted: t.specialties.isEmpty),
                        cell(t.license ?? 'Not given', muted: t.license == null),
                        cell(staffStatus[t.status] ?? 'Active', tint: t.status == 0 ? null : Tint.amber),
                      ], onTap: () => openPersonPage(context, t.id)),
                  ],
                ),
              )
            : Group(
                title: plural(d.teacherRows.length, 'teacher'),
                top: 18,
                children: [
                  for (final t in d.teacherRows)
                    Item(
                      icon: LucideIcons.graduationCap,
                      leading: PersonPhoto(kind: PersonKind.user, id: t.id, name: t.name, size: 36),
                      title: t.name,
                      waiting: t.waiting,
                      tag: t.status == 0 ? null : staffStatus[t.status],
                      tagTint: Tint.amber,
                      meta: t.specialties.isEmpty ? 'No specialties set' : specialtyWords(t.specialties),
                      onTap: () => openPersonPage(context, t.id),
                    ),
                ],
              );
        // the + adds what the open tab lists (Geek: the FAB only on the tab it adds to)
        final canDept = s.access.anywhere('departments', 'create');
        final (String? addLabel, IconData addIcon, VoidCallback? add) = switch (tab) {
          'teachers' when d.teacherRows.isNotEmpty && canInvite => ('Add a teacher', LucideIcons.userPlus, () => go(context, const InvitePage(teacher: true))),
          'departments' when d.departments.isNotEmpty && canDept => ('Create a department', departmentAddIcon, () => createDepartment(context)),
          'staff' || 'invites' when canInvite => ('Add someone', LucideIcons.userPlus, invite),
          _ => (null, LucideIcons.userPlus, null),
        };
        final addMake = switch (tab) {
          'teachers' => const Make('teachers'),
          'departments' => const Make('departments'),
          _ => const Make('staff'),
        };
        final tools = [
          if (wide && add != null)
            MakeAnchor(
              make: addMake,
              onManual: add,
              manualTip: addLabel,
              builder: (c, press) => Tip(icon: addIcon, label: addLabel!, primary: true, onPressed: press),
            ),
        ];
        final body = switch (tab) {
          'invites' => invites,
          'teachers' => teachers,
          'departments' => DepartmentsTab(rows: d.departments),
          _ => none ? nobody : staff,
        };
        if (widget.only) {
          final empty = none && tab == 'staff'; // its own button adds the first one
          return DrillPage(
            title: switch (tab) {
              'invites' => 'Invites',
              'teachers' => 'Teachers',
              'departments' => 'Departments',
              _ => 'Staff',
            },
            fab: add == null || empty ? null : areaFab(context, addLabel, add, make: addMake),
            actions: empty ? const [] : tools,
            children: [body],
          );
        }
        return SectionPage(
          fab: add == null ? null : areaFab(context, addLabel, add, make: addMake),
          children: [
            AreaHead(
              'People',
              quiet: true,
              more: tools,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 520 : double.infinity),
                child: Segments<String>(items: tabs, value: tab, onChanged: (v) => setState(() => _tab = v)),
              ),
            ),
            TabBody(
              id: tab,
              child: body,
            ),
          ],
        );
      },
    );
  }
}

/// An invite waiting: who, when, Resend, and an × to cancel it.
Item _inviteItem(BuildContext context, InviteRow i) {
  final s = School.of(context);
  final canResend = s.access.anywhere('memberships', 'resend') && !i.waiting;
  final canCancel = s.access.anywhere('memberships', 'cancel');
  return Item(
    icon: Icons.person_add_alt,
    tint: Tint.amber,
    leading: PersonPhoto(kind: PersonKind.user, id: i.id, name: i.name, size: 36),
    title: i.name,
    waiting: i.waiting,
    meta: '${phoneShort(i.phone)}${i.title == null || i.title!.isEmpty ? '' : ' · ${i.title}'} · Sent ${ago(i.created)}',
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canResend) Tip(icon: LucideIcons.send, label: 'Resend the invite', size: 16, onPressed: () => resendInvite(context, i)),
        if (canCancel) IconButton(tooltip: 'Cancel invite', icon: const Icon(Icons.close, size: 20, color: kMuted), onPressed: () => cancelInvite(context, i)),
      ],
    ),
  );
}

/// memberships.resend with its local change (the caller asked first).
void sendInviteAgain(SchoolCtx s, InviteRow i) => s.sync.act(
  'memberships',
  'resend',
  MembershipsResend(user: bytesOf(i.id)),
  what: 'Resend the invite to ${i.name}',
  local: (l) => l.put('memberships', {'user': bytesOf(i.id), 'updated': DateTime.now().millisecondsSinceEpoch}),
);

/// memberships.cancel with its local change (the caller asked first).
void withdrawInvite(SchoolCtx s, InviteRow i) => s.sync.act(
  'memberships',
  'cancel',
  MembershipsCancel(user: bytesOf(i.id)),
  what: 'Cancel the invite to ${i.name}',
  local: (l) => l.remove('memberships', {'user': bytesOf(i.id)}),
);

Future<void> resendInvite(BuildContext context, InviteRow i) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Resend the invite?',
    body: '${i.name} (${phoneShort(i.phone)}) will see it again in their app when they sign in with this number. The invite expires in 7 days.',
    yes: 'Resend',
  );
  if (!ok) return;
  sendInviteAgain(s, i);
  done('Invite sent again to ${i.name}.', offline: !s.sync.online);
}

Future<void> cancelInvite(BuildContext context, InviteRow i) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Cancel this invite?', body: '${i.name} will no longer be able to join with it.', yes: 'Withdraw', no: 'Keep', danger: true);
  if (!ok) return;
  withdrawInvite(s, i);
  done('Invite cancelled.', offline: !s.sync.online);
}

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

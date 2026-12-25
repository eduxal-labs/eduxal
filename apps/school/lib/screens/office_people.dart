// Office > People: content and actions only (the numbers are on Home). Tabs: Staff (titles and
// roles in plain words; phone rows, desktop table) and Invites waiting (resend or cancel), shown
// while any wait. Add someone is the + button.
// The invite form and one person's page are in office_a_people.dart.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_people.dart';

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

class PeopleData {
  const PeopleData(this.staff, this.invites, this.guardians, this.guardiansIn, this.owners, this.teachers);
  final List<StaffRow> staff;
  final List<InviteRow> invites;
  final int guardians;
  final int guardiansIn;
  final List<String> owners;
  final int teachers;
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
    for (final r in db.select('SELECT DISTINCT s.name FROM allocations a JOIN subjects s ON s.id = a.subject WHERE a.teacher = ? ORDER BY s.name', [user])) r['name'] as String,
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
      'WHERE m.owner = 1 AND m.status = 1 AND m.user NOT IN (SELECT user FROM staff) ORDER BY 2',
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
      'SELECT u.id, u.name, u.phone, st.title, m.created FROM memberships m JOIN users u ON u.id = m.user '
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
  );
}

/// Invites listed here are for staff and members; guardians' invites belong to their student.
const notGuardian = '(m.user IN (SELECT user FROM staff) OR m.user NOT IN (SELECT user FROM guardians))';

const peopleTables = {'staff', 'users', 'memberships', 'relations', 'roles', 'assignments', 'allocations', 'guardians', 'teachers', 'changes'};

class PeopleArea extends StatefulWidget {
  const PeopleArea({super.key});
  @override
  State<PeopleArea> createState() => _PeopleAreaState();
}

class _PeopleAreaState extends State<PeopleArea> {
  String _tab = 'staff';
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
        final invites = Group(title: 'Invites waiting', top: 18, empty: 'No invites waiting.', children: [for (final i in d.invites) _InviteItem(i)]);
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
                title: plural(d.staff.length, 'member') + ' of staff',
                top: 18,
                children: [
                  for (final p in d.staff)
                    Item(
                      icon: Icons.person_outline,
                      leading: Face(p.name),
                      title: p.name,
                      waiting: p.waiting,
                      tag: p.status == 0 ? null : staffStatus[p.status],
                      tagTint: Tint.amber,
                      meta: p.title.isEmpty ? p.roles : '${p.title} · ${p.roles}',
                      onTap: () => openPersonPage(context, p.id),
                    ),
                ],
              );
        final tab = d.invites.isEmpty ? 'staff' : _tab;
        // nobody yet (a new school, or only invites from before): say so, never a blank page
        final none = d.staff.isEmpty && d.invites.isEmpty;
        if (none) {
          return SectionPage(
            children: [
              AreaHead('People'),
              EmptyPage(
                icon: Icons.badge_outlined,
                title: 'No staff yet',
                body: canInvite ? 'Add teachers and staff by their phone number. They see this school once they accept.' : 'Teachers and staff show here once the school adds them.',
                addIcon: LucideIcons.userPlus,
                addLabel: 'Add a teacher or staff',
                onAdd: canInvite ? invite : null,
              ),
            ],
          );
        }
        return SectionPage(
          fab: canInvite ? areaFab(context, 'Add someone', invite) : null,
          children: [
            AreaHead('People', action: canInvite ? 'Add someone' : null, onAction: invite),
            if (d.invites.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 420 : double.infinity),
                  child: Segments<String>(items: [('staff', 'Staff'), ('invites', 'Invites · ${d.invites.length}')], value: tab, onChanged: (v) => setState(() => _tab = v)),
                ),
              ),
            ],
            TabBody(id: tab, child: tab == 'invites' ? invites : staff),
          ],
        );
      },
    );
  }
}

/// An invite waiting: who, when, Resend, and an × to cancel it. Stacked so it fits the rail.
class _InviteItem extends StatelessWidget {
  const _InviteItem(this.i);
  final InviteRow i;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canResend = s.access.anywhere('memberships', 'resend') && !i.waiting;
    final canCancel = s.access.anywhere('memberships', 'cancel');
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: Tint.amber.bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.person_add_alt, size: 19, color: Tint.amber.fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(i.name, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                    if (i.waiting) const Pill('Waiting to sync', tint: Tint.amber),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${phoneShort(i.phone)}${i.title == null || i.title!.isEmpty ? '' : ' · ${i.title}'}\nSent ${ago(i.created)}',
                  style: Ex.text(size: 13, color: kMuted, height: 1.4),
                ),
              ],
            ),
          ),
          if (canResend)
            OutlinedButton(
              onPressed: () => resendInvite(context, i),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size(0, 36)),
              child: const Text('Resend'),
            ),
          if (canCancel)
            IconButton(
              tooltip: 'Cancel invite',
              icon: const Icon(Icons.close, size: 20, color: kMuted),
              onPressed: () => cancelInvite(context, i),
            ),
        ],
      ),
    );
  }
}

Future<void> resendInvite(BuildContext context, InviteRow i) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Resend the invite?',
    body: '${i.name} (${phoneShort(i.phone)}) will see it again in their app when they sign in with this number. The invite expires in 7 days.',
    yes: 'Resend',
  );
  if (!ok) return;
  s.sync.act(
    'memberships',
    'resend',
    MembershipsResend(user: bytesOf(i.id)),
    what: 'Resend the invite to ${i.name}',
    local: (l) => l.put('memberships', {'user': bytesOf(i.id), 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('Invite sent again to ${i.name}.', offline: !s.sync.online);
}

Future<void> cancelInvite(BuildContext context, InviteRow i) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Cancel this invite?', body: '${i.name} will no longer be able to join with it.', yes: 'Cancel invite', no: 'Keep it', danger: true);
  if (!ok) return;
  s.sync.act(
    'memberships',
    'cancel',
    MembershipsCancel(user: bytesOf(i.id)),
    what: 'Cancel the invite to ${i.name}',
    local: (l) => l.remove('memberships', {'user': bytesOf(i.id)}),
  );
  done('Invite cancelled.', offline: !s.sync.online);
}

AreaSummary peopleSummary(SchoolCtx s) {
  final staff = s.db.count('SELECT count(*) FROM staff st LEFT JOIN memberships m ON m.user = st.user WHERE m.status IS NULL OR m.status = 1');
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

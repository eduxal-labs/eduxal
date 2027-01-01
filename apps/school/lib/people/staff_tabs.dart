// The tabs of a staff member's (and teacher's) page that are about the person as an employee: Attendance and leave, Pay, Documents and ID,
// Roles and access, and Duties (the things other staff are given to do). Each reads its data only when it is open.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart' show Scope;
import '../data/ids.dart';
import '../exams/duties.dart' show examsWithDuties;
import '../exams/tt_views.dart' show ExamTimetablePage;
import '../screens/office_a_common.dart';
import '../screens/office_a_grant.dart';
import '../screens/office_people.dart' show staffStatus;
import '../screens/salaries.dart' show PayDetails;
import '../screens/salaries_advances.dart' show requestAdvance;
import '../screens/staff_pay.dart' show StaffPayPage;
import '../ui/kit.dart';
import '../ui/photo.dart' show MyPhoto, changeMyPhoto;
import '../ui/scope.dart';
import 'person_actions.dart';
import 'person_facts.dart';
import 'teacher_tabs.dart' show PersonEmpty;

// ---------- Attendance and leave ----------

/// Whether they are at work or on leave (and the button that changes it), the registers they took lately, and the students they let out.
class PersonLeave extends StatelessWidget {
  const PersonLeave({super.key, required this.user, required this.name, required this.facts});
  final String user, name;
  final PersonFacts facts;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final month = DateTime.now().subtract(const Duration(days: 30)).millisecondsSinceEpoch;
    return SchoolWatch<({List<Map<String, Object?>> registers, int taken, List<Map<String, Object?>> leaves, int? status})>(
      tables: const {'staff', 'registers', 'streams', 'leaves', 'students'},
      query: (db, s) => (
        registers: db.select('SELECT r.stream, r.day FROM registers r WHERE r.staff = ? ORDER BY r.day DESC LIMIT 5', [bytesOf(user)]),
        taken: db.count('SELECT count(*) FROM registers WHERE staff = ? AND day >= ?', [bytesOf(user), month]),
        leaves: db.select('SELECT l.out, l.reason, st.name FROM leaves l JOIN students st ON st.id = l.student WHERE l.allowed = ? ORDER BY l.out DESC LIMIT 5', [bytesOf(user)]),
        status: db.value('SELECT status FROM staff WHERE user = ?', [bytesOf(user)]) as int?,
      ),
      builder: (context, d) {
        final status = d.status ?? facts.status;
        final canStatus = s.access.anywhere('staff', 'status') && d.status != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: 'Now',
              top: 6,
              children: [
                Item(
                  icon: status == 1 ? Icons.event_busy_outlined : Icons.check_circle_outline,
                  tint: status == 0 ? Tint.teal : status == 1 ? Tint.amber : Tint.muted,
                  title: staffStatus[status] ?? 'Active',
                  meta: status == 0 ? 'At work' : status == 1 ? 'Away on leave: they keep their roles' : 'Left the school',
                  action: canStatus ? 'Change' : null,
                  onAction: canStatus ? () => changeStaffStatus(context, user, name, status) : null,
                ),
              ],
            ),
            if (d.registers.isNotEmpty || facts.isTeacher)
              Group(
                title: 'Registers taken',
                count: d.taken,
                top: 18,
                empty: 'No register taken in the last 30 days.',
                children: [
                  for (final r in d.registers) Item(icon: Icons.fact_check_outlined, title: placeName(s.db, Scope.stream, r['stream']), meta: date(r['day'] as int?)),
                  if (d.taken > d.registers.length) Item(icon: Icons.more_horiz, tint: Tint.muted, title: '${d.taken} registers in the last 30 days'),
                ],
              ),
            if (d.leaves.isNotEmpty)
              Group(
                title: 'Students they let out',
                top: 18,
                children: [for (final l in d.leaves) Item(icon: LucideIcons.logOut, title: l['name'] as String, meta: [date(l['out'] as int?), if ('${l['reason'] ?? ''}'.isNotEmpty) '${l['reason']}'].join(' · '))],
              ),
          ],
        );
      },
    );
  }
}

// ---------- Pay ----------

/// Their own payslips and advances (and the button that asks for one); for someone else, what the school pays them, for those who keep the pay.
class PersonPay extends StatelessWidget {
  const PersonPay({super.key, required this.user, required this.name});
  final String user, name;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (user == s.me) {
      final canAsk = s.access.anywhere('advances', 'request');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canAsk) Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)), onPressed: () => requestAdvance(context), icon: const Icon(Icons.request_quote_outlined, size: 18), label: const Text('Ask for an advance'))),
          const StaffPayPage(inside: true),
        ],
      );
    }
    return PayDetails(user: bytesOf(user), name: name);
  }
}

// ---------- Documents and ID ----------

class PersonDocs extends StatelessWidget {
  const PersonDocs({super.key, required this.user, required this.name, required this.facts});
  final String user, name;
  final PersonFacts facts;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final p = facts.p!;
    final canLicense = facts.p?['teacher'] != null && s.access.anywhere('teachers', 'license');
    final me = user == s.me;
    if (!facts.isTeacher && !me) return const PersonEmpty('Nothing is kept here for them.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (facts.isTeacher)
          Group(
            title: 'Teaching licence',
            top: 6,
            empty: 'No licence on record.',
            children: [
              if (p['license'] != null) ...[
                InfoRow('Licence number', '${p['license']}'),
                InfoRow('Issued by', (p['issuer'] as String?)?.isNotEmpty == true ? '${p['issuer']}' : 'Not given'),
              ],
              if (p['license'] == null && p['teacher'] != null) const Item(icon: LucideIcons.idCard, tint: Tint.amber, title: 'No licence number yet', meta: 'As on their teaching certificate'),
              if (canLicense) Item(icon: LucideIcons.pencil, title: p['license'] == null ? 'Add the licence' : 'Change the licence', onTap: () => changeLicense(context, user, name, p['license'] as String?, p['issuer'] as String?)),
            ],
          ),
        if (me)
          Group(
            title: 'Your picture',
            top: facts.isTeacher ? 18 : 6,
            children: [Item(icon: Icons.photo_camera_outlined, leading: const MyPhoto(size: 40), title: 'Change your picture', meta: 'Shown on every list you are on', onTap: () => changeMyPhoto(context))],
          ),
      ],
    );
  }
}

// ---------- Roles and access ----------

class PersonAccess extends StatelessWidget {
  const PersonAccess({super.key, required this.user, required this.name, required this.facts});
  final String user, name;
  final PersonFacts facts;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    return SchoolWatch<({List<Map<String, Object?>> roles, Set<String> waiting, Map<String, Object?>? m})>(
      tables: const {'relations', 'roles', 'assignments', 'departments', 'memberships', 'streams', 'grades', 'subjects', 'students'},
      query: (db, s) => (
        roles: db.select(
          'SELECT re.role, ro.name, re.resource, re.object, re.kind, re.holder, re.expires, d.name AS dept FROM relations re JOIN roles ro ON ro.id = re.role '
          'LEFT JOIN departments d ON re.kind = 1 AND d.id = re.holder '
          'WHERE (re.expires IS NULL OR re.expires > ?) AND ((re.kind = 0 AND re.holder = ?) OR (re.kind = 1 AND re.holder IN (SELECT department FROM assignments WHERE staff = ?))) ORDER BY ro.name',
          [now, bytesOf(user), bytesOf(user)],
        ),
        waiting: waitingIds(db, 'relations'),
        m: db.first('SELECT status, owner, created, expires FROM memberships WHERE user = ?', [bytesOf(user)]),
      ),
      builder: (context, d) {
        final canGive = s.access.anywhere('relations', 'assign') && giveableRoles(s).isNotEmpty;
        final canRevoke = s.access.anywhere('relations', 'revoke');
        final invited = d.m?['status'] == 0;
        final owner = d.m?['owner'] == 1;
        final roleCount = d.roles.length + (owner && d.roles.isNotEmpty ? 1 : 0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: 'In the app',
              top: 6,
              children: [
                if (d.m == null)
                  const Item(icon: Icons.phone_android, tint: Tint.muted, title: 'Not a member of the school', meta: 'They have no access to it')
                else
                  Item(
                    icon: invited ? Icons.person_add_alt : Icons.check_circle_outline,
                    tint: invited ? Tint.amber : Tint.teal,
                    title: invited ? 'Invited, not in yet' : 'Uses the app',
                    meta: invited ? 'Invited ${ago((d.m!['created'] as int?) ?? 0)}${d.m!['expires'] == null ? '' : ' · the invite ends ${date(d.m!['expires'] as int)}'}' : 'Joined ${date(d.m!['created'] as int?)}',
                    action: invited && s.access.anywhere('memberships', 'resend') ? 'Send again' : null,
                    onAction: () => resendInviteTo(context, user, name, facts.phone),
                  ),
              ],
            ),
            if (facts.works || d.roles.isNotEmpty || owner)
              Group(
                title: 'Roles',
                count: roleCount,
                top: 18,
                empty: owner ? 'Owner: can do everything here.' : 'No role yet.',
                trailing: canGive ? PlusButton(tooltip: 'Give a role', onPressed: () => go(context, GrantPage(holder: user))) : null,
                children: [
                  if (owner && d.roles.isNotEmpty) const Item(icon: Icons.verified_user_outlined, tint: Tint.teal, title: 'Owner', meta: 'Can do everything here'),
                  for (final r in d.roles)
                    Item(
                      icon: Icons.key_outlined,
                      tint: r['expires'] == null ? Tint.ink : Tint.amber,
                      title: r['name'] as String,
                      waiting: d.waiting.contains(hexOf(r['role'])),
                      meta:
                          '${placeName(s.db, r['resource'] as int, r['object'])}'
                          '${r['kind'] == 1 ? ' · through ${r['dept'] ?? 'a department'}' : ''}'
                          ' · ${r['expires'] == null ? 'no end date' : 'until ${date(r['expires'] as int)}'}',
                      trailing: !(canRevoke && r['kind'] == 0)
                          ? null
                          : Tip(
                              icon: LucideIcons.x,
                              label: 'Take this role away',
                              size: 16,
                              danger: true,
                              onPressed: () => takeRole(context, role: hexOf(r['role']), roleName: r['name'] as String, scope: r['resource'] as int, object: hexOf(r['object']), kind: 0, holder: user, holderName: name),
                            ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

// ---------- Duties ----------

/// What a member of staff who does not teach is given to do: the exams they invigilate.
class PersonDuties extends StatelessWidget {
  const PersonDuties({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!s.db.hasTable('exam_duties')) return const PersonEmpty('No duties are given to them.');
    return SchoolWatch<List<(String, String, int)>>(
      tables: const {'exam_duties', 'exam_sittings', 'exams'},
      query: (db, s) => examsWithDuties(db, user),
      builder: (context, list) {
        if (list.isEmpty) return const PersonEmpty('No duties are given to them.');
        return Group(
          title: 'Exam duties',
          count: list.length,
          top: 6,
          children: [for (final (id, exam, n) in list) Item(icon: Icons.event_note_outlined, title: exam, meta: plural(n, 'duty', 'duties'), chevron: true, onTap: () => go(context, ExamTimetablePage(exam: id, view: 'staff', staff: user)))],
        );
      },
    );
  }
}

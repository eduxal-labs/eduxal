// Who is at a meeting: who is invited (members, and guests added from the staff) and how each answered or was written down (present, absent, apology).
// Used on the meeting page and on the page where the minutes are taken.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'minutes_model.dart';

const attendanceWords = ['Invited', 'Present', 'Absent', 'Apology'];

Place _at(String dept) => (scope: Scope.department, object: dept);

/// May this person write down who came: the head and deputies of the department, and the one who writes the minutes.
bool mayMark(SchoolCtx s, {required String dept, required String? scribe}) =>
    s.access.canFully('dept_invites', 'mark', [_at(dept)]) || (scribe == s.me && s.access.can('dept_invites', 'mark', [_at(dept)]));

/// May this person invite more people to the meeting.
bool mayInvite(SchoolCtx s, String dept) => s.access.canFully('dept_meetings', 'invite', [_at(dept)]);

/// Writes down [attendance] (0 to 3) for [users] at the meeting: here first, then to the school.
void markAttendance(SchoolCtx s, String meeting, Map<String, int> users, {String? what}) {
  if (users.isEmpty) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'dept_invites',
    'mark',
    DeptInvitesMark(meeting: bytesOf(meeting), rows: [for (final e in users.entries) DeptInvitesMark_RowsItem(user: bytesOf(e.key), attendance: Int64(e.value))]),
    what: what ?? 'Write down who came',
    local: (l) {
      for (final e in users.entries) {
        l.put('dept_invites', {'meeting': bytesOf(meeting), 'user': bytesOf(e.key), 'attendance': e.value, 'updated': now});
      }
    },
  );
}

/// One person's attendance, chosen from a short list.
Future<void> markOne(BuildContext context, {required String meeting, required Invitee who}) async {
  final s = School.of(context);
  final v = await pickOne<int>(
    context,
    title: who.name,
    options: [
      for (var k = 1; k <= 3; k++) (k, attendanceWords[k], null),
      (0, 'Not written down', null),
    ],
  );
  if (v == null) return;
  markAttendance(s, meeting, {who.id: v}, what: 'Write down attendance: ${attendanceWords[v]}');
}

/// Everyone invited, with one tap for present: a sheet to go through the list quickly.
Future<void> attendanceSheet(BuildContext context, {required String meeting}) async {
  final s = School.of(context);
  await openSheet<void>(
    context,
    title: 'Who came',
    builder: (c) => SchoolWatch<List<Invitee>>(
      tables: const {'dept_invites', 'users'},
      query: (db, s) => inviteesOf(db, meeting),
      builder: (c, people) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in people)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  PersonPhoto(kind: PersonKind.user, id: p.id, name: p.name, size: 36),
                  const SizedBox(width: 12),
                  Expanded(child: Text(p.name, style: Ex.text(size: 15))),
                  for (final (k, icon, tip) in [(1, Icons.check_circle_outline, 'Present'), (2, Icons.cancel_outlined, 'Absent'), (3, Icons.event_busy_outlined, 'Apology')])
                    _Mark(icon: icon, tip: '${p.name}: $tip', on: p.attendance == k, onTap: () => markAttendance(s, meeting, {p.id: p.attendance == k ? 0 : k})),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _Mark extends StatelessWidget {
  const _Mark({required this.icon, required this.tip, required this.on, required this.onTap});
  final IconData icon;
  final String tip;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ExHint(
    message: tip,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Material(
        color: on ? Ex.tealSoft : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.icon)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Icon(icon, size: 22, color: on ? Ex.tealInk : kMuted)),
      ),
    ),
  );
}

/// Who else is invited, and who is taken off the list (not those whose attendance is written down).
Future<void> changeInvited(BuildContext context, {required String meeting}) async {
  final s = School.of(context);
  final invites = inviteesOf(s.db, meeting);
  final now = {for (final i in invites) i.id};
  final fixed = {
    for (final i in invites)
      if (i.attendance != 0) i.id,
  };
  final staff = {
    for (final i in invites)
      if (!fixed.contains(i.id)) i.id: i.name,
    for (final r in s.db.select('SELECT st.user, u.name FROM staff st JOIN users u ON u.id = st.user WHERE st.status <> 2 ORDER BY u.name'))
      if (!fixed.contains(hexOf(r['user']))) hexOf(r['user']): (r['name'] as String?) ?? '',
  };
  if (staff.isEmpty) return toast('Everyone on the staff is invited, and their attendance is written down.');
  final byName = staff.entries.toList()..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
  final ok = await openForm(
    context,
    title: 'Who is invited',
    intro: 'People you add are told. Somebody whose attendance is written down stays on the list.',
    submit: 'Save',
    fields: [FieldSpec('who', 'Invited', type: FieldType.multi, options: [for (final e in byName) (e.key, e.value)], value: now.difference(fixed).join(','))],
    onSubmit: (v) async {
      final want = v.many('who').toSet();
      final add = want.difference(now), remove = now.difference(fixed).difference(want);
      if (add.isEmpty && remove.isEmpty) return;
      s.sync.act(
        'dept_meetings',
        'invite',
        DeptMeetingsInvite(id: bytesOf(meeting), add: [for (final u in add) bytesOf(u)], remove: [for (final u in remove) bytesOf(u)]),
        what: 'Change who is invited',
        local: (l) {
          final t = DateTime.now().millisecondsSinceEpoch;
          for (final u in add) {
            l.put('dept_invites', {'meeting': bytesOf(meeting), 'user': bytesOf(u), 'attendance': 0, 'created': t, 'updated': t});
          }
          for (final u in remove) {
            l.remove('dept_invites', {'meeting': bytesOf(meeting), 'user': bytesOf(u)});
          }
        },
      );
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

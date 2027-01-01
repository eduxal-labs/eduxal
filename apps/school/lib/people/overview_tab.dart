// The Overview of a person: what needs attention, the few figures that matter, how to reach them and their place at the school.
// Everything the page showed before finds its place: the roles are under Roles and access, what they teach under Classes and subjects,
// the licence under Documents and ID, departments and specialties under their own tab.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../screens/office_people.dart' show staffStatus;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'person_facts.dart';

class PersonOverview extends StatelessWidget {
  const PersonOverview({super.key, required this.facts});
  final PersonFacts facts;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final p = facts.p!;
    final now = DateTime.now().millisecondsSinceEpoch;
    return SchoolWatch<({int expiring, int roles, int owed})>(
      tables: const {'relations', 'invoices', 'settlements', 'guardians', 'reads', 'notices', 'roles', 'assignments'},
      query: (db, s) {
        final id = bytesOf(facts.user);
        return (
          expiring: db.count('SELECT count(*) FROM relations WHERE kind = 0 AND holder = ? AND expires IS NOT NULL AND expires > ? AND expires < ?', [id, now, now + 7 * 86400000]),
          roles: db.count('SELECT count(*) FROM relations re JOIN roles ro ON ro.id = re.role WHERE re.kind = 0 AND re.holder = ? AND (re.expires IS NULL OR re.expires > ?)', [id, now]),
          owed: facts.isGuardian && (s.access.anywhere('invoices', 'list') || s.access.anywhere('invoices', 'view'))
              ? (db.value(
                      '''SELECT sum(i.total - i.waived - coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0)) FROM invoices i
                         WHERE i.status IN (0, 1) AND i.student IN (SELECT student FROM guardians WHERE user = ? AND fees = 1)''',
                      [id],
                    ) as int?) ??
                    0
              : 0,
        );
      },
      builder: (context, d) {
        final attention = <Attention>[
          if (facts.waitingInvite) (text: 'Has not accepted the invitation yet', tone: Tone.wait),
          if (d.expiring > 0) (text: d.expiring == 1 ? '1 role ends within a week' : '${d.expiring} roles end within a week', tone: Tone.wait),
          if (d.owed > 0) (text: 'Owes ${s.cash(d.owed)} in fees', tone: Tone.wait),
        ];
        final facts_ = <KeyFact>[
          if (facts.isTeacher) ...[
            KeyFact('Classes taught', '${facts.classes}'),
            KeyFact('Lessons a week', '${facts.lessons}'),
            if (facts.classTeacherOf > 0) KeyFact('Class teacher of', '${facts.classTeacherOf}'),
          ] else if (facts.works) ...[
            KeyFact('Roles', facts.owner ? 'Owner' : '${d.roles}'),
            KeyFact('Departments', '${facts.depts}'),
          ],
          if (facts.isGuardian) KeyFact('Children', '${facts.kids}'),
        ];
        final phone = p['phone'] as String?, email = p['email'] as String?;
        final status = facts.status;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NeedsAttention(attention),
            KeyFacts(facts_),
            Group(
              title: 'Contact',
              top: 6,
              children: [
                InfoRow('Phone', phone == null || phone.isEmpty ? 'Not given' : phone),
                InfoRow('Email', email == null || email.isEmpty ? 'Not given' : email),
              ],
            ),
            if (facts.works)
              Group(
                title: 'At the school',
                top: 18,
                children: [
                  if (facts.title.isNotEmpty || facts.isStaff) InfoRow('Job title', facts.title.isEmpty ? (facts.owner ? 'Owner' : 'Not given') : facts.title),
                  if (facts.isStaff) InfoRow('Status', staffStatus[status] ?? 'Active'),
                  if (p['member'] == 1 && p['joined'] != null) InfoRow('Joined', date(p['joined'] as int?)),
                  if (facts.isTeacher && !facts.isStaff) const InfoRow('Teaching', 'Teacher'),
                ],
              ),
          ],
        );
      },
    );
  }
}

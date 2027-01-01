// The Overview of a person: what needs attention, the few figures that matter, how to reach them and their place at the school.
// Everything the page showed before finds its place: the roles are under Roles and access, what they teach under Classes and subjects,
// the licence under Documents and ID, departments and specialties under their own tab.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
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
            KeyFact('Classes', '${facts.classes}'),
            KeyFact('Lessons', '${facts.lessons} a week'),
            if (facts.classTeacherOf > 0) KeyFact('Class teacher', facts.classTeacherOf <= 2 ? facts.leads.join(', ') : '${facts.classTeacherOf} classes'),
          ] else if (facts.works) ...[
            KeyFact('Roles', facts.owner ? 'Owner' : '${d.roles}'),
            KeyFact('Departments', '${facts.depts}'),
          ],
          if (facts.isGuardian) ...[
            KeyFact('Children', '${facts.kids}'),
            if (!facts.works) KeyFact('In the app', facts.waitingInvite ? 'Not yet' : (p['member'] == 1 ? 'Yes' : 'No'), tone: facts.waitingInvite ? Tone.wait : null),
          ],
        ];
        final email = p['email'] as String?;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NeedsAttention(attention),
            KeyFacts(facts_),
            // the phone number is in the head of the page
            if (email != null && email.isNotEmpty) Group(title: 'Contact', top: 6, children: [InfoRow('Email', email)]),
            // the job title and the state are in the head of the page; the roles, departments and licence have their tabs
            if (facts.works && p['member'] == 1 && p['joined'] != null) Group(title: 'At the school', top: 18, children: [InfoRow('Joined', date(p['joined'] as int?))]),
          ],
        );
      },
    );
  }
}

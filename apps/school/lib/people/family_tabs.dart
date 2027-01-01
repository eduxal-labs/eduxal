// The tabs of a guardian's page: Children, Fees and payments, and Notices (what the school sent them, and whether they read it).
// Each reads its data only when it is open, and shows what this device holds (what the viewer may see).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../screens/classes_data.dart' show streamName;
import '../screens/fees_edit.dart' show openStudentFees;
import '../screens/office.dart' show openStudent;
import '../screens/office_a_students.dart' show guardianKinds;
import '../screens/office_b_notices.dart' show Aud, recipients, targetsOf;
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'teacher_tabs.dart' show PersonEmpty;

// ---------- Children ----------

class PersonChildren extends StatelessWidget {
  const PersonChildren({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canOpen = s.access.anywhere('students', 'view');
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'guardians', 'students', 'placements', 'streams'},
      query: (db, s) => db.select(
        'SELECT g.student, g.kind, g."primary", g.fees, g.pickup, st.name, st.photo, st.status, '
        '(SELECT pl.stream FROM placements pl WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS stream '
        'FROM guardians g JOIN students st ON st.id = g.student WHERE g.user = ? ORDER BY st.name',
        [bytesOf(user)],
      ),
      builder: (context, rows) {
        if (rows.isEmpty) return const PersonEmpty('No child is linked to them.');
        return Group(
          title: 'Children',
          count: rows.length,
          top: 6,
          children: [
            for (final r in rows)
              personItem(
                kind: PersonKind.student,
                id: hexOf(r['student']),
                name: r['name'] as String,
                photo: r['photo'] as int?,
                meta: [guardianKinds[r['kind']] ?? 'Guardian', r['stream'] == null ? 'No class' : streamName(s.db, hexOf(r['stream'])), if (((r['status'] as int?) ?? 0) != 0) 'Not at the school now'].join(' · '),
                tag: r['primary'] == 1 ? 'First contact' : null,
                tagTint: Tint.teal,
                right: [if (r['fees'] == 1) 'Pays fees', if (r['pickup'] == 1) 'Picks up'].join(' · '),
                onTap: canOpen ? () => openStudent(context, hexOf(r['student'])) : null,
              ),
          ],
        );
      },
    );
  }
}

// ---------- Fees and payments ----------

class PersonFees extends StatelessWidget {
  const PersonFees({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> kids, List<Map<String, Object?>> payments})>(
      tables: const {'guardians', 'students', 'invoices', 'settlements', 'payments', 'placements', 'streams'},
      query: (db, s) => (
        kids: db.select(
          '''SELECT st.id, st.name, g.fees,
                    coalesce((SELECT sum(i.total - i.waived - coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0)) FROM invoices i WHERE i.student = st.id AND i.status IN (0, 1)), 0) AS owed,
                    (SELECT count(*) FROM invoices i WHERE i.student = st.id AND i.status IN (0, 1)) AS open
             FROM guardians g JOIN students st ON st.id = g.student WHERE g.user = ? ORDER BY st.name''',
          [bytesOf(user)],
        ),
        payments: db.select(
          '''SELECT p.amount, p.paid, p.method, p.payer, st.name AS sname FROM payments p JOIN students st ON st.id = p.student
             WHERE p.status != 2 AND p.student IN (SELECT student FROM guardians WHERE user = ?) ORDER BY p.paid DESC LIMIT 10''',
          [bytesOf(user)],
        ),
      ),
      builder: (context, d) {
        if (d.kids.isEmpty) return const PersonEmpty('No child is linked to them.');
        final owed = d.kids.fold<int>(0, (n, k) => n + ((k['owed'] as int?) ?? 0));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: owed > 0 ? 'Owed for their children · ${s.cash(owed)}' : 'Fees of their children',
              top: 6,
              children: [
                for (final k in d.kids)
                  Item(
                    icon: ((k['owed'] as int?) ?? 0) > 0 ? Icons.hourglass_empty : Icons.check_circle_outline,
                    tint: ((k['owed'] as int?) ?? 0) > 0 ? Tint.amber : Tint.teal,
                    title: k['name'] as String,
                    meta: ((k['owed'] as int?) ?? 0) > 0 ? '${plural(k['open'] as int, 'invoice')} open' : 'Paid up',
                    right: ((k['owed'] as int?) ?? 0) > 0 ? s.cash(k['owed'] as int?) : null,
                    rightTint: Tint.amber,
                    chevron: true,
                    onTap: () => openStudentFees(context, hexOf(k['id'])),
                  ),
              ],
            ),
            Group(
              title: 'Latest payments',
              top: 18,
              empty: 'No payment yet.',
              children: [
                for (final p in d.payments)
                  Item(icon: Icons.payments_outlined, title: '${p['sname']}', meta: [date(p['paid'] as int?), if ('${p['payer'] ?? ''}'.isNotEmpty) 'by ${p['payer']}'].join(' · '), right: s.cash(p['amount'] as int?)),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------- Notices ----------

class PersonNotices extends StatelessWidget {
  const PersonNotices({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    return SchoolWatch<List<({String title, int published, int? read})>>(
      tables: const {'notices', 'targets', 'reads', 'guardians', 'placements', 'streams'},
      query: (db, s) {
        final out = <({String title, int published, int? read})>[];
        for (final n in db.select('SELECT id, title, published, audience FROM notices WHERE published IS NOT NULL ORDER BY published DESC LIMIT 60')) {
          final audience = (n['audience'] as int?) ?? Aud.guardians;
          if (audience & Aud.guardians == 0) continue;
          if (!recipients(db, targetsOf(db, n['id']), Aud.guardians).guardians.contains(user)) continue;
          out.add((title: (n['title'] as String?) ?? 'Notice', published: n['published'] as int, read: db.value('SELECT read FROM reads WHERE notice = ? AND user = ?', [n['id'], bytesOf(user)]) as int?));
          if (out.length >= 20) break;
        }
        return out;
      },
      builder: (context, list) {
        if (list.isEmpty) return const PersonEmpty('The school has sent them no notice.');
        final unread = list.where((n) => n.read == null).length;
        return Group(
          title: unread == 0 ? 'Notices sent to them' : 'Notices sent to them · $unread not read',
          count: list.length,
          top: 6,
          children: [
            for (final n in list)
              Item(
                icon: n.read == null ? LucideIcons.mail : LucideIcons.mailOpen,
                tint: n.read == null ? Tint.amber : Tint.muted,
                title: n.title,
                meta: 'Sent ${ago(n.published)}',
                right: n.read == null ? 'Not read' : 'Read ${ago(n.read!)}',
                rightTint: n.read == null ? Tint.amber : Tint.muted,
              ),
          ],
        );
      },
    );
  }
}

// Stage 4b, for guardians and students: medicine given at a visit, their own part in a discipline case (never
// another student's name), and damage charges with what is still owed. The school sends only their own rows.

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'care_logic.dart';
import 'office_b_common.dart';

/// Conduct and charges for one child.
class FamilyCarePage extends StatelessWidget {
  const FamilyCarePage({super.key, required this.kid});
  final String kid;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final k = bytesOf(kid);
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'incidents', 'cases', 'damages', 'shares', 'reversals', 'doses'},
      query: (db, s) => (
        db.select('SELECT i.*, c.place AS cplace, c.happened AS chappened, c.category AS ccat FROM incidents i LEFT JOIN cases c ON c.id = i.event WHERE i.student = ? AND i.notified IS NOT NULL ORDER BY i.created DESC', [k]),
        db.select('SELECT h.*, d.label, d.loss, d.state, d.fix, d.cost, (SELECT coalesce(sum(r.amount), 0) FROM reversals r WHERE r.damage = h.damage AND r.student = h.student) AS undone FROM shares h JOIN damages d ON d.id = h.damage WHERE h.student = ? ORDER BY h.created DESC', [k]),
        db.select('SELECT * FROM doses WHERE student = ? ORDER BY given DESC', [k]),
        db.select('SELECT 1 FROM students WHERE id = ?', [k]),
      ),
      builder: (context, v) {
        final (cases, charges, doses, _) = v;
        return DrillPage(
          title: 'Conduct and charges',
          children: [
            const SizedBox(height: 10),
            Group(
              title: 'Discipline',
              empty: 'Nothing to tell you about.',
              children: [
                for (final c in cases)
                  Item(
                    icon: Icons.flag_outlined,
                    tint: c['part'] == 0 ? Tint.red : Tint.muted,
                    title: categories[((c['ccat'] as int?) ?? (c['kind'] as int?) ?? 0).clamp(0, 4)],
                    meta: [
                      shortDate((c['chappened'] as int?) ?? (c['created'] as int?)),
                      if (c['cplace'] != null) c['cplace'],
                      if (c['part'] != null) parts[(c['part'] as int).clamp(0, 2)],
                      if (c['action'] != null) 'Action: ${['Warning', 'Detention', 'Guardian called in', 'Suspension', 'Expulsion'][(c['action'] as int).clamp(0, 4)]}',
                      if (c['ruling'] == 0) 'Appeal waiting',
                    ].join(' · '),
                    action: c['action'] != null && c['appeal'] == null && s.access.anywhere('incidents', 'appeal') ? 'Appeal' : null,
                    onAction: () => _appeal(context, c),
                  ),
              ],
            ),
            Group(
              title: 'Charges',
              empty: 'No charges.',
              children: [
                for (final h in charges)
                  Item(
                    icon: Icons.receipt_long_outlined,
                    tint: ((h['amount'] as int) - (h['undone'] as int)) > 0 ? Tint.amber : Tint.muted,
                    title: '${h['loss'] == 1 ? 'Lost' : 'Damaged'}: ${h['label']}',
                    meta: [if ((h['undone'] as int) > 0) 'reduced by ${s.cash(h['undone'] as int?)}', if (h['invoice'] != null) 'see Fees and receipts'].join(' · '),
                    right: s.cash((h['amount'] as int) - (h['undone'] as int)),
                  ),
              ],
            ),
            Group(
              title: 'Medicine given',
              empty: 'None.',
              children: [for (final d in doses) Item(icon: Icons.healing_outlined, tint: Tint.muted, title: '${d['name']} × ${d['qty']}', meta: [if (d['dose'] != null) d['dose'], shortDate(d['given'] as int?)].join(' · '))],
            ),
          ],
        );
      },
    );
  }

  Future<void> _appeal(BuildContext context, Map<String, Object?> c) {
    final s = School.of(context);
    final t = TextEditingController();
    return sheet<void>(
      context,
      title: 'Appeal',
      builder: (x) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Field(label: 'Why', child: ExTextField(controller: t, minLines: 2, maxLines: 5, decoration: box(hint: 'Tell the school why'))),
          SheetButtons(
            primary: 'Send',
            onPrimary: () {
              if (t.text.trim().isEmpty) return;
              s.sync.act('incidents', 'appeal', IncidentsAppeal(id: c['id'] as List<int>, appeal: t.text.trim()), what: 'Sent an appeal', local: (l) => upd(l, s.db, 'incidents', {'id': c['id'], 'appeal': t.text.trim(), 'ruling': 0, 'updated': DateTime.now().millisecondsSinceEpoch}));
              Navigator.of(x).pop();
            },
          ),
        ],
      ),
    );
  }
}

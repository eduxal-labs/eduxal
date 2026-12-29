// Pay: every staff member's and teacher's own page, whatever else they may do in Finance. Each month's payslip once it is paid (basic, allowances,
// each deduction by name, advance taken back, net, when it was paid and how), a PDF to print, and advances: ask, withdraw while it waits, and see what is left.
// A person sees only their own: the school sends nobody else's pay, and never a run that is not paid.

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../data/access.dart';
import 'finance.dart' show monthName;
import 'office_b_common.dart';
import 'finance_data.dart';
import 'salaries_advances.dart';
import 'salaries_runs.dart' show PayslipPage;
import 'salary_data.dart';

/// Whether this person gets the Pay page: they are on the staff (a teacher is staff), so they have payslips and may ask for an advance.
bool hasPay(Access access) => access.staff && (access.anywhere('payslips', 'mine') || access.anywhere('advances', 'request'));

class StaffPayPage extends StatelessWidget {
  const StaffPayPage({super.key, this.inside = false});

  /// A tab of Finance: just the lists, the tab brings the title and the button.
  final bool inside;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> slips, List<Map<String, Object?>> advances, AdvanceRoom room})>(
      tables: const {'payslips', 'runs', 'advances', 'pay', 'payrules'},
      query: (db, s) => (
        // Only paid months: a draft or an approved run is the school's own work, and a reversed payment is not shown as paid.
        slips: db.select('SELECT p.*, r.month AS month, r.paid AS paid, r.method AS method, r.reference AS reference FROM payslips p JOIN runs r ON r.id = p.run WHERE p.user = ? AND r.status = 2 AND p.expense IS NOT NULL ORDER BY r.month DESC', [s.meBytes]),
        advances: db.select('SELECT * FROM advances WHERE user = ? ORDER BY created DESC', [s.meBytes]),
        room: AdvanceRoom.of(db, s.meBytes),
      ),
      builder: (context, d) {
        final canAsk = s.access.anywhere('advances', 'request');
        final last = d.slips.isEmpty ? null : d.slips.first;
        final children = <Widget>[
            if (last != null)
              Group(title: 'Latest', top: 18, children: [
                Item(
                  key: const Key('latest-pay'),
                  icon: Icons.check_circle_outline,
                  tint: Tint.teal,
                  title: 'Your ${monthName(last['month'] as int).split(' ').first} pay of ${plainCash(s.cash(last['net'] as int?))} was paid',
                  meta: '${when(last['paid'] as int?)} · ${payMethod(last['method'])}${last['reference'] != null ? ' · ${last['reference']}' : ''}',
                  onTap: () => _open(context, last, s.me),
                ),
              ]),
            Group(title: 'My payslips', top: 18, children: [
              for (final m in d.slips)
                Item(
                  key: ValueKey('mine-${hexOf(m['run'])}'),
                  icon: Icons.receipt_outlined,
                  title: monthName(m['month'] as int),
                  meta: 'Basic ${s.cash(m['basic'] as int?)} · allowances ${s.cash(m['allowances'] as int?)} · deductions ${s.cash(m['deductions'] as int?)}',
                  right: s.cash(m['net'] as int?),
                  rightTint: Tint.teal,
                  onTap: () => _open(context, m, s.me),
                ),
              if (d.slips.isEmpty) const Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: 'No payslip yet', meta: 'Each month appears here once the school has paid it.'),
            ]),
            Group(title: 'My advances', top: 18, children: [
              for (final a in d.advances)
                Item(
                  key: ValueKey('adv-${hexOf(a['id'])}'),
                  icon: Icons.request_quote_outlined,
                  tint: a['status'] == 3 || a['status'] == 4 ? Tint.muted : Tint.ink,
                  title: '${s.cash(a['amount'] as int?)} · ${a['reason']}',
                  meta: '${advanceState(a)} · over ${a['months']} months${a['status'] == 2 ? ' · ${s.cash(a['left'] as int?)} left to recover' : ''}${a['status'] == 3 && a['note'] != null ? ' · ${a['note']}' : ''}',
                  action: a['status'] == 0 && canAsk ? 'Withdraw' : null,
                  onAction: () => withdrawAdvance(context, a),
                ),
              if (d.advances.isEmpty) Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: 'No advances', meta: d.room.basic == null ? 'Your pay is not set yet.' : 'You can ask for up to ${s.cash(d.room.free)} now (${d.room.rules.capWords} outstanding at a time).'),
            ]),
        ];
        if (inside) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
        return AreaPage(
          title: 'Pay',
          subtitle: 'Your payslips and advances',
          action: canAsk ? 'Ask for an advance' : null,
          onAction: () => requestAdvance(context),
          children: children,
        );
      },
    );
  }

  void _open(BuildContext context, Map<String, Object?> slip, String me) => go(context, PayslipPage(run: slip['run'] as List<int>, user: slip['user'] as List<int>, name: School.of(context).db.value('SELECT name FROM users WHERE id = ?', [slip['user']]) as String? ?? 'Me'));
}

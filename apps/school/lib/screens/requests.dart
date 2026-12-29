// Requests: for staff who do not handle the school's money. Ask for a purchase, follow it step by step, change or
// withdraw a draft, ask again after a refusal, and read your own payslips. Nothing else of finance shows here.

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'purchases.dart';

/// Whether this person gets the plain Requests page: they may ask for purchases or read their payslips, and Finance is not theirs.
bool hasRequests(Access a) => !hasFinance(a) && (a.anywhere('purchases', 'create') || a.anywhere('payslips', 'mine'));

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final can = s.access.anywhere('purchases', 'create');
    return SchoolWatch<({List<Map<String, Object?>> mine, List<Map<String, Object?>> slips})>(
      tables: const {'purchases', 'needs', 'payslips', 'runs', 'users'},
      query: (db, s) => (
        mine: db.select('SELECT p.* FROM purchases p WHERE p.requester = ? ORDER BY p.created DESC LIMIT 100', [s.meBytes]),
        slips: db.select('SELECT p.*, r.month AS month FROM payslips p JOIN runs r ON r.id = p.run WHERE p.user = ? ORDER BY r.month DESC', [s.meBytes]),
      ),
      builder: (context, d) => AreaPage(
        title: 'Requests',
        subtitle: 'Ask for what the school should buy',
        action: can ? 'New request' : null,
        onAction: () => newPurchase(context),
        make: const Make('purchases'),
        children: [
          if (d.mine.isEmpty && d.slips.isEmpty)
            EmptyPage(
              icon: Icons.assignment_outlined,
              title: 'No requests yet',
              body: 'Ask for something the school should buy. You see each step: who approved it, who paid it out and who received it.',
              addIcon: can ? Icons.add : null,
              addLabel: can ? 'New request' : null,
              onAdd: can ? () => newPurchase(context) : null,
              make: const Make('purchases'),
            ),
          if (d.mine.isNotEmpty)
            Group(title: 'My requests', top: 18, children: [
              for (final p in d.mine)
                Item(
                  icon: Icons.assignment_outlined,
                  tint: p['status'] == 3 ? Tint.red : p['status'] == 1 ? Tint.amber : Tint.ink,
                  title: '${p['number'] == 0 ? 'New' : p['number']} · ${p['title']}',
                  meta: '${purchaseStep(p['status'])}${p['status'] == 3 ? ' · ${p['reason'] ?? ''}' : ''}',
                  right: s.cash(p['total'] as int?),
                  waiting: p['number'] == 0,
                  onTap: () => go(context, PurchasePage(id: hexOf(p['id']))),
                ),
            ]),
          if (d.slips.isNotEmpty)
            Group(title: 'My payslips', top: 18, children: [
              for (final m in d.slips)
                Item(
                  icon: Icons.receipt_outlined,
                  title: monthName(m['month'] as int),
                  meta: 'Basic ${s.cash(m['basic'] as int?)} · allowances ${s.cash(m['allowances'] as int?)} · deductions ${s.cash(m['deductions'] as int?)}',
                  right: s.cash(m['net'] as int?),
                  rightTint: Tint.teal,
                ),
            ]),
        ],
      ),
    );
  }
}

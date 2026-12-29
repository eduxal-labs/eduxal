// Requests: for staff who do not handle the school's money. Ask for a purchase, follow it step by step, change or
// withdraw a draft, ask again after a refusal. Nothing else of finance shows here (payslips and advances are on the Pay page).

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance_data.dart';
import 'office_b_common.dart';
import 'purchases.dart';

/// Whether this person gets the plain Requests page: they may ask for purchases, and Finance is not theirs.
bool hasRequests(Access a) => !hasFinance(a) && a.anywhere('purchases', 'create');

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key, this.inside = false});

  /// A tab of Finance: just the list, the tab brings the title and the button.
  final bool inside;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final can = s.access.anywhere('purchases', 'create');
    return SchoolWatch<({List<Map<String, Object?>> mine})>(
      tables: const {'purchases', 'needs', 'users'},
      query: (db, s) => (mine: db.select('SELECT p.* FROM purchases p WHERE p.requester = ? ORDER BY p.created DESC LIMIT 100', [s.meBytes]),),
      builder: (context, d) {
        final children = <Widget>[
          if (d.mine.isEmpty)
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
        ];
        if (inside) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
        return AreaPage(
          title: 'Requests',
          subtitle: 'Ask for what the school should buy',
          action: can ? 'New request' : null,
          onAction: () => newPurchase(context),
          make: const Make('purchases'),
          children: children,
        );
      },
    );
  }
}

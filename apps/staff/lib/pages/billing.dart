// Billing: invoices (drafted from a school's subscriptions and learner usage, adjusted, issued, paid in
// parts, refunded, voided), school subscriptions (plan, seats, discount, grades, monthly learner usage)
// and the plans Eduxal sells. Amounts are integer cents. Billing permissions are held on the platform;
// the API checks every change again.
//
// Address: /billing/<invoices|subscriptions|plans>/<id>?status=&school=&q=&new=1

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../route_args.dart';
import '../session.dart';
import 'billing_common.dart';
import 'billing_invoices.dart';
import 'billing_plans.dart';
import 'billing_subscriptions.dart';

typedef _Section = ({String value, String label, String perm, String create, String createPerm, String sub});

const List<_Section> _sections = [
  (
    value: 'invoices',
    label: 'Invoices',
    perm: 'invoices',
    create: 'Draft an invoice',
    createPerm: 'issue',
    sub: 'What schools owe and have paid. Draft an invoice from a school’s subscriptions, issue it, then record payments.',
  ),
  (
    value: 'subscriptions',
    label: 'Subscriptions',
    perm: 'subscriptions',
    create: 'Subscribe a school',
    createPerm: 'subscribe',
    sub: 'Which plans each school is on, for how many learners, and how many learners they actually have.',
  ),
  (
    value: 'plans',
    label: 'Plans',
    perm: 'plans',
    create: 'New plan',
    createPerm: 'create',
    sub: 'What Eduxal sells: a price per learner or per school for a period, covering some grades or the whole school.',
  ),
];

class BillingPage extends StatelessWidget {
  const BillingPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  Widget build(BuildContext context) => SessionBuilder(builder: (context) => _Billing(args: args));
}

class _Billing extends StatelessWidget {
  const _Billing({required this.args});
  final RouteArgs args;

  @override
  Widget build(BuildContext context) {
    final sections = _sections.where((s) => can(s.perm, 'view')).toList();
    if (sections.isEmpty) {
      return const PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHead(title: 'Billing'),
            EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No billing access',
              body: 'Your roles allow billing only on places other than the platform. Ask an Admin.',
            ),
          ],
        ),
      );
    }
    final tab = sections.firstWhere((s) => s.value == args.p('tab'), orElse: () => sections.first);
    final id = args.p('tab') == tab.value ? args.p('id') : null;
    final creating = (args.q('new') ?? '').isNotEmpty;

    void create() => context.go(Uri(path: GoRouterState.of(context).uri.path, queryParameters: {...args.query, 'new': '1'}).toString());

    final head = <Widget>[
      PageHead(
        title: 'Billing',
        sub: tab.sub,
        actions: [if (can(tab.perm, tab.createPerm)) Tip(icon: Icons.add, label: tab.create, primary: true, onPressed: create)],
      ),
      _SectionTabs(sections: sections, value: tab.value),
      const SizedBox(height: 14),
    ];

    return switch (tab.value) {
      'invoices' => InvoicesSection(key: const ValueKey('invoices'), args: args, id: id, creating: creating, head: head),
      'subscriptions' => SubscriptionsSection(key: const ValueKey('subscriptions'), args: args, id: id, creating: creating, head: head),
      _ => PlansSection(key: const ValueKey('plans'), args: args, creating: creating, head: head),
    };
  }
}

/// Invoices · Subscriptions · Plans, underlined like the web's tabs.
class _SectionTabs extends StatelessWidget {
  const _SectionTabs({required this.sections, required this.value});
  final List<_Section> sections;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Ex.line)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final s in sections)
            InkWell(
              onTap: () => context.go('/billing/${s.value}'),
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              splashFactory: NoSplash.splashFactory,
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
                margin: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: s.value == value ? Ex.teal : Colors.transparent, width: 2.5)),
                ),
                child: Text(
                  s.label,
                  style: Ex.text(size: 14.5, weight: s.value == value ? FontWeight.w700 : FontWeight.w500, color: s.value == value ? Ex.ink : Ex.muted),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

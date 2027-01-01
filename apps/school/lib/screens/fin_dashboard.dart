// Finance > Dashboard: what is expected, collected, owed and spent for a term, a year or a month, the money in each account, income against
// spending by month, what waits for someone, and budgets nearly used. Every figure is read from the school's books, so it is the same
// as the ledger, a statement and the reports; each opens the list behind it.

import '../finance/books_keeper.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'children_data.dart' show currentTerm;
import 'finance.dart' show FinanceOverview;
import 'finance_data.dart';
import 'fin_kit.dart';

/// The period a page opens on: the term that is on, else this year.
Period defaultPeriod(dynamic db) {
  final t = currentTerm(db);
  final now = DateTime.now();
  if (t != null && t.starts <= now.millisecondsSinceEpoch && now.millisecondsSinceEpoch <= t.ends + 86400000) return Period(t.name, (t.starts ~/ 86400000) * 86400000, (t.ends ~/ 86400000) * 86400000);
  return Period('This year', dayOfMs(DateTime(now.year, 1, 1)), dayOfMs(DateTime(now.year, 12, 31)));
}

class FinDashboard extends StatefulWidget {
  const FinDashboard({super.key, required this.n});
  final FinanceNumbers n;
  @override
  State<FinDashboard> createState() => _FinDashboardState();
}

class _FinDashboardState extends State<FinDashboard> {
  Period? _period;

  /// Reads the pages people open next, so they are there at once and without a connection.
  void _readAhead() {
    if (!mounted) return;
    final s = School.of(context);
    if (!s.access.anywhere('ledger', 'view')) return;
    BooksKeeper.watch(s);
    final p = defaultPeriod(s.db);
    Map<String, Object?> report(String kind, [String? by]) => {'kind': kind, 'from': p.from, 'to': p.to, 'compare': 1, 'by': by};
    Books.readAhead(s, [
      ('dashboard', const {}),
      ('aging', const {'kind': 'receivable'}),
      ('aging', const {'kind': 'payable'}),
      ('trial', {'on': (DateTime.now().millisecondsSinceEpoch ~/ 86400000) * 86400000}),
      ('journals', const {'status': 1, 'limit': 50}),
      ('reports', report('income')),
      ('reports', report('balance')),
      ('reports', report('cash')),
      ('reports', report('collection', 'class')),
      ('reports', report('expenditure', 'category')),
    ]);
  }

  @override
  void initState() {
    super.initState();
    // after the dashboard's own question
    WidgetsBinding.instance.addPostFrameCallback((_) => _readAhead());
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final period = _period ??= defaultPeriod(s.db);
    final can = s.access.anywhere('ledger', 'dashboard') || s.access.anywhere('ledger', 'view');
    if (!can) return FinanceOverview(n: widget.n, cash: s.cash);
    void open(String key) => s.openSection('finance.$key');
    return SchoolWatch<int>(
      tables: const {'payments', 'invoices', 'expenses', 'asks', 'refunds', 'unmatched'},
      query: (db, s) => (db.value('SELECT count(*) FROM payments') as int? ?? 0) + (db.value('SELECT count(*) FROM expenses') as int? ?? 0) + (db.value('SELECT count(*) FROM invoices') as int? ?? 0),
      builder: (context, changes) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PeriodBar(value: period, onChanged: (p) => setState(() => _period = p)),
        const SizedBox(height: 12),
        BooksView(
          what: 'dashboard',
          query: {'from': period.from, 'to': period.to},
          refresh: changes,
          builder: (context, d) {
            final fees = (d['fees'] as Map).cast<String, Object?>(), cash = (d['cash'] as Map).cast<String, Object?>(), waiting = (d['waiting'] as Map).cast<String, Object?>(), overdue = (d['overdue'] as Map).cast<String, Object?>();
            final accounts = asRows(cash['accounts']).where((a) => a['closed'] != true).toList();
            final months = asRows(d['months']);
            final near = asRows(d['nearly']);
            final c = s.cash;
            int w(String k) => asInt(waiting[k]);
            final lines = <(IconData, String, int, String)>[
              (Icons.request_quote_outlined, 'Expenses to approve', w('asks'), 'expenditure.approvals'),
              (LucideIcons.shoppingCart, 'Requests to approve', w('purchases'), 'procurement'),
              (Icons.undo, 'Refunds to decide or pay', w('refunds'), 'payments.refunds'),
              (Icons.hourglass_empty, 'Deposits and cheques to confirm', w('payments'), 'payments.pending'),
              (Icons.help_outline, 'Money not given to a student', w('unmatched'), 'payments.unmatched'),
              (Icons.menu_book_outlined, 'Journals to approve', w('journals'), 'accounting.journals'),
              (Icons.receipt_long_outlined, 'Supplier invoices to approve', w('invoices'), 'procurement.invoices'),
              (LucideIcons.badgeCheck, 'Budgets to approve', w('budgets'), 'budgets'),
              (LucideIcons.gift, 'Awards to approve', w('awards'), 'scholarships'),
              (LucideIcons.banknote, 'Salary runs not paid', w('runs'), 'payroll'),
            ].where((l) => l.$3 > 0).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Figures(children: [
                Figure(label: 'Fees expected', value: c(asInt(fees['expected'])), hint: asInt(fees['waived']) > 0 ? 'after ${c(asInt(fees['waived']))} waived' : null, onTap: () => open('fees.accounts')),
                Figure(label: 'Collected', value: c(asInt(fees['collected'])), tint: Tint.teal, onTap: () => open('payments.list')),
                Figure(label: 'Still owed', value: c(asInt(fees['outstanding'])), hint: asInt(fees['credit']) > 0 ? '${c(asInt(fees['credit']))} paid ahead' : null, tint: asInt(fees['outstanding']) > 0 ? Tint.amber : Tint.ink, onTap: () => open('fees.arrears')),
                Figure(label: 'Spent', value: c(asInt(d['spent'])), tint: Tint.amber, onTap: () => open('expenditure.list')),
                Figure(label: 'Cash and bank', value: c(asInt(cash['total'])), tint: Tint.ink, onTap: () => open('bank.accounts')),
                Figure(label: 'Overdue invoices', value: '${asInt(overdue['count'])}', hint: c(asInt(overdue['amount'])), tint: asInt(overdue['count']) > 0 ? Tint.red : Tint.muted, onTap: () => open('fees.arrears')),
              ]),
              Group(title: 'Money in each account', top: 20, children: [
                for (final a in accounts)
                  Item(icon: [Icons.payments_outlined, Icons.account_balance_outlined, Icons.phone_android, LucideIcons.wallet][asInt(a['kind']).clamp(0, 3)], title: asText(a['name']), right: c(asInt(a['balance'])), rightTint: asInt(a['balance']) < 0 ? Tint.red : Tint.muted, chevron: true, onTap: () => open('bank.accounts')),
              ]),
              const Padding(padding: EdgeInsets.only(left: 6, top: 20, bottom: 2), child: GroupTitle('Income against spending')),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
                child: MonthBars(months: months, cash: c),
              ),
              if (lines.isNotEmpty)
                Group(title: 'Waiting for someone', top: 20, children: [for (final l in lines) Item(icon: l.$1, tint: Tint.amber, title: l.$2, right: '${l.$3}', chevron: true, onTap: () => open(l.$4))])
              else
                const Padding(padding: EdgeInsets.only(top: 18), child: Note('Nothing waits for approval.')),
              if (near.isNotEmpty)
                Group(title: 'Budgets nearly used', top: 20, children: [
                  for (final b in near)
                    Item(
                      icon: Icons.warning_amber_rounded,
                      tint: asInt(b['percent']) >= 100 ? Tint.red : Tint.amber,
                      title: asText(b['accountName']),
                      meta: '${asText(b['name'])} · ${c(asInt(b['used']))} of ${c(asInt(b['planned']))}',
                      right: '${asInt(b['percent'])}%',
                      rightTint: asInt(b['percent']) >= 100 ? Tint.red : Tint.amber,
                      chevron: true,
                      onTap: () => open('budgets'),
                    ),
                ]),
            ]);
          },
        ),
      ]),
    );
  }
}

// Finance: a section that opens like Facilities, with fourteen children (Dashboard, Fees, Payments, Receipts, Expenditure, Budgets, Accounting, Bank,
// Payroll, Scholarships, Procurement, Reports, Periods, Settings), each only for those who may use it, and their own Pay when they have any. Everyone else
// gets only their own Pay, their own Requests and the Budget of a department they head. Old keys (overview, expenses, salaries) still open the child they became.
// Inside a child, its places are tabs with one-word names.
// The server holds every rule (whole cents, no edits after posting, closed months, who may approve); this screen asks
// and shows what the school answers. Nothing is posted twice: each new row gets its id here and the same id is resent.

import '../data/access.dart' show Access;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../ui/select_field.dart';
import '../ui/nav.dart' show NavShows;
import 'records_words.dart' show used;
import 'fees_edit.dart' show centsOf, newStructure;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'office_fees.dart' show FeesIndex;
import 'expense_page.dart';
import 'finance_more.dart';
import 'finance_requests.dart';
import 'places.dart' show PlaceAt;
import 'fin_dashboard.dart';
import 'fin_fees.dart';
import 'fin_payments.dart';
import 'fin_receipts.dart';
import 'fin_spend.dart';
import 'fin_accounts.dart';
import 'fin_bank.dart';
import 'fin_payroll.dart';
import 'fin_awards.dart';
import 'fin_buy.dart';
import 'fin_reports.dart';
import 'fin_periods.dart';
import 'fin_settings.dart';
import 'finance_settings.dart' show canSetFinanceSettings;
import 'purchases.dart';
import 'requests.dart';
import 'staff_pay.dart';
import 'salaries_advances.dart' show requestAdvance;
import 'salaries.dart';
import 'salaries_runs.dart' show newRun;

const _day = 86400000;
int _midnight(int ms) => (ms ~/ _day) * _day;
int _now() => DateTime.now().millisecondsSinceEpoch;

/// The children of Finance, in the order of the sidebar and of More. Key, label, and what makes it open for someone.
const _financeChildren = <(String, String)>[
  ('dashboard', 'Dashboard'),
  ('fees', 'Fees'),
  ('payments', 'Payments'),
  ('receipts', 'Receipts'),
  ('expenditure', 'Expenditure'),
  ('budgets', 'Budgets'),
  ('accounting', 'Accounting'),
  ('bank', 'Bank'),
  ('payroll', 'Payroll'),
  ('scholarships', 'Scholarships'),
  ('procurement', 'Procurement'),
  ('reports', 'Reports'),
  ('periods', 'Periods'),
  ('settings', 'Settings'),
];

/// Old keys that still work: where each went.
const financeAliases = {'overview': 'dashboard', 'expenses': 'expenditure', 'salaries': 'payroll'};

bool _may(Access a, String child) => switch (child) {
  'dashboard' => a.anywhere('ledger', 'dashboard') || a.anywhere('tallies', 'view'),
  'fees' => a.officeAreas.any((x) => x.key == 'fees'),
  'payments' => a.anywhere('payments', 'list') && (a.anywhere('payments', 'cash') || a.anywhere('payments', 'take') || a.anywhere('payments', 'reverse') || a.anywhere('payments', 'confirm') || a.anywhere('unmatched', 'list') || a.anywhere('refunds', 'list')),
  'receipts' => a.anywhere('payments', 'list') && a.anywhere('payments', 'receipt'),
  'expenditure' => a.anywhere('expenses', 'list'),
  'budgets' => a.anywhere('budgets', 'list'),
  'accounting' => a.anywhere('accounts', 'list') && a.anywhere('ledger', 'view'),
  'bank' => a.anywhere('bankaccts', 'list') && a.anywhere('ledger', 'view'),
  'payroll' => a.anywhere('runs', 'list'),
  'scholarships' => a.anywhere('waivers', 'list') && (a.anywhere('sponsors', 'list') || a.anywhere('waivers', 'create') || a.anywhere('waivers', 'approve')),
  'procurement' => a.anywhere('purchases', 'list') && (hasFinance(a)),
  'reports' => a.anywhere('ledger', 'reports'),
  'periods' => a.anywhere('closings', 'list') || a.anywhere('fyears', 'list'),
  'settings' => canSetFinanceSettings(a) || a.anywhere('mapping', 'list') || a.anywhere('counters', 'list') || a.anywhere('finrules', 'view') || a.anywhere('categories', 'add'),
  _ => false,
};

/// The tabs of Finance this person may open, with their labels: the fourteen children for those who run the school's money (only the ones they may use),
/// and for everyone else their own Pay, their own Requests and the Budget of a department they head.
List<(String, String)> financeTabsOf(Access a) => hasFinance(a)
    ? [
        for (final c in _financeChildren)
          if (_may(a, c.$1)) c,
        if (hasPay(a)) ('pay', 'Pay'),
      ]
    : [if (hasPay(a)) ('pay', 'Pay'), if (hasRequests(a)) ('requests', 'Requests'), if (a.anywhere('budgets', 'list')) ('budgets', 'Budget')];

/// Whether Finance is a menu for this person: money work, their own pay, or their own requests.
bool hasFinanceMenu(Access a) => financeTabsOf(a).isNotEmpty;

/// The tab keys of [financeTabsOf].
List<String> financeTabs(Access a) => [for (final t in financeTabsOf(a)) t.$1];

/// Rows a screen has sent and the school has not answered yet show at once; a refusal removes them with a reason (the sync does that).
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, this.tab, this.at});
  final String? tab;

  /// A request to open a tab of a Finance that is already open (a link to Pay or Requests).
  final PlaceAt? at;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  late String _tab = widget.at?.tab ?? widget.tab ?? '';
  String? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.at?.sub;
  }

  @override
  void didUpdateWidget(covariant FinanceScreen old) {
    super.didUpdateWidget(old);
    if (!identical(widget.at, old.at) && widget.at?.tab != null) (_tab = widget.at!.tab!, _sub = widget.at?.sub);
    if (widget.tab != old.tab && widget.tab != null) _tab = widget.tab!;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final tabs = financeTabsOf(a);
    final asked = financeAliases[_tab] ?? _tab;
    final tab = tabs.any((t) => t.$1 == asked) ? asked : tabs.first.$1;
    return SchoolWatch<FinanceNumbers>(
      tables: const {'tallies', 'terms', 'settings'},
      query: (db, s) => FinanceNumbers(db),
      builder: (context, n) {
        final sub = tab == asked ? _sub : null;
        return AreaPage(
          title: 'Finance',
          subtitle: n.termName,
          tabs: tabs.length < 2 || NavShows.has(context, 'finance') ? null : Segments<String>(items: tabs, value: tab, onChanged: (v) => setState(() => (_tab = v, _sub = null))),
          children: [
            TabBody(
              id: tab,
              child: switch (tab) {
                'dashboard' => FinDashboard(n: n),
                'fees' => FinFees(start: sub),
                'payments' => FinPayments(start: sub),
                'receipts' => const FinReceipts(),
                'expenditure' => FinExpenditure(n: n, start: sub),
                'budgets' => FinBudgets(start: sub),
                'accounting' => FinAccounting(start: sub),
                'bank' => FinBank(start: sub),
                'payroll' => FinPayroll(start: sub),
                'scholarships' => FinScholarships(start: sub),
                'procurement' => FinProcurement(start: sub),
                'reports' => FinReports(start: sub),
                'periods' => FinPeriods(start: sub),
                'settings' => FinSettings(start: sub),
                'pay' => const StaffPayPage(inside: true),
                'requests' => hasFinance(a) ? const RequestsTab() : const RequestsPage(inside: true),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        );
      },
    );
  }
}

/// Money in, money out, the balance, what is overdue and what waits for someone, for the term and the year.
class FinanceOverview extends StatelessWidget {
  const FinanceOverview({super.key, required this.n, required this.cash});
  final FinanceNumbers n;
  final String Function(int?) cash;

  @override
  Widget build(BuildContext context) {
    Widget block(String title, Money m) => Group(title: title, top: 18, children: [
      Item(icon: Icons.trending_up, tint: Tint.teal, title: 'Money in', right: cash(m.inn)),
      Item(icon: Icons.payments_outlined, tint: Tint.amber, title: 'Money out', right: cash(m.out)),
      Item(icon: Icons.account_balance_outlined, tint: m.balance < 0 ? Tint.red : Tint.ink, title: 'Balance', right: cash(m.balance)),
    ]);
    final a = School.maybeOf(context)?.access;
    final waiting = n.requested + n.approved + n.goods + n.runs;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (n.termName != null) block(n.termName!, n.thisTerm),
      block('This year', n.thisYear),
      Group(title: 'Waiting', top: 18, children: [
        Item(icon: Icons.warning_amber_rounded, tint: n.overdue.count > 0 ? Tint.red : Tint.muted, title: 'Overdue fees', meta: '${n.overdue.count} invoices', right: cash(n.overdue.amount)),
        if (a != null && a.anywhere('closings', 'list')) Item(icon: Icons.lock_outline, title: 'Closed months', meta: 'Close or reopen a month or term', chevron: true, onTap: () => go(context, const ClosingsPage())),
        Item(icon: Icons.hourglass_empty, tint: waiting > 0 ? Tint.amber : Tint.muted, title: 'Purchases and runs', meta: '${n.requested} to approve · ${n.approved} to pay out · ${n.goods} to receive · ${n.runs} salary runs'),
      ]),
    ]);
  }
}

// ---------- expenses ----------

class ExpensesTab extends StatelessWidget {
  const ExpensesTab({super.key, required this.n});
  final FinanceNumbers n;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final rows = n.db.select('''SELECT e.*, c.name AS cname FROM expenses e LEFT JOIN categories c ON c.id = e.category
        WHERE e.salary IS NULL OR 1 = 1 ORDER BY e.day DESC, e.created DESC LIMIT 300''');
    if (rows.isEmpty) {
      return EmptyPage(
        icon: Icons.receipt_long_outlined,
        title: 'No expenses yet',
        body: 'Add what the school spends: food, repairs, fuel. Each one is kept, and a mistake is reversed, never changed.',
        addIcon: s.access.anywhere('expenses', 'post') ? Icons.add : null,
        addLabel: s.access.anywhere('expenses', 'post') ? 'Add expense' : null,
        onAdd: s.access.anywhere('expenses', 'post') ? () => addExpense(context) : null,
        make: const Make('expenses'),
      );
    }
    final reversed = {for (final r in rows) if (r['reverses'] != null) hexOf(r['reverses'])};
    final month = 'm:${DateTime.now().year * 100 + DateTime.now().month}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Group(title: 'This month by category', top: 18, children: [
        for (final c in n.byCategory(month)) Item(icon: Icons.tag, title: c.name, right: s.cash(c.amount)),
      ]),
      ManagedList<Map<String, Object?>>(
        id: 'expenses',
        what: 'expenses',
        specs: [
          FilterSpec('category', 'Category', [for (final c in {for (final e in rows) if (e['category'] != null) hexOf(e['category']): '${e['cname'] ?? ''}'}.entries) (c.key, c.value)]),
          FilterSpec('method', 'How', [for (final m in payMethods) ('${m.$1}', m.$2)]),
          FilterSpec('month', 'Month', [for (final m in {for (final e in rows) _monthOf(e['day'] as int?)}.toList()..sort((a, b) => b.compareTo(a))) ('$m', monthName(m))]),
          const FilterSpec('state', 'State', [('plain', 'Kept'), ('reversed', 'Reversed'), ('reversal', 'Reversals')]),
        ],
        rowsFor: (f) => [
          for (final e in rows)
            if ((f['category'] == null || (e['category'] != null && hexOf(e['category']) == f['category'])) &&
                (f['method'] == null || '${e['method']}' == f['method']) &&
                (f['month'] == null || '${_monthOf(e['day'] as int?)}' == f['month']) &&
                (f['state'] == null || (f['state'] == 'reversal' ? e['reverses'] != null : (f['state'] == 'reversed' ? reversed.contains(hexOf(e['id'])) : (e['reverses'] == null && !reversed.contains(hexOf(e['id'])))))))
              e,
        ],
        keyOf: (e) => hexOf(e['id']),
        builder: (context, shown, sel) => Group(title: 'Latest', top: 18, children: [
          for (final e in shown)
            Item(
              icon: e['reverses'] != null ? Icons.undo : Icons.receipt_outlined,
              tint: e['reverses'] != null || reversed.contains(hexOf(e['id'])) ? Tint.muted : Tint.amber,
              title: '${e['payee']} · ${e['cname'] ?? ''}',
              meta: '${when(e['day'] as int?)} · ${payMethod(e['method'])}${e['reference'] != null ? ' · ${e['reference']}' : ''}${e['reverses'] != null ? ' · reversal: ${e['reason']}' : reversed.contains(hexOf(e['id'])) ? ' · reversed' : ''}',
              right: '${e['reverses'] != null ? '−' : ''}${s.cash(e['amount'] as int?)}',
              waiting: e['staff'] == null,
              onTap: () => go(context, ExpensePage(id: hexOf(e['id']))),
              chevron: true,
            ),
        ]),
      ),
    ]);
  }
}

int _monthOf(int? ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms ?? 0);
  return d.year * 100 + d.month;
}

Future<void> addExpense(BuildContext context) async {
  final s = School.of(context);
  final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
  final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  if (cats.isEmpty) return;
  final id = newId();
  final ok = await openForm(
    context,
    title: 'Add expense',
    submit: 'Add',
    fields: [
      FieldSpec('category', 'Category', type: FieldType.select, required: true, value: hexOf(cats.first['id']), options: [for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
      FieldSpec('day', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      wordField('payee', 'Paid to', required: true, allowOther: true, used: used(s.db, 'expenses', 'payee')),
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '0', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      const FieldSpec('note', 'Note', max: 500),
    ],
    onSubmit: (v) async {
      final amount = centsOf(v.text('amount'));
      if (amount == null || amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
      final day = _midnight(v.ms('day')!);
      final dep = v.text('department');
      s.sync.act(
        'expenses',
        'post',
        ExpensesPost(id: id, category: bytesOf(v.text('category')!), day: Int64(day), amount: Int64(amount), payee: v.text('payee')!, method: Int64(int.parse(v.text('method') ?? '0')), reference: v.text('reference'), department: dep == null ? null : bytesOf(dep), note: v.text('note')),
        what: 'Added the expense for ${v.text('payee')}',
        local: (l) => l.put('expenses', {'id': id, 'category': bytesOf(v.text('category')!), 'day': day, 'amount': amount, 'payee': v.text('payee'), 'method': int.parse(v.text('method') ?? '0'), 'reference': v.text('reference'), 'department': dep == null ? null : bytesOf(dep), 'note': v.text('note'), 'staff': s.meBytes, 'created': _now()}),
      );
    },
  );
  if (ok) done('Expense added.', offline: !s.sync.online);
}

Future<void> reverseExpense(BuildContext context, Map<String, Object?> e) async {
  final s = School.of(context);
  final id = newId();
  final ok = await openForm(
    context,
    title: 'Reverse expense',
    intro: 'The expense stays in the books and a reversal takes it off. Say why.',
    submit: 'Reverse',
    danger: true,
    fields: const [FieldSpec('reason', 'Why', required: true, max: 300)],
    onSubmit: (v) async {
      s.sync.act(
        'expenses',
        'reverse',
        ExpensesReverse(id: id, expense: e['id'] as List<int>, reason: v.text('reason')!),
        what: 'Reversed the expense for ${e['payee']}',
        local: (l) => l.put('expenses', {...e, 'id': id, 'reverses': e['id'], 'reason': v.text('reason'), 'photo': null, 'created': _now()}),
      );
    },
  );
  if (ok) done('Reversed.', offline: !s.sync.online);
}

String monthName(int m) => '${const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][m % 100]} ${m ~/ 100}';

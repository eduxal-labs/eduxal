// Finance: a main menu that opens directly. Those who handle the school's money get Overview, Fees, Expenses, Requests, Salaries
// (Staff, Runs, Advances) and Pay (their own pay, when they have any). Everyone else gets only their own Pay and their own
// Requests, as tabs when both and as the page itself when one.
// Its settings (payment details, currency, time zone, small school) are in Administration > Settings.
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
import 'purchases.dart';
import 'requests.dart';
import 'staff_pay.dart';
import 'salaries_advances.dart' show requestAdvance;
import 'salaries.dart';
import 'salaries_runs.dart' show newRun;

const _day = 86400000;
int _midnight(int ms) => (ms ~/ _day) * _day;
int _now() => DateTime.now().millisecondsSinceEpoch;

/// Rows a screen has sent and the school has not answered yet show at once; a refusal removes them with a reason (the sync does that).
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, this.tab, this.at});
  final String? tab;

  /// A request to open a tab of a Finance that is already open (a link to Pay or Requests).
  final PlaceAt? at;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

/// The tabs of Finance this person may open, with their labels.
List<(String, String)> financeTabsOf(Access a) => hasFinance(a)
    ? [
        ('overview', 'Overview'),
        if (a.officeAreas.any((x) => x.key == 'fees')) ('fees', 'Fees'),
        if (a.anywhere('expenses', 'list')) ('expenses', 'Expenses'),
        if (a.anywhere('purchases', 'list')) ('requests', 'Requests'),
        if (a.anywhere('runs', 'list') || a.anywhere('payslips', 'mine')) ('salaries', 'Salaries'),
        if (hasPay(a)) ('pay', 'Pay'),
      ]
    : [if (hasPay(a)) ('pay', 'Pay'), if (hasRequests(a)) ('requests', 'Requests')];

/// Whether Finance is a menu for this person: money work, their own pay, or their own requests.
bool hasFinanceMenu(Access a) => financeTabsOf(a).isNotEmpty;

/// The tab keys of [financeTabsOf].
List<String> financeTabs(Access a) => [for (final t in financeTabsOf(a)) t.$1];

class _FinanceScreenState extends State<FinanceScreen> {
  late String _tab = widget.at?.tab ?? widget.tab ?? 'overview';
  String _sal = 'staff';

  @override
  void didUpdateWidget(covariant FinanceScreen old) {
    super.didUpdateWidget(old);
    if (!identical(widget.at, old.at) && widget.at?.tab != null) _tab = widget.at!.tab!;
    if (widget.tab != old.tab && widget.tab != null) _tab = widget.tab!;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final tabs = financeTabsOf(a);
    final tab = tabs.any((t) => t.$1 == _tab) ? _tab : tabs.first.$1;
    return SchoolWatch<FinanceNumbers>(
      tables: const {'tallies', 'terms', 'categories', 'expenses', 'purchases', 'runs', 'payslips', 'pay', 'staff', 'users', 'needs', 'deliveries', 'closings', 'settings', 'advances'},
      query: (db, s) => FinanceNumbers(db),
      builder: (context, n) {
        final canPost = a.anywhere('expenses', 'post');
        final canBuy = a.anywhere('purchases', 'create');
        final canRun = a.anywhere('runs', 'create');
        // The main action follows the tab: on Salaries it follows the tab inside it too (set pay on Staff, a new run on Runs, none on Advances).
        final salaryTab = salaryTabsOf(a).any((t) => t.$1 == _sal) ? _sal : salaryTabsOf(a).firstOrNull?.$1;
        final label = switch (tab) {
          'expenses' when canPost => 'Add expense',
          'requests' when canBuy => 'New request',
          'salaries' when salaryTab == 'staff' && a.anywhere('pay', 'set') => 'Set pay',
          'salaries' when salaryTab == 'runs' && canRun => 'New run',
          'fees' when a.anywhere('structures', 'plan') => 'New fee structure',
          'pay' when a.anywhere('advances', 'request') => 'Ask for an advance',
          _ => null,
        };
        return AreaPage(
          title: 'Finance',
          subtitle: n.termName,
          action: label,
          onAction: switch (tab) {
            'expenses' => () => addExpense(context),
            'requests' => () => newPurchase(context),
            'salaries' => salaryTab == 'runs' ? () => newRun(context, onStaff: () => setState(() => _sal = 'staff')) : () => pickStaff(context),
            'fees' => () => newStructure(context),
            'pay' => () => requestAdvance(context),
            _ => null,
          },
          make: switch (tab) { 'expenses' => const Make('expenses'), 'requests' => const Make('purchases'), 'salaries' => const Make('payroll'), 'fees' => const Make('structures'), _ => null },
          tabs: tabs.length < 2 || NavShows.has(context, 'finance') ? null : Segments<String>(items: tabs, value: tab, onChanged: (v) => setState(() => _tab = v)),
          children: [
            TabBody(
              id: tab,
              child: switch (tab) {
                'fees' => const FeesIndex(),
                'expenses' => ExpensesTab(n: n),
                'requests' => hasFinance(a) ? const RequestsTab() : const RequestsPage(inside: true),
                'pay' => const StaffPayPage(inside: true),
                'salaries' => SalariesTab(sub: _sal, onSub: (v) => setState(() => _sal = v)),
                _ => FinanceOverview(n: n, cash: s.cash),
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

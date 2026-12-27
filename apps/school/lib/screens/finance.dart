// Finance: a main tab for people who handle the school's money. Overview, Fees, Expenses, Purchases, Salaries.
// The server holds every rule (whole cents, no edits after posting, closed months, who may approve); this screen asks
// and shows what the school answers. Nothing is posted twice: each new row gets its id here and the same id is resent.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessage;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, newStructure, typedCash;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'office_fees.dart' show FeesArea;

const _day = 86400000;
int _midnight(int ms) => (ms ~/ _day) * _day;
int _now() => DateTime.now().millisecondsSinceEpoch;

/// Rows a screen has sent and the school has not answered yet show at once; a refusal removes them with a reason (the sync does that).
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, this.tab});
  final String? tab;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  late String _tab = widget.tab ?? 'overview';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final tabs = <(String, String)>[
      ('overview', 'Overview'),
      if (a.officeAreas.any((x) => x.key == 'fees')) ('fees', 'Fees'),
      if (a.anywhere('expenses', 'list')) ('expenses', 'Expenses'),
      if (a.anywhere('purchases', 'list')) ('purchases', 'Purchases'),
      if (a.anywhere('runs', 'list') || a.anywhere('payslips', 'mine')) ('salaries', 'Salaries'),
    ];
    final tab = tabs.any((t) => t.$1 == _tab) ? _tab : 'overview';
    return SchoolWatch<FinanceNumbers>(
      tables: const {'tallies', 'terms', 'categories', 'expenses', 'purchases', 'runs', 'payslips', 'pay', 'staff', 'users', 'needs', 'deliveries', 'closings', 'settings'},
      query: (db, s) => FinanceNumbers(db),
      builder: (context, n) {
        final canPost = a.anywhere('expenses', 'post');
        final canBuy = a.anywhere('purchases', 'create');
        final canRun = a.anywhere('runs', 'create');
        return AreaPage(
          title: 'Finance',
          subtitle: n.termName,
          action: switch (tab) { 'expenses' when canPost => 'Add expense', 'purchases' when canBuy => 'New request', 'salaries' when canRun => 'New run', 'fees' when a.anywhere('structures', 'plan') => 'New fee structure', _ => null },
          onAction: switch (tab) { 'expenses' => () => addExpense(context), 'purchases' => () => newPurchase(context), 'salaries' => () => newRun(context), 'fees' => () => newStructure(context), _ => null },
          tabs: Segments<String>(items: tabs, value: tab, onChanged: (v) => setState(() => _tab = v)),
          children: [
            TabBody(
              id: tab,
              child: switch (tab) {
                'fees' => _feesTab(context),
                'expenses' => ExpensesTab(n: n),
                'purchases' => const PurchasesTab(),
                'salaries' => const SalariesTab(),
                _ => FinanceOverview(n: n, cash: s.cash),
              },
            ),
          ],
        );
      },
    );
  }

  Widget _feesTab(BuildContext context) => Group(title: 'Fees', top: 18, children: [
    Item(icon: Icons.account_balance_wallet_outlined, title: 'Fees and payments', meta: 'Structures, payments and who owes', chevron: true, onTap: () => go(context, const FeesArea())),
  ]);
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
    final waiting = n.requested + n.approved + n.goods + n.runs;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (n.termName != null) block(n.termName!, n.thisTerm),
      block('This year', n.thisYear),
      Group(title: 'Waiting', top: 18, children: [
        Item(icon: Icons.warning_amber_rounded, tint: n.overdue.count > 0 ? Tint.red : Tint.muted, title: 'Overdue fees', meta: '${n.overdue.count} invoices', right: cash(n.overdue.amount)),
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
        WHERE e.salary IS NULL OR 1 = 1 ORDER BY e.day DESC, e.created DESC LIMIT 100''');
    if (rows.isEmpty) {
      return EmptyPage(
        icon: Icons.receipt_long_outlined,
        title: 'No expenses yet',
        body: 'Add what the school spends: food, repairs, fuel. Each one is kept, and a mistake is reversed, never changed.',
        addIcon: s.access.anywhere('expenses', 'post') ? Icons.add : null,
        addLabel: s.access.anywhere('expenses', 'post') ? 'Add expense' : null,
        onAdd: s.access.anywhere('expenses', 'post') ? () => addExpense(context) : null,
      );
    }
    final reversed = {for (final r in rows) if (r['reverses'] != null) hexOf(r['reverses'])};
    final month = 'm:${DateTime.now().year * 100 + DateTime.now().month}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Group(title: 'This month by category', top: 18, children: [
        for (final c in n.byCategory(month)) Item(icon: Icons.tag, title: c.name, right: s.cash(c.amount)),
      ]),
      Group(title: 'Latest', top: 18, children: [
        for (final e in rows)
          Item(
            icon: e['reverses'] != null ? Icons.undo : Icons.receipt_outlined,
            tint: e['reverses'] != null || reversed.contains(hexOf(e['id'])) ? Tint.muted : Tint.amber,
            title: '${e['payee']} · ${e['cname'] ?? ''}',
            meta: '${when(e['day'] as int?)} · ${payMethod(e['method'])}${e['reference'] != null ? ' · ${e['reference']}' : ''}${e['reverses'] != null ? ' · reversal: ${e['reason']}' : reversed.contains(hexOf(e['id'])) ? ' · reversed' : ''}',
            right: '${e['reverses'] != null ? '−' : ''}${s.cash(e['amount'] as int?)}',
            waiting: e['staff'] == null,
            onTap: e['reverses'] == null && !reversed.contains(hexOf(e['id'])) && s.access.anywhere('expenses', 'reverse') ? () => reverseExpense(context, e) : null,
          ),
      ]),
    ]);
  }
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
      const FieldSpec('payee', 'Paid to', required: true, max: 80),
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

// ---------- purchases ----------

class PurchasesTab extends StatelessWidget {
  const PurchasesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'purchases', 'needs', 'users'},
      query: (db, s) => db.select('SELECT p.*, u.name AS rname FROM purchases p LEFT JOIN users u ON u.id = p.requester ORDER BY p.number DESC LIMIT 100'),
      builder: (context, rows) {
        if (rows.isEmpty) {
          final can = s.access.anywhere('purchases', 'create');
          return EmptyPage(
            icon: Icons.assignment_outlined,
            title: 'No purchases yet',
            body: 'A purchase is asked for, approved, paid out, received and closed. Every department uses the same steps.',
            addIcon: can ? Icons.add : null,
            addLabel: can ? 'New request' : null,
            onAdd: can ? () => newPurchase(context) : null,
          );
        }
        return Group(title: 'Purchases', top: 18, children: [
          for (final p in rows)
            Item(
              icon: Icons.assignment_outlined,
              tint: p['status'] == 3 ? Tint.red : p['status'] == 1 ? Tint.amber : Tint.ink,
              title: '${p['number']} · ${p['title']}',
              meta: '${purchaseStep(p['status'])} · ${p['rname'] ?? ''}${p['status'] == 3 ? ' · ${p['reason']}' : ''}',
              right: s.cash(p['total'] as int?),
              onTap: () => go(context, PurchasePage(id: hexOf(p['id']))),
            ),
        ]);
      },
    );
  }
}

Future<void> newPurchase(BuildContext context) async {
  final s = School.of(context);
  final id = newId(), line = newId();
  final deps = s.db.select('SELECT id, name FROM departments ORDER BY name');
  final cats = s.db.select('SELECT id, name FROM categories ORDER BY builtin DESC, name');
  final ok = await openForm(
    context,
    title: 'New request',
    intro: 'Say what you need. You can add more lines after.',
    submit: 'Create',
    fields: [
      const FieldSpec('title', 'For', required: true, max: 120, placeholder: 'For example: Lab chemicals'),
      if (deps.isNotEmpty) FieldSpec('department', 'Department', type: FieldType.select, options: [('', 'None'), for (final d in deps) (hexOf(d['id']), d['name'] as String)]),
      FieldSpec('category', 'Category', type: FieldType.select, options: [('', 'Other'), for (final c in cats) (hexOf(c['id']), c['name'] as String)]),
      const FieldSpec('item', 'First item', required: true, max: 80),
      const FieldSpec('quantity', 'How many', type: FieldType.number, required: true, value: '1'),
      const FieldSpec('unit', 'Unit', required: true, value: 'each', max: 20),
      const FieldSpec('price', 'Price each', type: FieldType.money, required: true),
    ],
    onSubmit: (v) async {
      final price = centsOf(v.text('price'));
      final qty = double.tryParse(v.text('quantity') ?? '');
      if (price == null || price < 1 || qty == null || qty <= 0) throw ApiError(0, 'bad_args', 'Type a price and how many.');
      final dep = v.text('department'), cat = v.text('category');
      final milli = (qty * 1000).round();
      s.sync.act('purchases', 'create', PurchasesCreate(id: id, title: v.text('title')!, department: dep == null ? null : bytesOf(dep), category: cat == null ? null : bytesOf(cat)), what: 'Started the request ${v.text('title')}',
          local: (l) => l.put('purchases', {'id': id, 'number': 0, 'title': v.text('title'), 'department': dep == null ? null : bytesOf(dep), 'category': cat == null ? null : bytesOf(cat), 'status': 0, 'requester': s.meBytes, 'total': (milli * price / 1000).round(), 'actual': 0, 'created': _now(), 'updated': _now()}));
      s.sync.act('needs', 'add', NeedsAdd(id: line, purchase: id, name: v.text('item')!, quantity: Int64(milli), unit: v.text('unit')!, price: Int64(price), position: Int64(1)), what: 'Added ${v.text('item')}',
          local: (l) => l.put('needs', {'id': line, 'purchase': id, 'name': v.text('item'), 'quantity': milli, 'unit': v.text('unit'), 'price': price, 'position': 1, 'got': 0}));
    },
  );
  if (ok) done('Request started. Open it to send.', offline: !s.sync.online);
}

/// One purchase: its lines and the one next step this person may take.
class PurchasePage extends StatelessWidget {
  const PurchasePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? p, List<Map<String, Object?>> lines})>(
      tables: const {'purchases', 'needs', 'deliveries', 'users'},
      query: (db, s) => (p: db.first('SELECT * FROM purchases WHERE id = ?', [bytesOf(id)]), lines: db.select('SELECT * FROM needs WHERE purchase = ? ORDER BY position', [bytesOf(id)])),
      builder: (context, d) {
        final p = d.p;
        if (p == null) return const AreaPage(title: 'Purchase', children: [Note('This purchase is not here any more.')]);
        final status = p['status'] as int;
        final a = s.access;
        final pid = p['id'] as List<int>;
        void step(String key, GeneratedMessage msg, String what, int to, [Map<String, Object?> more = const {}]) =>
            s.sync.act('purchases', key, msg, what: what, local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': to, ...more, 'updated': _now()}));
        return AreaPage(
          title: '${p['number']} · ${p['title']}',
          subtitle: purchaseStep(status),
          action: status == 0 && a.anywhere('purchases', 'submit') ? 'Request' : null,
          onAction: () => step('submit', PurchasesSubmit(id: pid), 'Sent the request', 1),
          asFab: false,
          tools: [
            if (status == 1 && a.anywhere('purchases', 'approve')) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => step('approve', PurchasesApprove(id: pid), 'Approved', 2)),
            if (status == 1 && a.anywhere('purchases', 'reject')) Tip(icon: Icons.close, label: 'Reject', onPressed: () => _reject(context, pid)),
            if (status == 2 && a.anywhere('purchases', 'release')) Tip(icon: Icons.payments_outlined, label: 'Release', primary: true, onPressed: () => _release(context, pid)),
            if (status == 3 && a.anywhere('purchases', 'revise')) Tip(icon: Icons.edit_outlined, label: 'Revise', onPressed: () => step('revise', PurchasesRevise(id: pid), 'Back to a draft', 0)),
            if ((status == 5 || status == 6) && a.anywhere('purchases', 'close')) Tip(icon: Icons.lock_outline, label: 'Close', onPressed: () => _close(context, pid)),
          ],
          children: [
            Group(title: 'Lines', top: 18, children: [
              for (final l in d.lines)
                Item(
                  icon: Icons.checklist,
                  title: '${l['name']} · ${(l['quantity'] as int) / 1000} ${l['unit']}',
                  meta: 'At ${s.cash(l['price'] as int?)} · received ${(l['got'] as int? ?? 0) / 1000}',
                  right: s.cash(((l['quantity'] as int) * (l['price'] as int) / 1000).round()),
                  action: (status == 4 || status == 5) && a.anywhere('deliveries', 'receive') && (l['got'] as int? ?? 0) < (l['quantity'] as int) ? 'Receive' : null,
                  onAction: () => _receive(context, l),
                ),
            ]),
            Group(title: 'Total', top: 18, children: [
              Item(icon: Icons.description_outlined, title: 'Asked for', right: s.cash(p['total'] as int?)),
              if (p['funds'] != null) Item(icon: Icons.payments_outlined, title: 'Paid out', right: s.cash(p['funds'] as int?)),
              if ((p['actual'] as int? ?? 0) > 0) Item(icon: Icons.directions_bus_outlined, title: 'Cost on delivery', right: s.cash(p['actual'] as int?)),
            ]),
          ],
        );
      },
    );
  }

  Future<void> _reject(BuildContext context, List<int> pid) async {
    final s = School.of(context);
    await openForm(context, title: 'Reject request', submit: 'Reject', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
      s.sync.act('purchases', 'reject', PurchasesReject(id: pid, reason: v.text('reason')!), what: 'Rejected the request', local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': 3, 'reason': v.text('reason'), 'updated': _now()}));
    });
  }

  Future<void> _release(BuildContext context, List<int> pid) async {
    final s = School.of(context);
    final expense = newId();
    await openForm(context, title: 'Release funds', intro: 'This posts the expense for the whole amount, once.', submit: 'Release', fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '0', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
    ], onSubmit: (v) async {
      s.sync.act('purchases', 'release', PurchasesRelease(id: pid, expense: expense, method: Int64(int.parse(v.text('method') ?? '0')), reference: v.text('reference')), what: 'Released the funds', local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': 4, 'updated': _now()}));
    });
  }

  Future<void> _receive(BuildContext context, Map<String, Object?> line) async {
    final s = School.of(context);
    final left = ((line['quantity'] as int) - (line['got'] as int? ?? 0)) / 1000;
    final delivery = newId();
    await openForm(context, title: 'Receive ${line['name']}', intro: '$left ${line['unit']} still to come. A part delivery is fine.', submit: 'Receive', fields: [
      FieldSpec('quantity', 'How many came', type: FieldType.number, required: true, value: '$left'),
      FieldSpec('price', 'Price each', type: FieldType.money, value: typedCash(line['price'] as int?)),
    ], onSubmit: (v) async {
      final qty = double.tryParse(v.text('quantity') ?? '');
      if (qty == null || qty <= 0 || qty > left + 1e-9) throw ApiError(0, 'bad_args', 'That is more than was bought.');
      final price = centsOf(v.text('price'));
      s.sync.act('deliveries', 'receive', DeliveriesReceive(id: delivery, need: line['id'] as List<int>, quantity: Int64((qty * 1000).round()), price: price == null ? null : Int64(price), day: Int64(_midnight(_now()))), what: 'Received ${line['name']}',
          local: (l) => upd(l, s.db, 'needs', {'id': line['id'], 'got': (line['got'] as int? ?? 0) + (qty * 1000).round()}));
    });
  }

  Future<void> _close(BuildContext context, List<int> pid) async {
    final s = School.of(context);
    await openForm(context, title: 'Close purchase', intro: 'If it came short or at another price, say why.', submit: 'Close', fields: const [FieldSpec('note', 'Note', max: 300)], onSubmit: (v) async {
      s.sync.act('purchases', 'close', PurchasesClose(id: pid, note: v.text('note')), what: 'Closed the purchase', local: (l) => upd(l, s.db, 'purchases', {'id': pid, 'status': 7, 'updated': _now()}));
    });
  }
}

// ---------- salaries ----------

class SalariesTab extends StatelessWidget {
  const SalariesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> runs, List<Map<String, Object?>> mine, List<Map<String, Object?>> pay})>(
      tables: const {'runs', 'payslips', 'pay', 'staff', 'users'},
      query: (db, s) => (
        runs: db.select('SELECT * FROM runs ORDER BY month DESC'),
        mine: db.select('SELECT p.*, r.month AS month FROM payslips p JOIN runs r ON r.id = p.run WHERE p.user = ? ORDER BY r.month DESC', [s.meBytes]),
        pay: db.select('SELECT pay.*, u.name AS name FROM pay LEFT JOIN users u ON u.id = pay.user ORDER BY u.name'),
      ),
      builder: (context, d) {
        final canRun = s.access.anywhere('runs', 'create');
        if (d.runs.isEmpty && d.mine.isEmpty && d.pay.isEmpty) {
          return EmptyPage(
            icon: Icons.groups_outlined,
            title: 'No salary runs yet',
            body: 'Set each person\'s pay, then make a run for the month. Eduxal records what was paid; it does not send money.',
            addIcon: canRun ? Icons.add : null,
            addLabel: canRun ? 'New run' : null,
            onAdd: canRun ? () => newRun(context) : null,
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.mine.isNotEmpty)
            Group(title: 'My payslips', top: 18, children: [
              for (final m in d.mine) Item(icon: Icons.receipt_outlined, title: monthName(m['month'] as int), meta: 'Basic ${s.cash(m['basic'] as int?)} · allowances ${s.cash(m['allowances'] as int?)} · deductions ${s.cash(m['deductions'] as int?)}', right: s.cash(m['net'] as int?), rightTint: Tint.teal),
            ]),
          if (d.runs.isNotEmpty)
            Group(title: 'Runs', top: 18, children: [
              for (final r in d.runs) Item(icon: Icons.event_note_outlined, title: monthName(r['month'] as int), meta: runStep(r['status']), right: r['total'] == null ? null : s.cash(r['total'] as int?), onTap: s.access.anywhere('runs', 'view') ? () => go(context, RunPage(id: hexOf(r['id']))) : null),
            ]),
          if (d.pay.isNotEmpty || s.access.anywhere('pay', 'set'))
            Group(title: 'Pay setup', top: 18, children: [
              for (final p in d.pay) Item(icon: Icons.person_outline, title: (p['name'] as String?) ?? 'Staff', right: s.cash(p['basic'] as int?), onTap: s.access.anywhere('pay', 'set') ? () => setPay(context, p['user'] as List<int>, (p['name'] as String?) ?? 'Staff', p['basic'] as int?) : null),
              if (s.access.anywhere('pay', 'set')) Item(icon: Icons.add, title: 'Set pay for someone', onTap: () => pickStaff(context)),
            ]),
        ]);
      },
    );
  }
}

String monthName(int m) => '${const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][m % 100]} ${m ~/ 100}';

Future<void> setPay(BuildContext context, List<int> user, String name, int? basic) async {
  final s = School.of(context);
  await openForm(context, title: 'Pay for $name', submit: 'Save', fields: [FieldSpec('basic', 'Basic pay each month', type: FieldType.money, required: true, value: typedCash(basic))], onSubmit: (v) async {
    final b = centsOf(v.text('basic'));
    if (b == null || b < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    s.sync.act('pay', 'set', PaySet(user: user, basic: Int64(b)), what: 'Set pay for $name', local: (l) => l.put('pay', {'user': user, 'basic': b, 'staff': s.meBytes, 'updated': _now()}));
  });
}

Future<void> pickStaff(BuildContext context) async {
  final s = School.of(context);
  final people = s.db.select('SELECT u.id, u.name FROM staff st JOIN users u ON u.id = st.user WHERE st.status = 0 ORDER BY u.name');
  await openForm(context, title: 'Set pay', submit: 'Next', fields: [FieldSpec('who', 'Who', type: FieldType.select, required: true, options: [for (final p in people) (hexOf(p['id']), p['name'] as String)])], onSubmit: (v) async {
    final who = v.text('who')!;
    final name = people.firstWhere((p) => hexOf(p['id']) == who)['name'] as String;
    WidgetsBinding.instance.addPostFrameCallback((_) => setPay(context, bytesOf(who), name, null));
  });
}

Future<void> newRun(BuildContext context) async {
  final s = School.of(context);
  final now = DateTime.now();
  final months = [for (var i = 0; i < 6; i++) (now.year * 100 + now.month) - (i == 0 ? 0 : 0) - 0]..clear();
  for (var i = 0; i < 6; i++) {
    final d = DateTime(now.year, now.month - i);
    months.add(d.year * 100 + d.month);
  }
  final id = newId();
  final ok = await openForm(context, title: 'New salary run', intro: 'One run for each month. Payslips are made from the pay setup.', submit: 'Create', fields: [
    FieldSpec('month', 'Month', type: FieldType.select, required: true, value: '${months.first}', options: [for (final m in months) ('$m', monthName(m))]),
  ], onSubmit: (v) async {
    final m = int.parse(v.text('month')!);
    s.sync.act('runs', 'create', RunsCreate(id: id, month: Int64(m)), what: 'Made the salary run for ${monthName(m)}', local: (l) => l.put('runs', {'id': id, 'month': m, 'status': 0, 'creator': s.meBytes, 'created': _now(), 'total': 0, 'updated': _now()}));
  });
  if (ok) done('Run made.', offline: !s.sync.online);
}

class RunPage extends StatelessWidget {
  const RunPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? r, List<Map<String, Object?>> slips})>(
      tables: const {'runs', 'payslips', 'users'},
      query: (db, s) => (r: db.first('SELECT * FROM runs WHERE id = ?', [bytesOf(id)]), slips: db.select('SELECT p.*, u.name AS name FROM payslips p LEFT JOIN users u ON u.id = p.user WHERE p.run = ? ORDER BY u.name', [bytesOf(id)])),
      builder: (context, d) {
        final r = d.r;
        if (r == null) return const AreaPage(title: 'Salary run', children: [Note('This run is not here any more.')]);
        final status = r['status'] as int;
        final rid = r['id'] as List<int>;
        return AreaPage(
          title: monthName(r['month'] as int),
          subtitle: '${runStep(status)} · ${s.cash(r['total'] as int?)}',
          tools: [
            if (status == 0 && s.access.anywhere('runs', 'approve')) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => s.sync.act('runs', 'approve', RunsApprove(id: rid), what: 'Approved the run', local: (l) => upd(l, s.db, 'runs', {'id': rid, 'status': 1, 'updated': _now()}))),
            if (status == 1 && s.access.anywhere('runs', 'pay')) Tip(icon: Icons.payments_outlined, label: 'Pay', primary: true, onPressed: () => _pay(context, rid)),
          ],
          children: [
            Group(title: 'Payslips', top: 18, children: [for (final p in d.slips) Item(icon: Icons.receipt_outlined, title: (p['name'] as String?) ?? 'Staff', meta: 'Basic ${s.cash(p['basic'] as int?)} + ${s.cash(p['allowances'] as int?)} − ${s.cash(p['deductions'] as int?)}', right: s.cash(p['net'] as int?))]),
            const Note('Eduxal records what was paid. It does not send money, and it works out no tax: deductions are what the school entered.'),
          ],
        );
      },
    );
  }

  Future<void> _pay(BuildContext context, List<int> rid) async {
    final s = School.of(context);
    await openForm(context, title: 'Record payment', intro: 'Say how the school paid. This posts one expense for each payslip.', submit: 'Pay', fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
    ], onSubmit: (v) async {
      s.sync.act('runs', 'pay', RunsPay(id: rid, method: Int64(int.parse(v.text('method') ?? '2')), reference: v.text('reference')), what: 'Recorded the salary payment', local: (l) => upd(l, s.db, 'runs', {'id': rid, 'status': 2, 'paid': _now(), 'updated': _now()}));
    });
  }
}

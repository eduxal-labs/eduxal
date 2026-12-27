// Finance forms beyond expenses and purchases: one person's pay with allowances and deductions, paying one person
// again, and closing or reopening a month or a term. Amounts are typed in shillings and sent as whole cents.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

// ---------- one person's pay ----------

/// Basic pay, allowances (added) and deductions (taken off) for one person. A run copies these when it is made or refreshed.
class PayPage extends StatelessWidget {
  const PayPage({super.key, required this.user, required this.name});
  final List<int> user;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canSet = s.access.anywhere('pay', 'set');
    final canAdjust = s.access.anywhere('adjusts', 'add');
    return SchoolWatch<({Map<String, Object?>? pay, List<Map<String, Object?>> lines})>(
      tables: const {'pay', 'adjusts'},
      query: (db, s) => (pay: db.first('SELECT * FROM pay WHERE user = ?', [user]), lines: db.select('SELECT * FROM adjusts WHERE user = ? ORDER BY kind, name', [user])),
      builder: (context, d) {
        final basic = d.pay?['basic'] as int?;
        final add = d.lines.where((l) => l['kind'] == 0).toList(), cut = d.lines.where((l) => l['kind'] == 1).toList();
        final net = (basic ?? 0) + add.fold<int>(0, (t, l) => t + (l['amount'] as int)) - cut.fold<int>(0, (t, l) => t + (l['amount'] as int));
        return AreaPage(
          title: name,
          subtitle: 'Pay each month',
          tools: [if (canSet) Tip(icon: Icons.edit_outlined, label: 'Basic', onPressed: () => setPay(context, user, name, basic))],
          children: [
            Group(title: 'Pay', top: 18, children: [
              Item(icon: Icons.payments_outlined, title: 'Basic', right: basic == null ? 'Not set' : s.cash(basic), onTap: canSet ? () => setPay(context, user, name, basic) : null),
              Item(icon: Icons.account_balance_wallet_outlined, tint: net > 0 ? Tint.teal : Tint.red, title: 'Pays out', right: s.cash(net)),
            ]),
            _lines(context, s, 'Allowances', 0, add, canAdjust),
            _lines(context, s, 'Deductions', 1, cut, canAdjust),
            const Note('The school enters allowances and deductions. Eduxal works out no tax. A run takes these when it is made or refreshed.'),
          ],
        );
      },
    );
  }

  Widget _lines(BuildContext context, SchoolCtx s, String title, int kind, List<Map<String, Object?>> rows, bool can) {
    if (rows.isEmpty && !can) return const SizedBox.shrink();
    return Group(title: title, top: 18, children: [
      for (final l in rows)
        Item(
          icon: kind == 0 ? Icons.add : Icons.remove_circle_outline,
          tint: kind == 0 ? Tint.teal : Tint.amber,
          title: '${l['name']}',
          right: s.cash(l['amount'] as int?),
          waiting: false,
          onTap: can ? () => _removeAdjust(context, l) : null,
        ),
      if (can) Item(icon: Icons.add, title: kind == 0 ? 'Add allowance' : 'Add deduction', onTap: () => addAdjust(context, user, kind)),
    ]);
  }

  Future<void> _removeAdjust(BuildContext context, Map<String, Object?> l) async {
    final s = School.of(context);
    if (!await confirm(context, title: 'Remove ${l['name']}?', body: 'It stops from the next run.', yes: 'Remove', danger: true)) return;
    s.sync.act('adjusts', 'remove', AdjustsRemove(id: l['id'] as List<int>), what: 'Removed ${l['name']}', local: (c) => c.remove('adjusts', {'id': l['id']}));
    done('Removed.', offline: !s.sync.online);
  }
}

Future<void> addAdjust(BuildContext context, List<int> user, int kind) async {
  final s = School.of(context);
  final id = newId();
  final ok = await openForm(context, title: kind == 0 ? 'Add allowance' : 'Add deduction', submit: 'Add', fields: const [
    FieldSpec('name', 'Name', required: true, max: 60, placeholder: 'For example: Housing'),
    FieldSpec('amount', 'Amount each month', type: FieldType.money, required: true),
  ], onSubmit: (v) async {
    final amount = centsOf(v.text('amount'));
    if (amount == null || amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    s.sync.act('adjusts', 'add', AdjustsAdd(id: id, user: user, kind: Int64(kind), name: v.text('name')!, amount: Int64(amount)), what: 'Added ${v.text('name')}',
        local: (l) => l.put('adjusts', {'id': id, 'user': user, 'kind': kind, 'name': v.text('name'), 'amount': amount, 'created': _now()}));
  });
  if (ok) done('Added.', offline: !s.sync.online);
}

Future<void> setPay(BuildContext context, List<int> user, String name, int? basic) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Pay for $name', submit: 'Save', fields: [FieldSpec('basic', 'Basic pay each month', type: FieldType.money, required: true, value: typedCash(basic))], onSubmit: (v) async {
    final b = centsOf(v.text('basic'));
    if (b == null || b < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    s.sync.act('pay', 'set', PaySet(user: user, basic: Int64(b)), what: 'Set pay for $name', local: (l) => l.put('pay', {'user': user, 'basic': b, 'staff': s.meBytes, 'updated': _now()}));
  });
  if (ok) done('Pay saved.', offline: !s.sync.online);
}

/// Pays one person whose payment was reversed (runs.repay), once.
Future<void> payAgain(BuildContext context, List<int> run, List<int> user, String name) async {
  final s = School.of(context);
  final expense = newId();
  final ok = await openForm(context, title: 'Pay $name again', intro: 'Their payment was reversed. This posts one new expense for their payslip alone.', submit: 'Pay', fields: [
    FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
    const FieldSpec('reference', 'Reference', max: 80),
  ], onSubmit: (v) async {
    s.sync.act('runs', 'repay', RunsRepay(id: run, user: user, expense: expense, method: Int64(int.parse(v.text('method') ?? '2')), reference: v.text('reference')), what: 'Paid $name again',
        local: (l) => upd(l, s.db, 'payslips', {'run': run, 'user': user, 'expense': expense}, pk: const ['run', 'user']));
  });
  if (ok) done('Paid again.', offline: !s.sync.online);
}

// ---------- closing months and terms ----------

/// Closed months and terms. A closed period takes no new posting; reopening says why and is kept.
class ClosingsPage extends StatelessWidget {
  const ClosingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canClose = s.access.anywhere('closings', 'close');
    final canReopen = s.access.anywhere('closings', 'reopen');
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'closings', 'terms', 'users'},
      query: (db, s) => db.select('''SELECT c.*, t.name AS tname, u.name AS cname FROM closings c LEFT JOIN terms t ON t.id = c.term LEFT JOIN users u ON u.id = c.closer
          ORDER BY c.closed DESC'''),
      builder: (context, rows) => AreaPage(
        title: 'Closed months',
        subtitle: 'Nothing new is posted in a closed month or term',
        action: canClose ? 'Close' : null,
        onAction: () => closePeriod(context),
        children: [
          if (rows.isEmpty)
            EmptyPage(icon: Icons.lock_outline, title: 'Nothing closed yet', body: 'Close a month when its books are checked. Nothing can be posted in it after.', addIcon: canClose ? Icons.add : null, addLabel: canClose ? 'Close' : null, onAdd: canClose ? () => closePeriod(context) : null)
          else
            Group(title: 'Periods', top: 18, children: [
              for (final c in rows)
                Item(
                  icon: c['reopened'] == null ? Icons.lock_outline : Icons.history,
                  tint: c['reopened'] == null ? Tint.ink : Tint.muted,
                  title: c['kind'] == 0 ? '${c['tname'] ?? 'Term'}' : monthName((c['month'] as int?) ?? 0),
                  meta: c['reopened'] == null ? 'Closed ${when(c['closed'] as int?)}${c['cname'] == null ? '' : ' by ${c['cname']}'}' : 'Reopened ${when(c['reopened'] as int?)} · ${c['reason'] ?? ''}',
                  action: c['reopened'] == null && canReopen ? 'Reopen' : null,
                  onAction: () => reopenPeriod(context, c),
                ),
            ]),
        ],
      ),
    );
  }
}

Future<void> closePeriod(BuildContext context) async {
  final s = School.of(context);
  final now = DateTime.now();
  final months = [for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i)].map((d) => d.year * 100 + d.month).toList();
  final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts DESC');
  final id = newId();
  final ok = await openForm(context, title: 'Close', intro: 'After this, nothing can be posted in it until it is reopened.', submit: 'Close', fields: [
    FieldSpec('what', 'Close a', type: FieldType.select, required: true, value: 'm:${months.first}', options: [for (final m in months) ('m:$m', monthName(m)), for (final t in terms) ('t:${hexOf(t['id'])}', '${t['name']} (term)')]),
  ], onSubmit: (v) async {
    final w = v.text('what')!;
    final month = w.startsWith('m:');
    s.sync.act('closings', 'close', ClosingsClose(id: id, kind: Int64(month ? 1 : 0), term: month ? null : bytesOf(w.substring(2)), month: month ? Int64(int.parse(w.substring(2))) : null), what: 'Closed ${month ? monthName(int.parse(w.substring(2))) : 'the term'}',
        local: (l) => l.put('closings', {'id': id, 'kind': month ? 1 : 0, 'term': month ? null : bytesOf(w.substring(2)), 'month': month ? int.parse(w.substring(2)) : null, 'closed': _now(), 'closer': s.meBytes}));
  });
  if (ok) done('Closed.', offline: !s.sync.online);
}

Future<void> reopenPeriod(BuildContext context, Map<String, Object?> c) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Reopen', intro: 'Say why. The reason is kept.', submit: 'Reopen', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('closings', 'reopen', ClosingsReopen(id: c['id'] as List<int>, reason: v.text('reason')!), what: 'Reopened a closed period',
        local: (l) => upd(l, s.db, 'closings', {'id': c['id'], 'reopened': _now(), 'reopener': s.meBytes, 'reason': v.text('reason')}));
  });
  if (ok) done('Reopened.', offline: !s.sync.online);
}

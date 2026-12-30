// Finance forms beyond expenses and purchases: paying one person again, and closing or reopening a month or a term. Amounts are typed in shillings and sent as whole cents.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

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
            ManagedList<Map<String, Object?>>(
              id: 'closed-periods',
              what: 'periods',
              specs: [
                const FilterSpec('state', 'State', [('closed', 'Closed'), ('reopened', 'Reopened')]),
                const FilterSpec('kind', 'Kind', [('0', 'Terms'), ('1', 'Months')]),
              ],
              rowsFor: (f) => [
                for (final c in rows)
                  if ((f['state'] == null || (f['state'] == 'reopened') == (c['reopened'] != null)) && (f['kind'] == null || '${c['kind']}' == f['kind'])) c,
              ],
              keyOf: (c) => hexOf(c['id']),
              builder: (context, shown, sel) => Group(title: 'Periods', top: 18, children: [
                for (final c in shown)
                  Item(
                    icon: c['reopened'] == null ? Icons.lock_outline : Icons.history,
                    tint: c['reopened'] == null ? Tint.ink : Tint.muted,
                    title: c['kind'] == 0 ? '${c['tname'] ?? 'Term'}' : monthName((c['month'] as int?) ?? 0),
                    meta: c['reopened'] == null ? 'Closed ${when(c['closed'] as int?)}${c['cname'] == null ? '' : ' by ${c['cname']}'}' : 'Reopened ${when(c['reopened'] as int?)} · ${c['reason'] ?? ''}',
                    action: c['reopened'] == null && canReopen ? 'Reopen' : null,
                    onAction: () => reopenPeriod(context, c),
                  ),
              ]),
            ),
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

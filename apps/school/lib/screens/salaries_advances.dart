// Advances on pay. A staff member asks (an amount, a reason, over how many months); finance approves (it may lower the amount or change the months, and
// says why) or refuses with a reason, then records the payment out. The runs take it back, month by month, until it is finished.
// The server holds every rule: nobody approves or pays their own, the limit, one open request each. This screen shows what the school answers.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'salary_data.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

// ---------- the Advances tab of Salaries ----------

class AdvancesTab extends StatelessWidget {
  const AdvancesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> rows, PayRules rules})>(
      tables: const {'advances', 'users', 'staff', 'payrules'},
      query: (db, s) => (
        rows: db.select('''SELECT a.*, u.name AS name, st.status AS sstatus FROM advances a LEFT JOIN users u ON u.id = a.user LEFT JOIN staff st ON st.user = a.user ORDER BY a.created DESC'''),
        rules: PayRules.of(db),
      ),
      builder: (context, d) {
        // Someone who left with an advance still outstanding.
        final owing = [for (final a in d.rows) if (a['status'] == 2 && (a['left'] as int) > 0 && a['sstatus'] == 2) a];
        final canRules = s.access.anywhere('payrules', 'set');
        var paidOut = 0, owed = 0;
        for (final a in d.rows) {
          if (a['status'] == 2 || a['status'] == 5) {
            paidOut += a['amount'] as int;
            owed += a['left'] as int;
          }
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (owing.isNotEmpty)
            Group(title: 'Left with an advance outstanding', top: 18, children: [
              for (final a in owing)
                Item(
                  key: ValueKey('owing-${hexOf(a['id'])}'),
                  icon: Icons.warning_amber_rounded,
                  leading: userFace(a['user'], a['name']),
                  tint: Tint.red,
                  title: '${a['name'] ?? 'Someone'} left the school',
                  meta: '${s.cash(a['left'] as int?)} of ${s.cash(a['amount'] as int?)} is still to be recovered. Runs no longer include them.',
                  onTap: () => go(context, AdvancePage(id: hexOf(a['id']))),
                ),
            ]),
          if (d.rows.any((a) => a['status'] == 2 || a['status'] == 5))
            Group(title: 'The books', top: 18, children: [
              Item(key: const Key('advances-out'), icon: Icons.payments_outlined, title: 'Paid out as advances', meta: 'Under Advances in Expenses', right: s.cash(paidOut)),
              Item(key: const Key('advances-back'), icon: Icons.undo, title: 'Taken back from pay', meta: 'Not an expense: it makes the next salaries smaller', right: s.cash(paidOut - owed)),
              Item(key: const Key('advances-left'), icon: Icons.hourglass_empty, tint: owed > 0 ? Tint.amber : Tint.teal, title: 'Still to be taken back', right: s.cash(owed)),
            ]),
          if (d.rows.isNotEmpty)
            ManagedList<Map<String, Object?>>(
              id: 'advances',
              what: 'advances',
              specs: [
                FilterSpec('state', 'State', [for (final g in advanceGroups) (g, g)]),
                FilterSpec('who', 'Who', [for (final n in {for (final a in d.rows) '${a['name'] ?? 'Staff'}'}.toList()..sort()) (n, n)]),
              ],
              rowsFor: (f) => [
                for (final a in d.rows)
                  if ((f['state'] == null || advanceState(a) == f['state']) && (f['who'] == null || '${a['name'] ?? 'Staff'}' == f['who'])) a,
              ],
              keyOf: (a) => hexOf(a['id']),
              builder: (context, shown, sel) {
                final by = {for (final g in advanceGroups) g: <Map<String, Object?>>[]};
                for (final a in shown) {
                  by[advanceState(a)]?.add(a);
                }
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final g in advanceGroups)
                    if (by[g]!.isNotEmpty)
                      Group(title: '$g · ${by[g]!.length}', top: 18, children: [
                        for (final a in by[g]!)
                          Item(
                            key: ValueKey('advance-${hexOf(a['id'])}'),
                            icon: Icons.request_quote_outlined,
                            leading: userFace(a['user'], a['name']),
                            tint: g == 'Refused' ? Tint.muted : Tint.ink,
                            title: '${a['name'] ?? 'Staff'} · ${s.cash(a['amount'] as int?)}',
                            meta: '${a['reason']} · over ${a['months']} months${a['status'] == 2 ? ' · ${s.cash(a['left'] as int?)} left' : ''}',
                            onTap: () => go(context, AdvancePage(id: hexOf(a['id']))),
                          ),
                      ]),
                ]);
              },
            ),
          if (d.rows.isEmpty)
            EmptyPage(icon: Icons.request_quote_outlined, title: 'No advances yet', body: 'Staff ask for an advance on their own Pay tab in Finance. You see each request here, approve or refuse it, and pay it out. The runs take it back.'),
          Group(title: 'The school\'s limits', top: 18, children: [
            Item(
              key: const Key('advance-limits'),
              icon: Icons.tune,
              title: 'Up to ${d.rules.capWords} outstanding',
              meta: '${d.rules.open == 1 ? 'One open request' : '${d.rules.open} open requests'} each · repaid over up to ${d.rules.months} months',
              chevron: canRules,
              onTap: canRules ? () => editRules(context, d.rules) : null,
            ),
          ]),
        ]);
      },
    );
  }
}

Future<void> editRules(BuildContext context, PayRules now) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Limits for advances', intro: 'What a person may owe the school in advances at one time, how many requests they may have open, and the longest repayment.', submit: 'Save', fields: [
    FieldSpec('cap', 'Most outstanding, as a percentage of one month\'s basic pay', type: FieldType.number, required: true, value: '${now.cap}'),
    FieldSpec('open', 'Open requests each', type: FieldType.number, required: true, value: '${now.open}'),
    FieldSpec('months', 'Longest repayment, in months', type: FieldType.number, required: true, value: '${now.months}'),
  ], onSubmit: (v) async {
    final cap = int.tryParse(v.text('cap') ?? ''), open = int.tryParse(v.text('open') ?? ''), months = int.tryParse(v.text('months') ?? '');
    if (cap == null || cap < 0 || cap > 1000) throw ApiError(0, 'cap_invalid', 'The percentage is from 0 to 1000.');
    if (open == null || open < 1 || open > 10) throw ApiError(0, 'open_invalid', 'Open requests are from 1 to 10.');
    if (months == null || months < 1 || months > 36) throw ApiError(0, 'months_invalid', 'Months are from 1 to 36.');
    final id = bytesOf(s.id);
    s.sync.act('payrules', 'set', PayrulesSet(cap: Int64(cap), open: Int64(open), months: Int64(months)), what: 'Set the limits for advances', local: (l) => l.put('payrules', {'id': id, 'cap': cap, 'open': open, 'months': months, 'staff': s.meBytes, 'updated': _now()}));
  });
  if (ok) done('Limits saved.', offline: !s.sync.online);
}

// ---------- one advance ----------

class AdvancePage extends StatelessWidget {
  const AdvancePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? a, List<Map<String, Object?>> recs})>(
      tables: const {'advances', 'recoveries', 'runs', 'users', 'staff'},
      query: (db, s) => (
        a: db.first('''SELECT a.*, u.name AS name, st.status AS sstatus, ap.name AS approver_name, py.name AS payer_name FROM advances a LEFT JOIN users u ON u.id = a.user LEFT JOIN staff st ON st.user = a.user
            LEFT JOIN users ap ON ap.id = a.approver LEFT JOIN users py ON py.id = a.payer WHERE a.id = ?''', [bytesOf(id)]),
        recs: db.select('SELECT rc.*, r.month AS month, r.status AS rstatus FROM recoveries rc JOIN runs r ON r.id = rc.run WHERE rc.advance = ? ORDER BY r.month', [bytesOf(id)]),
      ),
      builder: (context, d) {
        final a = d.a;
        if (a == null) return const AreaPage(title: 'Advance', children: [Note('This advance is not here any more.')]);
        final status = a['status'] as int;
        final name = (a['name'] as String?) ?? 'Staff';
        final aid = a['id'] as List<int>;
        final canApprove = status == 0 && s.access.anywhere('advances', 'approve');
        final canRefuse = (status == 0 || status == 1) && s.access.anywhere('advances', 'refuse');
        final canPay = status == 1 && s.access.anywhere('advances', 'pay');
        final left = a['sstatus'] == 2;
        return AreaPage(
          title: name,
          subtitle: '${advanceState(a)} · ${s.cash(a['amount'] as int?)}',
          tools: [
            if (canApprove) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => approveAdvance(context, a)),
            if (canPay) Tip(icon: Icons.payments_outlined, label: 'Pay out', primary: true, onPressed: () => payAdvance(context, a)),
            if (canRefuse) Tip(icon: Icons.block, label: 'Refuse', onPressed: () => refuseAdvance(context, a)),
          ],
          children: [
            if (left && status == 2 && (a['left'] as int) > 0)
              Padding(padding: const EdgeInsets.only(top: 14), child: Note('$name left the school with ${s.cash(a['left'] as int?)} of this advance still to be recovered. Salary runs no longer include them.', tint: Tint.red, icon: Icons.warning_amber_rounded)),
            Group(title: 'The request', top: 18, children: [
              Item(icon: Icons.request_quote_outlined, title: 'Asked for', right: s.cash(a['asked'] as int?)),
              if (a['asked'] != a['amount']) Item(icon: Icons.edit_outlined, tint: Tint.amber, title: 'Agreed', right: s.cash(a['amount'] as int?), meta: 'Finance changed the amount or the months'),
              Item(icon: Icons.event_repeat_outlined, title: 'Taken back over', right: '${a['months']} months'),
              Item(icon: Icons.notes_outlined, title: 'Reason', meta: '${a['reason']}'),
              if ((a['note'] as String?) != null) Item(icon: Icons.chat_bubble_outline, title: status == 3 ? 'Why it was refused' : 'Finance\'s note', meta: '${a['note']}'),
            ]),
            Group(title: 'Where it stands', top: 18, children: [
              Item(icon: Icons.flag_outlined, title: advanceState(a)),
              if (a['approver_name'] != null) Item(icon: Icons.how_to_reg_outlined, title: status == 3 ? 'Refused by' : 'Approved by', right: '${a['approver_name']}', meta: when(a['approved'] as int?)),
              if (a['payer_name'] != null) Item(icon: Icons.payments_outlined, title: 'Paid out by', right: '${a['payer_name']}', meta: '${when(a['paid'] as int?)} · ${payMethod(a['method'])}${a['reference'] != null ? ' · ${a['reference']}' : ''}'),
              if (status == 2 || status == 5) Item(icon: Icons.account_balance_wallet_outlined, tint: (a['left'] as int) == 0 ? Tint.teal : Tint.amber, title: 'Still to be recovered', right: s.cash(a['left'] as int?)),
            ]),
            if (d.recs.isNotEmpty)
              Group(title: 'Taken from pay', top: 18, children: [
                for (final r in d.recs)
                  Item(
                    icon: Icons.event_note_outlined,
                    title: monthName(r['month'] as int),
                    meta: '${runStep(r['rstatus'])}${(r['due'] as int) > (r['amount'] as int) ? ' · ${s.cash(r['due'] as int?)} was due, the rest waits' : ''}',
                    right: s.cash(r['amount'] as int?),
                  ),
              ]),
            if (status == 0 && listEq(a['user'] as List<int>, s.meBytes)) Padding(padding: const EdgeInsets.only(top: 14), child: const Note('Someone else must approve this: nobody approves their own advance.', tint: Tint.muted)),
            if (aid.isEmpty) const SizedBox.shrink(),
          ],
        );
      },
    );
  }
}

bool listEq(List<int> a, List<int> b) => a.length == b.length && Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

Future<void> approveAdvance(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final rules = PayRules.of(s.db);
  final ok = await openForm(
    context,
    title: 'Approve the advance',
    intro: 'You may lower the amount or change the months. If you do, say why.',
    submit: 'Approve',
    fields: [
      FieldSpec('amount', 'Amount', type: FieldType.money, required: true, value: typedCash(a['amount'] as int?)),
      FieldSpec('months', 'Months to take it back', type: FieldType.number, required: true, value: '${a['months']}'),
      const FieldSpec('note', 'Note', max: 300, placeholder: 'Needed when the amount or months change'),
    ],
    onSubmit: (v) async {
      final amount = centsOf(v.text('amount')), months = int.tryParse(v.text('months') ?? '');
      if (amount == null || amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
      if (amount > (a['asked'] as int)) throw ApiError(0, 'amount_too_high', 'The amount can be lowered, not raised. They asked for ${s.cash(a['asked'] as int?)}.');
      if (months == null || months < 1 || months > rules.months) throw ApiError(0, 'months_invalid', 'Months are from 1 to ${rules.months}.');
      final changed = amount != a['amount'] || months != a['months'];
      if (changed && v.text('note') == null) throw ApiError(0, 'note_required', 'Say why the amount or the months were changed.');
      s.sync.act(
        'advances',
        'approve',
        AdvancesApprove(id: a['id'] as List<int>, amount: Int64(amount), months: Int64(months), note: v.text('note')),
        what: 'Approved the advance for ${a['name']}',
        local: (l) => upd(l, s.db, 'advances', {'id': a['id'], 'status': 1, 'amount': amount, 'months': months, 'note': v.text('note'), 'approver': s.meBytes, 'approved': _now(), 'updated': _now()}),
      );
    },
  );
  if (ok) done('Approved. Now it can be paid out.', offline: !s.sync.online);
}

Future<void> refuseAdvance(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Refuse the advance', intro: 'They are told, with your reason.', submit: 'Refuse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('advances', 'refuse', AdvancesRefuse(id: a['id'] as List<int>, reason: v.text('reason')!), what: 'Refused the advance for ${a['name']}',
        local: (l) => upd(l, s.db, 'advances', {'id': a['id'], 'status': 3, 'note': v.text('reason'), 'approver': s.meBytes, 'approved': _now(), 'updated': _now()}));
  });
  if (ok) done('Refused.', offline: !s.sync.online);
}

Future<void> payAdvance(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final expense = newId();
  final ok = await openForm(
    context,
    title: 'Pay out ${s.cash(a['amount'] as int?)}',
    intro: 'Say how the school paid ${a['name']}. This posts one expense, under Advances. The runs take it back from their pay.',
    submit: 'Pay out',
    fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '1', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
    ],
    onSubmit: (v) async {
      final method = int.parse(v.text('method') ?? '1');
      s.sync.act(
        'advances',
        'pay',
        AdvancesPay(id: a['id'] as List<int>, expense: expense, method: Int64(method), reference: v.text('reference')),
        what: 'Paid out the advance for ${a['name']}',
        local: (l) => upd(l, s.db, 'advances', {'id': a['id'], 'status': 2, 'payer': s.meBytes, 'paid': _now(), 'method': method, 'reference': v.text('reference'), 'expense': expense, 'left': a['amount'], 'updated': _now()}),
      );
    },
  );
  if (ok) done('Paid out.', offline: !s.sync.online);
}

// ---------- a staff member's own advance ----------

/// Ask for an advance on your own pay. Says first, before asking the school, when pay is not set, a request is already open, or the amount is over the limit.
Future<void> requestAdvance(BuildContext context) async {
  final s = School.of(context);
  final room = AdvanceRoom.of(s.db, s.meBytes);
  if (room.basic == null) {
    await inform(context, title: 'Your pay is not set yet', body: 'An advance is worked out from your pay. Ask the school to set it first.');
    return;
  }
  if (room.open >= room.rules.open) {
    await inform(context, title: 'You have a request open', body: room.rules.open == 1 ? 'You can have one request open at a time. Wait until it is paid out, or withdraw it, then ask again.' : 'You can have ${room.rules.open} requests open at a time.');
    return;
  }
  if (room.free <= 0) {
    await inform(context, title: 'Nothing more to ask for', body: 'The school allows ${s.cash(room.limit)} outstanding at a time (${room.rules.capWords}), and you owe ${s.cash(room.owed)} already.');
    return;
  }
  if (!context.mounted) return;
  final id = newId();
  final ok = await openForm(
    context,
    title: 'Ask for an advance',
    intro: 'You can ask for up to ${s.cash(room.free)} now. It is taken back from your pay over the months you choose.',
    submit: 'Ask',
    fields: [
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      FieldSpec('months', 'Pay it back over', type: FieldType.select, required: true, value: '${room.rules.months < 3 ? room.rules.months : 3}', options: [for (var m = 1; m <= room.rules.months; m++) ('$m', m == 1 ? '1 month' : '$m months')]),
      const FieldSpec('reason', 'Why', required: true, max: 300),
    ],
    onSubmit: (v) async {
      final amount = centsOf(v.text('amount'));
      if (amount == null || amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
      if (amount > room.free) throw ApiError(0, 'over_limit', 'The most you can ask for now is ${s.cash(room.free)}. The school allows ${s.cash(room.limit)} outstanding at a time (${room.rules.capWords}).');
      final months = int.parse(v.text('months') ?? '1');
      s.sync.act(
        'advances',
        'request',
        AdvancesRequest(id: id, amount: Int64(amount), months: Int64(months), reason: v.text('reason')!),
        what: 'Asked for an advance of ${s.cash(amount)}',
        local: (l) => l.put('advances', {'id': id, 'user': s.meBytes, 'asked': amount, 'amount': amount, 'months': months, 'reason': v.text('reason'), 'status': 0, 'left': 0, 'created': _now(), 'updated': _now()}),
      );
    },
  );
  if (ok) done('Asked. You are told when it is approved or refused.', offline: !s.sync.online);
}

Future<void> withdrawAdvance(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Withdraw this request?', body: 'You can ask again afterwards.', yes: 'Withdraw', danger: true)) return;
  s.sync.act('advances', 'withdraw', AdvancesWithdraw(id: a['id'] as List<int>), what: 'Withdrew the advance request', local: (l) => upd(l, s.db, 'advances', {'id': a['id'], 'status': 4, 'updated': _now()}));
  done('Withdrawn.', offline: !s.sync.online);
}

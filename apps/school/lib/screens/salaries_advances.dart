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
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import '../data/dispute_data.dart';
import 'disputes.dart' show HoldNote;
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'loan_data.dart';
import 'loans.dart' show overGroup;
import 'payouts.dart' show payAdvance;
import 'reference_guard.dart';
import 'salary_data.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

// ---------- the Advances tab of Salaries ----------

class AdvancesTab extends StatelessWidget {
  const AdvancesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> rows, PayRules rules, Map<String, Map<String, Object?>> overs, Map<String, Map<String, Object?>> holds})>(
      tables: const {'advances', 'users', 'staff', 'payrules', 'overs', 'disputes'},
      query: (db, s) => (
        holds: onHold(db),
        overs: oversByRef(db),
        rows: db.select('''SELECT a.*, u.name AS name, st.status AS sstatus FROM advances a LEFT JOIN users u ON u.id = a.user LEFT JOIN staff st ON st.user = a.user ORDER BY a.created DESC'''),
        rules: PayRules.of(db),
      ),
      builder: (context, d) {
        final groups = {for (final g in advanceGroups) g: <Map<String, Object?>>[]};
        for (final a in d.rows) {
          final g = advanceState(a);
          groups[g]?.add(a);
        }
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
          for (final g in advanceGroups)
            if (groups[g]!.isNotEmpty)
              Group(title: '$g · ${groups[g]!.length}', top: 18, children: [
                for (final a in groups[g]!)
                  Item(
                    key: ValueKey('advance-${hexOf(a['id'])}'),
                    icon: Icons.request_quote_outlined,
                    tint: g == 'Refused' ? Tint.muted : Tint.ink,
                    title: '${a['name'] ?? 'Staff'} · ${s.cash(a['amount'] as int?)}',
                    tag: d.holds.containsKey(hexOf(a['id'])) ? onHoldWords : (d.overs.containsKey(hexOf(a['id'])) ? 'Over limit' : null),
                    tagTint: Tint.amber,
                    meta: '${a['reason']} · over ${a['months']} months${a['status'] == 2 ? ' · ${s.cash(a['left'] as int?)} left' : ''}',
                    onTap: () => go(context, AdvancePage(id: hexOf(a['id']))),
                  ),
              ]),
          if (d.rows.isEmpty)
            EmptyPage(icon: Icons.request_quote_outlined, title: 'No advances yet', body: 'Staff ask for an advance on their own Pay page. You see each request here, approve or refuse it, and pay it out. The runs take it back.'),
          Group(title: 'The school\'s limits', top: 18, children: [
            Item(
              key: const Key('advance-limits'),
              icon: Icons.tune,
              title: 'Limit: ${d.rules.capWords} outstanding',
              meta: 'A soft limit: more can be asked for, and finance must give a reason to approve it. ${d.rules.open == 1 ? 'One open request' : '${d.rules.open} open requests'} each · repaid over up to ${d.rules.months} months',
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
    return SchoolWatch<({Map<String, Object?>? a, List<Map<String, Object?>> recs, Map<String, Object?>? over, Map<String, Object?>? hold})>(
      tables: const {'advances', 'recoveries', 'runs', 'users', 'staff', 'overs', 'disputes'},
      query: (db, s) => (
        hold: holdOf(db, bytesOf(id)),
        over: overOf(db, bytesOf(id)),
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
          subtitle: '${advanceState(a)} · ${s.cash(a['amount'] as int?)}${d.over != null ? ' · Over limit' : ''}',
          tools: [
            if (canApprove) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => go(context, AdvanceApprovePage(id: id))),
            if (canPay) Tip(icon: Icons.payments_outlined, label: 'Pay', primary: true, onPressed: () => payAdvance(context, a)),
            if (canRefuse) Tip(icon: Icons.block, label: 'Refuse', onPressed: () => refuseAdvance(context, a)),
          ],
          children: [
            if (d.hold != null) HoldNote(hold: d.hold!, mine: listEq(a['user'] as List<int>, s.meBytes)),
            if (left && status == 2 && (a['left'] as int) > 0)
              Padding(padding: const EdgeInsets.only(top: 14), child: Note('$name left the school with ${s.cash(a['left'] as int?)} of this advance still to be recovered. Salary runs no longer include them.', tint: Tint.red, icon: Icons.warning_amber_rounded)),
            if (d.over != null) overGroup(s, AdvanceRoom.of(s.db, a['user'] as List<int>).check(a['amount'] as int), PayRules.of(s.db).capWords, record: d.over, title: 'Approved over the limit'),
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

/// Approving: the amount and months may be lowered (and then a note is needed). When the new total would be over the limit, the numbers are shown first and a reason is needed.
class AdvanceApprovePage extends StatefulWidget {
  const AdvanceApprovePage({super.key, required this.id});
  final String id;
  @override
  State<AdvanceApprovePage> createState() => _AdvanceApproveState();
}

class _AdvanceApproveState extends State<AdvanceApprovePage> {
  final _amount = TextEditingController();
  final _months = TextEditingController();
  final _note = TextEditingController();
  final _over = TextEditingController();
  Map<String, Object?> _a = const {};
  bool _ready = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    _a = s.db.first('SELECT a.*, u.name AS name FROM advances a LEFT JOIN users u ON u.id = a.user WHERE a.id = ?', [bytesOf(widget.id)]) ?? {};
    if (_a.isEmpty) return;
    _amount.text = typedCash(_a['amount'] as int?);
    _months.text = '${_a['months']}';
  }

  @override
  void dispose() {
    _amount.dispose();
    _months.dispose();
    _note.dispose();
    _over.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (_a.isEmpty) return const AreaPage(title: 'Advance', children: [Note('This advance is not here any more.')]);
    final room = AdvanceRoom.of(s.db, _a['user'] as List<int>);
    final amount = centsOf(_amount.text.trim());
    final check = amount == null || amount < 1 || room.basic == null ? null : room.check(amount);
    return AreaPage(
      title: 'Approve the advance',
      subtitle: '${_a['name'] ?? 'Staff'} · asked for ${s.cash(_a['asked'] as int?)}',
      action: 'Approve',
      asFab: false,
      onAction: _send,
      children: [
        const SizedBox(height: 14),
        const Note('You may lower the amount or change the months. If you do, say why.', icon: Icons.fact_check_outlined),
        const SizedBox(height: 16),
        Field(label: 'Amount', child: TextField(key: const Key('approve-amount'), controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Amount', prefix: s.currency), onChanged: (_) => setState(() => _error = null))),
        Field(label: 'Months to take it back', child: TextField(key: const Key('approve-months'), controller: _months, keyboardType: TextInputType.number, decoration: box(hint: 'Months'), onChanged: (_) => setState(() => _error = null))),
        Field(label: 'Note', hint: 'Needed when the amount or months change', child: TextField(key: const Key('approve-note'), controller: _note, maxLength: 300, decoration: box(hint: 'Note'), onChanged: (_) => setState(() => _error = null))),
        if (check != null && check.isOver) ...[
          overGroup(s, check, room.rules.capWords),
          const SizedBox(height: 10),
          const Note('This is over the limit. You can still approve it, but you must say why. The reason is kept with the advance and shows as "Over limit".', tint: Tint.amber, icon: Icons.warning_amber_rounded),
          const SizedBox(height: 12),
          Field(label: 'Why it is approved over the limit', child: TextField(key: const Key('approve-over'), controller: _over, maxLength: 300, decoration: box(hint: 'Reason'), onChanged: (_) => setState(() => _error = null))),
        ] else if (check != null)
          Group(title: 'The limit', top: 0, children: [Item(key: const Key('within-limit'), icon: Icons.check_circle_outline, tint: Tint.teal, title: 'Within the limit', meta: '${s.cash(check.after)} of ${s.cash(check.limit)} (${room.rules.capWords}) would be outstanding.')]),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      ],
    );
  }

  void _send() {
    final s = School.of(context);
    final rules = PayRules.of(s.db);
    final room = AdvanceRoom.of(s.db, _a['user'] as List<int>);
    final amount = centsOf(_amount.text.trim()), months = int.tryParse(_months.text.trim());
    if (amount == null || amount < 1) return setState(() => _error = 'Type an amount above zero.');
    if (amount > (_a['asked'] as int)) return setState(() => _error = 'The amount can be lowered, not raised. They asked for ${s.cash(_a['asked'] as int?)}.');
    if (months == null || months < 1 || months > rules.months) return setState(() => _error = 'Months are from 1 to ${rules.months}.');
    final note = _note.text.trim();
    if ((amount != _a['amount'] || months != _a['months']) && note.isEmpty) return setState(() => _error = 'Say why the amount or the months were changed.');
    final check = room.basic == null ? null : room.check(amount);
    final why = _over.text.trim();
    if (check != null && check.isOver && why.isEmpty) return setState(() => _error = 'This is over the limit. Say why it is approved anyway.');
    final id = _a['id'] as List<int>;
    s.sync.act(
      'advances',
      'approve',
      AdvancesApprove(id: id, amount: Int64(amount), months: Int64(months), note: note.isEmpty ? null : note, over: check != null && check.isOver ? why : null),
      what: 'Approved the advance for ${_a['name']}',
      local: (l) {
        upd(l, s.db, 'advances', {'id': id, 'status': 1, 'amount': amount, 'months': months, 'note': note.isEmpty ? null : note, 'approver': s.meBytes, 'approved': _now(), 'updated': _now()});
        if (check != null && check.isOver) l.put('overs', {'ref': id, 'kind': 0, 'limit': check.limit, 'before': check.before, 'after': check.after, 'over': check.over, 'reason': why, 'staff': s.meBytes, 'created': _now()});
      },
    );
    done('Approved. Now it can be paid out.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

Future<void> refuseAdvance(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Refuse the advance', intro: 'They are told, with your reason.', submit: 'Refuse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('advances', 'refuse', AdvancesRefuse(id: a['id'] as List<int>, reason: v.text('reason')!), what: 'Refused the advance for ${a['name']}',
        local: (l) => upd(l, s.db, 'advances', {'id': a['id'], 'status': 3, 'note': v.text('reason'), 'approver': s.meBytes, 'approved': _now(), 'updated': _now()}));
  });
  if (ok) done('Refused.', offline: !s.sync.online);
}

Future<void> payAdvanceByHand(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final guard = ReferenceGuard();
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
      guard.check(v.text('reference'));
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

/// Ask for an advance on your own pay. Says first, before the form, when pay is not set or a request is already open. More than the limit may be asked for: the form says so, plainly.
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
  if (!context.mounted) return;
  await go(context, const AdvanceRequestPage());
}

class AdvanceRequestPage extends StatefulWidget {
  const AdvanceRequestPage({super.key});
  @override
  State<AdvanceRequestPage> createState() => _AdvanceRequestState();
}

class _AdvanceRequestState extends State<AdvanceRequestPage> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  int _months = 3;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final room = AdvanceRoom.of(s.db, s.meBytes);
    final amount = centsOf(_amount.text.trim());
    final check = amount == null || amount < 1 ? null : room.check(amount);
    final most = room.rules.months;
    return AreaPage(
      title: 'Ask for an advance',
      subtitle: room.free > 0 ? 'Up to ${s.cash(room.free)} now' : 'Over the limit already',
      action: 'Ask',
      asFab: false,
      onAction: _send,
      children: [
        const SizedBox(height: 14),
        Note(room.free > 0 ? 'You can ask for up to ${s.cash(room.free)} now. It is taken back from your pay over the months you choose.' : 'The school allows ${s.cash(room.limit)} outstanding at a time (${room.rules.capWords}) and you owe ${s.cash(room.owed)} already. You can still ask: finance decides, and says why if it is over the limit.', tint: room.free > 0 ? Tint.teal : Tint.amber),
        const SizedBox(height: 16),
        Field(label: 'Amount', child: TextField(key: const Key('advance-amount'), controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Amount', prefix: s.currency), onChanged: (_) => setState(() => _error = null))),
        if (check == null || !check.isOver) const SizedBox.shrink(key: Key('no-over-limit')) else
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Note(key: const Key('over-limit-note'), 'This is above the limit. The limit is ${s.cash(check.limit)} (${room.rules.capWords}). ${s.cash(check.before)} is outstanding now, so with this one it would be ${s.cash(check.after)}: ${s.cash(check.over)} over. You can still ask. Finance sees this and must give a reason to approve it.', tint: Tint.amber, icon: Icons.warning_amber_rounded),
          ),
        Field(
          label: 'Pay it back over',
          child: DropdownButtonFormField<int>(key: const Key('advance-months'), initialValue: _months > most ? most : _months, isExpanded: true, decoration: box(hint: ''), items: [for (var m = 1; m <= most; m++) DropdownMenuItem(value: m, child: Text(m == 1 ? '1 month' : '$m months'))], onChanged: (v) => setState(() => _months = v ?? _months)),
        ),
        Field(label: 'Why', child: TextField(key: const Key('advance-reason'), controller: _reason, maxLength: 300, decoration: box(hint: 'For example: School fees'), onChanged: (_) => setState(() => _error = null))),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      ],
    );
  }

  void _send() {
    final s = School.of(context);
    final amount = centsOf(_amount.text.trim());
    final reason = _reason.text.trim();
    if (amount == null || amount < 1) return setState(() => _error = 'Type an amount above zero.');
    if (reason.isEmpty) return setState(() => _error = 'Say what the advance is for.');
    final id = newId();
    final months = _months;
    s.sync.act(
      'advances',
      'request',
      AdvancesRequest(id: id, amount: Int64(amount), months: Int64(months), reason: reason),
      what: 'Asked for an advance of ${s.cash(amount)}',
      local: (l) => l.put('advances', {'id': id, 'user': s.meBytes, 'asked': amount, 'amount': amount, 'months': months, 'reason': reason, 'status': 0, 'left': 0, 'created': _now(), 'updated': _now()}),
    );
    done('Asked. You are told when it is approved or refused.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

Future<void> withdrawAdvance(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Withdraw this request?', body: 'You can ask again afterwards.', yes: 'Withdraw', danger: true)) return;
  s.sync.act('advances', 'withdraw', AdvancesWithdraw(id: a['id'] as List<int>), what: 'Withdrew the advance request', local: (l) => upd(l, s.db, 'advances', {'id': a['id'], 'status': 4, 'updated': _now()}));
  done('Withdrawn.', offline: !s.sync.online);
}

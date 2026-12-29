// Salary runs: a month's pay, made from everyone's pay setup, approved by someone else and paid. While a run is a draft each payslip can take a one-off
// charge or a different amount of an advance this month, and the payslip and the total follow at once; after approval nothing in it can change.
// Whatever the school refuses is said where the person is, in plain words (the sync layer tells them), and the checks that can be made here are made first.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/dispute_data.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show Local;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'finance_more.dart' show payAgain;
import 'reference_guard.dart';
import 'office_b_common.dart';
import 'payslip_pdf.dart';
import 'loan_data.dart';
import 'payouts.dart' show chooseWay, prepareRun, payTint;
import 'salary_data.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

// ---------- Runs ----------

class RunsTab extends StatelessWidget {
  const RunsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> runs, int missing, int staff})>(
      tables: const {'runs', 'payslips', 'pay', 'staff', 'users'},
      query: (db, s) => (runs: db.select('SELECT * FROM runs ORDER BY month DESC'), missing: withoutPay(db).length, staff: staffPay(db).length),
      builder: (context, d) {
        final canRun = s.access.anywhere('runs', 'create');
        if (d.runs.isEmpty) {
          return EmptyPage(
            icon: Icons.event_note_outlined,
            title: 'No salary runs yet',
            body: d.staff - d.missing == 0 ? 'Nobody has pay set yet. Set what each person is paid on the Staff tab first, then make a run for the month.' : 'Make a run for the month. Payslips are made from each person\'s pay. Eduxal records what was paid; it does not send money.',
            addIcon: canRun ? Icons.add : null,
            addLabel: canRun ? 'New run' : null,
            onAdd: canRun ? () => newRun(context) : null,
            make: const Make('payroll'),
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.missing > 0) Padding(padding: const EdgeInsets.only(top: 14), child: Note('${people(d.missing)} ${d.missing == 1 ? 'has' : 'have'} no pay set and ${d.missing == 1 ? 'is' : 'are'} left out of new runs. Set it on the Staff tab.', tint: Tint.amber, icon: Icons.warning_amber_rounded)),
          Group(title: 'Runs', top: 18, children: [
            for (final r in d.runs)
              Item(
                key: ValueKey('run-${hexOf(r['id'])}'),
                icon: Icons.event_note_outlined,
                title: monthName(r['month'] as int),
                meta: runStep(r['status']),
                right: r['total'] == null ? null : s.cash(r['total'] as int?),
                onTap: s.access.anywhere('runs', 'view') ? () => go(context, RunPage(id: hexOf(r['id']))) : null,
              ),
          ]),
        ]);
      },
    );
  }
}

/// The + of the Runs tab. Says first, before anything is made, when nobody has pay set (and leads to Staff) or when some people would be left out.
Future<void> newRun(BuildContext context, {VoidCallback? onStaff}) async {
  final s = School.of(context);
  final staff = staffPay(s.db), missing = [for (final p in staff) if (p.basic == null) p];
  if (staff.isEmpty || missing.length == staff.length) {
    final go_ = await confirm(context, title: 'Nobody has pay set', body: 'A run pays the people whose pay is set, and nobody has any yet. Set what each person is paid first.', yes: 'Go to Staff', no: 'Close');
    if (go_ && onStaff != null) onStaff();
    return;
  }
  if (missing.isNotEmpty) {
    final names = missing.take(4).map((p) => p.name).join(', ') + (missing.length > 4 ? ' and ${missing.length - 4} more' : '');
    final carry = await confirm(
      context,
      title: '${people(missing.length)} will be left out',
      body: 'No pay is set for $names. They will not be in this run, and nobody pays them through it. Make the run anyway?',
      yes: 'Make the run',
      no: 'Set pay first',
    );
    if (!carry) {
      if (onStaff != null) onStaff();
      return;
    }
  }
  if (!context.mounted) return;
  final now = DateTime.now();
  final have = {for (final r in s.db.select('SELECT month FROM runs')) r['month'] as int};
  final months = [for (var i = 0; i < 6; i++) DateTime(now.year, now.month - i)].map((d) => d.year * 100 + d.month).where((m) => !have.contains(m)).toList();
  if (months.isEmpty) {
    await inform(context, title: 'Every recent month has a run', body: 'The last six months all have a salary run already.');
    return;
  }
  if (!context.mounted) return;
  final id = newId();
  final ok = await openForm(context, title: 'New salary run', intro: 'One run for each month. Payslips are made from each person\'s pay, with the month\'s one-off charges and the advances to take back.', submit: 'Create', fields: [
    FieldSpec('month', 'Month', type: FieldType.select, required: true, value: '${months.first}', options: [for (final m in months) ('$m', monthName(m))]),
  ], onSubmit: (v) async {
    final m = int.parse(v.text('month')!);
    if (s.db.value('SELECT count(*) FROM runs WHERE month = ?', [m]) != 0) throw ApiError(0, 'month_has_run', 'This month already has a salary run.');
    s.sync.act('runs', 'create', RunsCreate(id: id, month: Int64(m)), what: 'Made the salary run for ${monthName(m)}', local: (l) => l.put('runs', {'id': id, 'month': m, 'status': 0, 'creator': s.meBytes, 'created': _now(), 'total': 0, 'updated': _now()}));
  });
  if (ok) done('Asking the school to make the run. If it cannot, you are told here.', offline: !s.sync.online);
}

// ---------- one run ----------

/// May this person send an approved run back: they hold the right, nobody has started to pay it, and they are not paid in it (unless the school's small-school rule is on).
bool canSendBack(SchoolCtx s, List<Map<String, Object?>> slips, Map<String, Map<String, Object?>> pays) {
  if (!s.access.anywhere('runs', 'back')) return false;
  if (pays.values.any((p) => !const [5, 7, 8].contains(p['state']))) return false;
  if (slips.any((p) => p['expense'] != null)) return false;
  if (!relaxedOf(s.db) && slips.any((p) => hexOf(p['user']) == s.me)) return false;
  return true;
}

class RunPage extends StatelessWidget {
  const RunPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? r, List<Map<String, Object?>> slips, List<StaffPay> left, Map<String, Map<String, Object?>> pays, List<Map<String, Object?>> warnings})>(
      tables: const {'runs', 'payslips', 'users', 'pay', 'staff', 'disbursements', 'disputes', 'disputesteps'},
      query: (db, s) => (
        // Disputes about an advance or a loan that this approved run still takes money for: the school wrote a warning step for each.
        warnings: db.hasTable('disputesteps')
            ? [
                for (final w in db.select("SELECT st.*, d.number AS number, d.kind AS dkind, d.status AS dstatus, u.name AS name FROM disputesteps st JOIN disputes d ON d.id = st.dispute LEFT JOIN users u ON u.id = d.user WHERE st.kind = 21 AND d.status IN (0, 1, 2) ORDER BY st.at"))
                  if (warnedMonth(w) == (db.value('SELECT month FROM runs WHERE id = ?', [bytesOf(id)]) as int?)) w,
              ]
            : const [],
        pays: db.hasTable('disbursements') ? {for (final p in db.select('SELECT * FROM disbursements WHERE purpose = 0 AND run = ? ORDER BY attempt, created', [bytesOf(id)])) hexOf(p['user']): p} : const {},
        r: db.first('SELECT * FROM runs WHERE id = ?', [bytesOf(id)]),
        slips: db.select('SELECT p.*, u.name AS name FROM payslips p LEFT JOIN users u ON u.id = p.user WHERE p.run = ? ORDER BY u.name', [bytesOf(id)]),
        left: withoutPay(db),
      ),
      builder: (context, d) {
        final r = d.r;
        if (r == null) return const AreaPage(title: 'Salary run', children: [Note('This run is not here any more.')]);
        final status = r['status'] as int;
        final rid = r['id'] as List<int>;
        var charged = 0, recovered = 0, loans = 0;
        for (final p in d.slips) {
          for (final l in payslipLines(p['lines'])) {
            if (l.kind == 2) charged += l.amount;
            if (l.kind == 3) {
              if (isLoanLine(l.name)) {
                loans += l.amount;
              } else {
                recovered += l.amount;
              }
            }
          }
        }
        return AreaPage(
          title: monthName(r['month'] as int),
          subtitle: '${runStep(status)} · ${s.cash(r['total'] as int?)}',
          tools: [
            if (status == 0 && s.access.anywhere('runs', 'approve')) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => _approve(context, rid)),
            if (status == 1 && s.access.anywhere('runs', 'pay')) Tip(icon: Icons.payments_outlined, label: 'Pay', primary: true, onPressed: () => _payWay(context, rid)),
            if (status == 0 && s.access.anywhere('runs', 'refresh')) Tip(icon: Icons.refresh, label: 'Refresh', onPressed: () => _refresh(context, rid)),
            if (status == 1 && canSendBack(s, d.slips, d.pays)) Tip(icon: Icons.undo, label: 'Send back', onPressed: () => _sendBack(context, rid)),
            if (status < 2 && s.access.anywhere('runs', 'discard')) Tip(icon: Icons.delete_outline, label: 'Discard', onPressed: () => _discard(context, rid)),
          ],
          children: [
            if (status == 1)
              for (final w in d.warnings)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Note(
                    key: ValueKey('run-warn-${hexOf(w['id'])}'),
                    'This pay still takes ${s.cash(w['amount'] as int?)} for ${w['name'] ?? 'someone'}\'s ${paidKind(w['dkind'])}, and dispute ${numberOf(w['number'])} about it is open. ${canSendBack(s, d.slips, d.pays) ? 'Send this pay back to make it again without it, or go on: if the person was right, what was taken is given back.' : d.pays.values.any((p) => !const [5, 7, 8].contains(p['state'])) ? 'Payments for this pay have started, so it cannot be sent back. If the person was right, what was taken is given back.' : 'Someone who approves pay can send it back.'}',
                    tint: Tint.amber,
                    icon: Icons.warning_amber_rounded,
                  ),
                ),
            if (d.left.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Note(
                  '${people(d.left.length)} ${d.left.length == 1 ? 'is' : 'are'} not in this run because no pay is set: ${d.left.take(5).map((p) => p.name).join(', ')}${d.left.length > 5 ? ' and ${d.left.length - 5} more' : ''}.',
                  tint: Tint.amber,
                  icon: Icons.warning_amber_rounded,
                ),
              ),
            Group(title: 'In this run', top: 18, children: [
              Item(icon: Icons.groups_outlined, title: 'People paid', right: '${d.slips.length}'),
              if (charged > 0) Item(icon: Icons.rule_outlined, tint: Tint.amber, title: 'One-off charges taken', right: s.cash(charged)),
              if (recovered > 0) Item(icon: Icons.request_quote_outlined, tint: Tint.amber, title: 'Advances taken back', right: s.cash(recovered)),
              if (loans > 0) Item(key: const Key('run-loans'), icon: Icons.account_balance_outlined, tint: Tint.amber, title: 'Loan instalments taken', right: s.cash(loans)),
              Item(icon: Icons.account_balance_wallet_outlined, tint: Tint.teal, title: 'Total to pay', right: s.cash(r['total'] as int?)),
            ]),
            Group(title: 'Payslips', top: 18, children: [
              for (final p in d.slips)
                Item(
                  key: ValueKey('slip-${hexOf(p['user'])}'),
                  icon: Icons.receipt_outlined,
                  title: (p['name'] as String?) ?? 'Staff',
                  meta: 'Basic ${s.cash(p['basic'] as int?)} + ${s.cash(p['allowances'] as int?)} − ${s.cash(p['deductions'] as int?)}${status >= 1 ? ' · ${slipPayState(p, d.pays[hexOf(p['user'])])}' : ''}',
                  tag: status >= 1 && d.pays[hexOf(p['user'])] != null && isSimulated(d.pays[hexOf(p['user'])]!) ? 'Simulated' : null,
                  tagTint: Tint.amber,
                  right: s.cash(p['net'] as int?),
                  action: status == 2 && p['expense'] == null && s.access.anywhere('runs', 'repay') && (d.pays[hexOf(p['user'])] == null || const [5, 7, 8].contains(d.pays[hexOf(p['user'])]!['state'])) ? 'Pay' : null,
                  onAction: () => payAgain(context, rid, p['user'] as List<int>, (p['name'] as String?) ?? 'Staff'),
                  onTap: () => go(context, PayslipPage(run: rid, user: p['user'] as List<int>, name: (p['name'] as String?) ?? 'Staff')),
                ),
            ]),
            Note(status == 0 ? 'Open a payslip to add a one-off charge or change how much of an advance is taken this month. After approval a payslip cannot change.' : 'Eduxal records what was paid. It does not send money, and it works out no tax.'),
          ],
        );
      },
    );
  }

  Future<void> _approve(BuildContext context, List<int> rid) async {
    final s = School.of(context);
    s.sync.act('runs', 'approve', RunsApprove(id: rid), what: 'Approved the run', local: (l) => upd(l, s.db, 'runs', {'id': rid, 'status': 1, 'updated': _now()}));
    done('Approved. Nothing in it can change now.', offline: !s.sync.online);
  }

  /// An approved run that nobody has started to pay goes back to a draft, and is made again from the rows as they are now (a dispute opened, a deduction put on hold).
  Future<void> _sendBack(BuildContext context, List<int> rid) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Send this pay back?', intro: 'It becomes a draft again and is made again from what is true now: nothing is taken for a dispute that is open. It has to be approved again.', submit: 'Send back', fields: const [FieldSpec('reason', 'Why (not needed)', max: 300)], onSubmit: (v) async {
      s.sync.act('runs', 'back', RunsBack(id: rid, reason: v.text('reason')), what: 'Sent the run back', local: (l) => upd(l, s.db, 'runs', {'id': rid, 'status': 0, 'approver': null, 'approved': null, 'updated': _now()}));
    });
    if (ok) done('Sent back. Make it again and approve it.', offline: !s.sync.online);
  }

  Future<void> _refresh(BuildContext context, List<int> rid) async {
    final s = School.of(context);
    s.sync.act('runs', 'refresh', RunsRefresh(id: rid), what: 'Refreshed the run from the pay setup');
    done('Refreshed from the pay setup.', offline: !s.sync.online);
  }

  Future<void> _discard(BuildContext context, List<int> rid) async {
    final s = School.of(context);
    if (!await confirm(context, title: 'Discard this run?', body: 'Its payslips are removed. Charges and advances it took go back to waiting for the next run. Nothing was paid.', yes: 'Discard', danger: true)) return;
    s.sync.act('runs', 'discard', RunsDiscard(id: rid), what: 'Discarded the run', local: (l) {
      l.remove('payslips', {'run': rid});
      l.remove('runs', {'id': rid});
    });
    done('Discarded.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }

  /// Pay: then the way. By M-Pesa prepares one payout for each payslip with none (someone else approves, a third sends); by hand is the existing record.
  Future<void> _payWay(BuildContext context, List<int> rid) async {
    final way = await chooseWay(context, title: 'Pay this run');
    if (way == null || !context.mounted) return;
    if (way == 'hand') return _pay(context, rid);
    return prepareRun(context, rid);
  }

  Future<void> _pay(BuildContext context, List<int> rid) async {
    final s = School.of(context);
    final guard = ReferenceGuard();
    final ok = await openForm(context, title: 'Record payment', intro: 'Say how the school paid. This posts one expense for each payslip.', submit: 'Pay', fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
    ], onSubmit: (v) async {
      guard.check(v.text('reference'));
      s.sync.act('runs', 'pay', RunsPay(id: rid, method: Int64(int.parse(v.text('method') ?? '2')), reference: v.text('reference')), what: 'Recorded the salary payment', local: (l) => upd(l, s.db, 'runs', {'id': rid, 'status': 2, 'paid': _now(), 'updated': _now()}));
    });
    if (ok) done('Paid.', offline: !s.sync.online);
  }
}

// ---------- one payslip ----------

/// One person's payslip: basic, allowances, each deduction by name, one-off charges, advances taken back, net. In a draft run it takes a charge or a
/// different recovery; paid, it is the person's own record with a PDF to print.
class PayslipPage extends StatelessWidget {
  const PayslipPage({super.key, required this.run, required this.user, required this.name});
  final List<int> run;
  final List<int> user;
  final String name;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? slip, Map<String, Object?>? r, List<Map<String, Object?>> recs, List<Map<String, Object?>> charges, List<Map<String, Object?>> loanRows, List<Map<String, Object?>> holds, Map<String, Object?>? payout})>(
      tables: const {'payslips', 'runs', 'recoveries', 'advances', 'charges', 'users', 'loanevents', 'staffloans', 'disbursements', 'disputes'},
      query: (db, s) => (
        holds: db.hasTable('disputes') ? db.select('SELECT d.number AS number, d.kind AS kind, a.reason AS areason, l.reason AS lreason FROM disputes d LEFT JOIN advances a ON a.id = d.ref AND d.kind = 1 LEFT JOIN staffloans l ON l.id = d.ref AND d.kind = 2 WHERE d.user = ? AND d.kind IN (1, 2) AND d.status IN (0, 1, 2)', [user]) : const [],
        loanRows: db.hasTable('loanevents') ? db.select('SELECT e.*, l.reason AS reason FROM loanevents e JOIN staffloans l ON l.id = e.loan WHERE e.run = ? AND l.user = ? AND e.kind = 1 ORDER BY e.created', [run, user]) : const [],
        payout: payoutOfSlip(db, run, user),
        slip: db.first('SELECT * FROM payslips WHERE run = ? AND user = ?', [run, user]),
        r: db.first('SELECT * FROM runs WHERE id = ?', [run]),
        recs: db.select('SELECT rc.*, a.reason AS reason, a."left" AS "left", a.amount AS total FROM recoveries rc JOIN advances a ON a.id = rc.advance WHERE rc.run = ? AND rc.user = ? ORDER BY rc.created', [run, user]),
        charges: db.select('SELECT * FROM charges WHERE run = ? AND user = ? ORDER BY created', [run, user]),
      ),
      builder: (context, d) {
        final p = d.slip, r = d.r;
        if (p == null || r == null) return AreaPage(title: 'Payslip', children: const [Note('This payslip is not here.')]);
        final draft = r['status'] == 0;
        final mine = hexOf(user) == s.me;
        final lines = payslipLines(p['lines']);
        Widget group(String title, int kind, IconData icon, Tint tint, {bool? loan}) {
          final rows = lines.where((l) => l.kind == kind && (loan == null || l.name.startsWith('Loan instalment') == loan) && !isReturnedLine(l.name)).toList();
          if (rows.isEmpty) return const SizedBox.shrink();
          return Group(title: title, top: 18, children: [
            for (final l in rows)
              Item(icon: icon, tint: tint, title: loan == true ? loanLineTitle(l.name) : l.name, meta: loan == true && loanLineLeft(l.name) != null ? '${plainCash(s.cash(loanLineLeft(l.name)))} still owed after this' : null, right: kind == 0 ? s.cash(l.amount) : '− ${s.cash(l.amount)}'),
          ]);
        }

        final canCharge = draft && s.access.anywhere('charges', 'add');
        final canRecover = draft && s.access.anywhere('runs', 'recover');
        final paidAt = r['paid'] as int?;
        return AreaPage(
          title: monthName(r['month'] as int),
          subtitle: name,
          tools: [
            if (p['expense'] != null) Tip(icon: Icons.print_outlined, label: 'Print or save as PDF', onPressed: () => savePayslipPdf(context, school: s.name, name: name, month: r['month'] as int, slip: p, lines: lines, paid: paidAt ?? d.payout?['settled'] as int?, how: d.payout != null ? payoutProvider(d.payout!['provider']) : payMethod(r['method']), reference: (d.payout?['receipt'] ?? r['reference']) as String?)),
          ],
          children: [
            Group(title: 'Pay', top: 18, children: [
              Item(icon: Icons.payments_outlined, title: 'Basic pay', right: s.cash(p['basic'] as int?)),
            ]),
            group('Allowances', 0, Icons.add, Tint.teal),
            // Money taken from pay for a payment that never arrived, given back: one line of its own, "Returned: …"
            if (lines.any((l) => isReturnedLine(l.name)))
              Group(title: 'Returned to ${mine ? 'you' : name}', top: 18, children: [
                for (final l in lines.where((l) => isReturnedLine(l.name)))
                  Builder(builder: (_) {
                    final x = returnedLine(l.name);
                    return Item(key: const Key('returned-line'), icon: Icons.undo, tint: Tint.teal, title: x.title, meta: x.dispute == null ? null : 'Dispute #${x.dispute}', right: '+ ${s.cash(l.amount)}', rightTint: Tint.teal);
                  }),
              ]),
            if (r['status'] != 2)
              for (final h in d.holds)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Note(key: ValueKey('slip-hold-${h['number']}'), '$onHoldWords: ${h['kind'] == 1 ? h['areason'] ?? 'an advance' : h['lreason'] ?? 'a loan'}. ${mine ? onHoldPerson : onHoldSchool}', tint: Tint.amber, icon: Icons.pause_circle_outline),
                ),
            group('Deductions', 1, Icons.remove_circle_outline, Tint.amber),
            group('One-off charges', 2, Icons.rule_outlined, Tint.amber),
            group('Advances taken back', 3, Icons.request_quote_outlined, Tint.amber, loan: false),
            group('Loan instalments', 3, Icons.account_balance_outlined, Tint.amber, loan: true),
            if (d.loanRows.any((e) => (e['due'] as int? ?? e['amount'] as int) > (e['amount'] as int)))
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Note(
                  [for (final e in d.loanRows) if ((e['due'] as int? ?? e['amount'] as int) > (e['amount'] as int)) '"${e['reason']}": ${plainCash(s.cash(e['due'] as int?))} was due and ${plainCash(s.cash(e['amount'] as int?))} was taken, so ${plainCash(s.cash((e['due'] as int) - (e['amount'] as int)))} less than agreed. At least a third of the pay is always left. The loan runs a little longer: nothing is lost.'].join(' '),
                  tint: Tint.amber,
                  icon: Icons.info_outline,
                ),
              ),
            Group(title: 'Net pay', top: 18, children: [
              Item(icon: Icons.account_balance_wallet_outlined, tint: Tint.teal, title: 'Paid to ${mine ? 'you' : name}', right: s.cash(p['net'] as int?), rightTint: Tint.teal),
              if (d.payout != null && d.payout!['state'] != 7 && d.payout!['state'] != 8)
                Item(
                  key: const Key('slip-payout'),
                  icon: d.payout!['state'] == 4 ? Icons.check_circle_outline : Icons.send_outlined,
                  tint: payTint(slipPayState(p, d.payout)),
                  title: d.payout!['state'] == 4 ? (isSimulated(d.payout!) ? 'Paid by simulated M-Pesa' : 'Paid by M-Pesa') : 'M-Pesa: ${payoutState(d.payout!)}',
                  tag: isSimulated(d.payout!) ? 'Simulated' : null,
                  tagTint: Tint.amber,
                  meta: [if (d.payout!['sent'] != null) 'Sent ${when(d.payout!['sent'] as int?)}', if (d.payout!['hint'] != null) '${d.payout!['hint']}', if (d.payout!['receipt'] != null) 'Receipt ${d.payout!['receipt']}'].join(' · '),
                )
              else if (r['status'] == 2) Item(icon: Icons.event_available_outlined, title: p['expense'] == null ? 'Not paid' : 'Paid ${when(paidAt)}', meta: p['expense'] == null ? 'The payment was reversed' : '${payMethod(r['method'])}${r['reference'] != null ? ' · ${r['reference']}' : ''}'),
              if (p['expense'] != null && d.payout != null && (d.payout!['carry'] as int? ?? 0) > 0) Item(icon: Icons.arrow_forward, title: 'Carried to your next pay', meta: 'The cents that cannot be sent by M-Pesa are added to the next pay.', right: s.cash(d.payout!['carry'] as int?)),
            ]),
            if (canCharge || canRecover)
              Group(title: 'This month, before approval', top: 18, children: [
                if (canCharge) Item(key: const Key('add-charge'), icon: Icons.add, title: 'Add a one-off charge', onTap: () => addCharge(context, user, name, run: run, month: r['month'] as int)),
                for (final c in d.charges) if (canCharge) Item(icon: Icons.close, title: 'Take off "${c['reason']}"', right: s.cash(c['amount'] as int?), onTap: () => removeCharge(context, c)),
                if (canRecover)
                  for (final rc in d.recs)
                    Item(
                      key: ValueKey('recover-${hexOf(rc['advance'])}'),
                      icon: Icons.edit_outlined,
                      title: 'Change the advance taken back: ${rc['reason']}',
                      meta: '${s.cash(rc['amount'] as int?)} this month${(rc['due'] as int) > (rc['amount'] as int) ? ' · ${s.cash(rc['due'] as int?)} was due; the rest waits for next month' : ''} · ${s.cash(rc['left'] as int?)} left before this run',
                      onTap: () => changeRecovery(context, run, user, rc, name),
                    ),
              ]),
          ],
        );
      },
    );
  }
}

// ---------- a one-off charge ----------

/// What a person's month can still take without leaving less than a third of the pay: wages less a third, less regular deductions, charges and recoveries set by hand.
int? spareFor(Db db, List<int> user, int month, {List<int>? run}) {
  final basic = db.value('SELECT basic FROM pay WHERE user = ?', [user]) as int?;
  if (basic == null) return null;
  final add = (db.value('SELECT coalesce(sum(amount), 0) FROM adjusts WHERE user = ? AND kind = 0', [user]) as int?) ?? 0;
  final cut = (db.value('SELECT coalesce(sum(amount), 0) FROM adjusts WHERE user = ? AND kind = 1', [user]) as int?) ?? 0;
  final charged = (db.value('SELECT coalesce(sum(amount), 0) FROM charges WHERE user = ? AND month = ? AND (run IS NULL OR run = ?)', [user, month, run ?? const <int>[]]) as int?) ?? 0;
  final hand = run == null ? 0 : ((db.value('SELECT coalesce(sum(amount), 0) FROM recoveries WHERE run = ? AND user = ? AND manual = 1', [run, user]) as int?) ?? 0);
  final wages = basic + add;
  return wages - ((wages + 2) ~/ 3) - cut - charged - hand;
}

Future<void> addCharge(BuildContext context, List<int> user, String name, {List<int>? run, int? month}) async {
  final s = School.of(context);
  final now = DateTime.now();
  final months = [for (var i = 0; i < 3; i++) DateTime(now.year, now.month - i)].map((d) => d.year * 100 + d.month).toList();
  final id = newId();
  final ok = await openForm(context, title: 'Charge $name', intro: 'Taken once from the pay of the month, in one run only, then never again. At least a third of the month\'s pay is always left.', submit: 'Add charge', fields: [
    FieldSpec('kind', 'What for', type: FieldType.select, required: true, value: '0', options: [for (final (i, k) in chargeKinds.indexed) ('$i', k)]),
    const FieldSpec('reason', 'Reason', required: true, max: 200, placeholder: 'For example: Broken projector'),
    const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
    if (month == null) FieldSpec('month', 'Pay of', type: FieldType.select, required: true, value: '${months.first}', options: [for (final m in months) ('$m', monthName(m))]),
  ], onSubmit: (v) async {
    final amount = centsOf(v.text('amount'));
    if (amount == null || amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    final m = month ?? int.parse(v.text('month')!);
    final spare = spareFor(s.db, user, m, run: run);
    if (spare != null && amount > spare) {
      throw ApiError(0, 'below_third', 'That charge would leave $name with less than a third of the month\'s pay. The most that can be charged now is ${s.cash(spare < 0 ? 0 : spare)}.');
    }
    final kind = int.parse(v.text('kind') ?? '0');
    final reason = v.text('reason')!;
    s.sync.act(
      'charges',
      'add',
      ChargesAdd(id: id, user: user, run: run, month: run == null ? Int64(m) : null, kind: Int64(kind), reason: reason, amount: Int64(amount)),
      what: 'Charged $name ${s.cash(amount)}: $reason',
      local: (l) {
        l.put('charges', {'id': id, 'user': user, 'month': m, 'kind': kind, 'reason': reason, 'amount': amount, 'run': run, 'staff': s.meBytes, 'created': _now()});
        if (run != null) _slipChanges(l, s.db, run, user, -amount, add: [[2, '${chargeKind(kind)}: $reason', amount]]);
      },
    );
  });
  if (ok) done('Charge added.', offline: !s.sync.online);
}

Future<void> removeCharge(BuildContext context, Map<String, Object?> c) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Take off this charge?', body: '"${c['reason']}" · ${s.cash(c['amount'] as int?)} will not be taken from the pay.', yes: 'Take off', danger: true)) return;
  final run = c['run'] as List<int>?, user = c['user'] as List<int>;
  s.sync.act('charges', 'remove', ChargesRemove(id: c['id'] as List<int>), what: 'Took off a charge', local: (l) {
    l.remove('charges', {'id': c['id']});
    if (run != null) _slipChanges(l, s.db, run, user, c['amount'] as int, drop: [2, '${chargeKind(c['kind'])}: ${c['reason']}', c['amount'] as int]);
  });
  done('Taken off.', offline: !s.sync.online);
}

/// What the device shows at once for a payslip while the school answers: the deductions and net move, a line is added or dropped, and the run's total follows.
/// The school's own numbers replace these when they arrive (it also gives back what it recovers to make room).
void _slipChanges(Local l, Db db, List<int> run, List<int> user, int netChange, {List<Object>? drop, List<List<Object>> add = const []}) {
  final p = db.first('SELECT * FROM payslips WHERE run = ? AND user = ?', [run, user]);
  if (p == null) return;
  final lines = [for (final x in payslipLines(p['lines'])) [x.kind, x.name, x.amount]];
  if (drop != null) {
    final at = lines.indexWhere((x) => x[0] == drop[0] && x[1] == drop[1] && x[2] == drop[2]);
    if (at >= 0) lines.removeAt(at);
  }
  lines.addAll(add);
  l.put('payslips', {'run': run, 'user': user, 'deductions': (p['deductions'] as int) - netChange, 'net': (p['net'] as int) + netChange, 'lines': jsonEncode(lines)});
  final r = db.first('SELECT total FROM runs WHERE id = ?', [run]);
  if (r != null) l.put('runs', {'id': run, 'total': (r['total'] as int) + netChange});
}

// ---------- how much of an advance this month ----------

Future<void> changeRecovery(BuildContext context, List<int> run, List<int> user, Map<String, Object?> rc, String name) async {
  final s = School.of(context);
  final month = s.db.value('SELECT month FROM runs WHERE id = ?', [run]) as int? ?? 0;
  final ok = await openForm(
    context,
    title: 'Advance for $name',
    intro: '"${rc['reason']}". The most that can be taken is what is left of the advance, and never so much that less than a third of the pay stays. What is not taken waits for the next month.',
    submit: 'Change',
    fields: [FieldSpec('amount', 'Taken this month', type: FieldType.money, required: true, value: typedCash(rc['amount'] as int?))],
    onSubmit: (v) async {
      final typed = v.text('amount') ?? '';
      final cents = typed == '0' ? 0 : centsOf(typed);
      if (cents == null) throw ApiError(0, 'bad_args', 'Type an amount, or 0 to take nothing this month.');
      final left = rc['left'] as int;
      if (cents > left) throw ApiError(0, 'more_than_left', 'Only ${s.cash(left)} of this advance is left to recover.');
      final spare = spareFor(s.db, user, month, run: run);
      final was = rc['amount'] as int;
      final handNow = (rc['manual'] as int?) == 1 ? was : 0;
      if (spare != null && cents > spare + handNow) {
        throw ApiError(0, 'below_third', 'That would leave less than a third of the month\'s pay. The most that can be taken now is ${s.cash(spare + handNow < 0 ? 0 : spare + handNow)}.');
      }
      s.sync.act(
        'runs',
        'recover',
        RunsRecover(id: run, user: user, advance: rc['advance'] as List<int>, amount: Int64(cents)),
        what: 'Changed the advance taken from $name this month',
        local: (l) {
          l.put('recoveries', {'advance': rc['advance'], 'run': run, 'amount': cents, 'manual': 1});
          _slipChanges(l, s.db, run, user, was - cents, drop: [3, 'Advance recovered: ${rc['reason']}', was], add: cents > 0 ? [[3, 'Advance recovered: ${rc['reason']}', cents]] : const []);
        },
      );
    },
  );
  if (ok) done('Changed.', offline: !s.sync.online);
}

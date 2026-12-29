// Pay: every staff member's and teacher's own page, whatever else they may do in Finance. Each month's payslip once it is paid (basic, allowances,
// each deduction by name, advance taken back, net, when it was paid and how), a PDF to print, and advances: ask, withdraw while it waits, and see what is left.
// A person sees only their own: the school sends nobody else's pay, and never a run that is not paid.

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../data/access.dart';
import '../data/dispute_data.dart';
import 'disputes.dart';
import 'finance.dart' show monthName;
import 'office_b_common.dart';
import 'finance_data.dart';
import 'loan_data.dart';
import 'loans.dart';
import 'salaries_advances.dart';
import 'salaries_runs.dart' show PayslipPage;
import 'salary_data.dart';

/// Whether this person gets the Pay page: they are on the staff (a teacher is staff), so they have payslips and may ask for an advance.
bool hasPay(Access access) => access.staff && (access.anywhere('payslips', 'mine') || access.anywhere('advances', 'request') || access.anywhere('staffloans', 'request'));

class StaffPayPage extends StatelessWidget {
  const StaffPayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> slips, List<Map<String, Object?>> advances, List<Map<String, Object?>> loans, Map<String, Map<String, Object?>> overs, Map<String, Map<String, Object?>> holds, AdvanceRoom room})>(
      tables: const {'payslips', 'runs', 'advances', 'pay', 'payrules', 'staffloans', 'overs', 'disbursements', 'disputes'},
      query: (db, s) => (
        // Only months that were paid to this person: a draft or an approved run is the school's own work, and a reversed payment is not shown as paid.
        // A payment sent by M-Pesa shows at once, with its receipt, even while the rest of the run is still being paid.
        slips: db.select('''SELECT p.*, r.month AS month, COALESCE(r.paid, d.settled) AS paid, r.method AS method, r.reference AS reference, d.receipt AS receipt, d.provider AS provider, d.hint AS hint, d.carry AS carry
            FROM payslips p JOIN runs r ON r.id = p.run LEFT JOIN disbursements d ON d.run = p.run AND d.user = p.user AND d.purpose = 0 AND d.state = 4
            WHERE p.user = ? AND p.expense IS NOT NULL ORDER BY r.month DESC''', [s.meBytes]),
        loans: db.hasTable('staffloans') ? db.select('SELECT * FROM staffloans WHERE user = ? ORDER BY created DESC', [s.meBytes]) : const [],
        overs: oversByRef(db),
        holds: onHold(db),
        advances: db.select('SELECT * FROM advances WHERE user = ? ORDER BY created DESC', [s.meBytes]),
        room: AdvanceRoom.of(db, s.meBytes),
      ),
      builder: (context, d) {
        final canAsk = s.access.anywhere('advances', 'request');
        final canLoan = s.access.anywhere('staffloans', 'request');
        final owedLoans = [for (final l in d.loans) if (l['status'] == 3) l];
        final owedAdvances = [for (final a in d.advances) if (a['status'] == 2 && (a['left'] as int) > 0) a];
        final lastLines = d.slips.isEmpty ? const <({int kind, String name, int amount})>[] : [for (final l in payslipLines(d.slips.first['lines'])) if (l.kind == 3) l];
        final waiting = [for (final l in d.loans) if (l['status'] == 1) l];
        final last = d.slips.isEmpty ? null : d.slips.first;
        return AreaPage(
          title: 'Pay',
          subtitle: 'Your payslips, advances and loans',
          action: canAsk ? 'Ask for an advance' : null,
          onAction: () => requestAdvance(context),
          children: [
            if (last != null)
              Group(title: 'Latest', top: 18, children: [
                Item(
                  key: const Key('latest-pay'),
                  icon: Icons.check_circle_outline,
                  tint: Tint.teal,
                  title: 'Your ${monthName(last['month'] as int).split(' ').first} pay of ${plainCash(s.cash(last['net'] as int?))} was ${last['receipt'] != null ? 'sent' : 'paid'}',
                  tag: last['provider'] == 2 ? 'Simulated' : null,
                  tagTint: Tint.amber,
                  meta: last['receipt'] != null
                      ? '${when(last['paid'] as int?)} · Sent by M-Pesa${last['hint'] != null ? ' to ${last['hint']}' : ''} · Receipt ${last['receipt']}'
                      : '${when(last['paid'] as int?)} · ${payMethod(last['method'])}${last['reference'] != null ? ' · ${last['reference']}' : ''}',
                  onTap: () => _open(context, last, s.me),
                ),
              ]),
            if (waiting.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 18), child: Note(key: const Key('accept-note'), 'Your loan of ${plainCash(s.cash(waiting.first['amount'] as int?))} is agreed. Read the terms and accept them. Nothing is paid out until you do.', icon: Icons.fact_check_outlined)),
            for (final l in d.loans)
              if (d.holds.containsKey(hexOf(l['id']))) Padding(padding: const EdgeInsets.only(top: 18), child: Note(key: ValueKey('hold-${hexOf(l['id'])}'), '$onHoldWords: your loan "${l['reason']}". $onHoldPerson', tint: Tint.amber, icon: Icons.pause_circle_outline)),
            for (final a in d.advances)
              if (d.holds.containsKey(hexOf(a['id']))) Padding(padding: const EdgeInsets.only(top: 18), child: Note(key: ValueKey('hold-${hexOf(a['id'])}'), '$onHoldWords: your advance "${a['reason']}". $onHoldPerson', tint: Tint.amber, icon: Icons.pause_circle_outline)),
            const PaymentsToMe(),
            if (lastLines.isNotEmpty || owedLoans.isNotEmpty || owedAdvances.isNotEmpty)
              Group(title: 'Taken from your pay, and still owed', top: 18, children: [
                for (final l in lastLines) Item(key: ValueKey('taken-${loanLineTitle(l.name)}'), icon: Icons.remove_circle_outline, tint: Tint.amber, title: loanLineTitle(l.name), meta: 'Taken from your ${monthName(d.slips.first['month'] as int).split(' ').first} pay${loanLineLeft(l.name) == null ? '' : ' · ${plainCash(s.cash(loanLineLeft(l.name)))} still owed on it'}', right: '− ${plainCash(s.cash(l.amount))}'),
                for (final l in owedLoans) Item(key: ValueKey('owed-${hexOf(l['id'])}'), icon: Icons.account_balance_outlined, tint: Tint.amber, title: 'Still owed on your loan: ${l['reason']}', meta: 'Lent ${plainCash(s.cash(l['amount'] as int?))} · ${plainCash(s.cash(l['monthly'] as int?))} a month', right: plainCash(s.cash(l['left'] as int?)), onTap: () => go(context, LoanPage(id: hexOf(l['id'])))),
                for (final a in owedAdvances) Item(key: ValueKey('owed-${hexOf(a['id'])}'), icon: Icons.request_quote_outlined, tint: Tint.amber, title: 'Still owed on your advance: ${a['reason']}', meta: 'Advanced ${plainCash(s.cash(a['amount'] as int?))}', right: plainCash(s.cash(a['left'] as int?))),
              ]),
            Group(title: 'My payslips', top: 18, children: [
              for (final m in d.slips)
                Item(
                  key: ValueKey('mine-${hexOf(m['run'])}'),
                  icon: Icons.receipt_outlined,
                  title: monthName(m['month'] as int),
                  meta: 'Basic ${s.cash(m['basic'] as int?)} · allowances ${s.cash(m['allowances'] as int?)} · deductions ${s.cash(m['deductions'] as int?)}',
                  right: s.cash(m['net'] as int?),
                  rightTint: Tint.teal,
                  onTap: () => _open(context, m, s.me),
                ),
              if (d.slips.isEmpty) const Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: 'No payslip yet', meta: 'Each month appears here once the school has paid it.'),
            ]),
            if (d.loans.isNotEmpty || canLoan)
              Group(title: 'My loans', top: 18, children: [
                for (final l in d.loans)
                  Item(
                    key: ValueKey('loan-${hexOf(l['id'])}'),
                    icon: Icons.account_balance_outlined,
                    tint: l['status'] == 5 || l['status'] == 6 ? Tint.muted : Tint.ink,
                    title: '${plainCash(s.cash(l['amount'] as int?))} · ${l['reason']}',
                    tag: d.holds.containsKey(hexOf(l['id'])) ? onHoldWords : (d.overs.containsKey(hexOf(l['id'])) ? 'Over limit' : null),
                    tagTint: Tint.amber,
                    meta: '${loanState(l, mine: true)} · ${plainCash(s.cash(l['monthly'] as int?))} a month for ${l['months']} ${l['months'] == 1 ? 'month' : 'months'}${l['status'] == 3 ? ' · ${plainCash(s.cash(l['left'] as int?))} left to pay back' : ''}${l['status'] == 5 && l['note'] != null ? ' · ${l['note']}' : ''}',
                    action: l['status'] == 1 ? 'Accept' : (l['status'] == 0 && s.access.anywhere('staffloans', 'withdraw') ? 'Withdraw' : null),
                    primary: l['status'] == 1,
                    onAction: () => l['status'] == 1 ? go(context, LoanAcceptPage(id: hexOf(l['id']))) : withdrawLoan(context, l),
                    onTap: () => go(context, LoanPage(id: hexOf(l['id']))),
                  ),
                if (d.loans.isEmpty) const Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: 'No loans', meta: 'You can ask for a loan. You see every month before you agree.'),
                if (canLoan) Item(key: const Key('ask-loan'), icon: Icons.add, title: 'Ask for a loan', onTap: () => _askLoan(context)),
              ]),
            Group(title: 'My advances', top: 18, children: [
              for (final a in d.advances)
                Item(
                  key: ValueKey('adv-${hexOf(a['id'])}'),
                  icon: Icons.request_quote_outlined,
                  tint: a['status'] == 3 || a['status'] == 4 ? Tint.muted : Tint.ink,
                  title: '${s.cash(a['amount'] as int?)} · ${a['reason']}',
                  tag: d.holds.containsKey(hexOf(a['id'])) ? onHoldWords : (d.overs.containsKey(hexOf(a['id'])) ? 'Over limit' : null),
                  tagTint: Tint.amber,
                  meta: '${advanceState(a)} · over ${a['months']} months${a['status'] == 2 ? ' · ${s.cash(a['left'] as int?)} left to recover' : ''}${a['status'] == 3 && a['note'] != null ? ' · ${a['note']}' : ''}',
                  action: a['status'] == 0 && canAsk ? 'Withdraw' : null,
                  onAction: () => withdrawAdvance(context, a),
                ),
              if (d.advances.isEmpty) Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: 'No advances', meta: d.room.basic == null ? 'Your pay is not set yet.' : 'The limit is ${d.room.rules.capWords} outstanding at a time; ${s.cash(d.room.free)} is free now. You may ask for more: finance is told it is over the limit.'),
            ]),
          ],
        );
      },
    );
  }

  Future<void> _askLoan(BuildContext context) async {
    final s = School.of(context);
    if (LoanRoom.of(s.db, s.id, s.meBytes).basic == null) {
      await inform(context, title: 'Your pay is not set yet', body: 'A loan is worked out from your pay. Ask the school to set it first.');
      return;
    }
    if (LoanRoom.of(s.db, s.id, s.meBytes).open >= 1) {
      await inform(context, title: 'You have a loan request open', body: 'You can have one loan request at a time. Wait until it is paid out, or withdraw it, then ask again.');
      return;
    }
    if (context.mounted) go(context, const LoanFormPage());
  }

  void _open(BuildContext context, Map<String, Object?> slip, String me) => go(context, PayslipPage(run: slip['run'] as List<int>, user: slip['user'] as List<int>, name: School.of(context).db.value('SELECT name FROM users WHERE id = ?', [slip['user']]) as String? ?? 'Me'));
}

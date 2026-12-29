// Payouts: paying staff by M-Pesa (or recording that it was paid by hand) in separate steps by different people: one prepares, another approves, a third sends.
// The school holds every rule (nobody pays themselves, limits, the one-time code, a number changed lately). This screen shows what the school answers.
// Sending is not an action: it is two calls with the person's own sign-in (a one-time code goes to their own phone, then the send), so it needs the connection
// and is never queued. Whatever needs checking is always at the top and cannot be hidden.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show plainReason;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'loan_data.dart';
import 'loans.dart' show payLoanByHand;
import 'office_b_common.dart';
import 'reference_guard.dart';
import 'salaries_advances.dart' show payAdvanceByHand;
import 'salary_data.dart';

String _c(SchoolCtx s, int? cents) => plainCash(s.cash(cents));

/// "3 people · KES 45,000".
String peopleAndTotal(SchoolCtx s, int n, int total) => '${people(n)} · ${_c(s, total)}';

/// What each step of a payout was called by the school, in plain words.
const payoutStepWords = {
  'prepared': 'Prepared',
  'approved': 'Approved',
  'cancelled': 'Cancelled',
  'claimed': 'Sending started',
  'accepted': 'Safaricom accepted it',
  'rejected': 'Safaricom refused it',
  'no_answer': 'No answer yet',
  'result_paid': 'Paid',
  'status_paid': 'Paid (found when asked)',
  'result_failed': 'Failed',
  'status_failed': 'Failed (found when asked)',
  'settled_paid': 'Settled by hand: it was paid',
  'settled_failed': 'Settled by hand: it was not sent',
  'recorded': 'Recorded as paid by hand',
  'reversed': 'Reversed',
  'late_paid': 'Paid after it was marked failed',
  'number_confirmed': 'Phone number confirmed',
  'timeout': 'Safaricom took too long',
  'stuck': 'Nobody heard back',
  'unanswered': 'No result yet',
  'query_asked': 'Asked Safaricom',
  'query_not_asked': 'Could not ask Safaricom',
  'query_failed': 'Safaricom could not say',
  'status_pending': 'Still pending',
};

/// What came back for one payout when it was sent, in plain words.
String sentWords(Map item) {
  final err = item['error'] as String?;
  if (err != null) return (item['message'] as String?)?.trim().isNotEmpty == true ? '${item['message']}'.replaceFirstMapped(RegExp(r'^.'), (m) => m[0]!.toUpperCase()) : plainReason(err, '');
  final st = item['state'] as int? ?? -1;
  return switch (st) { 4 => 'Paid', 3 => 'Sent: waiting for Safaricom', 2 => 'Sending', 5 => 'Failed', 6 => 'Needs checking', _ => st >= 0 && st < payoutSteps.length ? payoutSteps[st] : '' };
}

// ---------- paying: by hand or by M-Pesa ----------

/// "Pay": then the way. 'mpesa' or 'hand' (null = closed). M-Pesa is offered only where payouts can be prepared.
Future<String?> chooseWay(BuildContext context, {required String title}) {
  final s = School.of(context);
  final canMpesa = s.access.anywhere('disbursements', 'prepare') && s.db.hasTable('disbursements');
  if (!canMpesa) return Future.value('hand');
  return openSheet<String>(context, title: title, builder: (c) {
    final set = payoutSettings(s.db);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Group(title: '', top: 0, children: [
        Item(
          key: const Key('way-mpesa'),
          icon: Icons.smartphone_outlined,
          title: 'M-Pesa',
          meta: set.enabled ? 'Prepared here, approved by someone else, then sent by a third person with a code.' : 'Prepared and approved here, then sent. Not switched on for this school yet: an owner switches it on in Finance settings.',
          chevron: true,
          onTap: () => Navigator.of(c).pop('mpesa'),
        ),
        Item(key: const Key('way-hand'), icon: Icons.payments_outlined, title: 'By hand', meta: 'Cash, bank or cheque. You say how it was paid and it is recorded.', chevron: true, onTap: () => Navigator.of(c).pop('hand')),
      ]),
    ]);
  });
}

/// One payout for one thing (an advance or a loan): prepared here, approved by someone else on the Payouts tab.
Future<void> preparePayout(BuildContext context, {required int purpose, required List<int> user, List<int>? run, List<int>? ref, required String what}) async {
  final s = School.of(context);
  final id = newId();
  s.sync.act('disbursements', 'prepare', DisbursementsPrepare(id: id, purpose: Int64(purpose), user: user, run: run, ref: ref, provider: Int64(1)), what: what);
  done('Prepared. Someone else approves it on the Payouts tab, then it is sent.', offline: !s.sync.online);
}

Future<void> payLoan(BuildContext context, Map<String, Object?> l) async {
  final way = await chooseWay(context, title: 'Pay out ${_c(School.of(context), l['amount'] as int?)}');
  if (way == null || !context.mounted) return;
  if (way == 'hand') return payLoanByHand(context, l);
  return preparePayout(context, purpose: 2, user: l['user'] as List<int>, ref: l['id'] as List<int>, what: 'Prepared the M-Pesa payout of a loan for ${l['name']}');
}

Future<void> payAdvance(BuildContext context, Map<String, Object?> a) async {
  final way = await chooseWay(context, title: 'Pay out ${_c(School.of(context), a['amount'] as int?)}');
  if (way == null || !context.mounted) return;
  if (way == 'hand') return payAdvanceByHand(context, a);
  return preparePayout(context, purpose: 1, user: a['user'] as List<int>, ref: a['id'] as List<int>, what: 'Prepared the M-Pesa payout of an advance for ${a['name']}');
}

/// A run by M-Pesa: one payout for each payslip that has no expense yet and no payout going (a failed or cancelled one may be prepared again).
Future<void> prepareRun(BuildContext context, List<int> run) async {
  final s = School.of(context);
  final relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int? ?? 0) == 1;
  final slips = s.db.select('SELECT p.*, u.name AS name FROM payslips p LEFT JOIN users u ON u.id = p.user WHERE p.run = ? AND p.expense IS NULL', [run]);
  if (slips.isEmpty) {
    await inform(context, title: 'Everyone is paid', body: 'Every payslip of this run has its payment.');
    return;
  }
  if (!relaxed && slips.length < s.db.count('SELECT count(*) FROM payslips WHERE run = ?', [run]) + 1 && s.db.count('SELECT count(*) FROM payslips WHERE run = ? AND user = ?', [run, s.meBytes]) > 0) {
    await inform(context, title: 'You are paid in this run', body: 'Someone else prepares, approves and sends the payments of a run you are paid in.');
    return;
  }
  final open = {for (final d in s.db.select('SELECT user, state FROM disbursements WHERE purpose = 0 AND run = ?', [run])) if (!const [5, 7, 8].contains(d['state'])) hexOf(d['user'])};
  final todo = [for (final p in slips) if (!open.contains(hexOf(p['user']))) p];
  if (todo.isEmpty) {
    await inform(context, title: 'Payments are already prepared', body: 'Every payslip without a payment already has one going. See the Payouts tab.');
    return;
  }
  final total = todo.fold<int>(0, (t, p) => t + (p['net'] as int));
  if (!await confirm(context, title: 'Prepare ${people(todo.length)} for M-Pesa?', body: '${peopleAndTotal(s, todo.length, total)}. Nothing is sent yet: someone else approves them on the Payouts tab, then a person with the right to send sends them with a code. Whole shillings are sent; the cents carry to the next pay.', yes: 'Prepare')) return;
  for (final p in todo) {
    final id = newId();
    s.sync.act('disbursements', 'prepare', DisbursementsPrepare(id: id, purpose: Int64(0), user: p['user'] as List<int>, run: run, provider: Int64(1)), what: 'Prepared the M-Pesa payment of ${p['name']}');
  }
  done('${people(todo.length)} prepared. Someone else approves them on the Payouts tab.', offline: !s.sync.online);
}

// ---------- the Payouts tab ----------

/// The payouts, grouped; what needs checking is always first. Reads only the school's rows.
class PayoutsTab extends StatelessWidget {
  const PayoutsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> rows, List<Map<String, Object?>> recon, PayoutSettings set})>(
      tables: const {'disbursements', 'recon', 'payset', 'users'},
      query: (db, s) => (
        rows: db.hasTable('disbursements') ? db.select('SELECT d.*, u.name AS name FROM disbursements d LEFT JOIN users u ON u.id = d.user ORDER BY d.created DESC') : const [],
        recon: db.hasTable('recon') ? db.select('SELECT r.*, u.name AS name FROM recon r LEFT JOIN disbursements d ON d.id = r.disbursement LEFT JOIN users u ON u.id = d.user WHERE r.status = 0 ORDER BY r.created') : const [],
        set: payoutSettings(db),
      ),
      builder: (context, d) {
        final a = s.access;
        final online = s.sync.online;
        final groups = {for (final g in payoutGroups) g: <Map<String, Object?>>[]};
        for (final r in d.rows) {
          groups[payoutGroup(r)]!.add(r);
        }
        final check = groups['Needs checking']!;
        final toSend = [for (final r in groups['To send']!) if (r['provider'] != 0) r];
        final canSend = a.anywhere('disbursements', 'send');
        final sendTotal = toSend.fold<int>(0, (t, r) => t + (r['amount'] as int));
        final nCheck = check.length + d.recon.length;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (nCheck > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Note(key: const Key('needs-checking-banner'), '${nCheck == 1 ? '1 thing needs' : '$nCheck things need'} checking. Look at ${nCheck == 1 ? 'it' : 'them'} first: a payment that is not settled, or a difference between the payments and the books.', tint: Tint.red, icon: Icons.warning_amber_rounded),
            ),
          if (d.set.paused) Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('paused-note'), 'Sending is paused. Nothing is sent until an owner resumes it in Finance settings.', tint: Tint.amber, icon: Icons.pause_circle_outline)),
          if (!d.set.enabled && d.rows.every((r) => r['provider'] == 0)) Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('mpesa-off-note'), 'M-Pesa payouts are off. An owner switches them on in Finance settings. Until then salaries, advances and loans are paid by hand.', tint: Tint.muted)),
          if (!online && toSend.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('offline-note'), 'You are offline. Sending needs the connection, and nothing is ever saved to send later. Connect, then send.', tint: Tint.amber, icon: Icons.cloud_off)),
          if (check.isNotEmpty || d.recon.isNotEmpty)
            Group(title: 'Needs checking · $nCheck', top: 18, children: [
              for (final r in check) _row(context, s, r, online, canSend),
              for (final r in d.recon)
                Item(
                  key: ValueKey('recon-${r['key']}'),
                  icon: Icons.swap_horiz,
                  tint: Tint.red,
                  title: reconKinds[r['kind']] ?? 'A difference',
                  meta: '${r['name'] != null ? '${r['name']} · ' : ''}${r['detail']}',
                  action: a.anywhere('recon', 'resolve') ? 'Resolve' : null,
                  onAction: () => resolveRecon(context, r),
                  onTap: r['disbursement'] == null ? null : () => go(context, PayoutPage(id: hexOf(r['disbursement']))),
                ),
            ]),
          if (groups['To approve']!.isNotEmpty) Group(title: 'To approve · ${groups['To approve']!.length}', top: 18, children: [for (final r in groups['To approve']!) _row(context, s, r, online, canSend)]),
          if (groups['To send']!.isNotEmpty)
            Group(title: 'Ready to send · ${groups['To send']!.length}', top: 18, children: [
              if (toSend.length > 1 && canSend)
                Item(
                  key: const Key('send-all-row'),
                  icon: Icons.send_outlined,
                  tint: Tint.teal,
                  title: 'Send all ${toSend.length}',
                  meta: '${peopleAndTotal(s, toSend.length, sendTotal)}${toSend.any(isSimulated) ? ' · Simulated' : ''}',
                  trailing: _sendButton(const Key('send-all'), online, () => sendPayouts(context, toSend), 'Send all'),
                ),
              for (final r in groups['To send']!) _row(context, s, r, online, canSend),
            ]),
          if (groups['On its way']!.isNotEmpty) Group(title: 'On its way · ${groups['On its way']!.length}', top: 18, children: [for (final r in groups['On its way']!) _row(context, s, r, online, canSend)]),
          if (groups['Failed']!.isNotEmpty) Group(title: 'Failed · ${groups['Failed']!.length}', top: 18, children: [for (final r in groups['Failed']!) _row(context, s, r, online, canSend)]),
          if (groups['Paid']!.isNotEmpty) Group(title: 'Paid · ${groups['Paid']!.length}', top: 18, children: [for (final r in groups['Paid']!.take(30)) _row(context, s, r, online, canSend)]),
          if (groups['Cancelled']!.isNotEmpty) Group(title: 'Cancelled and reversed · ${groups['Cancelled']!.length}', top: 18, children: [for (final r in groups['Cancelled']!.take(20)) _row(context, s, r, online, canSend)]),
          if (d.rows.isEmpty && d.recon.isEmpty)
            const EmptyPage(icon: Icons.send_outlined, title: 'No payouts yet', body: 'Choose Pay on a salary run, an advance or a loan, then M-Pesa. Each payment is prepared by one person, approved by another and sent by a third.'),
        ]);
      },
    );
  }

  Widget _row(BuildContext context, SchoolCtx s, Map<String, Object?> r, bool online, bool canSend) {
    final a = s.access;
    final st = r['state'] as int;
    final id = hexOf(r['id']);
    final mine = hexOf(r['user']) == s.me;
    Widget? send;
    String? action;
    VoidCallback? onAction;
    if (st == 0 && !mine && a.anywhere('disbursements', 'approve')) {
      action = 'Approve';
      onAction = () => approvePayout(context, r);
    } else if (st == 1 && r['provider'] == 0 && !mine && a.anywhere('disbursements', 'record')) {
      action = 'Record';
      onAction = () => recordPayout(context, r);
    } else if (st == 1 && r['provider'] != 0 && canSend && !mine) {
      send = _sendButton(Key('send-$id'), online, () => sendPayouts(context, [r]), 'Send');
    } else if (st == 5 && a.anywhere('disbursements', 'retry')) {
      action = 'Try again';
      onAction = () => retryPayout(context, r);
    }
    return Item(
      key: ValueKey('payout-$id'),
      icon: needsChecking(r) ? Icons.warning_amber_rounded : st == 4 ? Icons.check_circle_outline : st == 5 ? Icons.error_outline : Icons.send_outlined,
      tint: needsChecking(r) || st == 5 ? Tint.red : st == 4 ? Tint.teal : st >= 7 ? Tint.muted : Tint.ink,
      title: '${r['name'] ?? 'Someone'} · ${_c(s, r['amount'] as int?)}',
      tag: isSimulated(r) ? 'Simulated' : null,
      tagTint: Tint.amber,
      meta: [
        payoutPurpose(r['purpose']),
        payoutState(r),
        if (r['hint'] != null && r['provider'] != 0) '${r['hint']}',
        if (r['receipt'] != null) 'Receipt ${r['receipt']}',
        if (r['reason'] != null && (st == 5 || st == 6)) '${r['reason']}',
      ].join(' · '),
      action: action,
      onAction: onAction,
      trailing: send,
      onTap: () => go(context, PayoutPage(id: id)),
    );
  }
}

/// The send button: disabled, with the reason said on the page, when there is no connection.
Widget _sendButton(Key key, bool online, VoidCallback onSend, String label) => Tooltip(
  message: online ? label : 'Sending needs a connection',
  child: Padding(padding: const EdgeInsets.only(right: 10), child: SizedBox(height: 36, child: FilledButton(key: key, onPressed: online ? onSend : null, child: Text(label)))),
);

// ---------- one payout ----------

class PayoutPage extends StatelessWidget {
  const PayoutPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? d, List<Map<String, Object?>> steps, List<Map<String, Object?>> recon})>(
      tables: const {'disbursements', 'dsteps', 'recon', 'users'},
      query: (db, s) => (
        d: db.first('''SELECT d.*, u.name AS name, pr.name AS preparer_name, ap.name AS approver_name, se.name AS sender_name FROM disbursements d LEFT JOIN users u ON u.id = d.user
            LEFT JOIN users pr ON pr.id = d.preparer LEFT JOIN users ap ON ap.id = d.approver LEFT JOIN users se ON se.id = d.sender WHERE d.id = ?''', [bytesOf(id)]),
        steps: db.hasTable('dsteps') ? db.select('SELECT t.*, u.name AS who_name FROM dsteps t LEFT JOIN users u ON u.id = t.who WHERE t.disbursement = ? ORDER BY t.at', [bytesOf(id)]) : const [],
        recon: db.hasTable('recon') ? db.select('SELECT * FROM recon WHERE disbursement = ? ORDER BY created', [bytesOf(id)]) : const [],
      ),
      builder: (context, v) {
        final d = v.d;
        if (d == null) return const AreaPage(title: 'Payout', children: [Note('This payout is not here any more.')]);
        final a = s.access;
        final st = d['state'] as int;
        final mine = hexOf(d['user']) == s.me;
        final online = s.sync.online;
        final name = (d['name'] as String?) ?? 'Someone';
        final carry = d['carry'] as int? ?? 0;
        return AreaPage(
          title: name,
          subtitle: '${payoutPurpose(d['purpose'])} · ${_c(s, d['amount'] as int?)} · ${payoutState(d)}',
          tools: [
            if (st == 0 && !mine && a.anywhere('disbursements', 'approve')) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => approvePayout(context, d)),
            if (st == 1 && d['provider'] != 0 && !mine && a.anywhere('disbursements', 'send')) Tip(key: const Key('send-tool'), icon: Icons.send_outlined, label: 'Send', primary: true, onPressed: online ? () => sendPayouts(context, [d]) : null),
            if (st == 1 && d['provider'] == 0 && !mine && a.anywhere('disbursements', 'record')) Tip(icon: Icons.payments_outlined, label: 'Record', primary: true, onPressed: () => recordPayout(context, d)),
            if (st == 6 && !mine && a.anywhere('disbursements', 'settle')) Tip(icon: Icons.fact_check_outlined, label: 'Settle', primary: true, onPressed: () => settlePayout(context, d)),
            if (st == 5 && a.anywhere('disbursements', 'retry')) Tip(icon: Icons.refresh, label: 'Retry', primary: true, onPressed: () => retryPayout(context, d)),
            if ((st == 3 || st == 6) && a.anywhere('disbursements', 'recheck')) Tip(icon: Icons.sync, label: 'Check', onPressed: () => recheckPayout(context, d)),
            if ((st == 0 || st == 1) && d['provider'] != 0 && a.anywhere('disbursements', 'confirm')) Tip(key: const Key('confirm-number'), icon: Icons.phone_android, label: 'Number', onPressed: online ? () => confirmNumber(context, d) : null),
            if (st == 4 && a.anywhere('disbursements', 'reverse')) Tip(icon: Icons.undo, label: 'Reverse', onPressed: () => reversePayout(context, d)),
            if ((st == 0 || st == 1) && a.anywhere('disbursements', 'cancel')) Tip(icon: Icons.block, label: 'Cancel', onPressed: () => cancelPayout(context, d)),
          ],
          children: [
            if (isSimulated(d)) Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('simulated-note'), 'Simulated. This is a test school: no real money moves, and the receipt starts with SIM.', tint: Tint.amber, icon: Icons.info_outline)),
            if (needsChecking(d)) Padding(padding: const EdgeInsets.only(top: 14), child: Note('This payment needs checking. ${st == 6 ? 'Nobody could say whether it was paid. Look in the M-Pesa portal, then settle it here.' : 'There is a difference between it and the books. Resolve it below.'}', tint: Tint.red, icon: Icons.warning_amber_rounded)),
            if (!online && st == 1 && d['provider'] != 0) Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('offline-note'), 'You are offline. Sending needs the connection, and nothing is saved to send later.', tint: Tint.amber, icon: Icons.cloud_off)),
            Group(title: 'The payment', top: 18, children: [
              Item(icon: Icons.person_outline, title: 'To', right: name),
              Item(icon: Icons.tag, title: 'For', right: payoutPurpose(d['purpose'])),
              Item(icon: Icons.payments_outlined, title: 'Amount', right: _c(s, d['amount'] as int?), meta: d['entitlement'] != d['amount'] ? 'Owed ${_c(s, d['entitlement'] as int?)}. Whole shillings are sent.' : null),
              if (carry > 0) Item(icon: Icons.arrow_forward, title: 'Carried to the next pay', right: _c(s, carry), meta: 'The cents that cannot be sent are added to the next pay.'),
              Item(icon: Icons.account_balance_outlined, title: 'How', right: payoutProvider(d['provider']), rightTint: isSimulated(d) ? Tint.amber : Tint.muted),
              if (d['hint'] != null && d['provider'] != 0) Item(icon: Icons.call_outlined, title: 'Phone', right: '${d['hint']}'),
              if (d['receipt'] != null) Item(key: const Key('payout-receipt'), icon: Icons.receipt_outlined, tint: Tint.teal, title: 'Receipt', right: '${d['receipt']}'),
              if (d['fee'] != null) Item(icon: Icons.price_change_outlined, title: 'M-Pesa fee', right: _c(s, d['fee'] as int?), meta: 'The school pays it; it is not taken from the person.'),
              if (d['note'] != null) Item(icon: Icons.notes_outlined, title: 'Note', meta: '${d['note']}'),
            ]),
            Group(title: 'Who did what', top: 18, children: [
              Item(icon: Icons.edit_note, title: 'Prepared by', right: '${d['preparer_name'] ?? ''}', meta: when(d['created'] as int?)),
              if (d['approver_name'] != null) Item(icon: Icons.how_to_reg_outlined, title: 'Approved by', right: '${d['approver_name']}', meta: when(d['approved'] as int?)),
              if (d['sender_name'] != null) Item(icon: Icons.send_outlined, title: d['provider'] == 0 ? 'Recorded by' : 'Sent by', right: '${d['sender_name']}', meta: when(d['sent'] as int?)),
              if (d['reason'] != null) Item(icon: Icons.info_outline, tint: st == 5 || st == 6 ? Tint.red : Tint.ink, title: st == 5 ? 'Why it failed' : 'Note', meta: '${d['reason']}'),
            ]),
            if (v.recon.isNotEmpty)
              Group(title: 'Differences', top: 18, children: [
                for (final r in v.recon)
                  Item(
                    key: ValueKey('recon-${r['key']}'),
                    icon: r['status'] == 0 ? Icons.swap_horiz : Icons.check_circle_outline,
                    tint: r['status'] == 0 ? Tint.red : Tint.teal,
                    title: reconKinds[r['kind']] ?? 'A difference',
                    meta: '${r['detail']}${r['note'] != null ? ' · Resolved: ${r['note']}' : ''}',
                    action: r['status'] == 0 && a.anywhere('recon', 'resolve') ? 'Resolve' : null,
                    onAction: () => resolveRecon(context, r),
                  ),
              ]),
            Group(title: 'Steps', top: 18, children: [
              for (final t in v.steps)
                Item(
                  icon: Icons.history,
                  title: payoutStepWords['${t['what']}'] ?? '${t['what']}'.replaceAll('_', ' '),
                  meta: '${when(t['at'] as int?)}${t['who_name'] != null ? ' · ${t['who_name']}' : ''}${t['detail'] != null && !'${t['detail']}'.contains(RegExp(r'^\d+:')) ? ' · ${t['detail']}' : ''}',
                ),
            ]),
          ],
        );
      },
    );
  }
}

// ---------- the steps ----------

Future<void> approvePayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  s.sync.act('disbursements', 'approve', DisbursementsApprove(id: d['id'] as List<int>), what: 'Approved the payout to ${d['name']}');
  done('Approved. Someone with the right to send can send it now.', offline: !s.sync.online);
}

Future<void> cancelPayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Cancel this payout?', intro: 'Nothing is sent. You can prepare it again afterwards.', submit: 'Cancel it', danger: true, fields: const [FieldSpec('reason', 'Why', max: 200)], onSubmit: (v) async {
    s.sync.act('disbursements', 'cancel', DisbursementsCancel(id: d['id'] as List<int>, reason: v.text('reason')), what: 'Cancelled the payout to ${d['name']}');
  });
  if (ok) done('Cancelled.', offline: !s.sync.online);
}

Future<void> retryPayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Try this payment again?', body: 'The first attempt failed, and Safaricom or a person confirmed it. A new payment is prepared for ${d['name']}: ${_c(s, d['entitlement'] as int?)}. It needs approving and sending again.', yes: 'Try again')) return;
  s.sync.act('disbursements', 'retry', DisbursementsRetry(id: newId(), previous: d['id'] as List<int>), what: 'Prepared another attempt for ${d['name']}');
  done('Prepared again. Approve it, then send it.', offline: !s.sync.online);
}

Future<void> recordPayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final guard = ReferenceGuard();
  final ok = await openForm(context, title: 'Record as paid by hand', intro: 'Say that ${d['name']} was paid ${_c(s, d['amount'] as int?)} by hand. This posts one expense.', submit: 'Record', fields: const [FieldSpec('receipt', 'Reference or receipt', max: 40)], onSubmit: (v) async {
    guard.check(v.text('receipt'));
    s.sync.act('disbursements', 'record', DisbursementsRecord(id: d['id'] as List<int>, receipt: v.text('receipt')), what: 'Recorded the payout to ${d['name']} as paid by hand');
  });
  if (ok) done('Recorded.', offline: !s.sync.online);
}

Future<void> recheckPayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  s.sync.act('disbursements', 'recheck', DisbursementsRecheck(id: d['id'] as List<int>), what: 'Asked Safaricom about a payout again');
  done('Asking Safaricom again. The answer shows here.', offline: !s.sync.online);
}

Future<void> settlePayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Settle this payment',
    intro: 'Nobody could say what became of the payment to ${d['name']}. Look in the M-Pesa portal, then say what you saw.',
    submit: 'Settle',
    fields: const [
      FieldSpec('paid', 'What you saw', type: FieldType.select, required: true, value: '1', options: [('1', 'It was paid'), ('0', 'It was not sent')]),
      FieldSpec('receipt', 'M-Pesa receipt number', max: 40, hint: 'Needed when it was paid'),
      FieldSpec('reason', 'What you saw', required: true, max: 200),
    ],
    onSubmit: (v) async {
      final paid = v.text('paid') == '1';
      if (paid && v.text('receipt') == null) throw ApiError(0, 'receipt_required', 'Type the M-Pesa receipt number.');
      s.sync.act('disbursements', 'settle', DisbursementsSettle(id: d['id'] as List<int>, paid: paid, receipt: v.text('receipt'), reason: v.text('reason')!), what: 'Settled a payout by hand');
    },
  );
  if (ok) done('Settled.', offline: !s.sync.online);
}

Future<void> reversePayout(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Reverse this payment', intro: 'The money came back. The expense is reversed with it, and what it paid is owed again. Only an owner can do this.', submit: 'Reverse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 200)], onSubmit: (v) async {
    s.sync.act('disbursements', 'reverse', DisbursementsReverse(id: d['id'] as List<int>, reason: v.text('reason')!), what: 'Reversed a payout');
  });
  if (ok) done('Reversed.', offline: !s.sync.online);
}

Future<void> resolveRecon(BuildContext context, Map<String, Object?> r) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Resolve this difference', intro: '${reconKinds[r['kind']] ?? 'A difference'}. ${r['detail']} Say what was done about it.', submit: 'Resolve', fields: const [FieldSpec('note', 'What was done', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('recon', 'resolve', ReconResolve(key: r['key'] as String, note: v.text('note')!), what: 'Resolved a difference in the payouts');
  });
  if (ok) done('Resolved.', offline: !s.sync.online);
}

/// Finance agrees to pay a phone number that was changed in the last 7 days, or that is not the number shown when the payment was prepared.
Future<void> confirmNumber(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  if (!s.sync.online) return toast('Confirming a number needs a connection.', bad: true);
  if (!await confirm(
    context,
    title: 'Confirm the phone number?',
    body: 'Do this only if ${d['name']} has been asked, and the number is right. It is needed when the number was changed in the last 7 days, or when it is not the one shown when this payment was prepared (${d['hint'] ?? 'hidden'}). It covers this payment only, and only this number.',
    yes: 'Confirm number',
  )) {
    return;
  }
  try {
    await api.payoutConfirm(s.id, hexOf(d['id']));
    done('Number confirmed. The payment can be sent now.');
  } catch (e) {
    toast(plainReason(e is ApiError ? e.code : '', e is ApiError ? e.message : errorText(e)), bad: true);
  }
}

// ---------- sending ----------

/// Send approved payouts: what will happen (people, total, balance, Simulated), then a one-time code sent to your own phone, then the send. Needs the connection.
Future<void> sendPayouts(BuildContext context, List<Map<String, Object?>> rows) async {
  final s = School.of(context);
  if (!s.sync.online) {
    await inform(context, title: 'Sending needs a connection', body: 'Nothing is saved to send later. Connect, then send.');
    return;
  }
  await showDialog<void>(context: context, barrierDismissible: false, builder: (c) => School(ctx: s, child: SendFlow(rows: rows)));
}

/// The send dialog: summary, code, results.
class SendFlow extends StatefulWidget {
  const SendFlow({super.key, required this.rows});
  final List<Map<String, Object?>> rows;
  @override
  State<SendFlow> createState() => _SendFlowState();
}

class _SendFlowState extends State<SendFlow> {
  int _stage = 0; // 0 summary · 1 code · 2 results
  bool _busy = false;
  String? _error;
  List<Map>? _items;
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  List<String> get _ids => [for (final r in widget.rows) hexOf(r['id'])];

  Future<void> _ask() async {
    final s = School.of(context);
    setState(() => (_busy = true, _error = null));
    try {
      await api.payoutCode(s.id, _ids);
      if (mounted) setState(() => (_busy = false, _stage = 1));
    } catch (e) {
      if (mounted) setState(() => (_busy = false, _error = _words(e)));
    }
  }

  Future<void> _send() async {
    final s = School.of(context);
    final code = _code.text.trim();
    if (code.isEmpty) return setState(() => _error = 'Type the code that was sent to your phone.');
    setState(() => (_busy = true, _error = null));
    try {
      final r = await api.payoutSend(s.id, _ids, code);
      if (mounted) setState(() => (_busy = false, _stage = 2, _items = listOf(r['items'])));
    } catch (e) {
      if (mounted) setState(() => (_busy = false, _error = _words(e)));
    }
  }

  String _words(Object e) => e is ApiError ? plainReason(e.code, e.message) : errorText(e);

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final total = widget.rows.fold<int>(0, (t, r) => t + (r['amount'] as int));
    final sim = widget.rows.where(isSimulated).length;
    final set = payoutSettings(s.db);
    final online = s.sync.online;
    final canConfirm = s.access.anywhere('disbursements', 'confirm');
    return AlertDialog(
      title: Text(_stage == 2 ? 'Sent' : 'Send by M-Pesa'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_stage < 2) ...[
              Text(peopleAndTotal(s, widget.rows.length, total), key: const Key('send-summary'), style: Ex.heading(size: 18)),
              const SizedBox(height: 6),
              if (sim > 0) Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [const Pill('Simulated', tint: Tint.amber), const SizedBox(width: 8), Expanded(child: Text(sim == widget.rows.length ? 'No real money moves.' : '$sim of them are simulated: no real money moves for those.', style: Ex.text(size: 13, color: kMuted)))])),
              for (final r in widget.rows.take(8)) Text('${r['name']} · ${_c(s, r['amount'] as int?)}${r['hint'] != null ? ' · ${r['hint']}' : ''}', style: Ex.text(size: 13.5, color: kBody)),
              if (widget.rows.length > 8) Text('and ${widget.rows.length - 8} more', style: Ex.text(size: 13, color: kMuted)),
              const SizedBox(height: 8),
              Text(set.balance == null ? 'The balance of the payout account is not known.' : 'Balance of the payout account: ${_c(s, set.balance)}${set.balanceAt == null ? '' : ' (${when(set.balanceAt)})'}.', key: const Key('send-balance'), style: Ex.text(size: 13, color: kMuted)),
              const SizedBox(height: 8),
              Text(_stage == 0 ? 'A one-time code is sent to your own phone. It protects the money: it works only for this payment.' : 'A code was sent to your phone. Type it here.', style: Ex.text(size: 13.5, color: kBody)),
              if (_stage == 1) Padding(padding: const EdgeInsets.only(top: 10), child: TextField(key: const Key('send-code'), controller: _code, autofocus: true, keyboardType: TextInputType.number, decoration: box(hint: 'The code'), onSubmitted: (_) => _send())),
              if (!online) Padding(padding: const EdgeInsets.only(top: 10), child: Note('You are offline. Sending needs the connection.', tint: Tint.amber, icon: Icons.cloud_off)),
            ] else ...[
              for (final i in _items ?? const <Map>[])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${widget.rows.where((r) => hexOf(r['id']) == i['id']).map((r) => r['name']).firstOrNull ?? 'Payment'}', style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                    Text(sentWords(i), key: ValueKey('sent-${i['id']}'), style: Ex.text(size: 13.5, color: i['error'] != null || i['state'] == 5 || i['state'] == 6 ? Ex.redInk : kBody)),
                    if (i['error'] == 'number_new' && canConfirm)
                      Padding(padding: const EdgeInsets.only(top: 4), child: OutlinedButton(onPressed: () async {
                        final r = widget.rows.firstWhere((r) => hexOf(r['id']) == i['id']);
                        await confirmNumber(context, r);
                      }, child: const Text('Confirm number'))),
                  ]),
                ),
              const Text('Whatever is not paid yet shows under Needs checking or On its way on the Payouts tab.'),
            ],
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
          ]),
        ),
      ),
      actions: [
        if (_stage < 2) TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        if (_stage == 0) FilledButton(key: const Key('send-ask'), onPressed: _busy || !online ? null : _ask, child: Text(_busy ? 'Asking…' : 'Send me a code')),
        if (_stage == 1) FilledButton(key: const Key('send-go'), onPressed: _busy || !online ? null : _send, child: Text(_busy ? 'Sending…' : 'Send')),
        if (_stage == 2) FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
      ],
    );
  }
}

/// The state of one payslip of a run, for the run page: paid, failed, needs checking, in progress or not yet.
Tint payTint(String word) => switch (word) { 'Paid' => Tint.teal, 'Failed' || 'Needs checking' => Tint.red, 'Not yet' => Tint.muted, _ => Tint.amber };

/// The month of a run, for words about it.
String runMonth(int month) => monthName(month);

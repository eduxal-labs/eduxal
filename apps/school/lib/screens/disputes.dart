// Disputes about payments marked paid but never received (a month's pay, an advance, a loan, by hand or by M-Pesa).
//  * the person's side: every payment to them with how, when, the reference and the number it went to, and two short choices ("I got it", "I didn't get it");
//    the form that says what happened; their disputes with a timeline that is never edited;
//  * finance's side: the Disputes list (filters, "needs you", the owners' pattern banner), one dispute with what each person may do (the people who paid it cannot
//    answer it), what happens next once it is agreed, and opening one for a person who cannot.
// The school holds every rule (src/disputes.ts); this file shows its rows and offers only what it would allow.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/dispute_data.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'dispute_actions.dart';
import 'file_queue.dart';
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'office_b_common.dart';
import 'salary_data.dart' show plainCash;

String _c(SchoolCtx s, int? cents) => plainCash(s.cash(cents));

/// What a payment was for, as a short phrase: "December 2026 pay", "Advance: Medical", "Loan: School fees".
String receiptWhat(Map<String, Object?> r) => switch (r['kind']) {
  0 => r['month'] is int ? '${monthName(r['month'] as int)} pay' : 'Month\'s pay',
  1 => 'Advance${r['areason'] != null ? ': ${r['areason']}' : ''}',
  2 => 'Loan${r['lreason'] != null ? ': ${r['lreason']}' : ''}',
  _ => 'Payment',
};

// ---------- a payment, with the person's two choices ----------

/// One payment that was marked paid: how, when, the reference and the number it went to, and "I got it" / "I didn't get it".
/// With [behalfName] it is finance looking at someone else's payments: the one choice is to open a dispute for them.
class ReceiptRow extends StatelessWidget {
  const ReceiptRow({super.key, required this.r, this.behalfName});
  final Map<String, Object?> r;
  final String? behalfName;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final hex = hexOf(r['id']);
    final mine = hexOf(r['user']) == s.me;
    final reversed = receiptReversed(r);
    final confirmed = r['confirmed'] != null;
    final hasDispute = r['did'] != null;
    final dstatus = r['dstatus'] as int?;
    final may = canDispute(r, dstatus);
    final old = !reversed && tooOld(r) && !hasDispute;
    final ref = r['reference'] as String?;
    final facts = [
      '${receiptHow(r, payMethod)} · ${when(r['paid'] as int?)}',
      if (ref != null && ref.isNotEmpty) 'Reference $ref' else 'No reference',
      if (r['hint'] != null) 'To ${r['hint']}',
    ];
    final show = behalfName == null ? mine : true;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(width: 28, child: Icon(Icons.payments_outlined, size: 20, color: kBody)),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(receiptWhat(r), style: Ex.text(size: 15, height: 1.3)),
              if (r['provider'] == 2) const Pill('Simulated', tint: Tint.amber),
              if (reversed) const Pill('Reversed', tint: Tint.amber),
              if (r['state'] == 2) const Pill('Paid in part', tint: Tint.amber),
            ]),
          ),
          const SizedBox(width: 10),
          Text(_c(s, r['amount'] as int?), style: Ex.text(size: 14, weight: FontWeight.w600, color: kBody)),
        ]),
        Padding(
          padding: const EdgeInsets.only(left: 40, top: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final f in facts) Text(f, style: Ex.text(size: 13, color: kMuted, height: 1.4)),
            if (reversed) Padding(padding: const EdgeInsets.only(top: 6), child: Text('This payment was reversed in the books. It can be paid again.', key: ValueKey('reversed-$hex'), style: Ex.text(size: 13, color: Tint.amber.fg, height: 1.4))),
            if (show && confirmed && !reversed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF00695C)),
                  const SizedBox(width: 6),
                  Text('You said you got it', key: ValueKey('confirmed-$hex'), style: Ex.text(size: 13, weight: FontWeight.w600, color: Tint.teal.fg)),
                ]),
              ),
            if (hasDispute)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: InkWell(
                  key: ValueKey('see-dispute-$hex'),
                  onTap: () => go(context, DisputePage(id: hexOf(r['did']))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.flag_outlined, size: 16, color: kBody),
                    const SizedBox(width: 6),
                    Flexible(child: Text('Dispute ${numberOf(r['dnumber'])} · ${disputeState({'status': dstatus, 'how': r['dhow']}, mine: mine)}', style: Ex.text(size: 13, weight: FontWeight.w600, color: kBody))),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 18, color: Ex.faint),
                  ]),
                ),
              ),
            if (old) Padding(padding: const EdgeInsets.only(top: 8), child: Text('More than 2 years ago: it can no longer be disputed here. Ask an owner.', key: ValueKey('old-$hex'), style: Ex.text(size: 13, color: kMuted, height: 1.4))),
            if (show && !reversed && (may || (!confirmed && !hasDispute && !old)))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  if (behalfName == null && !confirmed && !hasDispute && !old)
                    SizedBox(height: 38, child: OutlinedButton(key: ValueKey('got-it-$hex'), style: _small, onPressed: () => confirmReceipt(context, r), child: const Text('I got it'))),
                  if (may && behalfName == null)
                    SizedBox(height: 38, child: OutlinedButton(key: ValueKey('not-got-$hex'), style: _small, onPressed: () => go(context, DisputeFormPage(receipt: r)), child: const Text('I didn\'t get it'))),
                  if (may && behalfName != null)
                    SizedBox(height: 38, child: OutlinedButton(key: ValueKey('open-for-$hex'), style: _small, onPressed: () => go(context, DisputeFormPage(receipt: r, behalfName: behalfName)), child: Text('Open for ${firstWord(behalfName!)}'))),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

String firstWord(String name) => name.trim().split(' ').first;

final _small = OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)));

// ---------- the Pay page: my disputes and the payments made to me ----------

/// On the Pay page: the disputes of this person, then every payment made to them with its two choices.
class PaymentsToMe extends StatefulWidget {
  const PaymentsToMe({super.key});
  @override
  State<PaymentsToMe> createState() => _PaymentsToMeState();
}

class _PaymentsToMeState extends State<PaymentsToMe> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> receipts, List<Map<String, Object?>> disputes})>(
      tables: const {'payreceipts', 'disputes', 'runs', 'advances', 'staffloans'},
      query: (db, s) => (
        receipts: receiptsOf(db, s.meBytes),
        disputes: db.hasTable('disputes') ? db.select('SELECT d.*, a.reason AS areason, l.reason AS lreason, n.month AS month FROM disputes d LEFT JOIN advances a ON a.id = d.ref AND d.kind = 1 LEFT JOIN staffloans l ON l.id = d.ref AND d.kind = 2 LEFT JOIN runs n ON n.id = d.ref AND d.kind = 0 WHERE d.user = ? ORDER BY d.opened DESC', [s.meBytes]) : const [],
      ),
      builder: (context, d) {
        if (d.receipts.isEmpty && d.disputes.isEmpty) return const SizedBox.shrink();
        final shown = _all ? d.receipts : d.receipts.take(5).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.disputes.isNotEmpty)
            Group(title: 'My disputes', top: 18, children: [
              for (final x in d.disputes)
                Item(
                  key: ValueKey('my-dispute-${hexOf(x['id'])}'),
                  icon: Icons.flag_outlined,
                  tint: x['status'] == dAnswered || (x['status'] == dReceived && x['how'] == 1 && x['reopens'] == 0) ? Tint.amber : Tint.ink,
                  title: '${numberOf(x['number'])} · ${receiptWhat(x)}',
                  meta: '${disputeState(x, mine: true)} · ${claimOf(x['claim'])} · ${when(x['opened'] as int?)}',
                  right: _c(s, x['amount'] as int?),
                  waiting: x['number'] == 0,
                  onTap: () => go(context, DisputePage(id: hexOf(x['id']))),
                ),
            ]),
          if (d.receipts.isNotEmpty)
            Group(
              title: 'Payments to me',
              top: 18,
              children: [
                for (final r in shown) ReceiptRow(key: ValueKey('receipt-${hexOf(r['id'])}'), r: r),
                if (d.receipts.length > shown.length) Item(key: const Key('more-receipts'), icon: Icons.history, title: 'Show older payments', meta: '${d.receipts.length - shown.length} more', onTap: () => setState(() => _all = true)),
              ],
            ),
        ]);
      },
    );
  }
}

// ---------- the form: what happened ----------

/// "I didn't get it": what happened (never arrived, less than it says, wrong number or account), how much came when less, and a note. Finance uses the same form for someone else.
class DisputeFormPage extends StatefulWidget {
  const DisputeFormPage({super.key, required this.receipt, this.behalfName});
  final Map<String, Object?> receipt;
  final String? behalfName;
  @override
  State<DisputeFormPage> createState() => _DisputeFormPageState();
}

class _DisputeFormPageState extends State<DisputeFormPage> {
  int? _claim;
  final _got = TextEditingController();
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _got.dispose();
    _note.dispose();
    super.dispose();
  }

  static const _choices = [
    (0, 'Never arrived', 'Nothing came.'),
    (1, 'Less than it says', 'Some came, but not all of it.'),
    (2, 'Wrong number or account', 'It went to someone else.'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final r = widget.receipt;
    final other = widget.behalfName != null;
    final who = other ? widget.behalfName! : 'you';
    final ref = r['reference'] as String?;
    return AreaPage(
      title: other ? 'Open for ${firstWord(widget.behalfName!)}' : 'I didn\'t get it',
      subtitle: '${receiptWhat(r)} · ${_c(s, r['amount'] as int?)}',
      action: 'Send',
      asFab: false,
      onAction: _send,
      children: [
        const SizedBox(height: 14),
        Note(
          other
              ? 'Say what ${firstWord(who)} told you. Finance and the owners see it, and ${firstWord(who)} is told. Nobody who paid it answers it.'
              : 'Tell us what happened. Finance looks into it and answers you here. You do not lose anything by asking.',
        ),
        if (r['kind'] != 0)
          Padding(padding: const EdgeInsets.only(top: 10), child: Note('While it is open, nothing is taken from ${other ? 'their' : 'your'} pay for this ${paidKind(r['kind'])}.', tint: Tint.muted, icon: Icons.pause_circle_outline)),
        Group(title: 'The payment', top: 18, children: [
          Item(icon: Icons.payments_outlined, title: receiptHow(r, payMethod), meta: when(r['paid'] as int?), right: _c(s, r['amount'] as int?)),
          Item(icon: Icons.tag, title: ref != null && ref.isNotEmpty ? 'Reference $ref' : 'No reference'),
          if (r['hint'] != null) Item(icon: Icons.smartphone_outlined, title: 'Sent to ${r['hint']}'),
        ]),
        Group(title: 'What happened?', top: 18, children: [
          for (final c in _choices)
            Item(
              key: Key('claim-${c.$1}'),
              icon: _claim == c.$1 ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              tint: _claim == c.$1 ? Tint.teal : Tint.muted,
              title: c.$2,
              meta: c.$3,
              onTap: () => setState(() {
                _claim = c.$1;
                _error = null;
              }),
            ),
        ]),
        if (_claim == 1)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Field(
              label: 'How much came',
              hint: 'More than nothing and less than ${_c(s, r['amount'] as int?)}.',
              child: TextField(key: const Key('got-amount'), controller: _got, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Amount that came', prefix: s.currency), onChanged: (_) => setState(() => _error = null)),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Field(label: 'Anything to add (not needed)', child: TextField(key: const Key('dispute-note'), controller: _note, maxLength: 400, maxLines: 3, decoration: box(hint: 'For example: I checked my phone and my bank'), onChanged: (_) => setState(() => _error = null))),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Note(_error!, key: const Key('dispute-error'), tint: Tint.red, icon: Icons.error_outline)),
      ],
    );
  }

  void _send() {
    final s = School.of(context);
    final r = widget.receipt;
    if (_claim == null) return setState(() => _error = 'Choose what happened.');
    final c = checkOpen(claim: _claim!, got: _got.text, amount: r['amount'] as int, cash: (x) => _c(s, x));
    if (c.error != null) return setState(() => _error = c.error);
    final note = _note.text.trim();
    openDispute(context, receipt: r, claim: _claim!, got: c.got, note: note.isEmpty ? null : note, behalf: widget.behalfName != null, name: widget.behalfName);
    done(widget.behalfName != null ? 'Opened. ${firstWord(widget.behalfName!)} is told.' : 'Sent. Finance looks at it and answers you here.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

// ---------- one dispute ----------

class DisputePage extends StatelessWidget {
  const DisputePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<
      ({
        Map<String, Object?>? d,
        Map<String, Object?>? rec,
        List<Map<String, Object?>> steps,
        List<({String name, bool owner})> handlers,
        List<Map<String, Object?>> refunds,
        Map<int, Map<String, Object?>> runs,
      })
    >(
      tables: const {'disputes', 'disputesteps', 'payreceipts', 'users', 'runs', 'advances', 'staffloans', 'disbursements', 'settings', 'memberships'},
      query: (db, s) {
        final d = db.first('SELECT d.*, u.name AS name, o.name AS opener_name, dc.name AS decider_name FROM disputes d LEFT JOIN users u ON u.id = d.user LEFT JOIN users o ON o.id = d.opener LEFT JOIN users dc ON dc.id = d.decider WHERE d.id = ?', [bytesOf(id)]);
        final rec = d == null ? null : db.first('SELECT r.*, n.month AS month, a.reason AS areason, l.reason AS lreason FROM payreceipts r LEFT JOIN runs n ON n.id = r.ref AND r.kind = 0 LEFT JOIN advances a ON a.id = r.ref AND r.kind = 1 LEFT JOIN staffloans l ON l.id = r.ref AND r.kind = 2 WHERE r.id = ?', [d['receipt']]);
        final steps = db.hasTable('disputesteps') ? db.select('SELECT s.*, u.name AS who_name FROM disputesteps s LEFT JOIN users u ON u.id = s.who WHERE s.dispute = ? ORDER BY s.at, s.id', [bytesOf(id)]) : const <Map<String, Object?>>[];
        final handlers = [
          for (final h in handlersOf(rec))
            (
              name: (db.value('SELECT name FROM users WHERE id = ?', [bytesOf(h)]) as String?) ?? 'Someone',
              owner: h == s.me ? s.access.owner : db.hasTable('memberships') && db.count('SELECT count(*) FROM memberships WHERE user = ? AND owner = 1 AND status = 1', [bytesOf(h)]) > 0,
            ),
        ];
        final months = {for (final x in steps) ?warnedMonth(x)};
        return (
          d: d,
          rec: rec,
          steps: steps,
          handlers: handlers,
          refunds: d != null && db.hasTable('disbursements') ? db.select('SELECT id, state, amount FROM disbursements WHERE ref = ? AND purpose = 3 ORDER BY created DESC', [d['id']]) : const <Map<String, Object?>>[],
          runs: {for (final m in months) if (db.first('SELECT id, month, status FROM runs WHERE month = ? AND status = 1', [m]) case final r?) m: r},
        );
      },
      builder: (context, v) {
        final d = v.d;
        if (d == null) return const AreaPage(title: 'Dispute', children: [Note('This dispute is not here any more.')]);
        final a = s.access;
        final rights = DisputeRights.of(a, s.db, d, v.rec);
        final status = d['status'] as int;
        final open = isOpen(status);
        final kind = d['kind'] as int;
        final name = (d['name'] as String?) ?? 'Staff';
        final mine = rights.person;
        final what = v.rec != null ? receiptWhat(v.rec!) : paidKind(kind);
        final amount = d['amount'] as int;
        final refundActive = [for (final x in v.refunds) if (![5, 7, 8].contains(x['state'])) x].isNotEmpty;
        final overdue = open && d['overdue'] != null;
        return AreaPage(
          title: 'Dispute ${numberOf(d['number'])}',
          subtitle: '${mine ? 'You' : name} · $what · ${_c(s, amount)}',
          children: [
            const SizedBox(height: 14),
            Group(title: 'Where it stands', top: 0, children: [
              Item(
                key: const Key('dispute-state'),
                icon: open ? Icons.flag_outlined : (status == dAgreed ? Icons.check_circle_outline : Icons.check),
                tint: overdue ? Tint.red : open ? Tint.amber : (status == dAgreed ? Tint.teal : Tint.muted),
                title: disputeState(d, mine: mine),
                meta: open ? 'Waiting since ${when(d['since'] as int?)}' : (d['closed'] != null ? 'Closed ${when(d['closed'] as int?)}' : null),
                tag: overdue ? 'OVERDUE' : null,
                tagTint: Tint.red,
              ),
              if (d['told'] != null) Item(key: const Key('owners-told'), icon: Icons.campaign_outlined, tint: Tint.amber, title: 'Owners told', meta: 'Nobody answered in 3 days, so the owners were told ${when(d['told'] as int?)}.'),
              Item(icon: Icons.chat_bubble_outline, title: claimOf(d['claim']), meta: [if (d['claim'] == 1 && d['got'] != null) '${_c(s, d['got'] as int?)} came of ${_c(s, amount)}', if (d['note'] != null) '${d['note']}', 'Opened ${when(d['opened'] as int?)}${d['opener'] != null && hexOf(d['opener']) != hexOf(d['user']) ? ' by ${d['opener_name'] ?? 'someone'} for ${mine ? 'you' : name}' : ''}'].join(' · ')),
            ]),
            if (open && kind != 0)
              Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('on-hold-note'), '$onHoldWords: ${mine ? onHoldPerson : onHoldSchool}', tint: Tint.amber, icon: Icons.pause_circle_outline)),
            for (final w in v.steps.where((x) => warnedMonth(x) != null && v.runs.containsKey(warnedMonth(x))))
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Note(key: ValueKey('run-warning-${hexOf(w['id'])}'), 'The pay of ${monthName(warnedMonth(w)!)} is approved and still takes ${_c(s, w['amount'] as int?)} for this ${paidKind(kind)}. Send that pay back to change it, or go on: if ${mine ? 'you were' : 'the person was'} right, what was taken is given back.', tint: Tint.amber, icon: Icons.warning_amber_rounded),
              ),
            Group(title: 'The payment', top: 18, children: [
              if (v.rec != null) ...[
                Item(icon: Icons.payments_outlined, title: what, meta: '${receiptHow(v.rec!, payMethod)} · ${when(v.rec!['paid'] as int?)}', right: _c(s, amount)),
                Item(icon: Icons.tag, title: (v.rec!['reference'] as String?)?.isNotEmpty == true ? 'Reference ${v.rec!['reference']}' : 'No reference'),
                if (v.rec!['hint'] != null) Item(icon: Icons.smartphone_outlined, title: 'Sent to ${v.rec!['hint']}'),
                if (v.rec!['state'] == 1) const Item(icon: Icons.undo, tint: Tint.amber, title: 'Reversed in the books'),
              ],
              if (v.handlers.isNotEmpty)
                Item(
                  key: const Key('dispute-handlers'),
                  icon: Icons.how_to_reg_outlined,
                  title: 'Paid by ${[for (final h in v.handlers.take(1)) h.name].join()}${v.handlers.first.owner ? ' (an owner)' : ''}',
                  meta: v.handlers.length > 1 ? 'Also handled it: ${[for (final h in v.handlers.skip(1)) '${h.name}${h.owner ? ' (an owner)' : ''}'].join(', ')}' : 'Recorded or sent it',
                ),
            ]),
            ..._actions(context, s, d, v.rec, rights, refundActive),
            if (status == dAgreed) _next(context, s, d, rights, refundActive),
            if (status == dReceived && d['how'] == 1)
              Padding(padding: const EdgeInsets.only(top: 14), child: Note(key: const Key('decided-note'), mine ? 'An owner decided you received it. The reason and the proof are below.${(d['reopens'] as int? ?? 0) == 0 ? ' If you have new information you can open it once more.' : ''}' : 'An owner decided it was received. ${name.split(' ').first} saw the reason and the proof.', tint: Tint.amber, icon: Icons.gavel_outlined)),
            Group(title: 'What happened', top: 18, children: [
              for (final x in v.steps) StepTile(step: x, dispute: d, mine: mine),
              if (v.steps.isEmpty) const Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: 'Waiting for the school', meta: 'The steps appear here once the school has the dispute.'),
            ]),
            QueuedPhotos(under: 'disputes/$id/', title: 'Pictures on this device'),
          ],
        );
      },
    );
  }

  /// What this person may do now. The buttons of finance and owners are shown disabled, with the words, when they paid it or it is their own.
  List<Widget> _actions(BuildContext context, SchoolCtx s, Map<String, Object?> d, Map<String, Object?>? rec, DisputeRights r, bool refundActive) {
    final status = d['status'] as int;
    final open = isOpen(status);
    final out = <Widget>[];
    if (r.person) {
      final reopen = status == dReceived && d['how'] == 1 && (d['reopens'] as int? ?? 0) == 0;
      if (open || reopen) {
        out.add(Group(title: reopen ? 'You may open it once more' : (status == dAnswered ? 'Your turn' : 'What you can do'), top: 18, children: [
          if (status == dAnswered) Item(key: const Key('act-answered'), icon: Icons.chat_bubble_outline, tint: Tint.amber, title: 'Finance has answered', meta: 'Read the answer below, then say if you got it.'),
          if (open) Item(key: const Key('act-got'), icon: Icons.check_circle_outline, tint: Tint.teal, title: 'I got it', meta: 'The money reached me. This closes the dispute.', action: 'I got it', primary: status == dAnswered, onAction: () => gotIt(context, d)),
          if (status == dAnswered) Item(key: const Key('act-still'), icon: Icons.sms_failed_outlined, title: 'Still not received', meta: 'An owner looks at it next.', action: 'Still not', onAction: () => stillNot(context, d)),
          if (reopen) Item(key: const Key('act-reopen'), icon: Icons.replay_outlined, title: 'Open it again', meta: 'Once, with new information.', action: 'Open again', primary: true, onAction: () => openAgain(context, d)),
          if (open) Item(key: const Key('act-note'), icon: Icons.edit_note, title: 'Add a note or a picture', action: 'Add', onAction: () => addNote(context, d)),
          if (open) Item(key: const Key('act-withdraw'), icon: Icons.undo, title: 'Take it back', meta: 'You are no longer saying it did not arrive.', action: 'Take back', onAction: () => takeBack(context, d)),
        ]));
      }
      return out;
    }
    if (!r.isHelper) return out;
    final late = status == dAgreed && d['late'] == null && r.mayLate;
    if (!open && !late) return out;
    final why = r.why;
    out.add(Group(title: 'What you can do', top: 18, children: [
      if (why != null) Item(key: const Key('act-why'), icon: Icons.lock_outline, tint: Tint.amber, title: why),
      if (r.relaxedNote != null && open) Item(key: const Key('act-relaxed'), icon: Icons.info_outline, tint: Tint.amber, title: 'The school allows this', meta: r.relaxedNote),
      if (open && r.mayAnswer) Item(key: const Key('act-answer'), icon: Icons.fact_check_outlined, title: 'Answer with proof', meta: 'What you found: a receipt, a reference, a picture.', action: 'Answer', primary: true, onAction: r.canAnswer ? () => answerDispute(context, d) : null),
      if (open && r.mayAgree) Item(key: const Key('act-agree'), icon: Icons.check_circle_outline, title: 'Agree it was not received', meta: 'The books are corrected and it is paid again.', action: 'Agree', onAction: r.canAgree ? () => agreeDispute(context, d) : null),
      if (open && r.owner) Item(key: const Key('act-decide'), icon: Icons.gavel_outlined, title: 'Decide it was received', meta: 'Only an owner. ${(d['name'] as String?)?.split(' ').first ?? 'The person'} sees your reason and proof, and may open it once more.', action: 'Decide', onAction: r.canDecide ? () => decideDispute(context, d) : null),
      if (open && r.mayAnswer) Item(key: const Key('act-note'), icon: Icons.edit_note, title: 'Add a note or a picture', action: 'Add', onAction: r.canAnswer ? () => addNote(context, d) : null),
      if (late) Item(key: const Key('act-late'), icon: Icons.history, title: 'Money that came later', meta: 'It arrived after all, or Safaricom returned it.', action: 'Record', onAction: r.canLate ? () => recordLate(context, d) : null),
    ]));
    return out;
  }

  /// "Agreed": what happens next, in plain words.
  Widget _next(BuildContext context, SchoolCtx s, Map<String, Object?> d, DisputeRights r, bool refundActive) {
    final amount = d['amount'] as int;
    final missing = (d['missing'] as int?) ?? amount;
    final partial = missing < amount;
    final mine = r.person;
    final owed = owingOf(d);
    final credit = (d['credit'] as int?) ?? 0;
    final planned = (d['planned'] as int?) ?? 0;
    final recover = (d['recover'] as int?) ?? 0;
    final again = d['fixed'] != null;
    final who = mine ? 'your' : '${firstWord((d['name'] as String?) ?? 'their')}\'s';
    final canPrepare = !mine && !r.blocked && s.access.anywhere('disbursements', 'prepare');
    return Group(title: 'What happens next', top: 18, children: [
      Item(
        key: const Key('next-again'),
        icon: again ? Icons.check_circle_outline : Icons.payments_outlined,
        tint: again ? Tint.teal : Tint.amber,
        title: 'Paid again for ${_c(s, missing)}',
        meta: again
            ? 'Done ${when(d['fixed'] as int?)}'
            : partial
            ? '${_c(s, amount - missing)} came, so only the part missing is paid again. Not paid yet.'
            : mine
            ? 'It is paid to you again. Not paid yet.'
            : 'It is paid again as a new payment. Not paid yet.',
      ),
      if (credit > 0)
        Item(
          key: const Key('next-returned'),
          icon: owed > 0 ? Icons.undo : Icons.check_circle_outline,
          tint: owed > 0 ? Tint.amber : Tint.teal,
          title: owed == 0
              ? '${_c(s, credit)} was returned'
              : refundActive
              ? '${_c(s, owed)} is being paid back now'
              : '${_c(s, planned > 0 ? planned : owed)} will be returned in $who next pay as its own line',
          meta: mine ? 'It was taken from your pay for money you did not receive.' : 'It was taken from pay for money that was not received.',
        ),
      if (credit > 0 && owed > 0 && !refundActive && canPrepare)
        Item(key: const Key('next-payback'), icon: Icons.payments_outlined, title: 'Pay it back now', meta: 'Instead of waiting for the next pay: prepared here, approved by someone else.', chevron: true, onTap: () => payBackNow(context, d)),
      if (recover > 0 && !mine)
        Item(
          key: const Key('next-recover'),
          icon: Icons.warning_amber_rounded,
          tint: Tint.amber,
          title: 'Money not back yet',
          meta: 'It left the school\'s M-Pesa account and has not come back. Record it when Safaricom or the receiver returns it.',
          right: _c(s, recover),
          rightTint: Tint.amber,
          action: r.mayLate && !r.blocked && d['late'] == null ? 'Record' : null,
          onAction: () => recordLate(context, d),
        ),
    ]);
  }
}

// ---------- one step of the timeline ----------

class StepTile extends StatelessWidget {
  const StepTile({super.key, required this.step, required this.dispute, required this.mine});
  final Map<String, Object?> step;
  final Map<String, Object?> dispute;
  final bool mine;

  static const _different = 'That is a DIFFERENT number from the person\'s own.';

  IconData get _icon => switch (step['kind']) {
    1 || 2 => Icons.smartphone_outlined,
    3 => Icons.fact_check_outlined,
    4 || 17 || 18 || 19 => Icons.check_circle_outline,
    5 => Icons.sms_failed_outlined,
    6 || 14 => Icons.check_circle_outline,
    7 => Icons.gavel_outlined,
    8 => Icons.undo,
    9 => Icons.replay_outlined,
    11 || 12 || 13 || 22 => Icons.campaign_outlined,
    15 || 16 || 23 => Icons.undo,
    20 => Icons.image_outlined,
    21 => Icons.warning_amber_rounded,
    _ => Icons.chat_bubble_outline,
  };

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final kind = step['kind'] as int;
    final elsewhere = wentElsewhere(step);
    var text = stepText(step, (m) => monthName(m));
    if (elsewhere) text = text.replaceFirst(_different, '').replaceAll('  ', ' ').trim();
    final tint = kind == 21 || kind == 7 ? Tint.amber : (kind == 2 ? Tint.teal : Tint.ink);
    final who = step['who_name'] as String?;
    final facts = [
      if (step['reference'] != null) 'Receipt or reference: ${step['reference']}',
      if (step['amount'] != null && kind != 15 && kind != 23 || (kind == 15 && step['amount'] != null)) 'Amount: ${_c(s, step['amount'] as int?)}',
      if (step['hint'] != null) 'To: ${step['hint']}',
    ];
    return Padding(
      key: ValueKey('step-${hexOf(step['id'])}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 28, child: Icon(_icon, size: 20, color: tint == Tint.ink ? kBody : tint.fg)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(stepTitle(kind), style: Ex.text(size: 15, weight: FontWeight.w600, height: 1.3, color: kind == 21 ? Tint.amber.fg : Ex.ink)),
            Text([if (who != null) who, when(step['at'] as int?)].join(' · '), style: Ex.text(size: 12.5, color: kMuted, height: 1.4)),
            if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(text, style: Ex.text(size: 13.5, color: kBody, height: 1.45))),
            for (final f in facts) Padding(padding: const EdgeInsets.only(top: 2), child: Text(f, style: Ex.text(size: 13, weight: FontWeight.w600, color: kBody, height: 1.4))),
            if (elsewhere)
              Padding(padding: const EdgeInsets.only(top: 8), child: Note(key: ValueKey('different-number-${hexOf(step['id'])}'), 'This went to a DIFFERENT number from ${mine ? 'your own' : 'the person\'s own'}.', tint: Tint.amber, icon: Icons.warning_amber_rounded)),
            if (step['picture'] == 1)
              Padding(padding: const EdgeInsets.only(top: 8), child: SchoolPhoto(path: 'disputes/${hexOf(step['dispute'])}/steps/${hexOf(step['id'])}')),
          ]),
        ),
      ]),
    );
  }
}

// ---------- Finance: the list of disputes ----------

/// A tab of Salaries: every dispute, with filters, what needs this person, and the pattern the owners see.
class DisputesTab extends StatefulWidget {
  const DisputesTab({super.key});
  @override
  State<DisputesTab> createState() => _DisputesTabState();
}

class _DisputesTabState extends State<DisputesTab> {
  String _filter = 'open';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    return SchoolWatch<({List<Map<String, Object?>> rows, int needs, List<DisputePattern> patterns, Map<String, String> names})>(
      tables: const {'disputes', 'payreceipts', 'users', 'settings', 'advances', 'staffloans', 'runs'},
      query: (db, s) {
        final rows = db.hasTable('disputes')
            ? db.select('SELECT d.*, u.name AS name, a.reason AS areason, l.reason AS lreason, n.month AS month FROM disputes d LEFT JOIN users u ON u.id = d.user LEFT JOIN advances a ON a.id = d.ref AND d.kind = 1 LEFT JOIN staffloans l ON l.id = d.ref AND d.kind = 2 LEFT JOIN runs n ON n.id = d.ref AND d.kind = 0 ORDER BY d.since DESC')
            : const <Map<String, Object?>>[];
        final patterns = a.owner ? patternsOf(db) : const <DisputePattern>[];
        return (
          rows: rows,
          needs: disputeNeedCount(db, a),
          patterns: patterns,
          names: {for (final p in patterns) if (p.user != null) p.user!: (db.value('SELECT name FROM users WHERE id = ?', [bytesOf(p.user!)]) as String?) ?? 'one person'},
        );
      },
      builder: (context, d) {
        final shown = [for (final x in d.rows) if (disputeMatches(_filter, x)) x];
        // the ones waiting longest first while open; the newest first when closed
        if (_filter != 'closed') shown.sort((x, y) => (x['since'] as int).compareTo(y['since'] as int));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 14),
          for (final p in d.patterns)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Note(
                key: ValueKey('pattern-${p.kind}'),
                p.kind == 'payer'
                    ? '${p.count} disputes in the last year are about payments that ${d.names[p.user]} recorded or sent. Owners only see this.'
                    : '${p.count} disputes in the last year are about payments by hand with no reference. Owners only see this.',
                tint: Tint.amber,
                icon: Icons.warning_amber_rounded,
              ),
            ),
          if (d.needs > 0) Padding(padding: const EdgeInsets.only(bottom: 10), child: Note(key: const Key('disputes-needs'), d.needs == 1 ? '1 dispute needs you.' : '${d.needs} disputes need you.', tint: Tint.teal, icon: Icons.flag_outlined)),
          Segments<String>(items: disputeFilters, value: _filter, onChanged: (v) => setState(() => _filter = v)),
          if (shown.isEmpty)
            EmptyPage(
              icon: Icons.flag_outlined,
              title: d.rows.isEmpty ? 'No disputes' : 'Nothing here',
              body: d.rows.isEmpty
                  ? 'When a person says a payment marked paid never reached them, it appears here. Everyone who handles pay sees it, and the people who paid it cannot answer it.'
                  : 'No dispute matches this. Try another filter.',
            )
          else
            Group(title: '${disputeFilters.firstWhere((f) => f.$1 == _filter).$2} · ${shown.length}', top: 18, children: [
              for (final x in shown)
                Item(
                  key: ValueKey('dispute-${hexOf(x['id'])}'),
                  icon: Icons.flag_outlined,
                  tint: isOpen(x['status']) ? (x['overdue'] != null ? Tint.red : Tint.amber) : Tint.muted,
                  title: '${numberOf(x['number'])} · ${x['name'] ?? 'Staff'} · ${_c(s, x['amount'] as int?)}',
                  tag: isOpen(x['status']) && x['overdue'] != null ? 'OVERDUE' : disputeChip(x),
                  tagTint: isOpen(x['status']) && x['overdue'] != null ? Tint.red : (isOpen(x['status']) ? Tint.amber : Tint.muted),
                  meta: [receiptWhat(x), claimOf(x['claim']), if (isOpen(x['status']) && x['told'] != null) 'Owners told', ago(x['since'] as int?)].join(' · '),
                  onTap: () => go(context, DisputePage(id: hexOf(x['id']))),
                ),
            ]),
          if (a.owner || a.anywhere('disputes', 'behalf'))
            Group(title: 'For someone who cannot', top: 18, children: [
              Item(key: const Key('open-for-someone'), icon: Icons.person_add_alt, title: 'Open one for someone', meta: 'They have no phone with them, or have left the school. You see their payments first.', chevron: true, onTap: () => openForSomeone(context)),
            ]),
        ]);
      },
    );
  }
}

/// Choose a person who was paid, then their payments (each with the choice to open a dispute for them).
Future<void> openForSomeone(BuildContext context) async {
  final s = School.of(context);
  final people = s.db.select('SELECT DISTINCT r.user AS user, u.name AS name FROM payreceipts r LEFT JOIN users u ON u.id = r.user ORDER BY lower(u.name)');
  if (people.isEmpty) {
    await inform(context, title: 'No payments yet', body: 'A payment appears here once it is marked paid.');
    return;
  }
  if (!context.mounted) return;
  final who = await openSheet<Map<String, Object?>>(context, title: 'Whose payments', builder: (c) => Column(children: [
    for (final p in people)
      ListTile(
        key: ValueKey('payments-of-${hexOf(p['user'])}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        title: Text((p['name'] as String?) ?? 'Staff', style: Ex.text(size: 15, weight: FontWeight.w600)),
        onTap: () => Navigator.of(c).pop(p),
      ),
  ]));
  if (who == null || !context.mounted) return;
  go(context, PersonPaymentsPage(user: who['user'] as List<int>, name: (who['name'] as String?) ?? 'Staff'));
}

/// A person's payments, as finance sees them: with the one choice of opening a dispute for them.
class PersonPaymentsPage extends StatelessWidget {
  const PersonPaymentsPage({super.key, required this.user, required this.name});
  final List<int> user;
  final String name;

  @override
  Widget build(BuildContext context) {
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'payreceipts', 'disputes', 'runs', 'advances', 'staffloans'},
      query: (db, s) => receiptsOf(db, user),
      builder: (context, rows) => AreaPage(
        title: 'Payments to ${firstWord(name)}',
        subtitle: name,
        children: [
          const SizedBox(height: 14),
          Note('Open a dispute for $name only when they told you it did not arrive and cannot say so themselves. They are told.', tint: Tint.muted),
          Group(title: 'Payments', top: 18, children: [for (final r in rows) ReceiptRow(key: ValueKey('receipt-${hexOf(r['id'])}'), r: r, behalfName: name)], empty: 'No payments marked paid.'),
        ],
      ),
    );
  }
}

/// "On hold" on an advance or a loan whose payment is in dispute: nothing is taken from pay for it, and a link to the dispute.
class HoldNote extends StatelessWidget {
  const HoldNote({super.key, required this.hold, this.mine = false});
  final Map<String, Object?> hold;
  final bool mine;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: InkWell(
      onTap: () => go(context, DisputePage(id: hexOf(hold['id']))),
      borderRadius: BorderRadius.circular(12),
      child: Note(key: const Key('hold-note'), '$onHoldWords: ${mine ? onHoldPerson : onHoldSchool} Dispute ${numberOf(hold['number'])}: tap to open it.', tint: Tint.amber, icon: Icons.pause_circle_outline),
    ),
  );
}

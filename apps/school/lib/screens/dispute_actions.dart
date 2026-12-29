// What a person or finance does with a dispute: "I got it" and "I didn't get it" on a payment, and then answer, agree, decide, close, take back, open
// again, add a note, record money that came later, pay back what was taken from pay. Every action gets its id here (so sending twice is safe), works offline like the
// others, and says plainly what happens next. The school checks every rule again; the screens only offer what it would allow.

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/dispute_data.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show Local;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'file_queue.dart';
import 'finance_data.dart';
import 'office_b_common.dart';
import 'payouts.dart' show chooseWay;
import 'salary_data.dart' show plainCash;

int _now() => DateTime.now().millisecondsSinceEpoch;
String _c(SchoolCtx s, int? cents) => plainCash(s.cash(cents));

/// A picture goes with a step when the author asks: it is chosen first, kept on the device and sent once, by the author, to files/disputes/{id}/steps/{step}.
const _pictureField = FieldSpec('picture', 'Add a picture', type: FieldType.checkbox);

Future<Uint8List?> _picture(BuildContext context, Values v) async {
  if (!v.flag('picture')) return null;
  final bytes = await choosePhoto(context, title: 'Picture');
  if (bytes == null) throw ApiError(0, 'no_picture', 'No picture was chosen. Take the tick off "Add a picture", or choose one.');
  return bytes;
}

Future<void> _send(SchoolCtx s, String dispute, Uint8List step, Uint8List? picture) async {
  if (picture == null) return;
  await queuePhoto(s.sync, 'disputes/$dispute/steps/${hexOf(step)}', picture, name: 'Picture.png');
}

/// The local preview of a new step (the school's row, with the same id, replaces it).
void _localStep(Local l, SchoolCtx s, Map<String, Object?> d, Uint8List step, int kind, {String? text, String? reference, int? amount, bool picture = false}) =>
    l.put('disputesteps', {'id': step, 'dispute': d['id'], 'user': d['user'], 'kind': kind, 'who': s.meBytes, 'at': _now(), 'text': text, 'reference': reference, 'amount': amount, 'picture': picture ? 1 : 0});

// ---------- the person: "I got it" on a payment, and opening a dispute ----------

/// "I got it" on a payment, before any dispute. Optional: nothing else waits for it.
void confirmReceipt(BuildContext context, Map<String, Object?> r) {
  final s = School.of(context);
  s.sync.act('payreceipts', 'confirm', PayreceiptsConfirm(id: r['id'] as List<int>), what: 'Said you got a payment', local: (l) => upd(l, s.db, 'payreceipts', {'id': r['id'], 'confirmed': _now(), 'updated': _now()}));
  done('Thank you. Nobody has to wait for this.', offline: !s.sync.online);
}

/// What the person typed on the form that opens a dispute, checked the way the school will check it: [error] is the words to show, or null.
({int? got, String? error}) checkOpen({required int claim, required String got, required int amount, required String Function(int) cash}) {
  if (claim != 1) return (got: null, error: null);
  final c = centsOf(got.trim());
  if (c == null || c < 1) return (got: null, error: 'Say how much came: more than nothing and less than ${cash(amount)}.');
  if (c >= amount) return (got: null, error: 'That is not less than ${cash(amount)}. If all of it came, there is nothing to dispute.');
  return (got: c, error: null);
}

/// Sends the dispute (or opens it for a person who cannot). The id is made here: sending it twice changes nothing.
void openDispute(BuildContext context, {required Map<String, Object?> receipt, required int claim, int? got, String? note, bool behalf = false, String? name}) {
  final s = School.of(context);
  final id = newId();
  final user = receipt['user'] as List<int>;
  final amount = receipt['amount'] as int;
  void local(Local l) {
    l.put('disputes', {
      'id': id, 'number': 0, 'user': user, 'receipt': receipt['id'], 'kind': receipt['kind'], 'ref': receipt['ref'], 'amount': amount, 'claim': claim, 'got': got, 'note': note, 'status': dOpen,
      'opener': s.meBytes, 'opened': _now(), 'since': _now(), 'disagreed': 0, 'reopens': 0, 'credit': 0, 'refunded': 0, 'planned': 0, 'recover': 0, 'ask': 0, 'updated': _now(),
    });
    upd(l, s.db, 'payreceipts', {'id': receipt['id'], 'dispute': id, 'updated': _now()});
  }

  if (behalf) {
    s.sync.act('disputes', 'behalf', DisputesBehalf(id: id, receipt: receipt['id'] as List<int>, claim: Int64(claim), got: got == null ? null : Int64(got), note: note), what: 'Opened a dispute for ${name ?? 'someone'}', local: local);
  } else {
    s.sync.act('disputes', 'open', DisputesOpen(id: id, receipt: receipt['id'] as List<int>, claim: Int64(claim), got: got == null ? null : Int64(got), note: note), what: 'Said a payment did not arrive', local: local);
  }
}

// ---------- the person answers ----------

Future<void> gotIt(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'I got it', intro: 'This closes the dispute: the money reached you. Nobody can reopen it for you, but you can open it once more if an owner decides against you.', submit: 'I got it', fields: const [FieldSpec('note', 'A note (not needed)', max: 300)], onSubmit: (v) async {
    s.sync.act('disputes', 'got', DisputesGot(id: d['id'] as List<int>, note: v.text('note')), what: 'Said you got the money', local: (l) => upd(l, s.db, 'disputes', {'id': d['id'], 'status': dReceived, 'how': 0, 'closed': _now(), 'updated': _now()}));
  });
  if (ok) done('Closed. Thank you.', offline: !s.sync.online);
}

Future<void> stillNot(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Still not received', intro: 'An owner of the school looks at it next, and tells you what they decide.', submit: 'Send to an owner', fields: const [FieldSpec('note', 'What is still wrong (not needed)', max: 300, type: FieldType.textarea)], onSubmit: (v) async {
    s.sync.act('disputes', 'still', DisputesStill(id: d['id'] as List<int>, note: v.text('note')), what: 'Said the money is still not received', local: (l) => upd(l, s.db, 'disputes', {'id': d['id'], 'status': dOwner, 'disagreed': 1, 'since': _now(), 'updated': _now()}));
  });
  if (ok) done('Sent to an owner.', offline: !s.sync.online);
}

Future<void> takeBack(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Take this dispute back?', body: 'It is closed and nothing is changed in the books. You can open a new one for the same payment later.', yes: 'Take it back', danger: true)) return;
  s.sync.act('disputes', 'withdraw', DisputesWithdraw(id: d['id'] as List<int>), what: 'Took a dispute back', local: (l) => upd(l, s.db, 'disputes', {'id': d['id'], 'status': dWithdrawn, 'closed': _now(), 'updated': _now()}));
  done('Taken back.', offline: !s.sync.online);
}

Future<void> openAgain(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Open it again', intro: 'You can do this once. Say what is new: an owner reads it.', submit: 'Open again', fields: const [FieldSpec('note', 'What is new', required: true, max: 400, type: FieldType.textarea)], onSubmit: (v) async {
    final t = v.text('note') ?? '';
    if (t.length < 3) throw ApiError(0, 'bad_args', 'Say a little more about what is new.');
    s.sync.act('disputes', 'reopen', DisputesReopen(id: d['id'] as List<int>, note: t), what: 'Opened a dispute again', local: (l) => upd(l, s.db, 'disputes', {'id': d['id'], 'status': dOwner, 'how': null, 'closed': null, 'reopens': 1, 'since': _now(), 'updated': _now()}));
  });
  if (ok) done('Opened again. An owner looks at it.', offline: !s.sync.online);
}

/// A note or a picture, by the person or by finance.
Future<void> addNote(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final step = newId();
  Uint8List? pic;
  final ok = await openForm(context, title: 'Add a note', submit: 'Add', fields: const [
    FieldSpec('text', 'What you want to add', max: 500, type: FieldType.textarea),
    FieldSpec('reference', 'Reference (not needed)', max: 80),
    _pictureField,
  ], onSubmit: (v) async {
    pic = await _picture(context, v);
    if (v.text('text') == null && pic == null) throw ApiError(0, 'bad_args', 'Write something, or add a picture.');
    s.sync.act('disputes', 'note', DisputesNote(id: d['id'] as List<int>, step: step, text: v.text('text'), reference: v.text('reference'), picture: pic != null), what: 'Added a note to a dispute',
        local: (l) => _localStep(l, s, d, step, pic != null && v.text('text') == null ? 20 : 10, text: v.text('text'), reference: v.text('reference'), picture: pic != null));
    await _send(s, hexOf(d['id']), step, pic);
  });
  if (ok) done('Added.', offline: !s.sync.online);
}

// ---------- finance and owners ----------

Future<void> answerDispute(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final step = newId();
  final ok = await openForm(
    context,
    title: 'Answer with proof',
    intro: '${d['name'] ?? 'The person'} reads this and says "I got it" or "Still not received". Write what you found: who was paid, when, and the receipt.',
    submit: 'Send answer',
    fields: const [
      FieldSpec('text', 'What you found', required: true, max: 500, type: FieldType.textarea),
      FieldSpec('reference', 'Receipt or reference', max: 80),
      FieldSpec('amount', 'Amount on the receipt', type: FieldType.money),
      _pictureField,
    ],
    onSubmit: (v) async {
      final text = v.text('text') ?? '';
      if (text.length < 3) throw ApiError(0, 'bad_args', 'Say a little more about what you found.');
      final amount = v.text('amount') == null ? null : centsOf(v.text('amount'));
      if (v.text('amount') != null && (amount == null || amount < 1)) throw ApiError(0, 'bad_args', 'Type the amount as a number above zero, or leave it empty.');
      final pic = await _picture(context, v);
      s.sync.act('disputes', 'answer', DisputesAnswer(id: d['id'] as List<int>, step: step, text: text, reference: v.text('reference'), amount: amount == null ? null : Int64(amount), picture: pic != null),
          what: 'Answered dispute ${numberOf(d['number'])}',
          local: (l) {
            _localStep(l, s, d, step, 3, text: text, reference: v.text('reference'), amount: amount, picture: pic != null);
            if (d['status'] == dOpen) upd(l, s.db, 'disputes', {'id': d['id'], 'status': dAnswered, 'answered': _now(), 'updated': _now()});
          });
      await _send(s, hexOf(d['id']), step, pic);
    },
  );
  if (ok) done('Sent. ${d['name'] ?? 'The person'} is told.', offline: !s.sync.online);
}

/// "Agree it was not received": the books are corrected and the payment can be paid again. For "less than it says" finance may correct the amount that came.
Future<void> agreeDispute(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final partial = d['claim'] == 1;
  final amount = d['amount'] as int;
  final ok = await openForm(
    context,
    title: 'Agree it was not received',
    intro: partial
        ? 'Only the part that did not arrive is paid again. The books are corrected with a new entry; nothing is deleted.'
        : 'The books are corrected with a new entry (nothing is deleted) and the ${paidKind(d['kind'])} can be paid again for ${_c(s, amount)}.',
    submit: 'Agree',
    fields: [
      const FieldSpec('note', 'What you found', required: true, max: 400, type: FieldType.textarea),
      if (partial) FieldSpec('got', 'Amount that came', type: FieldType.money, required: true, value: typedCash(d['got'] as int?), hint: 'Change it if you found it was different. It must be more than nothing and less than ${_c(s, amount)}.'),
    ],
    onSubmit: (v) async {
      final note = v.text('note') ?? '';
      if (note.length < 3) throw ApiError(0, 'bad_args', 'Say a little more about what you found.');
      int? got;
      if (partial) {
        final c = checkOpen(claim: 1, got: v.text('got') ?? '', amount: amount, cash: (c) => _c(s, c));
        if (c.error != null) throw ApiError(0, 'bad_args', c.error!);
        got = c.got;
      }
      s.sync.act('disputes', 'agree', DisputesAgree(id: d['id'] as List<int>, note: note, got: got == null ? null : Int64(got)), what: 'Agreed dispute ${numberOf(d['number'])}: not received',
          local: (l) => upd(l, s.db, 'disputes', {'id': d['id'], 'status': dAgreed, 'closed': _now(), 'updated': _now()}));
    },
  );
  if (ok) done('Agreed. The books are corrected and it can be paid again.', offline: !s.sync.online);
}

/// Only an owner decides it was received: a reason and proof are needed, and the person is shown them.
Future<void> decideDispute(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final step = newId();
  final ok = await openForm(
    context,
    title: 'Decide it was received',
    intro: '${d['name'] ?? 'The person'} will see your reason and your proof, and may open it once more with new information. Be sure of it.',
    submit: 'Decide',
    danger: true,
    fields: const [
      FieldSpec('reason', 'Why you decide so', required: true, max: 500, type: FieldType.textarea, hint: 'At least 10 letters.'),
      FieldSpec('proof', 'The proof', required: true, max: 300, hint: 'For example: M-Pesa receipt, bank slip, who saw it paid.'),
      FieldSpec('reference', 'Reference', max: 80),
      _pictureField,
    ],
    onSubmit: (v) async {
      final reason = v.text('reason') ?? '', proof = v.text('proof') ?? '';
      if (reason.length < 10) throw ApiError(0, 'bad_args', 'Say why in a few words: at least 10 letters.');
      if (proof.length < 3) throw ApiError(0, 'bad_args', 'Say what the proof is.');
      final pic = await _picture(context, v);
      s.sync.act('disputes', 'decide', DisputesDecide(id: d['id'] as List<int>, step: step, reason: reason, proof: proof, reference: v.text('reference'), picture: pic != null),
          what: 'Decided dispute ${numberOf(d['number'])}: received',
          local: (l) {
            _localStep(l, s, d, step, 7, text: 'Decided against the person: $reason Proof: $proof', reference: v.text('reference'), picture: pic != null);
            upd(l, s.db, 'disputes', {'id': d['id'], 'status': dReceived, 'how': 1, 'closed': _now(), 'updated': _now()});
          });
      await _send(s, hexOf(d['id']), step, pic);
    },
  );
  if (ok) done('Decided. ${d['name'] ?? 'The person'} sees your reason and proof.', offline: !s.sync.online);
}

/// Money that was agreed as not received came later, or Safaricom returned it.
Future<void> recordLate(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final back = (d['recover'] as int? ?? 0) > 0;
  final ok = await openForm(
    context,
    title: 'Money that came later',
    intro: 'Say what happened. This is recorded once.',
    submit: 'Record',
    fields: [
      FieldSpec('how', 'What happened', type: FieldType.select, required: true, value: back ? '1' : '0', options: [if (back) ('1', 'Safaricom returned it to the school'), const ('0', 'It arrived later')]),
      const FieldSpec('reference', 'Reference', max: 80),
      const FieldSpec('note', 'Note', required: true, max: 400, type: FieldType.textarea),
    ],
    onSubmit: (v) async {
      final note = v.text('note') ?? '';
      if (note.length < 3) throw ApiError(0, 'bad_args', 'Say a little more.');
      s.sync.act('disputes', 'late', DisputesLate(id: d['id'] as List<int>, how: Int64(int.parse(v.text('how') ?? '0')), reference: v.text('reference'), note: note), what: 'Recorded money that came later for dispute ${numberOf(d['number'])}');
    },
  );
  if (ok) done('Recorded.', offline: !s.sync.online);
}

/// Pays back at once what was taken from pay for money that never arrived: a payout prepared the usual way (someone else approves it, then it is recorded or sent).
Future<void> payBackNow(BuildContext context, Map<String, Object?> d) async {
  final s = School.of(context);
  final owed = owingOf(d);
  final way = await chooseWay(context, title: 'Pay back ${_c(s, owed)}');
  if (way == null || !context.mounted) return;
  var method = 2;
  if (way == 'hand') {
    final ok = await openForm(context, title: 'Pay back ${_c(s, owed)} by hand', intro: 'Prepared here, approved by someone else, then recorded on the Payouts tab. It is not in the next pay any more.', submit: 'Prepare', fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
    ], onSubmit: (v) async => method = int.parse(v.text('method') ?? '2'));
    if (!ok) return;
  }
  s.sync.act(
    'disbursements',
    'prepare',
    DisbursementsPrepare(id: newId(), purpose: Int64(3), user: d['user'] as List<int>, ref: d['id'] as List<int>, provider: Int64(way == 'hand' ? 0 : 1), method: way == 'hand' ? Int64(method) : null),
    what: 'Prepared paying back ${_c(s, owed)} for dispute ${numberOf(d['number'])}',
  );
  done('Prepared. Someone else approves it on the Payouts tab.', offline: !s.sync.online);
}

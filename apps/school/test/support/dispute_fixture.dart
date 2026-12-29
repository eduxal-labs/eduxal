// The school of the pay fixture with payments marked paid and the disputes about them, for the widget tests of disputes.
//   receipts   200 Brian's last month's pay (simulated M-Pesa, nothing said about it) · 201 Brian's advance 63 paid by hand with no reference (the bursar wrote it down) ·
//              202 Brian's loan 112 by simulated M-Pesa · 203 Esther's pay by M-Pesa · 204 Brian's pay 3 years ago · 205 Brian's pay that was reversed · 206 Anne's loan, said "I got it" ·
//              207 Caroline's advance by M-Pesa, agreed as not received
//   disputes   #1 Brian, advance 63, with finance (less than it says: 3,000 came of 9,000), the bursar paid it · #2 Brian, loan 112, answered by finance (Safaricom says another number) ·
//              #3 Esther, her pay, with an owner, overdue and the owners told · #4 Caroline, agreed: paid again, 3,000 taken from pay is owed back, 9,000 not back from Safaricom ·
//              #5 Anne, a loan, an owner decided it was received (she may open it again)
import 'dart:typed_data';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';

import 'pay_fixture.dart';

const finance = <String, List<String>>{
  'payreceipts': ['list'],
  'disputes': ['list', 'answer', 'agree', 'late', 'behalf'],
  'disputesteps': ['list'],
  'runs': ['back'],
};

/// A person: their own receipts, and what they do with a dispute of their own.
const mine = <String, List<String>>{
  'payreceipts': ['list', 'confirm'],
  'disputes': ['list', 'open', 'got', 'still', 'withdraw', 'reopen', 'note'],
  'disputesteps': ['list'],
};

Map<String, List<String>> merge(Map<String, List<String>> a, Map<String, List<String>> b) => {
  for (final k in {...a.keys, ...b.keys}) k: [...?a[k], ...?b[k]],
};

Uint8List get brian => id(3);
Uint8List get anne => id(2);
Uint8List get esther => id(6);
Uint8List get caroline => id(4);
String hexId(int n) => hexOf(id(n));
const day = 86400000;

Future<SchoolCtx> disputeSchool({Map<String, List<String>> can = bursar, bool owner = false, String? asUser, bool relaxed = false, bool online = false}) async {
  final s = await school(can: can, owner: owner, asUser: asUser, online: online);
  final db = s.db;
  void receipt(int n, Uint8List user, int kind, Uint8List ref, int amount, int provider, int paid, {String? reference, String? hint, int? method, required List<Uint8List> by, int? confirmed, int? dispute, int state = 0}) => ins(db, 'payreceipts', {
    'id': id(n), 'key': 'k$n', 'user': user, 'kind': kind, 'ref': ref, 'amount': amount, 'provider': provider, 'method': method, 'paid': paid, 'reference': reference, 'hint': hint,
    'handlers': by.map(hexOf).join(','), 'state': state, 'confirmed': confirmed, 'dispute': dispute == null ? null : id(dispute), 'created': paid, 'updated': now,
  });
  receipt(200, brian, 0, id(30), 7700000, 2, now - 20 * day, reference: 'SIMA1B2C3D', hint: '+254••••103', by: [esther, anne]);
  receipt(201, brian, 1, id(63), 900000, 0, now - 9 * day, method: 0, by: [bytesOf(me), anne], dispute: 211);
  receipt(202, brian, 2, id(112), 5200000, 2, now - 6 * day, reference: 'SIML0AN001', hint: '+254••••112', by: [anne], dispute: 212);
  receipt(203, esther, 0, id(31), 7500000, 1, now - 8 * day, reference: 'QWE1R2T3Y4', hint: '+254••••106', by: [anne], dispute: 213);
  receipt(204, brian, 0, id(30), 7000000, 0, now - 1100 * day, method: 2, reference: 'BANK-77', by: [anne]);
  receipt(205, brian, 0, id(30), 6500000, 1, now - 100 * day, reference: 'SIMOLD', hint: '+254••••103', by: [anne], state: 1);
  receipt(206, anne, 2, id(110), 4000000, 0, now - 30 * day, method: 2, reference: 'BANK-90', by: [esther], confirmed: now - 29 * day, dispute: 215);
  receipt(207, caroline, 1, id(61), 900000, 1, now - 15 * day, reference: 'QWX9Y8Z7A6', hint: '+254••••104', by: [anne], dispute: 214);

  void dispute(int n, int number, Uint8List user, int receipt, int kind, Uint8List ref, int amount, int status, {int claim = 0, int? got, String? note, int? how, int opened = 0, Map<String, Object?> more = const {}}) => ins(db, 'disputes', {
    'id': id(n), 'number': number, 'user': user, 'receipt': id(receipt), 'kind': kind, 'ref': ref, 'amount': amount, 'claim': claim, 'got': got, 'note': note, 'status': status, 'how': how, 'opener': user, 'opened': now - opened * day, 'since': now - opened * day,
    'disagreed': 0, 'reopens': 0, 'credit': 0, 'refunded': 0, 'planned': 0, 'recover': 0, 'ask': 0, 'updated': now, ...more,
  });
  var k = 300;
  void step(int dispute, int kind, Uint8List? who, int ago, {String? text, String? reference, int? amount, String? hint, bool picture = false}) => ins(db, 'disputesteps', {
    'id': id(k++), 'dispute': id(dispute), 'user': id(0), 'kind': kind, 'who': who, 'at': now - ago * 3600000, 'text': text, 'reference': reference, 'amount': amount, 'hint': hint, 'picture': picture ? 1 : 0,
  });

  dispute(211, 1, brian, 201, 1, id(63), 900000, 0, claim: 1, got: 300000, note: 'I counted it twice at home', opened: 2);
  step(211, 0, brian, 48, text: 'Less came than it says: KES 3,000. I counted it twice at home', amount: 300000);
  dispute(212, 2, brian, 202, 2, id(112), 5200000, 1, note: 'No message from M-Pesa', opened: 5, more: {'answered': now - 3 * day});
  step(212, 0, brian, 120, text: 'It never arrived. No message from M-Pesa');
  step(212, 1, null, 119, text: 'Asked Safaricom again (simulated: a Test school or a made-up person never calls Safaricom).');
  step(212, 2, null, 119, reference: 'SIML0AN001', amount: 5200000, hint: '+254••••999 - SIMULATED', text: 'Safaricom says it was completed: receipt SIML0AN001, KES 52,000, to +254••••999 (S•). That is a DIFFERENT number from the person\'s own. Completed at Safaricom proves the money left the school; it does not prove it reached this person.');
  step(212, 3, anne, 72, text: 'The money went to +254••••999. Please check that number.', reference: 'SIML0AN001', amount: 5200000);
  dispute(213, 3, esther, 203, 0, id(31), 7500000, 2, claim: 2, note: 'Wrong number', opened: 9, more: {'told': now - 6 * day, 'overdue': now - 2 * day, 'disagreed': 1});
  step(213, 0, esther, 216, text: 'It went to a wrong number or account. Wrong number');
  step(213, 11, null, 150, text: 'Nobody has answered in 3 days. The owners are told.');
  step(213, 12, null, 48, text: 'Still open after 7 days. Marked overdue; the owners are reminded.');
  dispute(214, 4, caroline, 207, 1, id(61), 900000, 4, opened: 14, more: {'missing': 900000, 'credit': 300000, 'planned': 300000, 'recover': 900000, 'decider': esther, 'decided': now - 10 * day, 'closed': now - 10 * day});
  step(214, 0, caroline, 336, text: 'It never arrived.');
  step(214, 6, esther, 240, text: 'Agreed: it was not received. Safaricom has no record of a payment to her number.', amount: 900000);
  dispute(215, 5, anne, 206, 2, id(110), 4000000, 3, how: 1, opened: 20, more: {'decider': esther, 'decided': now - 18 * day, 'closed': now - 18 * day, 'disagreed': 1});
  step(215, 0, anne, 480, text: 'It never arrived.');
  step(215, 7, esther, 432, text: 'Decided against the person: The bank statement shows the deposit on the 3rd. Proof: statement line 14', reference: 'BANK-90');
  step(211, 21, null, 40, text: 'The pay of $thisMonth is approved and still takes KES 5,000 for this advance. Send that pay back to change it, or go on: if the person was right, what was taken is given back.', amount: 500000);
  // Caroline's next pay carries what was taken from her pay for money she did not receive, as a line of its own
  ins(db, 'payslips', {'run': id(31), 'user': caroline, 'basic': 0, 'allowances': 300000, 'deductions': 0, 'net': 300000, 'lines': '[[0,"Returned: taken from your pay for money you did not receive (dispute 4)",300000]]'});
  db.execute('UPDATE settings SET relaxed = ?', [relaxed ? 1 : 0]);
  db.touch({'payreceipts', 'disputes', 'disputesteps', 'settings'});
  return s;
}

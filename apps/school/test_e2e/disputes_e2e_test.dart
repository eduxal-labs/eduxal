// Disputes about payments marked paid but never received, against a real school engine on localhost, through the app's own code. Nothing reaches Safaricom
// (flow B is in a Test school, where M-Pesa is simulated).
//   Flow A: an advance paid by hand. Tom says it never came: the deduction stops (the draft run is made again without it, the advance is On hold), the one who paid
//           it cannot answer, finance agrees, the advance is paid again, the deductions follow, and what was taken from his pay for it comes back as a "Returned:" line.
//   Flow B: a loan by simulated M-Pesa. Tom says it never came; the app shows Safaricom's answer; finance answers with proof (and a picture); Tom says "Still not
//           received"; an owner (who did not send it) decides with a reason and proof; Tom reads them, and may open it once more.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/disputes_e2e_test.dart
// Not part of `flutter test`: see test_e2e/README.md.

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient;
import 'package:eduxal_school/api.dart' show SchoolApi;
import 'package:eduxal_school/data/access.dart' show Access, Holder, Scope;
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/dispute_data.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/salary_data.dart';
import 'package:eduxal_school/ui/today_items.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show adminPhone, base, call, signIn, until, Device;

Int64 n(int v) => Int64(v);
List<int> b(String hex) => bytesOf(hex);
final _rand = Random();

/// A Kenyan number whose last digits are plain: the simulated provider pays at once, whatever the number.
String phone() => '+2547${List.generate(4, (_) => _rand.nextInt(10)).join()}1${List.generate(3, (_) => _rand.nextInt(10)).join()}';

Future<(String, String)?> send(Device d, String table, String action, GeneratedMessage args, {String? what}) async {
  d.sync.act(table, action, args, what: what ?? '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code, error FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused', row['error'] as String? ?? '') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async => expect(await send(d, table, action, args), isNull, reason: '$table.$action should apply');

/// A school with its owner and the people of the story. Each person is a device on the app's own sync code.
class Cast {
  Cast(this.sid, this.owner, this.cat);
  final String sid;
  final Device owner;
  final Catalogue cat;
  final people = <String, ({Device d, String id, String phone})>{};
  Device d(String k) => people[k]!.d;
  String id(String k) => people[k]!.id;
  Access access(String k) => Access.compute(d(k).sync.db, id(k), cat, d(k).sync.ready);

  static Future<Cast> open(String slug, {bool test = false}) async {
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    final cat = Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final ownerPhone = phone();
    final name = 'Dispute ${test ? 'Test ' : ''}School';
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': name, 'slug': '$slug-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    final sid = sch['id'] as String;
    if (test) {
      // a Test school: nothing it sends ever reaches Safaricom, and M-Pesa payouts are Simulated
      final (ts, tb) = await call('POST', '/system/schools/$sid/test', token: a, json: {'confirm': name});
      expect(ts, anyOf(200, 201, 204), reason: '$tb');
    }
    final signed = await signIn(ownerPhone, 'Olive Owner');
    final owner = await Device.make(sid, signed);
    owner.sync.connect();
    await owner.live();
    await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);
    final c = Cast(sid, owner, cat);
    await until(() => owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [ownerPhone]) != null, what: 'the owner is known', seconds: 20);
    c.people['olive'] = (d: owner, id: hexOf(owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [ownerPhone])), phone: ownerPhone);
    return c;
  }

  Future<void> join(String key, String name, String title, {String? role, bool teacher = false, bool makeOwner = false}) async {
    final p = phone();
    await ok(owner, 'staff', 'add', StaffAdd(phone: p, name: name, title: title, teacher: teacher));
    await until(() => owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [p]) != null, what: '$name is known', seconds: 20);
    final uid = hexOf(owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [p]));
    if (role != null) {
      final r = owner.sync.db.value('SELECT id FROM roles WHERE name = ?', [role]);
      await ok(owner, 'relations', 'assign', RelationsAssign(role: b(hexOf(r)), scope: n(Scope.school), kind: n(Holder.user), holder: b(uid)));
    }
    final dev = await Device.make(sid, await signIn(p, name));
    dev.sync.connect();
    await dev.live();
    await until(() => dev.count('memberships', 'status = 0') > 0 || dev.count('memberships', 'status = 1') > 0, what: '$name invited', seconds: 20);
    if (dev.count('memberships', 'status = 0') > 0) {
      dev.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
      await until(() => dev.count('memberships', 'status = 1') > 0, what: '$name joined', seconds: 20);
      await until(() => dev.sync.link.toString().contains('live') && !dev.sync.downloading, what: 'ready');
    }
    if (makeOwner) await ok(owner, 'memberships', 'own', MembershipsOwn(user: b(uid)));
    people[key] = (d: dev, id: uid, phone: p);
  }
}

Future<void> seen(bool Function() what, String why) => until(what, what: why, seconds: 25);

int thisMonth() => DateTime.now().year * 100 + DateTime.now().month;
int addMonth(int m, int by) {
  final d = DateTime(m ~/ 100, m % 100 + by);
  return d.year * 100 + d.month;
}

/// Cents as people write them, for Home's sentences.
String cash(int? c) => 'KES ${(((c ?? 0) / 100).round()).toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}.00';

void main() {
  setUpAll(() {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
  });

  test('flow A: an advance paid by hand never came: the deduction stops, finance agrees, it is paid again, the deductions follow, and what was taken comes back', () async {
    final c = await Cast.open('dispute-a');
    await c.join('ben', 'Ben Bursar', 'Bursar', role: 'Bursar');
    await c.join('finn', 'Finn Finance', 'Bursar', role: 'Bursar');
    await c.join('hannah', 'Hannah Head', 'Head teacher', role: 'Head teacher');
    await c.join('tom', 'Tom Teacher', 'Teacher', teacher: true);
    final ben = c.d('ben'), finn = c.d('finn'), hannah = c.d('hannah'), tom = c.d('tom'), olive = c.d('olive');
    final month = thisMonth();

    // ---- pay: Tom earns 80,000; he asks for 30,000 over 3 months; Hannah approves; Ben pays it by hand, writing nothing down ----
    await ok(ben, 'pay', 'save', PaySave(user: b(c.id('tom')), basic: n(8000000)));
    await seen(() => tom.count('pay') == 1, 'Tom sees his pay');
    final adv = hexOf(newId());
    await ok(tom, 'advances', 'request', AdvancesRequest(id: b(adv), amount: n(3000000), months: n(3), reason: 'School fees'));
    await seen(() => hannah.count('advances') == 1, 'Hannah sees the request');
    await ok(hannah, 'advances', 'approve', AdvancesApprove(id: b(adv)));
    await seen(() => ben.sync.db.value('SELECT status FROM advances WHERE id = ?', [b(adv)]) == 1, 'approved');
    final cashExpense = hexOf(newId());
    await ok(ben, 'advances', 'pay', AdvancesPay(id: b(adv), expense: b(cashExpense), method: n(0)));

    // ---- the receipt: how, when, the reference (none), who handled it; the person sees it, nobody else does ----
    await seen(() => tom.count('payreceipts') == 1, 'Tom has the receipt of his advance');
    final tomId = b(c.id('tom'));
    final receipt = receiptsOf(tom.sync.db, tomId).single;
    expect((receipt['kind'], receipt['provider'], receipt['method'], receipt['amount'], receipt['reference'], receipt['state']), (1, 0, 0, 3000000, null, 0));
    expect(receiptHow(receipt, (m) => 'Cash'), 'Paid by hand: Cash');
    expect(handlersOf(receipt).first, c.id('ben'), reason: 'the first handler is the one who recorded it');
    expect(handlersOf(receipt), contains(c.id('hannah')), reason: 'and the one who approved it');
    expect(canDispute(receipt, null), isTrue);
    expect(finn.count('payreceipts'), 1, reason: 'finance sees every receipt');
    expect(hannah.count('payreceipts'), 1);
    expect(await send(tom, 'payreceipts', 'confirm', PayreceiptsConfirm(id: receipt['id'] as List<int>)), isNull, reason: '"I got it" is optional, and once is enough');

    // ---- this month's draft run takes the first instalment (a month that has not started cannot be made, so there is one run to work with) ----
    final run1 = hexOf(newId());
    await ok(ben, 'runs', 'create', RunsCreate(id: b(run1), month: n(month)));
    await seen(() => ben.count('payslips', 'run = ?', [b(run1)]) == 1, 'a payslip');
    List<({int kind, String name, int amount})> lines(Device d, String run) => payslipLines(d.sync.db.value('SELECT lines FROM payslips WHERE run = ? AND user = ?', [b(run), tomId]));
    expect(lines(ben, run1).where((l) => l.kind == 3).single.amount, 1000000, reason: 'a third of 30,000 is taken from the pay');

    // ---- Tom says it never came ----
    final dispute = hexOf(newId());
    expect(await send(tom, 'disputes', 'open', DisputesOpen(id: b(dispute), receipt: receipt['id'] as List<int>, claim: n(0), note: 'I was not there that day')), isNull);
    expect(await send(tom, 'disputes', 'open', DisputesOpen(id: b(dispute), receipt: receipt['id'] as List<int>, claim: n(0), note: 'I was not there that day')), isNull, reason: 'sending it twice is safe');
    await seen(() => finn.count('disputes') == 1 && ben.count('disputes') == 1, 'finance sees it');
    final d = tom.sync.db.first('SELECT * FROM disputes WHERE id = ?', [b(dispute)])!;
    expect((d['number'], d['status'], d['kind'], d['amount'], d['claim']), (1, 0, 1, 3000000, 0));
    expect(tom.sync.db.first('SELECT dispute FROM payreceipts')!['dispute'], b(dispute), reason: 'the payment shows its dispute');
    // the deduction stops: the draft run was made again without it, and the advance is On hold
    await seen(() => lines(ben, run1).where((l) => l.kind == 3).isEmpty, 'the draft run no longer takes it');
    expect(onHold(tom.sync.db).keys, [hexOf(b(adv))], reason: 'the advance is On hold');
    expect(holdOf(finn.sync.db, b(adv))?['number'], 1);
    expect(finn.sync.db.value('SELECT net FROM payslips WHERE run = ? AND user = ?', [b(run1), tomId]), 8000000, reason: 'the whole pay, nothing taken for the advance');
    // who may do what, as the app's own rules say it
    final dRow = finn.sync.db.first('SELECT * FROM disputes WHERE id = ?', [b(dispute)])!;
    final rec = finn.sync.db.first('SELECT * FROM payreceipts WHERE id = ?', [dRow['receipt']])!;
    final benRights = DisputeRights.of(c.access('ben'), ben.sync.db, dRow, rec);
    final finnRights = DisputeRights.of(c.access('finn'), finn.sync.db, dRow, rec);
    expect((benRights.handled, benRights.canAnswer, benRights.why), (true, false, 'You paid this one, so someone else answers.'));
    expect((finnRights.handled, finnRights.canAnswer, finnRights.canAgree), (false, true, true));
    expect(needsFrom(c.access('finn'), finn.sync.db, dRow, rec), 'finance', reason: 'it needs Finn');
    expect(needsFrom(c.access('ben'), ben.sync.db, dRow, rec), isNull, reason: 'not Ben: he paid it');
    expect(disputeNeedCount(finn.sync.db, c.access('finn')), 1);
    expect(disputeNeedCount(ben.sync.db, c.access('ben')), 0);
    // the school says the same when Ben tries
    expect((await send(ben, 'disputes', 'answer', DisputesAnswer(id: b(dispute), step: newId(), text: 'It was paid')))?.$1, 'handled_it');
    expect((await send(ben, 'disputes', 'agree', DisputesAgree(id: b(dispute), note: 'Agreed')))?.$1, 'handled_it');
    expect((await send(tom, 'disputes', 'agree', DisputesAgree(id: b(dispute), note: 'I agree with myself')))?.$1, anyOf('forbidden', 'own_dispute'), reason: 'nobody answers their own dispute');
    expect((await send(finn, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: 'Received it surely', proof: 'sure')))?.$1, anyOf('forbidden', 'owners_only'), reason: 'only an owner decides it was received');
    // Home says what waits for whom
    expect(computeToday(tom.sync.db, c.access('tom'), cash: cash).needs.where((x) => x.go == Go.dispute), isEmpty, reason: 'nothing waits for Tom yet');
    expect(computeToday(finn.sync.db, c.access('finn'), cash: cash).needs.where((x) => x.go == Go.dispute).single.title, contains('Tom'));

    // ---- Finn answers with a cash book page; Tom is not satisfied; finance agrees ----
    final step = hexOf(newId());
    await ok(finn, 'disputes', 'answer', DisputesAnswer(id: b(dispute), step: b(step), text: 'The cash book of the 12th shows 30,000 counted out to you', reference: 'CASH-BOOK-14', amount: n(3000000)));
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 1, 'Tom sees the answer');
    final answered = tom.sync.db.select('SELECT * FROM disputesteps WHERE dispute = ? ORDER BY at, id', [b(dispute)]);
    expect(answered.map((s) => s['kind']), [0, 3], reason: 'opened, answered: steps are only ever added');
    expect(answered.last['reference'], 'CASH-BOOK-14');
    expect(computeToday(tom.sync.db, c.access('tom'), cash: cash).needs.where((x) => x.go == Go.dispute).single.title, 'Finance answered your dispute #1: say if you got it');
    expect(needsFrom(c.access('tom'), tom.sync.db, tom.sync.db.first('SELECT * FROM disputes')!, null), 'person');
    await ok(finn, 'disputes', 'agree', DisputesAgree(id: b(dispute), note: 'The cash book page was not signed, and nobody can say who handed it over'));
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 4, 'agreed');
    final agreed = tom.sync.db.first('SELECT * FROM disputes WHERE id = ?', [b(dispute)])!;
    expect((agreed['missing'], agreed['credit'], agreed['recover']), (3000000, 0, 0), reason: 'all 30,000 is missing; nothing was taken from pay yet; nothing left an M-Pesa account');
    expect(tom.sync.db.value('SELECT status FROM advances WHERE id = ?', [b(adv)]), 1, reason: 'the advance can be paid again');
    expect(tom.sync.db.first('SELECT state FROM payreceipts')!['state'], 1, reason: 'the first payment is reversed in the books');
    expect(onHold(tom.sync.db), isEmpty, reason: 'the hold ends when it is closed');

    // ---- paid again, and the deductions follow ----
    await ok(ben, 'advances', 'pay', AdvancesPay(id: b(adv), expense: b(hexOf(newId())), method: n(0), reference: 'CASH-BOOK-15'));
    await seen(() => tom.sync.db.value('SELECT status FROM advances WHERE id = ?', [b(adv)]) == 2, 'paid again');
    expect(tom.sync.db.value('SELECT fixed FROM disputes WHERE id = ?', [b(dispute)]), isNotNull, reason: 'the dispute says it was paid again');
    expect(tom.sync.db.select('SELECT kind FROM disputesteps WHERE dispute = ? AND kind = 19', [b(dispute)]).length, 1);
    await ok(ben, 'runs', 'refresh', RunsRefresh(id: b(run1)));
    await seen(() => lines(ben, run1).any((l) => l.kind == 3), 'the deductions follow');
    expect(lines(ben, run1).where((l) => l.kind == 3).single.amount, 1000000, reason: 'the first instalment is taken again');
    await seen(() => tom.count('payreceipts') == 2, 'the new payment has its own receipt');
    final second = receiptsOf(tom.sync.db, tomId).first;
    expect((second['reference'], second['state'], second['dispute']), ('CASH-BOOK-15', 0, null));

    // ---- the run is approved and paid: 10,000 is taken. Tom says this second payment did not come either ----
    await ok(hannah, 'runs', 'approve', RunsApprove(id: b(run1)));
    await ok(ben, 'runs', 'pay', RunsPay(id: b(run1), method: n(2), reference: 'BANK-1'));
    await seen(() => tom.sync.db.value('SELECT "left" FROM advances WHERE id = ?', [b(adv)]) == 2000000, 'the advance has 20,000 left');
    final dispute2 = hexOf(newId());
    await ok(tom, 'disputes', 'open', DisputesOpen(id: b(dispute2), receipt: second['id'] as List<int>, claim: n(0)));
    await seen(() => finn.count('disputes') == 2, 'finance sees the second');
    expect(holdOf(finn.sync.db, b(adv))?['number'], 2);
    await ok(finn, 'disputes', 'agree', DisputesAgree(id: b(dispute2), note: 'The signed page is missing again'));
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute2)]) == 4, 'agreed again');
    final agreed2 = tom.sync.db.first('SELECT * FROM disputes WHERE id = ?', [b(dispute2)])!;
    expect((agreed2['credit'], owingOf(agreed2)), (1000000, 1000000), reason: 'the 10,000 taken from his pay for it is owed back');
    expect(tom.sync.db.value('SELECT status FROM advances WHERE id = ?', [b(adv)]), 1);
    // it comes back as a line of its own in the next pay that is made: a draft run for last month (a month that has begun)
    final runL = hexOf(newId());
    await ok(ben, 'runs', 'create', RunsCreate(id: b(runL), month: n(addMonth(month, -1))));
    await seen(() => ben.count('payslips', 'run = ?', [b(runL)]) == 1, 'a draft with a payslip');
    final back = lines(ben, runL).where((l) => isReturnedLine(l.name)).single;
    expect(back.amount, 1000000);
    expect(returnedLine(back.name).title, 'Taken from your pay for money you did not receive');
    expect(returnedLine(back.name).dispute, '2');
    expect(lines(ben, runL).where((l) => l.kind == 3), isEmpty, reason: 'nothing is taken for an advance that is not paid');
    expect(ben.sync.db.value('SELECT net FROM payslips WHERE run = ? AND user = ?', [b(runL), tomId]), 8000000 + 1000000, reason: 'his whole pay, and what was taken, given back');
    expect(finn.sync.db.first('SELECT planned FROM disputes WHERE id = ?', [b(dispute2)])!['planned'], 1000000);
    // the pattern for owners: two disputes are not a pattern
    expect(patternsOf(olive.sync.db), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('flow B: a loan by simulated M-Pesa never came: Safaricom\'s answer, proof, "still not received", an owner decides with a reason and proof, the person reads it', () async {
    final c = await Cast.open('dispute-b', test: true);
    await c.join('ben', 'Ben Bursar', 'Bursar', role: 'Bursar');
    await c.join('finn', 'Finn Finance', 'Bursar', role: 'Bursar');
    await c.join('hannah', 'Hannah Head', 'Head teacher', role: 'Head teacher');
    await c.join('tom', 'Tom Teacher', 'Teacher', teacher: true);
    await c.join('omar', 'Omar Owner', 'Chairperson', makeOwner: true);
    final ben = c.d('ben'), finn = c.d('finn'), hannah = c.d('hannah'), tom = c.d('tom'), olive = c.d('olive'), omar = c.d('omar');
    await seen(() => omar.sync.ready?['owner'] == true || c.access('omar').owner, 'Omar is an owner');
    final month = thisMonth();
    final tomId = b(c.id('tom'));

    // ---- Tom's loan, paid out by simulated M-Pesa (prepared by Ben, approved by Hannah, sent by Olive with a code) ----
    await ok(ben, 'pay', 'save', PaySave(user: tomId, basic: n(8000000)));
    final loan = hexOf(newId());
    await ok(tom, 'staffloans', 'request', StaffloansRequest(id: b(loan), amount: n(5000000), monthly: n(500000), first: n(month), reason: 'School fees'));
    await seen(() => hannah.count('staffloans', 'id = ? AND status = 0', [b(loan)]) == 1, 'the request reaches finance');
    await ok(hannah, 'staffloans', 'approve', StaffloansApprove(id: b(loan)));
    await seen(() => tom.sync.db.value('SELECT status FROM staffloans WHERE id = ?', [b(loan)]) == 1, 'Tom sees the agreed terms');
    await ok(tom, 'staffloans', 'accept', StaffloansAccept(id: b(loan)));
    await seen(() => ben.sync.db.value('SELECT status FROM staffloans WHERE id = ?', [b(loan)]) == 2, 'accepted');
    final pay = hexOf(newId());
    await ok(ben, 'disbursements', 'prepare', DisbursementsPrepare(id: b(pay), purpose: n(2), user: tomId, ref: b(loan), provider: n(1)));
    await seen(() => hannah.count('disbursements', 'id = ?', [b(pay)]) == 1, 'Hannah sees the payout');
    await ok(hannah, 'disbursements', 'approve', DisbursementsApprove(id: b(pay)));
    final api = SchoolApi(ApiClient(base: base, tokens: olive.tokens));
    final code = await api.payoutCode(c.sid, [pay]);
    final sent = await api.payoutSend(c.sid, [pay], '${code['code']}');
    expect((sent['items'] as List).cast<Map>().single['state'], 4);
    await seen(() => tom.sync.db.value('SELECT status FROM staffloans WHERE id = ?', [b(loan)]) == 3, 'Tom sees the loan paid out');

    // ---- the receipt: simulated M-Pesa, with its receipt and the number it went to (partly hidden) ----
    await seen(() => tom.count('payreceipts') == 1, 'Tom has the receipt');
    final receipt = receiptsOf(tom.sync.db, tomId).single;
    expect((receipt['kind'], receipt['provider'], receipt['amount']), (2, 2, 5000000));
    expect('${receipt['reference']}', startsWith('SIM'));
    expect('${receipt['hint']}', contains('•'), reason: 'the number is partly hidden');
    expect(receiptHow(receipt, (m) => ''), 'Sent by simulated M-Pesa');
    expect(handlersOf(receipt), containsAll([c.id('ben'), c.id('hannah'), c.id('olive')]), reason: 'who prepared, approved and sent it');

    // ---- Tom says it never came: Safaricom is "asked" (simulated: nothing leaves), and the answer is in the dispute ----
    final dispute = hexOf(newId());
    await ok(tom, 'disputes', 'open', DisputesOpen(id: b(dispute), receipt: receipt['id'] as List<int>, claim: n(0)));
    await seen(() => tom.count('disputesteps', 'dispute = ? AND kind = 2', [b(dispute)]) == 1, 'Safaricom\'s answer is in the dispute');
    final answer = tom.sync.db.first('SELECT * FROM disputesteps WHERE dispute = ? AND kind = 2', [b(dispute)])!;
    expect(answer['reference'], receipt['reference']);
    expect(answer['amount'], 5000000);
    expect('${answer['hint']}', contains('SIMULATED'));
    expect(wentElsewhere(answer), isFalse, reason: 'it went to his own number');
    expect(onHold(tom.sync.db).keys, [hexOf(b(loan))], reason: 'the loan is On hold: nothing is taken for it');
    // the people who prepared, approved and sent it cannot answer: Ben, Hannah, Olive (an owner who sent it is shown as the payer)
    for (final who in ['ben', 'hannah', 'olive']) {
      final dr = tom.sync.db.first('SELECT * FROM disputes')!;
      final r = DisputeRights.of(c.access(who), c.d(who).sync.db, dr, c.d(who).sync.db.first('SELECT * FROM payreceipts'));
      expect(r.handled, isTrue, reason: who);
      expect(r.canAnswer || r.canAgree, isFalse, reason: '$who paid it');
    }
    expect(DisputeRights.of(c.access('olive'), olive.sync.db, olive.sync.db.first('SELECT * FROM disputes')!, olive.sync.db.first('SELECT * FROM payreceipts')).why, 'You are an owner and you paid this one, so someone else answers.');
    expect((await send(olive, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: 'It was received for sure', proof: 'M-Pesa log')))?.$1, 'handled_it', reason: 'an owner who sent it cannot decide');

    // ---- Finn answers with proof, and a picture is put with it (once, by the author) ----
    final step = hexOf(newId());
    await ok(finn, 'disputes', 'answer', DisputesAnswer(id: b(dispute), step: b(step), text: 'M-Pesa shows the payment completed to your number', reference: '${receipt['reference']}', amount: n(5000000), picture: true));
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 1, 'Tom sees the answer');
    final png = Uint8List.fromList(base64.decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));
    final finnApi = SchoolApi(ApiClient(base: base, tokens: finn.tokens));
    await finnApi.putFile(c.sid, 'disputes/$dispute/steps/$step', png, 'image/png');
    final tomApi = SchoolApi(ApiClient(base: base, tokens: tom.tokens));
    expect(await tomApi.getFile(c.sid, 'disputes/$dispute/steps/$step'), png, reason: 'the person reads the picture finance added');
    expect(tom.sync.db.value('SELECT picture FROM disputesteps WHERE id = ?', [b(step)]), 1);
    expect(computeToday(tom.sync.db, c.access('tom'), cash: cash).needs.where((x) => x.go == Go.dispute).single.title, 'Finance answered your dispute #1: say if you got it');

    // ---- Tom: "Still not received" goes to an owner ----
    await ok(tom, 'disputes', 'still', DisputesStill(id: b(dispute), note: 'No message from M-Pesa on my phone'));
    await seen(() => omar.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 2, 'the owner sees it');
    final omarDispute = omar.sync.db.first('SELECT * FROM disputes')!;
    expect(omarDispute['disagreed'], 1);
    expect(needsFrom(c.access('omar'), omar.sync.db, omarDispute, omar.sync.db.first('SELECT * FROM payreceipts')), 'owner');
    expect(disputeNeedCount(omar.sync.db, c.access('omar')), 1);
    expect(computeToday(omar.sync.db, c.access('omar'), cash: cash).needs.where((x) => x.go == Go.dispute).single.title, contains('still not received'));
    expect((await send(finn, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: 'Received it surely', proof: 'sure')))?.$1, anyOf('forbidden', 'owners_only'), reason: 'finance does not decide');

    // ---- the owner decides: a reason of 10 letters and proof are needed ----
    expect((await send(omar, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: 'too short', proof: 'M-Pesa log')))?.$1, anyOf('bad_args', 'reason_required'));
    expect((await send(omar, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: 'The receipt shows his own number', proof: '')))?.$1, anyOf('bad_args', 'proof_required'));
    const reason = 'The receipt shows the payment completed to his own number';
    await ok(omar, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: reason, proof: 'M-Pesa log line 12', reference: '${receipt['reference']}'));

    // ---- what Tom sees: the decision with the reason and the proof; he may open it once more ----
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 3, 'Tom sees the decision');
    final decided = tom.sync.db.first('SELECT * FROM disputes WHERE id = ?', [b(dispute)])!;
    expect((decided['how'], decided['disagreed'], hexOf(decided['decider'])), (1, 1, c.id('omar')));
    expect(disputeState(decided, mine: true), 'An owner decided it was received');
    final step7 = tom.sync.db.first('SELECT * FROM disputesteps WHERE dispute = ? AND kind = 7', [b(dispute)])!;
    expect('${step7['text']}', allOf(contains(reason), contains('M-Pesa log line 12')), reason: 'the person reads the reason and the proof');
    expect(onHold(tom.sync.db), isEmpty);
    final tomToday = computeToday(tom.sync.db, c.access('tom'), cash: cash).needs.where((x) => x.go == Go.dispute).single;
    expect(tomToday.title, 'An owner decided dispute #1: you may open it once more');
    expect(needsFrom(c.access('tom'), tom.sync.db, decided, null), 'person');
    // once more, with new information; and not a third time
    await ok(tom, 'disputes', 'reopen', DisputesReopen(id: b(dispute), note: 'My phone was lost that day, the number was not mine'));
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 2, 'opened again');
    expect(tom.sync.db.value('SELECT reopens FROM disputes WHERE id = ?', [b(dispute)]), 1);
    await ok(omar, 'disputes', 'decide', DisputesDecide(id: b(dispute), step: newId(), reason: 'We looked again and it stands', proof: 'Safaricom statement'));
    await seen(() => tom.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 3, 'decided again');
    expect((await send(tom, 'disputes', 'reopen', DisputesReopen(id: b(dispute), note: 'A third time')))?.$1, 'reopened_once');
    expect(needsFrom(c.access('tom'), tom.sync.db, tom.sync.db.first('SELECT * FROM disputes')!, null), isNull, reason: 'nothing more to do');
    // finance sees it closed; the steps tell the whole story, in order, never edited
    await seen(() => finn.sync.db.value('SELECT status FROM disputes WHERE id = ?', [b(dispute)]) == 3, 'finance sees it closed');
    expect(finn.sync.db.select('SELECT kind FROM disputesteps WHERE dispute = ? ORDER BY at, id', [b(dispute)]).map((r) => r['kind']).toList(), [0, 1, 2, 3, 5, 7, 9, 7]);
    expect(disputeNeedCount(finn.sync.db, c.access('finn')), 0);
  }, timeout: const Timeout(Duration(minutes: 8)));
}

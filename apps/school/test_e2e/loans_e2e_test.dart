// A loan from start to finish against a real school engine on localhost, through the app's own code, in a TEST school (so M-Pesa payouts are Simulated and nothing
// reaches Safaricom): Tom asks for 50,000 at 5,000 a month (a loan above the limit is refused with the school's words and withdrawn first), Hannah agrees the terms,
// Tom accepts them, Ben prepares the payout, Hannah approves it (Ben cannot), Ben cannot send, the owner gets a code and sends it: simulated M-Pesa pays it and
// the loan becomes "being paid back". Then two runs: last month's takes nothing (the loan was not paid out then), this month's takes 5,000 by itself, shows it on
// the payslip with what is left, and is paid by simulated M-Pesa; the loan's balance follows, and Tom's own pages (read through the app's own readers) say what
// was sent, the receipt, what was taken and what is still owed. Not part of `flutter test`: see test_e2e/README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/loans_e2e_test.dart
//
// The live school's clock is the real one, so only this month can take an instalment (a loan is taken from the month it was paid out); the months that follow,
// with their instalments and the shortfall of the third rule, are covered with a clock by the school's own test (services school/test/loans.mjs).

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, ApiError;
import 'package:eduxal_school/api.dart' show SchoolApi;
import 'package:eduxal_school/data/access.dart' show Access, Holder, Scope;
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/loan_math.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/loan_data.dart';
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

/// A Kenyan number whose last four digits are plain: the simulated provider pays at once, whatever the number.
String phone() => '+2547${List.generate(4, (_) => _rand.nextInt(10)).join()}1${List.generate(3, (_) => _rand.nextInt(10)).join()}';

Future<(String, String)?> send(Device d, String table, String action, GeneratedMessage args, {String? what}) async {
  d.sync.act(table, action, args, what: what ?? '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code, error FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused', row['error'] as String? ?? '') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async => expect(await send(d, table, action, args), isNull, reason: '$table.$action should apply');

void main() {
  test('a loan: asked, agreed, accepted, paid out by simulated M-Pesa, taken from the pay, and what the person sees', () async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    final cat = Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final ownerPhone = phone();
    const schoolName = 'Loan Test School';
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': schoolName, 'slug': 'loan-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    final sid = sch['id'] as String;
    // a Test school: nothing it sends ever reaches Safaricom, and M-Pesa payouts are Simulated
    final (ts, tb) = await call('POST', '/system/schools/$sid/test', token: a, json: {'confirm': schoolName});
    expect(ts, anyOf(200, 201, 204), reason: '$tb');
    final signed = await signIn(ownerPhone, 'Olive Owner');
    final owner = await Device.make(sid, signed);
    owner.sync.connect();
    await owner.live();
    await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);
    expect(owner.sync.ready?['test'], 1, reason: 'a Test school');

    final people = <String, ({Device d, String id, String phone})>{};
    Future<void> join(String key, String name, String title, {String? role, bool teacher = false}) async {
      final p = phone();
      await ok(owner, 'staff', 'add', StaffAdd(phone: p, name: name, title: title, teacher: teacher));
      await until(() => owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [p]) != null, what: '$name is known', seconds: 20);
      final id = hexOf(owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [p]));
      if (role != null) {
        final r = owner.sync.db.value('SELECT id FROM roles WHERE name = ?', [role]);
        await ok(owner, 'relations', 'assign', RelationsAssign(role: b(hexOf(r)), scope: n(Scope.school), kind: n(Holder.user), holder: b(id)));
      }
      final d = await Device.make(sid, await signIn(p, name));
      d.sync.connect();
      await d.live();
      await until(() => d.count('memberships', 'status = 0') > 0 || d.count('memberships', 'status = 1') > 0, what: '$name invited', seconds: 20);
      if (d.count('memberships', 'status = 0') > 0) {
        d.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
        await until(() => d.count('memberships', 'status = 1') > 0, what: '$name joined', seconds: 20);
        await until(() => d.sync.link.toString().contains('live') && !d.sync.downloading, what: 'ready');
      }
      people[key] = (d: d, id: id, phone: p);
    }

    await join('ben', 'Ben Bursar', 'Bursar', role: 'Bursar');
    await join('hannah', 'Hannah Head', 'Head teacher', role: 'Head teacher');
    await join('tom', 'Tom Teacher', 'Teacher', teacher: true);
    final ben = people['ben']!.d, hannah = people['hannah']!.d, tom = people['tom']!.d;
    String id(String k) => people[k]!.id;
    Future<void> seen(bool Function() what, String why) => until(what, what: why, seconds: 25);
    final month = thisMonth();
    final last = addMonth(month, -1);

    // ---- pay: Tom earns 80,000 ----
    await ok(ben, 'pay', 'save', PaySave(user: b(id('tom')), basic: n(8000000)));
    await seen(() => tom.count('pay') == 1, 'Tom sees his pay');

    // ---- a loan above the limit: asked, refused on approval in the school's words, withdrawn ----
    final big = hexOf(newId());
    await ok(tom, 'staffloans', 'request', StaffloansRequest(id: b(big), amount: n(30000000), monthly: n(1500000), first: n(month), reason: 'A plot'));
    await seen(() => hannah.count('staffloans') == 1, 'Hannah sees the request');
    final refusal = await send(hannah, 'staffloans', 'approve', StaffloansApprove(id: b(big)));
    expect(refusal?.$1, 'over_limit');
    expect(refusal?.$2, allOf(contains('KES 240,000'), contains('3 months of basic pay'), contains('KES 60,000 over')), reason: 'the school says the limit, the total and how far over');
    await ok(tom, 'staffloans', 'withdraw', StaffloansWithdraw(id: b(big)));

    // ---- 50,000 at 5,000 a month: the app shows 10 months before it is asked; the school works out the same ----
    final terms = loanTerms(5000000, monthly: 500000)!;
    expect((terms.monthly, terms.months), (500000, 10));
    final loan = hexOf(newId());
    await ok(tom, 'staffloans', 'request', StaffloansRequest(id: b(loan), amount: n(5000000), monthly: n(terms.monthly), first: n(month), reason: 'School fees'));
    await seen(() => hannah.count('staffloans', 'id = ? AND status = 0', [b(loan)]) == 1, 'the request reaches finance');
    final asked = hannah.sync.db.first('SELECT * FROM staffloans WHERE id = ?', [b(loan)])!;
    expect((asked['months'], asked['monthly']), (10, 500000), reason: 'the school and the app agree: 10 months of 5,000');
    final room = LoanRoom.of(hannah.sync.db, sid, b(id('tom')), except: b(loan));
    expect((room.limit, room.before), (24000000, 0));
    expect(room.check(5000000).isOver, isFalse);
    expect((await send(ben, 'staffloans', 'pay', StaffloansPay(id: b(loan), expense: b(hexOf(newId())), method: n(1))))?.$1, 'wrong_state', reason: 'nothing is paid before it is agreed');
    expect((await send(tom, 'staffloans', 'approve', StaffloansApprove(id: b(loan))))?.$1, 'forbidden');
    await ok(hannah, 'staffloans', 'approve', StaffloansApprove(id: b(loan)));
    await seen(() => tom.sync.db.value('SELECT status FROM staffloans WHERE id = ?', [b(loan)]) == 1, 'Tom sees the agreed terms');
    // the same terms, the whole schedule, before he accepts
    final tl = tom.sync.db.first('SELECT * FROM staffloans WHERE id = ?', [b(loan)])!;
    final plan = loanSchedule(tl['amount'] as int, tl['monthly'] as int, tl['first'] as int);
    expect(plan.length, 10);
    expect(plan.fold<int>(0, (t, l) => t + l.amount), 5000000);
    expect(loanState(tl, mine: true), 'Waiting for you to accept');
    expect((await send(ben, 'disbursements', 'prepare', DisbursementsPrepare(id: b(hexOf(newId())), purpose: n(2), user: b(id('tom')), ref: b(loan), provider: n(1))))?.$1, 'wrong_state', reason: 'not until he has accepted');
    await ok(tom, 'staffloans', 'accept', StaffloansAccept(id: b(loan)));
    await seen(() => ben.sync.db.value('SELECT status FROM staffloans WHERE id = ?', [b(loan)]) == 2, 'accepted');

    // ---- paid out by M-Pesa (simulated): prepared by Ben, approved by Hannah, sent by the owner with a code ----
    final pay1 = hexOf(newId());
    await ok(ben, 'disbursements', 'prepare', DisbursementsPrepare(id: b(pay1), purpose: n(2), user: b(id('tom')), ref: b(loan), provider: n(1)));
    await seen(() => hannah.count('disbursements', 'id = ?', [b(pay1)]) == 1, 'Hannah sees the payout');
    final prepared = ben.sync.db.first('SELECT * FROM disbursements WHERE id = ?', [b(pay1)])!;
    expect(prepared['provider'], 2, reason: 'a Test school: Simulated');
    expect(prepared['amount'], 5000000, reason: 'the school took the amount from the loan');
    expect(payoutProvider(prepared['provider']), 'Simulated');
    expect(payoutState(prepared), 'Prepared');
    expect((await send(ben, 'disbursements', 'approve', DisbursementsApprove(id: b(pay1))))?.$1, 'forbidden', reason: 'the bursar prepares; someone else approves');
    await ok(hannah, 'disbursements', 'approve', DisbursementsApprove(id: b(pay1)));
    await seen(() => ben.sync.db.value('SELECT state FROM disbursements WHERE id = ?', [b(pay1)]) == 1, 'approved');
    // sending is two calls with the person's own sign-in; the bursar has no right to send
    await expectLater(SchoolApi(ApiClient(base: base, tokens: ben.tokens)).payoutCode(sid, [pay1]), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'forbidden')));
    final api = SchoolApi(ApiClient(base: base, tokens: owner.tokens));
    final code = await api.payoutCode(sid, [pay1]);
    expect(code['count'], 1);
    expect(code['total'], 5000000);
    expect(code['simulated'], 1, reason: 'the summary says how many are simulated');
    expect(code['code'], isNotNull, reason: 'in development the answer carries the code');
    await expectLater(api.payoutSend(sid, [pay1], '000000'), throwsA(isA<ApiError>()), reason: 'a wrong code sends nothing');
    final sent = await api.payoutSend(sid, [pay1], '${code['code']}');
    final items = (sent['items'] as List).cast<Map>();
    expect(items.single['state'], 4, reason: '$items');
    await seen(() => tom.sync.db.value('SELECT status FROM staffloans WHERE id = ?', [b(loan)]) == 3, 'Tom sees the loan paid out');
    final paid1 = tom.sync.db.first('SELECT * FROM disbursements WHERE id = ?', [b(pay1)])!;
    expect(paid1['state'], 4);
    expect('${paid1['receipt']}', startsWith('SIM'));
    expect(isSimulated(paid1), isTrue);
    expect(tom.sync.db.value('SELECT "left" FROM staffloans WHERE id = ?', [b(loan)]), 5000000);
    expect(loanState(tom.sync.db.first('SELECT * FROM staffloans WHERE id = ?', [b(loan)])!), 'Paid out');

    // ---- two runs: last month's takes nothing (the loan was not paid out then), this month's takes 5,000 by itself ----
    final runOld = hexOf(newId());
    await ok(ben, 'runs', 'create', RunsCreate(id: b(runOld), month: n(last)));
    await seen(() => ben.count('payslips', 'run = ?', [b(runOld)]) == 1, 'last month has a payslip');
    final oldLines = payslipLines(ben.sync.db.value('SELECT lines FROM payslips WHERE run = ?', [b(runOld)]));
    expect(oldLines.where((l) => isLoanLine(l.name)), isEmpty, reason: 'nothing is taken for a month before the loan was paid out');
    await ok(hannah, 'runs', 'approve', RunsApprove(id: b(runOld)));
    await ok(ben, 'runs', 'pay', RunsPay(id: b(runOld), method: n(2), reference: 'BANK-OLD'));

    final run = hexOf(newId());
    await ok(ben, 'runs', 'create', RunsCreate(id: b(run), month: n(month)));
    await seen(() => ben.count('payslips', 'run = ?', [b(run)]) == 1, 'this month has a payslip');
    final slip = ben.sync.db.first('SELECT * FROM payslips WHERE run = ?', [b(run)])!;
    final lines = payslipLines(slip['lines']);
    final instalment = lines.where((l) => isLoanLine(l.name)).single;
    expect(instalment.kind, 3);
    expect(instalment.amount, 500000, reason: 'the agreed amount, by itself');
    expect(loanLineTitle(instalment.name), 'Loan instalment: School fees');
    expect(loanLineLeft(instalment.name), 4500000, reason: 'the line says what is left after it');
    expect(slip['net'], 8000000 - 500000);
    final ev = ben.sync.db.first('SELECT * FROM loanevents WHERE run = ? AND kind = 1', [b(run)])!;
    expect((ev['amount'], ev['due']), (500000, 500000), reason: 'nothing was cut short: due = taken');
    await ok(hannah, 'runs', 'approve', RunsApprove(id: b(run)));

    // pay it by simulated M-Pesa: prepared by Ben, approved by Hannah, sent by the owner
    final pay2 = hexOf(newId());
    await ok(ben, 'disbursements', 'prepare', DisbursementsPrepare(id: b(pay2), purpose: n(0), user: b(id('tom')), run: b(run), provider: n(1)));
    await seen(() => hannah.count('disbursements', 'id = ?', [b(pay2)]) == 1, 'Hannah sees the salary payout');
    expect(ben.sync.db.value('SELECT amount FROM disbursements WHERE id = ?', [b(pay2)]), 7500000, reason: 'the payslip\'s net, from the school');
    expect((await send(ben, 'runs', 'pay', RunsPay(id: b(run), method: n(2))))?.$1, 'payouts_started', reason: 'by hand is refused while a payout is going');
    await ok(hannah, 'disbursements', 'approve', DisbursementsApprove(id: b(pay2)));
    final code2 = await api.payoutCode(sid, [pay2]);
    final sent2 = await api.payoutSend(sid, [pay2], '${code2['code']}');
    expect((sent2['items'] as List).cast<Map>().single['state'], 4);

    // ---- what the person sees ----
    await seen(() => tom.sync.db.value('SELECT status FROM runs WHERE id = ?', [b(run)]) == 2 && tom.sync.db.value('SELECT "left" FROM staffloans WHERE id = ?', [b(loan)]) == 4500000, 'the run is paid and the balance follows it');
    final mine = tom.sync.db.first('SELECT * FROM staffloans WHERE id = ?', [b(loan)])!;
    expect(loanState(mine, mine: true), 'Being paid back');
    final ownEvents = tom.sync.db.select('SELECT e.*, r.status AS rstatus FROM loanevents e LEFT JOIN runs r ON r.id = e.run WHERE e.loan = ? ORDER BY e.created', [b(loan)]);
    final rows = loanPlan(mine, ownEvents);
    expect(rows.first.state, 'Taken');
    expect(rows.first.amount, 500000);
    expect(rows.where((r) => r.state == 'To come').length, 9);
    expect(rows.fold<int>(0, (t, r) => t + r.amount), 5000000, reason: 'the schedule never loses a cent');
    final slipRow = tom.sync.db.first('''SELECT p.*, d.receipt AS receipt, d.provider AS provider FROM payslips p LEFT JOIN disbursements d ON d.run = p.run AND d.user = p.user AND d.purpose = 0 AND d.state = 4 WHERE p.run = ?''', [b(run)])!;
    expect(slipRow['expense'], isNotNull);
    expect('${slipRow['receipt']}', startsWith('SIM'));
    expect(slipRow['provider'], 2);
    expect(slipRow['net'], 7500000);
    expect(payslipLines(slipRow['lines']).where((l) => isLoanLine(l.name)).single.amount, 500000);
    // Home says it was sent, with the receipt
    final access = Access.compute(tom.sync.db, id('tom'), cat, tom.sync.ready);
    final home = computeToday(tom.sync.db, access, cash: (c) => 'KES ${(((c ?? 0) / 100).round()).toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}.00');
    final said = home.updates.where((u) => u.go == Go.payslip && u.title.endsWith('was sent')).toList();
    expect(said.length, 1, reason: '${home.updates.map((u) => u.title)}');
    expect(said.single.title, contains('KES 75,000'));
    expect(said.single.meta, allOf(contains('Simulated M-Pesa'), contains('Receipt SIM')));
    // the person sees only their own payouts
    expect(tom.count('disbursements', 'user != ?', [b(id('tom'))]), 0);
    expect(tom.count('disbursements'), 2, reason: 'the loan and the salary');
    // the books: lent 50,000, taken 5,000, owed 45,000
    final book = ben.sync.db.select('SELECT "left", amount FROM staffloans WHERE status = 3').single;
    expect((book['amount'], book['left']), (5000000, 4500000));
  }, timeout: const Timeout(Duration(minutes: 6)));
}

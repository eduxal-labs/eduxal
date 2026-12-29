// Salaries, advances and charges against a real school engine on localhost, through the app's own sync code, with four people: a bursar (finance),
// a head teacher (the approver), and two teachers. Nobody has pay set, so a run is refused and the refusal is said at once; the bursar sets pay (one by one
// and for several), a teacher asks for an advance, the head teacher approves it and the bursar pays it out; a run is made, a charge too large is refused
// in the school's words and a smaller one is taken, the head teacher approves, the bursar pays, and each teacher's payslip arrives to that teacher alone,
// with the Home update that says what they were paid. Not part of `flutter test`: see test_e2e/README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/salaries_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart' show Access, Holder, Scope;
import 'package:eduxal_school/data/catalogue.dart';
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

import 'sync_e2e_test.dart' show adminPhone, base, call, randomPhone, signIn, until, Device;

Int64 n(int v) => Int64(v);
List<int> b(String hex) => bytesOf(hex);

/// Sends one action through the app's sync code; returns the refusal's code and sentence, or null when applied.
Future<(String, String)?> send(Device d, String table, String action, GeneratedMessage args, {String? what}) async {
  d.sync.act(table, action, args, what: what ?? '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code, error FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused', row['error'] as String? ?? '') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async => expect(await send(d, table, action, args), isNull, reason: '$table.$action should apply');

void main() {
  test('pay set, an advance asked and paid out, a run with a charge, paid; each payslip reaches only its owner', () async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    final cat = Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final ownerPhone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Pay School', 'slug': 'pay-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    final sid = sch['id'] as String;
    final signed = await signIn(ownerPhone, 'Olive Owner');
    final owner = await Device.make(sid, signed);
    owner.sync.connect();
    await owner.live();
    await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);

    final people = <String, ({Device d, String id})>{};
    Future<void> join(String key, String name, String title, {String? role, bool teacher = false}) async {
      final phone = randomPhone();
      await ok(owner, 'staff', 'add', StaffAdd(phone: phone, name: name, title: title, teacher: teacher));
      await until(() => owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [phone]) != null, what: '$name is known', seconds: 20);
      final id = hexOf(owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [phone]));
      if (role != null) {
        final r = owner.sync.db.value('SELECT id FROM roles WHERE name = ?', [role]);
        await ok(owner, 'relations', 'assign', RelationsAssign(role: b(hexOf(r)), scope: n(Scope.school), kind: n(Holder.user), holder: b(id)));
      }
      final d = await Device.make(sid, await signIn(phone, name));
      d.sync.connect();
      await d.live();
      await until(() => d.count('memberships', 'status = 0') > 0 || d.count('memberships', 'status = 1') > 0, what: '$name invited', seconds: 20);
      if (d.count('memberships', 'status = 0') > 0) {
        d.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
        await until(() => d.count('memberships', 'status = 1') > 0, what: '$name joined', seconds: 20);
        await until(() => d.sync.link.toString().contains('live') && !d.sync.downloading, what: 'ready');
      }
      people[key] = (d: d, id: id);
    }

    await join('ben', 'Ben Bursar', 'Bursar', role: 'Bursar');
    await join('hannah', 'Hannah Head', 'Head teacher', role: 'Head teacher');
    await join('tom', 'Tom Teacher', 'Teacher', teacher: true);
    await join('tina', 'Tina Teacher', 'Teacher', teacher: true);
    final ben = people['ben']!.d, hannah = people['hannah']!.d, tom = people['tom']!.d, tina = people['tina']!.d;
    String id(String k) => people[k]!.id;
    Future<void> everyoneSees(bool Function() what, String why) => until(what, what: why, seconds: 25);

    // ---- a run with nobody on pay: refused, said at once, and gone from the screen ----
    final said = <(String, String)>[];
    ben.sync.onRefused = (what, why) => said.add((what, why));
    final month = DateTime.now().year * 100 + DateTime.now().month;
    final firstRun = hexOf(newId());
    ben.sync.act('runs', 'create', RunsCreate(id: b(firstRun), month: n(month)), what: 'Made the salary run for this month', local: (l) => l.put('runs', {'id': b(firstRun), 'month': month, 'status': 0, 'creator': b(id('ben')), 'created': 1, 'total': 0, 'updated': 1}));
    expect(ben.count('runs'), 1, reason: 'it shows at once');
    await ben.settled();
    expect(ben.count('runs'), 0, reason: 'and the refusal takes it back');
    expect(said.length, 1, reason: 'and says so, where the person is');
    expect(said.single.$2, 'Set pay for at least one active staff member first.');

    // ---- pay: one in one step, two together; nobody sets their own ----
    expect(await send(ben, 'pay', 'save', PaySave(user: b(id('tom')), basic: n(8000000), lines: [PaySave_LinesItem(kind: n(0), name: 'House allowance', amount: n(1500000)), PaySave_LinesItem(kind: n(1), name: 'NSSF', amount: n(200000))])), isNull);
    expect(await send(ben, 'pay', 'many', PayMany(users: [b(id('tina'))], basic: n(5000000))), isNull);
    final own = await send(ben, 'pay', 'save', PaySave(user: b(id('ben')), basic: n(1000000)));
    expect(own?.$1, 'own_salary', reason: 'nobody sets their own pay');
    expect(own?.$2, contains('own salary'));
    await everyoneSees(() => tom.count('pay') == 1 && tina.count('pay') == 1, 'each sees their own pay');
    expect(tom.sync.db.value('SELECT basic FROM pay'), 8000000);
    expect(tom.count('pay', 'user = ?', [b(id('tina'))]), 0, reason: 'Tom never receives Tina\'s pay');
    expect(ben.count('pay'), 2, reason: 'the bursar sees both');
    expect(staffPay(ben.sync.db).where((p) => p.basic != null).length, 2);

    // ---- an advance: Tom asks, Hannah approves, Ben pays it out ----
    final adv = hexOf(newId());
    // the limit is soft: more can be asked for; approving it needs a reason, and the school says the numbers
    final huge = hexOf(newId());
    expect(await send(tom, 'advances', 'request', AdvancesRequest(id: b(huge), amount: n(99999999), months: n(3), reason: 'A lot')), isNull, reason: 'asking above the limit is allowed');
    await everyoneSees(() => hannah.count('advances') == 1, 'finance sees the request');
    final over = await send(hannah, 'advances', 'approve', AdvancesApprove(id: b(huge)));
    expect(over?.$1, 'over_limit');
    expect(over?.$2, allOf(contains('KES 80,000'), contains('one month'), contains('Over the limit'), contains('Give a reason')));
    await ok(tom, 'advances', 'withdraw', AdvancesWithdraw(id: b(huge)));
    expect(await send(tom, 'advances', 'request', AdvancesRequest(id: b(adv), amount: n(1000000), months: n(4), reason: 'School fees')), isNull);
    await everyoneSees(() => hannah.count('advances') == 2 && ben.count('advances') == 2, 'finance sees the request');
    expect(tina.count('advances'), 0, reason: 'Tina never receives Tom\'s advance');
    expect((await send(tom, 'advances', 'approve', AdvancesApprove(id: b(adv))))?.$1, 'forbidden');
    expect((await send(ben, 'advances', 'pay', AdvancesPay(id: b(adv), expense: b(hexOf(newId())), method: n(1))))?.$1, 'wrong_state', reason: 'not approved yet');
    expect(await send(hannah, 'advances', 'approve', AdvancesApprove(id: b(adv))), isNull);
    expect(await send(ben, 'advances', 'pay', AdvancesPay(id: b(adv), expense: b(hexOf(newId())), method: n(1), reference: 'MP-1')), isNull);
    await everyoneSees(() => tom.sync.db.value('SELECT status FROM advances') == 2, 'Tom sees it paid out');
    expect(tom.sync.db.value('SELECT "left" FROM advances'), 1000000, reason: 'all of it is still to be recovered');

    // ---- the run: made, a charge refused and then taken, approved by someone else, paid ----
    final run = hexOf(newId());
    expect(await send(ben, 'runs', 'create', RunsCreate(id: b(run), month: n(month))), isNull);
    await everyoneSees(() => ben.count('payslips', 'run = ?', [b(run)]) == 2, 'the run has two payslips');
    final slip = ben.sync.db.first('SELECT * FROM payslips WHERE run = ? AND user = ?', [b(run), b(id('tom'))])!;
    expect(slip['deductions'], 200000 + 250000, reason: 'a quarter of the advance is taken');
    expect(slip['net'], 8000000 + 1500000 - 450000);
    expect(tom.count('payslips'), 0, reason: 'nobody sees a payslip before it is paid');
    expect(tina.count('payslips'), 0);
    final big = await send(ben, 'charges', 'add', ChargesAdd(id: b(hexOf(newId())), user: b(id('tina')), run: b(run), kind: n(0), reason: 'Broken projector', amount: n(4000000)));
    expect(big?.$1, 'below_third');
    expect(big?.$2, allOf(contains('less than a third'), contains('KES 33,333')), reason: 'in the school\'s words: the most that can be taken');
    expect(await send(ben, 'charges', 'add', ChargesAdd(id: b(hexOf(newId())), user: b(id('tina')), run: b(run), kind: n(0), reason: 'Broken projector', amount: n(300000))), isNull);
    await everyoneSees(() => ben.sync.db.value('SELECT net FROM payslips WHERE run = ? AND user = ?', [b(run), b(id('tina'))]) == 4700000, 'the payslip follows');
    expect(ben.sync.db.value('SELECT total FROM runs WHERE id = ?', [b(run)]), 9050000 + 4700000);
    expect((await send(ben, 'runs', 'approve', RunsApprove(id: b(run))))?.$1, 'forbidden', reason: 'the bursar does not approve');
    expect(await send(hannah, 'runs', 'approve', RunsApprove(id: b(run))), isNull);
    expect((await send(ben, 'charges', 'add', ChargesAdd(id: b(hexOf(newId())), user: b(id('tina')), run: b(run), kind: n(1), reason: 'Late', amount: n(100))))?.$1, 'run_closed', reason: 'after approval a payslip cannot change');
    expect(tom.count('payslips'), 0, reason: 'approved is not paid: still nothing');
    expect(await send(ben, 'runs', 'pay', RunsPay(id: b(run), method: n(2), reference: 'BANK-1')), isNull);

    // ---- each person receives their own payslip, and only that ----
    await everyoneSees(() => tom.count('payslips') == 1 && tina.count('payslips') == 1, 'both are paid');
    expect(tom.sync.db.value('SELECT net FROM payslips'), 9050000);
    expect(tina.sync.db.value('SELECT net FROM payslips'), 4700000);
    expect(tom.count('payslips', 'user = ?', [b(id('tina'))]), 0);
    expect(tina.count('payslips', 'user = ?', [b(id('tom'))]), 0);
    expect(hannah.count('payslips', 'user = ?', [b(id('tom'))]), 1, reason: 'the head teacher, who approves, sees them');
    final lines = payslipLines(tom.sync.db.value('SELECT lines FROM payslips'));
    expect(lines.map((l) => (l.kind, l.name)), containsAll([(0, 'House allowance'), (1, 'NSSF')]));
    expect(lines.where((l) => l.kind == 3).single.amount, 250000, reason: 'the advance taken back shows as its own line');
    expect(tom.sync.db.value('SELECT "left" FROM advances'), 750000, reason: 'and what is left follows the paid run');

    // Home says what they were paid
    final tomsAccess = Access.compute(tom.sync.db, id('tom'), cat, tom.sync.ready);
    final home = computeToday(tom.sync.db, tomsAccess, cash: (c) => 'KES ${(((c ?? 0) / 100).round()).toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}.00');
    final said1 = home.updates.where((u) => u.go == Go.payslip).toList();
    expect(said1.length, 1);
    expect(said1.single.title, matches(RegExp(r'^Your [A-Z][a-z]+ pay of KES 90,500 was paid$')));
    final tinasAccess = Access.compute(tina.sync.db, id('tina'), cat, tina.sync.ready);
    final tinaHome = computeToday(tina.sync.db, tinasAccess, cash: (c) => 'KES ${(c ?? 0) ~/ 100}.00');
    expect(tinaHome.updates.where((u) => u.go == Go.payslip).single.title, contains('KES 47000'), reason: 'her own amount, not Tom\'s');
    final bensAccess = Access.compute(ben.sync.db, id('ben'), cat, ben.sync.ready);
    expect(computeToday(ben.sync.db, bensAccess).updates.where((u) => u.go == Go.payslip), isEmpty, reason: 'the bursar was not paid, so has nothing to be told');

    // a fresh device for Tina downloads the same: only her own
    final fresh = await Device.make(sid, await signIn((owner.sync.db.value('SELECT phone FROM users WHERE id = ?', [b(id('tina'))]) as String), 'Tina Teacher'));
    fresh.sync.connect();
    await fresh.live();
    expect(fresh.count('payslips'), 1);
    expect(fresh.count('payslips', 'user = ?', [b(id('tina'))]), 1);
    expect(fresh.count('pay'), 1);
    expect(fresh.count('advances'), 0);
    expect(fresh.count('charges'), 0, reason: 'a charge is the school\'s record; it is on the payslip line');
  }, timeout: const Timeout(Duration(minutes: 4)));
}

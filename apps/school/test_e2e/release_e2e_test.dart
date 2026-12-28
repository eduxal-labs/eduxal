// The new office screens' actions, sent by the app's own sync code (lib/sync/school.dart, the same `sync.act` the screens call) to a real
// school engine on localhost. One person per role, as in a school: an expense posted and reversed; a purchase from request to delivery
// with stock going up; a salary run; a book lent and returned; a student placed in a cube; a clinic visit that gives medicine; a damage
// charge that the guardian sees as one invoice; and a Test school that is generated and cleared without touching what real people made.
// Not part of `flutter test`: see test_e2e/README.md (engine on localhost:8790).
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/release_e2e_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/access.dart' show Holder, Scope;
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show adminPhone, base, call, randomPhone, signIn, until, Device;

const day = 86400000;
final today = DateTime.now().millisecondsSinceEpoch ~/ day * day;
late String school, grade, term, blue, amina, brian;
late Map admin;
late Device owner;
final phones = <String, String>{};
final ids = <String, String>{};
final dev = <String, Device>{};

List<int> b(String hex) => bytesOf(hex);
String id() => hexOf(newId());
Int64 n(int v) => Int64(v);

Future<String?> send(Device d, String table, String action, GeneratedMessage args) async {
  d.sync.act(table, action, args, what: '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async {
  final code = await send(d, table, action, args);
  expect(code, isNull, reason: '$table.$action should apply');
}

Future<void> no(Device d, String table, String action, GeneratedMessage args, String code) async => expect(await send(d, table, action, args), code, reason: '$table.$action should be refused');

/// Waits until a query on this device gives a row (what the engine sent back has arrived).
Future<void> sees(Device d, String sql, [List<Object?> args = const [], String what = 'a row']) => until(() => d.sync.db.count(sql, args) > 0, what: what, seconds: 20);
Object? one(Device d, String sql, [List<Object?> args = const []]) => d.sync.db.value(sql, args);

String roleId(String name) => hexOf(owner.sync.db.value('SELECT id FROM roles WHERE name = ?', [name]));
String categoryId(String name) => hexOf(owner.sync.db.value('SELECT id FROM categories WHERE name = ?', [name]));

Future<Device> join(String person, String name) async {
  final signed = await signIn(phones[person]!, name);
  final d = await Device.make(school, signed);
  d.sync.connect();
  await d.live();
  final me = b(ids[person]!);
  if (d.count('memberships', 'status = 0 AND user = ?', [me]) > 0) {
    d.sync.act('memberships', 'accept', MembershipsAccept(), what: 'Joined');
    await until(() => d.count('memberships', 'status = 1 AND user = ?', [me]) > 0, what: '$person joined', seconds: 20);
    await until(() => d.sync.link == Link.live && !d.sync.downloading, what: '$person ready');
    await d.settled();
  }
  return d;
}

/// A school, its owner's device, and the curriculum it adopted.
Future<(String, Device, String)> newSchool(String name, {bool test = false}) async {
  final a = admin['access'] as String;
  final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Rel $stamp', 'description': 'test'});
  final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': 'Grade 7'});
  await call('POST', '/system/grades/${g['id']}/subjects', token: a, json: {'name': 'Mathematics'});
  final ownerPhone = randomPhone();
  final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': name, 'slug': 'rel-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
  expect(s, 201, reason: '$sch');
  final sid = sch['id'] as String;
  await call('PUT', '/system/schools/$sid/curriculums/${cur['id']}', token: a);
  final signed = await signIn(ownerPhone, 'Olive Owner');
  final d = await Device.make(sid, signed);
  d.sync.connect();
  await d.live();
  await call('POST', '/schools/$sid/refresh', token: signed['access'] as String);
  if (test) {
    final (ts, tb) = await call('POST', '/system/schools/$sid/test', token: a, json: {'confirm': name});
    expect(ts, 200, reason: '$tb');
  }
  return (sid, d, g['id'] as String);
}

void main() {
  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    admin = await signIn(adminPhone, 'Admin Person');
    final made = await newSchool('Release School');
    school = made.$1;
    owner = made.$2;
    grade = made.$3;
    term = id();
    blue = id();
    await ok(owner, 'terms', 'create', TermsCreate(id: b(term), year: n(DateTime.now().year), number: n(1), name: 'Term 1', starts: n(today - 30 * day), ends: n(today + 60 * day)));
    await ok(owner, 'streams', 'create', StreamsCreate(id: b(blue), grade: b(grade), name: 'Blue', year: n(DateTime.now().year)));
    // one person for each role the screens are for
    const people = {
      'ben': ('Bursar', 'Bursar'),
      'hank': ('Head teacher', 'Head teacher'),
      'sam': ('Storekeeper', 'Storekeeper'),
      'nina': ('Nurse', 'Nurse'),
      'lina': ('Librarian', 'Librarian'),
      'bo': ('Boarding master', 'Boarding master'),
      'dee': ('Deputy', 'Deputy Principal'),
    };
    for (final e in people.entries) {
      phones[e.key] = randomPhone();
      await ok(owner, 'staff', 'add', StaffAdd(phone: phones[e.key], name: e.key, title: e.value.$1, teacher: false));
    }
    amina = id();
    brian = id();
    await ok(owner, 'students', 'admit', StudentsAdmit(id: b(amina), name: 'Amina Ali', number: n(0), gender: n(1), stream: b(blue)));
    await ok(owner, 'students', 'admit', StudentsAdmit(id: b(brian), name: 'Brian Bett', number: n(0), gender: n(0), stream: b(blue)));
    phones['pat'] = randomPhone();
    await ok(owner, 'guardians', 'link', GuardiansLink(student: b(amina), phone: phones['pat'], name: 'Pat Parent', kind: n(0), primary: true, fees: true, pickup: true));
    for (final p in phones.keys) {
      final u = owner.sync.db.value('SELECT id FROM users WHERE phone = ?', [phones[p]]);
      expect(u, isNotNull, reason: '$p is a user');
      ids[p] = hexOf(u);
    }
    for (final e in people.entries) {
      await ok(owner, 'relations', 'assign', RelationsAssign(role: b(roleId(e.value.$2)), scope: n(Scope.school), kind: n(Holder.user), holder: b(ids[e.key]!)));
    }
    for (final p in phones.keys) {
      dev[p] = await join(p, p);
    }
    await ok(owner, 'keeping', 'boarding', KeepingBoarding(on: true));
  });

  tearDownAll(() async {
    for (final d in dev.values) {
      await d.sync.close();
    }
    await owner.sync.close();
  });

  test('post and reverse an expense', () async {
    final ben = dev['ben']!, e = id(), r = id();
    await ok(ben, 'expenses', 'post', ExpensesPost(id: b(e), category: b(categoryId('Food')), day: n(today - day), amount: n(150000), payee: 'Mama Mboga', method: n(0)));
    await sees(owner, 'SELECT count(*) FROM expenses WHERE id = ?', [b(e)], 'the expense reaches the owner');
    await no(ben, 'expenses', 'reverse', ExpensesReverse(id: b(id()), expense: b(e), reason: '  '), 'reason_required');
    await ok(ben, 'expenses', 'reverse', ExpensesReverse(id: b(r), expense: b(e), reason: 'Posted twice by mistake'));
    await sees(owner, 'SELECT count(*) FROM expenses WHERE id = ?', [b(r)], 'the reversal');
    expect(one(owner, 'SELECT reverses FROM expenses WHERE id = ?', [b(r)]), isNotNull);
    await no(ben, 'expenses', 'reverse', ExpensesReverse(id: b(id()), expense: b(e), reason: 'again'), 'already_reversed');
    expect(owner.count('expenses', 'amount = 150000'), 2, reason: 'the first row stays; the reversal is a row of its own');
    await until(() => owner.count('tallies') > 0, what: 'the totals are written');
  });

  test('a purchase from request to delivery, and the stock goes up', () async {
    final kitchen = id(), rice = id(), pur = id(), need = id(), sam = dev['sam']!, hank = dev['hank']!, ben = dev['ben']!;
    await ok(owner, 'stores', 'add', StoresAdd(id: b(kitchen), name: 'Kitchen store', kind: n(1)));
    await ok(owner, 'stock', 'add', StockAdd(id: b(rice), store: b(kitchen), name: 'Rice', unit: 'kg', low: n(5)));
    await ok(owner, 'movements', 'receive', MovementsReceive(id: b(id()), item: b(rice), qty: n(10), cost: n(100000)));
    await sees(sam, 'SELECT count(*) FROM stock WHERE id = ?', [b(rice)], 'the storekeeper sees the stock');
    await ok(sam, 'purchases', 'create', PurchasesCreate(id: b(pur), title: 'Rice for term 1', payee: 'Wholesaler'));
    await ok(sam, 'needs', 'add', NeedsAdd(id: b(need), purchase: b(pur), name: 'Rice', quantity: n(20000), unit: 'kg', price: n(15000), position: n(1), kind: n(2)));
    await ok(sam, 'needs', 'link', NeedsLink(need: b(need), stock: b(rice)));
    await ok(sam, 'purchases', 'submit', PurchasesSubmit(id: b(pur)));
    await no(sam, 'purchases', 'approve', PurchasesApprove(id: b(pur)), 'forbidden');
    await ok(hank, 'purchases', 'approve', PurchasesApprove(id: b(pur)));
    await ok(ben, 'purchases', 'release', PurchasesRelease(id: b(pur), expense: b(id()), method: n(0)));
    await ok(sam, 'deliveries', 'receive', DeliveriesReceive(id: b(id()), need: b(need), quantity: n(12000), price: n(16000), day: n(today)));
    await sees(owner, 'SELECT count(*) FROM stock WHERE id = ? AND balance = 22', [b(rice)], 'the stock goes from 10 to 22');
    expect(owner.count('movements', 'refkind = 2 AND item = ?', [b(rice)]), 1, reason: 'one movement that points at the delivery');
    expect(one(owner, 'SELECT status FROM purchases WHERE id = ?', [b(pur)]), anyOf(5, 6), reason: 'part received');
    await ok(sam, 'deliveries', 'receive', DeliveriesReceive(id: b(id()), need: b(need), quantity: n(8000), day: n(today)));
    await sees(owner, 'SELECT count(*) FROM stock WHERE id = ? AND balance = 30', [b(rice)], 'the rest arrives');
    await ok(ben, 'purchases', 'close', PurchasesClose(id: b(pur), note: 'All of it arrived'));
    await sees(owner, 'SELECT count(*) FROM purchases WHERE id = ? AND status = 7', [b(pur)], 'closed');
  });

  test('a salary run: pay set, run made, approved by someone else, paid', () async {
    final ben = dev['ben']!, hank = dev['hank']!, run = id(), now = DateTime.now(), month = now.year * 100 + now.month;
    await ok(ben, 'pay', 'set', PaySet(user: b(ids['nina']!), basic: n(5000000)));
    await ok(ben, 'pay', 'set', PaySet(user: b(ids['sam']!), basic: n(3000000)));
    await ok(ben, 'runs', 'create', RunsCreate(id: b(run), month: n(month)));
    await sees(ben, 'SELECT count(*) FROM payslips WHERE run = ?', [b(run)], 'payslips');
    expect(ben.count('payslips', 'run = ?', [b(run)]), greaterThanOrEqualTo(2));
    await no(ben, 'runs', 'approve', RunsApprove(id: b(run)), 'forbidden');
    await ok(hank, 'runs', 'approve', RunsApprove(id: b(run)));
    await no(hank, 'runs', 'pay', RunsPay(id: b(run), method: n(2)), 'forbidden');
    await ok(ben, 'runs', 'pay', RunsPay(id: b(run), method: n(2), reference: 'BANK-1'));
    await sees(owner, 'SELECT count(*) FROM runs WHERE id = ? AND status = 2', [b(run)], 'paid');
    expect(owner.count('expenses', 'salary = ?', [b(run)]), greaterThan(0), reason: 'paying the run posts the salary expense');
    await sees(dev['nina']!, 'SELECT count(*) FROM payslips WHERE user = ?', [b(ids['nina']!)], 'a staff member sees their own payslip');
    expect(dev['nina']!.count('payslips'), 1, reason: 'and only their own');
  });

  test('lend a book and take it back', () async {
    final lina = dev['lina']!, book = id(), copy = id(), loan = id();
    await ok(lina, 'books', 'add', BooksAdd(id: b(book), title: 'Atlas of Africa', author: 'A. Writer'));
    await ok(lina, 'copies', 'add', CopiesAdd(id: b(copy), book: b(book), code: 'AT-1'));
    await ok(lina, 'loans', 'lend', LoansLend(id: b(loan), copy: b(copy), kind: n(0), borrower: b(amina)));
    expect(one(lina, 'SELECT status FROM copies WHERE id = ?', [b(copy)]), 1);
    await no(lina, 'loans', 'lend', LoansLend(id: b(id()), copy: b(copy), kind: n(0), borrower: b(brian)), 'copy_out');
    await ok(lina, 'loans', 'return', LoansReturn(id: b(loan)));
    expect(one(lina, 'SELECT status FROM copies WHERE id = ?', [b(copy)]), 0);
    expect(one(lina, 'SELECT returned FROM loans WHERE id = ?', [b(loan)]), isNotNull);
  });

  test('place a student in a cube', () async {
    final bo = dev['bo']!, house = id(), cube = id(), bed = id();
    await ok(bo, 'houses', 'add', HousesAdd(id: b(house), name: 'Kilimanjaro', gender: n(0)));
    await ok(bo, 'cubes', 'add', CubesAdd(id: b(cube), house: b(house), name: 'Cube 1', capacity: n(1)));
    await ok(bo, 'beds', 'place', BedsPlace(id: b(bed), student: b(amina), cube: b(cube), term: b(term)));
    expect(bo.count('beds', 'student = ? AND cube = ?', [b(amina), b(cube)]), 1);
    expect(await send(bo, 'beds', 'place', BedsPlace(id: b(id()), student: b(brian), cube: b(cube), term: b(term))), isNotNull, reason: 'a boy cannot take a bed in a girls\' house or a full cube');
  });

  test('a clinic visit that gives medicine', () async {
    final nina = dev['nina']!, disp = id(), panadol = id(), visit = id(), dose = id();
    await ok(owner, 'stores', 'add', StoresAdd(id: b(disp), name: 'Dispensary', kind: n(4)));
    await ok(owner, 'stock', 'add', StockAdd(id: b(panadol), store: b(disp), name: 'Panadol', unit: 'tab', low: n(2)));
    await ok(owner, 'movements', 'receive', MovementsReceive(id: b(id()), item: b(panadol), qty: n(10), cost: n(1000), code: 'P1', expiry: n(today + 90 * day)));
    await ok(nina, 'visits', 'log', VisitsLog(id: b(visit), student: b(amina), complaint: 'Headache', outcome: n(0), time: n(DateTime.now().millisecondsSinceEpoch)));
    await ok(nina, 'doses', 'give', DosesGive(id: b(dose), visit: b(visit), item: b(panadol), name: 'Panadol', qty: n(2), dose: '1 tablet'));
    await sees(owner, 'SELECT count(*) FROM stock WHERE id = ? AND balance = 8', [b(panadol)], 'the dispensary stock goes down by two');
    expect(owner.count('doses', 'visit = ?', [b(visit)]), 1);
    await no(dev['ben']!, 'doses', 'give', DosesGive(id: b(id()), visit: b(visit), item: b(panadol), name: 'Panadol', qty: n(1)), 'forbidden');
  });

  test('a damage charge, approved by someone else, is one invoice for the guardian', () async {
    final dee = dev['dee']!, ben = dev['ben']!, pat = dev['pat']!, charge = id();
    await ok(dee, 'damages', 'report', DamagesReport(id: b(charge), kind: n(4), label: 'Window pane', what: 'Broken in a fight', cost: n(12000), loss: n(0), students: [b(amina), b(brian)], amounts: [n(6000), n(6000)]));
    expect(pat.count('damages'), 0, reason: 'a guardian sees nothing before approval');
    await no(dee, 'damages', 'approve', DamagesApprove(id: b(charge)), 'forbidden');
    await ok(ben, 'damages', 'approve', DamagesApprove(id: b(charge)));
    await sees(pat, 'SELECT count(*) FROM invoices WHERE student = ?', [b(amina)], 'the guardian gets the invoice');
    expect(pat.count('invoices'), 1, reason: 'one invoice');
    expect(one(pat, 'SELECT total FROM invoices WHERE student = ?', [b(amina)]), 6000, reason: 'for their child\'s share only');
    expect(pat.count('shares', 'student != ?', [b(amina)]), 0, reason: 'no one else\'s share');
    await ok(owner, 'incidents', 'report', IncidentsReport(event: newId(), kind: n(1), description: 'A fight', ids: [newId(), newId()], students: [b(amina), b(brian)]));
  });

  Future<void> generate(String sid, String token) async {
    final plan = {'grades': [grade], 'teachers': 2, 'perClass': 4, 'guardians': 1, 'streams': 1, 'subjects': 1, 'terms': 1, 'days': 2, 'assessments': 1, 'fees': 2, 'paid': 50, 'records': false};
    expect((await call('POST', '/schools/$sid/test/generate/start', token: token, json: plan)).$1, 200);
    for (var i = 0; i < 60; i++) {
      final (s, st) = await call('POST', '/schools/$sid/test/generate/step', token: token);
      expect(s, 200, reason: '$st');
      if (st['status'] == 1) return;
    }
    fail('generation did not finish');
  }

  test('a Test school: generated people work with the new modules, and clearing leaves real records alone', () async {
    final (sid, o, g) = await newSchool('Test Rel School', test: true);
    grade = g;
    final token = (await signIn((o.sync.db.first('SELECT phone FROM users WHERE id = (SELECT user FROM memberships WHERE owner = 1)'))!['phone'] as String, 'Olive Owner'))['access'] as String;
    await generate(sid, token);
    await until(() => o.count('students') >= 4, what: 'generated students arrive', seconds: 30);
    final generated = [for (final r in o.sync.db.select('SELECT id, gender FROM students')) r];
    final real = id();
    await ok(o, 'students', 'admit', StudentsAdmit(id: b(real), name: 'Real Student', number: n(0), gender: n(1)));
    // real records of every new kind: finance, stock, health, discipline, library, boarding
    final store = id(), item = id(), expense = id(), visit = id(), book = id(), copy = id(), loan = id(), house = id(), cube = id(), bed = id(), disp = id(), med = id();
    await ok(o, 'expenses', 'post', ExpensesPost(id: b(expense), category: b(hexOf(o.sync.db.value('SELECT id FROM categories WHERE name = ?', ['Food']))), day: n(today - day), amount: n(70000), payee: 'Real Payee', method: n(0)));
    await ok(o, 'stores', 'add', StoresAdd(id: b(store), name: 'Real store', kind: n(0)));
    await ok(o, 'stock', 'add', StockAdd(id: b(item), store: b(store), name: 'Chalk', unit: 'box', low: n(1)));
    await ok(o, 'movements', 'receive', MovementsReceive(id: b(id()), item: b(item), qty: n(5), cost: n(5000)));
    await ok(o, 'stores', 'add', StoresAdd(id: b(disp), name: 'Dispensary', kind: n(4)));
    await ok(o, 'stock', 'add', StockAdd(id: b(med), store: b(disp), name: 'Panadol', unit: 'tab', low: n(1)));
    await ok(o, 'movements', 'receive', MovementsReceive(id: b(id()), item: b(med), qty: n(10), cost: n(1000)));
    await ok(o, 'visits', 'log', VisitsLog(id: b(visit), student: b(real), complaint: 'Cough', outcome: n(0), time: n(DateTime.now().millisecondsSinceEpoch)));
    await ok(o, 'incidents', 'report', IncidentsReport(event: newId(), kind: n(1), description: 'Real incident', ids: [newId()], students: [b(real)]));
    await ok(o, 'books', 'add', BooksAdd(id: b(book), title: 'Real book'));
    await ok(o, 'copies', 'add', CopiesAdd(id: b(copy), book: b(book), code: 'R-1'));
    await ok(o, 'keeping', 'boarding', KeepingBoarding(on: true));
    await ok(o, 'houses', 'add', HousesAdd(id: b(house), name: 'Real house', gender: n(0)));
    await ok(o, 'cubes', 'add', CubesAdd(id: b(cube), house: b(house), name: 'C1', capacity: n(3)));
    final t = hexOf(o.sync.db.value('SELECT id FROM terms ORDER BY starts LIMIT 1'));
    await ok(o, 'beds', 'place', BedsPlace(id: b(bed), student: b(real), cube: b(cube), term: b(t)));
    // generated people work in the new modules: lend to one, give medicine on a visit for one, charge one
    final girl = generated.firstWhere((s) => s['gender'] == 1, orElse: () => generated.first);
    await ok(o, 'loans', 'lend', LoansLend(id: b(loan), copy: b(copy), kind: n(0), borrower: girl['id'] as List<int>));
    final gv = id();
    await ok(o, 'visits', 'log', VisitsLog(id: b(gv), student: girl['id'] as List<int>, complaint: 'Fever', outcome: n(0), time: n(DateTime.now().millisecondsSinceEpoch)));
    await ok(o, 'doses', 'give', DosesGive(id: b(id()), visit: b(gv), item: b(med), name: 'Panadol', qty: n(1)));
    // clearing is refused while a real record depends on a generated person, and says what
    final (cs, cb) = await call('POST', '/schools/$sid/test/generate/clear', token: token);
    expect(cs, 409, reason: '$cb');
    expect(cb['error'], 'real_data_depends');
    expect('${cb['message']}', contains('loans'));
    expect(o.count('loans', 'id = ?', [b(loan)]), 1, reason: 'the loan is still there');
    expect(o.count('students') >= 5, isTrue, reason: 'nothing was removed');
    await o.sync.close();
  });

  test('clearing a Test school leaves finance, stock, health and discipline rows real people made', () async {
    final (sid, o, g) = await newSchool('Test Clear School', test: true);
    grade = g;
    final token = (await signIn((o.sync.db.first('SELECT phone FROM users WHERE id = (SELECT user FROM memberships WHERE owner = 1)'))!['phone'] as String, 'Olive Owner'))['access'] as String;
    await generate(sid, token);
    await until(() => o.count('students') >= 4, what: 'generated students arrive', seconds: 30);
    final real = id(), expense = id(), store = id(), item = id(), visit = id(), event = newId(), disp = id(), med = id(), dose = id();
    await ok(o, 'students', 'admit', StudentsAdmit(id: b(real), name: 'Real Student', number: n(0), gender: n(1)));
    await ok(o, 'expenses', 'post', ExpensesPost(id: b(expense), category: b(hexOf(o.sync.db.value('SELECT id FROM categories WHERE name = ?', ['Food']))), day: n(today - day), amount: n(70000), payee: 'Real Payee', method: n(0)));
    await ok(o, 'stores', 'add', StoresAdd(id: b(store), name: 'Real store', kind: n(0)));
    await ok(o, 'stock', 'add', StockAdd(id: b(item), store: b(store), name: 'Chalk', unit: 'box', low: n(1)));
    await ok(o, 'movements', 'receive', MovementsReceive(id: b(id()), item: b(item), qty: n(5), cost: n(5000)));
    await ok(o, 'stores', 'add', StoresAdd(id: b(disp), name: 'Dispensary', kind: n(4)));
    await ok(o, 'stock', 'add', StockAdd(id: b(med), store: b(disp), name: 'Panadol', unit: 'tab', low: n(1)));
    await ok(o, 'movements', 'receive', MovementsReceive(id: b(id()), item: b(med), qty: n(10), cost: n(1000)));
    await ok(o, 'visits', 'log', VisitsLog(id: b(visit), student: b(real), complaint: 'Cough', outcome: n(0), time: n(DateTime.now().millisecondsSinceEpoch)));
    await ok(o, 'doses', 'give', DosesGive(id: b(dose), visit: b(visit), item: b(med), name: 'Panadol', qty: n(2)));
    await ok(o, 'incidents', 'report', IncidentsReport(event: event, kind: n(1), description: 'Real incident', ids: [newId()], students: [b(real)]));
    await ok(o, 'payments', 'cash', PaymentsCash(id: newId(), student: b(real), amount: n(100), paid: n(DateTime.now().millisecondsSinceEpoch)));
    await o.settled();
    final before = {for (final t in ['expenses', 'stock', 'movements', 'visits', 'doses', 'incidents', 'cases', 'stores', 'payments']) t: o.count(t, t == 'payments' ? 'student = ?' : '1', t == 'payments' ? [b(real)] : const [])};
    var cleared = false;
    for (var i = 0; i < 80 && !cleared; i++) {
      final (cs, cb) = await call('POST', '/schools/$sid/test/generate/clear', token: token);
      expect(cs, 200, reason: '$cb');
      cleared = cb['cleared'] == true;
    }
    expect(cleared, isTrue);
    await until(() => o.count('students') == 1, what: 'the generated students go', seconds: 30);
    expect(o.count('expenses', 'id = ?', [b(expense)]), 1, reason: 'the real expense stays');
    expect(one(o, 'SELECT balance FROM stock WHERE id = ?', [b(item)]), 5, reason: 'real stock stays, with its balance');
    expect(one(o, 'SELECT balance FROM stock WHERE id = ?', [b(med)]), 8, reason: 'and the dispensary after a dose');
    expect(o.count('visits', 'id = ?', [b(visit)]), 1);
    expect(o.count('doses', 'id = ?', [b(dose)]), 1);
    expect(o.count('incidents', 'student = ?', [b(real)]), 1);
    expect(o.count('cases', 'id = ?', [event]), 1, reason: 'the real case stays');
    for (final t in ['expenses', 'stock', 'movements', 'visits', 'doses', 'incidents', 'cases', 'stores']) {
      expect(o.count(t), greaterThanOrEqualTo(before[t]! - 0), reason: '$t lost nothing real (had ${before[t]})');
    }
    expect(o.count('payments', 'student = ?', [b(real)]), 1, reason: 'the real payment stays');
    final (_, gen) = await call('GET', '/schools/$sid/test/generate', token: token);
    expect(gen['rows'] ?? 0, 0, reason: 'nothing generated is left');
    await o.sync.close();
  });
}

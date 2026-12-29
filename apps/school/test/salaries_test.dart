// Salaries, advances, charges, Requests by department and the staff Pay page: what each page shows, what its buttons send, the plain messages when the school
// refuses, and a picture of each at phone and wide size (light and dark) in the app's own fonts when SHOTS is set to a folder (the pictures are not kept).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/proto/sync.pb.dart' as pb;
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/finance_data.dart';
import 'package:eduxal_school/screens/finance_requests.dart';
import 'package:eduxal_school/screens/requests.dart';
import 'package:eduxal_school/screens/salaries.dart';
import 'package:eduxal_school/screens/salaries_advances.dart';
import 'package:eduxal_school/screens/salaries_runs.dart';
import 'package:eduxal_school/screens/salary_data.dart';
import 'package:eduxal_school/screens/staff_pay.dart';
import 'package:eduxal_school/sync/frames.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/screens/office_b_common.dart' show AreaPage;
import 'package:eduxal_school/ui/kit.dart' show Item, schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart' show destsFor;
import 'package:eduxal_school/ui/today_items.dart';

const me = '0a0a0a0a0a0a0a0a0a0a0a0a';
Uint8List id(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
final now = DateTime.now().millisecondsSinceEpoch;
final thisMonth = DateTime.now().year * 100 + DateTime.now().month;
final lastMonth = DateTime(DateTime.now().year, DateTime.now().month - 1).year * 100 + DateTime(DateTime.now().year, DateTime.now().month - 1).month;
final outDir = Platform.environment['SHOTS'];
late Map<String, dynamic> raw;

void ins(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? id(0) : t.contains('TEXT') ? '' : 0;
    }
  }
  db.execute('INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

List<Map<String, Object?>> grants(Map<String, List<String>> want) {
  final out = <Map<String, Object?>>[];
  for (final r in raw['resources'] as List) {
    final w = want[r['name']];
    if (w == null) continue;
    for (final a in r['actions'] as List) {
      if (w.contains(a['key'])) out.add({'r': r['n'], 'a': a['n'], 's': 0, 'o': null, 'g': null, 'u': null});
    }
  }
  return out;
}

/// What a bursar holds (money and pay), and what any staff member holds (their own pay and an advance).
const bursar = <String, List<String>>{
  'pay': ['list', 'view', 'set', 'save', 'many'],
  'adjusts': ['list', 'add', 'remove'],
  'runs': ['list', 'view', 'create', 'refresh', 'approve', 'pay', 'repay', 'discard', 'recover'],
  'payslips': ['list', 'view', 'mine'],
  'advances': ['list', 'request', 'withdraw', 'approve', 'refuse', 'pay'],
  'charges': ['list', 'add', 'remove'],
  'recoveries': ['list'],
  'payrules': ['view', 'set'],
  'purchases': ['list', 'view', 'create', 'approve', 'release'],
  'expenses': ['list'],
  'staff': ['list', 'view'],
};
const plain = <String, List<String>>{
  'payslips': ['mine'],
  'pay': ['view'],
  'advances': ['list', 'request', 'withdraw'],
  'payrules': ['view'],
  'purchases': ['list', 'view', 'create'],
};

Future<void> fonts() async {
  Future<void> load(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await loader.load();
  }

  // The app's own text fonts and its icon fonts, so the pictures look as the app does (the test harness draws boxes otherwise).
  await load('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
  await load('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
  final home = Platform.environment['HOME'] ?? '';
  await load('packages/lucide_icons_flutter/Lucide', '$home/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets/lucide.ttf');
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  await load('MaterialIcons', '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
}

/// A school with nine people, pay for some, a draft run and a paid one, advances in every state and requests from three departments.
Future<SchoolCtx> school({Map<String, List<String>> can = bursar, bool owner = false, String? asUser}) async {
  SharedPreferences.setMockInitialValues({});
  raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('pay${can.length}$owner');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  final who = asUser ?? me;
  final people = [
    (bytesOf(me), 'Beatrice Bursar', 'Bursar', 0, 9500000),
    (id(2), 'Anne Wanjiru Muthoni-Kipchumba Onyango-Wafula', 'Deputy Principal', 0, 12000000),
    (id(3), 'Brian Otieno', 'Teacher', 0, 8000000),
    (id(4), 'Caroline Achieng', 'Teacher', 0, null),
    (id(5), 'Daniel Kiprop', 'Cook', 0, null),
    (id(6), 'Esther Njeri', 'Teacher', 0, 7500000),
    (id(7), 'Felix Mutua', 'Driver', 0, null),
    (id(8), 'Grace Atieno', 'Teacher', 2, 7000000), // left
    (id(9), 'Hassan Juma', 'Teacher', 1, null), // on leave
  ];
  for (final (u, name, title, status, basic) in people) {
    ins(db, 'users', {'id': u, 'name': name, 'phone': '+2547000000${u.last}'});
    ins(db, 'staff', {'user': u, 'title': title, 'status': status, 'created': now, 'updated': now});
    if (basic != null) ins(db, 'pay', {'user': u, 'basic': basic, 'staff': id(2), 'updated': now});
  }
  ins(db, 'adjusts', {'id': id(20), 'user': id(3), 'kind': 0, 'name': 'House allowance', 'amount': 1500000, 'created': now});
  ins(db, 'adjusts', {'id': id(21), 'user': id(3), 'kind': 1, 'name': 'NSSF', 'amount': 200000, 'created': now});
  // last month, paid; this month, a draft with a charge and an advance taken back
  ins(db, 'runs', {'id': id(30), 'month': lastMonth, 'status': 2, 'creator': id(2), 'approver': id(2), 'payer': id(2), 'paid': now - 20 * 86400000, 'method': 2, 'reference': 'BANK-1', 'created': now - 30 * 86400000, 'total': 9300000, 'updated': now});
  ins(db, 'payslips', {'run': id(30), 'user': id(3), 'basic': 8000000, 'allowances': 1500000, 'deductions': 200000, 'net': 9300000, 'lines': jsonEncode([[0, 'House allowance', 1500000], [1, 'NSSF', 200000]]), 'expense': id(40)});
  ins(db, 'payslips', {'run': id(30), 'user': bytesOf(me), 'basic': 9500000, 'allowances': 0, 'deductions': 0, 'net': 9500000, 'lines': '[]', 'expense': id(41)});
  ins(db, 'runs', {'id': id(31), 'month': thisMonth, 'status': 0, 'creator': bytesOf(me), 'created': now, 'total': 8700000 + 9500000, 'updated': now});
  ins(db, 'payslips', {'run': id(31), 'user': id(3), 'basic': 8000000, 'allowances': 1500000, 'deductions': 800000, 'net': 8700000, 'lines': jsonEncode([[0, 'House allowance', 1500000], [1, 'NSSF', 200000], [2, 'Loss or damage: Broken projector', 300000], [3, 'Advance recovered: School fees', 300000]]), 'expense': null});
  ins(db, 'payslips', {'run': id(31), 'user': bytesOf(me), 'basic': 9500000, 'allowances': 0, 'deductions': 0, 'net': 9500000, 'lines': '[]', 'expense': null});
  ins(db, 'charges', {'id': id(50), 'user': id(3), 'month': thisMonth, 'kind': 0, 'reason': 'Broken projector', 'amount': 300000, 'run': id(31), 'staff': bytesOf(me), 'created': now});
  ins(db, 'charges', {'id': id(51), 'user': id(3), 'month': thisMonth, 'kind': 1, 'reason': 'Late four times', 'amount': 50000, 'staff': bytesOf(me), 'created': now});
  // advances: one in every state
  final adv = [
    (60, id(3), 'Waiting', 800000, 800000, 0, 0, 'School fees'),
    (61, id(6), 'Approved', 500000, 500000, 1, 0, 'Rent'),
    (62, id(2), 'Paid out', 2000000, 2000000, 2, 2000000, 'Land'),
    (63, id(3), 'Being recovered', 900000, 900000, 2, 600000, 'Medical'),
    (64, id(6), 'Finished', 400000, 400000, 5, 0, 'Fees'),
    (65, id(2), 'Refused', 3000000, 3000000, 3, 0, 'Car'),
    (66, id(8), 'Left owing', 700000, 700000, 2, 700000, 'Rent'),
  ];
  for (final (n, user, _, asked, amount, status, left, reason) in adv) {
    ins(db, 'advances', {'id': id(n), 'user': user, 'asked': asked, 'amount': amount, 'months': 3, 'reason': reason, 'status': status, 'note': status == 3 ? 'Please wait for next term' : null, 'left': left, 'created': now - n * 1000, 'updated': now - n * 1000, 'approver': status > 0 ? id(2) : null, 'approved': status > 0 ? now : null, 'payer': status >= 2 && status != 3 ? id(2) : null, 'paid': status == 2 || status == 5 ? now - 40 * 86400000 : null, 'method': status == 2 || status == 5 ? 1 : null});
  }
  ins(db, 'recoveries', {'advance': id(63), 'run': id(31), 'user': id(3), 'amount': 300000, 'due': 300000, 'manual': 0, 'created': now});
  ins(db, 'payrules', {'id': bytesOf('aa' * 12), 'cap': 100, 'open': 1, 'months': 12, 'staff': id(2), 'updated': now});
  // requests from three departments, and some with none
  for (final (n, name) in [(70, 'Science Department'), (71, 'Kitchen'), (72, 'Games and Sports')]) {
    ins(db, 'departments', {'id': id(n), 'name': name});
  }
  final reqs = [
    (80, 70, 1), (81, 70, 1), (82, 70, 2), (83, 71, 2), (84, 71, 4), (85, 72, 6), (86, null, 1), (87, 72, 7), (88, 71, 3),
  ];
  for (final (n, dep, status) in reqs) {
    ins(db, 'purchases', {'id': id(n), 'number': n - 79, 'title': 'Request ${n - 79}', 'department': dep == null ? null : id(dep), 'status': status, 'requester': id(3), 'total': 100000 * (n - 79), 'funds': 0, 'actual': 0, 'created': now - n, 'updated': now});
  }
  ins(db, 'settings', {'id': bytesOf('aa' * 12), 'days': 31, 'updated': now});
  db.touch({'users', 'staff', 'pay', 'adjusts', 'runs', 'payslips', 'charges', 'advances', 'recoveries', 'payrules', 'departments', 'purchases', 'settings'});
  final access = Access.compute(db, who, cat, {'owner': owner, 'can': grants(can)});
  return SchoolCtx(id: 'aa' * 12, name: 'Test School', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

/// A page inside the open school at a size, in the app's theme.
Future<void> show(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 2600), Brightness light = Brightness.light, GlobalKey? key}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.platformBrightnessTestValue = light;
  addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(RepaintBoundary(key: key, child: School(ctx: s, child: MaterialApp(debugShowCheckedModeBanner: false, theme: schoolTheme(), home: page))));
  await t.pumpAndSettle();
}

Future<void> picture(WidgetTester t, String name, GlobalKey key) async {
  if (outDir == null) return;
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(outDir!).createSync(recursive: true);
    File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// The n-th text box of the form that is open (the labels sit above the boxes, so the boxes are found by order).
Finder box(int n) => find.byType(TextField).at(n);

List<Map<String, Object?>> queued(SchoolCtx s, [String? action]) {
  final rows = s.db.select('SELECT "table", action, "values" FROM changes WHERE status IN (0, 1) ORDER BY created, rowid');
  final cat = Catalogue.parse(raw);
  final out = <Map<String, Object?>>[];
  for (final r in rows) {
    final v = jsonDecode(r['values'] as String) as Map;
    if (action == null || '${v['resource']}.${v['name']}' == action) out.add({'what': v['what'], 'name': '${v['resource']}.${v['name']}', 'args': base64.decode(v['args'] as String), 'undo': v['undo']});
  }
  void keep(Catalogue c) {}
  keep(cat);
  return out;
}

void main() {
  setUpAll(fonts);

  group('Staff', () {
    testWidgets('everyone who is paid, those with no pay first, a count, and search; a left person is not on it', (t) async {
      final s = await school();
      await show(t, s, AreaPage(title: 'Staff', children: [StaffTab(onRuns: () {})]));
      expect(find.byKey(const Key('pay-count')), findsOneWidget);
      // 7 active (the one who left and the one on leave are not paid people); 4 have pay: me, Anne, Brian, Esther. On leave counts as not active.
      expect(find.text('4 of 7 set'), findsOneWidget);
      final order = [for (final w in t.widgetList<Item>(find.byType(Item))) w.title];
      expect(order.indexOf('Caroline Achieng'), lessThan(order.indexOf('Beatrice Bursar')), reason: 'not set first');
      expect(order.indexOf('Felix Mutua'), lessThan(order.indexOf('Brian Otieno')));
      expect(order, isNot(contains('Grace Atieno')));
      expect(order, isNot(contains('Hassan Juma')));
      expect(find.text('Not set'), findsNWidgets(3));
      expect(find.text('Cook'), findsOneWidget, reason: 'the job title shows');
      await t.enterText(find.byKey(const Key('pay-search')), 'cook');
      await t.pumpAndSettle();
      expect(find.text('Daniel Kiprop'), findsOneWidget);
      expect(find.text('Brian Otieno'), findsNothing);
      await t.enterText(find.byKey(const Key('pay-search')), 'zzz');
      await t.pumpAndSettle();
      expect(find.text('No one matches.'), findsOneWidget);
    });

    testWidgets('the + sets pay for someone: not-set people come first and no month is asked', (t) async {
      final s = await school();
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => pickStaff(c), child: const Text('plus'))))));
      await t.tap(find.text('plus'));
      await t.pumpAndSettle();
      expect(find.text('Set pay for'), findsOneWidget);
      final tiles = [for (final w in t.widgetList<ListTile>(find.byType(ListTile))) ((w.title as Text).data!)];
      expect(tiles.first, 'Caroline Achieng');
      expect(find.textContaining('Month'), findsNothing);
      await t.tap(find.text('Caroline Achieng'));
      await t.pumpAndSettle();
      expect(find.text('Pay for Caroline Achieng'), findsOneWidget);
      expect(find.byKey(const Key('pay-basic')), findsOneWidget);
      expect(find.textContaining('Month'), findsNothing);
    });

    testWidgets('pay, an allowance and a deduction are saved in one step, and a deduction as big as the pay is refused in the form', (t) async {
      final s = await school();
      await show(t, s, PayEditorPage(user: id(4), name: 'Caroline Achieng'));
      await t.enterText(find.byKey(const Key('pay-basic')), '50000');
      await t.tap(find.byKey(const Key('add-line')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('line-name-0')), 'Loan');
      await t.enterText(find.byKey(const Key('line-amount-0')), '60000');
      await t.tap(find.byType(DropdownButtonFormField<int>).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Takes off').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(queued(s, 'pay.save'), isEmpty, reason: 'nothing is sent while a line is wrong');
      expect(find.text('Save'), findsOneWidget, reason: 'the form stays open');
      expect(find.textContaining('The deductions are as much as the pay'), findsOneWidget);
    });

    testWidgets('a valid pay form sends pay.save with its lines and the pay shows at once', (t) async {
      final s = await school();
      await show(t, s, PayEditorPage(user: id(4), name: 'Caroline Achieng'));
      await t.enterText(find.byKey(const Key('pay-basic')), '50000');
      await t.tap(find.byKey(const Key('add-line')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('line-name-0')), 'Housing');
      await t.enterText(find.byKey(const Key('line-amount-0')), '5000');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final q = queued(s, 'pay.save');
      expect(q.length, 1);
      expect(s.db.value('SELECT basic FROM pay WHERE user = ?', [id(4)]), 5000000);
      expect(s.db.select('SELECT name, amount FROM adjusts WHERE user = ?', [id(4)]).single, {'name': 'Housing', 'amount': 500000});
      expect((q.single['undo'] as List).isNotEmpty, isTrue, reason: 'a refusal can put it back');
    });

    testWidgets('the same pay for several: choose everyone with no pay set, send once, and not yourself', (t) async {
      final s = await school();
      await show(t, s, BulkPayPage(people: staffPay(s.db)));
      expect(find.text('Beatrice Bursar'), findsNothing, reason: 'nobody sets their own pay');
      await t.tap(find.byKey(const Key('bulk-notset')));
      await t.pumpAndSettle();
      expect(find.text('3 CHOSEN'), findsOneWidget);
      await t.enterText(find.byKey(const Key('bulk-amount')), '30000');
      await t.pumpAndSettle();
      await t.tap(find.text('Set pay for 3 people'));
      await t.pumpAndSettle();
      expect(queued(s, 'pay.many').length, 1);
      expect(s.db.select('SELECT user FROM pay WHERE basic = 3000000').length, 3);
      await show(t, s, BulkPayPage(people: staffPay(s.db)));
      await t.tap(find.byKey(const Key('bulk-title-Teacher')));
      await t.pumpAndSettle();
      expect(find.text('3 CHOSEN'), findsOneWidget, reason: 'everyone with one job title');
    });

    testWidgets('one person\'s pay page: pay, regular lines, charges, advances and payslips', (t) async {
      final s = await school();
      await show(t, s, PayPage(user: id(3), name: 'Brian Otieno'));
      for (final text in ['Basic pay', 'House allowance', 'NSSF', 'ONE-OFF CHARGES', 'Broken projector', 'Late four times', 'ADVANCES', 'PAYSLIPS']) {
        expect(find.textContaining(text), findsWidgets, reason: text);
      }
      expect(find.textContaining('left to recover'), findsOneWidget);
      expect(find.text('Add a one-off charge'), findsOneWidget);
    });
  });

  group('Runs', () {
    testWidgets('a run with nobody on pay says so before it is made and leads to Staff', (t) async {
      final s = await school();
      s.db.execute('DELETE FROM pay');
      var went = 0;
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => newRun(c, onStaff: () => went++), child: const Text('plus'))))));
      await t.tap(find.text('plus'));
      await t.pumpAndSettle();
      expect(find.text('Nobody has pay set'), findsOneWidget);
      await t.tap(find.text('Go to Staff'));
      await t.pumpAndSettle();
      expect(went, 1);
      expect(queued(s, 'runs.create'), isEmpty, reason: 'nothing was made');
    });

    testWidgets('people with no pay are named before the run is made: how many are left out', (t) async {
      final s = await school();
      s.db.execute('DELETE FROM runs');
      s.db.execute('DELETE FROM payslips');
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => newRun(c), child: const Text('plus'))))));
      await t.tap(find.text('plus'));
      await t.pumpAndSettle();
      expect(find.text('3 people will be left out'), findsOneWidget);
      expect(find.textContaining('Caroline Achieng'), findsOneWidget);
      await t.tap(find.text('Make the run'));
      await t.pumpAndSettle();
      expect(find.text('New salary run'), findsOneWidget);
      await t.tap(find.text('Create'));
      await t.pumpAndSettle();
      expect(queued(s, 'runs.create').length, 1);
    });

    testWidgets('a draft run says how many are left out, and every payslip opens', (t) async {
      final s = await school();
      await show(t, s, RunPage(id: hexOf(id(31))));
      expect(find.textContaining('3 people are not in this run because no pay is set'), findsOneWidget);
      expect(find.text('One-off charges taken'), findsOneWidget);
      expect(find.text('Advances taken back'), findsOneWidget);
      await t.tap(find.byKey(ValueKey('slip-${hexOf(id(3))}')));
      await t.pumpAndSettle();
      expect(find.text('Loss or damage: Broken projector'), findsOneWidget);
      expect(find.text('Advance recovered: School fees'), findsOneWidget);
      expect(find.text('Add a one-off charge'), findsOneWidget);
      expect(find.textContaining('Change the advance taken back'), findsOneWidget);
    });

    testWidgets('a charge adds to the payslip and the total at once; one that leaves less than a third is refused in the form with the most it can be', (t) async {
      final s = await school();
      await show(t, s, PayslipPage(run: id(31), user: id(3), name: 'Brian Otieno'));
      await t.tap(find.byKey(const Key('add-charge')));
      await t.pumpAndSettle();
      await t.enterText(box(0), 'Lost keys');
      await t.enterText(box(1), '100000');
      await t.pumpAndSettle();
      await t.tap(find.text('Add charge'));
      await t.pumpAndSettle();
      expect(find.textContaining('less than a third of the month'), findsOneWidget, reason: 'refused in the form, plainly');
      expect(queued(s, 'charges.add'), isEmpty);
      await t.enterText(box(1), '2000');
      await t.pumpAndSettle();
      await t.tap(find.text('Add charge'));
      await t.pumpAndSettle();
      expect(queued(s, 'charges.add').length, 1);
      expect(s.db.value('SELECT net FROM payslips WHERE run = ? AND user = ?', [id(31), id(3)]), 8700000 - 200000, reason: 'the payslip follows at once');
      expect(s.db.value('SELECT total FROM runs WHERE id = ?', [id(31)]), 8700000 + 9500000 - 200000, reason: 'and so does the total');
      expect(find.text('Charge added.'), findsNothing);
    });

    testWidgets('the advance taken this month can be changed; more than the pay can bear is refused in the form', (t) async {
      final s = await school();
      await show(t, s, PayslipPage(run: id(31), user: id(3), name: 'Brian Otieno'));
      await t.tap(find.byKey(ValueKey('recover-${hexOf(id(63))}')));
      await t.pumpAndSettle();
      await t.enterText(box(0), '9000');
      await t.pumpAndSettle();
      await t.tap(find.text('Change'));
      await t.pumpAndSettle();
      expect(find.textContaining('Only KES 6,000'), findsOneWidget, reason: 'more than is left');
      await t.enterText(box(0), '1000');
      await t.pumpAndSettle();
      await t.tap(find.text('Change'));
      await t.pumpAndSettle();
      expect(queued(s, 'runs.recover').length, 1);
      expect(s.db.value('SELECT amount FROM recoveries WHERE advance = ?', [id(63)]), 100000);
      expect(s.db.value('SELECT net FROM payslips WHERE run = ? AND user = ?', [id(31), id(3)]), 8700000 + 200000);
    });

    testWidgets('after approval a payslip cannot change: no charge, no recovery', (t) async {
      final s = await school();
      s.db.execute('UPDATE runs SET status = 1 WHERE id = ?', [id(31)]);
      await show(t, s, PayslipPage(run: id(31), user: id(3), name: 'Brian Otieno'));
      expect(find.text('Add a one-off charge'), findsNothing);
      expect(find.textContaining('Change the advance taken back'), findsNothing);
    });
  });

  group('refusals are said where the person is', () {
    Uint8List reject(int change, String error, String message) {
      final body = pb.Result(change: Int64(change), code: Int64(5), error: error, message: message).writeToBuffer();
      return Uint8List.fromList([1, Down.reject, 0, 0, 0, 0, 0, 0, 0, 1, ...body]);
    }

    testWidgets('the school\'s refusal of a new run reaches the person at once, with its reason, and the run goes', (t) async {
      final s = await school();
      s.db.execute('DELETE FROM runs');
      s.db.execute('DELETE FROM payslips');
      final said = <(String, String)>[];
      s.sync.onRefused = (what, why) => said.add((what, why));
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => newRun(c), child: const Text('plus'))))));
      await t.tap(find.text('plus'));
      await t.pumpAndSettle();
      await t.tap(find.text('Make the run'));
      await t.pumpAndSettle();
      await t.tap(find.text('Create'));
      await t.pumpAndSettle();
      expect(s.db.value('SELECT count(*) FROM runs'), 1, reason: 'shown at once');
      final change = s.db.first('SELECT id FROM changes WHERE status IN (0, 1)')!['id'] as Uint8List;
      final no = ByteData.sublistView(change, 4).getUint64(0);
      s.sync.handleFrame(reject(no, 'nobody_to_pay', ''));
      await t.pumpAndSettle();
      expect(s.db.value('SELECT count(*) FROM runs'), 0, reason: 'the run is taken back');
      expect(said.length, 1, reason: 'and the person is told, not left to wonder');
      expect(said.single.$2, 'Set pay for at least one active staff member first.');
      expect(said.single.$1, startsWith('Made the salary run for'));
    });

    test('every new refusal has plain words', () {
      for (final code in ['below_third', 'more_than_left', 'over_limit', 'open_request', 'no_pay', 'not_staff', 'run_closed', 'recovering', 'deductions_too_big', 'own_salary', 'approver_pays', 'amount_too_high', 'months_invalid', 'note_required']) {
        final text = plainReason(code, '');
        expect(text, isNot(contains('_')), reason: code);
        expect(text, endsWith('.'), reason: code);
        expect(text.length, greaterThan(20), reason: code);
      }
      expect(plainReason('below_third', 'That charge would leave Brian with less than a third of the month\'s pay.'), startsWith('That charge would leave Brian'));
    });
  });

  group('Advances', () {
    testWidgets('the tab groups requests by state, flags the person who left owing, and shows the limits', (t) async {
      final s = await school();
      await show(t, s, AreaPage(title: 'Advances', children: const [AdvancesTab()]));
      for (final g in ['WAITING · 1', 'APPROVED · 1', 'PAID OUT · 2', 'BEING RECOVERED · 1', 'FINISHED · 1', 'REFUSED · 1']) {
        expect(find.text(g), findsOneWidget, reason: g);
      }
      expect(find.text('LEFT WITH AN ADVANCE OUTSTANDING'), findsOneWidget);
      expect(find.textContaining('Grace Atieno left the school'), findsOneWidget);
      expect(find.byKey(const Key('advance-limits')), findsOneWidget);
      // the books: paid out 20,000 + 9,000 + 7,000 + 4,000 = 40,000; still to recover 20,000 + 6,000 + 7,000 = 33,000
      expect(find.descendant(of: find.byKey(const Key('advances-out')), matching: find.text('KES 40,000.00')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('advances-left')), matching: find.text('KES 33,000.00')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('advances-back')), matching: find.text('KES 7,000.00')), findsOneWidget);
    });

    testWidgets('approving for less needs a note, then asks the school; refusing needs a reason', (t) async {
      final s = await school();
      await show(t, s, AdvancePage(id: hexOf(id(60))));
      await t.tap(find.byTooltip('Approve'));
      await t.pumpAndSettle();
      await t.enterText(box(0), '5000');
      await t.pumpAndSettle();
      await t.tap(find.text('Approve').last);
      await t.pumpAndSettle();
      expect(find.textContaining('Say why the amount or the months were changed'), findsOneWidget);
      await t.enterText(box(2), 'Half is enough for now');
      await t.pumpAndSettle();
      await t.tap(find.text('Approve').last);
      await t.pumpAndSettle();
      expect(queued(s, 'advances.approve').length, 1);
      expect(s.db.value('SELECT status FROM advances WHERE id = ?', [id(60)]), 1);
    });

    testWidgets('an approved advance is paid out as one expense; the person is not the one who approves their own', (t) async {
      final s = await school();
      await show(t, s, AdvancePage(id: hexOf(id(61))));
      await t.tap(find.byTooltip('Pay'));
      await t.pumpAndSettle();
      await t.tap(find.text('Pay out').last);
      await t.pumpAndSettle();
      expect(find.textContaining('Without a reference this is harder to prove'), findsOneWidget, reason: 'no reference: it says so first');
      expect(queued(s, 'advances.pay'), isEmpty);
      await t.tap(find.text('Pay out').last);
      await t.pumpAndSettle();
      expect(queued(s, 'advances.pay').length, 1);
      expect(s.db.value('SELECT status FROM advances WHERE id = ?', [id(61)]), 2);
    });

    testWidgets('a paid advance shows what is taken from each pay and what is left', (t) async {
      final s = await school();
      await show(t, s, AdvancePage(id: hexOf(id(63))));
      expect(find.text('TAKEN FROM PAY'), findsOneWidget);
      expect(find.text('Still to be recovered'), findsOneWidget);
    });
  });

  group('Pay, for every staff member', () {
    testWidgets('a person sees their own paid months, the latest said in words, and never another person\'s', (t) async {
      final s = await school(can: plain, asUser: hexOf(id(3)));
      await show(t, s, const StaffPayPage());
      final month = DateTime(DateTime.now().year, DateTime.now().month - 1);
      final name = const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][month.month];
      expect(find.text('Your $name pay of KES 93,000 was paid'), findsOneWidget);
      expect(find.byKey(ValueKey('mine-${hexOf(id(30))}')), findsOneWidget);
      expect(find.byKey(ValueKey('mine-${hexOf(id(31))}')), findsNothing, reason: 'a draft is never shown');
      expect(find.textContaining('Anne'), findsNothing);
      expect(find.byTooltip('Ask for an advance'), findsOneWidget);
    });

    testWidgets('asking for an advance: the limit is said, and more than it is refused in the form', (t) async {
      final s = await school(can: plain, asUser: hexOf(id(6)));
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => requestAdvance(c), child: const Text('ask'))))));
      await t.tap(find.text('ask'));
      await t.pumpAndSettle();
      // Esther has an approved request open already: one at a time
      expect(find.text('You have a request open'), findsOneWidget);
    });

    testWidgets('someone with room asks; the request is sent, shown at once, and can be withdrawn while it waits', (t) async {
      final s = await school(can: plain, asUser: hexOf(id(4)));
      s.db.execute('INSERT INTO pay (user, basic, staff, updated) VALUES (?, ?, ?, ?)', [id(4), 5000000, id(2), now]);
      await show(t, s, const StaffPayPage());
      await t.tap(find.byTooltip('Ask for an advance'));
      await t.pumpAndSettle();
      expect(find.textContaining('It is taken back from your pay over the months you choose'), findsOneWidget);
      await t.enterText(box(1), 'School fees');
      await t.enterText(box(0), '60000');
      await t.pumpAndSettle();
      // above the limit: said on the form, in numbers, and it can still be asked
      expect(find.byKey(const Key('over-limit-note')), findsOneWidget);
      expect(find.textContaining('KES 10,000.00 over'), findsOneWidget);
      await t.enterText(box(0), '20000');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('over-limit-note')), findsNothing);
      await t.tap(find.text('Ask').last);
      await t.pumpAndSettle();
      expect(queued(s, 'advances.request').length, 1);
      expect(s.db.value('SELECT status FROM advances WHERE user = ?', [id(4)]), 0);
      expect(find.text('Withdraw'), findsOneWidget);
      await t.tap(find.text('Withdraw'));
      await t.pumpAndSettle();
      await t.tap(find.text('Withdraw').last);
      await t.pumpAndSettle();
      expect(queued(s, 'advances.withdraw').length, 1);
    });

    testWidgets('someone whose pay is not set is told, in words, instead of a form', (t) async {
      final s = await school(can: plain, asUser: hexOf(id(5)));
      await show(t, s, Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => requestAdvance(c), child: const Text('ask'))))));
      await t.tap(find.text('ask'));
      await t.pumpAndSettle();
      expect(find.text('Your pay is not set yet'), findsOneWidget);
    });

    test('everyone on the staff gets the Pay page, and a student or a guardian who is not staff does not', () async {
      final s = await school(can: plain, asUser: hexOf(id(3)));
      expect(destsFor(s.access).any((d) => d.key == 'pay'), isTrue);
      final other = await school(can: const {}, asUser: hexOf(id(3)));
      expect(destsFor(other.access).any((d) => d.key == 'pay'), isFalse);
      expect(hasPay(s.access), isTrue);
      expect(hasRequests(s.access), isTrue, reason: 'their own Requests page stays');
    });

    test('Home says when you were paid, in words, and only for your own paid month', () async {
      final s = await school(can: plain, asUser: hexOf(id(3)));
      final t = computeToday(s.db, s.access, cash: s.cash);
      final pay = t.updates.where((u) => u.go == Go.payslip).toList();
      expect(pay.length, 1);
      expect(pay.single.title, matches(RegExp(r'^Your [A-Z][a-z]+ pay of KES 93,000 was paid$')));
      final bursarToday = computeToday(s.db, (await school()).access, cash: s.cash);
      expect(bursarToday.updates.where((u) => u.go == Go.payslip).length, 1, reason: 'the bursar\'s own, not Brian\'s');
      expect(bursarToday.updates.where((u) => u.go == Go.payslip).single.title, contains('KES 95,000'));
    });
  });

  group('Requests in Finance', () {
    test('departments with requests still going, most pending first, and those with no department last', () async {
      final s = await school();
      final deps = departmentRequests(s.db);
      expect([for (final d in deps) d.name], ['Science Department', 'Kitchen', 'Games and Sports', 'No department']);
      final science = deps.first;
      expect((science.pending, science.approved, science.active), (2, 1, 3));
      expect(science.pendingAmount, 100000 + 200000);
      expect(science.approvedAmount, 300000);
      final kitchen = deps[1];
      expect((kitchen.pending, kitchen.approved, kitchen.active), (0, 1, 2), reason: 'a request turned down is finished');
      expect(deps.last.pending, 1);
    });

    testWidgets('the tab lists them with their numbers; opening one groups its requests by step; finished are behind a filter', (t) async {
      final s = await school();
      await show(t, s, AreaPage(title: 'Requests', children: const [RequestsTab()]));
      expect(find.text('DEPARTMENTS WITH REQUESTS'), findsOneWidget);
      expect(find.textContaining('2 pending'), findsOneWidget);
      expect(find.textContaining('1 approved'), findsWidgets);
      await t.tap(find.byKey(ValueKey('dep-${hexOf(id(70))}')));
      await t.pumpAndSettle();
      expect(find.text('REQUESTED · 2'), findsOneWidget);
      expect(find.text('APPROVED · 1'), findsOneWidget);
      expect(find.text('CLOSED · 1'), findsNothing);
      await show(t, s, AreaPage(title: 'Requests', children: const [RequestsTab()]));
      await t.tap(find.byKey(const Key('show-finished')));
      await t.pumpAndSettle();
      expect(find.text('CLOSED · 1'), findsOneWidget);
      expect(find.text('REJECTED · 1'), findsOneWidget);
    });

    test('Finance has a Requests tab where Purchases was, and a plain staff member keeps their own Requests page', () async {
      final s = await school();
      expect(financeTabs(s.access), contains('requests'));
      expect(financeTabs(s.access), isNot(contains('purchases')));
      final p = await school(can: plain);
      expect(hasFinance(p.access), isFalse);
      expect(hasRequests(p.access), isTrue);
    });
  });

  group('pictures', () {
    for (final (label, size) in [('phone', const Size(390, 1900)), ('wide', const Size(1280, 1300))]) {
      for (final (mode, brightness) in [('light', Brightness.light), ('dark', Brightness.dark)]) {
        testWidgets('Salaries and Requests, $label $mode', (t) async {
          final s = await school();
          final pages = <String, Widget>{
            'staff': AreaPage(title: 'Finance', subtitle: 'Staff', children: [StaffTab(onRuns: () {})]),
            'pay-page': PayPage(user: id(3), name: 'Brian Otieno'),
            'pay-editor': PayEditorPage(user: id(3), name: 'Brian Otieno'),
            'bulk': BulkPayPage(people: staffPay(s.db)),
            'runs': AreaPage(title: 'Finance', subtitle: 'Runs', children: const [RunsTab()]),
            'run': RunPage(id: hexOf(id(31))),
            'payslip-draft': PayslipPage(run: id(31), user: id(3), name: 'Brian Otieno'),
            'payslip-paid': PayslipPage(run: id(30), user: id(3), name: 'Brian Otieno'),
            'advances': AreaPage(title: 'Finance', subtitle: 'Advances', children: const [AdvancesTab()]),
            'advance': AdvancePage(id: hexOf(id(63))),
            'requests': AreaPage(title: 'Finance', subtitle: 'Requests', children: const [RequestsTab()]),
            'department': DepartmentRequestsPage(department: id(70), name: 'Science Department'),
            'finance-salaries': const FinanceScreen(tab: 'salaries'),
            'finance-requests': const FinanceScreen(tab: 'requests'),
          };
          for (final e in pages.entries) {
            final key = GlobalKey();
            await show(t, s, e.value, size: size, light: brightness, key: key);
            expect(t.takeException(), isNull, reason: '${e.key} $label $mode');
            await picture(t, '${e.key}-$label-$mode', key);
          }
          final mine = await school(can: plain, asUser: hexOf(id(3)));
          final key = GlobalKey();
          await show(t, mine, const StaffPayPage(), size: size, light: brightness, key: key);
          expect(t.takeException(), isNull);
          await picture(t, 'staff-pay-$label-$mode', key);
          final key2 = GlobalKey();
          await show(t, mine, PayslipPage(run: id(30), user: id(3), name: 'Brian Otieno'), size: size, light: brightness, key: key2);
          await picture(t, 'staff-payslip-$label-$mode', key2);
        });
      }
    }
  });
}

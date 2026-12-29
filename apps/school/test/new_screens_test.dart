// The office screens added late (Finance, Requests, Records, Health, Discipline, Charges, Test tools, the guardian's view) rendered
// at a phone (390 wide) and a desktop (1280 wide), with long names and large text. Each render fails on overflow, and when
// SHOTS is set to a folder, a PNG of each is written there to look at (the pictures are not kept in the repository).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/screens/care_cases.dart';
import 'package:eduxal_school/screens/care_charges.dart';
import 'package:eduxal_school/screens/children.dart';
import 'package:eduxal_school/screens/file_queue.dart';
import 'package:eduxal_school/screens/expense_page.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/finance_more.dart';
import 'package:eduxal_school/screens/office_b_fees.dart';
import 'package:eduxal_school/screens/office_discipline.dart';
import 'package:eduxal_school/screens/office_health.dart';
import 'package:eduxal_school/screens/purchases.dart';
import 'package:eduxal_school/screens/records_boarding.dart';
import 'package:eduxal_school/screens/records_equipment.dart';
import 'package:eduxal_school/screens/records_kitchen.dart';
import 'package:eduxal_school/screens/records_labs.dart';
import 'package:eduxal_school/screens/records_library.dart';
import 'package:eduxal_school/screens/records_stores.dart';
import 'package:eduxal_school/screens/requests.dart';
import 'package:eduxal_school/screens/salaries.dart';
import 'package:eduxal_school/screens/salaries_runs.dart';
import 'package:eduxal_school/screens/academics.dart' show PublishedTimetables;
import 'package:eduxal_school/screens/admin_tab.dart';
import 'package:eduxal_school/screens/notices_tab.dart';
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/screens/places.dart' show PlaceAt;
import 'package:eduxal_school/screens/fees_edit.dart' show centsOf;
import 'package:eduxal_school/screens/finance_data.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/testing/generated_page.dart';
import 'package:eduxal_school/ui/scope.dart';

late Map<String, dynamic> raw;
const me = '0a0a0a0a0a0a0a0a0a0a0a0a';
Uint8List id(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
const longName = 'Wanjiru-Achieng Muthoni-Kipchumba Onyango-Wafula Junior';
final now = DateTime.now().millisecondsSinceEpoch;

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

/// Grants for a plain staff member: the (resource, action) pairs given, school wide.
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

Future<SchoolCtx> school({bool owner = true, Map<String, List<String>> can = const {}}) async {
  SharedPreferences.setMockInitialValues({});
  raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('shots${owner ? 'o' : 'p'}');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  final access = Access.compute(db, me, cat, {'owner': owner, 'can': grants(can)});
  ins(db, 'users', {'id': bytesOf(me), 'name': longName, 'phone': '+254700000001'});
  ins(db, 'users', {'id': id(2), 'name': 'Odhiambo Barasa the Third of Kisumu', 'phone': '+254700000002'});
  ins(db, 'departments', {'id': id(3), 'name': 'Science and Technology Department with a long name'});
  ins(db, 'categories', {'id': id(4), 'name': 'Laboratory supplies and consumables', 'builtin': 0});
  ins(db, 'categories', {'id': id(5), 'name': 'Other', 'builtin': 1});
  ins(db, 'terms', {'id': id(6), 'year': DateTime.now().year, 'number': 1, 'name': 'Term 1 ${DateTime.now().year}', 'starts': now - 30 * 86400000, 'ends': now + 60 * 86400000, 'created': now});
  ins(db, 'staff', {'user': bytesOf(me), 'title': 'Teacher', 'status': 0, 'created': now, 'updated': now});
  ins(db, 'staff', {'user': id(2), 'title': 'Bursar', 'status': 0, 'created': now, 'updated': now});
  ins(db, 'stock', {'id': id(7), 'store': id(8), 'name': 'Maize flour, 90 kg bags', 'unit': 'bag', 'low': 2, 'balance': 5, 'archived': 0, 'created': now, 'updated': now});
  ins(db, 'books', {'id': id(9), 'title': 'Integrated Science for Secondary Schools, Form Three, Teacher\'s Guide', 'created': now});
  for (var i = 0; i < 8; i++) {
    ins(db, 'purchases', {'id': id(20 + i), 'number': i + 1, 'title': i == 0 ? 'Laboratory chemicals and glassware for the whole of Form Three practicals' : 'Request $i', 'department': id(3), 'status': i, 'requester': bytesOf(me), 'requested': now, 'approver': id(2), 'approved': now, 'releaser': id(2), 'released': now, 'receiver': id(2), 'received': now, 'closer': id(2), 'closed': now, 'total': 1250000 + i, 'funds': 1250000, 'actual': 1200000, 'reason': i == 3 ? 'Too expensive for this term; ask again with a cheaper supplier.' : null, 'created': now - i * 1000, 'updated': now});
  }
  ins(db, 'needs', {'id': id(40), 'purchase': id(20), 'name': 'Maize flour for the school kitchen, 90 kilogram bags', 'quantity': 2500, 'unit': 'bag', 'price': 520000, 'position': 1, 'got': 0, 'kind': 1, 'stock': id(7)});
  ins(db, 'needs', {'id': id(41), 'purchase': id(20), 'name': 'Textbooks', 'quantity': 30000, 'unit': 'copy', 'price': 85000, 'position': 2, 'got': 0, 'kind': 3});
  ins(db, 'needs', {'id': id(42), 'purchase': id(20), 'name': 'Microscope', 'quantity': 1000, 'unit': 'each', 'price': 4500000, 'position': 3, 'got': 0, 'kind': 4});
  ins(db, 'needs', {'id': id(43), 'purchase': id(24), 'name': 'Chalk', 'quantity': 10000, 'unit': 'box', 'price': 12000, 'position': 1, 'got': 3000, 'kind': 0});
  for (var i = 0; i < 4; i++) {
    ins(db, 'expenses', {'id': id(50 + i), 'category': id(4), 'day': now, 'amount': 345050 + i, 'payee': i == 0 ? 'Kisumu Laboratory Equipment and Chemical Suppliers Limited' : 'Payee $i', 'method': i, 'reference': 'QWERTY12345$i', 'photo': i == 1 ? now : null, 'created': now - i});
  }
  ins(db, 'pay', {'user': bytesOf(me), 'basic': 8000000, 'staff': id(2), 'updated': now});
  ins(db, 'pay', {'user': id(2), 'basic': 9500000, 'staff': id(2), 'updated': now});
  ins(db, 'adjusts', {'id': id(60), 'user': bytesOf(me), 'kind': 0, 'name': 'House allowance for the long-serving deputy head', 'amount': 1500000, 'created': now});
  ins(db, 'adjusts', {'id': id(61), 'user': bytesOf(me), 'kind': 1, 'name': 'Staff savings society', 'amount': 200000, 'created': now});
  ins(db, 'runs', {'id': id(62), 'month': DateTime.now().year * 100 + DateTime.now().month, 'status': 2, 'creator': id(2), 'created': now, 'total': 9300000, 'updated': now});
  ins(db, 'payslips', {'run': id(62), 'user': bytesOf(me), 'basic': 8000000, 'allowances': 1500000, 'deductions': 200000, 'net': 9300000});
  ins(db, 'closings', {'id': id(63), 'kind': 1, 'month': 202601, 'closed': now, 'closer': id(2)});
  ins(db, 'structures', {'id': id(64), 'name': 'Boarding fees for Form Four, old structure', 'term': id(6), 'resource': 0, 'status': 1, 'staff': id(2), 'created': now, 'updated': now, 'needs': 1});
  ins(db, 'keeping', {'id': bytesOf('aa' * 12), 'boarding': 0, 'loanmax': 3, 'loandays': 14, 'updated': now});
  ins(db, 'students', {'id': id(70), 'name': 'Chebet Wanjiku Akinyi-Otieno Mwangi', 'admission': 'A1', 'status': 0, 'created': now, 'updated': now});
  ins(db, 'cases', {'id': id(71), 'what': 'A fight between two students at the lunch queue that turned into a long argument', 'happened': now, 'place': 'Dining hall near the kitchen door', 'category': 1, 'severity': 2, 'files': '[{"id":"${hexOf(id(72))}","type":"image/png","size":10,"time":$now}]', 'status': 0, 'staff': id(2), 'created': now, 'updated': now});
  ins(db, 'statements', {'id': id(73), 'event': id(71), 'speaker': 'Class teacher', 'body': 'I saw the two of them arguing for several minutes before it started.', 'staff': id(2), 'created': now});
  sync.db.touch({'users', 'purchases', 'needs', 'expenses', 'pay', 'adjusts', 'runs', 'payslips', 'closings', 'structures', 'keeping', 'cases', 'statements', 'students', 'terms', 'staff', 'categories', 'departments', 'stock', 'books'});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

final outDir = Platform.environment['SHOTS'];

/// Shows a page at a size and text scale, fails on overflow, and writes a PNG when SHOTS is set.
Future<void> shot(WidgetTester t, SchoolCtx s, String name, Widget page, {Size size = const Size(390, 844), double text = 1}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final key = GlobalKey();
  await t.pumpWidget(RepaintBoundary(
    key: key,
    child: School(ctx: s, child: MaterialApp(debugShowCheckedModeBanner: false, builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: w!), home: page)),
  ));
  await t.pumpAndSettle();
  // the numbers on a page reveal themselves after a short delay: let them, so none is left waiting
  await t.pump(const Duration(seconds: 1));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull, reason: name);
  if (outDir != null) {
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(outDir!).createSync(recursive: true);
      File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }
}

const phone = Size(390, 844), desk = Size(1280, 800);

void main() {
  test('money is typed in shillings and kept in whole cents', () {
    expect(centsOf('19.99'), 1999);
    expect(centsOf('1,250.5'), 125050);
    expect(centsOf('12'), 1200);
    expect(centsOf('1.005'), isNull);
    expect(centsOf('-5'), isNull);
    expect(centsOf(''), isNull);
    expect(centsOf('abc'), isNull);
  });

  test('a refusal reads as a plain sentence, never a code', () {
    expect(plainReason('own_request', ''), 'Someone other than the person who asked must do this step.');
    expect(plainReason('period_closed', 'this month is closed'), 'This month is closed.');
    expect(plainReason('approver_pays', ''), 'The person who approved cannot also pay.');
    expect(plainReason('goods_arrived', ''), contains('Record the difference'));
    expect(plainReason('whatever_new', ''), 'Whatever new.');
  });

  testWidgets('a line shows what it is linked to; equipment says a record is made; quantities read plainly', (t) async {
    final s = await school();
    expect(linkName(s.db, s.db.first('SELECT * FROM needs WHERE id = ?', [id(40)])!), 'Maize flour, 90 kg bags · stock');
    expect(linkName(s.db, s.db.first('SELECT * FROM needs WHERE id = ?', [id(41)])!), isNull);
    expect(linkName(s.db, s.db.first('SELECT * FROM needs WHERE id = ?', [id(42)])!), contains('equipment record'));
    expect(linkChoices(s.db, 1).single.$2, 'Maize flour, 90 kg bags');
    expect(linkChoices(s.db, 3).single.$2, startsWith('Integrated Science'));
    expect(linkChoices(s.db, 4), isEmpty);
    expect(qty(2500), '2.5');
    expect(qty(30000), '30');
    expect(caseFiles('[{"id":"ab","type":"image/png"}]'), ['ab']);
    expect(caseFiles(null), isEmpty);
    await shot(t, s, 'purchase-lines', PurchasePage(id: hexOf(id(20))), size: const Size(390, 1000));
    expect(find.textContaining('Maize flour, 90 kg bags · stock'), findsOneWidget);
  });

  testWidgets('the structure that needs a term says so, and Term is one tap', (t) async {
    final s = await school();
    await shot(t, s, 'structure-needs', StructurePage(id: hexOf(id(64))));
    expect(find.textContaining('has no term'), findsOneWidget);
  });

  testWidgets('a receipt photo waits on the device with its state; a refused one offers Retry', (t) async {
    final s = await school();
    final path = 'expenses/${hexOf(id(50))}/receipt';
    final dir = Directory.systemTemp.createTempSync('files');
    final f = File('${dir.path}/r.png')..writeAsBytesSync([1, 2, 3]);
    final list = [Queued(path: path, file: f.path, name: 'Receipt.png'), Queued(path: '$path-2', file: f.path, name: 'Receipt.png', up: FileUp.failed, error: 'The school did not take it (500). It tries again.')];
    s.sync.store.putJson('files:${s.sync.id}', {'list': [for (final q in list) q.toJson()]});
    s.sync.store.db.touch({'kv'});
    await shot(t, s, 'receipt-queue', const Material(child: QueuedPhotos(under: 'expenses/')));
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  for (final (label, size, text) in [('phone', phone, 1.0), ('phone-large', phone, 2.0), ('desktop', desk, 1.0)]) {
    group('$label', () {
      testWidgets('Finance tabs', (t) async {
        final s = await school();
        for (final tab in ['overview', 'expenses', 'requests', 'salaries']) {
          await shot(t, s, 'finance-$tab-$label', FinanceScreen(tab: tab), size: size, text: text);
        }
      });

      testWidgets('Purchase, expense, pay, closings, run', (t) async {
        final s = await school();
        for (final n in [20, 21, 22, 23, 24, 25]) {
          await shot(t, s, 'purchase-${n - 20}-$label', PurchasePage(id: hexOf(id(n))), size: size, text: text);
        }
        await shot(t, s, 'expense-$label', ExpensePage(id: hexOf(id(50))), size: size, text: text);
        await shot(t, s, 'expense-receipt-$label', ExpensePage(id: hexOf(id(51))), size: size, text: text);
        await shot(t, s, 'pay-$label', PayPage(user: bytesOf(me), name: longName), size: size, text: text);
        await shot(t, s, 'closings-$label', const ClosingsPage(), size: size, text: text);
        await shot(t, s, 'run-$label', RunPage(id: hexOf(id(62))), size: size, text: text);
        await shot(t, s, 'payslip-$label', PayslipPage(run: id(62), user: bytesOf(me), name: longName), size: size, text: text);
      });

      testWidgets('Requests for a plain staff member', (t) async {
        final s = await school(owner: false, can: {
          'purchases': ['list', 'view', 'create', 'edit', 'submit', 'revise', 'discard'],
          'needs': ['list', 'add', 'edit', 'remove', 'link'],
          'categories': ['list'],
        });
        expect(hasFinance(s.access), isFalse);
        expect(hasRequests(s.access), isTrue);
        await shot(t, s, 'requests-$label', const RequestsPage(), size: size, text: text);
        await shot(t, s, 'requests-purchase-$label', PurchasePage(id: hexOf(id(20))), size: size, text: text);
      });

      testWidgets('Requests empty', (t) async {
        final s = await school(owner: false, can: {'purchases': ['list', 'create'], 'needs': ['add']});
        s.db.execute('DELETE FROM purchases');
        s.db.execute('DELETE FROM payslips');
        s.db.touch({'purchases', 'payslips'});
        await shot(t, s, 'requests-empty-$label', const RequestsPage(), size: size, text: text);
        expect(find.byType(EmptyState), findsOneWidget, reason: 'the empty page with its + button');
        expect(find.text('No requests yet'), findsOneWidget);
      });

      testWidgets('Library, Laboratories, Boarding, Kitchen, Stores and Equipment', (t) async {
        final s = await school();
        await shot(t, s, 'library-$label', const LibraryPage(), size: size, text: text);
        await shot(t, s, 'labs-$label', const LabsPage(), size: size, text: text);
        await shot(t, s, 'boarding-$label', const BoardingPage(), size: size, text: text);
        await shot(t, s, 'kitchen-$label', const KitchenPage(), size: size, text: text);
        await shot(t, s, 'stores-$label', const StoresPage(), size: size, text: text);
        await shot(t, s, 'equipment-$label', const EquipmentPage(), size: size, text: text);
        await shot(t, s, 'admin-$label', Scaffold(body: AdminPlace(at: PlaceAt(tab: 'settings'))), size: size, text: text);
        await shot(t, s, 'notices-$label', Scaffold(body: const NoticesPlace()), size: size, text: text);
        await shot(t, s, 'timetables-$label', Scaffold(body: const PublishedTimetables()), size: size, text: text);
        await shot(t, s, 'people-$label', Scaffold(body: PeoplePlace(at: PlaceAt(tab: 'staff'))), size: size, text: text);
      });

      testWidgets('Health, Discipline, Charges, Cases, Generated, Children', (t) async {
        final s = await school();
        await shot(t, s, 'health-$label', const HealthArea(), size: size, text: text);
        await shot(t, s, 'discipline-$label', const DisciplineArea(), size: size, text: text);
        await shot(t, s, 'charges-$label', const ChargesArea(), size: size, text: text);
        await shot(t, s, 'cases-$label', const CasesPage(), size: size, text: text);
        await shot(t, s, 'case-$label', CasePage(id: id(71)), size: size, text: text);
        await shot(t, s, 'generated-$label', const GeneratedPage(), size: size, text: text);
        await shot(t, s, 'structure-$label', StructurePage(id: hexOf(id(64))), size: size, text: text);
      });

      testWidgets('Guardian view', (t) async {
        final s = await school(owner: false);
        ins(s.db, 'guardians', {'student': id(70), 'user': bytesOf(me)});
        s.db.touch({'guardians'});
        final access = Access.compute(s.db, me, Catalogue.parse(raw), {'owner': false, 'can': const []});
        final ctx = SchoolCtx(id: s.id, name: s.name, sync: s.sync, access: access, currency: 'KES', openSection: (_) {});
        await shot(t, ctx, 'children-$label', const Material(child: ChildrenScreen()), size: size, text: text);
      });
    });
  }

  testWidgets('Only people who may use a step see its button', (t) async {
    final s = await school(owner: false, can: {'purchases': ['list', 'view', 'approve', 'reject'], 'needs': ['list']});
    await shot(t, s, 'approver-requested', PurchasePage(id: hexOf(id(21))));
    // the request is the person's own: nobody approves their own
    expect(find.text('Approve'), findsNothing);
    s.db.execute('UPDATE purchases SET requester = ? WHERE id = ?', [id(2), id(21)]);
    s.db.touch({'purchases'});
    await t.pumpAndSettle();
    expect(find.byTooltip('Approve'), findsWidgets);
    expect(find.text('Release'), findsNothing);
  });
}

// Facilities and stock forms: what had a known set of answers is a select (units, kinds, reasons, places ...), quantities are changed through
// movements with a reason, equipment can be added several at once.
import 'package:eduxal_core/eduxal_core.dart' show ExCalendar, ExField, ExTextField;
import 'dart:convert';

import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, boarding: true, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

dynamic withStock(dynamic school) {
  final db = school.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'stores', {'id': idOf(400), 'name': 'Main store', 'kind': 0, 'created': now});
  insertRow(db, 'stock', {'id': idOf(401), 'store': idOf(400), 'name': 'Chalk', 'unit': 'box', 'low': 2, 'balance': 10, 'archived': 0, 'created': now, 'updated': now});
  db.touch({'stores', 'stock'});
  return school;
}

List<(String, String, List<int>)> pending(dynamic school) => [
  for (final r in school.db.select('SELECT "values" FROM changes WHERE status = 0'))
    (
      ((jsonDecode(r['values'] as String)) as Map)['resource'] as String,
      ((jsonDecode(r['values'] as String)) as Map)['name'] as String,
      base64.decode(((jsonDecode(r['values'] as String)) as Map)['args'] as String),
    ),
];

Future<void> open(WidgetTester t, dynamic school, String section, {Size size = const Size(1280, 800)}) async {
  await pumpShell(t, school.id, size: size);
  School.of(t.element(find.byType(Scaffold).first)).openSection(section);
  await settle(t);
}

void main() {
  setUp(FilterState.forgetAll);

  shellTest('a new item: the unit is a select of the usual units (and Other), the name suggests what that kind of store keeps, and what is there now is the first receipt', (t) async {
    final school = withStock(schoolOf(owner, full: true));
    await open(t, school, 'stores');
    await t.tap(find.byTooltip('Add an item'));
    await settle(t);
    // one store: no question about which
    await t.tap(find.widgetWithText(ExField, 'Name'));
    await settle(t);
    expect(find.text('Exercise books'), findsOneWidget);
    await t.tap(find.text('Exercise books'));
    await settle(t);
    await t.tap(find.widgetWithText(ExField, 'Unit'));
    await settle(t);
    for (final u in ['piece', 'kg', 'g', 'litre', 'ml']) {
      expect(find.text(u), findsOneWidget, reason: u);
    }
    await t.scrollUntilVisible(find.text('Other'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Other'), findsOneWidget);
    await t.scrollUntilVisible(find.text('packet'), -300, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('packet'));
    await settle(t);
    await t.enterText(find.byType(TextField).first, '40');
    await t.pump();
    await t.ensureVisible(find.text('Add').last);
    await t.tap(find.text('Add').last);
    await settle(t);
    final p = pending(school);
    expect(p.map((e) => '${e.$1}.${e.$2}'), ['stock.add', 'movements.receive']);
    final add = StockAdd.fromBuffer(p[0].$3);
    expect((add.name, add.unit), ('Exercise books', 'packet'));
    final rec = MovementsReceive.fromBuffer(p[1].$3);
    expect((rec.qty.toInt(), rec.reason), (40, 'Opening stock'));
    expect(school.db.value('SELECT balance FROM stock WHERE name = ?', ['Exercise books']), 40);
    expect(t.takeException(), isNull);
  });

  shellTest('Edit quantity: fewer is a movement out with its reason, more is a receipt; the history says why', (t) async {
    final school = withStock(schoolOf(owner, full: true));
    await open(t, school, 'stores');
    await t.tap(find.text('Chalk'));
    await settle(t);
    expect(find.textContaining('In stock 10 box'), findsOneWidget);
    await t.tap(find.byTooltip('Edit quantity'));
    await settle(t);
    await t.enterText(find.widgetWithText(ExTextField, 'How many there are now (box)'), '7');
    await t.pump();
    expect(find.text('Takes away 3 box.'), findsOneWidget);
    await t.tap(find.widgetWithText(ExField, 'Why'));
    await settle(t);
    expect(find.text('Damaged'), findsOneWidget);
    expect(find.text('Bought'), findsNothing, reason: 'not a reason for fewer');
    await t.tap(find.text('Damaged'));
    await settle(t);
    await t.tap(find.text('Save').last);
    await settle(t);
    final p = pending(school);
    expect(p.single.$2, 'out');
    final out = MovementsOut.fromBuffer(p.single.$3);
    expect((out.kind.toInt(), out.qty.toInt(), out.reason), (5, 3, 'Damaged'));
    expect(school.db.value('SELECT balance FROM stock WHERE id = ?', [idOf(401)]), 7);
    // and up again
    await t.tap(find.byTooltip('Edit quantity'));
    await settle(t);
    await t.enterText(find.widgetWithText(ExTextField, 'How many there are now (box)'), '12');
    await t.pump();
    await t.tap(find.widgetWithText(ExField, 'Why'));
    await settle(t);
    expect(find.text('Bought'), findsOneWidget);
    expect(find.text('Damaged'), findsNothing);
    await t.tap(find.text('Donated'));
    await settle(t);
    await t.tap(find.text('Save').last);
    await settle(t);
    expect(pending(school).map((e) => e.$2), ['out', 'receive']);
    expect(school.db.value('SELECT balance FROM stock WHERE id = ?', [idOf(401)]), 12);
  });

  shellTest('equipment: several of a kind at once is ONE action; one thing needs its tag; the kind and the place are selects', (t) async {
    final school = withStock(schoolOf(owner, full: true));
    await open(t, school, 'equipment');
    await t.tap(find.byTooltip('Add equipment').first);
    await settle(t);
    await t.enterText(find.widgetWithText(ExTextField, '').first, 'Desk');
    await t.pump();
    await t.tap(find.widgetWithText(ExField, 'Kind'));
    await settle(t);
    for (final k in ['Furniture', 'Laboratory', 'Sports', 'Computers']) {
      expect(find.text(k), findsOneWidget);
    }
    await t.tap(find.text('Furniture'));
    await settle(t);
    // one: the tag is needed
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Add')).onPressed, isNull);
    await t.enterText(find.widgetWithText(ExTextField, '1'), '25');
    await t.pump();
    expect(find.text('Tags start with'), findsOneWidget);
    await t.ensureVisible(find.text('Add 25'));
    await t.tap(find.text('Add 25'));
    await settle(t);
    final p = pending(school);
    expect(p.length, 1);
    expect((p.single.$1, p.single.$2), ('assets', 'many'));
    final m = AssetsMany.fromBuffer(p.single.$3);
    expect((m.name, m.count.toInt(), m.category), ('Desk', 25, 'Furniture'));
    expect(t.takeException(), isNull);
  });

  shellTest('a leave-out: why is a select of the usual reasons and the day back is a date picker', (t) async {
    final school = schoolOf(owner, full: true);
    final db = school.db;
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(db, 'houses', {'id': idOf(300), 'name': 'Kilimanjaro', 'gender': 0, 'created': now});
    insertRow(db, 'cubes', {'id': idOf(301), 'house': idOf(300), 'name': 'Cube A', 'capacity': 3, 'created': now});
    insertRow(db, 'beds', {'id': idOf(340), 'student': idOf(100), 'cube': idOf(301), 'term': idOf(42), 'joined': now, 'user': idOf(1)});
    db.touch({'houses', 'cubes', 'beds'});
    await open(t, school, 'boarding');
    await t.tap(find.text('Leave').first);
    await settle(t);
    await t.tap(find.byTooltip('Send a student out'));
    await settle(t);
    await t.tap(find.text('Student 1'));
    await settle(t);
    await t.tap(find.widgetWithText(ExField, 'Why'));
    await settle(t);
    expect(find.text('Medical'), findsOneWidget);
    expect(find.text('Funeral'), findsOneWidget);
    await t.tap(find.text('Medical'));
    await settle(t);
    await t.tap(find.widgetWithText(ExField, 'Back by'));
    await settle(t);
    expect(find.byType(ExCalendar), findsOneWidget);
    await t.tap(find.text('Today'));
    await settle(t);
    await t.tap(find.text('Send').last);
    await settle(t);
    final o = LeavesOut.fromBuffer(pending(school).single.$3);
    expect(o.reason, 'Medical');
    expect(o.hasExpected(), isTrue);
  });
}

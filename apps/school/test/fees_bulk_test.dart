// Fee structures: publish and close for several at once; waivers: delete for several at once. Each runs the same per-row function the row's
// own page runs, asks first with the count and the total, and leaves out (saying why) the rows it does not suit.
import 'dart:convert';

import 'package:eduxal_school/screens/office_fees.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

List<String> sent(SchoolCtx s) => [
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created, rowid'))
    if (jsonDecode(r['values'] as String) case final Map m) '${m['resource']}.${m['name']}',
];

Future<SchoolCtx> school({bool owner = true}) async {
  final s = await memorySchool(test: false, owner: owner);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  insertRow(s.db, 'grades', {'id': idOf(10), 'curriculum': idOf(1), 'name': 'Grade 1', 'position': 0});
  insertRow(s.db, 'streams', {'id': idOf(20), 'grade': idOf(10), 'name': 'Blue', 'year': year, 'created': now, 'updated': now});
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 60 * 86400000});
  for (var i = 0; i < 3; i++) {
    insertRow(s.db, 'students', {'id': idOf(40 + i), 'name': 'Student ${i + 1}', 'number': 1 + i, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'placements', {'stream': idOf(20), 'student': idOf(40 + i), 'joined': now});
  }
  // 1 and 2: drafts with an amount; 3: a draft with no amount; 4: published already; 5: closed
  for (final (n, name, status, lines) in [(60, 'Tuition', 0, true), (61, 'Lunch', 0, true), (62, 'Empty draft', 0, false), (63, 'Published one', 1, true), (64, 'Closed one', 2, true)]) {
    insertRow(s.db, 'structures', {'id': idOf(n), 'name': name, 'term': idOf(30), 'resource': 0, 'due': now + 86400000, 'status': status, 'staff': idOf(90), 'created': now, 'updated': now});
    if (lines) insertRow(s.db, 'fees', {'id': idOf(n + 20), 'structure': idOf(n), 'name': name, 'amount': 500000, 'optional': 0, 'position': 0});
  }
  for (var i = 0; i < 4; i++) {
    insertRow(s.db, 'waivers', {'id': idOf(50 + i), 'student': idOf(40 + i % 3), 'kind': 0, 'percent': 10, 'starts': idOf(30), 'staff': i == 2 ? idOf(90) : null, 'ended': i == 3 ? now : null, 'created': now, 'updated': now});
  }
  return s;
}

Future<void> selectAll(WidgetTester t, String first) async {
  await t.longPress(find.text(first).first);
  await t.pumpAndSettle();
  await t.tap(find.text('All'));
  await t.pumpAndSettle();
}

void main() {
  setUp(FilterState.forgetAll);
  for (final (label, size) in [('phone', const Size(390, 2400)), ('wide', const Size(1280, 1600))]) {
    testWidgets('fee structures published together: the count and the total first, only drafts with an amount go ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const FeesArea(only: true, tab: 'structures'), size: size);
      await selectAll(t, 'Tuition');
      expect(find.text('5 selected'), findsOneWidget);
      await t.tap(find.byTooltip('Publish'));
      await t.pumpAndSettle();
      expect(find.textContaining('2 of 5 will be changed'), findsOneWidget);
      expect(find.textContaining('no amount set yet'), findsOneWidget);
      expect(find.textContaining('not a draft'), findsOneWidget);
      expect(find.textContaining('Total'), findsOneWidget, reason: 'what the invoices come to: 2 structures of 5,000 for 3 students');
      expect(find.textContaining('30,000'), findsOneWidget);
      expect(sent(s), isEmpty, reason: 'nothing before the answer');
      await t.tap(find.text('Publish').last);
      await t.pumpAndSettle();
      expect(sent(s), ['structures.publish', 'structures.publish']);
      expect(s.db.count('SELECT count(*) FROM structures WHERE status = 1'), 3, reason: 'shown at once on this device');
      await t.pump(const Duration(seconds: 8));
    });

    testWidgets('fee structures closed together, drafts discarded the same way, those closed already left out ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const FeesArea(only: true, tab: 'structures'), size: size);
      await selectAll(t, 'Tuition');
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(find.textContaining('4 of 5 will be changed'), findsOneWidget);
      expect(find.textContaining('already closed'), findsOneWidget);
      await t.tap(find.text('Close').last);
      await t.pumpAndSettle();
      expect(sent(s), List.filled(4, 'structures.close'));
      expect(s.db.count('SELECT count(*) FROM structures WHERE status = 2'), 5);
      await t.pump(const Duration(seconds: 8));
    });

    testWidgets('waivers deleted together: only those nobody approved, asked first ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const FeesArea(only: true, tab: 'waivers'), size: size);
      await t.longPress(find.text('Student 1').first);
      await t.pumpAndSettle();
      await t.tap(find.text('All'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Delete'));
      await t.pumpAndSettle();
      expect(find.textContaining('2 of 4 will be changed'), findsOneWidget);
      expect(find.textContaining('in force: end it instead'), findsOneWidget);
      expect(find.textContaining('already ended'), findsOneWidget);
      expect(sent(s), isEmpty);
      await t.tap(find.text('Delete').last);
      await t.pumpAndSettle();
      expect(sent(s), ['waivers.delete', 'waivers.delete']);
      expect(s.db.count('SELECT count(*) FROM waivers'), 2, reason: 'the pending ones are gone from this device at once');
      await t.pump(const Duration(seconds: 8));
    });
  }

  testWidgets('someone who may neither publish nor close is offered no way to choose several', (t) async {
    final s = await school(owner: false);
    await pumpPage(t, s, const FeesArea(only: true, tab: 'structures'), size: const Size(390, 2400));
    await t.longPress(find.text('Tuition').first);
    await t.pumpAndSettle();
    expect(find.textContaining('selected'), findsNothing);
    expect(find.byTooltip('Publish'), findsNothing);
    expect(find.byTooltip('Close'), findsNothing);
  });
}

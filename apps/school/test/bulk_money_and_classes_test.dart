// Several rows at once where it matters most: waivers (approve and end, with names and a question), classes (only empty ones), and set work (only
// work with no results). Each does exactly what the row's own button does.
import 'dart:convert';

import 'package:eduxal_school/data/ids.dart' show hexOf;
import 'package:eduxal_school/screens/office_fees.dart';
import 'package:eduxal_school/screens/office_terms.dart';
import 'package:eduxal_school/screens/work_edit.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

List<String> sent(SchoolCtx s) => [
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0'))
    if (jsonDecode(r['values'] as String) case final Map m) '${m['resource']}.${m['name']}',
];

Future<SchoolCtx> school() async {
  final s = await memorySchool(test: false);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  insertRow(s.db, 'grades', {'id': idOf(10), 'curriculum': idOf(1), 'name': 'Grade 1', 'position': 0});
  for (final (i, n) in ['Blue', 'Red', 'Green'].indexed) {
    insertRow(s.db, 'streams', {'id': idOf(20 + i), 'grade': idOf(10), 'name': n, 'year': year, 'created': now, 'updated': now});
  }
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 60 * 86400000});
  for (final (i, n) in ['Amina', 'Brian', 'Carol'].indexed) {
    insertRow(s.db, 'students', {'id': idOf(40 + i), 'name': n, 'number': 1 + i, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'waivers', {'id': idOf(50 + i), 'student': idOf(40 + i), 'kind': 0, 'percent': 10, 'starts': idOf(30), 'staff': i == 2 ? idOf(90) : null, 'created': now, 'updated': now});
  }
  insertRow(s.db, 'placements', {'stream': idOf(20), 'student': idOf(40), 'joined': now});
  return s;
}

Future<void> rest(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

void main() {
  setUp(FilterState.forgetAll);
  for (final (label, size) in [('phone', const Size(390, 2400)), ('wide', const Size(1280, 1600))]) {
    testWidgets('waivers approved together: asked first with the names, those in force already are left out ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const FeesArea(only: true, tab: 'waivers'), size: size);
      await t.longPress(find.text('Amina').first);
      await t.pumpAndSettle();
      await t.tap(find.text('All'));
      await t.pumpAndSettle();
      expect(find.text('3 selected'), findsOneWidget);
      await t.tap(find.byTooltip('Approve'));
      await t.pumpAndSettle();
      expect(find.textContaining('2 of 3 will be changed'), findsOneWidget);
      expect(find.textContaining('Amina'), findsWidgets);
      expect(sent(s), isEmpty, reason: 'nothing before the answer');
      await t.tap(find.text('Approve').last);
      await t.pumpAndSettle();
      expect(sent(s), ['waivers.approve', 'waivers.approve']);
      expect(s.db.count('SELECT count(*) FROM waivers WHERE staff IS NULL'), 0);
      expect(t.takeException(), isNull);
      await rest(t);
    });

    testWidgets('classes deleted together: a class with students stays, and says why ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const TermsArea(), size: size);
      for (final (i, n) in ['Blue', 'Red', 'Green'].indexed) {
        final row = find.textContaining(n).last;
        await t.ensureVisible(row);
        await t.pumpAndSettle();
        i == 0 ? await t.longPress(row) : await t.tap(row);
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip('Delete').first);
      await t.pumpAndSettle();
      expect(find.textContaining('2 of 3 will be changed'), findsOneWidget);
      expect(find.textContaining('has 1 student: move them first'), findsOneWidget);
      await t.tap(find.text('Delete').last);
      await t.pumpAndSettle();
      expect(sent(s), ['streams.close', 'streams.close']);
      expect(s.db.value('SELECT closed FROM streams WHERE id = ?', [idOf(20)]), isNull);
      await rest(t);
    });
  }

  test('work with a result cannot be deleted, alone or with others; work without can, and it goes at once', () async {
    final s = await school();
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'subjects', {'id': idOf(60), 'grade': idOf(10), 'name': 'Maths', 'position': 0});
    insertRow(s.db, 'allocations', {'id': idOf(61), 'stream': idOf(20), 'subject': idOf(60), 'created': now, 'updated': now});
    for (final i in [70, 71]) {
      insertRow(s.db, 'homeworks', {'id': idOf(i), 'allocation': idOf(61), 'title': 'Work $i', 'created': now, 'updated': now});
    }
    insertRow(s.db, 'results', {'id': idOf(80), 'item': idOf(70), 'student': idOf(40), 'created': now, 'updated': now});
    expect(workDeleteProblem(s, hexOf(idOf(70))), 'has 1 result');
    expect(workDeleteProblem(s, hexOf(idOf(71))), isNull);
    deleteWorkNow(s, hexOf(idOf(71)));
    expect(sent(s), ['homeworks.delete']);
    expect(s.db.count('SELECT count(*) FROM homeworks'), 1);
  });
}

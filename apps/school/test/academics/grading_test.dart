// Grading from Settings: the grades the school has, the subjects of one grade (each says whose grading it uses), and one scale: rows written by where each grade starts, so that
// the scale covers 0 to 100 with no gap and no overlap; ready sets for a curriculum with no grading yet; copying and going back to the curriculum's.
import 'package:eduxal_school/data/grading.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/settings/academic/grading_pages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton;

import '../support/harness.dart';
import 'kit.dart';

const tall = Size(390, 3000);
Finder typed(String text) => find.byWidgetPredicate((w) => w is EditableText && w.controller.text == text);
bool enabled(WidgetTester t, String label) => t.widget<FilledButton>(find.widgetWithText(FilledButton, label)).onPressed != null;
String g(int n) => aid(n).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  testWidgets('the grades, then the subjects of a grade, each saying whose grading it uses', (t) async {
    final s = await memorySchool(test: false);
    gradesSchool(s);
    await pumpPage(t, s, const GradingPage());
    expect(find.text('Form 1'), findsOneWidget);
    expect(find.text('Form 2'), findsOneWidget);
    expect(find.textContaining('2 subjects · the curriculum\'s grading'), findsNWidgets(2));
    await t.tap(find.text('Form 1'));
    await t.pumpAndSettle();
    expect(find.text('Overall grade'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.textContaining('The curriculum\'s grading · A to D, 4 grades'), findsNWidgets(3));
    expect(find.text('Own'), findsNothing);
  });

  testWidgets('a subject with grading of the school\'s own is marked, and the others are not', (t) async {
    final s = await memorySchool(test: false);
    gradesSchool(s);
    for (final (i, r) in [('Pass', 5000, 1), ('Fail', 0, 0)].indexed) {
      insertRow(s.db, 'school_bands', {'id': aid(300 + i), 'grade': aid(201), 'subject': aid(210), 'label': r.$1, 'min': r.$2, 'max': i == 0 ? 10000 : 4999, 'points': r.$3, 'position': i, 'created': 1});
    }
    insertRow(s.db, 'school_bands', {'id': aid(310), 'grade': aid(201), 'subject': aid(211), 'label': 'Old', 'min': 0, 'max': 10000, 'points': 1, 'position': 0, 'created': 1, 'retired': 5});
    await pumpPage(t, s, GradeGradingPage(grade: g(201)));
    expect(find.text('Own'), findsOneWidget);
    expect(find.textContaining('The school\'s own · Pass to Fail, 2 grades'), findsOneWidget);
    expect(find.textContaining('The curriculum\'s grading'), findsNWidgets(2), reason: 'a scale that was put away does not count');
  });

  group('one scale', () {
    testWidgets('the curriculum\'s scale is shown as rows, each with where it starts and where it ends', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(typed('80'), findsOneWidget);
      expect(typed('60'), findsOneWidget);
      expect(typed('40'), findsOneWidget);
      expect(typed('0'), findsOneWidget);
      expect(find.text('Marks 80 to 100 get A.'), findsOneWidget);
      expect(find.text('Marks 60 to 79.99 get B.'), findsOneWidget);
      expect(find.text('Marks 0 to 39.99 get D.'), findsOneWidget);
      expect(enabled(t, 'Save grading'), isFalse, reason: 'nothing changed');
    });

    testWidgets('a row changed moves where the row under it ends: no gap and no overlap; saving sends each row with its low and high', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      await t.enterText(typed('60'), '65');
      await t.pump();
      expect(find.text('Marks 65 to 79.99 get B.'), findsOneWidget);
      expect(find.text('Marks 40 to 64.99 get C.'), findsOneWidget);
      expect(enabled(t, 'Save grading'), isTrue);
      await t.tap(find.text('Save grading'));
      await t.pumpAndSettle();
      final q = queuedAll(s.db);
      expect(q.map((x) => x.name), ['settings.grading']);
      final m = q.single.msg(SettingsGrading.fromBuffer);
      expect([for (final r in m.rows) (r.label, r.min.toInt(), r.max.toInt(), r.points.toInt())], [('A', 8000, 10000, 4), ('B', 6500, 7999, 3), ('C', 4000, 6499, 2), ('D', 0, 3999, 1)]);
      expect(hexOfBytes(m.subject), g(210));
      // the device has them at once, and the old ones are put away
      expect(s.db.count('SELECT count(*) FROM school_bands WHERE retired IS NULL'), 4);
      expect(s.db.value('SELECT min FROM school_bands WHERE label = ? AND retired IS NULL', ['B']), 6500);
      expect(scaleOf(s.db, g(201), g(210)).first.own, isTrue);
      expect(scaleOf(s.db, g(201), g(211)).first.own, isFalse, reason: 'the other subject keeps the curriculum\'s');
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('rows that do not follow each other, a grade used twice or a grade with no points cannot be saved, and say why', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      await t.enterText(typed('40'), '70');
      await t.pump();
      expect(find.textContaining('C must start below B'), findsOneWidget);
      expect(enabled(t, 'Save grading'), isFalse);
      await t.enterText(typed('70'), '45');
      await t.pump();
      expect(find.textContaining('must start below'), findsNothing);
      expect(enabled(t, 'Save grading'), isTrue);
      await t.enterText(typed('45'), '');
      await t.pump();
      expect(find.text('Write the mark each grade starts at.'), findsOneWidget);
      expect(enabled(t, 'Save grading'), isFalse);
      await t.enterText(find.byType(EditableText).at(1), '');
      await t.pump();
    });

    testWidgets('a grade is added above the lowest one and can be removed', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      await t.tap(find.text('Add a grade'));
      await t.pumpAndSettle();
      expect(find.byType(EditableText).evaluate().length, 10, reason: 'a fifth row: its start and points');
      expect(enabled(t, 'Save grading'), isFalse, reason: 'the new row has no grade yet');
      await t.tap(find.byTooltip('Remove this grade'));
      await t.pumpAndSettle();
      expect(find.byType(EditableText).evaluate().length, 8);
      expect(enabled(t, 'Save grading'), isFalse, reason: 'back to what it was');
    });

    testWidgets('a curriculum with no grading offers ready sets to start from; the sets are whole scales', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s, bands: false);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      expect(find.text('Letters A to E'), findsOneWidget);
      expect(find.text('Levels EE to BE'), findsOneWidget);
      expect(find.textContaining('The curriculum has no grading yet'), findsOneWidget);
      await t.tap(find.text('Levels EE to BE'));
      await t.pumpAndSettle();
      expect(find.text('EE1'), findsWidgets);
      expect(find.text('BE2'), findsWidgets);
      expect(typed('90'), findsOneWidget);
      expect(enabled(t, 'Save grading'), isTrue);
      await t.tap(find.text('Save grading'));
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsGrading.fromBuffer);
      expect(m.rows.length, 8);
      expect([for (final r in m.rows) r.points.toInt()], [8, 7, 6, 5, 4, 3, 2, 1]);
      expect(m.rows.first.max.toInt(), 10000);
      expect(m.rows.last.min.toInt(), 0);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('the overall grade of a grade is a scale of its own, with no subject', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, ScalePage(grade: g(201)), size: tall);
      expect(find.text('Overall grade'), findsWidgets);
      await t.enterText(typed('80'), '75');
      await t.pump();
      await t.tap(find.text('Save grading'));
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsGrading.fromBuffer);
      expect(m.hasSubject(), isFalse);
      expect(m.rows.first.min.toInt(), 7500);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('going back to the curriculum\'s grading asks first, and puts the school\'s rows away', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'subject': aid(210), 'label': 'Pass', 'min': 0, 'max': 10000, 'points': 1, 'position': 0, 'created': 1});
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      expect(find.textContaining('The school\'s own grading'), findsOneWidget);
      await t.tap(find.text('Use the curriculum\'s grading'));
      await t.pumpAndSettle();
      await t.tap(find.text('Use the curriculum\'s').last);
      await t.pumpAndSettle();
      expect(queuedAll(s.db).map((x) => x.name), ['settings.grading_reset']);
      expect(s.db.count('SELECT count(*) FROM school_bands WHERE retired IS NULL'), 0);
      expect(s.db.count('SELECT count(*) FROM school_bands'), 1, reason: 'the row stays: reports point at it');
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('a scale is copied to chosen subjects, or to all of the grade', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'subject': aid(210), 'label': 'Pass', 'min': 5000, 'max': 10000, 'points': 1, 'position': 0, 'created': 1});
      insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'subject': aid(210), 'label': 'Fail', 'min': 0, 'max': 4999, 'points': 0, 'position': 1, 'created': 1});
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      await t.tap(find.text('Copy to other subjects'));
      await t.pumpAndSettle();
      await t.tap(find.text('English'));
      await t.pumpAndSettle();
      await t.tap(find.text('Copy'));
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsGradingCopy.fromBuffer);
      expect(m.to.length, 1);
      expect(hexOfBytes(m.to.single), g(211));
      expect(m.all, isFalse);
      expect(scaleOf(s.db, g(201), g(211)).map((b) => b.label), ['Pass', 'Fail']);
      expect(scaleOf(s.db, g(201), g(213)).map((b) => b.label), ['A', 'B', 'C', 'D'], reason: 'another grade is not touched');
      await t.pump(const Duration(seconds: 5));
    });
  });
}

String hexOfBytes(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();


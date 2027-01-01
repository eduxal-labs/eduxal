// The colour of a grade, wherever the app shows one: the analysis reads it from the curriculum's scale or the school's own, the merit list writes every grade in it, the
// report a school keeps points at a grade and is shown in the colour that grade has now (or had), and the school's own grading lets each grade be coloured.
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/model.dart';
import 'package:eduxal_school/analytics/school_grading.dart';
import 'package:eduxal_school/data/grading.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/settings/academic/grade_colour.dart';
import 'package:eduxal_school/settings/academic/grading_pages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'academics/kit.dart';
import 'support/exam_school.dart';
import 'support/harness.dart';
import 'support/shots.dart';

String g(int n) => aid(n).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
String hex(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('the scale of the analysis', () {
    final plain = Scale([Band('a', 'A', 75, 100, 4, 0), Band('b', 'B', 50, 74, 3, 1), Band('c', 'C', 0, 49, 1, 2)]);

    test('a grade with no colour chosen gets the one its place gives; the best is green and the lowest red', () {
      final s = suggestedGradeColours(['A', 'B', 'C']);
      expect([for (final b in plain.ordered()) plain.swatchOf(b)], s);
      expect(plain.swatchOf(plain.bands.first) ~/ 4, 4);
      expect(plain.swatchOf(plain.bands.last) ~/ 4, 0);
    });

    test('a colour chosen stands; the others keep their place; the same word finds the same colour', () {
      final painted = Scale([Band('a', 'A', 75, 100, 4, 0, null, 40), Band('b', 'B', 50, 74, 3, 1), Band('c', 'C', 0, 49, 1, 2)]);
      expect(painted.swatchOf(painted.bands.first), 40);
      expect(painted.swatchOf(painted.bands[1]), plain.swatchOf(plain.bands[1]));
      expect(painted.swatchByLabel('A'), 40);
      expect(painted.swatchByLabel('Z'), isNull);
      expect(painted.swatchByLabel(null), isNull);
    });

    test('a subject with a scale of its own has its own places; a word only another scale has is found there', () {
      final both = Scale([
        Band('a', 'A', 50, 100, 2, 0), Band('b', 'B', 0, 49, 1, 1),
        Band('d', 'Distinction', 70, 100, 2, 0, 'eng'), Band('p', 'Pass', 0, 69, 1, 1, 'eng'),
      ]);
      expect(both.swatchByLabel('Distinction', 'eng'), suggestedGradeColours(['Distinction', 'Pass']).first);
      expect(both.swatchByLabel('Pass'), isNotNull, reason: 'a report card names the grade, not the subject');
      expect(both.swatchByLabel('A', 'eng'), both.swatchByLabel('A'), reason: 'a subject without the word uses the overall scale');
    });

    test('the school\'s own bands come with their colours, and take the place of the curriculum\'s', () {
      final base = {'c': Scale([Band('a', 'A', 75, 100, 4, 0, null, 3), Band('b', 'B', 0, 74, 1, 1)])};
      final own = schoolScales(
        [
          ['g1', null, 'o1', 'Pass', 50, 100, 2, 0, 17],
          ['g1', null, 'o2', 'Fail', 0, 49, 1, 1, null],
        ],
        base,
        {'g1': 'c'},
      );
      final s = own[gradeScaleKey('g1')]!;
      expect(s.swatchByLabel('Pass'), 17);
      expect(s.swatchByLabel('Fail'), suggestedGradeColours(['Pass', 'Fail'])[1]);
      expect(s.swatchByLabel('A'), isNull, reason: 'the school\'s overall grading takes the place of the curriculum\'s overall one');
    });
  });

  group('what the device has', () {
    testWidgets('the analysis reads the colours of the curriculum\'s grades, and of the school\'s own where it made its own', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      s.db.execute('UPDATE bands SET colour = 40 WHERE label = ?', ['A']);
      final scale = loadDataset(s.db).scaleOf(g(201));
      expect(scale.swatchByLabel('A'), 40);
      expect(scale.swatchByLabel('D'), suggestedGradeColours(['A', 'B', 'C', 'D'])[3]);
      insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'label': 'Pass', 'min': 5000, 'max': 10000, 'points': 2, 'position': 0, 'created': 1, 'colour': 22});
      insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'label': 'Fail', 'min': 0, 'max': 4999, 'points': 1, 'position': 1, 'created': 1});
      final ds = loadDataset(s.db);
      expect(ds.scaleOf(g(201)).swatchByLabel('Pass'), 22);
      expect(ds.scaleOf(g(202)).swatchByLabel('A'), 40, reason: 'another grade keeps the curriculum\'s');
    });

    testWidgets('a grade a report keeps is shown in the colour the grade has on the scale in force, even when the report points at the curriculum\'s row', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      s.db.execute('UPDATE bands SET colour = 40 WHERE label = ?', ['A']);
      // the school's own grading of Form 1 has a grade "A" in another colour (a report of an older app keeps the curriculum's id for it)
      insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'label': 'A', 'min': 5000, 'max': 10000, 'points': 2, 'position': 0, 'created': 1, 'colour': 9});
      insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'label': 'E', 'min': 0, 'max': 4999, 'points': 1, 'position': 1, 'created': 1});
      final c = BandColours(s.db);
      expect(c.of(grade: g(201), label: 'A', band: aid(220)), 9, reason: 'the scale in force says 9, the row the report points at says 40');
      expect(c.of(grade: g(202), label: 'A', band: aid(220)), 40, reason: 'a grade without a scale of its own');
      expect(c.of(grade: g(201), label: 'D', band: aid(223)), suggestedGradeColours(['A', 'E']).last, reason: 'a grade the scale in force has not (an earlier grading): the row the report points at, by its place on the scale it was in');
      expect(c.ofBand(aid(223)), suggestedGradeColours(['A', 'B', 'C', 'D'])[3]);
      expect(c.of(grade: g(201), label: '', band: aid(220)), isNull);
      expect(c.of(grade: g(201), label: null), isNull);
      expect(c.of(label: 'B'), isNull, reason: 'nothing says where it came from');
      expect(c.ofBand(aid(250)), isNull, reason: 'no such row');
    });

    testWidgets('a scale put away keeps the colours it had, by its own places', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'label': 'High', 'min': 5000, 'max': 10000, 'points': 2, 'position': 0, 'created': 1, 'retired': 5, 'colour': 30});
      insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'label': 'Low', 'min': 0, 'max': 4999, 'points': 1, 'position': 1, 'created': 1, 'retired': 5});
      final c = BandColours(s.db);
      expect(c.ofBand(aid(300)), 30);
      expect(c.ofBand(aid(301)), suggestedGradeColours(['High', 'Low'])[1], reason: 'worked out among the grades of that scale, not of the one now in force');
      expect(c.of(grade: g(201), label: 'High', band: aid(300)), 30, reason: 'the old report');
    });
  });

  group('the merit list', () {
    testWidgets('every grade on it is written in the colour of its scale, whole and per subject', (t) async {
      await loadFonts(t);
      final s = await examSchool(const Spec(classes: 2, perClass: 12, subjects: 3, exams: 1, missing: 0, absent: 0), role: 'owner', id: 'gc');
      s.ctx.db.execute('UPDATE bands SET colour = 44 WHERE label = ?', ['BE']);
      s.ctx.db.touch({'bands'});
      final exam = hex(s.data.exams.last), grade = hex(s.data.grades.first);
      await shoot(t, s.ctx, ExamGradePage(exam: exam, grade: grade), const Size(1280, 3000), 'x', write: false, waits: 6);
      final scale = loadDataset(s.ctx.db).scaleOf(grade);
      final chips = t.widgetList<GradeChip>(find.byType(GradeChip)).toList();
      expect(chips, isNotEmpty);
      for (final c in chips) {
        expect(c.swatchNumber, scale.swatchByLabel(c.label), reason: 'the grade ${c.label}');
        expect(c.swatchNumber, isNotNull);
      }
      expect({for (final c in chips) c.label}, containsAll(['EE', 'ME']), reason: 'the letters are written as well');
    });
  });

  group('the school\'s own grading', () {
    const tall = Size(390, 3000);

    testWidgets('starting from the curriculum\'s scale brings its colours along; each row shows the colour it has', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      s.db.execute('UPDATE bands SET colour = 40 WHERE label = ?', ['A']);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      final buttons = t.widgetList<GradeColourButton>(find.byType(GradeColourButton)).toList();
      expect(buttons.map((b) => b.label), ['A', 'B', 'C', 'D']);
      expect(buttons.map((b) => b.chosen), [true, false, false, false]);
      expect(buttons.map((b) => b.shown), [40, ...suggestedGradeColours(['A', 'B', 'C', 'D']).skip(1)]);
      expect(find.bySemanticsLabel('Colour of B, from its place in the scale'), findsOneWidget);
      expect(find.bySemanticsLabel('Colour of A'), findsOneWidget);
    });

    testWidgets('a colour chosen alone is a change that can be saved, and is sent and kept on the device with its row', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      await t.tap(find.bySemanticsLabel('Colour of B, from its place in the scale'));
      await t.pumpAndSettle();
      expect(find.text('Colour of B'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Colour 22'));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Colour of B'), findsOneWidget, reason: 'now chosen');
      await t.tap(find.text('Save grading'));
      await t.pumpAndSettle();
      final m = queuedAll(s.db).single.msg(SettingsGrading.fromBuffer);
      expect([for (final r in m.rows) (r.label, r.hasColour() ? r.colour.toInt() : null)], [('A', null), ('B', 21), ('C', null), ('D', null)]);
      final kept = s.db.select('SELECT label, colour FROM school_bands WHERE retired IS NULL ORDER BY position');
      expect([for (final r in kept) (r['label'], r['colour'])], [('A', null), ('B', 21), ('C', null), ('D', null)]);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('a chosen colour can be given back to the scale, and suggested colours colour every grade', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      s.db.execute('UPDATE bands SET colour = 40 WHERE label = ?', ['A']);
      await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: tall);
      await t.tap(find.bySemanticsLabel('Colour of A'));
      await t.pumpAndSettle();
      await t.tap(find.text('Use the colour from its place'));
      await t.pumpAndSettle();
      expect(t.widgetList<GradeColourButton>(find.byType(GradeColourButton)).map((b) => b.chosen), [false, false, false, false]);
      await t.tap(find.text('Suggested colours'));
      await t.pumpAndSettle();
      final buttons = t.widgetList<GradeColourButton>(find.byType(GradeColourButton)).toList();
      expect(buttons.map((b) => b.chosen), [true, true, true, true]);
      expect(buttons.map((b) => b.shown), suggestedGradeColours(['A', 'B', 'C', 'D']));
    });

    testWidgets('the phone and the wide page have the colour button at 44 px, and nothing overflows at text size 2', (t) async {
      final s = await memorySchool(test: false);
      gradesSchool(s);
      for (final (size, text) in [(const Size(320, 3000), 2.0), (const Size(390, 3000), 1.0), (const Size(1280, 1600), 1.0)]) {
        await pumpPage(t, s, ScalePage(grade: g(201), subject: g(210)), size: size, text: text);
        expect(t.takeException(), isNull, reason: '$size x$text');
        final box = t.getSize(find.byType(GradeColourButton).first);
        expect(box.width, greaterThanOrEqualTo(44));
        expect(box.height, greaterThanOrEqualTo(44));
      }
    });
  });
}

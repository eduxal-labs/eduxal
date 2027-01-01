// Every way to a timetable opens the one page with the four views, times along the top and days down the left; those who keep the
// timetables have their tools on it.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/children_screens.dart' as child;
import 'package:eduxal_school/screens/office_terms.dart' show TermsArea;
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/generate_page.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

void main() {
  for (final published in [true, false]) {
    for (final (label, size) in [('phone', const Size(390, 844)), ('small phone', const Size(320, 640)), ('wide', const Size(1280, 900))]) {
      testWidgets('the list of timetables opens the page with the four views (${published ? 'published' : 'draft'}, $label)', (t) async {
        await startShellTests(t);
        final s = await timetableSchool(published: published);
        session.user.put('tt:view${s.id}', null);
        session.user.put('tt:colour${s.id}', null);
        await pumpPage(t, s, const TermsArea(), size: size);
        await t.ensureVisible(find.text('Term 1 timetable'));
        await t.pumpAndSettle();
        await t.tap(find.text('Term 1 timetable'));
        await t.pumpAndSettle();
        expect(find.byType(TimetablePage), findsOneWidget);
        final page = find.byType(TimetablePage);
        Finder on(Finder f) => find.descendant(of: page, matching: f);
        for (final v in ['Full', 'Grades', 'Teachers', 'Subjects']) {
          expect(on(find.text(v)), findsWidgets, reason: v);
        }
        expect(on(find.byType(TtGrid)), findsOneWidget);
        expect(t.widget<TtGrid>(on(find.byType(TtGrid))).colour, isTrue, reason: 'in colour until plain is chosen');
        expect(on(find.byTooltip('Print')), findsOneWidget);
        expect(on(find.byTooltip('Plain')), findsOneWidget);
        expect(on(find.byTooltip('Publish')), published ? findsNothing : findsOneWidget);
        expect(on(find.byTooltip('Rename')), published ? findsNothing : findsOneWidget);
        expect(on(find.byTooltip('Delete draft')), published ? findsNothing : findsOneWidget);
        expect(on(find.byTooltip('Archive')), published ? findsOneWidget : findsNothing);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 10));
      });
    }
  }

  test('a timetable that is not saved yet reads as the saved one does', () async {
    final s = await timetableSchool();
    final saved = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final rows = s.db.select('SELECT id, day, period, span, week, allocation, room FROM slots WHERE timetable = ?', [Ids.tt]);
    final fresh = TtBook.load(s.db, hexOf(newId()), weekdays: [1, 2, 3, 4, 5], unsaved: rows);
    expect(fresh.lessons.length, saved.lessons.length);
    expect(fresh.lessons.where((l) => l.isJoint).length, 2);
    final lay = studentLayout(fresh, hexOf(Ids.blue));
    expect(lay.leftTitles, ['Day']);
    expect(lay.rows.length, 5);
  });

  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('a timetable just made is shown in the same grid before it is saved ($label)', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        School(
          ctx: s,
          child: MaterialApp(home: GeneratePage(term: hexOf(Ids.term), termName: 'Term 1', name: 'Term 1 new')),
        ),
      );
      // it is made off the UI isolate, with a moving circle meanwhile
      for (var i = 0; i < 300 && find.text('By class').evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('By class'), findsOneWidget);
      expect(find.byType(TtGridBox), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }

  testWidgets('a guardian sees the child\'s week with the days down the left', (t) async {
    await startShellTests(t);
    final s = await timetableSchool(owner: false);
    insertRow(s.db, 'students', {'id': idOf(90), 'name': 'Amina Noor', 'number': 1, 'gender': 0, 'created': now0, 'updated': now0});
    insertRow(s.db, 'placements', {'stream': Ids.blue, 'student': idOf(90), 'joined': now0, 'left': null});
    await pumpPage(t, s, child.TimetablePage(kid: hexOf(idOf(90))), size: const Size(1920, 1000));
    expect(find.byType(TtGridBox), findsOneWidget);
    expect(find.text('Monday'), findsWidgets);
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.text('Tom O.'), findsWidgets, reason: 'the teacher is named');
    expect(t.takeException(), isNull);
    // in a narrower window the whole week is made smaller, and the boxes say less: the short code of the subject
    await pumpPage(t, s, child.TimetablePage(kid: hexOf(idOf(90))), size: const Size(1024, 900));
    expect(find.text('MATH'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}

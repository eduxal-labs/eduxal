// The table shrinks to fit the screen: the whole of it, as one (columns, rows, gaps and text together), in width AND height; never sideways at any size
// of a computer or a tablet; kept at its normal size (not stretched) when there is room; down only for a very large school, with the head in place;
// boxes that say less as the text gets small; the person's own sizes shrunk together; phones are not shrunk.
import 'package:eduxal_core/eduxal_core.dart' show ExHint;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_arrange.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/big_tt.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

List<ScrollableState> scrollables(WidgetTester t, AxisDirection d) =>
    find.descendant(of: find.byType(TtGrid), matching: find.byType(Scrollable)).evaluate().map((e) => (e as StatefulElement).state as ScrollableState).where((s) => s.axisDirection == d).toList();

double sideways(WidgetTester t) => scrollables(t, AxisDirection.right).fold<double>(0, (a, s) => a > s.position.maxScrollExtent ? a : s.position.maxScrollExtent);
double down(WidgetTester t) => scrollables(t, AxisDirection.down).fold<double>(0, (a, s) => a > s.position.maxScrollExtent ? a : s.position.maxScrollExtent);

/// The layout the page shows for a view, as the page makes it.
TtLayout layoutOf(TtBook b, String kind) => switch (kind) {
  'full' => fullLayout(b),
  'grades' => gradeLayout(b, b.grades.first.id),
  'classes' => classLayout(b, b.classes().first.id),
  'teacher' => teacherLayout(b, b.teachersWithLessons.first),
  _ => subjectLayout(b, b.subjectsWithLessons.first),
};

void main() {
  final sizes = [const Size(600, 700), const Size(700, 600), const Size(900, 640), const Size(1024, 600), const Size(1024, 768), const Size(1280, 720), const Size(1280, 800), const Size(1920, 1080), const Size(1920, 700)];
  testWidgets('no sideways scrolling at any size, in any view, for few lessons and many; down only where the height cannot be fitted at a readable size', (t) async {
    await startShellTests(t);
    final small = await timetableSchool();
    final mid = await bigSchool(grades: 2, perGrade: 4, lessons: 12);
    final eight = await bigSchool(grades: 1, perGrade: 3, lessons: 8);
    for (final (label, school, id) in [('small', small, hexOf(Ids.tt)), ('12 lessons', mid.school, mid.id), ('8 lessons', eight.school, eight.id)]) {
      final book = TtBook.load(school.db, id, weekdays: [1, 2, 3, 4, 5]);
      for (final kind in ['full', 'grades', 'classes', 'teacher', 'subject']) {
        for (final size in sizes) {
          session.user.put('tt:view${school.id}', kind);
          // the week of one class is what Grades shows for a class (the link that opens a class)
          final cls = kind == 'classes' ? book.classes().first.id : null;
          await pumpPage(t, school, TimetablePage(id: id, stream: cls), size: size);
          final why = '$label $kind at $size';
          expect(t.takeException(), isNull, reason: why);
          expect(sideways(t), closeTo(0, 0.5), reason: '$why scrolls sideways');
          final box = t.getRect(find.byType(TtGrid));
          for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) {
            final r = t.getRect(find.byWidget(e.widget));
            expect(r.right, lessThanOrEqualTo(box.right + 0.5), reason: '$why: a column beyond the right edge');
            expect(r.left, greaterThanOrEqualTo(box.left - 0.5), reason: why);
          }
          // the page's own view of the layout gives the same fit
          final lay = layoutOf(book, kind);
          final fit = fitTable(layout: lay, width: box.width, height: box.height, textScale: 1);
          if (fit.scrollsDown) {
            expect(fit.natH * smallestTable * 0.9, greaterThan(box.height), reason: '$why: it scrolls down only where the whole would be too small to read');
            expect(down(t), greaterThan(0), reason: why);
          } else {
            expect(down(t), closeTo(0, 0.5), reason: '$why: nothing to scroll down');
            expect(fit.natH * fit.scale, lessThanOrEqualTo(box.height + 0.5), reason: '$why fits the height');
          }
          expect(fit.natW * fit.scale, lessThanOrEqualTo(box.width + 0.5), reason: '$why fits the width');
          await t.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('with room to spare the table keeps its normal size and is not stretched; the proportions hold when it is made smaller', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', 'classes');
    session.user.put('tt:class${s.id}', null);
    double step() {
      final nums = find.byKey(const ValueKey('lesson-number'));
      final xs = [for (final e in nums.evaluate()) t.getCenter(find.byWidget(e.widget))];
      // the first two lesson columns of the class (08:00 and 08:40) are next to each other
      final first = xs.where((p) => (p.dy - xs.first.dy).abs() < 1).toList()..sort((a, b) => a.dx.compareTo(b.dx));
      return first[1].dx - first[0].dx;
    }

    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: hexOf(Ids.blue)), size: const Size(1920, 1080));
    final normal = step();
    expect(normal, closeTo(TtMetrics.normalLesson, 0.6), reason: 'normal size on a big window');
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: hexOf(Ids.blue)), size: const Size(1600, 900));
    expect(step(), closeTo(normal, 0.6), reason: 'not stretched or squeezed while there is room');
    final box = t.getRect(find.byType(TtGrid));
    final nums = [for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) t.getRect(find.byWidget(e.widget))];
    expect(nums.map((r) => r.right).reduce((a, b) => a > b ? a : b), lessThan(box.right - 100), reason: 'with few columns the table is narrower than the window');
    // smaller: everything together, in proportion
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: hexOf(Ids.blue)), size: const Size(900, 640));
    final smaller = step();
    expect(smaller, lessThan(normal));
    final book = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final grid = t.getRect(find.byType(TtGrid));
    final fit = fitTable(layout: classLayout(book, hexOf(Ids.blue)), width: grid.width, height: grid.height, textScale: 1);
    expect(smaller, closeTo(TtMetrics.normalLesson * fit.scale, 0.6), reason: 'the columns shrink by the same scale as everything');
    expect(smaller / normal, closeTo(fit.scale, 0.01));
  });

  testWidgets('a window that changes is followed at once; a very large school keeps its head and the width, and scrolls down', (t) async {
    await startShellTests(t);
    final big = await bigSchool(grades: 3, perGrade: 10);
    session.user.put('tt:view${big.school.id}', 'full');
    await pumpPage(t, big.school, TimetablePage(id: big.id), size: const Size(1280, 800));
    expect(sideways(t), closeTo(0, 0.5));
    expect(down(t), greaterThan(0), reason: 'a very large school scrolls down');
    final head = t.getTopLeft(find.byKey(const ValueKey('lesson-number')).first);
    final list = scrollables(t, AxisDirection.down).first;
    list.position.jumpTo(1500);
    await t.pump();
    expect(t.getTopLeft(find.byKey(const ValueKey('lesson-number')).first), head, reason: 'the head stays in place');
    expect(find.byKey(const ValueKey('pinned-day')), findsOneWidget, reason: 'and the day band');
    expect(sideways(t), closeTo(0, 0.5));
    t.view.physicalSize = const Size(1000, 800);
    await t.pumpAndSettle();
    expect(sideways(t), closeTo(0, 0.5));
    final box = t.getRect(find.byType(TtGrid));
    for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) {
      expect(t.getRect(find.byWidget(e.widget)).right, lessThanOrEqualTo(box.right + 0.5));
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('the person\'s own sizes (Edit) are shrunk together to fit', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', 'classes');
    session.user.put('tt:arrange:${s.id}:classes', const TtArrange(nameW: 220, rowH: 120, cols: {'480-520': 520, '520-560': 480}).encode());
    for (final size in [const Size(1920, 1080), const Size(1280, 720), const Size(1024, 600)]) {
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: hexOf(Ids.blue)), size: size);
      expect(sideways(t), closeTo(0, 0.5), reason: '$size');
      final box = t.getRect(find.byType(TtGrid));
      for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) {
        expect(t.getRect(find.byWidget(e.widget)).right, lessThanOrEqualTo(box.right + 0.5), reason: '$size');
      }
      final book = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
      final fit = fitTable(layout: classLayout(book, hexOf(Ids.blue)), width: box.width, height: box.height, textScale: 1, arrange: const TtArrange(nameW: 220, rowH: 120, cols: {'480-520': 520, '520-560': 480}));
      expect(fit.natW * fit.scale, lessThanOrEqualTo(box.width + 0.5));
      expect(fit.m.rowH, 120, reason: 'their own height is kept, shrunk with the rest');
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('when the text gets small the boxes show less (short codes, then no teacher); hover and tap give the whole lesson', (t) async {
    await startShellTests(t);
    final mid = await bigSchool(grades: 1, perGrade: 3, lessons: 12);
    session.user.put('tt:view${mid.school.id}', 'classes');
    session.user.put('tt:class${mid.school.id}', null);
    final cls = hexOf(mid.school.db.first('SELECT id FROM streams ORDER BY name LIMIT 1')!['id']);
    // room: the full names and the teachers
    await pumpPage(t, mid.school, TimetablePage(id: mid.id, stream: cls), size: const Size(1920, 1080));
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Mathematics')), findsWidgets);
    // 12 lessons in 1024: smaller, the codes take the place of the names
    await pumpPage(t, mid.school, TimetablePage(id: mid.id, stream: cls), size: const Size(1024, 700));
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Mathematics')), findsNothing);
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('MATH')), findsWidgets);
    // the whole lesson is in the hint of the box, and a tap opens it
    final hints = find.descendant(of: find.byType(TtGrid), matching: find.byType(ExHint)).evaluate().map((e) => (e.widget as ExHint).message).toList();
    expect(hints.any((m) => m.contains('Mathematics')), isTrue);
    await t.tap(find.descendant(of: find.byType(TtGrid), matching: find.text('MATH')).first);
    await t.pumpAndSettle();
    expect(find.text('Mathematics'), findsWidgets);
    expect(t.takeException(), isNull);
    // smaller still: no teacher in the box
    await t.pumpWidget(const SizedBox());
    final many = await bigSchool(grades: 3, perGrade: 3, lessons: 12);
    session.user.put('tt:view${many.school.id}', 'full');
    await pumpPage(t, many.school, TimetablePage(id: many.id), size: const Size(700, 600));
    final book = TtBook.load(many.school.db, many.id, weekdays: [1, 2, 3, 4, 5]);
    final fit = fitTable(layout: fullLayout(book), width: t.getRect(find.byType(TtGrid)).width, height: t.getRect(find.byType(TtGrid)).height, textScale: 1);
    expect(fit.scale * TtMetrics.compute(layout: fullLayout(book), width: 700, textScale: 1, phone: false, natural: true).font, lessThan(6.6), reason: 'the text is small here');
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('MATH')), findsWidgets);
    expect(find.descendant(of: find.byType(TtGrid), matching: find.textContaining('Tom')), findsNothing, reason: 'no teacher in a small box');
  });

  for (final (label, size) in [('320', const Size(320, 640)), ('390', const Size(390, 844))]) {
    testWidgets('a phone ($label) is not shrunk: days to choose from, readable columns that scroll sideways', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', null);
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: size);
      expect(sideways(t), greaterThan(0));
      expect(find.text('Mon'), findsWidgets, reason: 'the days to choose from');
      final xs = [for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) t.getCenter(find.byWidget(e.widget)).dx]..sort();
      final gaps = [for (var i = 1; i < xs.length; i++) xs[i] - xs[i - 1]].where((g) => g > 20);
      expect(gaps.every((g) => g >= 90), isTrue, reason: 'columns keep a readable width: $gaps');
      expect(t.takeException(), isNull);
    });
  }
}

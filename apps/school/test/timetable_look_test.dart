// The look of the timetable: the number of the lesson above the times (only the number, none for a break, right for classes with other bell times),
// a band for each day with a quieter band for each grade under it in every view, the grid taking exactly the width it has at every size and following
// the window, sideways scrolling only where columns would be unreadable, many rows built as they come into view, the views a person may see.
import 'package:eduxal_core/eduxal_core.dart' show ExSelect, ExSwitch;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/big_tt.dart';
import 'support/grants.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

/// The horizontal scroll of the body of the grid: how far it could scroll sideways.
double sideways(WidgetTester t) {
  final h = find.descendant(of: find.byType(TtGrid), matching: find.byType(Scrollable)).evaluate().map((e) => (e as StatefulElement).state as ScrollableState).where((s) => s.axisDirection == AxisDirection.right).toList();
  return h.map((s) => s.position.maxScrollExtent).fold<double>(0, (a, b) => a > b ? a : b);
}

void main() {
  test('the number of the lesson is above the times: only the number, none for a break, each bell time counts its own', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final lay = fullLayout(b);
    String at(int a, int e) => lay.cols.firstWhere((c) => c.starts == a && c.ends == e).number;
    // upper school: lessons 1, 2, break, 3, 4, lunch, 5
    expect([at(480, 520), at(520, 560), at(580, 620), at(620, 660), at(700, 740)], ['1', '2', '3', '4', '5']);
    expect(at(560, 580), '', reason: 'a break has no number, only its name');
    expect(at(660, 700), '');
    // the short Friday counts its own lessons, and the lower school its own
    expect([at(480, 515), at(515, 550), at(565, 600)], ['1', '2', '3']);
    expect([at(510, 545), at(545, 580), at(600, 635)], ['1', '2', '3']);
    for (final c in lay.cols) {
      expect(c.number.contains(RegExp(r'[A-Za-z]')), isFalse, reason: 'never the word Lesson');
    }
    expect(lay.cols.firstWhere((c) => !c.lesson).name, isNotNull);
  });

  testWidgets('the head of the grid shows the numbers and no word "Lesson"', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    final numbers = find.byKey(const ValueKey('lesson-number'));
    expect(numbers, findsWidgets);
    expect(find.textContaining('Lesson'), findsNothing);
    final shown = [for (final e in numbers.evaluate()) ((e.widget as Text).data!)];
    expect(shown.toSet(), containsAll(['1', '2', '3', '4', '5']));
    expect(find.text('Break'), findsWidgets, reason: 'a break shows its name in the head, turned on its side, not a number');
  });

  test('every view has the day band, then the grade band, then its classes; days down the left have no bands', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    String shape(TtLayout l) => l.lines.take(8).map((x) => switch (x.kind) { TtLineKind.day => 'D', TtLineKind.grade => 'G', TtLineKind.row => 'r' }).join();
    expect(shape(fullLayout(b)), 'DGrGrrrD');
    expect(shape(gradeLayout(b, hexOf(Ids.form4))), 'DGrrrDGr', reason: 'a grade band between the day and the classes in Grades too');
    expect(fullLayout(b).lines.where((l) => l.kind == TtLineKind.day).map((l) => l.text), ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']);
    expect(fullLayout(b).lines.where((l) => l.kind == TtLineKind.grade).map((l) => l.text).toSet(), {'Form 3', 'Form 4'});
    for (final l in [classLayout(b, hexOf(Ids.blue)), teacherLayout(b, hexOf(Ids.tom)), subjectLayout(b, hexOf(Ids.maths))]) {
      expect(l.banded, isFalse);
      expect(l.leftTitles, ['Day']);
      expect(l.rows.length, 5);
    }
    expect(classLayout(b, hexOf(Ids.blue)).rows.every((r) => r.lessons.every((x) => x.streams.contains(hexOf(Ids.blue)))), isTrue);
  });

  testWidgets('the bands are on the screen: the day, the grade under it, then the classes', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    final day = t.getTopLeft(find.text('Monday').first).dy;
    final grade = t.getTopLeft(find.text('Form 3').first).dy;
    final cls = t.getTopLeft(find.text('Red').first).dy;
    expect(day, lessThan(grade));
    expect(grade, lessThan(cls));
    expect(find.text('Form 4'), findsWidgets);
    // Grades too
    await t.tap(find.text('Grades').first);
    await t.pumpAndSettle();
    Finder inGrid(String x) => find.descendant(of: find.byType(TtGrid), matching: find.text(x)).first;
    expect(t.getTopLeft(inGrid('Monday')).dy, lessThan(t.getTopLeft(inGrid('Form 3')).dy));
    expect(t.getTopLeft(inGrid('Form 3')).dy, lessThan(t.getTopLeft(inGrid('Red')).dy));
    expect(t.takeException(), isNull);
  });

  test('metrics: the columns share exactly the width, breaks narrow, and the grid scrolls sideways only when they would be unreadable', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final lay = fullLayout(b);
    for (final w in [1920.0, 1600.0, 1280.0, 1100.0, 1024.0]) {
      final m = TtMetrics.compute(layout: lay, width: w, height: 800, textScale: 1, phone: false);
      expect(m.scrolls, isFalse, reason: 'fits at $w');
      expect(m.nameW + m.totalW, closeTo(w, 0.6), reason: 'takes exactly the width at $w');
      final lesson = [for (var i = 0; i < lay.cols.length; i++) if (lay.cols[i].lesson) m.colW[i]];
      final brk = [for (var i = 0; i < lay.cols.length; i++) if (!lay.cols[i].lesson) m.colW[i]];
      expect(lesson.every((x) => x >= TtMetrics.minLesson(phone: false, k: 1) - 0.01), isTrue);
      expect(brk.every((x) => x < lesson.first), isTrue, reason: 'breaks are narrow');
    }
    final narrow = TtMetrics.compute(layout: lay, width: 390, height: 800, textScale: 1, phone: true);
    expect(narrow.scrolls, isTrue, reason: 'a phone scrolls sideways');
    expect(narrow.colW.where((x) => x >= TtMetrics.minLesson(phone: true, k: 1)).length, greaterThan(5));
    // the wider the window the wider the columns
    final a = TtMetrics.compute(layout: lay, width: 1280, textScale: 1, phone: false), c = TtMetrics.compute(layout: lay, width: 1920, textScale: 1, phone: false);
    expect(c.lessonW, greaterThan(a.lessonW));
    expect(c.font, greaterThanOrEqualTo(a.font));
    // few columns fit even a phone
    final few = classLayout(b, hexOf(Ids.red));
    expect(few.cols.length, lessThan(8));
    // rows: few rows are not stretched without end, many keep their height
    final one = TtMetrics.compute(layout: teacherLayout(b, hexOf(Ids.ben)), width: 1280, height: 2000, textScale: 1, phone: false);
    final two = TtMetrics.compute(layout: teacherLayout(b, hexOf(Ids.ben)), width: 1280, height: 200, textScale: 1, phone: false);
    expect(one.rowH, lessThanOrEqualTo(58 * 1.5 + 0.01));
    expect(two.rowH, greaterThanOrEqualTo(58));
  });

  test('the limit: a lesson column is never narrower than it can be read; below that the grid scrolls, above it every column shares the width', () async {
    final s = await timetableSchool();
    final lay = fullLayout(TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]));
    for (final (phone, scale) in [(false, 1.0), (false, 2.0), (true, 1.0), (true, 2.0)]) {
      final k = scale > 1.6 ? 1.6 : scale;
      final min = TtMetrics.minLesson(phone: phone, k: k);
      double? firstFit;
      for (var w = 300.0; w < 4000; w += 1) {
        final m = TtMetrics.compute(layout: lay, width: w, textScale: scale, phone: phone);
        if (!m.scrolls) {
          firstFit = w;
          expect(m.lessonW, greaterThanOrEqualTo(min - 0.01), reason: 'at the first width that fits ($w)');
          expect(m.lessonW, lessThan(min + 6), reason: 'and no later than needed ($w)');
          break;
        } else {
          expect(m.lessonW, closeTo(min, 0.01), reason: 'scrolling keeps the columns readable at $w');
        }
      }
      expect(firstFit, isNotNull, reason: 'phone $phone, text $scale');
    }
  });

  for (final (label, size, shrink) in [('1920', const Size(1920, 1080), true), ('1280', const Size(1280, 800), true), ('1024', const Size(1024, 700), true)]) {
    testWidgets('on a window of $label the grid takes exactly the width and does not scroll sideways; a new width is followed', (t) async {
      await startShellTests(t);
      final big = await bigSchool(grades: 2, perGrade: 3);
      final s = big.school;
      session.user.put('tt:view${s.id}', null);
      await pumpPage(t, s, TimetablePage(id: big.id), size: size);
      expect(sideways(t), closeTo(0, 0.5));
      final box = t.getRect(find.byType(TtGrid));
      // the last time column ends at the right edge of the grid
      final last = [for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) t.getRect(find.byWidget(e.widget))].reduce((a, b) => a.right > b.right ? a : b);
      expect(box.right - last.center.dx, lessThan(130), reason: 'the columns reach the right edge');
      if (!shrink) return;
      final before = t.getCenter(find.byKey(const ValueKey('lesson-number')).last).dx;
      t.view.physicalSize = Size(size.width - 100, size.height);
      await t.pumpAndSettle();
      expect(sideways(t), closeTo(0, 0.5), reason: 'still fits after the window got narrower');
      expect(t.getCenter(find.byKey(const ValueKey('lesson-number')).last).dx, lessThan(before), reason: 'the columns followed the window');
      expect(t.takeException(), isNull);
    });
  }

  for (final (label, size, text) in [('390', const Size(390, 844), 1.0), ('320, text 2', const Size(320, 640), 2.0)]) {
    testWidgets('a phone ($label) shows one day with the lessons that scroll sideways, no overflow', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', null);
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: size, text: text);
      expect(sideways(t), greaterThan(0));
      expect(find.text('Edit'), findsNothing, reason: 'nothing of Edit on a phone');
      expect(t.takeException(), isNull);
      // the day buttons are at least 44 high
      for (final d in ['Mon', 'Tue']) {
        expect(t.getSize(find.text(d).first).height, greaterThan(10));
        final box = find.ancestor(of: find.text(d), matching: find.byType(InkWell)).first;
        expect(t.getSize(box).height, greaterThanOrEqualTo(44));
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('30 classes on six days: rows are built as they come into view, the day stays visible while scrolling, and it scrolls to the end', (t) async {
    await startShellTests(t);
    final big = await bigSchool(grades: 3, perGrade: 10);
    session.user.put('tt:view${big.school.id}', null);
    await pumpPage(t, big.school, TimetablePage(id: big.id), size: const Size(1280, 800));
    final built = find.byKey(const ValueKey('lesson-number'));
    expect(built, findsWidgets);
    // about 12 rows are in view of 204 lines: the rest is not built
    expect(find.text('Mathematics', skipOffstage: false).evaluate().length, lessThan(160));
    expect(find.byKey(const ValueKey('pinned-day')), findsNothing, reason: 'at the top the day band is itself');
    final list = find.descendant(of: find.byType(TtGrid), matching: find.byType(Scrollable)).evaluate().map((e) => (e as StatefulElement).state as ScrollableState).firstWhere((x) => x.axisDirection == AxisDirection.down);
    list.position.jumpTo(1500);
    await t.pump();
    expect(find.byKey(const ValueKey('pinned-day')), findsOneWidget);
    final pinned = (t.widget(find.byKey(const ValueKey('pinned-day'))) as Text).data!;
    expect(['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'], contains(pinned));
    list.position.jumpTo(list.position.maxScrollExtent);
    await t.pump();
    expect(find.byKey(const ValueKey('pinned-day')), findsOneWidget);
    expect((t.widget(find.byKey(const ValueKey('pinned-day'))) as Text).data, 'Friday');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the owner has five views; Classes shows one class with the days down the left, chosen like a grade', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    for (final v in ['Full', 'Grades', 'Classes', 'Teacher', 'Subject']) {
      expect(find.text(v), findsWidgets, reason: v);
    }
    await t.tap(find.text('Classes').first);
    await t.pumpAndSettle();
    expect(session.user.get('tt:view${s.id}'), 'classes');
    // the classes are chosen as the grades are
    for (final c in ['3 Red', '4 Blue', '4 Green', '4 Yellow']) {
      expect(find.text(c), findsOneWidget, reason: c);
    }
    expect(find.text('Wednesday'), findsOneWidget);
    expect(find.text('Form 4'), findsNothing, reason: 'no bands in one class');
    await t.tap(find.text('3 Red'));
    await t.pumpAndSettle();
    expect(find.text('Wednesday'), findsOneWidget);
    expect(find.text('ABC'), findsNothing, reason: 'Red has no joint lesson');
    await t.tap(find.text('4 Blue'));
    await t.pumpAndSettle();
    expect(find.text('ABC'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('a person with the whole timetable who teaches opens on their own lessons; others on what they chose', (t) async {
    await startShellTests(t);
    final s0 = await timetableSchool(owner: false);
    insertRow(s0.db, 'teachers', {'user': bytesOf(meHex), 'created': now0});
    insertRow(s0.db, 'staff', {'user': bytesOf(meHex), 'title': 'Teacher', 'status': 0, 'created': now0, 'updated': now0});
    s0.db.execute('UPDATE allocations SET teacher = ? WHERE teacher = ? AND member IS NULL', [bytesOf(meHex), Ids.tina]);
    final s = holding(s0, [('slots', 'view', null)]);
    session.user.put('tt:view${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    expect(find.byType(ExSelect<String>), findsOneWidget, reason: 'the teacher chooser is there: the Teacher view');
    expect(find.text('English'), findsOneWidget, reason: 'their own lessons');
    expect(find.text('Mathematics'), findsNothing);
    // having chosen another view, that is kept
    await t.tap(find.text('Classes').first);
    await t.pumpAndSettle();
    expect(find.byType(ExSelect<String>), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final (label, size, text) in [('320 text 2', const Size(320, 640), 2.0), ('390', const Size(390, 844), 1.0), ('1024 text 2', const Size(1024, 700), 2.0), ('1280', const Size(1280, 800), 1.0), ('1920', const Size(1920, 1080), 1.0)]) {
    testWidgets('all five views at $label: no overflow, with Edit on where there is Edit', (t) async {
      await startShellTests(t);
      final big = await bigSchool(grades: 2, perGrade: 6);
      final s = big.school;
      for (final k in ['full', 'grades', 'classes', 'teacher', 'subject']) {
        session.user.put('tt:view${s.id}', k);
        await pumpPage(t, s, TimetablePage(key: ValueKey('$label$k'), id: big.id), size: size, text: text);
        expect(t.takeException(), isNull, reason: '$k at $label');
        if (find.text('Edit').evaluate().isNotEmpty) {
          await t.tap(find.byType(ExSwitch));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$k at $label with Edit on');
        }
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('weeks A and B side by side, the colour switch and the plain look keep working', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    final english = s.db.value('SELECT id FROM allocations WHERE stream = ? AND subject = ?', [Ids.blue, Ids.english]);
    final u0 = s.db.value('SELECT period FROM slots WHERE timetable = ? AND day = 1 AND allocation IN (SELECT id FROM allocations WHERE stream = ? AND subject = ?)', [Ids.tt, Ids.blue, Ids.maths]);
    s.db.execute('UPDATE slots SET week = 1 WHERE timetable = ? AND day = 1 AND allocation IN (SELECT id FROM allocations WHERE stream = ? AND subject = ?)', [Ids.tt, Ids.blue, Ids.maths]);
    insertRow(s.db, 'slots', {'id': bid(0x3000), 'timetable': Ids.tt, 'day': 1, 'period': u0, 'span': 1, 'week': 2, 'allocation': english});
    session.user.put('tt:view${s.id}', 'classes');
    session.user.put('tt:colour${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: hexOf(Ids.blue)), size: const Size(1400, 900));
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.text('English'), findsWidgets);
    final maths = t.getRect(find.text('Mathematics').first), eng = t.getRect(find.text('English').first);
    expect(maths.top == eng.top, isFalse, reason: 'two weeks at one time stand one above the other, each in its own lane');
    expect(t.widget<TtGrid>(find.byType(TtGrid)).colour, isTrue);
    await t.tap(find.byTooltip('Plain'));
    await t.pumpAndSettle();
    expect(t.widget<TtGrid>(find.byType(TtGrid)).colour, isFalse);
    expect(session.user.get('tt:colour${s.id}'), 'plain');
    await t.tap(find.byTooltip('Colour'));
    await t.pumpAndSettle();
    expect(t.widget<TtGrid>(find.byType(TtGrid)).colour, isTrue);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

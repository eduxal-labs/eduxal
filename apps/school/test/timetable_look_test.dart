// The look of the timetable: the number of the lesson above the times (only the number, none for a break, right for classes with other bell times),
// a band for each day with a quieter band for each grade under it in every view, the whole table shrunk as one to fit the window (never sideways, down only for
// a very large school) and following the window, many rows built as they come into view, the views a person may see.
import 'package:eduxal_core/eduxal_core.dart' show ExSelect, ExSwitch;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_arrange.dart';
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

  test('metrics: the table has a normal size (columns, breaks narrow, rows) that does not depend on the window, and a phone still scrolls sideways', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final lay = fullLayout(b);
    final a = TtMetrics.compute(layout: lay, width: 1280, textScale: 1, phone: false, natural: true);
    final c = TtMetrics.compute(layout: lay, width: 1920, textScale: 1, phone: false, natural: true);
    expect(c.lessonW, a.lessonW, reason: 'not stretched with the window');
    expect(c.font, a.font);
    expect(a.scrolls, isFalse);
    final lesson = [for (var i = 0; i < lay.cols.length; i++) if (lay.cols[i].lesson) a.colW[i]];
    final brk = [for (var i = 0; i < lay.cols.length; i++) if (!lay.cols[i].lesson) a.colW[i]];
    expect(lesson.every((x) => x == TtMetrics.normalLesson), isTrue);
    expect(brk.every((x) => x < lesson.first), isTrue, reason: 'breaks are narrow');
    final narrow = TtMetrics.compute(layout: lay, width: 390, height: 800, textScale: 1, phone: true);
    expect(narrow.scrolls, isTrue, reason: 'a phone scrolls sideways');
    expect(narrow.colW.where((x) => x >= TtMetrics.minLesson(phone: true, k: 1)).length, greaterThan(5));
    // few columns fit even a phone
    final few = classLayout(b, hexOf(Ids.red));
    expect(few.cols.length, lessThan(8));
    // rows have their normal height, the same for one row or many
    final one = TtMetrics.compute(layout: teacherLayout(b, hexOf(Ids.ben)), width: 1280, textScale: 1, phone: false, natural: true);
    final many = TtMetrics.compute(layout: lay, width: 1280, textScale: 1, phone: false, natural: true);
    expect(one.rowH, many.rowH);
  });

  test('the fit: the whole table is made smaller as one until it fits the width and the height; with more room it keeps its normal size', () async {
    final s = await timetableSchool();
    final lay = fullLayout(TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]));
    final nat = fitTable(layout: lay, width: 100000, height: 100000, textScale: 1);
    expect(nat.scale, 1, reason: 'room to spare: the normal size');
    expect(nat.scrollsDown, isFalse);
    expect(fitTable(layout: lay, width: nat.natW + 300, height: nat.natH + 300, textScale: 1).scale, 1, reason: 'not stretched');
    // narrower: the width fits exactly, in proportion
    final w = fitTable(layout: lay, width: nat.natW * 0.8, height: 100000, textScale: 1);
    expect(w.scale, closeTo(0.8, 1e-9));
    expect(w.natW * w.scale, closeTo(nat.natW * 0.8, 1e-6));
    // shorter: the height fits too
    final h = fitTable(layout: lay, width: 100000, height: nat.natH * 0.75, textScale: 1);
    expect(h.scale, closeTo(0.75, 1e-9));
    expect(h.scrollsDown, isFalse);
    // both: the smaller of the two
    final both = fitTable(layout: lay, width: nat.natW * 0.9, height: nat.natH * 0.7, textScale: 1);
    expect(both.scale, closeTo(0.7, 1e-9));
    // too short to read: the height is given up, the width still fits (at its normal size if the width allows), and it scrolls down
    final tiny = fitTable(layout: lay, width: nat.natW * 0.9, height: nat.natH * 0.2, textScale: 1);
    expect(tiny.scale, closeTo(0.9, 1e-9));
    expect(tiny.scrollsDown, isTrue);
    expect(fitTable(layout: lay, width: nat.natW + 50, height: nat.natH * 0.2, textScale: 1).scale, 1);
    // too narrow even for that: the width fits, nothing scrolls sideways
    final slim = fitTable(layout: lay, width: nat.natW * 0.3, height: 100000, textScale: 1);
    expect(slim.natW * slim.scale, closeTo(nat.natW * 0.3, 0.01), reason: 'the width fits exactly');
    expect(slim.scale, closeTo(0.3, 0.03));
    expect(slim.scrollsDown, isFalse);
    // a person's own sizes are shrunk together to fit in the same way
    final mine = fitTable(layout: lay, width: 1000, height: 100000, textScale: 1, arrange: const TtArrange(nameW: 200, rowH: 90, cols: {'480-520': 400}));
    expect(mine.natW, greaterThan(nat.natW));
    expect(mine.natW * mine.scale, lessThanOrEqualTo(1000.001));
    expect(mine.m.rowH, 90);
  });

  for (final (label, size) in [('1920', const Size(1920, 1080)), ('1280', const Size(1280, 800)), ('1024', const Size(1024, 700)), ('900', const Size(900, 700))]) {
    testWidgets('on a window of $label the table does not scroll sideways and fills no more than it needs; a new width is followed', (t) async {
      await startShellTests(t);
      final big = await bigSchool(grades: 2, perGrade: 3, lessons: 12);
      final s = big.school;
      final first = hexOf(s.db.first('SELECT id FROM streams ORDER BY name LIMIT 1')!['id']);
      await pumpPage(t, s, TimetablePage(id: big.id, stream: first), size: size);
      expect(sideways(t), closeTo(0, 0.5));
      final box = t.getRect(find.byType(TtGrid));
      // the last time column ends inside the grid
      final last = [for (final e in find.byKey(const ValueKey('lesson-number')).evaluate()) t.getRect(find.byWidget(e.widget))].reduce((a, b) => a.right > b.right ? a : b);
      expect(last.right, lessThanOrEqualTo(box.right + 0.5), reason: 'the columns end inside the grid');
      if (size.width < 1000) return;
      final before = t.getCenter(find.byKey(const ValueKey('lesson-number')).last).dx;
      t.view.physicalSize = Size(size.width * 0.65, size.height);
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
        final box = find.ancestor(of: find.text(d), matching: find.byType(GestureDetector)).first;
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

  testWidgets('the owner has four views; Grades has the grades at the left and All with each class at the right, All at first', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    session.user.put('tt:view${s.id}', null);
    await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    for (final v in ['Full', 'Grades', 'Teachers', 'Subjects']) {
      expect(find.text(v), findsWidgets, reason: v);
    }
    expect(find.text('Classes'), findsNothing, reason: 'the Classes view is gone');
    await t.tap(find.text('Grades').first);
    await t.pumpAndSettle();
    expect(session.user.get('tt:view${s.id}'), 'grades');
    final grades = find.byKey(const ValueKey('tt-grades')), streams = find.byKey(const ValueKey('tt-streams'));
    Finder inStreams(String x) => find.descendant(of: streams, matching: find.text(x));
    // the first grade is Form 3 with one class: no class tabs; Form 4 has three
    expect(streams, findsNothing);
    await t.tap(find.descendant(of: grades, matching: find.text('Form 4')));
    await t.pumpAndSettle();
    // the grades at the left, the classes of the chosen grade at the right of the same line
    expect(t.getTopLeft(grades).dy, closeTo(t.getTopLeft(streams).dy, 1));
    expect(t.getTopRight(grades).dx, lessThan(t.getTopLeft(streams).dx));
    expect(t.getTopRight(streams).dx, greaterThan(1280 - 40 - 4), reason: 'on the opposite side');
    for (final c in ['All', 'Blue', 'Green', 'Yellow']) {
      expect(inStreams(c), findsOneWidget, reason: c);
    }
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Blue')), findsWidgets, reason: 'All shows the grade with its classes');
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Green')), findsWidgets);
    await t.tap(inStreams('Blue'));
    await t.pumpAndSettle();
    expect(find.text('Wednesday'), findsOneWidget, reason: 'a class is its week, the days down the left');
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Green')), findsNothing);
    expect(find.text('ABC'), findsWidgets);
    await t.tap(inStreams('All'));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Green')), findsWidgets);
    // another grade: back to All
    await t.tap(inStreams('Yellow'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: grades, matching: find.text('Form 3')));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Red')), findsWidgets);
    expect(find.descendant(of: find.byType(TtGrid), matching: find.text('Yellow')), findsNothing);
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
    expect(find.byKey(const ValueKey('tt-filter-grade')), findsOneWidget, reason: 'the Teachers view has its filters');
    expect(find.text('English'), findsOneWidget, reason: 'their own lessons');
    expect(find.text('Mathematics'), findsNothing);
    // having chosen another view, that is kept
    await t.tap(find.text('Grades').first);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tt-filter-grade')), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final (label, size, text) in [('320 text 2', const Size(320, 640), 2.0), ('390', const Size(390, 844), 1.0), ('1024 text 2', const Size(1024, 700), 2.0), ('1280', const Size(1280, 800), 1.0), ('1920', const Size(1920, 1080), 1.0)]) {
    testWidgets('all four views at $label: no overflow, with Edit on where there is Edit', (t) async {
      await startShellTests(t);
      final big = await bigSchool(grades: 2, perGrade: 6);
      final s = big.school;
      for (final k in ['full', 'grades', 'teacher', 'subject']) {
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

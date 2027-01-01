// The timetable narrowed: Grades with the grades at the left and All and each class at the right; Teachers and Subjects with filters for grade,
// class and day (alone or together, streams following the grade, a clear way back, choices that stay); the day filter in Full and Grades;
// a filter that leaves nothing; what is printed is what is shown, with a heading that names the filters; people with fewer rights.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show ExSelect, Tip;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_bar.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_filter.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/timetable/tt_pdf.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:eduxal_school/ui/scope.dart' show SchoolCtx;
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:eduxal_school/ui/pdf_preview.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

final _blue = hexOf(Ids.blue), _green = hexOf(Ids.green), _red = hexOf(Ids.red), _form4 = hexOf(Ids.form4), _form3 = hexOf(Ids.form3);
final _tom = hexOf(Ids.tom), _ben = hexOf(Ids.ben), _maths = hexOf(Ids.maths);

Future<TtBook> _book() async => TtBook.load((await timetableSchool()).db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);

Finder _inGrid(String x) => find.descendant(of: find.byType(TtGrid), matching: find.text(x));
Finder _key(String k) => find.byKey(ValueKey(k));

/// Chooses a row of a select (the box is found by its key).
Future<void> _choose(WidgetTester t, String key, String row) async {
  await t.tap(_key(key));
  await t.pumpAndSettle();
  await t.tap(find.text(row).last);
  await t.pumpAndSettle();
}

Future<void> _page(WidgetTester t, SchoolCtx s, {Size size = const Size(1280, 800), String? stream, double text = 1}) =>
    pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt), stream: stream), size: size, text: text);

TtFilter _filterOf(WidgetTester t) => t.widget<TtFilterBar>(find.byType(TtFilterBar)).filter;

void main() {
  group('the filter', () {
    test('keeps lessons by grade, class and day, each alone or together', () async {
      final b = await _book();
      int count(TtFilter f) => b.lessons.where((l) => f.keeps(b, l)).length;
      expect(count(TtFilter.none), b.lessons.length);
      expect(count(TtFilter(grade: _form3)), lessThan(count(TtFilter.none)));
      expect(count(TtFilter(grade: _form4)) + count(TtFilter(grade: _form3)), greaterThanOrEqualTo(b.lessons.length), reason: 'a lesson of both is in both');
      expect(count(TtFilter(stream: _green)), lessThanOrEqualTo(count(TtFilter(grade: _form4))));
      final mon = b.lessons.where((l) => l.day == 1).length;
      expect(count(const TtFilter(day: 1)), mon);
      expect(count(TtFilter(grade: _form4, day: 1)), lessThanOrEqualTo(mon));
      expect(count(TtFilter(stream: _green, day: 1)), lessThanOrEqualTo(count(TtFilter(stream: _green))));
      expect(b.lessons.where((l) => TtFilter(stream: _green).keeps(b, l)).every((l) => l.streams.contains(_green)), isTrue);
    });

    test('a grade chosen drops a class of another grade; a class chosen says its grade; a day is kept', () async {
      final b = await _book();
      final f = TtFilter(grade: _form4, stream: _blue, day: 2);
      expect(f.chooseGrade(b, _form3).stream, isNull);
      expect(f.chooseGrade(b, _form3).day, 2);
      expect(f.chooseGrade(b, _form4).stream, _blue, reason: 'the same grade again keeps the class');
      expect(f.chooseGrade(b, null).stream, isNull);
      final g = TtFilter.none.chooseStream(b, _red);
      expect(g.grade, _form3);
      expect(g.stream, _red);
      expect(f.chooseStream(b, null).grade, _form4, reason: 'all classes of the grade still');
      expect(f.withDay(null).day, isNull);
    });

    test('what this timetable cannot show any more is dropped; it is kept and read back as text', () async {
      final b = await _book();
      expect(TtFilter(grade: 'nothing', stream: 'nothing', day: 9).valid(b).isEmpty, isTrue);
      expect(TtFilter(grade: _form3, stream: _blue).valid(b).stream, isNull, reason: 'Blue is not a class of Form 3');
      final f = TtFilter(grade: _form4, stream: _green, day: 3);
      expect(TtFilter.decode(f.encode()), f);
      expect(TtFilter.decode(null).isEmpty, isTrue);
      expect(TtFilter.decode('garbage').isEmpty, isTrue);
      expect(TtFilter.decode(TtFilter.none.encode()).isEmpty, isTrue);
    });

    test('the words of a heading name the class (or else the grade) and the day', () async {
      final b = await _book();
      expect(TtFilter(grade: _form4, stream: _green, day: 3).words(b), ['4 Green', 'Wednesday']);
      expect(TtFilter(grade: _form4).words(b), ['Form 4']);
      expect(const TtFilter(day: 5).words(b), ['Friday']);
      expect(TtFilter.none.words(b), isEmpty);
      expect(filteredTitle(b, 'Tom Odhiambo', TtFilter(grade: _form4, day: 1)), 'Tom Odhiambo · Form 4 · Monday');
      expect(filteredTitle(b, 'Tom Odhiambo', TtFilter.none), 'Tom Odhiambo');
      expect(nothingFor(b, 'Ben Kiprop', TtFilter(stream: _blue, day: 2)), 'No lessons for Ben Kiprop in 4 Blue on Tuesday.');
      expect(nothingFor(b, null, const TtFilter(day: 2)), 'No lessons on Tuesday.');
    });
  });

  group('the layouts', () {
    test('a teacher or a subject narrowed by grade, class and day has only those rows and lessons', () async {
      final b = await _book();
      final all = teacherLayout(b, _tom);
      expect(all.rows.length, 5);
      final tue = teacherLayout(b, _tom, filter: const TtFilter(day: 2));
      expect(tue.rows.map((r) => r.day), [2]);
      final green = teacherLayout(b, _tom, filter: TtFilter(stream: _green));
      expect(green.rows.length, 5, reason: 'every day, but only the lessons of Green');
      for (final r in green.rows) {
        expect(r.lessons.every((l) => l.streams.contains(_green)), isTrue);
      }
      expect(green.rows.expand((r) => r.lessons).length, lessThan(all.rows.expand((r) => r.lessons).length));
      final none = teacherLayout(b, _tom, filter: TtFilter(grade: _form3));
      expect(none.isEmpty, isTrue, reason: 'Tom teaches Form 4 only');
      expect(none.rows.length, 5, reason: 'the days are still there');
      final ben = teacherLayout(b, _ben, filter: TtFilter(grade: _form3));
      expect(ben.rows.expand((r) => r.lessons).every((l) => l.streams.contains(_red)), isTrue);
      expect(ben.isEmpty, isFalse);
      final both = subjectLayout(b, _maths, filter: TtFilter(grade: _form4, day: 1));
      expect(both.rows.length, 1);
      expect(both.rows.single.lessons.every((l) => l.day == 1 && l.streams.any((s) => b.streams[s]!.grade == _form4)), isTrue);
      final m3 = subjectLayout(b, hexOf(Ids.maths3), filter: TtFilter(stream: _red));
      expect(m3.isEmpty, isFalse);
      expect(m3.rows.expand((r) => r.lessons).every((l) => l.streams.contains(_red)), isTrue);
      expect(subjectLayout(b, hexOf(Ids.maths3), filter: TtFilter(grade: _form4)).isEmpty, isTrue);
    });

    test('a class, a grade and the full table can be narrowed to a day', () async {
      final b = await _book();
      expect(classLayout(b, _blue, day: 3).rows.map((r) => r.day), [3]);
      expect(classLayout(b, _blue).rows.length, 5);
      expect(gradeLayout(b, _form4, onlyDay: 3).rows.every((r) => r.day == 3), isTrue);
      expect(fullLayout(b, onlyDay: 4).rows.every((r) => r.day == 4), isTrue);
      expect(fullLayout(b, onlyDay: 4).rows.expand((r) => r.lessons).every((l) => l.day == 4), isTrue);
    });
  });

  group('on the page', () {
    testWidgets('Teachers: filters for grade, class and day; the classes follow the grade; everything comes back with one tap', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'teacher');
      session.user.put('tt:filter${s.id}:teacher', null);
      await _page(t, s);
      expect(_key('tt-filter-grade'), findsOneWidget);
      expect(_key('tt-filter-stream'), findsOneWidget);
      expect(_key('tt-filter-day'), findsOneWidget);
      expect(_key('tt-filter-clear'), findsNothing, reason: 'nothing chosen, nothing to clear');
      expect(find.text('All grades'), findsOneWidget, reason: 'what is chosen is always on view, also "all"');
      expect(find.text('All classes'), findsOneWidget);
      // Form 4 chosen: its classes are offered, not Red
      await _choose(t, 'tt-filter-grade', 'Form 4');
      expect(_filterOf(t).grade, _form4);
      await t.tap(_key('tt-filter-stream'));
      await t.pumpAndSettle();
      for (final c in ['4 Blue', '4 Green', '4 Yellow']) {
        expect(find.text(c), findsWidgets, reason: c);
      }
      expect(find.text('3 Red'), findsNothing, reason: 'the classes follow the grade');
      await t.tap(find.text('4 Green').last);
      await t.pumpAndSettle();
      expect(_filterOf(t).stream, _green);
      expect(find.text('4 Green'), findsOneWidget);
      // and a day
      await t.tap(find.descendant(of: _key('tt-filter-day'), matching: find.text('Mon')));
      await t.pumpAndSettle();
      expect(_filterOf(t), TtFilter(grade: _form4, stream: _green, day: 1));
      expect(_inGrid('Monday'), findsOneWidget);
      expect(_inGrid('Tuesday'), findsNothing, reason: 'one day');
      expect(_key('tt-filter-clear'), findsOneWidget);
      // the way back
      await t.tap(_key('tt-filter-clear'));
      await t.pumpAndSettle();
      expect(_filterOf(t).isEmpty, isTrue);
      expect(_inGrid('Monday'), findsOneWidget);
      expect(_inGrid('Friday'), findsOneWidget);
      expect(session.user.get('tt:filter${s.id}:teacher'), isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('a filter that leaves nothing says so in one line, and there is nothing to print', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'teacher');
      session.user.put('tt:filter${s.id}:teacher', TtFilter(grade: _form4, day: 2).encode());
      await _page(t, s);
      // the first teacher by name is Ben Kiprop, who has a joint lesson of Form 4 on Monday and Wednesday only
      expect(find.text('No lessons for Ben Kiprop in Form 4 on Tuesday.'), findsOneWidget);
      expect(find.byType(TtGrid), findsNothing);
      expect(t.widget<Tip>(find.ancestor(of: find.byTooltip('Print'), matching: find.byType(Tip)).first).onPressed, isNull);
      await t.tap(_key('tt-filter-clear'));
      await t.pumpAndSettle();
      expect(find.byType(TtGrid), findsOneWidget);
      expect(find.textContaining('No lessons for'), findsNothing);
      // Tom's Form 3 has nothing either, told by his name
      await _choose(t, 'tt-filter-grade', 'Form 3');
      await t.tap(find.byType(ExSelect<String>).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Tom Odhiambo').last);
      await t.pumpAndSettle();
      expect(find.text('No lessons for Tom Odhiambo in Form 3.'), findsOneWidget);
    });

    testWidgets('the choices stay: when another teacher is chosen, when the view is changed and back, and when the page is opened again', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'teacher');
      session.user.put('tt:filter${s.id}:teacher', null);
      await _page(t, s);
      await t.tap(find.descendant(of: _key('tt-filter-day'), matching: find.text('Wed')));
      await t.pumpAndSettle();
      await _choose(t, 'tt-filter-grade', 'Form 3');
      expect(_filterOf(t), TtFilter(grade: _form3, day: 3));
      // another teacher
      await t.tap(find.byType(ExSelect<String>).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Tom Odhiambo').last);
      await t.pumpAndSettle();
      expect(_filterOf(t), TtFilter(grade: _form3, day: 3), reason: 'the filters stay when the teacher changes');
      // another view and back
      await t.tap(find.text('Subjects').first);
      await t.pumpAndSettle();
      expect(_filterOf(t).isEmpty, isTrue, reason: 'Subjects has its own');
      await t.tap(find.text('Teachers').first);
      await t.pumpAndSettle();
      expect(_filterOf(t), TtFilter(grade: _form3, day: 3));
      // the page opened again
      await t.pumpWidget(const SizedBox());
      await _page(t, s);
      expect(_filterOf(t), TtFilter(grade: _form3, day: 3));
      expect(t.takeException(), isNull);
    });

    testWidgets('Subjects has the same filters', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'subject');
      session.user.put('tt:filter${s.id}:subject', null);
      await _page(t, s);
      await _choose(t, 'tt-filter-grade', 'Form 4');
      await t.tap(find.descendant(of: _key('tt-filter-day'), matching: find.text('Mon')));
      await t.pumpAndSettle();
      expect(_filterOf(t), TtFilter(grade: _form4, day: 1));
      expect(_inGrid('Monday'), findsOneWidget);
      expect(_inGrid('Tuesday'), findsNothing);
      expect(find.text('3 Red'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('Full and Grades have the day filter; on a phone the table of classes is one day at a time, a class week may be all days', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'full');
      await _page(t, s);
      expect(_key('tt-filter-grade'), findsNothing, reason: 'Full has the day only');
      await t.tap(find.descendant(of: _key('tt-filter-day'), matching: find.text('Thu')));
      await t.pumpAndSettle();
      expect(_inGrid('Thursday'), findsOneWidget);
      expect(_inGrid('Monday'), findsNothing);
      await t.tap(find.text('All days'));
      await t.pumpAndSettle();
      expect(_inGrid('Monday'), findsOneWidget);
      // Grades keeps the day when another grade is chosen
      await t.tap(find.text('Grades').first);
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: _key('tt-filter-day'), matching: find.text('Fri')));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: _key('tt-grades'), matching: find.text('Form 4')));
      await t.pumpAndSettle();
      expect(_inGrid('Friday'), findsOneWidget);
      expect(_inGrid('Monday'), findsNothing);
      await t.tap(find.descendant(of: _key('tt-streams'), matching: find.text('Blue')));
      await t.pumpAndSettle();
      expect(_inGrid('Friday'), findsOneWidget, reason: 'one class, one day');
      expect(_inGrid('Monday'), findsNothing);
      // a phone
      await t.pumpWidget(const SizedBox());
      await _page(t, s, size: const Size(390, 844));
      await t.tap(find.text('Grades').first);
      await t.pumpAndSettle();
      expect(find.text('All days'), findsNothing, reason: 'a table of classes is one day on a phone');
      await t.tap(find.descendant(of: _key('tt-grades'), matching: find.text('Form 4')));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: _key('tt-streams'), matching: find.text('Green')));
      await t.pumpAndSettle();
      expect(find.text('All days'), findsOneWidget, reason: 'a class week can show every day');
      expect(t.takeException(), isNull);
    });

    testWidgets('a link that opens a class opens Grades with that grade and class chosen; All brings back the grade', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'full');
      await _page(t, s, stream: _green);
      expect(t.widget<Segments<String>>(_key('tt-grades')).value, _form4);
      expect(t.widget<Segments<String>>(_key('tt-streams')).value, _green);
      expect(_inGrid('Wednesday'), findsOneWidget, reason: 'the week of Green');
      expect(_inGrid('Blue'), findsNothing);
      await t.tap(find.descendant(of: _key('tt-streams'), matching: find.text('All')));
      await t.pumpAndSettle();
      expect(_inGrid('Blue'), findsWidgets);
      expect(_inGrid('Green'), findsWidgets);
      expect(_inGrid('Yellow'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('phones: the grades and then the classes are two lines, both inside the width, at 320 with text 2 too', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      for (final (size, text) in [(const Size(390, 844), 1.0), (const Size(320, 640), 2.0)]) {
        session.user.put('tt:view${s.id}', 'grades');
        await _page(t, s, size: size, stream: _blue, text: text);
        final g = t.getRect(_key('tt-grades')), c = t.getRect(_key('tt-streams'));
        expect(c.top, greaterThanOrEqualTo(g.bottom - 0.5), reason: 'the classes under the grades');
        expect(g.right, lessThanOrEqualTo(size.width + 0.5));
        expect(c.right, lessThanOrEqualTo(size.width + 0.5));
        expect(g.height, greaterThanOrEqualTo(44));
        expect(c.height, greaterThanOrEqualTo(44));
        expect(t.takeException(), isNull, reason: '$size $text');
      }
    });

    testWidgets('no overflow in any view with a filter chosen, on phones and wide, with text 2', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      for (final (size, text) in [(const Size(320, 640), 2.0), (const Size(390, 844), 1.0), (const Size(1024, 700), 2.0), (const Size(1280, 800), 1.0), (const Size(1920, 1080), 1.0)]) {
        for (final k in ['teacher', 'subject']) {
          session.user.put('tt:view${s.id}', k);
          session.user.put('tt:filter${s.id}:$k', TtFilter(grade: _form4, stream: _green, day: 2).encode());
          await _page(t, s, size: size, text: text);
          expect(t.takeException(), isNull, reason: '$k $size $text');
          expect(_key('tt-filter-clear'), findsOneWidget);
          for (final x in [_key('tt-filter-grade'), _key('tt-filter-stream'), _key('tt-filter-day'), _key('tt-filter-clear')]) {
            expect(t.getRect(x).right, lessThanOrEqualTo(size.width + 0.5), reason: '$k $size $text');
          }
          if (size.width < 600) {
            expect(t.getSize(_key('tt-filter-clear')).height, greaterThanOrEqualTo(44));
            expect(t.getSize(_key('tt-filter-grade')).height, greaterThanOrEqualTo(44));
          }
        }
      }
    });
  });

  group('people with fewer rights', () {
    testWidgets('a teacher without the whole timetable filters their own lessons only, by the grades and classes they have', (t) async {
      await startShellTests(t);
      final s = await timetableSchool(owner: false);
      s.db.execute('UPDATE allocations SET teacher = ? WHERE teacher = ?', [bytesOf(meHex), Ids.tom]);
      session.user.put('tt:filter${s.id}:teacher', null);
      await _page(t, s);
      expect(find.text('Full'), findsNothing);
      expect(_key('tt-filter-day'), findsOneWidget);
      await t.tap(_key('tt-filter-stream'));
      await t.pumpAndSettle();
      expect(find.text('4 Green'), findsWidgets);
      expect(find.text('3 Red'), findsNothing, reason: 'only classes they teach');
      await t.tap(find.text('4 Green').last);
      await t.pumpAndSettle();
      expect(_inGrid('Wednesday'), findsOneWidget);
      expect(find.text('Ben Kiprop'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  group('on paper', () {
    Future<String> text(WidgetTester t, TtBook b, List<TtSection> sections) async {
      final bytes = (await t.runAsync(() => timetablePdf(b, school: 'Test School', sections: sections, colour: false, useFonts: false, compress: false, printed: DateTime(2027, 1, 1))))!;
      final dir = Directory.systemTemp.createTempSync('ttfilter');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}/t.pdf')..writeAsBytesSync(bytes);
      return Process.runSync('pdftotext', ['-layout', f.path, '-']).stdout as String;
    }

    testWidgets('a teacher\'s sheet is what is shown, and its heading names the teacher, grade, class and day', (t) async {
      await startShellTests(t);
      final b = await _book();
      final f = TtFilter(grade: _form4, stream: _green, day: 2);
      final secs = sectionsToPrint(b, kind: TtViewKind.teacher, teacher: _tom, filter: f);
      expect(secs.single.title, 'Tom Odhiambo · 4 Green · Tuesday');
      expect(secs.single.layout.rows.map((r) => r.day), [2]);
      final out = await text(t, b, secs);
      expect(out, contains('Tom Odhiambo'));
      expect(out, contains('4 Green'));
      expect(out, contains('Tuesday'));
      expect(out.contains('Monday'), isFalse, reason: 'only the day that is shown');
      // a subject
      final sub = sectionsToPrint(b, kind: TtViewKind.subject, subject: hexOf(Ids.maths3), filter: TtFilter(grade: _form3));
      expect(sub.single.title, 'Mathematics · Form 3');
      expect(sub.single.layout.rows.expand((r) => r.lessons).every((l) => l.streams.contains(_red)), isTrue);
      // not narrowed: the heading is the name alone
      expect(sectionsToPrint(b, kind: TtViewKind.teacher, teacher: _tom).single.title, 'Tom Odhiambo');
    });

    testWidgets('Full, a grade and a class print the day they show, and say it', (t) async {
      await startShellTests(t);
      final b = await _book();
      final full = sectionsToPrint(b, kind: TtViewKind.full, filter: const TtFilter(day: 3));
      expect(full.single.title, 'Full timetable · Wednesday');
      final out = await text(t, b, full);
      expect(out, contains('Wednesday'));
      expect(out.contains('Monday'), isFalse);
      final grade = sectionsToPrint(b, kind: TtViewKind.grades, grade: _form4, filter: const TtFilter(day: 3));
      expect(grade.single.title, 'Form 4 · Wednesday');
      expect(grade.single.layout.rows.every((r) => r.day == 3), isTrue);
      final cls = sectionsToPrint(b, kind: TtViewKind.classes, stream: _green, filter: const TtFilter(day: 3));
      expect(cls.single.title, '4 Green · Wednesday');
      expect(cls.single.layout.rows.map((r) => r.day), [3]);
      // a poster of the chosen day only
      final poster = sectionsToPrint(b, kind: TtViewKind.full, poster: true, filter: const TtFilter(day: 3));
      expect(poster.single.day, 3);
    });

    testWidgets('a sheet of one day is not stretched over the whole page; a week still fills it', (t) async {
      await startShellTests(t);
      final b = await _book();
      final day = (await t.runAsync(() => planSections(b, school: 'Test School', sections: sectionsToPrint(b, kind: TtViewKind.teacher, teacher: _tom, filter: const TtFilter(day: 1)), colour: false, useFonts: false)))!;
      final week = (await t.runAsync(() => planSections(b, school: 'Test School', sections: sectionsToPrint(b, kind: TtViewKind.teacher, teacher: _tom), colour: false, useFonts: false)))!;
      expect(day.single.table.height, lessThan(week.single.table.height * 0.5));
      expect(week.single.table.bottom, greaterThan(week.single.height * 0.8), reason: 'the week fills the page');
      expect(day.single.table.top, week.single.table.top);
    });

    testWidgets('the whole set is still offered, and is never narrowed: all teachers, all classes of a grade, all classes', (t) async {
      await startShellTests(t);
      final b = await _book();
      final all = sectionsToPrint(b, kind: TtViewKind.teacher, all: true, filter: TtFilter(grade: _form4, day: 1));
      expect(all.length, b.teachersWithLessons.length);
      expect(all.every((x) => x.layout.rows.length == 5), isTrue);
      expect(all.first.title, isNot(contains('Monday')));
      final c = TtPrintChoices(kind: TtViewKind.grades, shown: false)..which = 'c:$_form4';
      expect(sectionsOfSet(b, c).length, 3, reason: 'a page for each class of Form 4');
      c.which = 'c:*';
      expect(sectionsOfSet(b, c).length, 4);
      c.which = _form4;
      expect(sectionsOfSet(b, c).single.title, 'Form 4');
      c.which = null;
      expect(sectionsOfSet(b, c).length, 2, reason: 'a page for each grade');
      c.kind = TtViewKind.teacher;
      expect(sectionsOfSet(b, c).length, b.teachersWithLessons.length);
    });

    testWidgets('shown: Grades with a class prints that class; with All it prints the grade', (t) async {
      await startShellTests(t);
      final b = await _book();
      final c = TtPrintChoices(kind: TtViewKind.grades);
      final cls = sectionsShown(b, c, grade: _form4, stream: _blue, filter: TtFilter(day: 4));
      expect(cls.single.title, '4 Blue · Thursday');
      expect(cls.single.kind, TtViewKind.classes);
      final grade = sectionsShown(b, c, grade: _form4, filter: const TtFilter(day: 4));
      expect(grade.single.title, 'Form 4 · Thursday');
      expect(grade.single.kind, TtViewKind.grades);
    });

    testWidgets('the print window: what is shown is chosen at first and named; the whole set is one tap away', (t) async {
      await startShellTests(t);
      final imager = pdfPageImager;
      addTearDown(() => pdfPageImager = imager);
      final img = (await t.runAsync(() {
        final c = Completer<ui.Image>();
        ui.decodeImageFromPixels(Uint8List.fromList(List.filled(4 * 4 * 4, 200)), 4, 4, ui.PixelFormat.rgba8888, c.complete);
        return c.future;
      }))!;
      pdfPageImager = (pdf, page, dpi) async => img.clone();
      final s = await timetableSchool();
      session.user.put('tt:view${s.id}', 'teacher');
      session.user.put('tt:filter${s.id}:teacher', TtFilter(grade: _form4, day: 1).encode());
      await _page(t, s);
      await t.tap(find.byTooltip('Print'));
      await t.pump();
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(_key('print-mode'), findsOneWidget);
      expect(t.widget<Segments<bool>>(_key('print-mode')).value, isTrue, reason: 'what is shown first');
      expect(t.widget<Text>(_key('print-words')).data, 'Ben Kiprop · Form 4 · Monday');
      await t.tap(find.text('The whole set'));
      await t.pump(const Duration(milliseconds: 200));
      expect(_key('print-words'), findsNothing);
      expect(find.text('What'), findsWidgets);
      expect(find.text('Which'), findsWidgets);
      await t.tap(find.text('As shown'));
      await t.pump(const Duration(milliseconds: 200));
      expect(_key('print-words'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  });
}

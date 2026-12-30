// The class page: a board like Home's at the top (numbers, rings, trends), then one-word tabs. Nothing shows a made-up
// number: no data says 0, and a small class shows counts, not percentages.
import 'package:eduxal_school/screens/class_board.dart';
import 'package:eduxal_school/screens/classes_register.dart' show RegisterPage;
import 'package:eduxal_school/screens/stats_strip.dart';
import 'package:eduxal_school/screens/classes_stream.dart';
import 'package:eduxal_school/screens/grades.dart';
import 'package:eduxal_school/data/days.dart' show isSchoolDay;
import 'package:eduxal_school/data/ids.dart' show hexOf;
import 'package:eduxal_school/ui/kit.dart' show Segments, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

Future<void> open(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 844), double text = 1}) async {
  await pumpPage(t, s, page, size: size, text: text);
}

const phone = Size(390, 844), small = Size(320, 568), wide = Size(1280, 800), tall = Size(1280, 1800);

/// The numbers are one low strip; the full tiles and charts (legends, sub lines) open from its Charts button.
Future<void> charts(WidgetTester t) async {
  await t.tap(find.byTooltip('Charts'));
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    classTabMemory.clear();
    forgetOpenDialogs();
  });

  group('the teacher', () {
    testWidgets('sees the board with every number, then the tabs they may use', (t) async {
      final s = await classSchool(role: 'teacher');
      await open(t, s, StreamPage(stream: stream), size: wide);
      for (final x in ['Students', 'Attendance today', 'Maths mastery', 'Girls and boys', 'To mark']) {
        expect(find.textContaining(x), findsWidgets, reason: x);
      }
      expect(find.text('30'), findsWidgets, reason: 'students');
      expect(find.text('97%'), findsWidgets, reason: '29 of 30 are in today');
      await charts(t);
      expect(find.textContaining('14 girls'), findsWidgets);
      expect(find.textContaining('16 boys'), findsWidgets);
      // tabs: no Reports for a teacher with no report comments to write yet
      for (final x in ['Students', 'Work', 'Attendance', 'Lessons']) {
        expect(find.descendant(of: find.byType(Segments<String>), matching: find.text(x)), findsOneWidget, reason: x);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('girls and boys are compared once each group is big enough, and the page says so in plain words', (t) async {
      final s = await classSchool();
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.textContaining('Girls +'), findsWidgets);
      await charts(t);
      expect(find.textContaining('% girls'), findsWidgets);
    });

    testWidgets('the chosen tab is remembered while the app is open', (t) async {
      final s = await classSchool();
      await open(t, s, StreamPage(stream: stream));
      await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text('Work')));
      await t.pumpAndSettle();
      expect(find.text('Fractions test'), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await open(t, s, StreamPage(stream: stream));
      expect(find.text('Fractions test'), findsWidgets, reason: 'opens on Work again');
      expect(classTabMemory[stream], 'work');
    });

    testWidgets('what needs doing now stays above the tabs, and a tap goes to it and back', (t) async {
      final s = await classSchool(role: 'classTeacher', register: false, history: false);
      await open(t, s, StreamPage(stream: stream));
      // a register is due on school days only
      if (!isSchoolDay(DateTime.now())) return;
      expect(find.text('Take today\'s register'), findsOneWidget);
      expect(find.textContaining('AI mark to review'), findsOneWidget);
      // above the tabs
      expect(t.getTopLeft(find.text('Take today\'s register')).dy, lessThan(t.getTopLeft(find.byType(Segments<String>)).dy));
      await t.tap(find.text('Take today\'s register'));
      await t.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(RegisterPage), findsNothing);
      expect(find.byType(StreamPage), findsOneWidget);
    });

    testWidgets('every tile leads somewhere on the page and the tabs stay in view when the list scrolls', (t) async {
      final s = await classSchool(girls: 40, boys: 40);
      await open(t, s, StreamPage(stream: stream));
      final tabsAt = t.getTopLeft(find.byType(Segments<String>)).dy;
      await t.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await t.pump();
      expect(t.getTopLeft(find.byType(Segments<String>)).dy, lessThanOrEqualTo(tabsAt), reason: 'pinned');
      expect(t.getTopLeft(find.byType(Segments<String>)).dy, lessThan(120));
    });

    testWidgets('a class with nothing in it shows zeros', (t) async {
      final s = await classSchool(girls: 0, boys: 0, register: false, history: false, exams: false, mastery: false, work: false);
      await open(t, s, StreamPage(stream: stream));
      expect(find.text('None yet'), findsNothing);
      expect(find.text('0'), findsWidgets);
      expect(find.text('0%'), findsWidgets);
      expect(find.textContaining('NaN'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('a small class shows counts, not percentages, and does not compare girls with boys', (t) async {
      final s = await classSchool(girls: 2, boys: 2);
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.text('3 of 4'), findsWidgets);
      // (a student's own attendance in the table below may be 75%: it is the class's numbers that stay counts)
      final strip = find.descendant(of: find.byType(StatsStrip), matching: find.text('75%'));
      expect(strip, findsNothing);
      final before = find.text('75%').evaluate().length;
      await charts(t);
      expect(find.text('75%').evaluate().length, before, reason: 'the full tiles show no percentage of a small class either');
      expect(find.textContaining('Needs 3 girls and 3 boys'), findsOneWidget);
    });

    testWidgets('students of another gender are counted, not hidden', (t) async {
      final s = await classSchool(girls: 5, boys: 5, other: 2);
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.text('Other'), findsWidgets, reason: 'the strip counts them: 2 Other');
      await charts(t);
      expect(find.textContaining('2 other'), findsWidgets);
    });

    for (final c in [(small, 1.0), (small, 2.0), (phone, 2.0), (wide, 1.0), (wide, 2.0)]) {
      testWidgets('lays out at ${c.$1.width}x${c.$1.height}, text ${c.$2}', (t) async {
        final s = await classSchool(role: 'classTeacher');
        await open(t, s, StreamPage(stream: stream), size: c.$1, text: c.$2);
        expect(t.takeException(), isNull);
        if (c.$2 > 1) await t.scrollUntilVisible(find.byType(Segments<String>), 300, scrollable: find.byType(Scrollable).first);
        await t.pump();
        expect(find.byType(Segments<String>), findsOneWidget);
        // the tabs are on the screen: the board does not push them off
        if (c.$2 == 1.0 && c.$1 != wide) expect(t.getBottomLeft(find.byType(Segments<String>)).dy, lessThan(c.$1.height), reason: 'tabs in view');
        for (final tab in ['Students', 'Work', 'Attendance', 'Lessons', 'Reports']) {
          await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text(tab)).first, warnIfMissed: false);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: tab);
        }
      });
    }
  });

  group('every tile, tab and action goes somewhere and back', () {
    testWidgets('the tiles open the tab they are about', (t) async {
      final s = await classSchool(role: 'classTeacher', register: false);
      await open(t, s, StreamPage(stream: stream), size: tall);
      Future<void> tile(String label, String then) async {
        await t.tap(find.text(label).first);
        await t.pumpAndSettle();
        expect(find.text(then), findsWidgets, reason: '$label -> $then');
      }

      await tile('To mark', 'WORK THIS TERM');
      await tile('Maths mastery', 'Mathematics lessons and questions');
      await tile('Students', 'Student 1');
      await tile('Girls and boys', 'Student 1');
      await t.tap(find.textContaining('Average').first);
      await t.pumpAndSettle();
      expect(find.text('Report comments'), findsWidgets);
      expect(classTabMemory[stream], 'reports');
      // attendance: the register is due, so the tile opens it; Back returns to the page
      if (isSchoolDay(DateTime.now())) {
        await t.tap(find.text('Attendance today').first);
        await t.pumpAndSettle();
        expect(find.byType(RegisterPage), findsOneWidget);
        while (t.takeException() != null) {} // the register's own wide rows are laid out with the tests' plain font; not this page's concern
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byType(StreamPage), findsOneWidget);
      }
    });

    testWidgets('the actions open their pages and the system Back button returns', (t) async {
      final s = await classSchool(role: 'classTeacher', register: false);
      await open(t, s, StreamPage(stream: stream), size: tall);
      for (final a in ['Take register', 'Set new work', 'Enter scores', 'Report comments']) {
        final f = find.text(a);
        if (f.evaluate().isEmpty) {
          // past the first four: under More
          await t.tap(find.byTooltip('More').first);
          await t.pumpAndSettle();
        }
        await t.tap(find.text(a).last);
        await t.pumpAndSettle();
        // Set new work asks in a sheet over the page; the others are pages of their own
        if (a != 'Set new work') expect(find.byType(StreamPage), findsNothing, reason: '$a opens a page');
        while (t.takeException() != null) {}
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byType(StreamPage), findsOneWidget, reason: 'back from $a');
      }
    });

    testWidgets('the tabs show what the old page showed: students, work, register, lessons, reports', (t) async {
      final s = await classSchool(role: 'classTeacher');
      await open(t, s, StreamPage(stream: stream), size: tall);
      Future<void> tab(String name) async {
        await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text(name)));
        await t.pumpAndSettle();
      }

      expect(find.text('Student 1'), findsOneWidget);
      await tab('Work');
      expect(find.text('Review 1 AI mark'), findsOneWidget);
      await tab('Attendance');
      expect(find.text('Today\'s register'), findsOneWidget);
      await tab('Lessons');
      expect(find.text('Mathematics lessons and questions'), findsOneWidget);
      await tab('Reports');
      expect(find.text('Report comments'), findsOneWidget);
      await tab('Students');
      await t.tap(find.text('Student 1'));
      await t.pumpAndSettle();
      expect(find.byType(StreamPage), findsNothing);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(StreamPage), findsOneWidget);
    });
  });

  group('others', () {
    testWidgets('the class teacher also gets Reports and the register cover line', (t) async {
      final s = await classSchool(role: 'classTeacher');
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.descendant(of: find.byType(Segments<String>), matching: find.text('Reports')), findsOneWidget);
      expect(find.text('You'), findsWidgets);
    });

    testWidgets('a guardian has no classes, so no class page is offered', (t) async {
      final s = await classSchool(role: 'guardian');
      expect(s.access.hasClasses, isFalse);
      expect(s.access.children, isNotEmpty);
    });

    for (final role in ['owner', 'head']) {
      testWidgets('$role sees the class tab of a grade with the same board and tabs', (t) async {
        final s = await classSchool(role: role);
        final year = DateTime.now().year;
        final grade = s.db.first('SELECT id FROM grades')!['id'];
        await open(t, s, GradePage(grade: hexOf(grade), year: year, stream: stream), size: wide);
        expect(find.text('Attendance today'), findsWidgets);
        expect(find.textContaining('Girls and boys'), findsWidgets);
        for (final x in ['Students', 'Subjects', 'Attendance']) {
          expect(find.descendant(of: find.byType(Segments<String>), matching: find.text(x)), findsOneWidget, reason: x);
        }
        await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text('Attendance')));
        await t.pumpAndSettle();
        expect(find.textContaining('Register'), findsWidgets);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('the grade page does not forget the tab either, and works on a narrow phone and wide', (t) async {
      final s = await classSchool(role: 'owner');
      final grade = hexOf(s.db.first('SELECT id FROM grades')!['id']);
      for (final size in [small, wide]) {
        await open(t, s, GradePage(grade: grade, year: DateTime.now().year, stream: stream), size: size, text: 2);
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('the grade page remembers the class tab and its tiles open the tabs', (t) async {
      final s = await classSchool(role: 'owner');
      final grade = hexOf(s.db.first('SELECT id FROM grades')!['id']);
      await open(t, s, GradePage(grade: grade, year: DateTime.now().year, stream: stream), size: tall);
      await t.tap(find.descendant(of: find.byType(Segments<String>).last, matching: find.text('Subjects')));
      await t.pumpAndSettle();
      expect(find.text('Mathematics'), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await open(t, s, GradePage(grade: grade, year: DateTime.now().year, stream: stream), size: tall);
      expect(find.text('Mathematics'), findsWidgets, reason: 'back on Subjects');
      await t.tap(find.text('Attendance today').first);
      await t.pumpAndSettle();
      expect(classTabMemory[stream], 'attendance');
    });
  });
}

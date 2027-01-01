// The class and student pages: the class teacher as the first figure, the class's Exams tab and report cards, and the one student page
// with its seven tabs (words where they fit, icons where they do not), rights, empty tabs, and the split of the work.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/exams/results/student_results.dart';
import 'package:eduxal_school/screens/class_board.dart' show classTabMemory;
import 'package:eduxal_school/screens/class_exams.dart';
import 'package:eduxal_school/screens/class_teacher.dart';
import 'package:eduxal_school/screens/classes.dart' as classes;
import 'package:eduxal_school/screens/classes_stream.dart';
import 'package:eduxal_school/screens/grades.dart';
import 'package:eduxal_school/screens/office.dart' as office;
import 'package:eduxal_school/screens/class_reports.dart' show ClassReportsPage;
import 'package:eduxal_school/screens/student_page.dart';
import 'package:eduxal_school/screens/student_tabs.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments, forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'support/class_pages_school.dart';
import 'support/class_school.dart' show cid, stream;
import 'support/harness.dart' show pumpPage;

const phone = Size(390, 844), small = Size(320, 640), wide = Size(1280, 900), desk = Size(1024, 768);
final amina = kidHex(0);

Future<void> open(WidgetTester t, SchoolCtx s, Widget page, {Size size = phone, double text = 1}) => pumpPage(t, s, page, size: size, text: text);

Future<void> tab(WidgetTester t, String name) async {
  final icons = find.byKey(const Key('student-tabs-icons'));
  final f = icons.evaluate().isNotEmpty ? find.descendant(of: icons, matching: find.byTooltip(name)) : find.descendant(of: find.byType(Segments<String>), matching: find.text(name));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    classTabMemory.clear();
    studentTabMemory.clear();
    forgetOpenDialogs();
  });

  group('the student page', () {
    for (final (label, size) in [('phone', phone), ('narrow phone', small), ('1024', desk), ('wide', wide)]) {
      testWidgets('has the seven tabs, and each one leads to its data ($label)', (t) async {
        final s = await richSchool();
        await open(t, s, StudentPage(student: amina), size: size);
        expect(find.text('Amina Achieng'), findsWidgets);
        expect(find.text('7 Blue · admission 2040'), findsOneWidget);
        final words = size.width >= 1000;
        expect(find.byKey(const Key('student-tabs-icons')), words ? findsNothing : findsOneWidget, reason: 'words where they fit, icons where they do not');
        // the overview: what needs attention, the few figures, and what the old pages had
        expect(find.textContaining('not in the app yet'), findsOneWidget);
        expect(find.text('Asthma'), findsOneWidget);
        expect(find.textContaining('Fever'), findsOneWidget);
        expect(find.text('Midterm'), findsOneWidget, reason: 'the last exam');
        for (final (name, expected) in [
          ('Guardians', ['Jane Achieng', 'Peter Hussein']),
          ('Subjects', ['Mathematics', 'English', 'Tabitha Wanjiku']),
          ('Exams', ['Midterm', 'Opener']),
          ('Assessments', ['Fractions check', 'Decimals quiz']),
          ('Assignments', ['Ratio assignment']),
          ('Homework', ['Revision homework', 'Reading homework']),
          ('Overview', ['Asthma']),
        ]) {
          await tab(t, name);
          for (final x in expected) {
            expect(find.textContaining(x), findsWidgets, reason: '$name: $x');
          }
          expect(t.takeException(), isNull, reason: name);
        }
      });
    }

    testWidgets('on a phone the tabs are icons with a tooltip and a name for screen readers, each at least 44 wide and tall, and the open tab is named', (t) async {
      final s = await richSchool();
      final sem = t.ensureSemantics();
      await open(t, s, StudentPage(student: amina), size: small, text: 2);
      final bar = find.byKey(const Key('student-tabs-icons'));
      expect(bar, findsOneWidget);
      for (final name in ['Overview', 'Guardians', 'Subjects', 'Exams', 'Assessments', 'Assignments', 'Homework']) {
        final f = find.descendant(of: bar, matching: find.byTooltip(name));
        expect(f, findsOneWidget, reason: name);
        expect(t.getSize(f).width, greaterThanOrEqualTo(44), reason: name);
        expect(t.getSize(f).height, greaterThanOrEqualTo(44), reason: name);
        expect(find.bySemanticsLabel(name), findsWidgets, reason: name);
      }
      await t.drag(find.byType(CustomScrollView), const Offset(0, -700));
      await t.pumpAndSettle();
      expect(find.text('Overview'), findsOneWidget, reason: 'the open tab is named');
      await tab(t, 'Homework');
      await t.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await t.pumpAndSettle();
      expect(find.text('Homework'), findsWidgets);
      expect(t.takeException(), isNull);
      sem.dispose();
    });

    testWidgets('no tab overflows at 320 wide with text twice as large, on any of the seven', (t) async {
      final s = await richSchool(grants: [('guardians', 'link'), ('guardians', 'flags'), ('guardians', 'unlink')]);
      await open(t, s, StudentPage(student: amina), size: small, text: 2);
      for (final name in ['Overview', 'Guardians', 'Subjects', 'Exams', 'Assessments', 'Assignments', 'Homework']) {
        await tab(t, name);
        expect(t.takeException(), isNull, reason: name);
      }
      await open(t, s, StudentPage(student: amina, tab: 'overview'), size: const Size(390, 844), text: 2);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    testWidgets('a teacher sees the page with what they teach (mastery of their subject), and is told when the student is their own child', (t) async {
      final s = await richSchool(role: 'teacher');
      await open(t, s, StudentPage(student: amina, stream: stream));
      expect(find.text('Maths mastery'), findsOneWidget);
      expect(find.text('Asthma'), findsOneWidget, reason: 'the health note the school let this device keep');
      expect(find.textContaining('your child'), findsNothing);
      s.db.execute('INSERT INTO guardians (student, user, kind, "primary", fees, pickup, created, updated) VALUES (?, ?, 0, 0, 0, 0, 1, 1)', [kid(2), bytesOf('0a0a0a0a0a0a0a0a0a0a0a0a')]);
      s.db.touch({'guardians'});
      await open(t, holdingOnly(s, [('registers', 'take'), ('students', 'view')]), StudentPage(student: kidHex(2), stream: stream));
      expect(find.textContaining('each edit is noted for the head'), findsOneWidget);
    });

    testWidgets('the words are used when they fit, and the name of the tab is not repeated', (t) async {
      final s = await richSchool();
      await open(t, s, StudentPage(student: amina), size: wide);
      for (final x in ['Overview', 'Guardians', 'Subjects', 'Exams', 'Assessments', 'Assignments', 'Homework']) {
        expect(find.descendant(of: find.byType(Segments<String>), matching: find.text(x)), findsOneWidget, reason: x);
      }
      expect(find.text('Overview'), findsOneWidget);
    });

    testWidgets('a tab loads only when it is opened, and the page comes back on the tab it was left on', (t) async {
      final s = await richSchool();
      await open(t, s, StudentPage(student: amina));
      expect(find.byType(OverviewTab), findsOneWidget);
      for (final w in [find.byType(GuardiansTab), find.byType(SubjectsTab), find.byType(ExamsTab), find.byType(WorkTab), find.byType(StudentExams)]) {
        expect(w, findsNothing, reason: 'not built yet');
      }
      await tab(t, 'Homework');
      expect(find.byType(WorkTab), findsOneWidget);
      expect(find.byType(OverviewTab), findsNothing);
      // away and back: the same student opens on Homework
      await open(t, s, const SizedBox());
      await open(t, s, StudentPage(student: amina));
      expect(find.byType(WorkTab), findsOneWidget);
      // another student has his own memory
      await open(t, s, StudentPage(student: kidHex(5)));
      expect(find.byType(OverviewTab), findsOneWidget);
    });

    testWidgets('the work is split: every piece is in one tab only, with its mark, state and date, and opens', (t) async {
      final s = await richSchool(role: 'classTeacher');
      await open(t, s, StudentPage(student: kidHex(1), tab: 'assessments'), size: wide);
      expect(find.text('Fractions check'), findsOneWidget);
      expect(find.text('Decimals quiz'), findsOneWidget);
      expect(find.text('Ratio assignment'), findsNothing);
      expect(find.textContaining(' of 20'), findsWidgets, reason: 'the mark out of the total');
      await tab(t, 'Assignments');
      expect(find.text('Ratio assignment'), findsOneWidget);
      expect(find.text('Revision homework'), findsNothing);
      await tab(t, 'Homework');
      expect(find.text('Revision homework'), findsOneWidget);
      expect(find.text('Reading homework'), findsOneWidget);
      expect(find.text('Fractions check'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('a student with nothing says so in one line, with the button that adds when the person teaches the class', (t) async {
      final s = await richSchool(role: 'teacher');
      s.db.execute('DELETE FROM assessments');
      s.db.execute('DELETE FROM homeworks');
      s.db.touch({'assessments', 'homeworks'});
      for (final (name, words) in [('Assessments', 'No assessments yet.'), ('Assignments', 'No assignments yet.'), ('Homework', 'No homework yet.')]) {
        await open(t, s, StudentPage(student: amina));
        await tab(t, name);
        expect(find.text(words), findsOneWidget, reason: name);
        expect(find.text('Set new work'), findsOneWidget, reason: '$name: the teacher may add');
      }
      // someone who teaches nothing here has the line and no button
      final plain = await richSchool(role: 'head');
      plain.db.execute('DELETE FROM assessments');
      plain.db.touch({'assessments'});
      studentTabMemory.clear();
      await open(t, plain, StudentPage(student: amina, tab: 'assessments'));
      expect(find.text('No assessments yet.'), findsOneWidget);
      expect(find.text('Set new work'), findsNothing);
    });

    testWidgets('guardians: relation, a phone to call, who pays, joined or invited, add and edit', (t) async {
      final s = await richSchool(grants: [('guardians', 'link'), ('guardians', 'flags'), ('guardians', 'unlink')]);
      await open(t, s, StudentPage(student: amina, tab: 'guardians'));
      expect(find.text('Jane Achieng'), findsOneWidget);
      expect(find.text('Joined'), findsOneWidget);
      expect(find.text('Invited'), findsOneWidget, reason: 'the second guardian has not joined');
      expect(find.text('Main contact'), findsOneWidget);
      expect(find.text('Pays fees'), findsOneWidget);
      expect(find.text('May collect'), findsOneWidget);
      expect(find.textContaining('Mother'), findsOneWidget);
      expect(find.textContaining('Father'), findsOneWidget);
      expect(find.byTooltip('Call Jane'), findsOneWidget);
      expect(find.byTooltip('Invite a guardian'), findsOneWidget);
      expect(t.getSize(find.byTooltip('Call Jane')).height, greaterThanOrEqualTo(44));
      // someone who may not change guardians sees them, with neither the add nor the menu
      final plain = holdingOnly(s, [('students', 'view'), ('guardians', 'list')]);
      await open(t, plain, StudentPage(student: amina, tab: 'guardians'));
      expect(find.text('Jane Achieng'), findsOneWidget);
      expect(find.byTooltip('Invite a guardian'), findsNothing);
      expect(find.byTooltip('More'), findsNothing);
      expect(find.byTooltip('Call Jane'), findsOneWidget);
    });

    testWidgets('a student with no guardian: one line and the invite button, only for those who may', (t) async {
      final s = await richSchool(grants: [('guardians', 'link')], guardians: false);
      await open(t, s, StudentPage(student: amina, tab: 'guardians'));
      expect(find.textContaining('No guardian yet'), findsWidgets);
      expect(find.text('Invite a guardian'), findsOneWidget);
      final plain = holdingOnly(s, [('students', 'view')]);
      await open(t, plain, StudentPage(student: amina, tab: 'guardians'));
      expect(find.text('Invite a guardian'), findsNothing);
    });

    testWidgets('what the person may do is what shows: an owner has every action, a teacher with no rights has none to use', (t) async {
      final owner = await richSchool();
      await open(t, owner, StudentPage(student: amina), size: wide);
      for (final x in ['Call', 'Edit', 'Move class', 'ID']) {
        expect(find.text(x), findsOneWidget, reason: x);
      }
      await t.tap(find.byTooltip('More'));
      await t.pumpAndSettle();
      for (final x in ['Status', 'Delete']) {
        expect(find.text(x), findsOneWidget, reason: x);
      }
      await t.tapAt(const Offset(4, 4));
      await t.pumpAndSettle();
      await open(t, holdingOnly(owner, [('students', 'view')]), StudentPage(student: amina), size: wide);
      await t.pumpAndSettle();
      for (final x in ['Edit', 'Move class', 'ID', 'Status', 'Delete', 'Add a photo']) {
        expect(find.text(x), findsNothing, reason: 'nobody sees a button they may not use: $x');
      }
      expect(find.byTooltip('More'), findsNothing);
    });

    testWidgets('the old places open this one page, and a link can ask for a tab', (t) async {
      final s = await richSchool();
      await open(t, s, Builder(builder: (c) => Column(children: [GestureDetector(onTap: () => classes.openStudent(c, amina, stream: stream), child: const Text('a')), GestureDetector(onTap: () => office.openStudent(c, amina), child: const Text('b'))])));
      await t.tap(find.text('a'));
      await t.pumpAndSettle();
      expect(find.byType(StudentPage), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('b'));
      await t.pumpAndSettle();
      expect(find.byType(StudentPage), findsOneWidget);
    });

    testWidgets('a student who left every class has a page too, with a line in Subjects and a way to place them', (t) async {
      final s = await richSchool();
      s.db.execute('UPDATE placements SET "left" = 1 WHERE student = ?', [kid(3)]);
      s.db.touch({'placements'});
      await open(t, s, StudentPage(student: kidHex(3), tab: 'subjects'));
      expect(find.textContaining('Not in a class'), findsWidgets);
      expect(find.text('Place in a class'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });

  group('the class page', () {
    testWidgets('the class teacher is the first figure: picture and name, and a tap for those who may opens the choice', (t) async {
      final s = await richSchool();
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.byKey(const Key('class-teacher')), findsOneWidget);
      expect(find.text('Tabitha Wanjiku'), findsOneWidget);
      expect(find.text('Class teacher'), findsOneWidget);
      final first = t.getTopLeft(find.byKey(const Key('class-teacher'))).dx;
      expect(first, lessThan(t.getTopLeft(find.text('Students').first).dx + 1), reason: 'before every other figure');
      expect(first, lessThan(t.getTopLeft(find.text('Attendance today').first).dx));
      await t.tap(find.byKey(const Key('class-teacher')));
      await t.pumpAndSettle();
      expect(find.text('Change the class teacher'), findsOneWidget);
      expect(find.text('Open their page'), findsOneWidget);
    });

    testWidgets('no class teacher: a + for those who may give the role, and nothing to press for others', (t) async {
      final s = await richSchool(guardians: false);
      s.db.execute('DELETE FROM relations');
      s.db.touch({'relations'});
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.text('Choose'), findsOneWidget);
      expect(find.text('Class teacher'), findsOneWidget);
      await t.tap(find.byKey(const Key('class-teacher')));
      await t.pumpAndSettle();
      expect(find.text('Search teachers'), findsOneWidget);
      await t.tap(find.text('Tabitha Wanjiku'));
      await t.pumpAndSettle();
      expect(classTeachersOf(s.db, stream).map((h) => h.name), ['Tabitha Wanjiku']);
      // someone who may not
      final plain = holdingOnly(s, [('students', 'view')]);
      s.db.execute('DELETE FROM relations');
      s.db.touch({'relations'});
      await open(t, plain, StreamPage(stream: stream), size: wide);
      expect(find.text('Not chosen'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('the person who is the class teacher sees "You"', (t) async {
      final s = await richSchool(role: 'classTeacher');
      await open(t, s, StreamPage(stream: stream), size: wide);
      expect(find.text('You'), findsWidgets);
    });

    for (final (label, size) in [('phone', phone), ('narrow phone, text 2', small), ('wide', wide)]) {
      testWidgets('the Exams tab: this term\'s exams of the class with dates, state, progress and mean; report cards; no overflow ($label)', (t) async {
        final s = await richSchool();
        final text = label.contains('text 2') ? 2.0 : 1.0;
        await open(t, s, GradePage(grade: hexOf(cid(10)), year: DateTime.now().year, stream: stream), size: size, text: text);
        final exams = find.descendant(of: find.byType(Segments<String>), matching: find.text('Exams')).first;
        await t.ensureVisible(exams);
        await t.pumpAndSettle();
        await t.tap(exams);
        await t.pumpAndSettle();
        if (size.height < 700) {
          // the narrow phone at text size 2 has the head, and the tab bar under it, first: the list is a scroll away
          await t.drag(find.byType(CustomScrollView).first, const Offset(0, 900));
          await t.pumpAndSettle();
          await t.drag(find.byType(CustomScrollView).first, const Offset(0, -380));
          await t.pumpAndSettle();
        }
        expect(find.text('Opener'), findsWidgets);
        expect(find.text('Midterm'), findsWidgets);
        expect(find.textContaining('30 of 30 have marks'), findsWidgets);
        expect(find.textContaining('ean 55%'), findsOneWidget, reason: 'beside the name, or under it on a small screen');
        expect(find.textContaining('ean 61%'), findsOneWidget);
        expect(find.text('REPORT CARDS'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('an exam opens the exam page for this class alone; a report card opens the class reports', (t) async {
      final s = await richSchool();
      await open(t, s, StreamPage(stream: stream), size: wide);
      await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text('Exams')));
      await t.pumpAndSettle();
      await t.tap(find.text('Midterm').first);
      await t.pumpAndSettle();
      final page = t.widget<ExamGradePage>(find.byType(ExamGradePage));
      expect(page.exam, hexOf(cid(51)));
      expect(page.grade, hexOf(cid(10)));
      expect(page.stream, stream);
      expect(page.only, isTrue);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Opener').last);
      await t.pumpAndSettle();
      expect(find.byType(ClassReportsPage), findsOneWidget);
    });

    testWidgets('the grade page lists the report cards of its classes, and the list of exams of a class is only this term\'s and only the exams it sits', (t) async {
      final s = await richSchool();
      await open(t, s, GradePage(grade: hexOf(cid(10)), year: DateTime.now().year), size: wide);
      expect(find.textContaining('report cards'), findsWidgets);
      expect(find.text('7 Blue'), findsWidgets);
      await t.tap(find.text('7 Blue').first);
      await t.pumpAndSettle();
      expect(find.byType(ClassReportsPage), findsOneWidget);
      // an exam of another grade, and one of another term, are not the class's
      s.db.execute("INSERT INTO grades (id, curriculum, name, position) VALUES (?, ?, 'Grade 8', 8)", [cid(11), cid(1)]);
      s.db.execute("INSERT INTO subjects (id, grade, name, position) VALUES (?, ?, 'Maths 8', 1)", [cid(35), cid(11)]);
      s.db.execute("INSERT INTO exams (id, name, term, starts, ends, status, staff, created, updated) VALUES (?, 'Grade 8 only', ?, 1, 2, 1, ?, 1, 1)", [cid(90), cid(2), cid(3)]);
      s.db.execute("INSERT INTO papers (id, exam, grade, subject, marks) VALUES (?, ?, ?, ?, 100)", [cid(91), cid(90), cid(11), cid(35)]);
      s.db.execute("INSERT INTO terms (id, year, number, name, starts, ends, created) VALUES (?, 2020, 1, 'Old', 1, 2, 1)", [cid(92)]);
      s.db.execute("INSERT INTO exams (id, name, term, starts, ends, status, staff, created, updated) VALUES (?, 'Long ago', ?, 1, 2, 1, ?, 1, 1)", [cid(93), cid(92), cid(3)]);
      expect(classExams(s.db, stream).map((e) => e.name), ['Opener', 'Midterm']);
    });

    testWidgets('a class with no exam says so in a line; 600 students are counted at once', (t) async {
      final s = await richSchool();
      s.db.execute('DELETE FROM exams');
      s.db.execute('DELETE FROM reports');
      s.db.touch({'exams', 'reports'});
      await open(t, s, StreamPage(stream: stream), size: wide);
      await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text('Exams')));
      await t.pumpAndSettle();
      expect(find.textContaining('No exam this term is for 7 Blue yet.'), findsOneWidget);
      // very large: 600 students, many exams
      final now = DateTime.now().millisecondsSinceEpoch;
      for (var i = 0; i < 570; i++) {
        s.db.execute("INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, ?, 1, 0, ?, ?)", [cid(5000 + i), 'Extra $i', 9000 + i, now, now]);
        s.db.execute('INSERT INTO placements (stream, student, joined) VALUES (?, ?, ?)', [cid(20), cid(5000 + i), now]);
      }
      for (var e = 0; e < 12; e++) {
        s.db.execute("INSERT INTO exams (id, name, term, starts, ends, status, staff, created, updated) VALUES (?, ?, ?, ?, ?, 1, ?, 1, 1)", [cid(6000 + e), 'Exam $e', cid(2), now, now, cid(3)]);
        s.db.execute("INSERT INTO papers (id, exam, grade, subject, marks) VALUES (?, ?, ?, ?, 100)", [cid(6100 + e), cid(6000 + e), cid(10), cid(30)]);
      }
      final watch = Stopwatch()..start();
      final list = classExams(s.db, stream);
      expect(list.length, 12);
      expect(list.first.size, 600);
      expect(watch.elapsedMilliseconds, lessThan(3000));
    });
  });
}

// Each new page opened the way a person gets there, by tapping through the menu: People > Students > a student, and Academics > Grades >
// a grade > a class > its Exams tab (and back with the system Back button).
import 'package:eduxal_school/screens/class_exams.dart';
import 'package:eduxal_school/screens/grades.dart' show GradePage;
import 'package:eduxal_school/screens/office_students.dart' show StudentsArea;
import 'package:eduxal_school/screens/student_page.dart';
import 'package:eduxal_school/screens/student_tabs.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

Future<void> follow(WidgetTester t, String key) async {
  School.of(t.element(find.byType(Scaffold).first)).openSection(key);
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

const owner = Who('owner on the staff', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

void main() {
  setUp(studentTabMemory.clear);
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('People > Students > a student opens the one student page, and Back returns ($label)', (t) async {
      final s = schoolOf(owner, full: true);
      await pumpShell(t, s.id, size: size);
      await follow(t, 'students');
      expect(find.byType(StudentsArea), findsOneWidget);
      await t.tap(find.text('Student 1').first);
      await t.pumpAndSettle();
      expect(find.byType(StudentPage), findsOneWidget);
      expect(find.text('Student 1'), findsWidgets);
      expect(find.byType(OverviewTab), findsOneWidget);
      // every tab opens from here
      final icons = find.byKey(const Key('student-tabs-icons'));
      for (final name in ['Guardians', 'Subjects', 'Exams', 'Assessments', 'Assignments', 'Homework']) {
        final f = icons.evaluate().isNotEmpty ? find.descendant(of: icons, matching: find.byTooltip(name)) : find.descendant(of: find.byType(Segments<String>), matching: find.text(name));
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: name);
      }
      await systemBack(t);
      expect(find.byType(StudentPage), findsNothing);
      // (on a wide screen Back from a page opened from a list leaves the list's place too, as it always did)
      if (size.width < 600) expect(find.byType(StudentsArea), findsOneWidget);
    });

    shellTest('Academics > Grades > a grade > a class > Exams, and a student of the class ($label)', (t) async {
      final s = schoolOf(owner, full: true);
      await pumpShell(t, s.id, size: size);
      await follow(t, 'grades');
      await t.tap(find.text('Grade 7').first);
      await t.pumpAndSettle();
      expect(find.byType(GradePage), findsOneWidget);
      await t.tap(find.descendant(of: find.byType(Segments<String>).first, matching: find.text('Blue')));
      await t.pumpAndSettle();
      expect(find.text('Class teacher'), findsWidgets, reason: 'the class teacher is the first figure');
      await t.tap(find.descendant(of: find.byType(Segments<String>).last, matching: find.text('Exams')));
      await t.pumpAndSettle();
      expect(find.byType(ClassExamsTab), findsOneWidget);
      await t.tap(find.descendant(of: find.byType(Segments<String>).last, matching: find.text('Students')));
      await t.pumpAndSettle();
      await t.tap(find.text('Student 2').first);
      await t.pumpAndSettle();
      expect(find.byType(StudentPage), findsOneWidget);
      await systemBack(t);
      expect(find.byType(StudentPage), findsNothing);
      if (size.width < 600) {
        expect(find.byType(GradePage), findsOneWidget);
        await systemBack(t);
        expect(find.byType(GradePage), findsNothing);
      }
    });
  }
}

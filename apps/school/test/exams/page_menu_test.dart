// The way through the menu to the exam pages, on a phone and on a wide screen: Academics, the term, Exams, the two tabs, an exam, Edit (the one page that changes an exam), a grade,
// and the system Back button on each of them.
import 'dart:ui' show Size;

import 'package:eduxal_school/exams/exam_page.dart';
import 'package:eduxal_school/exams/exam_setup.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:flutter_test/flutter_test.dart';

import '../support/shell_kit.dart';
import 'exam_school.dart';
import 'kit.dart' show keptExam;

Future<void> _calm(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _toExams(WidgetTester t) async {
  // on a wide screen the menu has Exams under Academics; on a phone it is Academics, the term (Term I, in its year), then its Exams
  if (find.text('Exams').evaluate().isEmpty) {
    await t.tap(find.text('Academics').first);
    await _calm(t);
    if (find.text('Exams').evaluate().isEmpty) {
      await t.tap(find.text('Term I').first);
      await _calm(t);
    }
  }
  await t.tap(find.text('Exams').first);
  await _calm(t);
}

/// Back: the system's Back button on a phone; on a wide screen the back square of the page (a computer has no Back button).
Future<bool> _back(WidgetTester t, Size size) async {
  if (size.width < 600) return systemBack(t);
  await t.tap(find.byTooltip('Back').first);
  await _calm(t);
  return true;
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('an exam is reached through the menu, changed with Edit and its grade opened, and Back comes back each time ($label)', (t) async {
      final id = 'f${label.length}' * 12;
      final sync = makeSchool(id, owner: true, me: {'staff'});
      fillExamSchool(sync.db);
      keptExam(sync.db);
      await pumpShell(t, id, size: size);
      await _toExams(t);
      // two tabs and the exam in the first
      expect(find.text('Requests'), findsOneWidget);
      expect(find.text('Mid term'), findsOneWidget);
      await t.tap(find.text('Requests'));
      await _calm(t);
      expect(find.text('Mid term'), findsNothing);
      await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text('Exams')));
      await _calm(t);
      // the exam, on its one page
      await t.tap(find.text('Mid term'));
      await _calm(t);
      expect(find.byType(ExamPage, skipOffstage: false), findsOneWidget);
      expect(find.text('Edit'), findsWidgets);
      await t.tap(find.text('Edit').first);
      await _calm(t);
      expect(find.byType(ExamSetupPage), findsOneWidget);
      await snap(t, 'exam-edit-$label');
      expect(await _back(t, size), isTrue);
      await _calm(t);
      expect(find.byType(ExamPage, skipOffstage: false), findsOneWidget);
      // a grade opens its page, and Back comes back to the exam
      await t.ensureVisible(find.text('Form 4').first);
      await t.tap(find.text('Form 4').first);
      await _calm(t);
      expect(find.byType(ExamGradePage), findsOneWidget);
      expect(await _back(t, size), isTrue);
      await _calm(t);
      expect(find.byType(ExamPage, skipOffstage: false), findsOneWidget);
      expect(await _back(t, size), isTrue);
      await _calm(t);
      expect(find.byType(ExamPage, skipOffstage: false), findsNothing);
      expect(find.text('Mid term'), findsOneWidget, reason: 'back at the list of exams');
    });
  }
}

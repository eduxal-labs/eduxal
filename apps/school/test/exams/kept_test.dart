// Keeping the results of an exam: the choice of kind, the set-up, typing results into the table with the keyboard, and what is queued for the school.
import 'dart:ui' show Size;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/fill_results.dart';
import 'package:eduxal_school/exams/exam_page.dart';
import 'package:eduxal_school/exams/exam_setup.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText, Semantics;
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:flutter_test/flutter_test.dart';

import '../support/page_name.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

/// A grade's row in the list of grades of the set-up page (it is read out as its name and what is set in it).
Finder grade(String name) => find.bySemanticsLabel(RegExp('^$name\\. '));

/// The box of a labelled field on the set-up page.
Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label), matching: find.byType(EditableText));

void main() {
  testWidgets('a new exam starts with two large plain choices', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, NewExamPage(term: hx(X.term), termName: 'Term 1'));
    expect(find.text('The app makes it'), findsOneWidget);
    expect(find.text('I keep the results'), findsOneWidget);
    await t.tap(find.text('I keep the results'));
    await t.pumpAndSettle();
    // then what kind of exam it is: four choices, each with a line that says what it is; the written test is the exam as it always was
    expect(find.text('What kind of exam is it?'), findsOneWidget);
    expect(find.text('Written test'), findsOneWidget);
    await t.tap(find.text('Written test'));
    await t.pumpAndSettle();
    expect(pageNamed('Keep the results of an exam'), findsOneWidget);
  });

  testWidgets('setting up a kept exam: the grades are listed closed, one opens at a time, one mark for everything or for a grade, saved as an exam and its papers', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, const ExamSetupPage(), size: const Size(390, 2600));
    await t.enterText(find.byType(EditableText).first, 'Mid term');
    await t.pump();
    // the grades the school has classes in: both, closed, each with one line of what is set in it; no subject shows yet
    expect(find.text('Form 4'), findsOneWidget);
    expect(find.text('Form 3'), findsOneWidget);
    expect(find.text('4 subjects, out of 100'), findsOneWidget);
    expect(find.text('2 subjects, out of 100'), findsOneWidget);
    expect(find.text('Art'), findsNothing);
    // a tap opens a grade; opening the other closes it
    await t.tap(grade('Form 4'));
    await t.pumpAndSettle();
    expect(find.text('Art'), findsOneWidget);
    expect(find.text('Fractions'), findsNothing);
    await t.tap(grade('Form 3'));
    await t.pumpAndSettle();
    expect(find.text('Art'), findsNothing, reason: 'Form 4 closed when Form 3 opened');
    expect(find.text('Mathematics'), findsOneWidget);
    // one mark for every subject of every grade
    await t.enterText(field('All subjects out of'), '50');
    await t.tap(find.byTooltip('Apply').first);
    await t.pumpAndSettle();
    expect(find.text('4 subjects, out of 50'), findsOneWidget);
    // Mathematics of Form 3 gets its own mark; the closed grade says how many differ
    await t.enterText(field('Mathematics out of'), '80');
    await t.pump();
    await t.tap(grade('Form 3'));
    await t.pumpAndSettle();
    expect(find.text('2 subjects, out of 80; 1 differ'), findsOneWidget);
    // and Form 4 alone takes another mark
    await t.tap(grade('Form 4'));
    await t.pumpAndSettle();
    await t.enterText(field('All Form 4 subjects out of'), '60');
    await t.tap(find.byTooltip('Apply').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    final e = s.db.first('SELECT * FROM exams WHERE name = ?', ['Mid term'])!;
    expect(e['kind'], kindKept);
    expect(e['status'], 3);
    final marks = {for (final r in s.db.select('SELECT s.name AS n, g.name AS g, p.marks FROM papers p JOIN subjects s ON s.id = p.subject JOIN grades g ON g.id = p.grade WHERE p.exam = ?', [e['id']])) '${r['g']} ${r['n']}': r['marks']};
    expect(marks['Form 4 Mathematics'], 60);
    expect(marks['Form 4 Art'], 60);
    expect(marks['Form 3 Mathematics'], 80);
    expect(marks['Form 3 English'], 50);
    expect(queued(s.db).map((q) => q.$1), ['exam_work.start', 'exam_work.papers']);
    expect(find.byType(ExamPage), findsOneWidget, reason: 'the new exam opens on its page');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('changing an exam: Edit opens the same page with what is set, and a paper with results cannot be out of fewer', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    insertRow(s.db, 'results', {'student': who['Blue']![0], 'item': eid(910), 'kind': 2, 'score': 85, 'marker': 1, 'status': 1, 'updated': 0});
    s.db.touch({'results'});
    await pumpPage(t, s, ExamSetupPage(exam: exam), size: const Size(390, 2600));
    expect(find.text('Edit the exam'), findsOneWidget);
    // an exam with papers of one grade opens on that grade
    await t.enterText(field('Mathematics out of'), '70');
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('has a result of 85'), findsOneWidget);
    expect(queued(s.db), isEmpty);
    await t.enterText(field('Mathematics out of'), '90');
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exam_work.papers']);
    expect(s.db.value('SELECT marks FROM papers WHERE id = ?', [eid(910)]), 90);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('typing results: Enter goes down, arrows move, A is absent, an empty box is no result; what is typed is saved in one action', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    await pumpPage(t, s, FillResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(500, 1400));
    expect(find.text('Blue Kid 1'), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics')));
    await t.pump();
    await t.enterText(find.byType(EditableText).last, '80');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    // now in the cell below
    await t.enterText(find.byType(EditableText).last, '65');
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    await t.enterText(find.byType(EditableText).last, 'a');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    // too many marks are refused
    await t.enterText(find.byType(EditableText).last, '101');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    expect(find.text('Mathematics is out of 100.'), findsOneWidget);
    await t.enterText(find.byType(EditableText).last, '40');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    await t.pump(const Duration(seconds: 8));
    await t.pumpAndSettle();
    expect(find.text('Save 4 changes'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Save 4 changes'));
    await t.pumpAndSettle();
    final rs = s.db.select('SELECT student, score FROM results WHERE item = ? ORDER BY score', [eid(910)]);
    expect([for (final r in rs) r['score']], [40, 65, 80]);
    final abs = s.db.select('SELECT student FROM exam_entries WHERE paper = ? AND absent = 1', [eid(910)]);
    expect(abs.map((r) => hexOf(r['student'])), [hx(who['Blue']![2])]);
    final q = queued(s.db);
    expect(q.where((x) => x.$1 == 'exam_work.enter').length, 1);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the exam page says how much is in, by grade, and a teacher sees their own subjects first', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    // two results of Mathematics in Blue
    for (final k in [0, 1]) {
      insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s.db.touch({'results'});
    await pumpPage(t, s, ExamPage(exam: exam), size: const Size(500, 1600));
    expect(find.text('GRADES'), findsOneWidget);
    expect(find.text('Form 4'), findsOneWidget);
    expect(find.textContaining('2 classes · 12 students'), findsOneWidget);
    expect(find.textContaining('2 of 51'), findsWidgets);
    expect(find.text('Enter results'), findsWidgets);
    expect(find.text('Your subjects'), findsNothing, reason: 'the owner teaches nothing here');
  });
}

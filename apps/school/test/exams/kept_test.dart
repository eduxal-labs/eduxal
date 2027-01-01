// Keeping the results of an exam: the choice of kind, the set-up, typing results into the table with the keyboard, and what is queued for the school.
import 'dart:ui' show Size;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/kept_page.dart';
import 'package:eduxal_school/exams/kept_setup.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:flutter_test/flutter_test.dart';

import '../support/page_name.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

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

  testWidgets('setting up a kept exam: name, grades with classes, subjects with marks, saved as an exam and its papers', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, const KeptSetupPage(), size: const Size(390, 2600));
    await t.enterText(find.byType(EditableText).first, 'Mid term');
    await t.pump();
    // the grades the school has classes in: both, and no other
    expect(find.text('FORM 4'), findsOneWidget);
    expect(find.text('FORM 3'), findsOneWidget);
    expect(find.text('Art'), findsOneWidget);
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    final e = s.db.first('SELECT * FROM exams WHERE name = ?', ['Mid term'])!;
    expect(e['kind'], kindKept);
    expect(e['status'], 3);
    expect(s.db.count('SELECT count(*) FROM papers WHERE exam = ?', [e['id']]), greaterThan(4));
    expect(queued(s.db).map((q) => q.$1), ['exam_work.start', 'exam_work.papers']);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('typing results: Enter goes down, arrows move, A is absent, an empty box is no result; what is typed is saved in one action', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    await pumpPage(t, s, KeptResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(500, 1400));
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

  testWidgets('the fill table says how much is in, by class and subject', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    // two results of Mathematics in Blue
    for (final k in [0, 1]) {
      insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s.db.touch({'results'});
    await pumpPage(t, s, KeptExamPage(exam: exam), size: const Size(500, 1600));
    expect(find.text('2/6'), findsOneWidget);
    expect(find.text('0/6'), findsWidgets);
    expect(find.text('Enter results'), findsWidgets);
  });
}

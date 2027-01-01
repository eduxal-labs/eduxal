// The exam page: one page for every exam, with a small calm head, the actions that fit the person and the state, a teacher's own subjects first (with the most marks of their
// own paper, which they may change), the grades that take part, delete that says what goes with it, the test results of a Test school, and mark sheets to print.
import 'dart:ui' show Size;

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_actions.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/exam_page.dart';
import 'package:eduxal_school/exams/exam_setup.dart';
import 'package:eduxal_school/exams/exam_view.dart';
import 'package:eduxal_school/exams/fill_marks.dart';
import 'package:eduxal_school/exams/fill_results.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/ui/scope.dart' show SchoolCtx;
import 'package:flutter/widgets.dart' show EditableText, SizedBox;
import 'package:flutter_test/flutter_test.dart';

import '../support/page_name.dart';
import '../support/grants.dart';
import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

/// The person teaches Mathematics in Blue (Tom's class) and holds what a subject teacher holds for exams.
SchoolCtx teacherOfMaths(SchoolCtx s0) {
  insertRow(s0.db, 'users', {'id': bytesOf(meHex), 'name': 'Me Teacher', 'phone': '+254799'});
  insertRow(s0.db, 'teachers', {'user': bytesOf(meHex), 'created': 0});
  s0.db.execute('UPDATE allocations SET teacher = ? WHERE stream = ? AND subject = ?', [bytesOf(meHex), X.blue, X.maths4]);
  s0.db.touch({'allocations', 'users', 'teachers'});
  return holding(s0, [('exams', 'list', null), ('exam_work', 'enter', null), ('exam_work', 'maxmark', null), ('results', 'score', Rel.teaches), ('exam_entries', 'view', Rel.teaches)]);
}

void main() {
  testWidgets('the head: name, term, dates, state, how many students and how far the results are; the actions of an office person', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    for (final k in [0, 1]) {
      insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s.db.touch({'results'});
    await pumpPage(t, s, ExamPage(exam: exam), size: const Size(1280, 900));
    expect(find.text('Mid term'), findsWidgets);
    expect(find.text('Entering results'), findsOneWidget);
    expect(find.textContaining('12 students · 2 of 51 results in'), findsOneWidget);
    expect(find.bySemanticsLabel('2 of 51 results in'), findsOneWidget);
    // the actions on a wide screen: Edit, Analysis, Print, Delete and the others by right and state; there is no Setup
    for (final a in ['Enter results', 'Edit', 'Analysis', 'Print', 'Finish', 'Delete']) {
      expect(find.text(a), findsWidgets, reason: a);
    }
    expect(find.text('Set up'), findsNothing);
    expect(find.text('Setup'), findsNothing);
    expect(find.text('Publish'), findsNothing, reason: 'no report card is ready');
    // Edit opens the set-up page with what is set
    await t.tap(find.text('Edit').first);
    await t.pumpAndSettle();
    expect(find.byType(ExamSetupPage), findsOneWidget);
    expect(pageNamed('Edit the exam'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a person with no right to change an exam sees no Edit, no Delete and no Finish', (t) async {
    final (s0, _) = await examSchool(owner: false);
    final exam = keptExam(s0.db);
    final me = holding(s0, [('exams', 'list', null), ('exam_work', 'enter', null)]);
    await pumpPage(t, me, ExamPage(exam: exam), size: const Size(1280, 900));
    for (final a in ['Edit', 'Delete', 'Finish', 'Publish']) {
      expect(find.text(a), findsNothing, reason: a);
    }
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a teacher sees their own subjects first: what each is out of, their classes with how many are done, and a button to fill them in', (t) async {
    final (s0, who) = await examSchool(owner: false);
    final exam = keptExam(s0.db);
    for (final k in [0, 1, 2]) {
      insertRow(s0.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s0.db.touch({'results'});
    final me = teacherOfMaths(s0);
    await pumpPage(t, me, ExamPage(exam: exam), size: const Size(390, 1800));
    expect(find.text('YOUR SUBJECTS'), findsOneWidget);
    expect(find.text('Mathematics · Form 4'), findsOneWidget);
    expect(find.textContaining('Out of 100'), findsOneWidget);
    expect(find.text('4 Blue'), findsOneWidget);
    expect(find.text('3 of 6 results in'), findsOneWidget);
    // only their own class of their own subject: not English, not Green
    expect(find.text('English · Form 4'), findsNothing);
    expect(find.text('4 Green'), findsNothing);
    // the grades of the exam are listed below
    expect(find.text('GRADES'), findsOneWidget);
    // Fill in opens the page for that class and subject with one column
    await t.tap(find.text('Fill in'));
    await t.pumpAndSettle();
    expect(find.byType(FillResultsPage), findsOneWidget);
    expect(find.textContaining('4 Blue · Mathematics'), findsWidgets);
    expect(find.text('Blue Kid 1'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a teacher changes the most marks of their own subject: a number below a mark already in is refused and says how many; a fitting one is sent and written down', (t) async {
    final (s0, who) = await examSchool(owner: false);
    final exam = keptExam(s0.db);
    for (final (k, score) in [(0, 90), (1, 80), (2, 40)]) {
      insertRow(s0.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': score, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s0.db.touch({'results'});
    final me = teacherOfMaths(s0);
    await pumpPage(t, me, ExamPage(exam: exam), size: const Size(390, 1800));
    await t.tap(find.byTooltip('Change'));
    await t.pumpAndSettle();
    expect(find.textContaining('The others who teach it see that you changed it'), findsOneWidget);
    await t.enterText(find.byType(EditableText).last, '70');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('2 marks are above 70 already: change them first.'), findsOneWidget);
    expect(queued(s0.db), isEmpty);
    await t.enterText(find.byType(EditableText).last, '95');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(queued(s0.db).map((q) => q.$1), ['exam_work.maxmark']);
    expect(s0.db.value('SELECT marks FROM papers WHERE id = ?', [eid(910)]), 95);
    expect(s0.db.count('SELECT count(*) FROM paper_log WHERE paper = ? AND before = 100 AND after = 95', [eid(910)]), 1);
    await t.pump(const Duration(seconds: 8));
    // the change is said on the page, and a teacher of the same subject reads who did it
    expect(find.textContaining('You changed it from 100 to 95'), findsOneWidget);
    expect(find.textContaining('Out of 95'), findsOneWidget);
  });

  testWidgets('the others who teach the same paper are shown that it changed, and by whom', (t) async {
    final (s0, _) = await examSchool(owner: false);
    final exam = keptExam(s0.db);
    final me = teacherOfMaths(s0);
    insertRow(s0.db, 'paper_log', {'id': eid(990), 'paper': eid(910), 'exam': bytesOf(exam), 'before': 100, 'after': 80, 'staff': X.ben, 'at': DateTime.now().millisecondsSinceEpoch});
    s0.db.execute('UPDATE papers SET marks = 80 WHERE id = ?', [eid(910)]);
    s0.db.touch({'paper_log', 'papers'});
    await pumpPage(t, me, ExamPage(exam: exam), size: const Size(390, 1800));
    expect(find.textContaining('Ben Kiprop changed it from 100 to 80'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('once the marks are published or the exam is finished the most marks cannot be changed: there is no Change button', (t) async {
    final (s0, _) = await examSchool(owner: false);
    final exam = keptExam(s0.db);
    final me = teacherOfMaths(s0);
    insertRow(s0.db, 'reports', {'id': eid(991), 'student': eid(500), 'term': X.term, 'exam': bytesOf(exam), 'stream': X.blue, 'mean': 5000, 'status': 1, 'published': 5, 'updated': 5});
    s0.db.touch({'reports'});
    await pumpPage(t, me, ExamPage(exam: exam), size: const Size(390, 1800));
    expect(find.text('Mathematics · Form 4'), findsOneWidget);
    expect(find.byTooltip('Change'), findsNothing);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('the grades that take part are listed with their classes, students, how far the results are and the mean; a tap opens the grade', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db, papers: [('Mathematics', X.form4, X.maths4, 100, ''), ('Mathematics', X.form3, X.maths3, 80, '')]);
    for (final k in [0, 1, 2, 3, 4, 5]) {
      insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
      insertRow(s.db, 'results', {'student': who['Green']![k], 'item': eid(910), 'kind': 2, 'score': 70, 'marker': 1, 'status': 1, 'updated': 0});
    }
    insertRow(s.db, 'reports', {'id': eid(992), 'student': who['Blue']![0], 'term': X.term, 'exam': bytesOf(exam), 'stream': X.blue, 'mean': 6000, 'status': 0, 'updated': 5});
    insertRow(s.db, 'reports', {'id': eid(993), 'student': who['Green']![0], 'term': X.term, 'exam': bytesOf(exam), 'stream': X.green, 'mean': 8000, 'status': 0, 'updated': 5});
    s.db.touch({'results', 'reports'});
    await pumpPage(t, s, ExamPage(exam: exam), size: const Size(500, 1800));
    expect(find.text('Form 4'), findsOneWidget);
    expect(find.text('Form 3'), findsOneWidget);
    expect(find.textContaining('2 classes · 12 students · 70% mean'), findsOneWidget);
    expect(find.text('All in'), findsOneWidget, reason: 'every Form 4 result is in');
    expect(find.text('0 of 4'), findsOneWidget);
    // there is no grid of classes by subjects on this page
    expect(find.text('How much is in'), findsNothing);
    await t.tap(find.text('Form 4'));
    await t.pumpAndSettle();
    expect(find.byType(ExamGradePage), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('delete says plainly what goes with the exam, and the exam goes from this device and is sent', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    for (final k in [0, 1]) {
      insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s.db.touch({'results'});
    await pumpPage(t, s, ExamPage(exam: exam), size: const Size(1280, 900));
    await t.tap(find.text('Delete').first);
    await t.pumpAndSettle();
    expect(find.text('Delete Mid term?'), findsOneWidget);
    expect(find.textContaining('5 papers and 2 results go with it'), findsOneWidget);
    await t.tap(find.text('Delete').last);
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exams.delete']);
    expect(s.db.count('SELECT count(*) FROM exams WHERE name = ?', ['Mid term']), 0);
    expect(s.db.count('SELECT count(*) FROM papers'), 0);
    expect(s.db.count('SELECT count(*) FROM results WHERE item = ?', [eid(910)]), 0);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('an exam that may not be deleted says why and is left alone: finished, or a report card of it published', (t) async {
    final (s, _) = await examSchool();
    final a = keptExam(s.db, name: 'Finished one');
    s.db.execute('UPDATE exams SET status = 4 WHERE id = ?', [bytesOf(a)]);
    s.db.touch({'exams'});
    expect(whyNotDelete(s.db, s.db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(a)])!), contains('finished'));
    s.db.execute('UPDATE exams SET status = 3 WHERE id = ?', [bytesOf(a)]);
    insertRow(s.db, 'reports', {'id': eid(994), 'student': eid(500), 'term': X.term, 'exam': bytesOf(a), 'stream': X.blue, 'mean': 5000, 'status': 1, 'published': 5, 'updated': 5});
    s.db.touch({'exams', 'reports'});
    expect(whyNotDelete(s.db, s.db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(a)])!), contains('a report card of it is published'));
    await pumpPage(t, s, ExamPage(exam: a), size: const Size(1280, 900));
    await t.tap(find.text('Delete').first);
    await t.pumpAndSettle();
    expect(find.text('This exam cannot be deleted'), findsOneWidget);
    expect(find.textContaining('a report card of it is published: guardians have seen it'), findsOneWidget);
    expect(queued(s.db), isEmpty);
    expect(s.db.count('SELECT count(*) FROM exams'), 1);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('an exam made one paper at a time has the same page, with its next step and the same Edit', (t) async {
    final (s, _) = await examSchool();
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'exams', {'id': eid(700), 'name': 'Old way', 'term': X.term, 'starts': now, 'ends': now + 86400000, 'status': 0, 'staff': X.office, 'created': now, 'updated': now});
    insertRow(s.db, 'papers', {'id': eid(701), 'exam': eid(700), 'grade': X.form4, 'subject': X.maths4, 'marks': 100});
    s.db.touch({'exams', 'papers'});
    await pumpPage(t, s, ExamPage(exam: hexOf(eid(700))), size: const Size(1280, 900));
    expect(find.text('Schedule'), findsWidgets, reason: 'the next step of an exam made one paper at a time');
    expect(find.text('Edit'), findsWidgets);
    await t.tap(find.text('Schedule').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Schedule').last);
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exams.schedule']);
    expect(s.db.value('SELECT status FROM exams WHERE id = ?', [eid(700)]), 1);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('test results: only in a Test school; it asks what to do, and sends the fill or the clear', (t) async {
    final plain = await memorySchool(owner: true, test: false);
    fillExamSchool(plain.db);
    expect(mayFillMarks(plain), isFalse);
    final exam = keptExam(plain.db);
    await pumpPage(t, plain, ExamPage(exam: exam), size: const Size(1280, 900));
    expect(find.text('Test results'), findsNothing);
    await t.pumpWidget(const SizedBox());
    final s = await memorySchool(owner: true, test: true);
    fillExamSchool(s.db);
    final id = keptExam(s.db);
    expect(mayFillMarks(s), isTrue);
    await pumpPage(t, s, ExamPage(exam: id), size: const Size(1280, 900));
    await t.tap(find.text('Test results'));
    await t.pumpAndSettle();
    expect(find.text('Test results for Mid term'), findsOneWidget);
    expect(find.text('Fill what is empty'), findsOneWidget);
    expect(find.text('Take away what was filled'), findsNothing, reason: 'nothing is filled yet');
    await t.tap(find.text('Fill what is empty'));
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exam_work.fill']);
    await t.pump(const Duration(seconds: 8));
    // with results in, it also offers everything again and taking them away; a class, a subject
    for (final k in [0, 1]) {
      insertRow(s.db, 'results', {'student': s.db.first('SELECT id FROM students ORDER BY name LIMIT 1 OFFSET $k')!['id'], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    }
    s.db.touch({'results'});
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, ExamPage(exam: id), size: const Size(1280, 900));
    await t.tap(find.text('Test results'));
    await t.pumpAndSettle();
    expect(find.text('Fill everything again'), findsOneWidget);
    await t.tap(find.text('Take away what was filled'));
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exam_work.fill', 'exam_work.clear']);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('mark sheets to print: one for each class and paper, only the students who sit it', (t) async {
    final (s, _) = await examSchool();
    final exam = keptExam(s.db);
    final tables = markSheetTables(s, exam);
    // Form 4 has two classes and five papers
    expect(tables.length, 10);
    final art = tables.firstWhere((x) => x.title == 'Art · 4 Blue');
    expect(art.rows.length, 2, reason: 'two of Blue take Art');
    expect(art.subtitle, 'Mid term · out of 50');
    expect(tables.firstWhere((x) => x.title == 'Mathematics · 4 Green').rows.length, 6);
    // a teacher's own sheets only
    final mine = markSheetTables(s, exam, only: {'${hx(X.blue)}|${paperId(0)}'});
    expect([for (final x in mine) x.title], ['Mathematics · 4 Blue']);
  });

  testWidgets('the view reads grades, classes and progress; a teacher without classes in the exam has no own subjects', (t) async {
    final (s, _) = await examSchool();
    final exam = keptExam(s.db);
    final v = ExamView.read(s.db, s, exam);
    expect(v.grades.map((g) => g.name), ['Form 4']);
    expect(v.grades.single.classes.length, 2);
    expect(v.marksTotal, 51);
    expect(v.mine, isEmpty);
    expect(v.kind, kindKept);
  });
}

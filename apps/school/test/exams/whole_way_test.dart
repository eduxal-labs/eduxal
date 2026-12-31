// The whole way, one exam made in steps and one the school keeps by hand: made on its pages, marks in, the report cards the school derives from them, the analysis opened
// from the exam's own page, and the card of a child, all saying the same numbers. (What the school's server does on the way is tested in services: exams.mjs.)
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/ui/analysis_page.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/auto_exam.dart';
import 'package:eduxal_school/exams/duties.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/exam_papers.dart';
import 'package:eduxal_school/exams/kept_page.dart';
import 'package:eduxal_school/exams/kept_setup.dart';
import 'package:eduxal_school/screens/children_screens.dart' show ReportPage;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';
import 'papers_test.dart' show Bank;
import 'types_kit.dart' show nextId;

/// What the school does when marks come in (services derive.ts, for papers without weights): a line for each subject, a mean, a position in the class.
void derive(Db db, String exam) {
  final by = <String, Map<String, (int, int)>>{};
  for (final r in db.select('SELECT r.student, p.subject, r.score, p.marks FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ? AND r.status >= 1', [bytesOf(exam)])) {
    final m = by[hexOf(r['student'])] ??= {}, s = hexOf(r['subject']);
    final o = m[s] ?? (0, 0);
    m[s] = (o.$1 + (r['score'] as int), o.$2 + (r['marks'] as int));
  }
  int pct((int, int) x) => (x.$1 * 10000 / x.$2 + 0.5).floor();
  final mean = {for (final e in by.entries) e.key: (e.value.values.fold<int>(0, (a, x) => a + pct(x)) / e.value.length + 0.5).floor()};
  final cls = {for (final p in db.select('SELECT student, stream FROM placements')) hexOf(p['student']): hexOf(p['stream'])};
  for (final e in by.entries) {
    final mates = [for (final k in by.keys) if (cls[k] == cls[e.key]) mean[k]!];
    final id = nextId();
    insertRow(db, 'reports', {'id': id, 'student': bytesOf(e.key), 'term': X.term, 'exam': bytesOf(exam), 'stream': bytesOf(cls[e.key]!), 'mean': mean[e.key], 'rank': 1 + mates.where((m) => m > mean[e.key]!).length, 'cohort': mates.length, 'status': 1, 'published': 1, 'updated': 1});
    for (final s in e.value.entries) {
      insertRow(db, 'lines', {'report': id, 'subject': bytesOf(s.key), 'score': pct(s.value)});
    }
  }
  db.touch({'reports', 'lines'});
}

/// Every report card and the analysis say the same.
void sameAsCards(Db db, String exam) {
  final a = Analytics.of(db);
  var n = 0;
  for (final r in a.dataset.reportsOfExam(exam)) {
    final g = a.lens.grade(exam, a.dataset.cls(r.stream)!.grade)!;
    final s = g.byStudent[r.student]!;
    expect((s.mean, s.rank, s.cohort), (r.mean, r.rank, r.cohort), reason: s.student.name);
    expect({for (final l in s.lines.entries) l.key: l.value.score}, {for (final l in r.lines.entries) l.key: l.value.$1});
    n++;
  }
  expect(n, greaterThan(3));
}

Future<void> calm(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

Future<void> openTheAnalysis(WidgetTester t, SchoolCtx s, Widget page) async {
  await t.pumpWidget(const SizedBox());
  await pumpPage(t, s, page, size: const Size(1280, 2400));
  await t.tap(find.text('Analysis').first);
  await calm(t);
  expect(find.byType(AnalysisPage), findsOneWidget);
  expect(t.takeException(), isNull);
}

void main() {
  testWidgets('an exam kept by hand: set up, results in, report cards and analysis', (t) async {
    final (s, who) = await examSchool();
    await pumpPage(t, s, const KeptSetupPage(), size: const Size(390, 2600));
    await t.enterText(find.byType(EditableText).first, 'Mid term');
    await t.pump();
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 8));
    final exam = hexOf(s.db.first('SELECT id FROM exams WHERE name = ?', ['Mid term'])!['id']);
    String paper(String subject) => examPapers(s.db, exam).firstWhere((p) => p.subjectName == subject && p.grade == hx(X.form4)).id;
    String kid(int i) => hexOf(who['Blue']![i]);
    // Blue 1: 80 and 60, mean 70. Blue 3: 90 and 40, mean 65. Blue 4: absent and 50, mean 50 (the absence is not a 0)
    saveCells(s, exam, {
      cellKey(kid(0), paper('Mathematics')): const CellEdit(score: 80), cellKey(kid(0), paper('English')): const CellEdit(score: 60),
      cellKey(kid(2), paper('Mathematics')): const CellEdit(score: 90), cellKey(kid(2), paper('English')): const CellEdit(score: 40),
      cellKey(kid(3), paper('Mathematics')): const CellEdit(absent: true), cellKey(kid(3), paper('English')): const CellEdit(score: 50),
      cellKey(kid(4), paper('Mathematics')): const CellEdit(score: 10),
    }, what: 'Results');
    derive(s.db, exam);
    sameAsCards(s.db, exam);
    final g = Analytics.of(s.db).lens.grade(exam, hx(X.form4))!;
    expect([for (final i in [0, 2, 3, 4]) (g.byStudent[kid(i)]!.mean, g.byStudent[kid(i)]!.rank)], [(7000, 1), (6500, 2), (5000, 3), (1000, 4)]);
    expect(g.byStudent[kid(3)]!.absent, 1);
    await openTheAnalysis(t, s, KeptExamPage(exam: exam));
    expect(find.textContaining('Mid term'), findsWidgets);
    expect(find.text('48.8%'), findsWidgets, reason: '(70 + 65 + 50 + 10) / 4');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, ReportPage(kid: kid(0)), size: const Size(500, 2000));
    expect(find.text('70%'), findsWidgets);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('an exam made in steps: exam timetable, papers, questions accepted, marks in, report cards and analysis', (t) async {
    final saved = contentStoreFor;
    contentStoreFor = (_) => Bank();
    addTearDown(() => contentStoreFor = saved);
    final (s, who) = await examSchool();
    final exam = await autoExam(s, publish: true);
    await t.runAsync(() => makeExamPapers(s, exam));
    final maths = examPapers(s.db, exam).firstWhere((p) => p.title == 'Mathematics' && p.grade == hx(X.form4));
    expect(versionsOfPaper(s.db, maths.id).students.length, 12, reason: 'every student of both classes has questions');
    expect(s.db.first('SELECT day FROM exam_sittings WHERE paper = ?', [bytesOf(maths.id)]), isNotNull);
    s.db.execute('UPDATE papers SET accepted = 1 WHERE exam = ?', [bytesOf(exam)]);
    s.db.execute('UPDATE exams SET status = 3 WHERE id = ?', [bytesOf(exam)]);
    // no analysis is offered while there is no mark
    await pumpPage(t, s, AutoExamPage(exam: exam), size: const Size(1280, 2400));
    expect(find.text('Analysis'), findsNothing);
    for (var i = 0; i < 5; i++) {
      insertRow(s.db, 'results', {'student': who['Blue']![i], 'item': bytesOf(maths.id), 'kind': 2, 'score': 40 + 10 * i, 'marker': 0, 'status': 1, 'updated': 1});
    }
    s.db.touch({'results', 'papers', 'exams'});
    derive(s.db, exam);
    sameAsCards(s.db, exam);
    await openTheAnalysis(t, s, AutoExamPage(exam: exam));
    expect(find.text('60.0%'), findsWidgets, reason: 'the mean of 40, 50, 60, 70 and 80');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, ReportPage(kid: hexOf(who['Blue']![4])), size: const Size(500, 2000));
    expect(find.text('80%'), findsWidgets);
    await t.pump(const Duration(seconds: 8));
  });

  test('the exam timetable of a supplementary exam is a family\'s only when their child is on its list', () async {
    final (s, who) = await examSchool();
    final exam = await autoExam(s, publish: true);
    final a = hexOf(who['Blue']![3]), b = hexOf(who['Blue']![4]);
    expect(childExams(s.db, a).single.$2.sittings.length, greaterThan(1));
    s.db.execute('UPDATE exams SET type = 3 WHERE id = ?', [bytesOf(exam)]);
    insertRow(s.db, 'exam_takers', {'exam': bytesOf(exam), 'student': bytesOf(a), 'subject': X.maths4, 'why': 2, 'staff': X.office, 'created': 1});
    s.db.touch({'exams', 'exam_takers'});
    expect([for (final x in childExams(s.db, a).single.$2.sittings) x.paper.title], ['Mathematics']);
    expect(childExams(s.db, b), isEmpty);
  });
}

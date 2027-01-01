// The pages of the exam page at phones of 320 and 390 and wide screens of 1024, 1280 and 1920, with the text at normal size and at twice the size: nothing overflows and nothing
// throws; and what is tapped on a phone is at least 44 pixels.
import 'dart:ui' show Size;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_page.dart';
import 'package:eduxal_school/exams/exam_setup.dart';
import 'package:eduxal_school/exams/fill_results.dart';
import 'package:eduxal_school/exams/steps_ctl.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/screens/office_exams.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/widgets.dart' show Semantics, SizedBox, Widget;
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';
import 'page_test.dart' show teacherOfMaths;

/// A school with an exam in every state and the pages of all of them.
Future<(dynamic, Map<String, Widget Function()>)> pages({bool teacher = false}) async {
  final (s0, who) = await examSchool(owner: !teacher);
  final exam = keptExam(s0.db);
  for (final k in [0, 1, 2, 3]) {
    insertRow(s0.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 40 + k * 10, 'marker': 1, 'status': 1, 'updated': 0});
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(s0.db, 'exams', {'id': eid(700), 'name': 'Made one paper at a time', 'term': X.term, 'starts': now, 'ends': now + 86400000, 'status': 0, 'staff': X.office, 'created': now, 'updated': now});
  insertRow(s0.db, 'exams', {'id': eid(701), 'name': 'A draft the app makes, with a long name that goes on and on to see how it wraps', 'term': X.term, 'starts': now, 'ends': now + 86400000, 'status': 0, 'staff': X.office, 'created': now, 'updated': now, 'kind': 1});
  insertRow(s0.db, 'exam_setups', {'exam': eid(701), 'kind': 1, 'step': 2, 'staff': X.office, 'created': now, 'updated': now});
  insertRow(s0.db, 'paper_log', {'id': eid(990), 'paper': eid(910), 'exam': bytesOf(exam), 'before': 100, 'after': 80, 'staff': X.ben, 'at': now});
  s0.db.touch({'results', 'exams', 'exam_setups', 'paper_log'});
  final auto = await autoExam(s0);
  final s = teacher ? teacherOfMaths(s0) : s0;
  final c = StepsCtl(s, term: hx(X.term), plan: startingPlan(s.db, termNumber: 1), name: 'End', starts: 0, ends: 0, step: 2);
  return (
    s,
    <String, Widget Function()>{
      'the exams': () => const ExamsArea(),
      'the requests': () => const ExamsArea(tab: 'requests'),
      'the exam': () => ExamPage(exam: exam),
      'an exam one paper at a time': () => ExamPage(exam: hexOf(eid(700))),
      'a draft of the app': () => ExamPage(exam: hexOf(eid(701))),
      'an exam of the app': () => ExamPage(exam: auto),
      'set up a new exam': () => const ExamSetupPage(),
      'change the exam': () => ExamSetupPage(exam: exam),
      'subjects of the steps': () => ExamStepsPage(ctl: c),
      'fill in a class': () => FillResultsPage(exam: exam, stream: hx(X.blue)),
      'fill in a subject': () => FillResultsPage(exam: exam, stream: hx(X.blue), paper: paperId(0), view: 1),
      'a grade': () => ExamGradePage(exam: exam, grade: hx(X.form4)),
    },
  );
}

void main() {
  final sizes = [const Size(320, 700), const Size(390, 844), const Size(1024, 768), const Size(1280, 800), const Size(1920, 1080)];
  for (final teacher in [false, true]) {
    for (final size in sizes) {
      for (final text in [1.0, 2.0]) {
        testWidgets('the exam pages ${teacher ? 'of a teacher' : 'of the office'} at ${size.width.toInt()} wide, text ${text == 1 ? 'normal' : 'twice'}', (t) async {
          final (s, all) = await pages(teacher: teacher);
          final bad = <String>[];
          String? now;
          final old = FlutterError.onError;
          addTearDown(() => FlutterError.onError = old);
          FlutterError.onError = (d) {
            final full = d.toDiagnosticsNode().toStringDeep().split('\n');
            bad.add('$now: ${full.firstWhere((l) => l.contains('overflowed'), orElse: () => full.first)} ${full.where((l) => l.contains('creator')).take(1).join()}');
          };
          for (final e in all.entries) {
            now = e.key;
            await t.pumpWidget(const SizedBox.shrink());
            await pumpPage(t, s, e.value(), size: size, text: text, settle: false);
            await t.pump(const Duration(milliseconds: 600));
            await t.pump(const Duration(milliseconds: 600));
            t.takeException();
          }
          FlutterError.onError = old;
          expect(bad.toSet().toList(), isEmpty, reason: 'at ${size.width} text $text');
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(const Duration(seconds: 3));
        });
      }
    }
  }

  testWidgets('with a grade open and another, at twice the text on a phone, nothing overflows and the boxes are big enough to tap', (t) async {
    final (s, _) = await pages();
    final bad = <String>[];
    final old = FlutterError.onError;
    addTearDown(() => FlutterError.onError = old);
    FlutterError.onError = (d) => bad.add(d.toDiagnosticsNode().toStringDeep().split('\n').first);
    await pumpPage(t, s, const ExamSetupPage(), size: const Size(320, 3200), text: 2);
    final four = find.bySemanticsLabel(RegExp(r'^Form 4\. '));
    await t.ensureVisible(four);
    await t.tap(four);
    await t.pumpAndSettle();
    final three = find.bySemanticsLabel(RegExp(r'^Form 3\. '));
    final sizes = [t.getSize(four).height, t.getSize(three).height];
    final box = t.getSize(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Mathematics out of'));
    await t.ensureVisible(three);
    await t.tap(three);
    await t.pumpAndSettle();
    FlutterError.onError = old;
    expect(bad, isEmpty);
    expect(sizes.every((h) => h >= 44), isTrue, reason: 'the grades are rows of 44 or more: $sizes');
    expect(box.width, greaterThanOrEqualTo(44));
    expect(box.height, greaterThanOrEqualTo(44), reason: 'the box for a mark is a target of 44 or more');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 3));
  });
}

// Every exam page at phones of 320 and 390, a tablet and wide screens of 1024 and 1280, with the text at normal size and at twice the size: nothing overflows
// and nothing throws; and the controls that are tapped on a phone are at least 44 pixels.
import 'dart:ui' show Size;
import 'package:flutter/foundation.dart' show FlutterError, FlutterErrorDetails;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/auto_exam.dart';
import 'package:eduxal_school/exams/exam_papers.dart';
import 'package:eduxal_school/exams/kept_import.dart';
import 'package:eduxal_school/exams/kept_page.dart';
import 'package:eduxal_school/exams/kept_setup.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/steps_ctl.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:eduxal_school/exams/tt_views.dart';
import 'package:flutter/widgets.dart' show SizedBox, Widget;
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

void main() {
  final sizes = [const Size(320, 700), const Size(390, 844), const Size(1024, 768), const Size(1280, 800)];
  for (final size in sizes) {
    for (final text in [1.0, 2.0]) {
      testWidgets('every exam page at ${size.width.toInt()} wide, text ${text == 1 ? 'normal' : 'twice'}', (t) async {
        final (s, who) = await examSchool();
        final kept = keptExam(s.db);
        for (var k = 0; k < 4; k++) {
          insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 40 + k, 'marker': 1, 'status': 1, 'updated': 0});
        }
        final auto = await autoExam(s, publish: true);
        final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
        StepsCtl ctl(int step) => StepsCtl(s, term: hx(X.term), plan: startingPlan(s.db, termNumber: 1), name: 'End of term', starts: mon, ends: mon + 18 * 86400000, step: step);
        final pages = <String, Widget Function()>{
          'kind': () => NewExamPage(term: hx(X.term), termName: 'Term 1'),
          'kept setup': () => const KeptSetupPage(),
          'kept page': () => KeptExamPage(exam: kept),
          'results class': () => KeptResultsPage(exam: kept, stream: hx(X.blue)),
          'results subject': () => KeptResultsPage(exam: kept, stream: hx(X.blue), paper: paperId(0), view: 1),
          'results student': () => KeptResultsPage(exam: kept, stream: hx(X.blue), student: hx(who['Blue']![0]), view: 2),
          'import': () => KeptImportPage(exam: kept),
          for (var i = 0; i < 8; i++) 'step ${i + 1}': () => ExamStepsPage(ctl: ctl(i)),
          'auto page': () => AutoExamPage(exam: auto),
          'timetable': () => ExamTimetablePage(exam: auto),
          'papers': () => ExamPapersPage(exam: auto),
        };
        final bad = <String>[];
        String? now;
        final old = FlutterError.onError;
        addTearDown(() => FlutterError.onError = old);
        FlutterError.onError = (d) {
          final full = d.toDiagnosticsNode().toStringDeep().split('\n');
          bad.add('$now: ${full.firstWhere((l) => l.contains('overflowed'), orElse: () => full.first)} ${full.where((l) => l.contains('creator')).take(1).join()}');
        };
        for (final e in pages.entries) {
          now = e.key;
          await t.pumpWidget(const SizedBox0());
          await pumpPage(t, s, e.value(), size: size, text: text, settle: false);
          await t.pump(const Duration(milliseconds: 600));
          await t.pump(const Duration(milliseconds: 600));
          t.takeException();
        }
        FlutterError.onError = old;
        expect(bad.toSet().toList(), isEmpty, reason: 'at ${size.width} text $text');
        await t.pumpWidget(const SizedBox0());
        await t.pump(const Duration(seconds: 3));
      });
    }
  }

  testWidgets('on a phone the cells of the results table and the calendar days are at least 44 pixels', (t) async {
    final (s, _) = await examSchool();
    final kept = keptExam(s.db);
    await pumpPage(t, s, KeptResultsPage(exam: kept, stream: hx(X.blue)), size: const Size(320, 900));
    final cell = t.getSize(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics')));
    expect(cell.height, greaterThanOrEqualTo(44));
    expect(cell.width, greaterThanOrEqualTo(44));
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    final c = StepsCtl(s, term: hx(X.term), plan: startingPlan(s.db, termNumber: 1), name: 'End', starts: mon, ends: mon + 11 * 86400000, step: 4);
    await t.pumpWidget(const SizedBox0());
    await pumpPage(t, s, ExamStepsPage(ctl: c), size: const Size(320, 2400));
    final day = t.getSize(find.bySemanticsLabel('Tue 2 Feb, on'));
    expect(day.width, greaterThanOrEqualTo(44));
    expect(day.height, greaterThanOrEqualTo(44));
    for (final tip in ['Continue']) {
      final z = t.getSize(find.byTooltip(tip));
      expect(z.width, greaterThanOrEqualTo(44), reason: tip);
      expect(z.height, greaterThanOrEqualTo(44), reason: tip);
    }
    await t.pumpWidget(const SizedBox0());
    await t.pump(const Duration(seconds: 3));
  });
}

class SizedBox0 extends SizedBox {
  const SizedBox0({super.key}) : super.shrink();
}

// Pictures (phone 390 and wide 1280, the real theme and fonts) of the exam pages, only when SHOTS names a folder (SHOTS=/some/folder flutter test
// test/exams/shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/auto_exam.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/exam_papers.dart';
import 'package:eduxal_school/exams/generate_exam.dart';
import 'package:eduxal_school/exams/kept_import.dart';
import 'package:eduxal_school/exams/kept_page.dart';
import 'package:eduxal_school/exams/kept_setup.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:eduxal_school/exams/steps_ctl.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/tt_views.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

import '../support/harness.dart';
import '../support/shell_kit.dart' show startShellTests;
import 'exam_school.dart';
import 'kit.dart';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await l.load();
}

void main() {
  final out = Platform.environment['SHOTS'];
  if (out == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    await loadFont('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
    await loadFont('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
    final lucide = '${Platform.environment['HOME'] ?? '/root'}/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets';
    await loadFont('packages/lucide_icons_flutter/Lucide', '$lucide/lucide.ttf');
    for (final w in [100, 200, 300, 400, 500, 600]) {
      await loadFont('packages/lucide_icons_flutter/Lucide$w', '$lucide/build_font/LucideVariable-w$w.ttf');
    }
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
  });

  final key = GlobalKey();
  Future<void> show(WidgetTester t, SchoolCtx s, Widget page, Size size, String name, {double text = 1, Future<void> Function()? then}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: School(
        ctx: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: schoolTheme(),
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    await then?.call();
    expect(t.takeException(), isNull, reason: name);
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() async {
      final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await r.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  for (final (label, size) in [('390', const Size(390, 1500)), ('1280', const Size(1280, 900))]) {
    testWidgets('kind choice $label', (t) async {
      await startShellTests(t);
      final (s, _) = await examSchool();
      await show(t, s, NewExamPage(term: hx(X.term), termName: 'Term 1'), size, 'kind_$label');
    });
    testWidgets('kept setup $label', (t) async {
      await startShellTests(t);
      final (s, _) = await examSchool();
      await show(t, s, const KeptSetupPage(), Size(size.width, size.width < 500 ? 2200 : 1500), 'kept_setup_$label');
    });
    testWidgets('kept exam page $label', (t) async {
      await startShellTests(t);
      final (s, who) = await examSchool();
      final exam = keptExam(s.db);
      for (var k = 0; k < 5; k++) {
        insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 40 + k * 7, 'marker': 1, 'status': 1, 'updated': 0});
      }
      for (var k = 0; k < 6; k++) {
        insertRow(s.db, 'results', {'student': who['Green']![k], 'item': eid(911), 'kind': 2, 'score': 30 + k, 'marker': 1, 'status': 1, 'updated': 0});
      }
      s.db.touch({'results'});
      await show(t, s, KeptExamPage(exam: exam), size, 'kept_page_$label');
    });
    testWidgets('results table $label', (t) async {
      await startShellTests(t);
      final (s, who) = await examSchool();
      final exam = keptExam(s.db);
      for (var k = 0; k < 4; k++) {
        insertRow(s.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 40 + k * 7, 'marker': 1, 'status': 1, 'updated': 0});
      }
      insertRow(s.db, 'exam_entries', {'student': who['Blue']![4], 'paper': eid(910), 'absent': 1, 'staff': X.tom, 'at': 1, 'changes': 1});
      s.db.touch({'results', 'exam_entries'});
      await show(t, s, KeptResultsPage(exam: exam, stream: hx(X.blue)), size, 'results_class_$label', then: () async {
        await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 5, English')));
        await t.pump();
        await t.enterText(find.byType(EditableText).last, '48');
      });
    });
    testWidgets('results by subject and by student $label', (t) async {
      await startShellTests(t);
      final (s, who) = await examSchool();
      final exam = keptExam(s.db);
      await show(t, s, KeptResultsPage(exam: exam, stream: hx(X.blue), paper: paperId(1), view: 1), size, 'results_subject_$label');
      await show(t, s, KeptResultsPage(exam: exam, stream: hx(X.blue), student: hx(who['Blue']![0]), view: 2), size, 'results_student_$label');
    });
    testWidgets('import check $label', (t) async {
      await startShellTests(t);
      final (s, who) = await examSchool();
      keptExam(s.db);
      final exam = hexOf(eid(900));
      final text = ['Adm\tMathematics\tEnglish\tScience Paper 1\tScience Practical', for (var k = 0; k < 5; k++) '${1000 + 6 + k}\t${50 + k}\t${40 + k}\t${30 + k}\t${20 + k}', '9999\t10\t11\t12\t13', '1007\t120\tabs\t3.5\tx'].join('\n');
      await show(t, s, KeptImportPage(exam: exam), size, 'import_source_$label');
      await t.enterText(find.byType(EditableText).last, text);
      await t.pump();
      await t.tap(find.text('Use this'));
      await t.pumpAndSettle();
      await show(t, s, KeptImportPage(exam: exam), size, 'import_x_$label');
      void unused() => who;
    });
  }

  for (final (label, size) in [('390', const Size(390, 1800)), ('1280', const Size(1280, 1100))]) {
    for (var step = 0; step < 8; step++) {
      testWidgets('step ${step + 1} $label', (t) async {
        await startShellTests(t);
        final (s, _) = await examSchool();
        final plan = startingPlan(s.db, termNumber: 1);
        final c = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End of term', starts: DateTime.utc(2027, 2, 1).millisecondsSinceEpoch, ends: DateTime.utc(2027, 2, 12).millisecondsSinceEpoch, step: step);
        plan.reached = 7;
        await show(t, s, ExamStepsPage(ctl: c), size, 'step${step + 1}_$label');
      });
    }
    testWidgets('the exam made $label', (t) async {
      await startShellTests(t);
      final (s, _) = await examSchool();
      final exam = await autoExam(s);
      await show(t, s, ExamGeneratePage(exam: exam), size, 'generate_$label');
      await show(t, s, AutoExamPage(exam: exam), size, 'auto_$label');
      await show(t, s, ExamTimetablePage(exam: exam), size, 'tt_all_$label');
      await show(t, s, ExamTimetablePage(exam: exam, view: 'class'), size, 'tt_class_$label');
      await show(t, s, ExamTimetablePage(exam: exam, view: 'staff'), size, 'tt_staff_$label');
      await show(t, s, ExamPapersPage(exam: exam), size, 'papers_$label');
    });
  }
}

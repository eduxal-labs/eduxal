// Pictures (phone 390 and wide 1280, the real theme and fonts, believable made-up data) of the pages of the exam page, only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/exams/page_shots_test.dart). They are not kept in the repository.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_page.dart';
import 'package:eduxal_school/exams/fill_results.dart';
import 'package:eduxal_school/exams/exam_setup.dart';
import 'package:eduxal_school/screens/office_exams.dart' show ExamsArea;
import 'package:eduxal_school/exams/steps_ctl.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:eduxal_school/exams/plan.dart';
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
import 'page_test.dart' show teacherOfMaths;
import 'package:eduxal_school/exams/exam_actions.dart' show markSheetTables;
import 'package:eduxal_school/exams/tt_pdf.dart' show examTablesPdf;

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

  /// A school of Form 4 (two classes of 28) and Form 3 (one of 24) with an exam sat in all three, most of the marks in.
  Future<(SchoolCtx, String, Map<String, List<dynamic>>)> busy({bool owner = true}) async {
    final (s, who) = await examSchool(owner: owner, kids: 28);
    final exam = keptExam(s.db, papers: [
      ('Mathematics', X.form4, X.maths4, 100, ''),
      ('English', X.form4, X.english4, 100, ''),
      ('Science', X.form4, X.science4, 60, 'Paper 1'),
      ('Science', X.form4, X.science4, 40, 'Practical'),
      ('Art', X.form4, X.art4, 50, ''),
      ('Mathematics', X.form3, X.maths3, 80, ''),
    ]);
    for (final cls in ['Blue', 'Green']) {
      for (final (i, kid) in who[cls]!.indexed) {
        for (final p in [0, 1, 2, 3]) {
          if (cls == 'Green' && p == 1 && i > 20) continue;
          final max = [100, 100, 60, 40][p];
          insertRow(s.db, 'results', {'student': kid, 'item': eid(910 + p), 'kind': 2, 'score': (max * (0.35 + ((i * 7 + p * 3 + (cls == 'Blue' ? 0 : 5)) % 13) / 20)).round().clamp(0, max), 'marker': 1, 'status': 1, 'updated': 0});
        }
      }
    }
    for (final (i, kid) in who['Third']!.indexed) {
      insertRow(s.db, 'results', {'student': kid, 'item': eid(915), 'kind': 2, 'score': 30 + (i * 5) % 40, 'marker': 1, 'status': 1, 'updated': 0});
    }
    insertRow(s.db, 'reports', {'id': eid(992), 'student': who['Blue']![0], 'term': X.term, 'exam': bytesOf(exam), 'stream': X.blue, 'mean': 6120, 'status': 0, 'updated': 5});
    insertRow(s.db, 'reports', {'id': eid(993), 'student': who['Green']![0], 'term': X.term, 'exam': bytesOf(exam), 'stream': X.green, 'mean': 5830, 'status': 0, 'updated': 5});
    s.db.touch({'results', 'reports', 'papers', 'exams'});
    return (s, exam, who);
  }

  for (final (label, size) in [('390', const Size(390, 1500)), ('1280', const Size(1280, 1000))]) {
    testWidgets('exam page, the office $label', (t) async {
      await startShellTests(t);
      final (s, exam, _) = await busy();
      await show(t, s, ExamPage(exam: exam), size, 'page_office_$label');
    });
    testWidgets('exam page, a teacher $label', (t) async {
      await startShellTests(t);
      final (s0, exam, _) = await busy(owner: false);
      final me = teacherOfMaths(s0);
      insertRow(s0.db, 'paper_log', {'id': eid(990), 'paper': eid(910), 'exam': bytesOf(exam), 'before': 100, 'after': 80, 'staff': X.ben, 'at': DateTime.now().millisecondsSinceEpoch - 86400000});
      s0.db.execute('UPDATE papers SET marks = 80 WHERE id = ?', [eid(910)]);
      s0.db.touch({'paper_log', 'papers'});
      await show(t, me, ExamPage(exam: exam), size, 'page_teacher_$label');
    });
    testWidgets('exams list $label', (t) async {
      await startShellTests(t);
      final (s, _, _) = await busy();
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'exams', {'id': eid(700), 'name': 'Opening test', 'term': X.term, 'starts': now - 20 * 86400000, 'ends': now - 19 * 86400000, 'status': 4, 'staff': X.office, 'created': now, 'updated': now, 'kind': 2});
      insertRow(s.db, 'exams', {'id': eid(701), 'name': 'End of term, made by the app', 'term': X.term, 'starts': now + 30 * 86400000, 'ends': now + 40 * 86400000, 'status': 0, 'staff': X.office, 'created': now, 'updated': now, 'kind': 1});
      s.db.touch({'exams'});
      await show(t, s, const ExamsArea(), size, 'list_$label');
      await t.pumpWidget(const SizedBox.shrink());
      await show(t, s, const ExamsArea(tab: 'requests'), size, 'requests_$label');
    });
    testWidgets('exam set-up $label', (t) async {
      await startShellTests(t);
      final (s, _, _) = await busy();
      await show(t, s, const ExamSetupPage(), Size(size.width, size.width < 500 ? 1500 : 1100), 'setup_closed_$label');
      await show(t, s, const ExamSetupPage(), Size(size.width, size.width < 500 ? 1700 : 1300), 'setup_open_$label', then: () async {
        await t.tap(find.bySemanticsLabel(RegExp(r'^Form 4\. ')));
        await t.pumpAndSettle();
      });
    });
    testWidgets('fill in one subject $label', (t) async {
      await startShellTests(t);
      final (s, exam, _) = await busy();
      await show(t, s, FillResultsPage(exam: exam, stream: hx(X.blue), paper: paperId(0), view: 1), Size(size.width, size.width < 500 ? 1900 : 1300), 'fill_subject_$label');
    });
    testWidgets('subjects of the steps $label', (t) async {
      await startShellTests(t);
      final (s, _, _) = await busy();
      final plan = startingPlan(s.db, termNumber: 1);
      final c = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End of term', starts: DateTime.utc(2027, 2, 1).millisecondsSinceEpoch, ends: DateTime.utc(2027, 2, 12).millisecondsSinceEpoch, step: 2);
      plan.reached = 7;
      await show(t, s, ExamStepsPage(ctl: c), size, 'steps_subjects_$label', then: () async {
        await t.tap(find.bySemanticsLabel(RegExp(r'^Form 4\. ')));
        await t.pumpAndSettle();
      });
    });
    testWidgets('exam made by the app $label', (t) async {
      await startShellTests(t);
      final (s, _, _) = await busy();
      final exam = await autoExam(s);
      await show(t, s, ExamPage(exam: exam), size, 'page_auto_$label');
    });
  }

  testWidgets('mark sheets as a PDF', (t) async {
    await startShellTests(t);
    final (s, exam, _) = await busy();
    final pdf = await t.runAsync(() => examTablesPdf(school: 'Test School', tables: markSheetTables(s, exam).take(3).toList()));
    Directory(out).createSync(recursive: true);
    File('$out/mark_sheets.pdf').writeAsBytesSync(pdf!);
  });
}

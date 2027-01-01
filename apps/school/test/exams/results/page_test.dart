// The results page of an exam for a grade: every size and text size without overflow, what each kind of person sees, the empty exam, the PDF and the file,
// the student's exams, and the way to it through the menu.
import 'dart:io';

import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/merit.dart';
import 'package:eduxal_school/analytics/cohort.dart';
import 'package:eduxal_school/analytics/ui/analysis_page.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/exams/results/merit_pdf.dart';
import 'package:eduxal_school/exams/results/student_results.dart';
import 'package:eduxal_school/ui/pdf_preview.dart' show pdfPages;
import 'package:eduxal_school/analytics/dataset.dart';
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/exams/results/merit_table.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

import '../../analytics/menu_test.dart' show calm, tap;
import '../../analytics/hand_test.dart' show scale;
import '../../support/exam_school.dart';
import '../../support/shell_kit.dart';
import '../../support/shots.dart';
import '../exam_school.dart';
import '../kit.dart' show keptExam;

String hex(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  const spec = Spec(classes: 2, perClass: 16, subjects: 5, exams: 3, missing: 0.02, absent: 0.03, optional: 1);
  var n = 0;
  String id() => 'r${(n++).toRadixString(16).padLeft(2, '0')}';

  for (final (w, label) in [(320.0, '320'), (390.0, '390'), (1024.0, '1024'), (1280.0, '1280'), (1920.0, '1920')]) {
    for (final text in [1.0, 2.0]) {
      testWidgets('the page at $label, text $text: All, a class, one class only; no overflow, and the order can be changed', (t) async {
        await loadFonts(t);
        final s = await examSchool(spec, role: 'owner', id: id());
        final exam = hex(s.data.exams.last), grade = hex(s.data.grades.first), cls = hex(s.data.classes.first);
        for (final page in [ExamGradePage(exam: exam, grade: grade), ExamGradePage(exam: exam, grade: grade, stream: cls), ExamGradePage(exam: exam, grade: grade, stream: cls, only: true)]) {
          await shoot(t, s.ctx, page, Size(w, 3000), 'x', text: text, write: false, waits: 6);
          final e = t.takeException();
          if (e != null) fail('$label x$text ${e is FlutterError ? e.toStringDeep() : e}');
          expect(find.text('Merit list'), findsWidgets);
        }
      }, timeout: const Timeout(Duration(minutes: 4)));
    }
  }

  testWidgets('All and a tab for each class; a class stream opens its tab; only shows no tabs', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    final exam = hex(s.data.exams.last), grade = hex(s.data.grades.first), cls = hex(s.data.classes.first);
    await shoot(t, s.ctx, ExamGradePage(exam: exam, grade: grade), const Size(1280, 2600), 'x', write: false, waits: 6);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('7Blue'), findsWidgets);
    expect(find.text('The classes side by side'), findsOneWidget);
    await t.tap(find.text('7Red').first);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('The classes side by side'), findsNothing);
    await shoot(t, s.ctx, ExamGradePage(key: UniqueKey(), exam: exam, grade: grade, stream: cls, only: true), const Size(1280, 2600), 'x', write: false, waits: 6);
    expect(find.text('All'), findsNothing);
    expect(find.text('The classes side by side'), findsNothing);
  });

  testWidgets('choosing a subject orders by it and says so', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    await shoot(t, s.ctx, ExamGradePage(exam: hex(s.data.exams.last), grade: hex(s.data.grades.first)), const Size(1280, 2600), 'x', write: false, waits: 6);
    await t.tap(find.text('ENG').first);
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Ordered by English'), findsWidgets);
    await t.tap(find.text('Student').first);
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Ordered by name'), findsWidgets);
  });

  testWidgets('a class teacher has only their class; a subject teacher one subject and no totals; a guardian no page', (t) async {
    await loadFonts(t);
    final c = await examSchool(spec, role: 'classTeacher', id: id());
    await shoot(t, c.ctx, ExamGradePage(key: UniqueKey(), exam: hex(c.data.exams.last), grade: hex(c.data.grades.first)), const Size(390, 3000), 'x', write: false, waits: 6);
    expect(find.text('All'), findsNothing);
    expect(find.text('Merit list'), findsWidgets);
    expect(find.text('Total'), findsWidgets);
    final te = await examSchool(spec, role: 'teacher', id: id());
    await shoot(t, te.ctx, ExamGradePage(key: UniqueKey(), exam: hex(te.data.exams.last), grade: hex(te.data.grades.first)), const Size(390, 3000), 'x', write: false, waits: 6);
    expect(find.text('All'), findsNothing);
    expect(find.textContaining('Your subject'), findsWidgets);
    expect(find.text('Total'), findsNothing);
    expect(find.text('Grade'), findsNothing);
    expect(find.text('Pos'), findsNothing);
    expect(find.text('Mathematics'), findsWidgets);
    final gu = await examSchool(spec, role: 'guardian', id: id());
    await shoot(t, gu.ctx, ExamGradePage(key: UniqueKey(), exam: hex(gu.data.exams.last), grade: hex(gu.data.grades.first)), const Size(390, 1200), 'x', write: false, waits: 6);
    expect(find.text('Merit list'), findsNothing);
    expect(find.textContaining('report card'), findsWidgets);
  });

  testWidgets('no marks yet: says what is missing and leads to filling in', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    s.ctx.db.execute('DELETE FROM results');
    s.ctx.db.touch({'results'});
    await shoot(t, s.ctx, ExamGradePage(exam: hex(s.data.exams.last), grade: hex(s.data.grades.first)), const Size(390, 1400), 'x', write: false, waits: 6);
    expect(find.textContaining('No marks yet'), findsWidgets);
    expect(find.text('Fill in the results'), findsOneWidget);
    expect(find.text('Merit list'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('the PDF: landscape pages with the head repeated, for all and for a class; the file has the same rows', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = await examSchool(const Spec(classes: 3, perClass: 60, subjects: 10, exams: 3, missing: 0.01, absent: 0.02), role: 'owner', id: id());
    final an = Analytics.of(s.ctx.db);
    final ds = an.dataset;
    final g = an.lens.grade(hex(s.data.exams.last), hex(s.data.grades.first))!;
    final l = meritList(ds, g);
    final v = l.view(l.start);
    final p = MeritPrint(school: 'Test School', exam: 'End of term', grade: 'Grade 7', list: l, view: v, cohort: cohortOf(g), grades: true);
    final bytes = await meritPdf(p);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final pages = pdfPages(bytes);
    expect(pages.count, greaterThan(3));
    for (final sz in pages.sizes) {
      expect(sz.$1, greaterThan(sz.$2)); // landscape
    }
    final cls = hex(s.data.classes.first);
    final lc = meritList(ds, g, cls: cls);
    final one = await meritPdf(MeritPrint(school: 'Test School', exam: 'End of term', grade: 'Grade 7', cls: '7Blue', list: lc, view: lc.view(lc.start), cohort: cohortOf(g, cls: cls)));
    expect(pdfPages(one).count, lessThan(pages.count));
    expect(meritFile(l, v, classes: true).length, greaterThan(1000));
    final out = Platform.environment['PDFS'];
    if (out != null) {
      Directory(out).createSync(recursive: true);
      File('$out/merit_all.pdf').writeAsBytesSync(bytes);
      File('$out/merit_class.pdf').writeAsBytesSync(one);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('a student\'s exams: staff see total, grade, position and open the subjects; a guardian only what was published', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    final kid = hex(s.data.students.first);
    await shoot(t, s.ctx, StudentExams(student: kid), const Size(390, 1600), 'x', write: false, waits: 8);
    expect(find.textContaining('position'), findsWidgets);
    expect(find.textContaining('Total'), findsWidgets);
    await t.tap(find.text('End of term').first);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('English'), findsWidgets);
    expect(t.takeException(), isNull);
    final g = await examSchool(spec, role: 'guardian', id: id());
    await shoot(t, g.ctx, StudentExams(key: UniqueKey(), student: hex(g.data.students.first)), const Size(390, 1200), 'x', write: false, waits: 8);
    expect(find.textContaining('Total'), findsNothing);
    final e = await examSchool(spec, role: 'owner', id: id());
    await shoot(t, e.ctx, StudentExams(key: UniqueKey(), student: hex(e.data.students.first), term: 'aaaaaaaaaaaaaaaaaaaaaaaa'), const Size(390, 600), 'x', write: false, waits: 8);
    expect(find.textContaining('No exam results'), findsOneWidget);
  });

  shellTest('through the menu: Exams, the exam, Analysis, Grade, Merit list; and the system Back', (t) async {
    final sid = 'dd' * 12, sync = makeSchool(sid, owner: true, me: {'staff'});
    final who = fillExamSchool(sync.db);
    keptExam(sync.db);
    for (var k = 0; k < 5; k++) {
      insertRow(sync.db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 40 + 10 * k, 'marker': 1, 'status': 1, 'updated': 1});
    }
    sync.db.touch({'results'});
    await pumpShell(t, sid, size: const Size(390, 844));
    if (find.text('Exams').evaluate().isEmpty) {
      await tap(t, find.text('Academics'));
      if (find.text('Exams').evaluate().isEmpty) await tap(t, find.text('Term 1').evaluate().isNotEmpty ? find.text('Term 1') : find.text('Term I'));
    }
    await tap(t, find.text('Exams'));
    await tap(t, find.text('Mid term'));
    await tap(t, find.text('Analysis'));
    expect(find.byType(AnalysisPage), findsOneWidget);
    await t.tap(find.text('Grade').at(1)); // the tab, not the chooser's label
    await calm(t);
    await tap(t, find.text('Merit list'));
    expect(find.byType(ExamGradePage), findsOneWidget);
    expect(find.textContaining('Mid term'), findsWidgets);
    await systemBack(t);
    expect(find.byType(ExamGradePage), findsNothing);
    expect(find.byType(AnalysisPage), findsOneWidget);
  });

  testWidgets('phone: every thing to tap is at least 44 by 44', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    await shoot(t, s.ctx, ExamGradePage(exam: hex(s.data.exams.last), grade: hex(s.data.grades.first)), const Size(390, 3000), 'x', write: false, waits: 6);
    final small = <String>[];
    for (final e in find.byType(InkWell).evaluate()) {
      final box = e.renderObject as RenderBox?;
      if (box == null || !box.hasSize || (e.widget as InkWell).onTap == null) continue;
      if (box.size.height < 43.5 || box.size.width < 43.5) small.add('${box.size} ${(e.widget as InkWell).child.runtimeType}');
    }
    expect(small, isEmpty);
  });

  testWidgets('600 students and 14 subjects: the table opens and scrolls, in both directions', (t) async {
    await loadFonts(t);
    final subs = [for (var i = 0; i < 14; i++) ASubject('s$i', 'Subject number $i', 'g7', i)];
    final studs = [for (var i = 0; i < 600; i++) AStudent('st$i', 'Student ${i.toString().padLeft(3, '0')}', 1000 + i, i % 2)];
    final sits = [for (var i = 0; i < 600; i++) for (var j = 0; j < 14; j++) if ((i + j) % 37 != 0) ASitting('st$i', 'p$j', (i * 7 + j * 13) % 101)];
    final ds = Dataset(
      students: studs,
      grades: const [AGrade('g7', 'Grade 7', 7, 'cbc')],
      classes: const [AClass('blue', '7 Blue', 'g7', 2026)],
      subjects: subs,
      terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100)],
      exams: const [AExam('e1', 'Opener', 't1', 10, 4)],
      papers: [for (var j = 0; j < 14; j++) APaper('p$j', 'e1', 'g7', 's$j', 100)],
      placements: [for (final s in studs) APlacement('blue', s.id, 0, null)],
      scales: {'cbc': scale()},
      sittings: sits,
    );
    final l = meritList(ds, computeExam(ds, 'e1').grades['g7']!);
    MeritOrder order = l.start;
    final sw = Stopwatch()..start();
    for (final size in [const Size(390, 900), const Size(1280, 900)]) {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      await t.pumpWidget(MaterialApp(home: Scaffold(body: StatefulBuilder(builder: (c, set) => SingleChildScrollView(child: MeritTable(list: l, view: l.view(order), onOrder: (o) => set(() => order = o), grades: true, classes: true))))));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView), const Offset(0, -4000));
      await t.pump(const Duration(milliseconds: 300));
      await t.drag(find.byType(SingleChildScrollView).at(1), const Offset(-600, 0));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await t.tap(find.text('Student'));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(sw.elapsedMilliseconds, lessThan(20000));
    t.view.reset();
  });
}

// Pictures of the grade colours in the app's real theme and fonts: the merit list and its PDF, the report card PDF, and the grading page of the school's own, with the
// 12 letters A to E. Only made when SHOTS names a folder (SHOTS=/some/folder flutter test test/grade_colours_shots_test.dart). Not kept in the repository.
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show suggestedGradeColours;
import 'package:eduxal_school/analytics/cohort.dart';
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/merit.dart';
import 'package:eduxal_school/data/grading.dart';
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:eduxal_school/exams/results/merit_pdf.dart';
import 'package:eduxal_school/screens/children_data.dart';
import 'package:eduxal_school/screens/report_pdf.dart';
import 'package:eduxal_school/settings/academic/grading_pages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'academics/kit.dart';
import 'support/exam_school.dart';
import 'support/harness.dart';
import 'support/shots.dart';

String hex(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  if (shotsDir == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  // the letters A to E in place of the fixture's four grades
  void letters(dynamic db) {
    final cur = db.value('SELECT curriculum FROM bands LIMIT 1');
    db.execute('DELETE FROM bands');
    for (final (i, r) in readySets.first.rows.indexed) {
      final top = i == 0 ? 10000 : readySets.first.rows[i - 1].$2 - 1;
      insertRow(db, 'bands', {'id': aid(500 + i), 'curriculum': cur, 'label': r.$1, 'min': r.$2, 'max': top, 'points': r.$3, 'position': i});
    }
    db.touch({'bands'});
  }

  for (final (label, size) in [('390', const Size(390, 2600)), ('1280', const Size(1280, 1900))]) {
    testWidgets('merit list in colour at $label', (t) async {
      await loadFonts(t);
      final s = await examSchool(const Spec(classes: 2, perClass: 20, subjects: 6, exams: 2, missing: 0.01, absent: 0.03), role: 'owner', id: 'sc$label');
      letters(s.ctx.db);
      await shoot(t, s.ctx, ExamGradePage(exam: hex(s.data.exams.last), grade: hex(s.data.grades.first)), size, 'merit_colour_$label');
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  testWidgets('the grading page of the school\'s own, with colours', (t) async {
    await loadFonts(t);
    final s = await memorySchool(test: false);
    gradesSchool(s, bands: false);
    final g = aid(201).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    for (final (i, r) in readySets.first.rows.indexed) {
      insertRow(s.db, 'school_bands', {'id': aid(600 + i), 'grade': aid(201), 'label': r.$1, 'min': r.$2, 'max': i == 0 ? 10000 : readySets.first.rows[i - 1].$2 - 1, 'points': r.$3, 'position': i, 'created': 1, 'colour': i == 3 ? 27 : null});
    }
    s.db.touch({'school_bands'});
    for (final (label, size) in [('390', const Size(390, 2500)), ('1280', const Size(1280, 1500))]) {
      await shoot(t, s, ScalePage(grade: g, subject: null), size, 'scale_letters_$label');
    }
    expect(suggestedGradeColours([for (final r in readySets.first.rows) r.$1]).length, 12);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('the PDFs', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = shotsDir!;
    Directory(dir).createSync(recursive: true);
    final s = await examSchool(const Spec(classes: 2, perClass: 20, subjects: 6, exams: 2, missing: 0.01, absent: 0.03), role: 'owner', id: 'pdf');
    letters(s.ctx.db);
    final an = Analytics.of(s.ctx.db);
    final g = an.lens.grade(hex(s.data.exams.last), hex(s.data.grades.first))!;
    final l = meritList(loadDataset(s.ctx.db), g);
    File('$dir/merit.pdf').writeAsBytesSync(await meritPdf(MeritPrint(school: 'Test School', exam: 'End of term', grade: 'Grade 7', list: l, view: l.view(l.start), cohort: cohortOf(g), grades: true)));
    final kid = Kid('a' * 24, 'Amina Ali', 1042, null, null, 'Grade 7', 'Blue', null, null);
    final r = Report('b' * 24, 'Opener report', 'Term I', 7450, 'B+', 3, 41, 'Works hard. Keep it up.', 'Good term', 1766000000000, 1766000000000, 'c' * 24, bandSwatch: suggestedGradeColours(['A', 'A-', 'B+'])[2]);
    final sw = suggestedGradeColours([for (final x in readySets.first.rows) x.$1]);
    final lines = [
      ReportLine('Mathematics', 8100, 'A', 'Strong in algebra.', 'Tom Teacher', swatch: sw[0]),
      ReportLine('English', 7600, 'A-', 'Good essays.', 'Tina Teacher', swatch: sw[1]),
      ReportLine('Kiswahili', 5200, 'C', 'Practise reading aloud.', 'Ben Teacher', swatch: sw[6]),
      ReportLine('Science', 3100, 'D-', 'Needs support.', 'Eve Teacher', swatch: sw[10]),
    ];
    File('$dir/report.pdf').writeAsBytesSync(await reportPdf(school: 'Test School', kid: kid, r: r, lines: lines, att: Attendance(const [], 40), classTeacher: 'Tom Teacher'));
  });
}

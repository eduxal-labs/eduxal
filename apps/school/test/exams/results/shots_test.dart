// Pictures of the results page of an exam (tabs, figures, merit list) at phone 390 and wide 1280, in the app's real theme and fonts, and of the PDF.
// Only made when SHOTS names a folder (SHOTS=/some/folder flutter test test/exams/results/shots_test.dart). Not kept in the repository.
import 'package:eduxal_school/exams/results/grade_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/exam_school.dart';
import '../../support/shots.dart';

String hex(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  if (shotsDir == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  const spec = Spec(classes: 3, perClass: 24, subjects: 9, exams: 3, missing: 0.01, absent: 0.03, optional: 1);
  for (final (label, size) in [('390', const Size(390, 2600)), ('1280', const Size(1280, 1900))]) {
    for (final who in ['all', 'class']) {
      testWidgets('results page $who at $label', (t) async {
        await loadFonts(t);
        final s = await examSchool(spec, role: 'owner', id: 'f${who.length}${label.length}');
        final page = ExamGradePage(exam: hex(s.data.exams.last), grade: hex(s.data.grades.first), stream: who == 'class' ? hex(s.data.classes.first) : null);
        await shoot(t, s.ctx, page, size, 'results_${who}_$label');
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  }

  testWidgets('results page, text size 2, at 390', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: 'f9');
    await shoot(t, s.ctx, ExamGradePage(exam: hex(s.data.exams.last), grade: hex(s.data.grades.first)), const Size(390, 4200), 'results_all_390_x2', text: 2);
  });
}

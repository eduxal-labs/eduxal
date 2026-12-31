// Pictures of every part of the analysis, for a small school and a large one, phone 390 and wide 1280, as principal, class teacher, subject
// teacher and guardian. Only when SHOTS is set (SHOTS=/some/folder flutter test test/analytics/shots_test.dart). Not kept in the repository.
import 'package:eduxal_school/analytics/ui/analysis_page.dart';
import 'package:eduxal_school/analytics/ui/env.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/exam_school.dart';
import '../support/shots.dart';

void main() {
  if (shotsDir == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  const spec = Spec(classes: 2, perClass: 32, subjects: 6, exams: 3, lastYear: true, answers: true, missing: 0.01, absent: 0.02, optional: 1);

  for (final (label, size) in [('390', const Size(390, 3600)), ('1280', const Size(1280, 2600))]) {
    for (final tab in PageTab.values) {
      testWidgets('small school, principal, $label, ${tab.name}', (t) async {
        await loadFonts(t);
        final s = await examSchool(spec, role: 'owner', id: 'a${tab.index}${label.length}');
        final cls = hexOf0(s.data.classes.first);
        await shoot(t, s.ctx, AnalysisPage(tab: tab, cls: tab == PageTab.klass || tab == PageTab.student ? cls : null, student: tab == PageTab.student ? hexOf0(s.data.students.first) : null), size, 'small_${label}_${tab.name}');
      });
    }
  }

  for (final (label, size) in [('390', const Size(390, 3600)), ('1280', const Size(1280, 2600))]) {
    for (final tab in [PageTab.overview, PageTab.grade, PageTab.attention, PageTab.compare]) {
      testWidgets('large school, principal, $label, ${tab.name}', (t) async {
        await loadFonts(t);
        final s = await examSchool(large, role: 'owner', id: 'b${tab.index}${label.length}');
        await shoot(t, s.ctx, AnalysisPage(tab: tab), size, 'large_${label}_${tab.name}');
      }, timeout: const Timeout(Duration(minutes: 4)));
    }
  }
}

String hexOf0(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

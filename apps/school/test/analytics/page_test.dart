// The page itself: every part at phone and wide sizes and at text size 2 without overflow, for each kind of person, with no exam, one exam and
// results only, the system Back button, and targets of 44 pixels.
import 'package:eduxal_school/analytics/ui/analysis_page.dart';
import 'package:eduxal_school/analytics/ui/env.dart';
import 'package:eduxal_school/analytics/ui/family_page.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

import '../support/exam_school.dart';
import '../support/page_name.dart';
import '../support/shots.dart';

String hex(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  const spec = Spec(classes: 2, perClass: 16, subjects: 5, exams: 3, lastYear: true, answers: true, missing: 0.02, absent: 0.03, optional: 1);
  var n = 0;
  String id() => 'c${(n++).toRadixString(16).padLeft(2, '0')}';

  for (final (w, label) in [(320.0, '320'), (390.0, '390'), (1024.0, '1024'), (1280.0, '1280'), (1920.0, '1920')]) {
    for (final text in [1.0, 2.0]) {
      testWidgets('every part at $label, text $text, without overflow', (t) async {
        await loadFonts(t);
        final s = await examSchool(spec, role: 'owner', id: id());
        for (final tab in PageTab.values) {
          await shoot(t, s.ctx, AnalysisPage(tab: tab, cls: hex(s.data.classes.first), student: tab == PageTab.student ? hex(s.data.students.first) : null), Size(w, 4200), 'x', text: text, write: false, waits: 6);
          expect(t.takeException(), isNull, reason: '${tab.name} at $label x$text');
          expect(pageNamed('Analysis'), findsWidgets);
        }
      }, timeout: const Timeout(Duration(minutes: 4)));
    }
  }

  for (final role in ['head', 'classTeacher', 'teacher']) {
    testWidgets('$role opens the page and every part, at phone size and text size 2', (t) async {
      await loadFonts(t);
      final s = await examSchool(spec, role: role, id: id());
      for (final tab in PageTab.values) {
        await shoot(t, s.ctx, AnalysisPage(tab: tab, cls: hex(s.data.classes.first)), const Size(390, 3600), 'x', text: 2, write: false, waits: 6);
        expect(t.takeException(), isNull, reason: '$role ${tab.name}');
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  testWidgets('a teacher sees no whole-class numbers: no other class, no mark list totals', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'teacher', id: id());
    await shoot(t, s.ctx, AnalysisPage(tab: PageTab.klass, cls: hex(s.data.classes.first)), const Size(390, 3600), 'x', write: false, waits: 8);
    expect(find.text('Position'), findsNothing);
    expect(find.text('Total'), findsNothing);
    expect(find.textContaining('whole class'), findsWidgets);
    expect(find.text('Grade'), findsNothing);
  });

  testWidgets('a guardian sees their child only, in kind words, and no class numbers', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'guardian', id: id());
    await shoot(t, s.ctx, ChildProgressPage(student: hex(s.data.students.first)), const Size(390, 3600), 'x', write: false, waits: 8);
    expect(t.takeException(), isNull);
    expect(pageNamed('Progress'), findsWidgets);
    expect(find.textContaining('Class mean'), findsNothing);
    expect(find.textContaining('against the class'), findsNothing);
    // someone else's child is refused
    await shoot(t, s.ctx, ChildProgressPage(student: hex(s.data.students[1])), const Size(390, 900), 'x', write: false, waits: 8);
    expect(find.textContaining('your own children'), findsOneWidget);
  });

  testWidgets('a person with no right is told so', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'nobody', id: id());
    await shoot(t, s.ctx, const AnalysisPage(), const Size(390, 900), 'x', write: false, waits: 8);
    expect(find.textContaining('may not see'), findsOneWidget);
  });

  for (final (label, sp) in [
    ('no exam', const Spec(exams: 0, classes: 1, perClass: 5, subjects: 3)),
    ('one exam', const Spec(exams: 1, classes: 1, perClass: 12, subjects: 3)),
    ('results only, no answers, one paper each', const Spec(exams: 2, classes: 2, perClass: 10, subjects: 3, twoPapers: false, answers: false)),
  ]) {
    testWidgets('$label: every part works', (t) async {
      await loadFonts(t);
      final s = await examSchool(sp, role: 'owner', id: id());
      for (final tab in PageTab.values) {
        await shoot(t, s.ctx, AnalysisPage(tab: tab, cls: s.data.classes.isEmpty ? null : hex(s.data.classes.first)), const Size(390, 3000), 'x', write: false, waits: 6);
        expect(t.takeException(), isNull, reason: '$label ${tab.name}');
      }
      if (label == 'no exam') expect(find.textContaining('No exam'), findsOneWidget);
      if (label == 'one exam') {
        await shoot(t, s.ctx, const AnalysisPage(tab: PageTab.student), const Size(390, 3000), 'x', write: false, waits: 6);
        expect(find.textContaining('first exam'), findsWidgets);
      }
    });
  }

  testWidgets('the system Back button leaves the page', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    await shoot(t, s.ctx, Builder(builder: (c) => Center(child: TextButton(onPressed: () => openAnalysis(c), child: const Text('open')))), const Size(390, 800), 'x', write: false, waits: 2);
    await t.tap(find.text('open'));
    await t.pump(const Duration(seconds: 2));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(pageNamed('Analysis'), findsWidgets);
    expect(await t.binding.handlePopRoute(), isTrue);
    await t.pumpAndSettle();
    expect(pageNamed('Analysis'), findsNothing);
  });

  testWidgets('tap targets on a phone are at least 44 pixels', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    for (final tab in [PageTab.klass, PageTab.attention, PageTab.compare]) {
      await shoot(t, s.ctx, AnalysisPage(tab: tab, cls: hex(s.data.classes.first)), const Size(390, 3000), 'x', write: false, waits: 6);
      for (final b in find.byType(IconButton).evaluate()) {
        final size = t.getSize(find.byWidget(b.widget));
        expect(size.width >= 44 && size.height >= 44, isTrue, reason: '${tab.name} icon button $size');
      }
      for (final b in find.byType(TextButton).evaluate()) {
        expect(t.getSize(find.byWidget(b.widget)).height >= 44, isTrue, reason: '${tab.name} text button');
      }
    }
  });

  testWidgets('charts are readable in dark too', (t) async {
    await loadFonts(t);
    final s = await examSchool(spec, role: 'owner', id: id());
    await shoot(t, s.ctx, AnalysisPage(tab: PageTab.student, cls: hex(s.data.classes.first), student: hex(s.data.students.first)), const Size(390, 3000), 'dark_student', dark: true, waits: 8);
    expect(t.takeException(), isNull);
  });
}

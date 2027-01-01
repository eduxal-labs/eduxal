// The Academics menu: no child called Terms; a click on Academics opens the page of its own (the academic years) and opens the group, its other
// children stay and each opens its own page (never the Subjects, which are in Settings), on the open sidebar and on the folded one.
import 'package:eduxal_school/screens/academics.dart' show AcademicsScreen, TermPage;
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/session.dart' show session;
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter/widgets.dart' show Size, ValueKey;
import 'package:flutter_test/flutter_test.dart';

import 'support/shell_kit.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('no row of the menu opens a page that is not its own, for everyone', (t) async {
    await startShellTests(t);
    for (final w in whos) {
      final a = Access0.of(schoolOf(w, full: true).db, w);
      final dests = {'today', 'more', for (final d in destsFor(a)) d.key};
      for (final n in navOf(a, hasCurrentTerm: true)) {
        for (final c in n.children) {
          final link = resolveKey(c.key, a, dests);
          if (const {'teaching', 'facilities', 'stock'}.contains(n.key)) continue; // their rows are destinations of their own
          final parts = c.key.split('.');
          expect(link, isNotNull, reason: '${w.name}: ${c.key}');
          expect(link!.dest, n.dest, reason: '${w.name}: ${c.key} stays in its own menu');
          final want = parts.last;
          final got = parts.length == 3 ? link.sub : (link.section ?? link.tab);
          expect(got, want, reason: '${w.name}: the row ${c.key} opens $want, not $got');
        }
      }
    }
  });

  testWidgets('Academics has no Terms child; its places are the sections of the term, and the page is its own', (t) async {
    await startShellTests(t);
    final owner = whos.first;
    final a = Access0.of(schoolOf(owner).db, owner);
    final academics = navOf(a, hasCurrentTerm: true).firstWhere((n) => n.key == 'academics');
    expect([for (final c in academics.children) c.label], isNot(contains('Terms')));
    expect([for (final c in academics.children) c.key], everyElement(startsWith('academics.')), reason: 'the page of Academics is not one of its rows');
    expect(academics.children.map((c) => c.key), containsAll(['academics.grades', 'academics.exams', 'academics.timetable']));
    expect(academics.page, isNotNull, reason: 'a click on Academics itself opens its page');
    final dests = {for (final d in destsFor(a)) d.key};
    for (final c in academics.children) {
      expect(resolveKey(c.key, a, dests)?.section, c.key.split('.').last, reason: '${c.key} opens its own section, not another page');
    }
    expect(resolveKey('academics.subjects', a, dests)?.dest, 'settings', reason: 'the old link to the Subjects goes to Settings');
    // no sections (no term yet): a plain row
    expect(navOf(a, hasCurrentTerm: false).firstWhere((n) => n.key == 'academics').children, isEmpty);
  });

  shellTest('wide: a click on Academics opens the academic years page and the group; each child opens its own page; Academics again goes back', (t) async {
    final s = schoolOf(whos.first, full: true);
    await pumpShell(t, s.id, size: const Size(1280, 800));
    await t.tap(find.byKey(const ValueKey('nav-academics')));
    await _settle(t);
    expect(find.byType(AcademicsScreen), findsOneWidget, reason: 'its own page');
    expect(find.byKey(const ValueKey('nav-academics.timetable')), findsOneWidget, reason: 'the group is open');
    expect(find.byKey(const ValueKey('nav-academics.exams')), findsOneWidget);
    for (final section in ['timetable', 'exams', 'grades']) {
      await t.tap(find.byKey(ValueKey('nav-academics.$section')));
      await _settle(t);
      final page = t.widget<TermPage>(find.byType(TermPage));
      expect(page.section, section, reason: 'the row of $section opens $section');
      // back to the page of Academics by a click on it
      await t.tap(find.byKey(const ValueKey('nav-academics')));
      await _settle(t);
      expect(find.byType(TermPage), findsNothing, reason: 'Academics is its own page again');
      expect(find.byType(AcademicsScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('nav-academics.timetable')), findsOneWidget, reason: 'the group stays open');
    }
    expect(t.takeException(), isNull);
  });

  shellTest('folded: the small menu of Academics begins with its page, then its places', (t) async {
    final s = schoolOf(whos.first, full: true);
    session.user.put('sidebar', 'folded');
    await pumpShell(t, s.id, size: const Size(1280, 800));
    await t.tap(find.byKey(const ValueKey('rail-academics')));
    await _settle(t);
    expect(find.byKey(const ValueKey('rail-academics-page')), findsOneWidget);
    expect(find.byKey(const ValueKey('rail-academics.exams')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('rail-academics-page')));
    await _settle(t);
    expect(find.byType(AcademicsScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

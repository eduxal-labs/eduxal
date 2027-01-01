// No page has a title (Geek, Jan 1): the open tab or the menu entry names the page. Going through every entry of the menu, at a phone's and
// a wide screen's size, no text in the page's own heading type repeats the name of a menu entry or a tab.
import 'package:eduxal_core/eduxal_core.dart' show Ex;
import 'package:eduxal_school/ui/kit.dart' show GroupTitle;
import 'package:eduxal_school/ui/nav.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

const _phone = Size(390, 844), _wide = Size(1280, 800);

Iterable<NavNode> _all(Iterable<NavNode> n) sync* {
  for (final x in n) {
    yield x;
    yield* _all(x.children);
  }
}

/// The words of every heading-type text on the page that are 17 or larger: what would be a page title.
List<String> headings(WidgetTester t) => [
  for (final w in t.widgetList<Text>(find.byType(Text)))
    if (w.style?.fontFamily == Ex.head && (w.style?.fontSize ?? 0) >= 17 && (w.data ?? w.textSpan?.toPlainText() ?? '').trim().isNotEmpty) (w.data ?? w.textSpan!.toPlainText()).trim(),
];

void main() {
  for (final (label, size) in [('phone', _phone), ('wide', _wide)]) {
    shellTest('no page repeats the menu in a title ($label)', (t) async {
      final s = schoolOf(whos.first, full: true);
      await pumpShell(t, s.id, size: size);
      final access = School.of(t.element(find.byType(Scaffold).first)).access;
      final nodes = _all(navOf(access, hasCurrentTerm: true)).toList();
      final names = {for (final n in nodes) n.label.toLowerCase(), 'today', 'home', 'settings', 'students', 'staff', 'guardians', 'departments', 'roles', 'grades', 'exams', 'timetable', 'terms', 'teachers', 'invites', 'requests', 'reports'};
      final faults = <String>[];
      for (final n in nodes) {
        School.of(t.element(find.byType(Scaffold).first)).openSection(n.key);
        for (var i = 0; i < 3; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        expect(t.takeException(), isNull, reason: n.key);
        final found = [for (final h in headings(t)) if (names.contains(h.toLowerCase())) h];
        if (found.isNotEmpty) faults.add('${n.key} draws a title: $found');
        // and no small heading over its own content says the name of the page again
        final again = [for (final g in t.widgetList<GroupTitle>(find.byType(GroupTitle))) if (g.text.toLowerCase() == n.label.toLowerCase()) g.text];
        if (again.isNotEmpty) faults.add('${n.key} repeats its name over its content: $again');
      }
      expect(faults, isEmpty);
    });
  }
}

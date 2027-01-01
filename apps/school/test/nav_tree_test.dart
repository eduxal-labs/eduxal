// The menu tree (sidebar of a wide screen, groups of More on a phone): what each kind of person gets, in which order, and that every
// row opens something and every old key still lands somewhere.
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shell_kit.dart';

void main() {
  group('the menu tree of each kind of person', () {
    for (final w in whos) {
      testWidgets(w.name, (t) async {
        await startShellTests(t);
        final a = Access0.of(schoolOf(w).db, w);
        final nodes = navOf(a, hasCurrentTerm: true);
        final dests = {'today', 'more', for (final d in destsFor(a)) d.key};
        // Notices is the last row of every menu
        expect(nodes.last.key, 'notices', reason: 'Notices last');
        // a group has two places at least; one place is a plain row
        for (final n in nodes) {
          expect(n.children.length == 1, isFalse, reason: '${n.key}: a single child is a plain entry');
        }
        // every row of the tree opens something this person may use
        final seen = <String>{};
        for (final n in nodes) {
          for (final k in n.group ? [for (final c in n.children) c.key] : [n.key]) {
            expect(seen.add(k), isTrue, reason: 'no row twice: $k');
            if (const {'teaching', 'facilities', 'stock'}.contains(n.key)) {
              expect(dests, contains(k), reason: k);
            } else {
              expect(resolveKey(k, a, dests), isNotNull, reason: k);
            }
          }
        }
        // what the tree leaves out is what this person may not use: People, Administration, Finance and Academics show only with tabs
        expect(nodes.any((n) => n.dest == 'people'), destsFor(a).any((d) => d.key == 'people'));
        expect(nodes.any((n) => n.dest == 'admin'), destsFor(a).any((d) => d.key == 'admin'));
        expect(nodes.any((n) => n.dest == 'settings'), destsFor(a).any((d) => d.key == 'settings'));
        // the sidebar shows the tabs of a group: the pages inside leave their own row out
        for (final k in navShown(nodes)) {
          expect(const {'people', 'people.staff', 'academics', 'finance', 'admin', 'settings'}, contains(k));
        }
        // every old key keeps working: it lands on a place or on nothing, never on an error
        for (final k in ['students', 'staff', 'teachers', 'guardians', 'departments', 'roles', 'invites', 'health', 'discipline', 'history', 'settings', 'school', 'notices', 'pay', 'requests', 'fees', 'terms', 'timetable', 'grades', 'exams', 'people', 'admin', 'finance', 'academics']) {
          final l = resolveKey(k, a, dests);
          if (l != null) expect(dests, contains(l.dest), reason: k);
        }
      });
    }
  });

  testWidgets('Settings is a group of its parts, Subjects is under its Academics, and the old keys lead there', (t) async {
    await startShellTests(t);
    final owner = whos.first;
    final a = Access0.of(schoolOf(owner).db, owner);
    final nodes = navOf(a, hasCurrentTerm: true);
    final settings = nodes.firstWhere((n) => n.key == 'settings');
    expect([for (final c in settings.children) c.key], ['settings.school', 'settings.academics', 'settings.finance', 'settings.idcards', 'settings.records']);
    // Subjects left Academics, and the settings left Administration and Finance
    expect([for (final c in nodes.firstWhere((n) => n.key == 'academics').children) c.key], isNot(contains('academics.subjects')));
    expect([for (final c in nodes.firstWhere((n) => n.key == 'admin').children) c.key], isNot(contains('admin.settings')));
    expect([for (final c in nodes.firstWhere((n) => n.key == 'finance').children) c.key], isNot(contains('finance.settings')));
    final dests = {for (final d in destsFor(a)) d.key};
    expect(resolveKey('academics.subjects', a, dests)?.tab, 'academics');
    expect(resolveKey('academics.subjects', a, dests)?.sub, 'subjects');
    expect(resolveKey('admin.settings', a, dests)?.dest, 'settings');
    expect(resolveKey('settings', a, dests)?.dest, 'settings');
    expect(resolveKey('finance.settings', a, dests)?.tab, 'finance');
    expect(resolveKey('settings.finance.limits', a, dests)?.sub, 'limits');
    expect(resolveKey('settings.online', a, dests), isNull, reason: 'Online is only for online schools');
    expect(resolveKey('invites', a, dests)?.sub, 'invites');
    expect(resolveKey('people.staff.invites', a, dests)?.sub, 'invites');
    expect(resolveKey('people.staff.teachers', a, dests)?.sub, 'teachers');
    // a person who does not manage subjects has no such row, and the key leads nowhere
    final teacher = whos.firstWhere((x) => x.name == 'teacher');
    final b = Access0.of(schoolOf(teacher).db, teacher);
    final bd = {for (final d in destsFor(b)) d.key};
    expect(navOf(b, hasCurrentTerm: true).any((n) => n.dest == 'settings'), isFalse);
    expect(resolveKey('academics.subjects', b, bd), isNull);
    expect(resolveKey('settings', b, bd), isNull);
    expect(resolveKey('settings.school', b, bd), isNull);
  });
}

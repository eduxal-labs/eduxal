// The menu tree (sidebar of a wide screen, groups of More on a phone): what each kind of person gets, in which order, and that every
// row opens something and every old key still lands somewhere.
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/ui/nav.dart';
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
        // the sidebar shows the tabs of a group: the pages inside leave their own row out
        for (final k in navShown(nodes)) {
          expect(const {'people', 'people.staff', 'academics', 'finance', 'admin'}, contains(k));
        }
        // every old key keeps working: it lands on a place or on nothing, never on an error
        for (final k in ['students', 'staff', 'teachers', 'guardians', 'departments', 'roles', 'invites', 'health', 'discipline', 'history', 'settings', 'school', 'notices', 'pay', 'requests', 'fees', 'terms', 'timetable', 'grades', 'exams', 'people', 'admin', 'finance', 'academics']) {
          final l = resolveKey(k, a, dests);
          if (l != null) expect(dests, contains(l.dest), reason: k);
        }
      });
    }
  });

  testWidgets('the subjects of the school are a row of Academics for those who manage them, and the new keys resolve', (t) async {
    await startShellTests(t);
    final owner = whos.first;
    final a = Access0.of(schoolOf(owner).db, owner);
    final academics = navOf(a, hasCurrentTerm: true).firstWhere((n) => n.key == 'academics');
    expect([for (final c in academics.children) c.key], containsAll(['academics', 'academics.subjects']));
    expect(resolveKey('academics.subjects', a, {'academics'})?.tab, 'subjects');
    expect(resolveKey('people.staff.teachers', a, {'people'})?.sub, 'teachers');
    // a person who does not manage subjects has no such row, and the key leads nowhere
    final teacher = whos.firstWhere((x) => x.name == 'teacher');
    final b = Access0.of(schoolOf(teacher).db, teacher);
    expect(navOf(b, hasCurrentTerm: true).expand((n) => n.children).any((c) => c.key == 'academics.subjects'), isFalse);
    expect(resolveKey('academics.subjects', b, {'academics'}), isNull);
  });
}

// A department's meetings are reached through the menu, by tapping, by everyone who has business there: a teacher who is a member, a deputy, someone of the
// staff who only writes the minutes; with the lines the school's own roles give them. A guardian has no such row.
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/department_work.dart';
import 'package:eduxal_school/screens/minutes_page.dart';
import 'package:eduxal_school/screens/office_departments.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/dept_data.dart';
import 'support/shell_kit.dart';

List<Grant> _lines(List<(String, String, int?)> l) => [for (final (t, a, r) in l) grantOf(t, a, rule: r)];

/// The lines of the built-in roles Staff, Department member and Department deputy that matter here.
List<Grant> get _staff => _lines([
  ('departments', 'list', Rel.staff), ('staff', 'list', Rel.staff), ('notices', 'list', Rel.staff),
  ('dept_meetings', 'list', Rel.author), ('dept_invites', 'list', Rel.author), ('dept_minutes', 'list', Rel.author), ('dept_entries', 'list', Rel.author),
  ('dept_meetings', 'list', Rel.belongs), ('dept_minutes', 'write', Rel.author), ('dept_minutes', 'publish', Rel.author),
]);
List<Grant> get _deputy => _lines([
  for (final a in ['list', 'plan', 'edit', 'invite', 'cancel']) ('dept_meetings', a, Rel.deputies),
  for (final a in ['list', 'drafts', 'write', 'publish', 'discard']) ('dept_minutes', a, Rel.deputies),
  ('departments', 'edit', Rel.deputy), ('assignments', 'list', Rel.deputy), ('assignments', 'add', Rel.deputy), ('assignments', 'remove', Rel.deputy),
]);

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    for (final (who, me, deputy) in [
      ('a teacher who is a member', {'staff', 'teacher'}, false),
      ('a member of the staff who writes the minutes', {'staff'}, false),
      ('a teacher who is deputy', {'staff', 'teacher'}, true),
    ]) {
      shellTest('$who taps through the menu to a meeting and its minutes ($label)', (t) async {
        final sync = deptSync(who: Who(who, me: me, dests: const []));
        sync.db.execute('UPDATE assignments SET deputy = ? WHERE staff = ?', [deputy ? 1 : 0, bytesOf(myHex)]);
        if (!deputy) sync.db.execute('UPDATE dept_meetings SET scribe = ? WHERE id = ?', [bytesOf(myHex), D.coming]);
        sync.store.putJson('ready:${sync.id}', {...?sync.ready, 'owner': false, 'user': myHex, 'can': [for (final g in [..._staff, if (deputy) ..._deputy]) g.toJson()]});
        await pumpShell(t, sync.id, size: size);
        Future<void> tap(Finder f) async {
          await t.tap(f);
          await t.pumpAndSettle();
        }

        if (find.text('People').evaluate().isEmpty) await tap(find.text('More').last);
        await tap(find.text('People').last);
        if (find.byType(DepartmentsTab).evaluate().isEmpty) await tap(find.text('Departments').last);
        await tap(find.text('Sciences').last);
        expect(find.byType(DepartmentPage), findsOneWidget);
        expect(find.byTooltip('Rename or describe'), deputy ? findsOneWidget : findsNothing);
        expect(find.byTooltip('Delete Sciences'), findsNothing);
        await tap(find.text('Meetings').last);
        expect(find.byTooltip('Plan a meeting'), deputy ? findsOneWidget : findsNothing);
        await tap(find.text('Review of the term'));
        expect(find.byType(MeetingPage), findsOneWidget);
        await tap(find.text('Take the minutes'));
        expect(find.byType(MinutesPage), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    shellTest('a deputy adds members only, and is offered nothing for the head ($label)', (t) async {
      final sync = deptSync(who: const Who('deputy', me: {'staff', 'teacher'}, dests: []));
      sync.db.execute('UPDATE assignments SET deputy = 1 WHERE staff = ?', [bytesOf(myHex)]);
      await pumpThemed(t, ctxFor(sync, owner: false, grants: [..._staff, ..._deputy]), DepartmentPage(id: hexOf(D.dept)), size: size);
      expect(find.byTooltip('Change what Mia Member is, or take out'), findsOneWidget);
      expect(find.byTooltip('Change what Hana Head is, or take out'), findsNothing);
      expect(find.byTooltip('Change what Dan Deputy is, or take out'), findsNothing);
      await t.tap(find.byTooltip('Add someone').first);
      await t.pumpAndSettle();
      expect(find.text('They are'), findsNothing);
      expect(find.textContaining('They join as members'), findsOneWidget);
    });
  }

  shellTest('a guardian has no Departments anywhere in the menu', (t) async {
    final g = whos.firstWhere((x) => x.name == 'guardian');
    final a = Access0.of(schoolOf(g, full: true).db, g);
    expect(navOf(a, hasCurrentTerm: true).expand((n) => [n, ...n.children]).map((n) => n.label), isNot(contains('Departments')));
  });
}

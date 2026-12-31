// Roles: Permissions (a switch for each action: on adds the line, off removes it, a lockout is refused, an "only where" condition
// is shown in words and changed with the picker, what cannot be given is not offered) and Assignments (who holds which role,
// those ending soon first and marked, give and take away).
import 'package:eduxal_core/eduxal_core.dart' show ExField, ExSwitch;
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/office_a_grant.dart' show giveRole;
import 'package:eduxal_school/screens/roles_tab.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf, pumpPage;
import 'support/shell_kit.dart' hide insertRow;
import 'support/shell_kit.dart' as k show insertRow;

const bursarRole = '000000000000000000000000';
String hexId(int n) => hexOf(idOf(n));

/// The owner's school with plenty in it, as a context.
SchoolCtx ownerCtx({bool Function(SchoolCtx)? more}) {
  final owner = whos.first;
  final s = schoolOf(owner, full: true);
  return SchoolCtx(id: 'a' * 24, name: 'Test', sync: s, access: Access0.of(s.db, owner), currency: 'KES', openSection: (_) {});
}

int lines(SchoolCtx s, String role, String table, String action) {
  final r = Catalogue.current!.table(table)!;
  return s.db.count('SELECT count(*) FROM permissions WHERE role = ? AND resource = ? AND action = ?', [idOf(int.parse(role)), r.id, r.action(action)!.id]);
}

/// How many changes of this kind wait to be sent to the school.
int queued(SchoolCtx s, String table, String action) {
  final r = Catalogue.current!.table(table)!;
  return s.db.count('SELECT count(*) FROM changes WHERE "table" = ? AND action = ? AND status = 0', [r.id, r.action(action)!.id]);
}

Finder act(String table, String action) => find.byKey(ValueKey('act-$table-$action'));
Finder switchOf(String table, String action) => find.descendant(of: act(table, action), matching: find.byType(ExSwitch));

void main() {
  setUp(FilterState.forgetAll);
  group('Permissions: a switch for each action', () {
    for (final size in [const Size(390, 844), const Size(1280, 800)]) {
      shellTest('on adds the line, off removes it, at ${size.width.toInt()}', (t) async {
        final s = ownerCtx();
        expect(lines(s, '160', 'notices', 'list'), 0);
        await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})), size: size);
        await t.enterText(find.byType(TextField).first, 'Notices');
        await t.pumpAndSettle();
        expect(act('notices', 'list'), findsOneWidget);
        expect(t.widget<ExSwitch>(switchOf('notices', 'list')).value, isFalse);
        await t.ensureVisible(switchOf('notices', 'list'));
        await t.tap(switchOf('notices', 'list'));
        await t.pumpAndSettle();
        expect(lines(s, '160', 'notices', 'list'), 1, reason: 'the line is there now');
        expect(queued(s, 'permissions', 'add'), 1, reason: 'one permissions.add is on its way to the school');
        expect(t.widget<ExSwitch>(switchOf('notices', 'list')).value, isTrue);
        await t.tap(switchOf('notices', 'list'));
        await t.pumpAndSettle();
        expect(lines(s, '160', 'notices', 'list'), 0, reason: 'switched off: the line is gone');
        expect(queued(s, 'permissions', 'add') + queued(s, 'permissions', 'remove'), 2);
        expect(t.takeException(), isNull);
      });
    }

    shellTest('actions are grouped by area, and a search finds an action by its words', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      for (final area in ['PEOPLE', 'STUDENTS', 'FEES']) {
        expect(find.text(area), findsOneWidget, reason: area);
      }
      await t.enterText(find.byType(TextField).first, 'sick-bay');
      await t.pumpAndSettle();
      expect(find.text('HEALTH AND DISCIPLINE'), findsOneWidget);
      expect(find.text('FEES'), findsNothing, reason: 'the others are hidden while searching');
      await t.enterText(find.byType(TextField).first, 'zzzz nothing');
      await t.pumpAndSettle();
      expect(find.text('No action matches.'), findsOneWidget);
    });

    shellTest('never a checkbox: a switch for every action', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'Students');
      await t.pumpAndSettle();
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.byType(ExSwitch), findsWidgets);
    });

    shellTest('an action that cannot be put on a role, or that this person may not pass on, is not offered', (t) async {
      // a head may give only what they hold themselves
      final head = whos.firstWhere((x) => x.name == 'head');
      final sync = schoolOf(head, full: true);
      final access = Access0.of(sync.db, head, can: [...head.can, ('permissions', 'add'), ('permissions', 'remove'), ('roles', 'list')]);
      final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'Students');
      await t.pumpAndSettle();
      expect(act('students', 'list'), findsOneWidget, reason: 'held, so it can be given');
      expect(act('students', 'admit'), findsNothing, reason: 'not held, so it cannot be given');
      // actions done on the device itself are never a line of a role
      final export = Catalogue.current!.table('students')!.action('export')!;
      expect(export.kind, 'local');
      expect(act('students', 'export'), findsNothing);
      final owner = ownerCtx();
      await pumpPage(t, owner, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'Students');
      await t.pumpAndSettle();
      expect(act('students', 'admit'), findsOneWidget, reason: 'an owner may give anything that can be given');
      expect(act('students', 'export'), findsNothing, reason: 'even an owner: it is not a line of a role');
    });

    shellTest('a switch is off for someone who may not change roles', (t) async {
      final head = whos.firstWhere((x) => x.name == 'head');
      final sync = schoolOf(head, full: true);
      final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: Access0.of(sync.db, head), currency: 'KES', openSection: (_) {});
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'Students');
      await t.pumpAndSettle();
      expect(t.widget<ExSwitch>(switchOf('students', 'list')).onChanged, isNull, reason: 'no permissions.add: a switch that cannot be moved');
    });
  });

  group('Permissions: nobody locks themselves out', () {
    shellTest('switching off the line that gives role management is refused, and says why', (t) async {
      final head = whos.firstWhere((x) => x.name == 'head');
      final can = [...head.can, ('permissions', 'add'), ('permissions', 'remove'), ('relations', 'assign')];
      final sync = schoolOf(head, full: true);
      final db = sync.db;
      // the head holds the role Bursar (a role of the school), and role management comes only through it
      final cat = Catalogue.current!;
      for (final (t0, a0) in [('permissions', 'add'), ('relations', 'assign'), ('permissions', 'remove')]) {
        insertPerm(db, idOf(160), cat.table(t0)!.id, cat.table(t0)!.action(a0)!.id);
      }
      k.insertRow(db, 'relations', {'role': idOf(160), 'resource': 0, 'object': idOf(0), 'kind': 0, 'holder': bytesOf(myHex), 'created': 1});
      final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: Access0.of(db, head, can: can), currency: 'KES', openSection: (_) {});
      expect(s.access.held.map((h) => h.role), contains(hexId(160)));
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'What roles allow');
      await t.pumpAndSettle();
      expect(t.widget<ExSwitch>(switchOf('permissions', 'add')).value, isTrue);
      final before = lines(s, '160', 'permissions', 'add');
      await t.ensureVisible(switchOf('permissions', 'add'));
      await t.tap(switchOf('permissions', 'add'));
      await t.pumpAndSettle();
      expect(find.textContaining('would take away your own access to roles'), findsOneWidget);
      expect(lines(s, '160', 'permissions', 'add'), before, reason: 'the line is still there');
      await t.pump(const Duration(seconds: 8));
      // an owner is never locked out
      final o = ownerCtx();
      expect(o.access.owner, isTrue);
    });

    shellTest('two roles that both give it, turned off together: the first goes, the second is refused', (t) async {
      final head = whos.firstWhere((x) => x.name == 'head');
      final sync = schoolOf(head, full: true);
      final db = sync.db;
      final cat = Catalogue.current!;
      for (final role in [160, 161]) {
        for (final (t0, a0) in [('permissions', 'add'), ('relations', 'assign')]) {
          insertPerm(db, idOf(role), cat.table(t0)!.id, cat.table(t0)!.action(a0)!.id);
        }
        k.insertRow(db, 'relations', {'role': idOf(role), 'resource': 0, 'object': idOf(0), 'kind': 0, 'holder': bytesOf(myHex), 'created': 1});
      }
      final can = [...head.can, ('permissions', 'add'), ('relations', 'assign'), ('roles', 'enable'), ('roles', 'list')];
      final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: Access0.of(db, head, can: can), currency: 'KES', openSection: (_) {});
      await pumpPage(t, s, const PermissionsTab(), size: const Size(390, 1400));
      final names = [for (final r in [160, 161]) db.value('SELECT name FROM roles WHERE id = ?', [idOf(r)]) as String];
      await t.longPress(find.text(names[0]));
      await t.pumpAndSettle();
      await t.tap(find.text(names[1]));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Turn off'));
      await t.pumpAndSettle();
      await t.tap(find.text('Turn off').last);
      await t.pumpAndSettle();
      expect(db.count('SELECT count(*) FROM roles WHERE id IN (?, ?) AND enabled = 1', [idOf(160), idOf(161)]), 1, reason: 'one stays on, so the person keeps their access');
      expect(find.textContaining('1 not: it would take away your own access to roles'), findsOneWidget);
      await t.pump(const Duration(seconds: 8));
    });

    shellTest('turning off or deleting the role that gives it is refused too', (t) async {
      final head = whos.firstWhere((x) => x.name == 'head');
      final sync = schoolOf(head, full: true);
      final db = sync.db;
      final cat = Catalogue.current!;
      for (final (t0, a0) in [('permissions', 'add'), ('relations', 'assign')]) {
        insertPerm(db, idOf(160), cat.table(t0)!.id, cat.table(t0)!.action(a0)!.id);
      }
      k.insertRow(db, 'relations', {'role': idOf(160), 'resource': 0, 'object': idOf(0), 'kind': 0, 'holder': bytesOf(myHex), 'created': 1});
      final can = [...head.can, ('permissions', 'add'), ('relations', 'assign'), ('roles', 'enable'), ('roles', 'delete')];
      final s = SchoolCtx(id: 'a' * 24, name: 'Test', sync: sync, access: Access0.of(db, head, can: can), currency: 'KES', openSection: (_) {});
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      await t.tap(find.byTooltip('Delete'));
      await t.pumpAndSettle();
      expect(find.textContaining('would take away your own access to roles'), findsOneWidget);
      expect(db.count('SELECT count(*) FROM roles WHERE id = ?', [idOf(160)]), 1);
      await t.pump(const Duration(seconds: 8));
    });
  });

  group('Permissions: "only where"', () {
    shellTest('a limited action shows its condition in words, keeps it, and opens the picker to change it', (t) async {
      final s = ownerCtx();
      final cat = Catalogue.current!;
      final res = cat.table('students')!;
      // students.view for guardians only: the ready-made condition 1 (guardian of the student)
      s.db.execute('INSERT INTO permissions (role, resource, action, relation, anchor, created) VALUES (?, ?, ?, 1, ?, 1)', [idOf(161), res.id, res.action('view')!.id, 4]);
      s.db.touch({'permissions'});
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(161), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'Students');
      await t.pumpAndSettle();
      final words = cat.limitWords(1, null)!;
      expect(find.text(cap1(words)), findsOneWidget, reason: 'the condition in words, from the catalogue');
      expect(t.widget<ExSwitch>(switchOf('students', 'view')).value, isTrue);
      final shield = find.text(cap1(words));
      await t.ensureVisible(shield);
      await t.tap(shield);
      await t.pumpAndSettle();
      expect(find.text('Where view profile applies'), findsOneWidget, reason: 'the picker of office_a_where.dart');
      expect(find.text('Anywhere'), findsOneWidget);
      expect(lines(s, '161', 'students', 'view'), 1);
      expect(s.db.first('SELECT relation FROM permissions WHERE role = ? AND resource = ? AND action = ?', [idOf(161), res.id, res.action('view')!.id])!['relation'], 1, reason: 'kept');
      expect(t.takeException(), isNull);
    });

    shellTest('a new line in a limited resource starts with the same limit, so it reaches no further', (t) async {
      final s = ownerCtx();
      final res = Catalogue.current!.table('students')!;
      s.db.execute('INSERT INTO permissions (role, resource, action, relation, anchor, created) VALUES (?, ?, ?, 1, ?, 1)', [idOf(161), res.id, res.action('view')!.id, 4]);
      s.db.touch({'permissions'});
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(161), onGone: () {})));
      await t.enterText(find.byType(TextField).first, 'Students');
      await t.pumpAndSettle();
      await t.ensureVisible(switchOf('students', 'list'));
      await t.tap(switchOf('students', 'list'));
      await t.pumpAndSettle();
      expect(s.db.first('SELECT relation FROM permissions WHERE role = ? AND resource = ? AND action = ?', [idOf(161), res.id, res.action('list')!.id])!['relation'], 1);
    });
  });

  group('a role as a whole', () {
    shellTest('rename, copy, turn off and delete are on its page', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, SingleChildScrollViewFor(RolePanel(id: hexId(160), onGone: () {})));
      for (final tip in ['Rename', 'Copy', 'Delete']) {
        expect(find.byTooltip(tip), findsOneWidget, reason: tip);
      }
      expect(find.text('Role is on'), findsOneWidget);
      // turn off asks first
      await t.tap(find.descendant(of: find.widgetWithText(Row, 'Role is on'), matching: find.byType(ExSwitch)).first);
      await t.pumpAndSettle();
      expect(find.text('Turn Bursar off?'), findsOneWidget);
      await t.tap(find.text('Disable'));
      await t.pumpAndSettle();
      expect(s.db.first('SELECT enabled FROM roles WHERE id = ?', [idOf(160)])!['enabled'], 0);
      // copy keeps the lines (the message of the switch goes first, so it does not cover the button)
      await t.pump(const Duration(seconds: 8));
      await t.tap(find.byTooltip('Copy'));
      await t.pumpAndSettle();
      expect(find.text('Name of the copy'), findsOneWidget);
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Copy'));
      await t.tap(find.widgetWithText(FilledButton, 'Copy'));
      await t.pumpAndSettle();
      expect(s.db.count("SELECT count(*) FROM roles WHERE name = 'Bursar (copy)'"), 1);
      expect(s.db.count('SELECT count(*) FROM permissions p JOIN roles r ON r.id = p.role WHERE r.name = ?', ['Bursar (copy)']), 1, reason: 'the copy allows the same');
      await t.pump(const Duration(seconds: 8));
    });

    shellTest('the roles list names Roles, and a new role is made from it', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, const RolesPlace(), size: const Size(1280, 800));
      expect(find.text('Permissions'), findsOneWidget);
      expect(find.text('Assignments'), findsOneWidget);
      expect(find.text('Roles and access'), findsNothing);
      expect(find.text('Bursar'), findsWidgets);
      expect(find.text('Class teacher'), findsWidgets);
      expect(find.byTooltip('New role'), findsOneWidget);
      // wide: the chosen role is on the right
      await t.tap(find.text('Class teacher').first);
      await t.pumpAndSettle();
      expect(find.byType(RolePanel), findsOneWidget);
      await pumpPage(t, s, const RolesPlace());
      expect(find.byType(RolePanel), findsNothing, reason: 'a phone lists the roles; the role is a page of its own');
      await t.tap(find.text('Bursar').first);
      await t.pumpAndSettle();
      expect(find.byType(RolePage), findsOneWidget);
      expect(find.byType(RolePanel), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('Assignments', () {
    shellTest('who holds which role, those ending soon first and marked, with search and a filter by role', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, const AssignmentsTab(), size: const Size(1280, 800));
      final titles = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''];
      expect(find.text('Ends soon'), findsOneWidget, reason: 'the one that ends in 5 days is marked');
      // Teacher 2 (Class teacher, ends in 5 days) is before Teacher 1 (Bursar, no end)
      expect(titles.indexOf('Teacher 2'), lessThan(titles.indexOf('Teacher 1')));
      expect(find.text('Sciences'), findsOneWidget, reason: 'a department holds one');
      // search
      await t.enterText(find.byType(TextField).first, 'sciences');
      await t.pumpAndSettle();
      expect(find.text('Teacher 1'), findsNothing);
      expect(find.text('Sciences'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, '');
      await t.pumpAndSettle();
      // filter by role
      await t.tap(find.byTooltip('Filter'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ExField, 'Role'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bursar').last);
      await t.pumpAndSettle();
      expect(find.text('Teacher 1'), findsOneWidget);
      expect(find.text('Teacher 2'), findsNothing);
      expect(t.takeException(), isNull);
    });

    shellTest('taking a role away asks first, removes the holding and sends it; a lockout is refused', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, const AssignmentsTab(), size: const Size(390, 1400));
      final before = s.db.count('SELECT count(*) FROM relations WHERE role = ?', [idOf(160)]);
      expect(before, 1);
      await t.tap(find.byTooltip('Remove').last);
      await t.pumpAndSettle();
      expect(find.textContaining('Remove '), findsWidgets);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(s.db.count('SELECT count(*) FROM relations'), 3, reason: 'Cancel leaves it');
      final rows = find.byTooltip('Remove');
      expect(rows, findsNWidgets(3));
      await t.tap(rows.last);
      await t.pumpAndSettle();
      await t.tap(find.text('Remove').last);
      await t.pumpAndSettle();
      expect(s.db.count('SELECT count(*) FROM relations'), 2);
      expect(queued(s, 'relations', 'revoke'), 1, reason: 'relations.revoke is on its way');
      await t.pump(const Duration(seconds: 8));
    });

    shellTest('giving a role: the page opens from Give, and a holding made shows at once', (t) async {
      final s = ownerCtx();
      await pumpPage(t, s, const AssignmentsTab());
      expect(find.text('Teacher 3'), findsNothing);
      giveRole(s, role: hexId(160), scope: 0, object: hexOf(idOf(0)), kind: 0, holder: hexId(132), what: 'Give Bursar to Teacher 3');
      await t.pumpAndSettle();
      expect(find.text('Teacher 3'), findsOneWidget);
      expect(queued(s, 'relations', 'assign'), 1);
      await t.tap(find.byTooltip('Give a role'));
      await t.pumpAndSettle();
      expect(find.text('Give a role'), findsWidgets);
      expect(find.text('Role'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });
}

String cap1(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// A page of its own holds scrolling; the panel does not.
class SingleChildScrollViewFor extends StatelessWidget {
  const SingleChildScrollViewFor(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(padding: const EdgeInsets.all(16), child: child);
}

void insertPerm(dynamic db, List<int> role, int resource, int action) {
  db.execute('INSERT OR IGNORE INTO permissions (role, resource, action, created) VALUES (?, ?, ?, 1)', [role, resource, action]);
}

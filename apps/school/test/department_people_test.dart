// Head, Deputy or Member: chosen when someone is added to a department (one person, several, from the department and from the person's page), changed later,
// shown as tags with the head first and the deputies next, and only offered to a person who may set a head. A deputy does in the department, and below it,
// what the head does, and nowhere else.
import 'dart:convert';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/dept_kit.dart';
import 'package:eduxal_school/screens/dept_people.dart';
import 'package:eduxal_school/screens/office_a_people.dart' show PersonPage;
import 'support/people_school.dart' show openPersonTab;
import 'package:eduxal_school/screens/office_departments.dart';
import 'package:flutter/foundation.dart' show Key;
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/dept_data.dart';
import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

AssignmentsAdd addOf(Map<String, dynamic> j) => AssignmentsAdd.fromBuffer(base64.decode(j['args'] as String));

List<Map<String, dynamic>> waitingOf(dynamic s, String name) => [
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created, rowid'))
    if ((jsonDecode(r['values'] as String) as Map)['name'] == name) jsonDecode(r['values'] as String) as Map<String, dynamic>,
];

void extra(dynamic db) {
  for (final (n, name) in [(270, 'Ola Other'), (271, 'Pat Other')]) {
    insertRow(db, 'users', {'id': idOf(n), 'name': name, 'phone': '+2547000002$n'});
    insertRow(db, 'staff', {'user': idOf(n), 'title': 'Teacher', 'status': 0, 'created': 1, 'updated': 1});
    insertRow(db, 'memberships', {'user': idOf(n), 'status': 1, 'created': 1});
  }
  db.touch({'users', 'staff', 'memberships'});
}

({int row, int deputy, int head}) ranks(dynamic s, List<int> user, [List<int>? dept]) {
  final r = s.db.first('SELECT head, deputy FROM assignments WHERE staff = ? AND department = ?', [user, dept ?? D.dept])!;
  return (row: 1, deputy: (r['deputy'] as int?) ?? 0, head: (r['head'] as int?) ?? 0);
}

Future<void> openAdd(WidgetTester t) async {
  await t.tap(find.byTooltip('Add someone').first);
  await t.pumpAndSettle();
}

Future<void> tick(WidgetTester t, List<List<int>> people) async {
  await t.tap(find.byKey(const Key('multi_who')));
  await t.pumpAndSettle();
  for (final p in people) {
    await t.tap(find.byKey(Key('multi_who_${hexOf(p)}')));
    await t.pumpAndSettle();
  }
  await t.tap(find.text('Done').last);
  await t.pumpAndSettle();
}

Future<void> chooseRank(WidgetTester t, String rank) async {
  await t.tap(find.text('Member').last);
  await t.pumpAndSettle();
  await t.tap(find.text(rank).last);
  await t.pumpAndSettle();
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('several people are added as deputies at once ($label)', (t) async {
      final sync = deptSync();
      extra(sync.db);
      final s = ctxFor(sync);
      await pumpThemed(t, s, DepartmentPage(id: hexOf(D.dept)), size: size);
      await openAdd(t);
      expect(find.text('They are'), findsOneWidget, reason: 'Member, Deputy or Head is chosen at once');
      await tick(t, [idOf(270), idOf(271)]);
      await chooseRank(t, 'Deputy');
      await t.tap(find.text('Add').last);
      await t.pumpAndSettle();
      expect(ranks(s, idOf(270)).deputy, 1);
      expect(ranks(s, idOf(271)).deputy, 1);
      expect(ranks(s, idOf(270)).head, 0);
      final sent = waitingOf(s, 'add');
      expect(sent.length, 2);
      expect([for (final j in sent) addOf(j).rank.toInt()], [1, 1]);
      expect(find.text('Deputy'), findsWidgets, reason: 'shown as a tag');
      await t.pump(const Duration(seconds: 5));
    });
  }

  shellTest('a head where there is one asks what the present head becomes; one head only', (t) async {
    final sync = deptSync();
    extra(sync.db);
    final s = ctxFor(sync);
    await pumpThemed(t, s, DepartmentPage(id: hexOf(D.dept)), size: const Size(1280, 800));
    // two people as head: refused, with the reason, and the form stays
    await openAdd(t);
    await tick(t, [idOf(270), idOf(271)]);
    await chooseRank(t, 'Head');
    await t.tap(find.text('Add').last);
    await t.pumpAndSettle();
    expect(find.textContaining('has one head'), findsWidgets);
    expect(s.db.count('SELECT count(*) FROM assignments WHERE staff = ?', [idOf(270)]), 0);
    // one person: asks, and Cancel (nothing is sent) leaves everything as it was
    await t.tap(find.byKey(const Key('multi_who')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('multi_who_${hexOf(idOf(271))}')));
    await t.pumpAndSettle();
    await t.tap(find.text('Done').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Add').last);
    await t.pumpAndSettle();
    expect(find.text('Sciences has a head already'), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(waitingOf(s, 'add'), isEmpty, reason: 'nothing is sent without an answer');
    expect(ranks(s, D.head).head, 1);
    // again, and say the present head becomes a deputy
    await openAdd(t);
    await tick(t, [idOf(270)]);
    await chooseRank(t, 'Head');
    await t.tap(find.text('Add').last);
    await t.pumpAndSettle();
    await t.tap(find.textContaining('becomes a deputy'));
    await t.pumpAndSettle();
    expect(ranks(s, idOf(270)).head, 1);
    expect(ranks(s, D.head).head, 0);
    expect(ranks(s, D.head).deputy, 1);
    final sent = addOf(waitingOf(s, 'add').single);
    expect(sent.rank.toInt(), 2);
    expect(sent.demote.toInt(), 1);
    await t.pump(const Duration(seconds: 5));
  });

  shellTest('what someone is can be changed later, from the department page: member, deputy, head, or out', (t) async {
    final sync = deptSync();
    final s = ctxFor(sync);
    await pumpThemed(t, s, DepartmentPage(id: hexOf(D.dept)), size: const Size(1280, 800));
    await t.tap(find.byTooltip('Change what Mia Member is, or take out'));
    await t.pumpAndSettle();
    expect(find.text('Make deputy'), findsOneWidget);
    expect(find.text('Make head'), findsOneWidget);
    expect(find.text('Take out of Sciences'), findsOneWidget);
    await t.tap(find.text('Make deputy'));
    await t.pumpAndSettle();
    expect(ranks(s, D.member).deputy, 1);
    final r = waitingOf(s, 'rank').single;
    expect(AssignmentsRank.fromBuffer(base64.decode(r['args'] as String)).rank.toInt(), 1);
    // and back to a member
    await t.tap(find.byTooltip('Change what Mia Member is, or take out'));
    await t.pumpAndSettle();
    await t.tap(find.text('Make a member'));
    await t.pumpAndSettle();
    expect(ranks(s, D.member).deputy, 0);
    await t.pump(const Duration(seconds: 5));
  });

  shellTest('without the right to set a head: only members are added, and nobody is made head or deputy', (t) async {
    final sync = deptSync(who: whos.firstWhere((w) => w.name == 'plain staff'));
    extra(sync.db);
    final s = ctxFor(sync, owner: false, grants: [grantOf('assignments', 'add'), grantOf('assignments', 'remove'), grantOf('assignments', 'list'), grantOf('departments', 'list'), grantOf('departments', 'view')]);
    expect(mayRank(s, hexOf(D.dept)), isFalse);
    await pumpThemed(t, s, DepartmentPage(id: hexOf(D.dept)), size: const Size(1280, 800));
    await openAdd(t);
    expect(find.text('They are'), findsNothing, reason: 'the choice is not offered');
    await tick(t, [idOf(270)]);
    await t.tap(find.text('Add').last);
    await t.pumpAndSettle();
    expect(ranks(s, idOf(270)).head + ranks(s, idOf(270)).deputy, 0);
    expect(addOf(waitingOf(s, 'add').single).hasRank(), isFalse, reason: 'no rank is sent');
    // a head or a deputy cannot be taken out, a member can
    expect(find.byTooltip('Change what Hana Head is, or take out'), findsNothing);
    expect(find.byTooltip('Change what Dan Deputy is, or take out'), findsNothing);
    await t.tap(find.byTooltip('Change what Mia Member is, or take out'));
    await t.pumpAndSettle();
    expect(find.text('Take out of Sciences'), findsOneWidget);
    expect(find.text('Make deputy'), findsNothing);
    expect(find.text('Make head'), findsNothing);
    await t.pump(const Duration(seconds: 5));
  });

  shellTest('from a person\'s page: the departments and what they are in them', (t) async {
    final sync = deptSync();
    insertRow(sync.db, 'departments', {'id': idOf(151), 'name': 'Arts', 'created': 1});
    insertRow(sync.db, 'departments', {'id': idOf(152), 'name': 'Games', 'created': 1});
    final s = ctxFor(sync);
    await pumpThemed(t, s, PersonPage(user: hexOf(D.guest)), size: const Size(1280, 900));
    await openPersonTab(t, 'Departments');
    await t.tap(find.byTooltip('Add to departments'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_depts')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('multi_depts_${hexOf(idOf(151))}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('multi_depts_${hexOf(idOf(152))}')));
    await t.pumpAndSettle();
    await t.tap(find.text('Done').last);
    await t.pumpAndSettle();
    await chooseRank(t, 'Head');
    await t.tap(find.text('Add').last);
    await t.pumpAndSettle();
    expect(ranks(s, D.guest, idOf(151)).head, 1);
    expect(ranks(s, D.guest, idOf(152)).head, 1);
    expect([for (final j in waitingOf(s, 'add')) addOf(j).rank.toInt()], [2, 2]);
    expect(find.text('Head'), findsWidgets);
    await t.pump(const Duration(seconds: 5));
  });

  shellTest('a deputy may do in the department, and below it, what the head may, and nowhere else', (t) async {
    final sync = deptSync(who: whos.firstWhere((w) => w.name == 'plain staff'));
    insertRow(sync.db, 'departments', {'id': idOf(151), 'name': 'Physics', 'parent': D.dept, 'created': 1});
    insertRow(sync.db, 'departments', {'id': idOf(152), 'name': 'Arts', 'created': 1});
    insertRow(sync.db, 'departments', {'id': idOf(153), 'name': 'Science above', 'created': 1});
    sync.db.execute('UPDATE departments SET parent = ? WHERE id = ?', [idOf(153), D.dept]);
    sync.db.execute('UPDATE assignments SET deputy = 1 WHERE staff = ?', [bytesOf(myHex)]);
    final s = ctxFor(sync, owner: false, grants: [grantOf('dept_meetings', 'plan', rule: Rel.deputies), grantOf('dept_meetings', 'edit', rule: Rel.deputies), grantOf('assignments', 'add', rule: Rel.deputy)]);
    Place at(List<int> d) => (scope: Scope.department, object: hexOf(d));
    expect(s.access.canFully('dept_meetings', 'plan', [at(D.dept)]), isTrue, reason: 'their department');
    expect(s.access.canFully('dept_meetings', 'plan', [at(idOf(151))]), isTrue, reason: 'below it');
    expect(s.access.canFully('dept_meetings', 'plan', [at(idOf(152))]), isFalse, reason: 'another department');
    expect(s.access.canFully('dept_meetings', 'plan', [at(idOf(153))]), isFalse, reason: 'the department above');
    expect(s.access.can('assignments', 'add', [at(D.dept)]), isTrue, reason: 'members, in their own department');
    expect(s.access.can('assignments', 'add', [at(idOf(151))]), isFalse, reason: 'not below it: only the department itself');
    expect(mayRank(s, hexOf(D.dept)), isFalse, reason: 'a deputy does not choose heads and deputies');
    // as a head of the same department they would
    sync.db.execute('UPDATE assignments SET deputy = 0, head = 1 WHERE staff = ?', [bytesOf(myHex)]);
    final head = ctxFor(sync, owner: false, grants: [grantOf('dept_meetings', 'plan', rule: Rel.heads), grantOf('assignments', 'head', rule: Rel.department)]);
    expect(head.access.canFully('dept_meetings', 'plan', [at(idOf(151))]), isTrue);
    expect(head.access.canFully('dept_meetings', 'plan', [at(idOf(153))]), isFalse, reason: 'not the department above');
    expect(mayRank(head, hexOf(D.dept)), isTrue, reason: 'a head does choose heads and deputies, in their own department');
  });

  test('the tags: Head, then Deputy, then nothing; the words say what each may do', () {
    expect(rankTag(Rank.member), isNull);
    expect(rankTag(Rank.deputy), 'Deputy');
    expect(rankTag(Rank.head), 'Head');
    expect(Rank.of(1, null), Rank.head);
    expect(Rank.of(0, 1), Rank.deputy);
    expect(Rank.of(0, null), Rank.member);
    expect(rankOptions(false), [('0', 'Member')]);
    expect(rankOptions(true).length, 3);
  });
}

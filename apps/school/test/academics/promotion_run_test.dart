// A promotion before and after it runs: who goes up, who stays and who waits for a person, class by class with the reason, the classes that will be made, a decision by hand, and
// the confirming and undoing that the school does.
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/settings/academic/promotion_data.dart';
import 'package:eduxal_school/settings/academic/promotion_page.dart';
import 'package:eduxal_school/settings/academic/promotion_run_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/grants.dart';
import '../support/harness.dart';
import 'kit.dart';

String hexOf(int n) => aid(n).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Form 1 Blue with Amy (goes up), Ben (stays) and Cal (no marks), Form 2 Blue with Dee (leaves), and a run for the year 2026 that is prepared.
Future<dynamic> runSchool({int state = 0, int year = 100, int number = 2026}) async {
  final s = await memorySchool(test: false);
  gradesSchool(s);
  final db = s.db;
  insertRow(db, 'years', {'id': aid(year), 'name': '$number', 'number': number, 'starts': 1, 'ends': 2, 'created': 1, 'updated': 1});
  insertRow(db, 'streams', {'id': aid(500), 'grade': aid(201), 'name': 'Blue', 'year': 2026});
  insertRow(db, 'streams', {'id': aid(501), 'grade': aid(202), 'name': 'Blue', 'year': 2026});
  for (final (n, name) in [(1, 'Amy'), (2, 'Ben'), (3, 'Cal'), (4, 'Dee')]) {
    insertRow(db, 'students', {'id': aid(600 + n), 'name': name, 'number': n, 'status': 0, 'created': 1, 'updated': 1});
  }
  insertRow(db, 'promotions', {'id': aid(400), 'key': 'y:${hexOf(year)}', 'kind': 0, 'period': aid(year), 'state': state, 'due': 1, 'made': 1, 'auto': 0, 'updated': 1, 'ran': state == 1 ? 1000 : null});
  void item(int n, int stream, int kind, int why, {int? grade, String? name, int? year, int? mean, int marks = 2}) => insertRow(db, 'promotion_items', {
    'run': aid(400), 'student': aid(600 + n), 'kind': kind, 'why': why, 'was': aid(stream), 'grade': grade == null ? null : aid(grade), 'name': name, 'year': year, 'mean': mean, 'marks': marks, 'of': 2, 'hand': 0, 'done': state == 1 ? 1 : 0,
  });
  item(1, 500, 0, 0, grade: 202, name: 'Blue', year: 2027, mean: 7400);
  item(2, 500, 1, 1, grade: 201, name: 'Blue', year: 2027, mean: 3900);
  item(3, 500, 2, 2, grade: 202, name: 'Blue', year: 2027, marks: 0);
  item(4, 501, 3, 4, mean: 8100);
  db.touch({'promotions', 'promotion_items', 'years'});
  return s;
}

void main() {
  testWidgets('what the run does is counted, the classes to be made are named, and the class with a student to decide is open', (t) async {
    final s = await runSchool();
    await pumpPage(t, s, PromotionRunPage(run: hexOf(400)), size: const Size(390, 2400));
    expect(find.text('Promotion of 2026'), findsOneWidget);
    expect(find.text('go up'), findsOneWidget);
    expect(find.text('stay in their grade'), findsOneWidget);
    expect(find.text('to decide'), findsOneWidget);
    expect(find.text('leave'), findsOneWidget);
    expect(find.textContaining('Classes that will be made: Form 2 Blue 2027, Form 1 Blue 2027'), findsNothing, reason: 'ordered by grade');
    expect(find.textContaining('Form 1 Blue 2027'), findsOneWidget);
    expect(find.textContaining('Form 2 Blue 2027'), findsOneWidget);
    // Form 1 Blue is open first: its three students with what happens to each and why
    expect(find.text('Amy'), findsOneWidget);
    expect(find.textContaining('Goes to Form 2 Blue · Passed with 74%'), findsOneWidget);
    expect(find.textContaining('Stays in Form 1 Blue · Below the pass mark: 39%'), findsOneWidget);
    expect(find.textContaining('Waiting for you · No marks for the period'), findsOneWidget);
    // the one to decide comes first in its class
    expect(t.getTopLeft(find.text('Cal')).dy, lessThan(t.getTopLeft(find.text('Amy')).dy));
    expect(find.text('Dee'), findsNothing, reason: 'Form 2 Blue is closed');
    await t.tap(find.text('Form 2 Blue').first);
    await t.pumpAndSettle();
    expect(find.text('Dee'), findsOneWidget);
    expect(find.textContaining('Leaves the school · In the last grade, passed with 81%'), findsOneWidget);
    expect(find.text('Amy'), findsNothing, reason: 'one class is open at a time');
    expect(find.byTooltip('Remove'), findsNothing);
  });

  testWidgets('a person decides for the student with no marks: one action, and the row says so at once', (t) async {
    final s = await runSchool();
    await pumpPage(t, s, PromotionRunPage(run: hexOf(400)), size: const Size(390, 2400));
    await t.tap(find.text('Cal'));
    await t.pumpAndSettle();
    expect(find.text('Goes up to Form 2 Blue'), findsOneWidget);
    expect(find.text('Stays in Form 1'), findsOneWidget);
    await t.tap(find.text('Goes up to Form 2 Blue'));
    await t.pumpAndSettle();
    final q = queuedAll(s.db);
    expect(q.map((x) => x.name), ['placements.decide']);
    final m = q.single.msg(PlacementsDecide.fromBuffer);
    expect(m.kind.toInt(), 0);
    expect(m.hasName(), isFalse);
    expect(s.db.value('SELECT kind FROM promotion_items WHERE student = ?', [aid(603)]), 0);
    expect(s.db.value('SELECT hand FROM promotion_items WHERE student = ?', [aid(603)]), 1);
    expect(find.textContaining('Goes to Form 2 Blue · Decided by hand'), findsOneWidget);
    expect(find.text('Waiting for you'), findsNothing);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('confirming asks first, says what will happen, and sends one action; the run shows it is being moved', (t) async {
    final s = await runSchool();
    await pumpPage(t, s, PromotionRunPage(run: hexOf(400)), size: const Size(390, 2400));
    await t.tap(find.text('Confirm and move 1 student'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 student go up, 1 student stay in their grade, 1 student leave'), findsOneWidget);
    expect(find.textContaining('with too few marks are not moved'), findsOneWidget);
    expect(find.textContaining('2 classes will be made'), findsOneWidget);
    expect(queuedAll(s.db), isEmpty, reason: 'nothing is sent until the person says so');
    await t.tap(find.text('Move them'));
    await t.pumpAndSettle();
    expect(queuedAll(s.db).map((x) => x.name), ['placements.confirm']);
    expect(s.db.value('SELECT state FROM promotions'), sRunning);
    expect(find.textContaining('The school is moving the students: 0 of 3 so far'), findsOneWidget);
    expect(find.text('Confirm and move 1 student'), findsNothing);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('a promotion that is done says so, can be undone as a whole, and cannot be changed student by student', (t) async {
    final s = await runSchool(state: 1);
    await pumpPage(t, s, PromotionRunPage(run: hexOf(400)), size: const Size(390, 2400));
    expect(find.textContaining('Done'), findsWidgets);
    expect(find.text('Undo it all'), findsOneWidget);
    expect(find.text('Confirm and move 1 student'), findsNothing);
    await t.tap(find.text('Amy'));
    await t.pumpAndSettle();
    expect(find.text('Stays in Form 1'), findsNothing, reason: 'a student who was moved has no choice to make');
    await t.tap(find.text('Undo it all'));
    await t.pumpAndSettle();
    expect(find.textContaining('Every student goes back to the class they were in'), findsOneWidget);
    await t.tap(find.text('Undo it'));
    await t.pumpAndSettle();
    expect(queuedAll(s.db).map((x) => x.name), ['placements.undo']);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('a prepared promotion can be set aside or prepared again from the marks now', (t) async {
    final s = await runSchool();
    await pumpPage(t, s, PromotionRunPage(run: hexOf(400)), size: const Size(390, 2400));
    await t.tap(find.text('Prepare again from the marks now'));
    await t.pumpAndSettle();
    await t.tap(find.text('Set aside'));
    await t.pumpAndSettle();
    await t.tap(find.text('Set aside').last);
    await t.pumpAndSettle();
    expect(queuedAll(s.db).map((x) => x.name), ['placements.prepare', 'placements.aside']);
    expect(s.db.value('SELECT state FROM promotions'), sAside);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('someone who may not confirm sees it and cannot act on it', (t) async {
    final s = holding(await runSchool(), [('promotions', 'list', null), ('promotion_items', 'list', null), ('students', 'list', null)]);
    await pumpPage(t, s, PromotionRunPage(run: hexOf(400)), size: const Size(390, 2400));
    expect(find.text('Amy'), findsOneWidget);
    expect(find.textContaining('Confirm and move'), findsNothing);
    expect(find.text('Set aside'), findsNothing);
    expect(find.text('Undo it all'), findsNothing);
    await t.tap(find.text('Cal'));
    await t.pumpAndSettle();
    expect(find.text('Goes up to Form 2 Blue'), findsNothing);
  });

  testWidgets('the settings page lists the promotions with what each waits for, and the periods that can be prepared', (t) async {
    final s = await runSchool();
    insertRow(s.db, 'promotion', {'id': aid(1), 'enabled': 1, 'since': 1, 'each': 0, 'timing': 0, 'after': 14, 'month': 1, 'day': 5, 'basis': 0, 'rule': 0, 'pass': 5000, 'enough': 50, 'auto': 0, 'updated': 1});
    insertRow(s.db, 'years', {'id': aid(101), 'name': '2025', 'number': 2025, 'starts': 1, 'ends': 2, 'created': 1, 'updated': 1});
    insertRow(s.db, 'terms', {'id': aid(102), 'year': 2025, 'number': 1, 'name': 'Term 1', 'starts': 1, 'ends': 2, 'created': 1, 'academic': aid(101)});
    s.db.touch({'promotion', 'years', 'terms'});
    await pumpPage(t, s, const PromotionPage(), size: const Size(390, 2800));
    expect(find.text('Promotion of 2026'), findsOneWidget);
    expect(find.text('To confirm'), findsOneWidget);
    expect(find.textContaining('1 to decide'), findsOneWidget);
    expect(find.text('Prepare a promotion'), findsOneWidget);
    expect(find.textContaining('For 2025'), findsOneWidget, reason: 'a year that ended and has no promotion yet');
    await t.tap(find.text('Promotion of 2026'));
    await t.pumpAndSettle();
    expect(find.byType(PromotionRunPage), findsOneWidget);
  });
}

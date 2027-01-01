// The exams of a term: two tabs (Exams and Requests), the round + that makes an exam on the first and a request on the second, and the actions that fit the exams chosen:
// delete (one or several, saying what goes and why one may not), publish the report cards that are ready, finish. The report cards by class are not here.
import 'dart:ui' show Size;

import 'package:eduxal_school/exams/new_exam.dart';
import 'package:eduxal_school/screens/office_exams.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import '../support/grants.dart';
import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

void main() {
  testWidgets('two tabs on top: Exams and Requests; the report cards are not a third section here', (t) async {
    final (s, _) = await examSchool();
    keptExam(s.db);
    await pumpPage(t, s, const ExamsArea(), size: const Size(390, 844));
    expect(find.text('Exams'), findsWidgets);
    expect(find.text('Requests'), findsOneWidget);
    expect(find.text('Report cards'), findsNothing);
    expect(find.text('Term reports by class'), findsNothing);
    expect(find.text('Mid term'), findsOneWidget);
    await t.tap(find.text('Requests'));
    await t.pumpAndSettle();
    expect(find.text('Mid term'), findsNothing);
    expect(find.text('No requests yet'), findsOneWidget);
  });

  testWidgets('the round + makes an exam on the first tab and a request on the second, on a phone and on a wide screen', (t) async {
    final (s, _) = await examSchool();
    for (final size in [const Size(390, 844), const Size(1280, 800)]) {
      await pumpPage(t, s, const ExamsArea(), size: size);
      expect(find.byTooltip('New exam'), findsOneWidget, reason: '${size.width}');
      expect(find.byTooltip('New request'), findsNothing);
      await t.tap(find.text('Requests'));
      await t.pumpAndSettle();
      expect(find.byTooltip('New request'), findsOneWidget, reason: '${size.width}');
      expect(find.byTooltip('New exam'), findsNothing);
      await t.tap(find.text('Exams').first);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('New exam'));
      await t.pumpAndSettle();
      expect(find.byType(NewExamPage), findsOneWidget, reason: '${size.width}');
      await t.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a person who may not make exams is not offered the +', (t) async {
    final (s0, _) = await examSchool(owner: false);
    keptExam(s0.db);
    final me = holding(s0, [('exams', 'list', null)]);
    await pumpPage(t, me, const ExamsArea(), size: const Size(390, 844));
    expect(find.byTooltip('New exam'), findsNothing);
    expect(find.text('Mid term'), findsOneWidget);
  });

  testWidgets('choosing exams gives delete, which says what goes with each; several go after one question', (t) async {
    final (s, who) = await examSchool();
    final a = keptExam(s.db, name: 'First test');
    insertRow(s.db, 'results', {'student': who['Blue']![0], 'item': eid(910), 'kind': 2, 'score': 50, 'marker': 1, 'status': 1, 'updated': 0});
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'exams', {'id': eid(950), 'name': 'Second test', 'term': X.term, 'starts': now, 'ends': now + 1, 'status': 0, 'staff': X.office, 'created': now, 'updated': now});
    s.db.touch({'results', 'exams'});
    expect(a, isNotEmpty);
    await pumpPage(t, s, const ExamsArea(), size: const Size(500, 900));
    await t.longPress(find.text('First test'));
    await t.pumpAndSettle();
    await t.tap(find.text('Second test'));
    await t.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    await t.tap(find.byTooltip('Delete'));
    await t.pumpAndSettle();
    expect(find.text('Delete 2 exams?'), findsOneWidget);
    expect(find.textContaining('First test: 5 papers and 1 result go with it.'), findsOneWidget);
    expect(find.textContaining('Second test: It has nothing in it yet.'), findsOneWidget);
    await t.tap(find.text('Delete').last);
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exams.delete', 'exams.delete']);
    expect(s.db.count('SELECT count(*) FROM exams'), 0);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('an exam among those chosen that may not be deleted is left and said: finished, or a report card of it published', (t) async {
    final (s, _) = await examSchool();
    keptExam(s.db, name: 'Done one');
    s.db.execute('UPDATE exams SET status = 4');
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'exams', {'id': eid(950), 'name': 'Open one', 'term': X.term, 'starts': now, 'ends': now + 1, 'status': 0, 'staff': X.office, 'created': now, 'updated': now});
    s.db.touch({'exams'});
    await pumpPage(t, s, const ExamsArea(), size: const Size(500, 900));
    await t.longPress(find.text('Done one'));
    await t.pumpAndSettle();
    await t.tap(find.text('Open one'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Delete'));
    await t.pumpAndSettle();
    expect(find.text('Delete Open one?'), findsOneWidget);
    expect(find.textContaining('Done one: it is finished: it is kept as it was'), findsOneWidget);
    await t.tap(find.text('Delete').last);
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exams.delete']);
    expect(s.db.count('SELECT count(*) FROM exams WHERE name = ?', ['Done one']), 1);
    expect(s.db.count('SELECT count(*) FROM exams WHERE name = ?', ['Open one']), 0);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('finish and publish are offered for the exams chosen; publish says when nothing is ready', (t) async {
    final (s, _) = await examSchool();
    keptExam(s.db, name: 'Marking one');
    await pumpPage(t, s, const ExamsArea(), size: const Size(500, 900));
    await t.longPress(find.text('Marking one'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Publish'));
    await t.pumpAndSettle();
    expect(find.text('Nothing to publish yet'), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Finish'));
    await t.pumpAndSettle();
    await t.tap(find.text('Finish').last);
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exams.publish']);
    expect(s.db.value('SELECT status FROM exams WHERE name = ?', ['Marking one']), 4);
    await t.pump(const Duration(seconds: 8));
  });
}

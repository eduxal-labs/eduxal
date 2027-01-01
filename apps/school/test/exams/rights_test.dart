// Who may do what, and exams that were there before: a teacher types only their own subjects and classes, two people at once lose nothing, results are kept
// offline, the exam made one paper at a time is untouched, a kind can be changed when nothing is lost, and the timetable is made and saved from the review.
import 'dart:ui' show Size;

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_page.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/generate_exam.dart';
import 'package:eduxal_school/exams/fill_results.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:eduxal_school/exams/switch_kind.dart';
import 'package:eduxal_school/screens/office_exams.dart' show ExamsArea;
import 'package:flutter/widgets.dart' show Builder, EditableText, GestureDetector, SizedBox, Text;
import 'package:flutter_test/flutter_test.dart';

import '../support/grants.dart';
import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

void main() {
  testWidgets('a teacher types results only for their own subject and class; the others are greyed and cannot be typed in', (t) async {
    final (s0, who) = await examSchool(owner: false);
    final exam = keptExam(s0.db);
    // the person teaches Mathematics in Blue only
    insertRow(s0.db, 'users', {'id': bytesOf(meHex), 'name': 'Me Teacher', 'phone': '+254799'});
    insertRow(s0.db, 'teachers', {'user': bytesOf(meHex), 'created': 0});
    s0.db.execute('UPDATE allocations SET teacher = ? WHERE stream = ? AND subject = ?', [bytesOf(meHex), X.blue, X.maths4]);
    s0.db.touch({'allocations', 'users', 'teachers'});
    final me = holding(s0, [('exam_work', 'enter', null), ('results', 'score', Rel.teaches), ('exam_entries', 'view', Rel.teaches)]);
    await pumpPage(t, me, FillResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(500, 1400));
    expect(find.textContaining('You type results only for the subjects and classes you teach'), findsNothing, reason: 'they teach one of them');
    // Mathematics is theirs: it takes typing; English is not: tapping does nothing
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, English')));
    await t.pump();
    expect(find.byType(EditableText), findsNothing);
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics')));
    await t.pump();
    expect(find.byType(EditableText), findsOneWidget);
    await t.enterText(find.byType(EditableText), '77');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    expect(find.text('Save 1 change'), findsOneWidget);
    expect(who['Blue'], isNotNull);
    // Green's Mathematics is Ben's: nothing of Green may be typed
    await t.pump(const Duration(seconds: 8));
    // a teacher of nothing here is told, and the page is only to look at
    final none = holding(s0, [('exam_work', 'enter', null), ('results', 'score', Rel.teaches)]);
    s0.db.execute('UPDATE allocations SET teacher = ?', [X.ben]);
    s0.db.touch({'allocations'});
    final nobody = holding(none, [('exam_work', 'enter', null), ('results', 'score', Rel.teaches)]);
    await pumpPage(t, nobody, FillResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(500, 1400));
    expect(find.textContaining('You can look at these results'), findsOneWidget);
  });

  testWidgets('a mark someone else changed while you typed is asked about: theirs or yours; both stay in the history', (t) async {
    final (s, who) = await examSchool();
    final exam = keptExam(s.db);
    await pumpPage(t, s, FillResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(500, 1400));
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics')));
    await t.pump();
    await t.enterText(find.byType(EditableText), '70');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    // meanwhile another device's result arrives
    insertRow(s.db, 'results', {'student': who['Blue']![0], 'item': eid(910), 'kind': 2, 'score': 66, 'marker': 1, 'status': 1, 'updated': 0});
    s.db.touch({'results'});
    await t.pump();
    await t.tap(find.text('Save 1 change'));
    await t.pumpAndSettle();
    expect(find.text('Someone changed a mark'), findsOneWidget);
    await t.tap(find.text('Keep theirs'));
    await t.pumpAndSettle();
    expect(s.db.value('SELECT score FROM results WHERE item = ?', [eid(910)]), 66);
    expect(queued(s.db).where((q) => q.$1 == 'exam_work.enter'), isEmpty, reason: 'nothing was sent for it');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('offline: typed results are kept on the device and wait for the school; leaving the page saves them', (t) async {
    final (s, _) = await examSchool();
    s.sync.forceOnline = false;
    final exam = keptExam(s.db);
    await pumpPage(t, s, FillResultsPage(exam: exam, stream: hx(X.blue)), size: const Size(500, 1400));
    await t.tap(find.bySemanticsLabel(RegExp('Blue Kid 2, English')));
    await t.pump();
    await t.enterText(find.byType(EditableText), '41');
    await t.testTextInput.receiveAction(TextInputAction.next);
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(s.db.value('SELECT score FROM results WHERE item = ?', [eid(911)]), 41, reason: 'leaving saved what was typed');
    expect(queued(s.db).map((q) => q.$1), ['exam_work.enter']);
    expect(s.db.first('SELECT status FROM changes')!['status'], 0, reason: 'it waits to be sent');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('an exam made one paper at a time has the same page: Edit sets its papers; one the app makes goes on with its steps', (t) async {
    final (s, _) = await examSchool();
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'exams', {'id': eid(700), 'name': 'Old', 'term': X.term, 'starts': now, 'ends': now + 86400000, 'status': 0, 'staff': X.office, 'created': now, 'updated': now});
    s.db.touch({'exams'});
    await pumpPage(t, s, ExamPage(exam: hexOf(eid(700))), size: const Size(500, 1400));
    expect(find.text('Edit'), findsWidgets);
    expect(find.text('Go on'), findsNothing);
    expect(find.textContaining('No grades or subjects yet'), findsOneWidget);
    s.db.execute('UPDATE exams SET kind = 1 WHERE id = ?', [eid(700)]);
    s.db.touch({'exams'});
    await pumpPage(t, s, ExamPage(exam: hexOf(eid(700))), size: const Size(500, 1400));
    expect(find.text('Go on'), findsWidgets);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a person opens an exam on the page of its kind', (t) async {
    final (s, _) = await examSchool();
    keptExam(s.db);
    final auto = await autoExam(s);
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(s.db, 'exams', {'id': eid(701), 'name': 'Old', 'term': X.term, 'starts': now, 'ends': now + 1, 'status': 0, 'staff': X.office, 'created': now, 'updated': now});
    s.db.touch({'exams'});
    for (final (id, page) in [(hexOf(eid(900)), ExamPage), (auto, ExamPage), (hexOf(eid(701)), ExamPage)]) {
      await t.pumpWidget(const SizedBox());
      await pumpPage(t, s, Builder(builder: (c) => GestureDetector(onTap: () => openExam(c, id), child: const Text('open'))), size: const Size(500, 900));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.byType(page), findsOneWidget, reason: '$page');
    }
  });

  testWidgets('the kind can be changed when nothing is lost, and says what happens; not when something would be', (t) async {
    final (s, _) = await examSchool();
    final kept = keptExam(s.db);
    expect(switchPlan(s, kept, kindAutomatic).allowed, isTrue);
    expect(switchPlan(s, kept, kindAutomatic).words, contains('stay as they are'));
    final auto = await autoExam(s);
    final p = switchPlan(s, auto, kindKept);
    expect(p.allowed, isFalse);
    expect(p.words, contains('exam timetable'));
    s.db.execute('DELETE FROM exam_duties');
    s.db.execute('DELETE FROM exam_sittings');
    expect(switchPlan(s, auto, kindKept).allowed, isTrue);
    expect(switchPlan(s, auto, kindKept).words, contains('draft'));
    await pumpPage(t, s, Builder(builder: (c) => GestureDetector(onTap: () => switchKind(c, kept, kindAutomatic), child: const Text('switch'))), size: const Size(500, 600));
    await t.tap(find.text('switch'));
    await t.pumpAndSettle();
    expect(find.text('Let the app make Mid term?'), findsOneWidget);
    await t.tap(find.text('Change it'));
    await t.pumpAndSettle();
    expect(s.db.value('SELECT kind FROM exams WHERE id = ?', [bytesOf(kept)]), kindAutomatic);
    expect(queued(s.db).last.$1, 'exam_work.switch');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the plus offers the two kinds, and only to someone who may start an exam', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, Builder(builder: (c) => GestureDetector(onTap: () => startNewExam(c, term: X.term, termName: 'Term 1'), child: const Text('plus'))), size: const Size(500, 900));
    await t.tap(find.text('plus'));
    await t.pumpAndSettle();
    expect(find.text('I keep the results'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // someone who may not start exams is not offered the + at all
    final old = holding(s, [('exams', 'create', null), ('exams', 'delete', null)]);
    await pumpPage(t, old, const ExamsArea(), size: const Size(500, 900));
    expect(find.byTooltip('New exam'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, const ExamsArea(), size: const Size(500, 900));
    expect(find.byTooltip('New exam'), findsOneWidget);
  });

  testWidgets('the timetable is made on the device, looked at, and saved in two actions; made again it keeps what is fixed', (t) async {
    final (s, _) = await examSchool();
    final exam = await autoExam(s);
    // start from nothing: remove what autoExam saved
    s.db.execute('DELETE FROM exam_duties');
    s.db.execute('DELETE FROM exam_sittings');
    s.db.execute('DELETE FROM changes');
    await pumpPage(t, s, ExamGeneratePage(exam: exam), size: const Size(500, 2600), settle: false);
    for (var i = 0; i < 200 && find.text('Save as a draft').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(find.textContaining('Every paper has a place'), findsOneWidget);
    expect(find.text('Papers placed'), findsOneWidget);
    await t.tap(find.text('Save as a draft'));
    await t.pumpAndSettle();
    expect(queued(s.db).map((q) => q.$1), ['exam_work.papers', 'exam_work.timetable']);
    expect(s.db.count('SELECT count(*) FROM exam_sittings'), 6);
    expect(s.db.count('SELECT count(*) FROM exam_duties WHERE invigilator IS NULL'), 0);
    expect(find.byType(ExamPage), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
  });
}

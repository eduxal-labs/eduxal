// The steps of an automatic exam: each step, going back and on, the draft kept in the school as it goes and read again later (also by another device), the
// system Back button going one step back, coverage as a tree with a warning for too few questions, days from a calendar, rooms and invigilators, rules, the check.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/steps_cover.dart';
import 'package:eduxal_school/exams/steps_ctl.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:flutter/widgets.dart' show EditableText, Semantics, ValueKey;
import 'package:flutter_test/flutter_test.dart';

import '../support/page_name.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

class Few extends ContentStore {
  Few(this.n) : super('s');
  final int n;
  @override
  Future<TopicContent> topic(String topic) async => TopicContent(const [], [for (var i = 0; i < n; i++) Published(id: '6763a1f0a1b2c3d4e5f6${(0x100 + i + int.parse(topic.substring(20), radix: 16) * 20).toRadixString(16).padLeft(4, '0')}', version: 'v' * 24, marks: 2, difficulty: i % 3, lesson: hexOf(X.lessonA1))]);
  @override
  Future<Question> question(String id, String version) async => Question.of({'stem': 'q', 'parts': const []});
  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}

Future<void> next(WidgetTester t) async {
  await t.tap(find.byTooltip('Continue'));
  await t.pumpAndSettle();
}

Map<String, Object?> setup(SchoolCtxDb s, String exam) => s.first('SELECT * FROM exam_setups WHERE exam = ?', [bytesOf(exam)])!;

typedef SchoolCtxDb = dynamic;

void main() {
  testWidgets('the steps one by one: the exam is made when the name is given, and every step keeps its words', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, ExamStepsPage(term: hx(X.term), termName: 'Term 1'), size: const Size(500, 2600));
    expect(find.text('Step 1 of 8 · Name and dates'), findsOneWidget);
    // nothing is made before there is a name
    await t.tap(find.byTooltip('Continue'));
    await t.pump();
    expect(find.text('Give the exam a name first.'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
    await t.pumpAndSettle();
    expect(s.db.count('SELECT count(*) FROM exams'), 0);
    await t.enterText(find.byKey(const ValueKey('exam-name')), 'End of term');
    await next(t);
    expect(find.text('Step 2 of 8 · Grades'), findsOneWidget);
    expect(find.text('FORM 3'), findsOneWidget);
    expect(find.text('FORM 4'), findsOneWidget);
    final e = s.db.first('SELECT * FROM exams')!;
    expect((e['kind'], e['status'], e['name']), (1, 0, 'End of term'));
    expect(queued(s.db).map((q) => q.$1), ['exam_work.start']);
    final exam = hexOf(e['id']);
    for (final (n, words) in [(3, 'Subjects and papers'), (4, 'What it covers'), (5, 'Days and times'), (6, 'Rooms and invigilators'), (7, 'Rules'), (8, 'Check and make')]) {
      await next(t);
      expect(find.text('Step $n of 8 · $words'), findsOneWidget);
    }
    expect(find.byTooltip('Continue'), findsNothing, reason: 'the last step has its own button');
    expect(find.text('Make the exam timetable'), findsOneWidget);
    expect(ExamPlan.decode(setup(s.db, exam)['plan'] as String).grades.length, 2);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('a class can be left out; the draft is kept and read again later, on this or another device', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, ExamStepsPage(term: hx(X.term), termName: 'Term 1'), size: const Size(500, 2600));
    await t.enterText(find.byKey(const ValueKey('exam-name')), 'Mid');
    await next(t);
    await t.tap(find.text('4 Green'));
    await t.pumpAndSettle();
    await next(t);
    await t.pump(const Duration(seconds: 3));
    final exam = hexOf(s.db.first('SELECT id FROM exams')!['id']);
    final plan = ExamPlan.decode(setup(s.db, exam)['plan'] as String);
    expect(plan.leftOut, {hexOf(X.green)});
    expect(setup(s.db, exam)['step'], 2);
    final q = queued(s.db).map((q) => q.$1).toList();
    expect(q.first, 'exam_work.start');
    expect(q.skip(1).every((x) => x == 'exam_work.save') && q.length >= 2, isTrue, reason: '$q');
    // another device: the same school rows, a new page for the exam
    await pumpPage(t, s, ExamStepsPage(exam: exam), size: const Size(500, 2600));
    expect(find.text('Step 3 of 8 · Subjects and papers'), findsOneWidget);
    expect(pageNamed('Mid'), findsWidgets);
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('the system Back button goes one step back and keeps the draft', (t) async {
    final (s, _) = await examSchool();
    await pumpPage(t, s, ExamStepsPage(term: hx(X.term), termName: 'Term 1'), size: const Size(500, 2600));
    await t.enterText(find.byKey(const ValueKey('exam-name')), 'Mid');
    await next(t);
    await next(t);
    expect(find.text('Step 3 of 8 · Subjects and papers'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Step 2 of 8 · Grades'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Step 1 of 8 · Name and dates'), findsOneWidget);
    final exam = hexOf(s.db.first('SELECT id FROM exams')!['id']);
    expect(setup(s.db, exam)['step'], 0);
    expect(find.text('Mid'), findsWidgets, reason: 'the draft is kept');
    await t.pump(const Duration(seconds: 8));
  });

  testWidgets('subjects with their papers; coverage as a tree; too few questions is a clear warning; lower grades can be added', (t) async {
    final saved = contentStoreFor;
    contentStoreFor = (_) => Few(8);
    addTearDown(() => contentStoreFor = saved);
    final (s, _) = await examSchool();
    final plan = startingPlan(s.db, termNumber: 1);
    final c = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End', starts: 0, ends: 0, step: 2);
    await pumpPage(t, s, ExamStepsPage(ctl: c), size: const Size(500, 2600));
    // the grades are listed closed, each with one line of what is set in it; a tap opens one and closes the other
    expect(find.text('Art'), findsNothing);
    expect(find.textContaining('subjects, out of 100, 120 min'), findsWidgets);
    await t.tap(find.bySemanticsLabel(RegExp(r'^Form 4\. ')));
    await t.pumpAndSettle();
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.text('Art'), findsOneWidget);
    // opening the other grade closes this one; all subjects of that grade get the same marks, and the first grade is not touched
    await t.tap(find.bySemanticsLabel(RegExp(r'^Form 3\. ')));
    await t.pumpAndSettle();
    expect(find.text('Art'), findsNothing, reason: 'Form 4 closed when Form 3 opened');
    await t.enterText(find.descendant(of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'All Form 3 subjects out of'), matching: find.byType(EditableText)), '60');
    await t.tap(find.byTooltip('Apply').at(2));
    await t.pumpAndSettle();
    expect(c.plan.subjects[hx(X.form3)]!.every((x) => x.papers.every((p) => p.marks == 60)), isTrue);
    expect(c.plan.subjects[hx(X.form4)]!.every((x) => x.papers.every((p) => p.marks == 100)), isTrue, reason: 'the other grade is not touched');
    // the maths paper of Form 4 covers algebra (all of it) and nothing from the lower grade
    final maths = plan.subjects[hx(X.form4)]!.firstWhere((x) => x.name == 'Mathematics');
    final pid = maths.papers.first.id;
    expect(plan.cover[pid]!.topics, {hx(X.algebra), hx(X.geometry)});
    // the page of the steps lets go of its state when it goes; the coverage page is opened over it in the app, so it has its own here
    final c2 = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End', starts: 0, ends: 0, step: 3);
    addTearDown(c2.dispose);
    await pumpPage(t, s, CoveragePage(c: c2, paper: pid), size: const Size(500, 2600), settle: false);
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
    }
    expect(find.text('Algebra'), findsOneWidget);
    expect(find.text('FROM FORM 3'), findsWidgets, reason: 'topics of a lower grade of the same subject');
    expect(find.text('Fractions'), findsOneWidget);
    // 2 topics x 8 questions x 2 marks = 32 marks for a paper of 100: too few
    expect(find.textContaining('Only 16 questions with 32 marks for a paper of 100'), findsOneWidget);
    // take Geometry out and open Algebra's lessons: one lesson off makes the topic its other lessons
    await t.tap(find.byKey(ValueKey('topic-${hx(X.geometry)}')));
    await t.pump();
    expect(plan.cover[pid]!.topics, {hx(X.algebra)});
    await t.tap(find.byTooltip('Lessons').first);
    await t.pump();
    await t.tap(find.byKey(ValueKey('lesson-${hx(X.lessonA1)}')));
    await t.pumpAndSettle();
    expect(plan.cover[pid]!.topics, isEmpty);
    expect(plan.cover[pid]!.lessons, {hx(X.lessonA2)});
    await t.tap(find.byKey(ValueKey('lesson-${hx(X.lessonA1)}')));
    await t.pumpAndSettle();
    expect(plan.cover[pid]!.topics, {hx(X.algebra)}, reason: 'all lessons again: the whole topic');
    // a lower grade's topic is added
    await t.tap(find.byKey(ValueKey('topic-${hx(X.fractions)}')));
    await t.pump();
    expect(plan.cover[pid]!.topics, {hx(X.algebra), hx(X.fractions)});
    final s2 = await t.runAsync(() => supplyOf(c2, plan.cover[pid]!));
    expect(s2!.count, 16);
    expect(marksNeeded(c2, pid), 100);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('days from a calendar: school days are on, a date can be switched; sessions can differ for a date; the time check', (t) async {
    final (s, _) = await examSchool();
    final plan = startingPlan(s.db, termNumber: 1);
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    final c = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End', starts: mon, ends: mon + 18 * 86400000, step: 4);
    await pumpPage(t, s, ExamStepsPage(ctl: c), size: const Size(390, 3000));
    expect(find.textContaining('15 days chosen'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Wed 10 Feb, on'));
    await t.pump();
    expect(plan.daysOff, {mon + 9 * 86400000});
    expect(find.textContaining('14 days chosen'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Sat 6 Feb, off'));
    await t.pump();
    expect(plan.daysOn, {mon + 5 * 86400000});
    expect(find.textContaining('15 days chosen'), findsOneWidget);
    // each cell of the calendar is a target of at least 44
    final cell = t.getSize(find.bySemanticsLabel('Mon 1 Feb, on'));
    expect(cell.height, greaterThanOrEqualTo(44));
    expect(cell.width, greaterThanOrEqualTo(44));
    expect(find.textContaining('The time is enough'), findsOneWidget);
    // too little time says so
    for (final sl in [...plan.slots]) {
      plan.slots.remove(sl);
    }
    plan.slots.add(const Slot(480, 530));
    c.changed();
    await t.pump();
    expect(find.textContaining('The longest paper takes 120 minutes and the longest session is 50'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('rooms are the class\'s own at first and can be changed; who may invigilate; rules with good values', (t) async {
    final (s, _) = await examSchool();
    final plan = startingPlan(s.db, termNumber: 1);
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    final c = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End', starts: mon, ends: mon + 11 * 86400000, step: 5);
    await pumpPage(t, s, ExamStepsPage(ctl: c), size: const Size(500, 3000));
    expect(find.text('Room: 4 Blue'), findsOneWidget);
    expect(find.text('Tom Odhiambo'), findsOneWidget);
    // the office worker is not a teacher: not chosen at first
    await t.tap(find.text('Olive Office'));
    await t.pump();
    expect(plan.invigilators!.contains(hx(X.office)), isTrue);
    await t.tap(find.text('Tom Odhiambo'));
    await t.pump();
    expect(plan.invigilators!.contains(hx(X.tom)), isFalse);
    await t.tap(find.text('Room: 4 Blue'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).last, 'Hall');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(plan.rooms[hx(X.blue)], 'Hall');
    await t.pump(const Duration(seconds: 8));
    c.step = 6;
    c.changed();
    await t.pump();
    expect(plan.rules.maxPerDay, 2);
    expect(plan.rules.restMinutes, 30);
    expect(find.text('Heavy subjects on different days'), findsOneWidget);
    await t.tap(find.text('Practicals by themselves'));
    await t.pump();
    expect(plan.rules.practicalAlone, isFalse);
  });

  testWidgets('the last step lists what is missing, with the step that fixes it, and does not go on while a problem is left', (t) async {
    final saved = contentStoreFor;
    contentStoreFor = (_) => Few(30);
    addTearDown(() => contentStoreFor = saved);
    final (s, _) = await examSchool();
    final plan = startingPlan(s.db, termNumber: 1);
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    final c = StepsCtl(s, term: hx(X.term), plan: plan, name: 'End', starts: mon, ends: mon + 11 * 86400000, step: 7);
    await pumpPage(t, s, ExamStepsPage(ctl: c), size: const Size(500, 3000));
    expect(find.textContaining('covers no topic'), findsWidgets);
    expect(find.text('Step 4: What it covers'), findsWidgets);
    await t.tap(find.text('Make the exam timetable'));
    await t.pump();
    expect(find.text('Step 4 of 8 · What it covers'), findsOneWidget, reason: 'it goes to the step that needs fixing');
    await t.pump(const Duration(seconds: 8));
    // give every paper a topic: nothing is in the way any more
    for (final p in plan.allPapers) {
      plan.cover[p.id] = Cover(topics: {hx(X.algebra)});
    }
    c.step = 7;
    c.changed();
    await t.pumpAndSettle();
    expect(find.textContaining('Everything is in place'), findsOneWidget);
    expect(jsonDecode(plan.encode()), isA<Map>());
  });
}

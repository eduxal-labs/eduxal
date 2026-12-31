// The plan of an automatic exam: only the grades the school has classes in, what is taught so far and topics of lower grades, the days over three weeks with a
// holiday, the papers copied to other grades, what the plan is checked for, and that the draft survives being written and read.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/plan_check.dart';
import 'package:eduxal_school/exams/solver.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

void main() {
  test('only the grades the school really has classes in, never all of the curriculum', () async {
    final (s, _) = await examSchool();
    insertRow(s.db, 'grades', {'id': eid(77), 'curriculum': X.curriculum, 'name': 'Form 1', 'position': 1});
    insertRow(s.db, 'subjects', {'id': eid(78), 'grade': eid(77), 'name': 'Mathematics', 'position': 0});
    insertRow(s.db, 'grades', {'id': eid(79), 'curriculum': X.curriculum, 'name': 'Form 2', 'position': 2});
    final plan = startingPlan(s.db, termNumber: 1);
    expect(plan.grades.toSet(), {hexOf(X.form3), hexOf(X.form4)});
    expect(plan.subjects.keys.toSet(), plan.grades.toSet());
    expect(gradesWithClasses(s.db).map((g) => g.$2), ['Form 3', 'Form 4']);
    // a class with no students is not a reason for a grade
    insertRow(s.db, 'streams', {'id': eid(80), 'grade': eid(79), 'name': 'Empty', 'year': 2027, 'created': 0, 'updated': 0});
    expect(gradesWithClasses(s.db).map((g) => g.$2), ['Form 3', 'Form 4']);
  });

  test('a subject only where the school teaches it; its papers have good marks and minutes', () async {
    final (s, _) = await examSchool();
    final subs = subjectsTaught(s.db, hexOf(X.form4), 1);
    expect(subs.map((x) => x.name), ['Mathematics', 'English', 'Science', 'Art']);
    insertRow(s.db, 'subjects', {'id': eid(81), 'grade': X.form4, 'name': 'Latin', 'position': 9});
    expect(subjectsTaught(s.db, hexOf(X.form4), 1).map((x) => x.name), isNot(contains('Latin')), reason: 'nobody teaches it');
    expect(subs.first.papers.single.marks, 100);
    expect(subs.first.papers.single.minutes, minutesFor(100));
  });

  test('formats of the curriculum that apply in the term become the papers', () async {
    final (s, _) = await examSchool();
    insertRow(s.db, 'formats', {'id': eid(90), 'subject': X.science4, 'code': 'P1', 'name': 'Paper 1', 'marks': 60, 'weight': 60, 'term': null});
    insertRow(s.db, 'formats', {'id': eid(91), 'subject': X.science4, 'code': 'P2', 'name': 'Practical', 'marks': 40, 'weight': 40, 'term': null});
    insertRow(s.db, 'formats', {'id': eid(92), 'subject': X.science4, 'code': 'P3', 'name': 'Project', 'marks': 20, 'weight': 20, 'term': 3});
    final sci = subjectsTaught(s.db, hexOf(X.form4), 1).firstWhere((x) => x.name == 'Science');
    expect(sci.papers.map((p) => (p.name, p.marks)), [('Paper 1', 60), ('Practical', 40)], reason: 'the project applies from term 3');
    expect(sci.papers.last.practical, isTrue);
    expect(subjectsTaught(s.db, hexOf(X.form4), 3).firstWhere((x) => x.name == 'Science').papers.length, 3);
  });

  test('what was taught so far is chosen at first; topics of lower grades of the same subject can be added', () async {
    final (s, _) = await examSchool();
    // an assessment on Algebra has been set: Algebra is taught, Geometry not yet
    final al = s.db.first('SELECT id FROM allocations WHERE subject = ? LIMIT 1', [X.maths4])!;
    insertRow(s.db, 'assessments', {'id': eid(95), 'allocation': al['id'], 'item': X.algebra, 'kind': 0, 'title': 'Quiz', 'marks': 10, 'created': 0, 'updated': 0});
    final plan = startingPlan(s.db, termNumber: 1);
    final maths = plan.subjects[hexOf(X.form4)]!.firstWhere((x) => x.name == 'Mathematics');
    expect(plan.cover[maths.papers.first.id]!.topics, {hexOf(X.algebra)});
    // nothing recorded: everything is chosen
    final eng = plan.subjects[hexOf(X.form4)]!.firstWhere((x) => x.name == 'English');
    expect(plan.cover[eng.papers.first.id]!.topics, {hexOf(X.grammar)});
    final lower = lowerGradesOf(s.db, hexOf(X.form4), 'Mathematics');
    expect(lower.map((x) => x.$2), ['Form 3']);
    expect(lower.single.$3, hexOf(X.maths3));
    expect(lowerGradesOf(s.db, hexOf(X.form3), 'Mathematics'), isEmpty);
  });

  test('the days of three weeks with a holiday: school days only, any date on or off', () async {
    final plan = ExamPlan();
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    const d = 86400000;
    final last = mon + 18 * d;
    var dates = examDates(plan, mon, last, mask: 31);
    expect(dates.length, 15);
    expect(dates.every((x) => DateTime.fromMillisecondsSinceEpoch(x, isUtc: true).weekday <= 5), isTrue);
    plan.daysOff.add(mon + 9 * d); // a holiday in the second week
    dates = examDates(plan, mon, last, mask: 31);
    expect(dates.length, 14);
    expect(dates.contains(mon + 9 * d), isFalse);
    plan.daysOn.add(mon + 5 * d); // a Saturday on
    expect(examDates(plan, mon, last, mask: 31).contains(mon + 5 * d), isTrue);
    // sessions of one date can differ
    plan.slotsOf[mon] = const [Slot(480, 600)];
    expect(slotsOn(plan, mon).length, 1);
    expect(slotsOn(plan, mon + d).length, 3);
  });

  test('papers are copied to the same subjects of other grades', () async {
    final (s, _) = await examSchool();
    final plan = startingPlan(s.db, termNumber: 1);
    final m4 = plan.subjects[hexOf(X.form4)]!.firstWhere((x) => x.name == 'Mathematics');
    m4.papers
      ..clear()
      ..add(PlanPaper(id: 'a' * 24, name: 'Paper 1', marks: 50, minutes: 60))
      ..add(PlanPaper(id: 'b' * 24, name: 'Paper 2', marks: 50, minutes: 60));
    final n = copyPapers(s.db, plan, hexOf(X.form4), [hexOf(X.form3)]);
    expect(n, 2, reason: 'Mathematics and English have the same names in both grades');
    final m3 = plan.subjects[hexOf(X.form3)]!.firstWhere((x) => x.name == 'Mathematics');
    expect(m3.papers.map((p) => (p.name, p.marks)), [('Paper 1', 50), ('Paper 2', 50)]);
    expect(m3.papers.every((p) => p.id != 'a' * 24 && plan.cover.containsKey(p.id)), isTrue, reason: 'new ids, each with its coverage');
  });

  test('the draft is written and read again whole', () async {
    final (s, _) = await examSchool();
    final p = startingPlan(s.db, termNumber: 1);
    p.leftOut.add(hexOf(X.third));
    p.daysOff.add(5 * 86400000);
    p.slotsOf[86400000 * 3] = const [Slot(500, 600)];
    p.invigilators = [hexOf(X.tom)];
    p.maxTimes = 4;
    p.away[hexOf(X.tom)] = {86400000};
    p.rules = const XRules(maxPerDay: 3, restMinutes: 45, heavyApart: false, subjectApart: true, practicalAlone: false);
    p.fixed['p'] = (86400000, 480);
    p.reached = 5;
    final q = ExamPlan.decode(p.encode());
    expect(q.encode(), p.encode());
    expect(q.rules.maxPerDay, 3);
    expect(q.away[hexOf(X.tom)], {86400000});
    expect(ExamPlan.decode('not json').grades, isEmpty, reason: 'a damaged draft is an empty plan, not a crash');
  });

  test('the check says what is missing and where it is fixed; and whether the time is enough', () async {
    final (s, _) = await examSchool();
    final p = startingPlan(s.db, termNumber: 1);
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    List<PlanIssue> check() => checkPlan(s.db, p, starts: mon, ends: mon + 11 * 86400000, name: 'End', term: hexOf(X.term));
    expect(check().where((i) => i.problem && i.step != 3), isEmpty);
    final empty = check().where((i) => i.step == 3).map((i) => i.words);
    expect(empty.any((w) => w.contains('English') && w.contains('covers no topic')), isTrue);
    // a paper longer than the longest session
    p.subjects[hexOf(X.form4)]!.first.papers.first.minutes = 400;
    expect(check().any((i) => i.step == 4 && i.words.contains('400 minutes')), isTrue);
    p.subjects[hexOf(X.form4)]!.first.papers.first.minutes = 120;
    // too few days
    final tight = checkPlan(s.db, p, starts: mon, ends: mon, name: 'End', term: hexOf(X.term));
    expect(tight.any((i) => i.step == 4 && i.words.contains('days are needed')), isTrue);
    expect(roomFor(p, mon, mon + 11 * 86400000).enough, isTrue);
    expect(roomFor(p, mon, mon).enough, isFalse);
    p.grades.clear();
    expect(check().any((i) => i.step == 1), isTrue);
  });

  test('the solver input has the students who really take each paper, and who may invigilate', () async {
    final (s, who) = await examSchool();
    final p = startingPlan(s.db, termNumber: 1);
    final mon = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;
    final input = buildInput(s.db, p, starts: mon, ends: mon + 11 * 86400000);
    final art = input.papers.firstWhere((x) => x.name.contains('Art'));
    expect(art.students, {hexOf(who['Blue']![0]), hexOf(who['Blue']![1]), hexOf(who['Green']![0])}, reason: 'only those who take the option');
    expect(art.classes.toSet(), {hexOf(X.blue), hexOf(X.green)});
    final maths = input.papers.firstWhere((x) => x.name == 'Form 4 Mathematics');
    expect(maths.students.length, 12);
    expect(maths.heavy, isTrue);
    // a class left out does not sit
    p.leftOut.add(hexOf(X.green));
    final fewer = buildInput(s.db, p, starts: mon, ends: mon + 11 * 86400000);
    expect(fewer.papers.firstWhere((x) => x.name == 'Form 4 Mathematics').students.length, 6);
    // teachers with lessons then, from the published lesson timetable of classes that are not in the exam
    expect(input.staff.firstWhere((x) => x.id == hexOf(X.tom)).lessons, isEmpty, reason: 'Form 3 sits the exam: its lessons are not held');
    p.leftOut.add(hexOf(X.third));
    expect(buildInput(s.db, p, starts: mon, ends: mon + 11 * 86400000).staff.firstWhere((x) => x.id == hexOf(X.tom)).lessons.isNotEmpty, isTrue, reason: 'Tom teaches Form 3 on Mondays and it does not sit the exam');
    p.leftOut.remove(hexOf(X.third));
    expect(input.staff.firstWhere((x) => x.id == hexOf(X.tom)).teaches.contains('${hexOf(X.blue)}|${hexOf(X.maths4)}'), isTrue);
    p.leftOut.clear();
    expect(solveExam(input).unplaced, isEmpty);
    expect(kindKept, 2);
  });
}

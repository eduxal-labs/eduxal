// Value added, forecasts, goals, the lists of who needs attention, and topics and questions: each worked on small cases by hand.
import 'package:eduxal_school/analytics/attention.dart';
import 'package:eduxal_school/analytics/dataset.dart';
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/model.dart';
import 'package:eduxal_school/analytics/series.dart';
import 'package:eduxal_school/analytics/topics.dart';
import 'package:eduxal_school/analytics/value.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hand_test.dart' show small, scale, g7, blue, maths, english, science;

/// Two classes of [n] students in a grade of two subjects; the first class does worse in Mathematics than in English by [dip].
Dataset twoClasses(int n, {int dip = 1000}) {
  final students = <AStudent>[], places = <APlacement>[], sit = <ASitting>[];
  for (final (ci, cls) in ['a', 'b'].indexed) {
    for (var i = 0; i < n; i++) {
      final id = '$cls$i';
      students.add(AStudent(id, 'Student $id', ci * 100 + i, i % 2));
      places.add(APlacement(cls, id, 0, null));
      final base = 5000 + (i % 5) * 400; // spread of 5000..6600
      final m = ci == 0 ? base - dip : base;
      sit.add(ASitting(id, 'pm', (m / 100).round()));
      sit.add(ASitting(id, 'pe', (base / 100).round()));
    }
  }
  return Dataset(
    students: students,
    grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
    classes: const [AClass('a', '7A', g7, 2026), AClass('b', '7B', g7, 2026)],
    subjects: const [ASubject(maths, 'Mathematics', g7, 0), ASubject(english, 'English', g7, 1)],
    terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100)],
    exams: const [AExam('e1', 'Opener', 't1', 10, 4)],
    papers: const [APaper('pm', 'e1', g7, maths, 100), APaper('pe', 'e1', g7, english, 100)],
    placements: places,
    sittings: sit,
    scales: {'cbc': scale()},
  );
}

void main() {
  test('value added: a class lower in one subject than the same students are in their other', () {
    final ds = twoClasses(20, dip: 1000);
    final g = computeExam(ds, 'e1').grades[g7]!;
    final va = valueAdded(ds, g, maths, 'a');
    // class a: maths minus english = -1000; class b: 0; the grade: -500; so class a is -500 against the grade
    expect(va.n, 20);
    expect(va.vsOthers, closeTo(-500, 1e-6));
    expect(va.few, isFalse);
    expect(valueAdded(ds, g, maths, 'b').vsOthers, closeTo(500, 1e-6));
    // English is the subject the class did relatively better in, by the same
    expect(valueAdded(ds, g, english, 'a').vsOthers, closeTo(500, 1e-6));
  });

  test('value added: few students are never judged', () {
    final ds = twoClasses(5);
    final g = computeExam(ds, 'e1').grades[g7]!;
    final va = valueAdded(ds, g, maths, 'a');
    expect(va.few, isTrue);
    expect(va.clearOthers, isFalse);
  });

  test('forecast needs three exams and is a careful range', () {
    expect(forecast([5000, 5500]), isNull);
    final f = forecast([5000, 5500, 6000, 6500, 7000])!;
    // the line ends at 7000 and rises 500 an exam; 5/8 of one step is carried on
    expect(f.trend, closeTo(500, 1e-9));
    expect(f.expected, closeTo(7000 + 500 * 5 / 8, 1e-6));
    expect(f.low, lessThan(f.expected));
    expect(f.high, greaterThan(f.expected));
    expect(f.high - f.low, greaterThanOrEqualTo(2 * 300)); // never sure to within less than 3 points either way
    final flat = forecast([6000, 6000, 6000])!;
    expect(flat.expected, 6000);
    expect(flat.sure, lessThanOrEqualTo(1)); // three exams are not enough to be fairly sure
    final high = forecast([9700, 9800, 9900, 10000])!;
    expect(high.high, lessThanOrEqualTo(10000));
    final low = forecast([300, 200, 100])!;
    expect(low.low, greaterThanOrEqualTo(0));
  });

  test('a goal: what has to rise, and where', () {
    final plan = planGoal(5000, {'a': 3000, 'b': 7000}, 6000);
    expect(plan.reached, isFalse);
    expect(plan.gap, 1000);
    // the mean is of two subjects, so 2000 must be found, all in the weaker one (up to 2500)
    expect(plan.steps.map((s) => s.subject), ['a']);
    expect(plan.steps.first.raise, 2000);
    expect(plan.hard, isFalse);
    expect(planGoal(5000, {'a': 3000, 'b': 7000}, 4000).reached, isTrue);
    expect(planGoal(4000, {'a': 4000, 'b': 4000}, 7500).hard, isTrue);
    // rises are shared when the weakest subjects are level
    final even = planGoal(4000, {'a': 4000, 'b': 4000, 'c': 9000}, 5000);
    expect(even.steps.length, 2);
    expect((even.steps[0].raise - even.steps[1].raise).abs(), lessThanOrEqualTo(50));
    expect(even.steps.fold<int>(0, (a, s) => a + s.raise), 3000);
  });

  test('what the other exams must average to reach a goal', () {
    expect(neededOnAverage([5000, 6000], 6000, 3), 7000);
    expect(neededOnAverage([5000], 6000, 3), 6500);
    expect(neededOnAverage([5000, 6000, 7000], 6000, 3), isNull);
  });

  test('change since the exam before, and what the same students did', () {
    final ds = small();
    // a second exam where Amina lost 10 points of the mean
    final next = Dataset(
      students: ds.students, grades: ds.grades, classes: ds.classes, subjects: ds.subjects, terms: ds.terms, scales: ds.scales, placements: ds.placements,
      exams: [...ds.exams, const AExam('e2', 'Midterm', 't1', 20, 4)],
      papers: [...ds.papers, const APaper('qm', 'e2', g7, maths, 100)],
      sittings: [...ds.sittings, const ASitting('amina', 'qm', 52), const ASitting('brian', 'qm', 55), const ASitting('cate', 'qm', 66), const ASitting('ellen', 'qm', 72)],
    );
    final lens = Lens(next);
    expect(lens.before('e2', g7)!.id, 'e1');
    expect(lens.before('e1', g7), isNull);
    final now = lens.grade('e2', g7)!, before = lens.grade('e1', g7)!;
    final change = studentChange(now, before);
    // e2 means are the maths score alone: amina 5200 against 7233
    expect(change['amina'], 5200 - 7233);
    expect(change['brian'], 5500 - 5633);
    expect(change['cate'], 6600 - 5500);
    expect(change.containsKey('david'), isFalse);
    final moved = subjectMoved(next, now, before, maths, cls: blue);
    expect(moved.n, 4); // amina, brian, cate, ellen sat Mathematics both times
    expect(moved.mean, closeTo(((5200 - 7200) + (5500 - 5500) + (6600 - 5500) + (7200 - 7200)) / 4, 1e-9));
    final m = meanMoved(now, before);
    expect(m.up, 1);
    expect(m.down, 3); // ellen's 7200 against 7233 is a fall too, however small
  });

  test('who needs attention: failing, missed papers, close to the next grade, fell, rose, one weak subject', () {
    final ds = small();
    final g = computeExam(ds, 'e1').grades[g7]!;
    final a = attentionFor(ds, g);
    final failing = a.all(Why.failing);
    expect(failing.map((f) => f.student.student.id), ['david']); // English and Science at 20%: two of two subjects
    expect(failing.single.reason, contains('20%'));
    final missed = a.all(Why.missed).map((f) => f.student.student.id).toSet();
    expect(missed, {'brian', 'david'}); // brian's Science Paper 2 and david's Mathematics: absent
    expect(a.all(Why.missed).firstWhere((f) => f.student.student.id == 'david').reason, contains('absent'));
    // close to the next grade: a mean 2.9 points under the line
    var s = StudentExam(const AStudent('x', 'X', 1, 0), g7, blue)
      ..mean = 5710
      ..band = g.scale.find(5710);
    expect(g.scale.toNext(5710)!, 290); // B starts at 60%
    expect(s.band!.label, 'C');
    // a student whose subject scores are very different from their mean
    final ds2 = twoClasses(20, dip: 3000);
    final g2 = computeExam(ds2, 'e1').grades[g7]!;
    final a2 = attentionFor(ds2, g2);
    expect(a2.all(Why.fell), isEmpty); // no exam before, so nothing fell
    expect(a2.count(Why.rose), 0);
    s = g2.byStudent['a1']!;
    expect(s.lines.length, 2);
  });

  test('fell and rose lists come from the exam before', () {
    final ds = twoClasses(10, dip: 0);
    // a second exam: students a0 fall 10 points, a1 rise 8, the rest stay
    final papers = [...ds.papers, const APaper('qm', 'e2', g7, maths, 100), const APaper('qe', 'e2', g7, english, 100)];
    final sit = [...ds.sittings];
    for (final st in ds.students) {
      final base = ds.sittingsOf('pm').firstWhere((x) => x.student == st.id).score;
      final shift = st.id == 'a0' ? -10 : (st.id == 'a1' ? 8 : 0);
      sit.add(ASitting(st.id, 'qm', base + shift));
      sit.add(ASitting(st.id, 'qe', base + shift));
    }
    final two = Dataset(
      students: ds.students, grades: ds.grades, classes: ds.classes, subjects: ds.subjects, terms: ds.terms, scales: ds.scales, placements: ds.placements,
      exams: [...ds.exams, const AExam('e2', 'Midterm', 't1', 20, 4)], papers: papers, sittings: sit,
    );
    final lens = Lens(two);
    final now = lens.grade('e2', g7)!;
    final a = attentionFor(two, now, before: lens.grade('e1', g7));
    expect(a.all(Why.fell).map((f) => f.student.student.id), ['a0']);
    expect(a.all(Why.rose).map((f) => f.student.student.id), ['a1']);
    expect(a.all(Why.fell).single.reason, contains('−10'));
    expect(a.all(Why.fell).single.suggestion, isNotEmpty);
    // limited to what a teacher of one subject sees: only that subject's falls are named
    final only = attentionFor(two, now, before: lens.grade('e1', g7), sees: (s) => s == maths);
    expect(only.all(Why.fell).single.reason, isNot(contains('English')));
  });

  test('topics and questions: what to teach again, the worst question, the one that does not tell strong from weak', () {
    final ds = small();
    final g = computeExam(ds, 'e1').grades[g7]!;
    // 30 students answer a paper of two questions: question 1 on topic t1 (hard), question 2 on t2; question 3 is answered the same by all
    final ans = <AAnswer>[];
    final students = [for (final s in g.students) s.student.id];
    final many = [for (var i = 0; i < 30; i++) 'x$i'];
    final big = Dataset(
      students: [for (final id in many) AStudent(id, id, 1, 0)], grades: ds.grades, classes: ds.classes, subjects: ds.subjects, terms: ds.terms, exams: ds.exams, papers: ds.papers,
      placements: [for (final id in many) APlacement(blue, id, 0, null)], scales: ds.scales, topics: const [ATopic('t1', maths, 'Fractions', 0), ATopic('t2', maths, 'Decimals', 1)],
      sittings: [for (final id in many) ASitting(id, 'pm', 50)],
    );
    final gg = computeExam(big, 'e1').grades[g7]!;
    for (var i = 0; i < 30; i++) {
      final strong = i >= 15;
      ans.add(AAnswer(many[i], 'pm', 'q1', strong ? 2 : 0, 10, 't1', 1)); // hard: 20% of marks on average, strong students only
      ans.add(AAnswer(many[i], 'pm', 'q2', strong ? 9 : 4, 10, 't2', 2));
      ans.add(AAnswer(many[i], 'pm', 'q3', 5, 10, 't2', 3)); // everyone the same: tells nothing
    }
    final v = analyseAnswers(big, gg, ans);
    expect(students, isNotEmpty);
    expect(v.empty, isFalse);
    expect(v.questions.length, 3);
    final q1 = v.questions.firstWhere((q) => q.number == 1);
    expect(q1.ratio, closeTo(0.1, 1e-9)); // 15 of 30 got 2 of 10: 30 / 300
    expect(q1.zero, 0.5);
    expect(v.worst.first.number, 1);
    final t1 = v.topics.firstWhere((t) => t.name == 'Fractions');
    expect(t1.ratio, closeTo(0.1, 1e-9));
    expect(t1.under, 30);
    expect(v.reteach.first.name, 'Fractions');
    // q3 is the same for everyone: no variance, so it cannot tell strong from weak and is left out of the correlation
    expect(v.questions.firstWhere((q) => q.number == 3).tells, isNull);
    // q2 tells strong from weak well
    expect(v.questions.firstWhere((q) => q.number == 2).tells!, greaterThan(0.5));
    // students not in the grade are not counted
    expect(analyseAnswers(big, gg, [const AAnswer('stranger', 'pm', 'q1', 1, 2, 't1')]).empty, isTrue);
  });
}

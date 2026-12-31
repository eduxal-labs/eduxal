// Exams, classes, terms and years side by side, the same students only or all; the mark list as a table; points of a family's view.
import 'package:eduxal_school/analytics/compare.dart';
import 'package:eduxal_school/analytics/dataset.dart';
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/export.dart';
import 'package:eduxal_school/analytics/series.dart';
import 'package:eduxal_school/analytics/student.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hand_test.dart' show scale, g7, blue, maths;

/// Two exams in one term and one in the term before; zed sat only the second.
Dataset three() {
  final ids = ['a', 'b', 'c', 'zed'];
  ASitting s(String who, String p, int v) => ASitting(who, p, v);
  return Dataset(
    students: [for (final i in ids) AStudent(i, i.toUpperCase(), ids.indexOf(i), 0)],
    grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
    classes: const [AClass(blue, '7Blue', g7, 2026), AClass('red', '7Red', g7, 2026)],
    subjects: const [ASubject(maths, 'Mathematics', g7, 0)],
    terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 50), ATerm('t2', 'Term 2', 2026, 2, 60, 100)],
    exams: const [AExam('e1', 'Opener', 't1', 10, 4), AExam('e2', 'Midterm', 't2', 70, 4), AExam('e3', 'End', 't2', 90, 4)],
    papers: const [APaper('p1', 'e1', g7, maths, 100), APaper('p2', 'e2', g7, maths, 100), APaper('p3', 'e3', g7, maths, 100)],
    placements: [for (final i in ['a', 'b', 'zed']) APlacement(blue, i, 0, null), const APlacement('red', 'c', 0, null)],
    scales: {'cbc': scale()},
    sittings: [
      s('a', 'p1', 40), s('b', 'p1', 60), s('c', 'p1', 80),
      s('a', 'p2', 50), s('b', 'p2', 62), s('c', 'p2', 78), s('zed', 'p2', 20),
      s('a', 'p3', 60), s('b', 'p3', 64), s('c', 'p3', 76), s('zed', 'p3', 30),
    ],
  );
}

void main() {
  test('exams side by side: all students, then the same students only', () {
    final lens = Lens(three());
    final all = compareExams(lens, g7, ['e1', 'e2']);
    expect(all.rows.map((r) => r.label), ['Opener', 'Midterm']);
    expect(all.rows[0].n, 3);
    expect(all.rows[1].n, 4);
    expect(all.rows[0].stat.mean, 6000);
    expect(all.rows[1].stat.mean, (5000 + 6200 + 7800 + 2000) / 4);
    final same = compareExams(lens, g7, ['e1', 'e2'], sameOnly: true);
    expect(same.same, 3);
    expect(same.rows[1].n, 3);
    expect(same.rows[1].stat.mean, (5000 + 6200 + 7800) / 3); // zed is left out
    expect(compareExams(lens, g7, ['e1', 'e2'], cls: blue).rows[0].n, 2);
  });

  test('classes side by side', () {
    final r = compareClasses(Lens(three()), 'e3', g7, [blue, 'red']);
    expect(r.rows.map((x) => x.label), ['7Blue', '7Red']);
    expect(r.rows[0].stat.mean, (6000 + 6400 + 3000) / 3);
    expect(r.rows[1].stat.mean, 7600);
  });

  test('terms: a term is the mean of the exams in it, subject by subject', () {
    final lens = Lens(three());
    final r = compareTerms(lens, g7, ['t2', 't1']);
    expect(r.rows.map((x) => x.label), ['Term 1', 'Term 2']);
    // a in term 2: mean of 50 and 60 = 55
    expect(termMeans(lens, 't2', g7)['a'], 5500);
    expect(termMeans(lens, 't2', g7)['zed'], 2500);
    expect(r.rows[1].n, 4);
    final same = compareTerms(lens, g7, ['t1', 't2'], sameOnly: true);
    expect(same.same, 3);
  });

  test('years: different students, and it says so', () {
    final r = compareYears(Lens(three()), 'Grade 7', ['e1', 'e2']);
    expect(r.rows.length, 2);
    expect(r.note, contains('Different students'));
  });

  test('the mark list as a table: positions, subjects, absent and missing words, change', () {
    final ds = three();
    final lens = Lens(ds);
    final g = lens.grade('e3', g7)!, before = lens.grade('e2', g7);
    final t = markTable(ds, g, g.classes[blue]!, [maths], before: before);
    expect(t.heads, ['Position', 'Student', 'Admission number', 'Mathematics %', 'Total', 'Mean %', 'Grade', 'Points', 'Change']);
    expect(t.rows.length, 3);
    expect(t.rows.first[1], 'B'); // 64 beats 60 and 30
    expect(t.rows.first[0], '1');
    expect(t.rows.first.last, '+2.0');
    expect(t.rows.last[1], 'ZED');
    // a teacher's table has the subject only: no position, total, mean or grade
    final part = markTable(ds, g, g.classes[blue]!, [maths], whole: false);
    expect(part.heads, ['Student', 'Admission number', 'Mathematics %']);
  });

  test('a family\'s history is only the published report cards', () {
    final ds = Dataset(
      students: const [AStudent('k', 'Kid', 1, 1)], grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')], classes: const [AClass(blue, '7Blue', g7, 2026)],
      subjects: const [ASubject(maths, 'Mathematics', g7, 0)], terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 50)],
      exams: const [AExam('e1', 'Opener', 't1', 10, 4), AExam('e2', 'Midterm', 't1', 20, 3)], scales: {'cbc': scale()},
      reports: const [
        AReport('r1', 'k', 'e1', blue, 6000, 'B', 3, 30, true, {maths: (6000, 'B')}),
        AReport('r2', 'k', 'e2', blue, 7000, 'B', 1, 30, false, {maths: (7000, 'B')}),
      ],
    );
    final h = familyHistory(ds, 'k');
    expect(h.length, 1);
    expect(h.single.mean, 6000);
    expect(h.single.classMean, isNull);
    expect(h.single.classSubjects, isEmpty);
    // a curriculum that does not rank shows no position
    final flat = Dataset(
      students: ds.students, grades: ds.grades, classes: ds.classes, subjects: ds.subjects, terms: ds.terms, exams: ds.exams, reports: ds.reports,
      scales: {'cbc': scale(ranks: false)},
    );
    expect(familyHistory(flat, 'k').single.rank, isNull);
  });
}

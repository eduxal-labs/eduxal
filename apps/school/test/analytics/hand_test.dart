// The sums checked by hand: one small exam worked out on paper, and the rules the report cards follow.
import 'package:eduxal_school/analytics/dataset.dart';
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/model.dart';
import 'package:flutter_test/flutter_test.dart';

const g7 = 'g7';
const blue = 'blue';
const maths = 'maths', english = 'english', science = 'science';

Scale scale({bool ranks = true, int unit = 100}) => Scale([
  Band('A', 'A', 80 * unit, 100 * unit, 4, 0),
  Band('B', 'B', 60 * unit, 80 * unit - 1, 3, 1),
  Band('C', 'C', 40 * unit, 60 * unit - 1, 2, 2),
  Band('D', 'D', 0, 40 * unit - 1, 1, 3),
], ranks: ranks);

/// Five students of 7 Blue, three subjects: Mathematics (one paper of 100), English (two papers, weights 40 and 60),
/// Science (two papers of 50, no weights, so the marks are added).
Dataset small({bool ranks = true}) {
  final names = ['Amina', 'Brian', 'Cate', 'David', 'Ellen'];
  final papers = [
    const APaper('pm', 'e1', g7, maths, 100),
    const APaper('pe1', 'e1', g7, english, 60, format: 'f1', formatName: 'Paper 1', weight: 40),
    const APaper('pe2', 'e1', g7, english, 40, format: 'f2', formatName: 'Paper 2', weight: 60),
    const APaper('ps1', 'e1', g7, science, 50, format: 'f3', formatName: 'Paper 1'),
    const APaper('ps2', 'e1', g7, science, 50, format: 'f4', formatName: 'Paper 2'),
  ];
  ASitting s(String who, String paper, int score) => ASitting(who, paper, score);
  return Dataset(
    students: [for (var i = 0; i < 5; i++) AStudent(names[i].toLowerCase(), names[i], 100 + i, i % 2)],
    grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
    classes: const [AClass(blue, '7 Blue', g7, 2026)],
    subjects: const [ASubject(maths, 'Mathematics', g7, 0), ASubject(english, 'English', g7, 1), ASubject(science, 'Science', g7, 2)],
    terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100)],
    exams: const [AExam('e1', 'Opener', 't1', 10, 4)],
    papers: papers,
    placements: [for (final n in names) APlacement(blue, n.toLowerCase(), 0, null)],
    scales: {'cbc': scale(ranks: ranks)},
    absences: {'brian|ps2', 'david|pm'},
    sittings: [
      s('amina', 'pm', 72), s('amina', 'pe1', 45), s('amina', 'pe2', 30), s('amina', 'ps1', 30), s('amina', 'ps2', 40),
      s('brian', 'pm', 55), s('brian', 'pe1', 30), s('brian', 'pe2', 36), s('brian', 'ps1', 20),
      s('cate', 'pm', 55), s('cate', 'pe1', 36), s('cate', 'pe2', 24), s('cate', 'ps1', 25), s('cate', 'ps2', 25),
      s('david', 'pe1', 12), s('david', 'pe2', 8), s('david', 'ps1', 10), s('david', 'ps2', 10),
      s('ellen', 'pm', 72), s('ellen', 'pe1', 45), s('ellen', 'pe2', 30), s('ellen', 'ps1', 30), s('ellen', 'ps2', 40),
    ],
  );
}

void main() {
  test('percent of a paper rounds half up, like the school', () {
    expect(paperPercent(1, 3), 3333);
    expect(paperPercent(2, 3), 6667);
    expect(paperPercent(45, 60), 7500);
    expect(paperPercent(1, 8), 1250);
    expect(paperPercent(1, 16), 625);
    expect(paperPercent(5, 0), 0);
  });

  test('a subject is the weighted mean of its papers when all have weights, else the marks added up', () {
    final r = computeExam(small(), 'e1').grades[g7]!;
    final brian = r.byStudent['brian']!;
    // English: (5000 x 40 + 9000 x 60) / 100 = 7400
    expect(brian.lines[english]!.score, 7400);
    // Science: only Paper 1 marked, 20 of 50 = 4000 (the absent paper is not a 0)
    expect(brian.lines[science]!.score, 4000);
    expect(brian.lines[science]!.partial, isTrue);
    expect(r.byStudent['amina']!.lines[science]!.score, 7000);
  });

  test('a student\'s mean, grade, points and total', () {
    final g = computeExam(small(), 'e1').grades[g7]!;
    final amina = g.byStudent['amina']!;
    expect(amina.mean, 7233); // (7200 + 7500 + 7000) / 3 = 7233.3
    expect(amina.band!.label, 'B');
    expect(amina.points, 9);
    expect(amina.total, 21700);
    final brian = g.byStudent['brian']!;
    expect(brian.mean, 5633); // (5500 + 7400 + 4000) / 3
    expect(brian.band!.label, 'C');
    expect(g.byStudent['cate']!.mean, 5500);
    expect(g.byStudent['david']!.mean, 2000); // Mathematics absent: not counted as 0, so the mean is of the other two
    expect(g.byStudent['david']!.band!.label, 'D');
  });

  test('positions: equal means share one and the next is skipped', () {
    final g = computeExam(small(), 'e1').grades[g7]!;
    expect(g.byStudent['amina']!.rank, 1);
    expect(g.byStudent['ellen']!.rank, 1);
    expect(g.byStudent['brian']!.rank, 3);
    expect(g.byStudent['cate']!.rank, 4);
    expect(g.byStudent['david']!.rank, 5);
    expect(g.byStudent['amina']!.cohort, 5);
  });

  test('a curriculum that does not rank gives no positions at all', () {
    final g = computeExam(small(ranks: false), 'e1').grades[g7]!;
    expect(g.students.every((s) => s.rank == null && s.gradeRank == null), isTrue);
    expect(g.students.every((s) => s.mean != null), isTrue);
  });

  test('absent and missing are told apart and counted', () {
    final g = computeExam(small(), 'e1').grades[g7]!;
    final brian = g.byStudent['brian']!;
    expect(brian.absent, 1);
    expect(brian.missing, 0);
    final david = g.byStudent['david']!;
    expect(david.absent, 1);
    expect(g.absentPapers, 2);
    expect(g.missingMarks, 0);
    expect(g.classes[blue]!.subjects[maths]!.absent, 1);
    expect(g.classes[blue]!.subjects[maths]!.stat.n, 4);
  });

  test('a mark that has not been entered is missing, and is not 0', () {
    final ds = small();
    final fewer = Dataset(
      students: ds.students, grades: ds.grades, classes: ds.classes, subjects: ds.subjects, terms: ds.terms, exams: ds.exams, papers: ds.papers,
      placements: ds.placements, scales: ds.scales, absences: ds.absences,
      sittings: [for (final s in ds.sittings) if (!(s.student == 'cate' && s.paper == 'pm')) s],
    );
    final g = computeExam(fewer, 'e1').grades[g7]!;
    final cate = g.byStudent['cate']!;
    expect(cate.missing, 1);
    expect(cate.lines.containsKey(maths), isFalse);
    expect(cate.mean, 5500); // (6000 + 5000) / 2
    expect(g.missingMarks, 1);
    expect(g.classes[blue]!.subjects[maths]!.missing, 1);
    // a mark waiting to be marked (status 0) is not a mark either
    final waiting = Dataset(
      students: ds.students, grades: ds.grades, classes: ds.classes, subjects: ds.subjects, terms: ds.terms, exams: ds.exams, papers: ds.papers,
      placements: ds.placements, scales: ds.scales, absences: ds.absences,
      sittings: [for (final s in ds.sittings) s.paper == 'pm' && s.student == 'amina' ? const ASitting('amina', 'pm', 0, status: 0) : s],
    );
    expect(computeExam(waiting, 'e1').grades[g7]!.byStudent['amina']!.missing, 1);
  });

  test('statistics of the class and its grades', () {
    final g = computeExam(small(), 'e1').grades[g7]!;
    // means 7233, 5633, 5500, 2000, 7233
    expect(g.stat.n, 5);
    expect(g.stat.mean, closeTo((7233 + 5633 + 5500 + 2000 + 7233) / 5, 1e-9));
    expect(g.stat.median, 5633);
    expect(g.stat.min, 2000);
    expect(g.stat.max, 7233);
    expect(g.bands['B'], 2);
    expect(g.bands['C'], 2);
    expect(g.bands['D'], 1);
    final maths = g.subjects['maths']!;
    expect(maths.outOf, 100);
    expect(maths.meanMarks, closeTo((72 + 55 + 55 + 72) / 4, 1e-9));
    expect(g.subjects['english']!.byPaper.length, 2);
    expect(g.subjects['english']!.byPaper['pe1']!.mean, closeTo((7500 + 5000 + 6000 + 2000 + 7500) / 5, 1e-9));
  });

  test('girls and boys', () {
    final g = computeExam(small(), 'e1').grades[g7]!;
    // gender: amina 0 (i%2), brian 1, cate 0, david 1, ellen 0 (1 = girl)
    expect(g.girls.n, 2);
    expect(g.boys.n, 3);
  });

  test('quantiles and spread', () {
    final s = Stat.of([1000, 2000, 3000, 4000]);
    expect(s.median, 2500);
    expect(s.q1, 1750);
    expect(s.q3, 3250);
    expect(s.sd, closeTo(1290.994, 1e-3));
    expect(Stat.of([]).isEmpty, isTrue);
    expect(Stat.of([5000]).sd, 0);
  });

  test('bands: written in whole percents or in hundredths, and with a scale of their own for a subject', () {
    final hundredths = scale();
    expect(hundredths.find(7999)!.label, 'B');
    expect(hundredths.find(8000)!.label, 'A');
    final whole = Scale([const Band('A', 'A', 80, 100, 4, 0), const Band('B', 'B', 60, 79, 3, 1), const Band('C', 'C', 0, 59, 2, 2)]);
    expect(whole.find(7960)!.label, 'A'); // 79.6% is 80 when rounded: no gap between 79 and 80
    expect(whole.find(5000)!.label, 'C');
    final own = Scale([...hundredths.bands, const Band('X', 'Pass', 5000, 10000, 1, 0, 'art'), const Band('Y', 'Fail', 0, 4999, 0, 1, 'art')]);
    expect(own.find(7000, 'art')!.label, 'Pass');
    expect(own.find(7000)!.label, 'B');
    expect(hundredths.toNext(7900), 100);
    expect(hundredths.toNext(9000), isNull);
  });

  test('a student who moved class is counted in the class they are in now', () {
    final ds = small();
    final moved = Dataset(
      students: ds.students, grades: ds.grades, subjects: ds.subjects, terms: ds.terms, exams: ds.exams, papers: ds.papers, scales: ds.scales,
      absences: ds.absences, sittings: ds.sittings,
      classes: const [AClass(blue, '7 Blue', g7, 2026), AClass('red', '7 Red', g7, 2026)],
      placements: [
        for (final n in ['amina', 'brian', 'cate', 'david']) APlacement(blue, n, 0, null),
        const APlacement(blue, 'ellen', 0, 50),
        const APlacement('red', 'ellen', 50, null),
      ],
    );
    final g = computeExam(moved, 'e1').grades[g7]!;
    expect(g.byStudent['ellen']!.cls, 'red');
    expect(g.classes['red']!.students.length, 1);
    expect(g.classes[blue]!.students.length, 4);
    expect(g.byStudent['ellen']!.rank, 1); // alone in the class
    expect(g.byStudent['ellen']!.gradeRank, 1);
    expect(g.byStudent['amina']!.rank, 1);
    expect(g.byStudent['brian']!.rank, 2);
    expect(g.classes['red']!.place, isNotNull);
  });
}

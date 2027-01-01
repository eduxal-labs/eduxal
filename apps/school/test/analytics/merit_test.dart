// The merit list checked by hand (the five students of hand_test.dart), its rules for ties, absent and missing marks, totals out of different
// maximums, curriculums that do not rank, what a subject teacher gets, and a school of 600 students and 14 subjects.
import 'package:eduxal_school/analytics/cohort.dart';
import 'package:eduxal_school/analytics/dataset.dart';
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/merit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hand_test.dart' show small, g7, blue, maths, english, science, scale;

void main() {
  MeritList list({bool ranks = true, Set<String>? subjects, bool whole = true}) {
    final ds = small(ranks: ranks);
    return meritList(ds, computeExam(ds, 'e1').grades[g7]!, subjects: subjects, whole: whole);
  }

  test('columns: one for each subject, Mathematics in marks, the others as percents, with short codes', () {
    final l = list();
    expect([for (final c in l.cols) c.id], [maths, english, science]);
    expect(l.cols[0].outOf, 100);
    expect(l.cols[1].percent, isTrue); // two papers
    expect(l.cols[2].percent, isTrue);
    expect([for (final c in l.cols) c.code], ['MAT', 'ENG', 'SCI']);
  });

  test('cells: a mark, AB for absent, a dash for a missing mark, never 0', () {
    final l = list();
    final david = l.rows.firstWhere((r) => r.student.name == 'David');
    expect(david.cells[maths]!.state, CellState.absent);
    expect(david.cells[english]!.value, 2000);
    final brian = l.rows.firstWhere((r) => r.student.name == 'Brian');
    expect(brian.cells[science]!.partial, isTrue);
    expect(brian.cells[science]!.value, 4000);
  });

  test('totals add the subjects and are out of the most they could give', () {
    final l = list();
    final amina = l.rows.firstWhere((r) => r.student.name == 'Amina');
    expect(amina.total, 21700);
    expect(amina.possible, 30000);
    expect(meritNumber(amina.total), '217');
    final david = l.rows.firstWhere((r) => r.student.name == 'David');
    expect(david.total, 4000);
    expect(david.possible, 20000);
    expect(l.comparable, isFalse); // David has two subjects
    expect(l.totalNote, contains('different subjects'));
  });

  test('when totals cannot be compared the mean decides, and equal means share a position and the next skips', () {
    final v = list().view(const MeritOrder.total());
    expect([for (final l in v.lines) l.row.student.name], ['Amina', 'Ellen', 'Brian', 'Cate', 'David']);
    expect([for (final l in v.lines) l.position], [1, 1, 3, 4, 5]);
    expect(v.said, contains('mean'));
  });

  test('by a subject: ordered and ranked by that subject only, and it says so; the absent student has no position', () {
    final v = list().view(const MeritOrder.of(maths));
    expect([for (final l in v.lines) l.row.student.name], ['Amina', 'Ellen', 'Brian', 'Cate', 'David']);
    expect([for (final l in v.lines) l.position], [1, 1, 3, 3, null]);
    expect(v.said, contains('Mathematics'));
  });

  test('search, absent and a grade narrow the list but never change a position', () {
    final l = list();
    expect(l.view(const MeritOrder.total(), query: 'cat').lines.single.position, 4);
    expect(l.view(const MeritOrder.total(), absentOnly: true).lines.map((x) => x.row.student.name), ['David']);
    expect(l.view(const MeritOrder.total(), query: '102').lines.single.row.student.name, 'Cate'); // admission number
    final v = l.view(const MeritOrder.total(), band: 'B');
    expect(v.filtered, isTrue);
    expect(v.lines.map((x) => x.row.student.name), ['Amina', 'Ellen']);
    expect(l.view(const MeritOrder.total(), band: 'C').lines.map((x) => x.position), [3, 4]);
  });

  test('a curriculum that does not rank has no positions: by name, or by grade groups', () {
    final l = list(ranks: false);
    expect(l.start, const MeritOrder.name());
    expect(l.orders.any((o) => o.$1 == const MeritOrder.total()), isFalse);
    final byName = l.view(const MeritOrder.name());
    expect(byName.lines.every((x) => x.position == null), isTrue);
    expect(byName.lines.first.row.student.name, 'Amina');
    final byGrade = l.view(const MeritOrder.grade());
    expect(byGrade.lines.first.row.grade, 'B');
    expect(byGrade.lines.every((x) => x.position == null), isTrue);
  });

  test('a subject teacher gets only their subject: no total, no grade, no position unless ordered by it', () {
    final l = list(subjects: {maths}, whole: false);
    expect(l.cols.map((c) => c.id), [maths]);
    expect(l.rows.every((r) => r.total == null && r.possible == null), isTrue);
    expect(l.totalNote, isNull);
    expect(l.orders.any((o) => o.$1.by == MeritBy.total), isFalse);
    expect(l.view(const MeritOrder.name()).lines.every((x) => x.position == null), isTrue);
    final lines = l.view(const MeritOrder.of(maths)).lines;
    expect(lines.first.position, 1);
    expect(lines.first.row.cells.keys, [maths]);
  });

  test('the same maximum for everybody: the total decides, in marks', () {
    final ds = Dataset(
      students: const [AStudent('a', 'Ann', 1, 1), AStudent('b', 'Bob', 2, 0), AStudent('c', 'Cy', 3, 0)],
      grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
      classes: const [AClass(blue, '7 Blue', g7, 2026)],
      subjects: const [ASubject(maths, 'Mathematics', g7, 0), ASubject(english, 'English', g7, 1)],
      terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100)],
      exams: const [AExam('e1', 'Opener', 't1', 10, 4)],
      papers: const [APaper('pm', 'e1', g7, maths, 50), APaper('pe', 'e1', g7, english, 100)],
      placements: [for (final n in ['a', 'b', 'c']) APlacement(blue, n, 0, null)],
      scales: {'cbc': scale()},
      sittings: const [
        ASitting('a', 'pm', 20), ASitting('a', 'pe', 60), // 80 of 150
        ASitting('b', 'pm', 45), ASitting('b', 'pe', 40), // 85 of 150, a lower mean than Ann's? 90% and 40%: 65 ; Ann 40% and 60%: 50
        ASitting('c', 'pm', 20), ASitting('c', 'pe', 60),
      ],
    );
    final l = meritList(ds, computeExam(ds, 'e1').grades[g7]!);
    expect(l.comparable, isTrue);
    expect(l.possible, 15000);
    final v = l.view(const MeritOrder.total());
    expect([for (final x in v.lines) x.row.student.name], ['Bob', 'Ann', 'Cy']);
    expect([for (final x in v.lines) x.position], [1, 2, 2]);
    expect(v.said, contains('total'));
    expect(l.totalNote, contains('out of 150'));
    expect(meritTable(l, v).rows.first.sublist(0, 3), ['1', 'Bob', '2']);
    expect(bestOf(l)!.student.name, 'Bob');
  });

  test('codes are short and never the same', () {
    final c = subjectCodes([('1', 'Mathematics'), ('2', 'Religious Education'), ('3', 'Pre-Technical Studies'), ('4', 'Mathematics 2'), ('5', 'Music'), ('6', 'Mus')]);
    expect(c['1'], 'MAT');
    expect(c['3'], 'PTS');
    expect(c.values.toSet().length, 6);
    expect(c.values.every((s) => s.length <= 5), isTrue);
  });

  test('600 students and 14 subjects: made and ordered quickly', () {
    final subs = [for (var i = 0; i < 14; i++) ASubject('s$i', 'Subject number $i', g7, i)];
    final studs = [for (var i = 0; i < 600; i++) AStudent('st$i', 'Student ${i.toString().padLeft(3, '0')}', 1000 + i, i % 2)];
    final sits = <ASitting>[];
    for (var i = 0; i < 600; i++) {
      for (var j = 0; j < 14; j++) {
        if ((i + j) % 37 != 0) sits.add(ASitting('st$i', 'p$j', (i * 7 + j * 13) % 101));
      }
    }
    final ds = Dataset(
      students: studs,
      grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
      classes: const [AClass(blue, '7 Blue', g7, 2026)],
      subjects: subs,
      terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100)],
      exams: const [AExam('e1', 'Opener', 't1', 10, 4)],
      papers: [for (var j = 0; j < 14; j++) APaper('p$j', 'e1', g7, 's$j', 100)],
      placements: [for (final s in studs) APlacement(blue, s.id, 0, null)],
      scales: {'cbc': scale()},
      sittings: sits,
    );
    final t = Stopwatch()..start();
    final g = computeExam(ds, 'e1').grades[g7]!;
    final l = meritList(ds, g);
    final v = l.view(const MeritOrder.total());
    final v2 = l.view(MeritOrder.of('s3'), query: '1');
    t.stop();
    expect(v.lines.length, 600);
    expect(l.cols.length, 14);
    expect(v2.lines, isNotEmpty);
    expect(t.elapsedMilliseconds, lessThan(3000));
    expect(progressOf(ds, g).expected, greaterThan(progressOf(ds, g).entered));
  });

  test('an exam with no marks at all has a list with no totals', () {
    final ds = small();
    final l = meritList(ds, computeExam(ds, 'e1').grades[g7]!, cls: 'nobody');
    expect(l.rows, isEmpty);
    expect(l.hasMarks, isFalse);
    expect(l.view(l.start).lines, isEmpty);
  });
}

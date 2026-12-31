// The sums against what the school's own report cards say: for a made-up school with absent students, missing marks, two-paper subjects,
// optional subjects and ties, every mean, grade, position and subject line must be the one on the card.
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/exam_school.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (label, spec) in [
    ('two classes, missing and absent', const Spec(classes: 2, perClass: 28, subjects: 6, exams: 3, missing: 0.03, absent: 0.03, optional: 1)),
    ('a curriculum that does not rank', const Spec(classes: 2, perClass: 12, subjects: 4, exams: 2, ranks: false)),
    ('three grades', const Spec(grades: 3, classes: 3, perClass: 15, subjects: 5, exams: 3, missing: 0.01, optional: 2)),
  ]) {
    test('report cards: $label', () async {
      final s = await examSchool(spec, id: 'cc');
      final ds = loadDataset(s.ctx.db);
      expect(ds.exams.length, spec.exams);
      var checked = 0, lines = 0;
      for (final e in ds.examsInOrder) {
        final result = computeExam(ds, e.id);
        final cards = ds.reportsOfExam(e.id);
        expect(cards, isNotEmpty);
        for (final r in cards) {
          StudentExam? mine;
          for (final g in result.grades.values) {
            mine ??= g.byStudent[r.student];
          }
          expect(mine, isNotNull, reason: 'a card for ${r.student} but no student in the analysis');
          expect(mine!.mean, r.mean, reason: 'mean of ${mine.student.name}');
          expect(mine.cls, r.stream, reason: 'class of ${mine.student.name}');
          expect(mine.rank, r.rank, reason: 'position of ${mine.student.name}');
          expect(mine.rank == null ? null : mine.cohort, r.cohort, reason: 'cohort');
          final scale = ds.scaleOf(mine.grade);
          expect(mine.band?.id, r.band, reason: 'grade of the mean');
          expect(mine.lines.length, r.lines.length);
          for (final l in r.lines.entries) {
            final mineLine = mine.lines[l.key];
            expect(mineLine, isNotNull);
            expect(mineLine!.score, l.value.$1, reason: 'a subject line of ${mine.student.name}');
            expect(scale.byId(l.value.$2)?.id, mineLine.band?.id);
            lines++;
          }
          checked++;
        }
        // nobody with marks is missing a card
        final withMarks = result.grades.values.fold<int>(0, (a, g) => a + g.students.where((x) => x.hasMarks).length);
        expect(withMarks, cards.length);
      }
      expect(checked, greaterThan(20));
      expect(lines, greaterThan(100));
      if (!spec.ranks) {
        for (final e in ds.exams) {
          expect(ds.reportsOfExam(e.id).every((r) => r.rank == null), isTrue);
        }
      }
      s.ctx.db.close();
    });
  }

  test('missing marks are counted and never turned into a zero', () async {
    final s = await examSchool(const Spec(classes: 1, perClass: 30, subjects: 4, exams: 2, missing: 0.1, absent: 0.05), id: 'dd');
    final ds = loadDataset(s.ctx.db);
    final g = computeExam(ds, ds.examsInOrder.last.id).grades.values.first;
    expect(g.missingMarks, greaterThan(0));
    expect(g.absentPapers, greaterThan(0));
    // every paper is either marked, absent or missing
    final papersPerStudent = ds.papersOf(ds.examsInOrder.last.id).where((p) => p.grade == g.grade.id).length;
    for (final st in g.students) {
      expect(st.lines.values.fold<int>(0, (a, l) => a + l.papers.length) + st.misses.length, papersPerStudent, reason: st.student.name);
      for (final l in st.lines.values) {
        expect(l.score, greaterThan(0));
      }
    }
    expect(hexOf(bytesOf('0a0a')), '0a0a');
    s.ctx.db.close();
  });
}

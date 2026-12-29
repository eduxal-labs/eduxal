import 'package:flutter_test/flutter_test.dart';
import 'package:eduxal_school/content/fit.dart';
import 'package:eduxal_school/content/paper_pdf.dart';

void main() {
  int total(List<int> xs) => xs.fold(0, (t, x) => t + x);

  test('the questions add up to exactly the marks asked for', () {
    final bank = [3, 4, 2, 5, 1, 4, 6, 3, 2, 7, 4, 3, 5, 2, 8, 3, 4, 6, 1, 5, 4, 3, 7, 2, 10, 6, 5, 4];
    for (final marks in [10, 15, 20, 25, 30, 40, 50, 60, 70, 80, 100]) {
      expect(total(fitMarks(bank, marks, (m) => m)), marks);
    }
  });

  test('the best ranked questions are kept when they allow it', () {
    expect(fitMarks([4, 3, 3, 9, 1], 10, (m) => m), [4, 3, 3]);
    expect(fitMarks([4, 5, 6], 10, (m) => m), [4, 6]);
  });

  test('never more than asked: the nearest total below when none is exact', () {
    expect(fitMarks([4, 4, 4], 10, (m) => m), [4, 4]);
    expect(fitMarks([12], 10, (m) => m), isEmpty);
    expect(fitMarks([3, 2], 20, (m) => m), [3, 2]);
    expect(fitMarks(<int>[], 20, (m) => m), isEmpty);
  });

  test('the time of a paper, said in words, and the one suggested from its marks', () {
    expect([for (final m in [1, 40, 60, 90, 120, 150]) paperTime(m)], ['1 minute', '40 minutes', '1 hour', '1 hour 30 minutes', '2 hours', '2 hours 30 minutes']);
    expect([for (final m in [10, 20, 30, 100]) suggestedMinutes(m)], [15, 30, 45, 150]);
  });

  test('a question whose marks are not known is left out', () {
    expect(fitMarks([0, 5, 0, 5], 10, (m) => m), [5, 5]);
  });
}

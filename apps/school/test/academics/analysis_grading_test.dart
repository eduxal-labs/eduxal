// The school's own grading in the analysis: a grade that has its own overall scale grades its means by it, a subject with its own scale is graded by that one, other grades and
// other subjects keep the curriculum's, and a scale that was put away no longer counts.
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/model.dart';
import 'package:eduxal_school/analytics/school_grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'kit.dart';

String g(int n) => aid(n).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('schoolScales puts the school\'s bands over the curriculum\'s', () {
    final base = Scale([Band('a', 'A', 8000, 10000, 4, 0), Band('b', 'B', 0, 7999, 3, 1), Band('s', 'Top', 5000, 10000, 2, 0, 'maths')], ranks: true);
    final out = schoolScales(
      [
        ['g1', null, 'o1', 'Pass', 5000, 10000, 1, 0],
        ['g1', null, 'o2', 'Fail', 0, 4999, 0, 1],
        ['g1', 'maths', 'm1', 'Fine', 6000, 10000, 3, 0],
        ['g1', 'maths', 'm2', 'Poor', 0, 5999, 1, 1],
      ],
      {'c': base},
      {'g1': 'c', 'g2': 'c'},
    );
    expect(out.keys, ['g:g1'], reason: 'only a grade with grading of its own gets a scale of its own');
    final s = out['g:g1']!;
    expect(s.ranks, isTrue);
    expect(s.find(5000)?.label, 'Pass', reason: 'the overall scale is the school\'s');
    expect(s.find(4999)?.label, 'Fail');
    expect(s.find(6000, 'maths')?.label, 'Fine', reason: 'the subject\'s own scale, not the curriculum\'s for it');
    expect(s.find(5999, 'maths')?.label, 'Poor');
    expect(s.find(9000, 'english')?.label, 'Pass', reason: 'a subject with none follows the grade\'s overall scale');
  });

  test('a grade with an own scale for a subject only keeps the curriculum\'s overall bands', () {
    final base = Scale([Band('a', 'A', 8000, 10000, 4, 0), Band('b', 'B', 0, 7999, 3, 1)], ranks: false);
    final out = schoolScales([['g1', 'maths', 'm1', 'Fine', 0, 10000, 3, 0]], {'c': base}, {'g1': 'c'});
    final s = out['g:g1']!;
    expect(s.ranks, isFalse);
    expect(s.find(9000)?.label, 'A');
    expect(s.find(9000, 'maths')?.label, 'Fine');
  });

  testWidgets('the dataset of the device grades a grade by its own scale, and leaves the other grade alone', (t) async {
    final s = await memorySchool(test: false);
    gradesSchool(s);
    insertRow(s.db, 'school_bands', {'id': aid(300), 'grade': aid(201), 'label': 'Pass', 'min': 5000, 'max': 10000, 'points': 1, 'position': 0, 'created': 1});
    insertRow(s.db, 'school_bands', {'id': aid(301), 'grade': aid(201), 'label': 'Fail', 'min': 0, 'max': 4999, 'points': 0, 'position': 1, 'created': 1});
    insertRow(s.db, 'school_bands', {'id': aid(302), 'grade': aid(201), 'subject': aid(210), 'label': 'Old', 'min': 0, 'max': 10000, 'points': 1, 'position': 0, 'created': 1, 'retired': 9});
    final ds = loadDataset(s.db);
    expect(ds.scaleOf(g(201)).find(5500)?.label, 'Pass');
    expect(ds.scaleOf(g(201)).find(5500, g(210))?.label, 'Pass', reason: 'a scale that was put away is not used');
    expect(ds.scaleOf(g(202)).find(5500)?.label, 'C', reason: 'the other grade keeps the curriculum\'s');
    expect(ds.scaleOf(g(201)).ranks, isTrue);
  });
}

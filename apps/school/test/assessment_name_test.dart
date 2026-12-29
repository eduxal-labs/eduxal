import 'package:eduxal_school/screens/classes_work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names follow the topic or lesson and end with a Roman number', () {
    expect(workName('Fractions', 0), 'Fractions I');
    expect(workName('Fractions', 1), 'Fractions II');
    expect(workName('Adding fractions', 3), 'Adding fractions IV');
  });

  test('a name already used is not given again', () {
    // I was deleted: one is left, and it is II.
    expect(workName('Fractions', 1, {'Fractions II'}), 'Fractions III');
    expect(workName('Fractions', 1, {'Fractions'}), 'Fractions II');
  });

  test('Roman numbers', () {
    expect([for (final n in [1, 2, 3, 4, 5, 9, 14, 19, 40, 99]) roman(n)], ['I', 'II', 'III', 'IV', 'V', 'IX', 'XIV', 'XIX', 'XL', 'XCIX']);
  });
}

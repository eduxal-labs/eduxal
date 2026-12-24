import 'package:eduxal_school/data/identifiers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a whole-number curriculum number takes digits only, and may be left empty', () {
    const n = CurriculumNumber('0123456789abcdef01234567', 'Assessment number', true);
    expect(n.check(''), isNull);
    expect(n.check('  123 '), isNull);
    expect(n.check('A123'), 'Assessment number is a whole number.');
  });
  test('a text curriculum number takes letters too', () {
    const n = CurriculumNumber('0123456789abcdef01234567', 'Learner number', false);
    expect(n.check('K4Q7-2231'), isNull);
    expect(n.check('x' * 41), 'Learner number is too long.');
  });
}

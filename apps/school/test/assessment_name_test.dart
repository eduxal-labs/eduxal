import 'package:eduxal_school/screens/classes_work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('assessment names follow the topic or lesson and count redos', () {
    expect(assessmentName('Fractions', 0), 'Fractions');
    expect(assessmentName('Fractions', 1), 'Fractions · Redo 1');
    expect(assessmentName('Adding fractions', 2), 'Adding fractions · Redo 2');
  });
}

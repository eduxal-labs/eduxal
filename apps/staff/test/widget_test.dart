import 'package:eduxal_staff/session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slugify', () {
    expect(slugify('Grade 7 Maths!'), 'grade-7-maths');
  });
}

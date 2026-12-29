import 'package:eduxal_school/testing/test_school.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('runs left today', () {
    expect(runsLeftWords({'left': 3, 'limit': 10}), '3 of 10 marking runs left today');
    expect(runsLeftWords({'left': 0, 'limit': 10}), 'No marking runs left today');
  });

  test('accuracy words', () {
    expect(percent(0.75), '75%');
    expect(leaning(-1), 'too strict');
    expect(leaning(0.4), 'too generous');
    expect(leaning(0), 'about right');
  });

  test('made-up people are told by their numbers', () {
    expect(isMadeUp('+99900000007'), isTrue);
    expect(isMadeUp('+254712345678'), isFalse);
    expect(isMadeUp(null), isFalse);
  });
}

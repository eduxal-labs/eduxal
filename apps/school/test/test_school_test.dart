import 'package:eduxal_school/testing/test_school.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('choices stay within the limits the server enforces', () {
    final c = GenChoices();
    c.set('perClass', 500);
    c.set('teachers', -4);
    c.set('paid', 120);
    expect(c.perClass, 60);
    expect(c.teachers, 0);
    expect(c.paid, 100);
    expect(c.toJson()['perClass'], 60);
  });

  test('the preview is said in plain words', () {
    final lines = previewLines({'teachers': 1, 'classes': 2, 'students': 60, 'guardians': 120, 'allocations': 4, 'assessments': 4, 'rows': 900});
    expect(lines.first, '1 teacher');
    expect(lines, contains('60 students'));
    expect(lines.last, '900 rows in all');
  });

  test('runs left today', () {
    expect(runsLeftWords({'left': 3, 'limit': 10}), '3 of 10 marking runs left today');
    expect(runsLeftWords({'left': 0, 'limit': 10}), 'No marking runs left today');
  });

  test('accuracy words', () {
    expect(percent(0.75), '75%');
    expect(leaning(-1), 'too strict');
    expect(leaning(0.4), 'too generous');
    expect(leaning(0), 'about right');
    expect(runWord(null), 'Empty');
    expect(runWord({'status': 2}), 'Stopped');
  });

  test('made-up people are told by their numbers', () {
    expect(isMadeUp('+99900000007'), isTrue);
    expect(isMadeUp('+254712345678'), isFalse);
    expect(isMadeUp(null), isFalse);
  });
}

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
    expect(previewLines({'teachers': 2, 'guardians': 0, 'rows': 0}), ['2 teachers'], reason: 'counts that are 0 are left out');
  });

  test('the new counts, and what the server says about being ready', () {
    final lines = previewLines({'otherStaff': 3, 'classTeachers': 1, 'lessons': 40, 'homework': 12, 'exams': 2, 'records': 90, 'enrolments': 60});
    expect(lines, ['3 other staff', '1 class teacher', '60 enrolments', '40 lessons', '12 homework', '2 exams', '90 records']);
    expect(previewReady({'teachers': 1}), isTrue, reason: 'an older server never says');
    expect(previewReady({'ready': true}), isTrue);
    expect(previewReady({'ready': false, 'needs': ['Choose a curriculum.']}), isFalse);
    expect(previewNeeds({'ready': false, 'needs': ['Choose a curriculum.', 'Add a term.']}), ['Choose a curriculum.', 'Add a term.']);
    expect(previewNeeds({}), isEmpty);
    expect(isNoCurriculum('no_curriculum'), isTrue);
    expect(isNoCurriculum('something else'), isFalse);
  });

  test('progress is step of total, and nothing when the server did not send them', () {
    expect(stepFraction({'step': 2, 'total': 8}), 0.25);
    expect(stepFraction({'step': 9, 'total': 8}), 1.0);
    expect(stepFraction({'status': 0}), isNull);
    expect(stepFraction({'step': 1, 'total': 0}), isNull);
    expect(stepFraction(null), isNull);
  });

  test('the four new switches are on by default and sent', () {
    final j = GenChoices().toJson();
    expect([j['staff'], j['timetable'], j['work'], j['records']], [true, true, true, true]);
    final c = GenChoices()..work = false;
    expect(c.toJson()['work'], false);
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

import 'package:eduxal_school/data/days.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default is Monday to Friday', () {
    expect(teachingWeekdays(31), [1, 2, 3, 4, 5]);
    expect(daysWords(31), 'Monday to Friday');
    expect(isSchoolDay(DateTime(2026, 12, 26), 31), isFalse); // Saturday
  });
  test('words for other weeks', () {
    expect(daysWords(63), 'Monday to Saturday');
    expect(daysWords(64 | 1 | 2 | 4 | 8), 'Sunday to Thursday');
    expect(daysWords(1 | 4 | 16), 'Mon, Wed, Fri');
    expect(daysWords(64), 'Sunday');
  });
  test('next school day skips days off', () {
    final sat = DateTime(2026, 12, 26);
    expect(nextSchoolDay(sat, 31).weekday, 1);
    expect(nextSchoolDay(sat, 63).weekday, 6);
    expect(nextSchoolDay(DateTime(2026, 12, 25), 64 | 15).weekday, 7); // Sunday to Thursday: Friday -> Sunday
  });
}

// Which days a school teaches (Geek, Dec 23: no more Monday-to-Friday assumption). The school's
// setting is a bitmask, Monday = 1, Tuesday = 2 … Sunday = 64; until a school sets it, Monday to
// Friday (31). The open school's value is kept here so screens and helpers without a database at
// hand (calendars, counts of school days) use the same days.

import 'db.dart';

const defaultDays = 31;
const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// The open school's teaching days (bitmask).
int schoolDays = defaultDays;

/// Reads the setting from the school's synced data (and remembers it as the open school's).
int readDays(Db db) {
  int? v;
  try {
    v = db.value('SELECT days FROM settings LIMIT 1') as int?;
  } catch (_) {
    // older data without the setting
  }
  return schoolDays = (v == null || v & 127 == 0) ? defaultDays : v & 127;
}

bool teachesOn(int weekday, [int? mask]) => (mask ?? schoolDays) & (1 << (weekday - 1)) != 0;

bool isSchoolDay(DateTime d, [int? mask]) => teachesOn(d.weekday, mask);

/// The teaching weekdays in order, 1 = Monday.
List<int> teachingWeekdays([int? mask]) => [
  for (var d = 1; d <= 7; d++)
    if (teachesOn(d, mask)) d,
];

/// The next teaching day on or after [d].
DateTime nextSchoolDay(DateTime d, [int? mask]) {
  var x = d;
  for (var i = 0; i < 7 && !isSchoolDay(x, mask); i++) {
    x = x.add(const Duration(days: 1));
  }
  return x;
}

/// Short words for a mask: "Monday to Friday", "Monday to Saturday", "Sunday to Thursday" or a list.
String daysWords([int? mask]) {
  final ds = teachingWeekdays(mask);
  if (ds.isEmpty) return 'No days';
  if (ds.length == 1) return dayNames[ds.first - 1];
  // a run that may wrap past Sunday (e.g. Sunday to Thursday)
  for (var start = 1; start <= 7; start++) {
    final run = [for (var k = 0; k < ds.length; k++) (start - 1 + k) % 7 + 1];
    if (run.toSet().containsAll(ds) && ds.toSet().containsAll(run) && teachesOn(start, mask) && !teachesOn((start + 5) % 7 + 1, mask)) {
      return '${dayNames[run.first - 1]} to ${dayNames[run.last - 1]}';
    }
  }
  return ds.map((d) => dayNames[d - 1].substring(0, 3)).join(', ');
}

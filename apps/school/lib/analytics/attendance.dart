// Attendance beside results: the share of school days a student was in, over the days of the term of an exam (up to the end of the exam).
// Read from the registers the same way the family's own page reads them.

import 'dart:math' as math;

import '../data/db.dart';
import '../data/ids.dart';
import '../screens/children_data.dart' show isAbsent, weekdaysBetween;

class Presence {
  const Presence(this.days, this.away);
  final int days;
  final int away;
  int get pct => days == 0 ? 100 : (((days - away).clamp(0, days)) * 100 / days).round();
}

/// School days from [from] to [to], and the days away in that time.
Presence presenceOf(Db db, String student, int from, int to) {
  final end = math.min(to, DateTime.now().millisecondsSinceEpoch);
  final days = weekdaysBetween(from, end);
  if (days == 0 || !db.hasTable('attendance')) return const Presence(0, 0);
  var away = 0;
  for (final r in db.raw.select('SELECT status FROM attendance WHERE student = ? AND day >= ? AND day <= ?', [bytesOf(student), from - 86400000 + 1, end]).rows) {
    if (isAbsent((r[0] as int?) ?? 0)) away++;
  }
  return Presence(days, away);
}

// Bell times written into a test school's tables the way the engine would hold them (by the app's own plan).
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/timetable/bell_plan.dart';
import 'package:eduxal_school/timetable/bell_store.dart';

import 'harness.dart';

/// Gives the classes these weeks (class id hex -> week), in school order, writing the plan's schedules, periods and classes.
void giveBells(Db db, Map<String, BWeek> weeks, {int teaching = 31}) {
  final plan = planBells(readBells(db), [for (final e in weeks.entries) ClassWant(e.key, e.value, 'Bells ${e.key.substring(20)}')], teaching: teaching, newId: () => hexOf(newId()));
  for (final a in plan.actions) {
    switch (a) {
      case ScheduleCreate():
        insertRow(db, 'schedules', {'id': bytesOf(a.id), 'name': a.name, if (a.base != null) 'base': bytesOf(a.base!), if (a.days != null) 'days': a.days});
      case PeriodCreate():
        insertRow(db, 'periods', {'id': bytesOf(a.id), 'schedule': bytesOf(a.schedule), 'name': a.name, 'starts': a.starts, 'ends': a.ends, 'kind': a.kind, 'position': a.position});
      case PeriodEdit():
        db.execute('UPDATE periods SET name = coalesce(?, name), starts = coalesce(?, starts), ends = coalesce(?, ends), kind = coalesce(?, kind) WHERE id = ?', [a.name, a.starts, a.ends, a.kind, bytesOf(a.id)]);
      case ClassSchedule():
        db.execute('UPDATE streams SET schedule = ? WHERE id = ?', [bytesOf(a.schedule), bytesOf(a.stream)]);
      default:
        throw StateError('not needed in a test: $a');
    }
  }
}

// Bell times between the school's tables and the plan (bell_plan.dart): reading the tables, and sending a plan's
// actions the way every action goes (s.sync.act with its effect on this device, in order, offline too).

import 'package:fixnum/fixnum.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show SchoolSync;
import '../ui/scope.dart';
import 'bell_plan.dart';

/// The school's bell tables: classes in school order (grade, then name), with what lessons use.
BTables readBells(Db db) {
  final t = BTables();
  for (final r in db.select('SELECT id, name, base, days FROM schedules ORDER BY created, name')) {
    final id = hexOf(r['id']);
    t.schedules[id] = BSchedule(id, (r['name'] as String?) ?? '', base: r['base'] == null ? null : hexOf(r['base']), days: r['days'] as int?);
  }
  for (final r in db.select('SELECT id, schedule, name, starts, ends, kind, position FROM periods ORDER BY position')) {
    final id = hexOf(r['id']);
    t.periods[id] = BPeriod(id, hexOf(r['schedule']), (r['name'] as String?) ?? '', (r['kind'] as int?) ?? 0, (r['starts'] as int?) ?? 0, (r['ends'] as int?) ?? 0, (r['position'] as int?) ?? 0);
  }
  for (final r in db.select(
    'SELECT s.id, s.name, s.grade, s.schedule, s.closed, g.name AS grade_name FROM streams s LEFT JOIN grades g ON g.id = s.grade ORDER BY g.position, g.name, s.name',
  )) {
    final id = hexOf(r['id']);
    t.streams[id] = BStream(
      id,
      streamLabel((r['grade_name'] as String?) ?? '', (r['name'] as String?) ?? ''),
      grade: r['grade'] == null ? null : hexOf(r['grade']),
      gradeName: (r['grade_name'] as String?) ?? '',
      schedule: r['schedule'] == null ? null : hexOf(r['schedule']),
      closed: r['closed'] != null,
    );
  }
  try {
    for (final r in db.select('SELECT DISTINCT period FROM slots')) {
      t.used.add(hexOf(r['period']));
    }
    for (final r in db.select('SELECT DISTINCT sl.day, sl.period FROM slots sl JOIN timetables tt ON tt.id = sl.timetable WHERE tt.status < 2')) {
      t.live.add((day: (r['day'] as int?) ?? 1, period: hexOf(r['period'])));
    }
  } catch (_) {
    // a device that does not hold timetables: nothing is known to be in use
  }
  return t;
}

/// A class as the app names it: the digits of its grade and its name ("4 East"), as streamName does.
String streamLabel(String grade, String name) {
  final digits = RegExp(r'\d+').firstMatch(grade)?.group(0);
  return '${digits ?? grade} $name'.trim();
}

/// What the person may do beyond making schedules and periods and moving classes (see planBells).
Set<String> bellMay(SchoolCtx s) => {
  if (s.access.anywhere('periods', 'delete') && s.access.anywhere('schedules', 'delete')) 'delete',
  if (s.access.anywhere('schedules', 'days')) 'days',
  if (s.access.anywhere('schedules', 'edit')) 'rename',
};

/// Whether the person may change bell times at all.
bool bellCan(SchoolCtx s) =>
    s.access.anywhere('schedules', 'create') && s.access.anywhere('periods', 'create') && s.access.anywhere('periods', 'edit') && s.access.anywhere('streams', 'schedule');

/// Sends the actions in order, each with its effect on this device. Returns false when they wait for a connection.
bool sendBells(SchoolSync sync, List<BAct> acts, {required String what}) {
  var online = true;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final a in acts) {
    final bool sent;
    switch (a) {
      case ScheduleCreate():
        sent = sync.act(
          'schedules',
          'create',
          SchedulesCreate(id: bytesOf(a.id), name: a.name, base: a.base == null ? null : bytesOf(a.base!), days: a.days == null ? null : Int64(a.days!)),
          what: '$what: the bell times ${a.name}',
          local: (l) => l.put('schedules', {'id': bytesOf(a.id), 'name': a.name, 'base': a.base == null ? null : bytesOf(a.base!), 'days': a.days, 'created': now}),
        );
      case ScheduleRename():
        sent = sync.act(
          'schedules',
          'edit',
          SchedulesEdit(id: bytesOf(a.id), name: a.name),
          what: '$what: rename the bell times ${a.name}',
          local: (l) => l.put('schedules', {'id': bytesOf(a.id), 'name': a.name}),
        );
      case ScheduleDays():
        sent = sync.act(
          'schedules',
          'days',
          SchedulesDays(id: bytesOf(a.id), days: Int64(a.days)),
          what: '$what: the days of a short day',
          local: (l) => l.put('schedules', {'id': bytesOf(a.id), 'days': a.days}),
        );
      case ScheduleDelete():
        sent = sync.act(
          'schedules',
          'delete',
          SchedulesDelete(id: bytesOf(a.id)),
          what: '$what: remove bell times nobody follows',
          local: (l) {
            for (final r in sync.db.select('SELECT id FROM periods WHERE schedule = ?', [bytesOf(a.id)])) {
              l.remove('periods', {'id': r['id']});
            }
            l.remove('schedules', {'id': bytesOf(a.id)});
          },
        );
      case PeriodCreate():
        sent = sync.act(
          'periods',
          'create',
          PeriodsCreate(id: bytesOf(a.id), schedule: bytesOf(a.schedule), name: a.name, starts: Int64(a.starts), ends: Int64(a.ends), kind: Int64(a.kind), position: Int64(a.position)),
          what: '$what: add ${a.name}',
          local: (l) => l.put('periods', {'id': bytesOf(a.id), 'schedule': bytesOf(a.schedule), 'name': a.name, 'starts': a.starts, 'ends': a.ends, 'kind': a.kind, 'position': a.position}),
        );
      case PeriodEdit():
        sent = sync.act(
          'periods',
          'edit',
          PeriodsEdit(
            id: bytesOf(a.id),
            name: a.name,
            starts: a.starts == null ? null : Int64(a.starts!),
            ends: a.ends == null ? null : Int64(a.ends!),
            kind: a.kind == null ? null : Int64(a.kind!),
          ),
          what: '$what: change a period',
          local: (l) => l.put('periods', {
            'id': bytesOf(a.id),
            if (a.name != null) 'name': a.name,
            if (a.starts != null) 'starts': a.starts,
            if (a.ends != null) 'ends': a.ends,
            if (a.kind != null) 'kind': a.kind,
          }),
        );
      case PeriodDelete():
        sent = sync.act(
          'periods',
          'delete',
          PeriodsDelete(id: bytesOf(a.id)),
          what: '$what: take a period away',
          local: (l) => l.remove('periods', {'id': bytesOf(a.id)}),
        );
      case ClassSchedule():
        sent = sync.act(
          'streams',
          'schedule',
          StreamsSchedule(id: bytesOf(a.stream), schedule: bytesOf(a.schedule)),
          what: '$what: the bell times of a class',
          local: (l) => l.put('streams', {'id': bytesOf(a.stream), 'schedule': bytesOf(a.schedule)}),
        );
    }
    if (!sent) online = false;
  }
  return online;
}

/// The bell times a new class in [grade] starts with: those of a class of the grade, else of the first class
/// (in school order) that has some; null when no class has any.
String? bellsForNewClass(Db db, String grade) {
  Object? one(String where, List<Object?> args) => db.value(
    'SELECT s.schedule FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL AND s.schedule IS NOT NULL $where ORDER BY g.position, s.name LIMIT 1',
    args,
  );
  final v = one('AND s.grade = ?', [bytesOf(grade)]) ?? one('', const []);
  return v == null ? null : hexOf(v);
}

/// The full schedule the lessons themselves sit in (their periods' schedule, or what a short day stands in for): the one
/// most of them use. Null without lessons. A class whose bell times were changed later still has lessons in the old ones.
String? scheduleOfLessons(Db db, Iterable<Object?> periods) {
  final n = <String, int>{};
  for (final p in periods) {
    final r = db.first('SELECT p.schedule, sc.base FROM periods p JOIN schedules sc ON sc.id = p.schedule WHERE p.id = ?', [p]);
    if (r == null) continue;
    final k = hexOf(r['base'] ?? r['schedule']);
    n[k] = (n[k] ?? 0) + 1;
  }
  if (n.isEmpty) return null;
  return n.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// "8 lessons, 08:00 to 15:20" for the Timetable page; "Not set yet" when no class has bell times.
String bellSummary(BTables t, int teaching) {
  final weeks = <BWeek>{};
  var lessons = 0;
  int? from, to;
  for (final c in t.streams.values) {
    if (c.closed) continue;
    final w = t.weekOf(c.schedule);
    if (w == null) continue;
    var any = false;
    for (var d = 1; d <= 7; d++) {
      if (teaching & (1 << (d - 1)) == 0) continue;
      final day = w.on(d);
      if (day.lessons == 0) continue;
      any = true;
      if (day.lessons > lessons) lessons = day.lessons;
      final a = day.times.first.starts, b = day.end;
      if (from == null || a < from) from = a;
      if (to == null || b > to) to = b;
    }
    if (any) weeks.add(w);
  }
  if (lessons == 0 || from == null || to == null) return 'Not set yet';
  String hm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  return '${lessons == 1 ? '1 lesson' : '$lessons lessons'}, ${hm(from)} to ${hm(to)}${weeks.length > 1 ? ' · ${weeks.length} kinds of days' : ''}';
}

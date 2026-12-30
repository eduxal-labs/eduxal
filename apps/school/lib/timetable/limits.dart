// Timetable rules: when a teacher's or a subject's lessons may go (the earlier app's teacher and
// subject constraints, plus teachers away). One rule = one row of the school's synced `limits`
// table (resource 72):
//   id, teacher? | subject? (exactly one), grade?, stream? (narrow a subject rule),
//   mode 0 never at these times / 1 only at these times, days (Mon=1 .. Sun=64, like settings.days),
//   periods? (bit position - 1 of the bell period, positions 1..30; null = the whole day),
//   strong (must / try), created, updated.
// Written with limits.add / limits.edit / limits.remove; everyone who generates sees the same rules.
// Rules made on a device before the school kept them (`ttlimits:<school>`, `ttaway:<school>`) are
// sent once with limits.add, then cleared.

import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;

import 'package:fixnum/fixnum.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart' show streamName;
import '../screens/office_a_common.dart' show hm;
import '../proto/actions.pb.dart';
import '../session.dart';
import '../ui/scope.dart';
import 'solver.dart';

class Limit {
  Limit({required this.id, this.teacher, this.subject, this.grade, this.stream, this.mode = 0, required this.days, this.periods, this.strong = true, this.perDay = const {}, int? created, int? updated})
    : created = created ?? DateTime.now().millisecondsSinceEpoch,
      updated = updated ?? DateTime.now().millisecondsSinceEpoch;

  final String id;
  final String? teacher;
  final String? subject;
  final String? grade;
  final String? stream;

  /// 0 never at these times, 1 only at these times.
  final int mode;

  /// Weekday bitmask: Monday = 1 .. Sunday = 64.
  final int days;

  /// Bell period positions (1..30) as a bitmask, bit position - 1; null = the whole day.
  final int? periods;
  final bool strong;

  /// Times of its own on a weekday (1 = Monday), where they differ from [periods]: a bitmask, null = the whole day.
  final Map<int, int?> perDay;
  final int created;
  final int updated;

  bool get never => mode == 0;

  /// The times on a weekday: this day's own, or the rule's.
  int? periodsOn(int day) => perDay.containsKey(day) ? perDay[day] : periods;
  Set<int>? positionsOn(int day) {
    final p = periodsOn(day);
    return p == null ? null : {for (var b = 0; b < 30; b++) if (p & (1 << b) != 0) b + 1};
  }
  bool get forTeacher => teacher != null;

  /// Weekdays, 1 = Monday.
  Set<int> get weekdays => {
    for (var d = 1; d <= 7; d++)
      if (days & (1 << (d - 1)) != 0) d,
  };
  Set<int>? get positions => periods == null
      ? null
      : {
          for (var b = 0; b < 30; b++)
            if (periods! & (1 << b) != 0) b + 1,
        };

  /// The bit of a bell period position (1..30); 0 for a position the school's rules cannot name.
  static int bit(int position) => position >= 1 && position <= 30 ? 1 << (position - 1) : 0;
  static int daysOf(Iterable<int> weekdays) => weekdays.fold(0, (m, d) => m | (1 << (d - 1)));
  static int? periodsOf(Iterable<int>? positions) => positions?.fold<int>(0, (m, p) => m | bit(p));

  Limit copyWith({String? teacher, String? subject, String? grade, String? stream, int? mode, int? days, int? periods, bool wholeDay = false, bool? strong, Map<int, int?>? perDay}) => Limit(
    id: id,
    teacher: teacher ?? this.teacher,
    subject: subject ?? this.subject,
    grade: grade ?? this.grade,
    stream: stream ?? this.stream,
    mode: mode ?? this.mode,
    days: days ?? this.days,
    periods: wholeDay ? null : (periods ?? this.periods),
    strong: strong ?? this.strong,
    perDay: perDay ?? this.perDay,
    created: created,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'teacher': teacher,
    'subject': subject,
    'grade': grade,
    'stream': stream,
    'mode': mode,
    'days': days,
    'periods': periods,
    'strong': strong,
    'created': created,
    'updated': updated,
  };

  /// Also reads a synced `limits` row (ids as bytes, strong as 0/1).
  factory Limit.fromRow(Map<String, Object?> r, {Map<int, int?> perDay = const {}}) {
    String? id(Object? v) => v == null ? null : hexOf(v);
    return Limit(
      id: hexOf(r['id']),
      teacher: id(r['teacher']),
      subject: id(r['subject']),
      grade: id(r['grade']),
      stream: id(r['stream']),
      mode: (r['mode'] as int?) ?? 0,
      days: (r['days'] as int?) ?? 0,
      periods: r['periods'] as int?,
      strong: r['strong'] == true || r['strong'] == 1,
      perDay: perDay,
      created: r['created'] as int?,
      updated: r['updated'] as int?,
    );
  }

  /// The rule for the solver: the allocations it covers come from `allocs` (id -> (stream, grade, subject, teacher)).
  TtLimit toTt(Map<String, ({String stream, String? grade, String subject, String teacher})> allocs, String words) => TtLimit(
    allocations: {
      for (final e in allocs.entries)
        if (teacher != null
            ? e.value.teacher == teacher
            : (e.value.subject == subject && (grade == null || e.value.grade == grade) && (stream == null || e.value.stream == stream)))
          e.key,
    },
    never: never,
    days: weekdays,
    positions: positions,
    byDay: {for (final e in perDay.entries) e.key: e.value == null ? null : positionsOn(e.key)},
    strong: strong,
    words: words,
  );
}

abstract class LimitStore {
  List<Limit> all();
  void add(Limit l, {String? what});
  void edit(Limit l);
  void remove(String id);
}

/// The school's rules, synced. Sends this device's older rules first (once).
LimitStore limitsOf(SchoolCtx s) {
  final synced = SyncedLimits(s);
  // after the current frame (this is often called while building), once per school and run
  if (_uploaded.add(s.id)) {
    Future.microtask(() {
      try {
        synced.upload(DeviceLimits(s));
      } catch (e) {
        // no device store yet (a test, or the app still starting): nothing to send now, the next run tries again
        _uploaded.remove(s.id);
        debugPrint('rules kept on this device were not sent: $e');
      }
    });
  }
  return synced;
}

final _uploaded = <String>{};

/// The school's own `limits` table: reads the synced rows, writes through the engine.
class SyncedLimits implements LimitStore {
  SyncedLimits(this.s);
  final SchoolCtx s;

  @override
  List<Limit> all() {
    // each rule's own times on a weekday, where it has them
    final own = <String, Map<int, int?>>{};
    if (s.db.hasTable('limit_times')) {
      for (final r in s.db.select('SELECT rule, day, periods FROM limit_times')) {
        (own[hexOf(r['rule'])] ??= {})[(r['day'] as int?) ?? 0] = r['periods'] as int?;
      }
    }
    return [for (final r in s.db.select('SELECT * FROM limits ORDER BY created')) Limit.fromRow(r, perDay: own[hexOf(r['id'])] ?? const {})];
  }

  /// A rule's own times on one weekday (null periods: the whole day), here first and then at the school.
  void setDay(String rule, int day, int? periods, {required String what}) => s.sync.act(
    'limit_times',
    'set',
    LimitTimesSet(rule: bytesOf(rule), day: Int64(day), periods: periods == null ? null : Int64(periods)),
    what: what,
    local: (x) => x.put('limit_times', {'rule': bytesOf(rule), 'day': day, 'periods': periods, 'created': DateTime.now().millisecondsSinceEpoch}),
  );

  void clearDay(String rule, int day, {required String what}) => s.sync.act(
    'limit_times',
    'clear',
    LimitTimesClear(rule: bytesOf(rule), day: Int64(day)),
    what: what,
    local: (x) => x.remove('limit_times', {'rule': bytesOf(rule), 'day': day}),
  );

  static List<int>? _b(String? hex) => hex == null ? null : bytesOf(hex);

  Map<String, Object?> _row(Limit l) => {
    'id': bytesOf(l.id),
    'teacher': _b(l.teacher),
    'subject': _b(l.subject),
    'grade': _b(l.grade),
    'stream': _b(l.stream),
    'mode': l.mode,
    'days': l.days,
    'periods': l.periods == 0 ? null : l.periods,
    'strong': l.strong ? 1 : 0,
    'created': l.created,
    'updated': DateTime.now().millisecondsSinceEpoch,
  };

  @override
  void add(Limit l, {String? what}) => s.sync.act(
    'limits',
    'add',
    LimitsAdd(
      id: bytesOf(l.id),
      teacher: _b(l.teacher),
      subject: _b(l.subject),
      grade: _b(l.grade),
      stream: _b(l.stream),
      mode: Int64(l.mode),
      days: Int64(l.days),
      periods: l.periods == null || l.periods == 0 ? null : Int64(l.periods!),
      strong: l.strong,
    ),
    what: what ?? 'Add the timetable rule "${limitWords(s.db, l)}"',
    local: (x) => x.put('limits', _row(l)),
  );

  @override
  void edit(Limit l) => s.sync.act(
    'limits',
    'edit',
    LimitsEdit(
      id: bytesOf(l.id),
      teacher: _b(l.teacher),
      subject: _b(l.subject),
      grade: _b(l.grade),
      stream: _b(l.stream),
      mode: Int64(l.mode),
      days: Int64(l.days),
      periods: l.periods == null || l.periods == 0 ? null : Int64(l.periods!),
      strong: l.strong,
    ),
    what: 'Change the timetable rule "${limitWords(s.db, l)}"',
    local: (x) => x.put('limits', _row(l)),
  );

  @override
  void remove(String id) {
    final r = s.db.first('SELECT * FROM limits WHERE id = ?', [bytesOf(id)]);
    s.sync.act(
      'limits',
      'remove',
      LimitsRemove(id: bytesOf(id)),
      what: r == null ? 'Remove a timetable rule' : 'Remove the timetable rule "${limitWords(s.db, Limit.fromRow(r))}"',
      local: (x) => x.remove('limits', {'id': bytesOf(id)}),
    );
  }

  /// Sends rules kept only on this device (from before the school kept them), then clears them.
  void upload(DeviceLimits device) {
    final mine = device.all();
    if (mine.isEmpty) return;
    for (final l in mine) {
      if (s.db.first('SELECT id FROM limits WHERE id = ?', [bytesOf(l.id)]) != null) continue;
      add(l, what: 'Share the timetable rule "${limitWords(s.db, l)}" with the school');
    }
    device.clear();
  }
}

/// Rules kept in this device's own store, per school, from before the school kept them. Reads the
/// older "teachers away" entries (`ttaway:<school>`, by clock time) and turns them into rules.
class DeviceLimits implements LimitStore {
  DeviceLimits(this.s);
  final SchoolCtx s;

  String get _key => 'ttlimits:${s.id}';
  String get _oldKey => 'ttaway:${s.id}';

  @override
  List<Limit> all() {
    _migrate();
    final raw = session.user.get(_key);
    if (raw == null) return [];
    try {
      return [for (final r in jsonDecode(raw) as List) Limit.fromRow((r as Map).cast<String, Object?>())];
    } catch (_) {
      return [];
    }
  }

  void _save(List<Limit> ls) => session.user.put(_key, ls.isEmpty ? null : jsonEncode([for (final l in ls) l.toJson()]));

  @override
  void add(Limit l, {String? what}) => _save([...all(), l]);

  /// Forgets this device's rules (after they went to the school).
  void clear() {
    session.user.put(_key, null);
    session.user.put(_oldKey, null);
  }

  @override
  void edit(Limit l) => _save([for (final x in all()) x.id == l.id ? l : x]);

  @override
  void remove(String id) => _save([
    for (final x in all())
      if (x.id != id) x,
  ]);

  /// teacher -> [[day, from, to]] (minutes) becomes one "never" rule per teacher and day.
  void _migrate() {
    final raw = session.user.get(_oldKey);
    if (raw == null) return;
    final out = <Limit>[];
    try {
      final m = (jsonDecode(raw) as Map).cast<String, dynamic>();
      for (final e in m.entries) {
        final byDay = <int, Set<int>?>{};
        for (final w in e.value as List) {
          final day = (w as List)[0] as int, from = w[1] as int, to = w[2] as int;
          if (from <= 0 && to >= 1440) {
            byDay[day] = null;
            continue;
          }
          if (byDay.containsKey(day) && byDay[day] == null) continue;
          final ps = s.db.select('SELECT DISTINCT position FROM periods WHERE kind = 0 AND starts < ? AND ends > ?', [to, from]);
          (byDay[day] ??= <int>{}).addAll([for (final p in ps) (p['position'] as int?) ?? 0]);
        }
        for (final d in byDay.entries) {
          out.add(Limit(id: hexOf(newId()), teacher: e.key, days: Limit.daysOf([d.key]), periods: Limit.periodsOf(d.value)));
        }
      }
    } catch (_) {}
    final now = session.user.get(_key);
    final had = now == null ? <Limit>[] : [for (final r in jsonDecode(now) as List) Limit.fromRow((r as Map).cast<String, Object?>())];
    session.user.put(_oldKey, null);
    _save([...had, ...out]);
  }
}

const _dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _dayLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// Who or what a rule is for: "Grace Achieng", "Mathematics · Grade 7", "Mathematics · 7 Blue".
String limitWho(Db db, Limit l) {
  if (l.teacher != null) return (db.value('SELECT name FROM users WHERE id = ?', [bytesOf(l.teacher!)]) as String?) ?? 'A teacher';
  final r = db.first('SELECT su.name, g.name AS grade FROM subjects su LEFT JOIN grades g ON g.id = su.grade WHERE su.id = ?', [bytesOf(l.subject ?? '')]);
  final name = (r?['name'] as String?) ?? 'A subject';
  if (l.stream != null) return '$name · ${streamName(db, l.stream!)}';
  final grade = l.grade == null ? (r?['grade'] as String?) : (db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(l.grade!)]) as String?);
  return grade == null ? name : '$name · $grade';
}

/// When: "Monday, Friday" or "Tue, Thu 08:00, 08:40".
String limitWhen(Db db, Limit l) {
  final days = l.weekdays.toList()..sort();
  final teaching = teachingWeekdays(readDays(db));
  final every = teaching.isNotEmpty && teaching.every(days.contains);
  final ps = l.positions?.toList()?..sort();
  if (l.perDay.isNotEmpty) return '${every ? 'every day' : days.map((d) => _dayLong[d - 1]).join(', ')}, with times of their own each day';
  if (ps == null) return every ? 'every day' : days.map((d) => _dayLong[d - 1]).join(', ');
  final times = [
    for (final p in ps)
      () {
        final s = db.value('SELECT starts FROM periods WHERE position = ? AND kind = 0 GROUP BY starts ORDER BY count(*) DESC LIMIT 1', [p]) as int?;
        return s == null ? 'period $p' : hm(s);
      }(),
  ];
  return '${every ? 'every day at' : '${days.map((d) => _dayShort[d - 1]).join(', ')} at'} ${times.join(', ')}';
}

/// The whole rule: "Grace Achieng never Monday, Friday".
String limitWords(Db db, Limit l) => '${limitWho(db, l)} ${l.never ? 'never' : 'only'} ${limitWhen(db, l)}';

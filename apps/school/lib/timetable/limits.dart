// Timetable rules: when a teacher's or a subject's lessons may go (the earlier app's teacher and
// subject constraints, plus teachers away). One rule = one row in the shape agreed for the school's
// synced `limits` table:
//   id, teacher? | subject? (exactly one), grade?, stream? (narrow a subject rule),
//   mode 0 never at these times / 1 only at these times, days (Mon=1 .. Sun=64, like settings.days),
//   periods? (bit 1 << position of the bell period; null = the whole day), strong (must / try),
//   created, updated.
//
// Until the school engine has that table, rules are kept on this device (DeviceLimits). Everything
// else reads and writes through [limitsOf], so the switch is in one place:
//
// TODO(limits): when the engine has table `limits` and actions limits.add / limits.edit /
// limits.remove (refresh the contract with tool/contract.sh), replace DeviceLimits in [limitsOf]
// with SyncedLimits below: read rows with `SELECT * FROM limits`, write with
//   s.sync.act('limits', 'add', LimitsAdd(id:, teacher:, subject:, grade:, stream:, mode:, days:, periods:, strong:), what:, local: (l) => l.put('limits', row))
//   s.sync.act('limits', 'edit', LimitsEdit(id:, ...), ...)  /  s.sync.act('limits', 'remove', LimitsRemove(id:), local: (l) => l.remove('limits', {'id': id}))
// then add 'limits' to the SchoolWatch tables of setup_page.dart, and send the device's rules once
// (DeviceLimits.all()) with limits.add before clearing its kv keys.

import 'dart:convert';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart' show streamName;
import '../screens/office_a_common.dart' show hm;
import '../session.dart';
import '../ui/scope.dart';
import 'solver.dart';

class Limit {
  Limit({required this.id, this.teacher, this.subject, this.grade, this.stream, this.mode = 0, required this.days, this.periods, this.strong = true, int? created, int? updated})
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

  /// Bell period positions as a bitmask (1 << position); null = the whole day.
  final int? periods;
  final bool strong;
  final int created;
  final int updated;

  bool get never => mode == 0;
  bool get forTeacher => teacher != null;

  /// Weekdays, 1 = Monday.
  Set<int> get weekdays => {
    for (var d = 1; d <= 7; d++)
      if (days & (1 << (d - 1)) != 0) d,
  };
  Set<int>? get positions => periods == null
      ? null
      : {
          for (var p = 0; p < 62; p++)
            if (periods! & (1 << p) != 0) p,
        };

  static int daysOf(Iterable<int> weekdays) => weekdays.fold(0, (m, d) => m | (1 << (d - 1)));
  static int? periodsOf(Iterable<int>? positions) => positions?.fold<int>(0, (m, p) => m | (1 << p));

  Limit copyWith({String? teacher, String? subject, String? grade, String? stream, int? mode, int? days, int? periods, bool wholeDay = false, bool? strong}) => Limit(
    id: id,
    teacher: teacher ?? this.teacher,
    subject: subject ?? this.subject,
    grade: grade ?? this.grade,
    stream: stream ?? this.stream,
    mode: mode ?? this.mode,
    days: days ?? this.days,
    periods: wholeDay ? null : (periods ?? this.periods),
    strong: strong ?? this.strong,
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
  factory Limit.fromRow(Map<String, Object?> r) {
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
    strong: strong,
    words: words,
  );
}

abstract class LimitStore {
  List<Limit> all();
  void add(Limit l);
  void edit(Limit l);
  void remove(String id);
}

/// The one place that decides where rules live (see the TODO at the top).
LimitStore limitsOf(SchoolCtx s) => DeviceLimits(s);

/// Rules kept in this device's own store, per school. Reads the older "teachers away" entries
/// (`ttaway:<school>`, by clock time) once and turns them into rules.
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
  void add(Limit l) => _save([...all(), l]);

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
  if (ps == null) return every ? 'every day' : days.map((d) => _dayLong[d - 1]).join(', ');
  final times = [
    for (final p in ps)
      () {
        final s = db.value('SELECT starts FROM periods WHERE position = ? AND kind = 0 GROUP BY starts ORDER BY count(*) DESC LIMIT 1', [p]) as int?;
        return s == null ? 'period ${p + 1}' : hm(s);
      }(),
  ];
  return '${every ? 'every day at' : '${days.map((d) => _dayShort[d - 1]).join(', ')} at'} ${times.join(', ')}';
}

/// The whole rule: "Grace Achieng never Monday, Friday".
String limitWords(Db db, Limit l) => '${limitWho(db, l)} ${l.never ? 'never' : 'only'} ${limitWhen(db, l)}';

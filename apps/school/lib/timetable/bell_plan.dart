// Bell times as one week per class, and what it takes to save a changed week (no Flutter in here).
//
// How a week is stored (existing tables, nothing new): one full schedule (schedules with base null) plus
// stand-in schedules (base + a days bitmask) for the days that differ; periods belong to a schedule with a
// name, starts, ends, kind (0 lesson, 1 break, 2 lunch, 3 other) and a position; streams.schedule says what a
// class follows. The server's rules (services/school/src/actions/classes.ts) that matter here:
//   * names of schedules are unique (60 characters at most), (schedule, position) of a period is unique;
//   * one stand-in a day for a base (day_taken); the days of a stand-in cannot change under lessons of a
//     draft or published timetable (day_in_use); a period a lesson uses cannot be deleted (period_in_use);
//     a schedule a class or a stand-in hangs on cannot be deleted (schedule_in_use).
//
// What the screen edits is a [BWeek]: seven [BDay]s, each a start time and a list of [BSlot]s (kind, length,
// maybe its own name, maybe a gap before it). Times are worked out. [planBells] turns the weeks wanted for some
// classes into the list of actions, in the order the server needs them, and refuses nothing the server would
// refuse: [BTables.apply] is the server's rules on a copy of the tables, so a plan is proved before it is sent.
//
// Positions are never renumbered: slots are matched to the periods already there, in order; names, kinds and
// times change in place; new periods go after the last position; periods leave from the end. When that would
// hurt a timetable (a period a lesson uses goes, a used lesson period becomes a break, the days a lesson sits
// on change), the old schedule is not touched: a new one is made and the classes move to it.

import 'dart:math';

const kLesson = 0, kBreak = 1, kLunch = 2, kOther = 3;
const minLength = 5, maxLength = 240;
const lessonLengths = [30, 35, 40, 45, 60];
const breakLengths = [5, 10, 15, 20, 30];
const lunchLengths = [30, 40, 45, 60, 80];
const dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const dayLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// The name the app gives a period: "Lesson 3" (the third lesson of the day), "Break", "Lunch", "Other".
String autoName(int kind, int lessonNo) => switch (kind) {
  kLesson => 'Lesson $lessonNo',
  kBreak => 'Break',
  kLunch => 'Lunch',
  _ => 'Other',
};

/// A period worked out: its name, kind and times (minutes from midnight).
typedef BTime = ({String name, int kind, int starts, int ends});

bool _same(List<BTime> a, List<BTime> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One slot of a day: its kind, how long it lasts, its own name when it has one (null: the app's name), and the
/// minutes left empty before it (0 almost always; a school's odd data may have gaps, or overlap with a negative number).
class BSlot {
  const BSlot(this.kind, this.minutes, {this.name, this.gap = 0});
  final int kind;
  final int minutes;
  final String? name;
  final int gap;
  BSlot copyWith({int? kind, int? minutes, String? name, bool clearName = false, int? gap}) =>
      BSlot(kind ?? this.kind, minutes ?? this.minutes, name: clearName ? null : (name ?? this.name), gap: gap ?? this.gap);
  @override
  bool operator ==(Object other) => other is BSlot && other.kind == kind && other.minutes == minutes && other.name == name && other.gap == gap;
  @override
  int get hashCode => Object.hash(kind, minutes, name, gap);
}

/// One day: when it starts and its slots in order. Two days are equal when their worked-out periods are.
class BDay {
  BDay(this.start, List<BSlot> slots)
    : slots = List.unmodifiable([
        for (var i = 0; i < slots.length; i++) i == 0 && slots[i].gap != 0 ? slots[i].copyWith(gap: 0) : slots[i],
      ]);
  static final empty = BDay(480, const []);
  final int start;
  final List<BSlot> slots;

  late final List<BTime> times = () {
    final out = <BTime>[];
    var t = start, n = 0;
    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (i > 0) t += s.gap;
      if (s.kind == kLesson) n++;
      out.add((name: s.name ?? autoName(s.kind, n), kind: s.kind, starts: t, ends: t + s.minutes));
      t += s.minutes;
    }
    return out;
  }();

  int get end => times.isEmpty ? start : times.last.ends;
  int get lessons => slots.where((s) => s.kind == kLesson).length;

  /// How long the day is, first start to last end.
  int get span => times.isEmpty ? 0 : times.last.ends - times.first.starts;

  BDay withStart(int v) => BDay(v, slots);
  BDay add(BSlot s) => BDay(start, [...slots, s]);
  BDay removeAt(int i) => BDay(start, [...slots]..removeAt(i));
  BDay replace(int i, BSlot s) => BDay(start, [...slots]..[i] = s);

  /// The slot at [from] goes to place [to] (its gap goes with it; the first slot has none).
  BDay move(int from, int to) {
    final l = [...slots];
    final s = l.removeAt(from);
    l.insert(to, s);
    return BDay(start, l);
  }

  /// Every slot again, with the gaps taken out.
  BDay noGaps() => BDay(start, [for (final s in slots) s.copyWith(gap: 0)]);

  /// What a school's periods say, in position order. Names the app would give stay the app's.
  factory BDay.fromRows(List<BPeriod> rows) {
    final r = [...rows]..sort((a, b) => a.position.compareTo(b.position));
    if (r.isEmpty) return BDay.empty;
    final slots = <BSlot>[];
    var n = 0, prev = r.first.starts;
    for (var i = 0; i < r.length; i++) {
      final p = r[i];
      if (p.kind == kLesson) n++;
      slots.add(BSlot(p.kind, p.ends - p.starts, name: p.name == autoName(p.kind, n) ? null : p.name, gap: i == 0 ? 0 : p.starts - prev));
      prev = p.ends;
    }
    return BDay(r.first.starts, slots);
  }

  @override
  bool operator ==(Object other) => other is BDay && _same(times, other.times);
  @override
  int get hashCode => Object.hashAll(times);
}

/// A school week: Monday to Sunday.
class BWeek {
  BWeek(List<BDay> days) : days = List.unmodifiable(days) {
    assert(days.length == 7);
  }
  factory BWeek.same(BDay d) => BWeek(List.filled(7, d));
  static final empty = BWeek.same(BDay.empty);
  final List<BDay> days;
  BDay on(int weekday) => days[weekday - 1];
  BWeek with_(int weekday, BDay d) => BWeek([...days]..[weekday - 1] = d);
  int get lessons => days.fold(0, (n, d) => max(n, d.lessons));

  @override
  bool operator ==(Object other) {
    if (other is! BWeek) return false;
    for (var i = 0; i < 7; i++) {
      if (days[i] != other.days[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(days);
}

int _first(int teaching) {
  for (var d = 1; d <= 7; d++) {
    if (teaching & (1 << (d - 1)) != 0) return d;
  }
  return 1;
}

/// Sets one day of a week. Changing the first teaching day also changes the other days that were equal to it;
/// changing another day changes only that day.
BWeek setDay(BWeek w, int weekday, BDay to, int teaching) {
  if (weekday != _first(teaching)) return w.with_(weekday, to);
  final was = w.on(weekday);
  return BWeek([for (var d = 1; d <= 7; d++) d == weekday || w.on(d) == was ? to : w.on(d)]);
}

/// A plain-words problem with a week that cannot be saved, or null.
String? weekProblem(BWeek w, int teaching) {
  final days = teaching & 127 == 0 ? 127 : teaching;
  var lessons = 0;
  for (var d = 1; d <= 7; d++) {
    final day = w.on(d);
    if (days & (1 << (d - 1)) != 0) lessons += day.lessons;
    for (final t in day.times) {
      if (t.name.trim().isEmpty) return '${dayLong[d - 1]}: a slot has no name.';
      if (t.name.trim().length > 60) return '${dayLong[d - 1]}: a name is longer than 60 letters.';
      if (t.ends <= t.starts) return '${dayLong[d - 1]}: a slot is shorter than a minute.';
      if (t.starts < 0) return '${dayLong[d - 1]} starts before midnight.';
      if (t.ends > 1440) return '${dayLong[d - 1]} runs past midnight. Start earlier or make it shorter.';
    }
  }
  if (lessons == 0) return 'Add at least one lesson before you go on.';
  return null;
}

// ---------- the tables ----------

class BSchedule {
  BSchedule(this.id, this.name, {this.base, this.days});
  final String id;
  String name;
  final String? base;
  int? days;
  BSchedule copy() => BSchedule(id, name, base: base, days: days);
}

class BPeriod {
  BPeriod(this.id, this.schedule, this.name, this.kind, this.starts, this.ends, this.position);
  final String id;
  final String schedule;
  String name;
  int kind, starts, ends;
  final int position;
  BPeriod copy() => BPeriod(id, schedule, name, kind, starts, ends, position);
}

class BStream {
  BStream(this.id, this.name, {this.grade, this.gradeName = '', this.schedule, this.closed = false});
  final String id;
  final String name;
  final String? grade;
  final String gradeName;
  String? schedule;
  final bool closed;
  BStream copy() => BStream(id, name, grade: grade, gradeName: gradeName, schedule: schedule, closed: closed);
}

/// What the server refused, with its code (period_in_use, schedule_in_use, day_in_use, day_taken, …).
class BellRefused implements Exception {
  BellRefused(this.code);
  final String code;
  @override
  String toString() => 'refused: $code';
}

/// A week that cannot be saved, in plain words.
class BellProblem implements Exception {
  BellProblem(this.words);
  final String words;
  @override
  String toString() => words;
}

sealed class BAct {
  const BAct();
}

class ScheduleCreate extends BAct {
  const ScheduleCreate(this.id, this.name, {this.base, this.days});
  final String id, name;
  final String? base;
  final int? days;
}

class ScheduleRename extends BAct {
  const ScheduleRename(this.id, this.name);
  final String id, name;
}

class ScheduleDays extends BAct {
  const ScheduleDays(this.id, this.days);
  final String id;
  final int days;
}

class ScheduleDelete extends BAct {
  const ScheduleDelete(this.id);
  final String id;
}

class PeriodCreate extends BAct {
  const PeriodCreate(this.id, this.schedule, this.name, this.kind, this.starts, this.ends, this.position);
  final String id, schedule, name;
  final int kind, starts, ends, position;
}

class PeriodEdit extends BAct {
  const PeriodEdit(this.id, {this.name, this.kind, this.starts, this.ends});
  final String id;
  final String? name;
  final int? kind, starts, ends;
}

class PeriodDelete extends BAct {
  const PeriodDelete(this.id);
  final String id;
}

class ClassSchedule extends BAct {
  const ClassSchedule(this.stream, this.schedule);
  final String stream, schedule;
}

/// The school's bell tables as the plan sees them, with the server's rules in [apply].
class BTables {
  /// Schedules, periods and classes (classes in school order: grade, then name).
  final schedules = <String, BSchedule>{};
  final periods = <String, BPeriod>{};
  final streams = <String, BStream>{};

  /// Periods some lesson of any timetable sits in.
  final used = <String>{};

  /// Lessons of draft and published timetables: the weekday and the period.
  final live = <({int day, String period})>[];

  BTables clone() {
    final t = BTables();
    for (final e in schedules.entries) {
      t.schedules[e.key] = e.value.copy();
    }
    for (final e in periods.entries) {
      t.periods[e.key] = e.value.copy();
    }
    for (final e in streams.entries) {
      t.streams[e.key] = e.value.copy();
    }
    t.used.addAll(used);
    t.live.addAll(live);
    return t;
  }

  List<BPeriod> periodsOf(String sid) => periods.values.where((p) => p.schedule == sid).toList()..sort((a, b) => a.position.compareTo(b.position));
  List<BSchedule> variantsOf(String sid) => schedules.values.where((s) => s.base == sid).toList();
  List<BStream> openUsers(String sid) => streams.values.where((s) => !s.closed && s.schedule == sid).toList();

  /// The week a full schedule stands for (stand-ins on their days); null for none, or for a stand-in.
  BWeek? weekOf(String? sid) {
    final s = sid == null ? null : schedules[sid];
    if (s == null || s.base != null) return null;
    final full = BDay.fromRows(periodsOf(s.id));
    final days = List<BDay>.filled(7, full);
    for (final v in variantsOf(s.id)) {
      final d = BDay.fromRows(periodsOf(v.id));
      for (var i = 0; i < 7; i++) {
        if ((v.days ?? 0) & (1 << i) != 0) days[i] = d;
      }
    }
    return BWeek(days);
  }

  /// Whether a lesson of a timetable sits in the period the schedule it follows has for that day.
  bool slotFits(({int day, String period}) l) {
    final p = periods[l.period];
    final s = p == null ? null : schedules[p.schedule];
    if (s == null) return false;
    if (s.base != null) return ((s.days ?? 0) >> (l.day - 1)) & 1 == 1;
    return !variantsOf(s.id).any((v) => ((v.days ?? 0) >> (l.day - 1)) & 1 == 1);
  }

  /// The server's rules. Throws [BellRefused] where the server would answer with an error.
  void apply(BAct a) {
    switch (a) {
      case ScheduleCreate():
        final name = a.name.trim();
        if (name.isEmpty || name.length > 60) throw BellRefused('name_invalid');
        if (schedules.containsKey(a.id)) throw BellRefused('exists');
        if (schedules.values.any((s) => s.name == name)) throw BellRefused('name_taken');
        if (a.base == null) {
          if (a.days != null && a.days != 0) throw BellRefused('days_without_base');
        } else {
          final b = schedules[a.base];
          if (b == null) throw BellRefused('not_found');
          if (b.base != null) throw BellRefused('base_is_variant');
          final d = a.days ?? 0;
          if (d < 1 || d > 127) throw BellRefused('days_invalid');
          if (variantsOf(b.id).any((v) => (v.days ?? 0) & d != 0)) throw BellRefused('day_taken');
        }
        schedules[a.id] = BSchedule(a.id, name, base: a.base, days: a.base == null ? null : a.days);
      case ScheduleRename():
        final s = schedules[a.id] ?? (throw BellRefused('not_found'));
        final name = a.name.trim();
        if (name.isEmpty || name.length > 60) throw BellRefused('name_invalid');
        if (schedules.values.any((x) => x.id != a.id && x.name == name)) throw BellRefused('name_taken');
        s.name = name;
      case ScheduleDays():
        final s = schedules[a.id] ?? (throw BellRefused('not_found'));
        if (s.base == null) throw BellRefused('not_a_variant');
        if (a.days < 1 || a.days > 127) throw BellRefused('days_invalid');
        if (variantsOf(s.base!).any((v) => v.id != s.id && (v.days ?? 0) & a.days != 0)) throw BellRefused('day_taken');
        final mine = {for (final p in periodsOf(s.id)) p.id}, bases = {for (final p in periodsOf(s.base!)) p.id};
        for (final l in live) {
          final inMine = mine.contains(l.period);
          if (inMine ? (a.days >> (l.day - 1)) & 1 == 0 : bases.contains(l.period) && (a.days >> (l.day - 1)) & 1 == 1) throw BellRefused('day_in_use');
        }
        s.days = a.days;
      case ScheduleDelete():
        final s = schedules[a.id] ?? (throw BellRefused('not_found'));
        if (streams.values.any((x) => x.schedule == s.id) || variantsOf(s.id).isNotEmpty) throw BellRefused('schedule_in_use');
        final ps = periodsOf(s.id);
        if (ps.any((p) => used.contains(p.id))) throw BellRefused('period_in_use');
        for (final p in ps) {
          periods.remove(p.id);
        }
        schedules.remove(s.id);
      case PeriodCreate():
        if (!schedules.containsKey(a.schedule)) throw BellRefused('not_found');
        if (periods.containsKey(a.id)) throw BellRefused('exists');
        final name = a.name.trim();
        if (name.isEmpty || name.length > 60) throw BellRefused('name_invalid');
        if (a.starts < 0 || a.starts > 1439 || a.ends < 1 || a.ends > 1440 || a.ends <= a.starts) throw BellRefused('times_invalid');
        if (a.kind < 0 || a.kind > 3) throw BellRefused('kind_invalid');
        if (periods.values.any((p) => p.schedule == a.schedule && p.position == a.position)) throw BellRefused('position_taken');
        periods[a.id] = BPeriod(a.id, a.schedule, name, a.kind, a.starts, a.ends, a.position);
      case PeriodEdit():
        final p = periods[a.id] ?? (throw BellRefused('not_found'));
        final st = a.starts ?? p.starts, en = a.ends ?? p.ends;
        if (st < 0 || st > 1439 || en < 1 || en > 1440 || en <= st) throw BellRefused('times_invalid');
        final k = a.kind ?? p.kind;
        if (k < 0 || k > 3) throw BellRefused('kind_invalid');
        final name = a.name?.trim() ?? p.name;
        if (name.isEmpty || name.length > 60) throw BellRefused('name_invalid');
        p
          ..name = name
          ..kind = k
          ..starts = st
          ..ends = en;
      case PeriodDelete():
        if (!periods.containsKey(a.id)) throw BellRefused('not_found');
        if (used.contains(a.id)) throw BellRefused('period_in_use');
        periods.remove(a.id);
      case ClassSchedule():
        final s = streams[a.stream] ?? (throw BellRefused('not_found'));
        final sc = schedules[a.schedule] ?? (throw BellRefused('not_found'));
        if (sc.base != null) throw BellRefused('base_is_variant');
        s.schedule = sc.id;
    }
  }
}

// ---------- weeks to schedules ----------

/// A week cut into what is stored: the full day (the one most teaching days use; on a tie the longer day) and a
/// stand-in for each other kind of day, with the days it stands in on.
({BDay full, List<({int mask, BDay day})> stands}) decompose(BWeek w, int teaching) {
  final days = teaching & 127 == 0 ? 127 : teaching & 127;
  final groups = <({BDay day, int mask, int teach})>[];
  for (var d = 1; d <= 7; d++) {
    final day = w.on(d);
    final bit = 1 << (d - 1);
    final i = groups.indexWhere((g) => g.day == day);
    final teach = days & bit != 0 ? 1 : 0;
    if (i < 0) {
      groups.add((day: day, mask: bit, teach: teach));
    } else {
      groups[i] = (day: groups[i].day, mask: groups[i].mask | bit, teach: groups[i].teach + teach);
    }
  }
  var best = 0;
  for (var i = 1; i < groups.length; i++) {
    final a = groups[i], b = groups[best];
    if (a.teach > b.teach || (a.teach == b.teach && a.day.span > b.day.span)) best = i;
  }
  return (
    full: groups[best].day,
    stands: [
      for (var i = 0; i < groups.length; i++)
        if (i != best) (mask: groups[i].mask, day: groups[i].day),
    ],
  );
}

/// "Fri", "Mon, Tue", "Mon to Wed".
String shortDays(int mask) {
  final ds = [
    for (var d = 1; d <= 7; d++)
      if (mask & (1 << (d - 1)) != 0) d,
  ];
  final parts = <String>[];
  var i = 0;
  while (i < ds.length) {
    var j = i;
    while (j + 1 < ds.length && ds[j + 1] == ds[j] + 1) {
      j++;
    }
    parts.add(j - i >= 2 ? '${dayShort[ds[i] - 1]} to ${dayShort[ds[j] - 1]}' : [for (var k = i; k <= j; k++) dayShort[ds[k] - 1]].join(', '));
    i = j + 1;
  }
  return parts.join(', ');
}

/// A class and the week it should have, with the name a schedule made for it gets (its grade's or its own).
class ClassWant {
  const ClassWant(this.stream, this.week, this.label);
  final String stream;
  final BWeek week;
  final String label;
}

class BellPlan {
  BellPlan(this.actions, this.after);
  final List<BAct> actions;
  final BTables after;
}

class _Unsafe implements Exception {}

/// The actions that give every class in [wants] its week. [start] is not changed. Throws [BellProblem] for a
/// week that cannot be saved.
///
/// [may] says what the person may do besides making things and moving classes: 'delete' (periods and schedules),
/// 'days' (the days of a stand-in), 'rename' (a stand-in whose days changed). Null: everything. What is not allowed is
/// done another way (a new schedule) or left out (a name that is no longer right).
BellPlan planBells(BTables start, List<ClassWant> wants, {required int teaching, required String Function() newId, Set<String>? may}) {
  for (final w in wants) {
    final p = weekProblem(w.week, teaching);
    if (p != null) throw BellProblem(p);
  }
  final pl = _Planner(start.clone(), teaching, newId, may);
  final ids = {for (final w in wants) w.stream};
  final byId = {for (final w in wants) w.stream: w};
  for (final id in start.streams.keys) {
    final w = byId[id];
    if (w != null) pl.one(w, ids);
  }
  return BellPlan(pl.acts, pl.t);
}

class _Planner {
  _Planner(this.t, this.teaching, this.newId, this.may);
  BTables t;
  final int teaching;
  final String Function() newId;
  final Set<String>? may;
  final acts = <BAct>[];

  bool allowed(String what) => may == null || may!.contains(what);

  void emit(BAct a) {
    if (((a is PeriodDelete || a is ScheduleDelete) && !allowed('delete')) || (a is ScheduleDays && !allowed('days'))) throw _Unsafe();
    t.apply(a);
    acts.add(a);
  }

  String uniqueName(String base) {
    final names = {for (final s in t.schedules.values) s.name};
    var b = base.trim();
    if (b.length > 60) b = b.substring(0, 60).trim();
    if (!names.contains(b)) return b;
    for (var n = 2;; n++) {
      final suffix = ' $n';
      final c = '${b.length + suffix.length > 60 ? b.substring(0, 60 - suffix.length).trim() : b}$suffix';
      if (!names.contains(c)) return c;
    }
  }

  void one(ClassWant w, Set<String> wanted) {
    final c = t.streams[w.stream]!;
    final cur = c.schedule;
    if (cur != null && t.weekOf(cur) == w.week) return;
    final users = cur == null ? <BStream>[] : t.openUsers(cur);
    final first = users.isNotEmpty && users.first.id == c.id;
    // the first class of a shared schedule takes the ones that only follow it along
    final movers = first ? [c, ...users.skip(1).where((x) => !wanted.contains(x.id))] : [c];
    final other = _sharedWith(w.week, cur);
    if (other != null) {
      for (final m in movers) {
        if (m.schedule != other) emit(ClassSchedule(m.id, other));
      }
      _tidy(cur);
      return;
    }
    if (cur != null && first && _tryInPlace(cur, w.week)) return;
    final n = _create(w.label, w.week);
    for (final m in movers) {
      emit(ClassSchedule(m.id, n));
    }
    _tidy(cur);
  }

  /// A full schedule some open class follows that has exactly this week.
  String? _sharedWith(BWeek week, String? not) {
    for (final s in t.streams.values) {
      final sc = s.schedule;
      if (s.closed || sc == null || sc == not) continue;
      if (t.weekOf(sc) == week) return sc;
    }
    return null;
  }

  String _create(String label, BWeek week) {
    final d = decompose(week, teaching);
    final name = uniqueName(label);
    final id = newId();
    emit(ScheduleCreate(id, name));
    _newPeriods(id, d.full);
    for (final s in d.stands) {
      _newStand(id, name, s.mask, s.day);
    }
    return id;
  }

  void _newStand(String base, String baseName, int mask, BDay day) {
    final vid = newId();
    emit(ScheduleCreate(vid, uniqueName('$baseName · ${shortDays(mask)}'), base: base, days: mask));
    _newPeriods(vid, day);
  }

  void _newPeriods(String sid, BDay day, [int from = 1]) {
    for (var i = 0; i < day.times.length; i++) {
      final p = day.times[i];
      emit(PeriodCreate(newId(), sid, p.name, p.kind, p.starts, p.ends, from + i));
    }
  }

  /// Makes the schedule hold [day]: edits in place, adds after the last position, removes from the end.
  void _periods(String sid, BDay day) {
    final rows = t.periodsOf(sid);
    final want = day.times;
    for (var i = 0; i < min(rows.length, want.length); i++) {
      final r = rows[i], w = want[i];
      if (r.name == w.name && r.kind == w.kind && r.starts == w.starts && r.ends == w.ends) continue;
      if (t.used.contains(r.id) && r.kind == kLesson && w.kind != kLesson) throw _Unsafe();
      emit(PeriodEdit(r.id, name: r.name == w.name ? null : w.name, kind: r.kind == w.kind ? null : w.kind, starts: r.starts == w.starts ? null : w.starts, ends: r.ends == w.ends ? null : w.ends));
    }
    for (var i = rows.length - 1; i >= want.length; i--) {
      emit(PeriodDelete(rows[i].id));
    }
    if (want.length > rows.length) {
      final last = rows.isEmpty ? 0 : rows.last.position;
      for (var i = rows.length; i < want.length; i++) {
        final w = want[i];
        emit(PeriodCreate(newId(), sid, w.name, w.kind, w.starts, w.ends, last + 1 + i - rows.length));
      }
    }
  }

  /// Changes [sid] to the week when no timetable can come to harm; false (nothing changed) when not.
  bool _tryInPlace(String sid, BWeek week) {
    final sub = _Planner(t.clone(), teaching, newId, may);
    final fitBefore = [for (final l in t.live) t.slotFits(l)];
    try {
      sub._inPlace(sid, week);
    } on _Unsafe {
      return false;
    } on BellRefused {
      return false;
    }
    for (var i = 0; i < t.live.length; i++) {
      if (fitBefore[i] && !sub.t.slotFits(t.live[i])) return false;
    }
    t = sub.t;
    acts.addAll(sub.acts);
    return true;
  }

  void _inPlace(String sid, BWeek week) {
    final d = decompose(week, teaching);
    final base = t.schedules[sid]!;
    final olds = t.variantsOf(sid);
    // which stand-in becomes which: same days and same day best, then the same days, the same day, a shared day
    final pairs = <({int score, int o, int n})>[];
    for (var o = 0; o < olds.length; o++) {
      final oldDay = BDay.fromRows(t.periodsOf(olds[o].id));
      for (var n = 0; n < d.stands.length; n++) {
        final sameMask = olds[o].days == d.stands[n].mask, sameDay = oldDay == d.stands[n].day;
        final score = sameMask && sameDay ? 4 : (sameMask ? 3 : (sameDay ? 2 : ((olds[o].days ?? 0) & d.stands[n].mask != 0 ? 1 : 0)));
        pairs.add((score: score, o: o, n: n));
      }
    }
    pairs.sort((a, b) => b.score != a.score ? b.score.compareTo(a.score) : (a.o != b.o ? a.o.compareTo(b.o) : a.n.compareTo(b.n)));
    final oldFor = <int, int>{}, newFor = <int, int>{};
    for (final p in pairs) {
      if (oldFor.containsKey(p.o) || newFor.containsKey(p.n)) continue;
      oldFor[p.o] = p.n;
      newFor[p.n] = p.o;
    }
    for (var o = 0; o < olds.length; o++) {
      if (!oldFor.containsKey(o)) emit(ScheduleDelete(olds[o].id));
    }
    // the days of the kept stand-ins, in an order the server accepts
    final pending = [
      for (final e in oldFor.entries)
        if (olds[e.key].days != d.stands[e.value].mask) e,
    ];
    while (pending.isNotEmpty) {
      final i = pending.indexWhere((e) {
        final mask = d.stands[e.value].mask;
        return !t.variantsOf(sid).any((v) => v.id != olds[e.key].id && (v.days ?? 0) & mask != 0);
      });
      if (i < 0) throw _Unsafe();
      final e = pending.removeAt(i);
      final v = olds[e.key];
      final oldWords = '${base.name} · ${shortDays(v.days ?? 0)}';
      emit(ScheduleDays(v.id, d.stands[e.value].mask));
      if (v.name == oldWords) {
        final now = '${base.name} · ${shortDays(d.stands[e.value].mask)}';
        if (now != v.name && allowed('rename')) emit(ScheduleRename(v.id, uniqueName(now)));
      }
    }
    for (var n = 0; n < d.stands.length; n++) {
      if (!newFor.containsKey(n)) _newStand(sid, base.name, d.stands[n].mask, d.stands[n].day);
    }
    _periods(sid, d.full);
    for (final e in oldFor.entries) {
      _periods(olds[e.key].id, d.stands[e.value].day);
    }
  }

  /// A schedule no class follows any more goes, with its stand-ins, unless a lesson sits in one of its periods.
  void _tidy(String? sid) {
    if (sid == null || !allowed('delete')) return;
    final s = t.schedules[sid];
    if (s == null || s.base != null) return;
    if (t.streams.values.any((x) => x.schedule == sid)) return;
    final vs = t.variantsOf(sid);
    if ([sid, for (final v in vs) v.id].any((id) => t.periodsOf(id).any((p) => t.used.contains(p.id)))) return;
    for (final v in vs) {
      emit(ScheduleDelete(v.id));
    }
    emit(ScheduleDelete(sid));
  }
}

// ---------- words ----------

/// "Grades 2 to 6 follow these times", "Grade 3 follows these times", "Grades 2, 4 and 6 follow these times".
/// [names] are the grades in school order; [all] every grade in school order, to tell a run from a list.
String followWords(List<String> names, List<String> all) {
  if (names.isEmpty) return '';
  if (names.length == 1) return '${names.first} follows these times.';
  final shared = _commonWord(names);
  String short(String n) => shared == null ? n : n.substring(shared.length + 1);
  String lead(String s) => shared == null ? s : '${shared}s $s';
  final idx = [for (final n in names) all.indexOf(n)];
  final run = !idx.contains(-1) && [for (var i = 1; i < idx.length; i++) idx[i] - idx[i - 1]].every((x) => x == 1);
  if (run && names.length >= 3) return '${lead('${short(names.first)} to ${short(names.last)}')} follow these times.';
  final parts = [for (final n in names) short(n)];
  final list = '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
  return '${shared == null ? list : lead(list)} follow these times.';
}

String? _commonWord(List<String> names) {
  final w = names.first.split(' ');
  if (w.length < 2) return null;
  final head = w.first;
  return names.every((n) => n.startsWith('$head ') && n.length > head.length + 1) ? head : null;
}

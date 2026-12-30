// Timetable solver, run on the device (phone or PC); the school only checks the draft for clashes.
// Pure Dart: no Flutter, no database. Given the classes with their bell periods, who teaches what
// (allocations) and, optionally, lessons to keep where they are, it places every lesson so that:
//   * a teacher is never in two places at once (periods of different bell schedules clash when
//     their times overlap),
//   * a class has one lesson per period,
//   * an allocation never gets more than its weekly lessons,
//   * double lessons take two lesson periods in a row (next positions), with no break or lunch between them; the
//     time between the two (a gap in the bell times) is theirs too, as the school checks a double from its first
//     start to its last end,
//   * a teacher gets no lesson at a time they are away (TtAway: a day, or part of one, by clock time),
//   * rules that must hold (TtLimit strong): a teacher's or subject's lessons never at some times, or
//     only at some times (several "only" rules for the same lesson add up: any of their times will do).
// Rules marked "try" (TtLimit not strong) are a soft goal: broken only when nothing else fits.
// Softer goals, traded against each other in one cost: a subject at most once a day (a double counts
// once), no teacher overloaded on one day or waiting long between lessons, heavy subjects not last.
//
// How: hardest lessons first (doubles, busy teachers, full classes), each to its cheapest free
// period; a lesson with no free period moves the one or two lessons in its way back to the queue
// (an ejection chain, bounded). Several such starts with different random orders, the best kept,
// then a local search (move one lesson, or swap two lessons of a class) with simulated annealing.
// The same input and seed give the same result, unless the time budget cuts the work short.

import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

/// One bell period of a class's schedule. Only `kind` 0 (lesson) periods take lessons.
class TtPeriod {
  const TtPeriod(this.id, {this.kind = 0, required this.position, this.starts = 0, this.ends = 0});
  final String id;
  final int kind;
  final int position;

  /// Minutes after midnight; used to find clashes between different bell schedules.
  final int starts;
  final int ends;
}

/// A class with its bell periods (any order; sorted by position here). `byDay` holds the periods
/// of a stand-in schedule for the weekdays it covers (1 = Monday), such as a short Friday: on those
/// days the class's lessons go in those periods instead.
class TtStream {
  const TtStream(this.id, this.periods, {this.byDay = const {}});
  final String id;
  final List<TtPeriod> periods;
  final Map<int, List<TtPeriod>> byDay;

  List<TtPeriod> on(int weekday) => byDay[weekday] ?? periods;
}

/// A teacher teaches a subject to a class `weekly` lessons a week, `doubles` of them as doubles.
class TtAllocation {
  const TtAllocation({required this.id, required this.stream, required this.subject, required this.teacher, required this.weekly, this.doubles = 0, this.heavy = false});
  final String id;
  final String stream;
  final String subject;
  final String teacher;
  final int weekly;
  final int doubles;

  /// A demanding subject (Maths, sciences): better not in the last lesson of the day.
  final bool heavy;
}

/// A lesson in the week: `period` is the first period, `span` 2 for a double.
class TtPlacement {
  const TtPlacement({required this.stream, required this.day, required this.period, required this.span, required this.allocation, this.kept = false});
  final String stream;
  final int day;
  final String period;
  final int span;
  final String allocation;

  /// Kept from the timetable it was asked to keep (not moved).
  final bool kept;
}

/// A teacher is away on `day` (1 = Monday) from `from` to `to` (minutes after midnight; the whole
/// day by default): no lesson of theirs overlaps that time.
class TtAway {
  const TtAway({required this.teacher, required this.day, this.from = 0, this.to = 1440});
  final String teacher;
  final int day;
  final int from;
  final int to;
}

/// A timetable rule (the school's `limits`), already narrowed to the allocations it covers: a
/// teacher's rule covers all their allocations, a subject's those of the subject (in a grade or a
/// class when narrowed). `never` true: no lesson at these times; false: lessons only at these times.
/// `positions` are bell period positions (null = the whole day). `strong` false = try to keep it.
class TtLimit {
  const TtLimit({required this.allocations, required this.never, required this.days, this.positions, this.byDay = const {}, this.strong = true, this.words = 'a rule'});
  final Set<String> allocations;
  final bool never;

  /// Weekdays, 1 = Monday.
  final Set<int> days;
  final Set<int>? positions;

  /// The rule's own times on a weekday, where they differ from [positions] (null = the whole day).
  final Map<int, Set<int>?> byDay;
  final bool strong;

  /// The rule in plain words, for "why it found no place".
  final String words;

  bool covers(int day, int position) {
    if (!days.contains(day)) return false;
    final ps = byDay.containsKey(day) ? byDay[day] : positions;
    return ps == null || ps.contains(position);
  }
}

enum TtReason { noBellTimes, noDoubleRoom, classFull, teacherFull, noCommonFree, rules }

/// A lesson that found no place, and why in plain words.
class TtUnplaced {
  const TtUnplaced({required this.allocation, required this.stream, required this.span, required this.reason, required this.words});
  final String allocation;
  final String stream;
  final int span;
  final TtReason reason;
  final String words;
}

class TtInput {
  const TtInput({
    required this.streams,
    required this.allocations,
    this.days = const [1, 2, 3, 4, 5],
    this.keep = const [],
    this.away = const [],
    this.limits = const [],
    this.load = 0,
    this.lessons = 0,
    this.seed = 1,
    this.budgetMs = 2000,
    this.restarts = 6,
    this.steps = 0,
  });
  final List<TtStream> streams;
  final List<TtAllocation> allocations;

  /// Teaching days, 1 = Monday.
  final List<int> days;

  /// Lessons to keep where they are (e.g. from the published timetable).
  final List<TtPlacement> keep;

  /// Times teachers are away.
  final List<TtAway> away;

  /// Rules for when lessons may go.
  final List<TtLimit> limits;

  /// Most lessons a teacher gives in a day, and most a class has in a day (a double counts 2); 0 = no limit.
  final int load;
  final int lessons;
  final int seed;

  /// Wall-clock limit for all the work. Within it, results depend only on the seed.
  final int budgetMs;
  final int restarts;

  /// Local search steps; 0 = chosen from the size of the problem.
  final int steps;
}

class TtResult {
  const TtResult({
    required this.placements,
    required this.unplaced,
    required this.score,
    required this.lessons,
    required this.placed,
    required this.repeats,
    required this.millis,
    required this.seed,
  });
  final List<TtPlacement> placements;
  final List<TtUnplaced> unplaced;

  /// Soft cost of the placed lessons: lower is better (0 = every goal met).
  final int score;

  /// Lessons asked for (a double counts 2) and placed.
  final int lessons;
  final int placed;

  /// Times a subject comes twice (or more) in one class on one day, doubles counted once.
  final int repeats;
  final int millis;
  final int seed;
}

/// Runs [solve] off the UI isolate.
Future<TtResult> solveInBackground(TtInput input) => Isolate.run(() => solve(input));

TtResult solve(TtInput input) => _Solver(input).run();

// ---------------------------------------------------------------------------------------------

const _unplacedCost = 1000;

/// Each period of a lesson that breaks a "try" rule.
const _softCost = 20;

/// In an allocation's rule cells: a rule that must hold forbids this period.
const _hard = 255;

/// In a teacher's cells: away at that time.
const _away = -2;

/// What [_Solver._blockers] returns when the teacher is away: too many to move, so never tried.
const _cannot = [-1, -1, -1];

class _Unit {
  _Unit(this.alloc, this.stream, this.teacher, this.span, this.heavy);
  final int alloc;
  final int stream;
  final int teacher;
  final int span;
  final bool heavy;
  int day = -1;
  int start = -1;
  bool locked = false;
  int tabu = -1;
}

class _Solver {
  _Solver(this.input) : rng = Random(input.seed);
  final TtInput input;
  Random rng;
  final watch = Stopwatch();

  late final int nDays = input.days.length;
  // streams
  final streamIds = <String>[];
  final streamIndex = <String, int>{};
  // per stream, then per day (a stand-in schedule can change a day's periods), by position
  final periods = <List<List<TtPeriod>>>[];
  final gp = <List<Int32List>>[]; // stream, day: local period -> global period
  final starts1 = <List<List<int>>>[];
  final starts2 = <List<List<int>>>[];
  final lastLesson = <List<int>>[];
  final lens = <int>[]; // stream: L = most periods on any day
  final cells = <Int32List>[]; // stream: day * L + local -> unit
  // lessons per teacher / stream and day (a double counts 2), for the daily limits
  late final Int32List teacherLessons;
  late final Int32List streamLessons;
  // global periods
  final gIndex = <String, int>{};
  final gStarts = <int>[];
  final gEnds = <int>[];
  late final List<List<int>> conflicts;

  /// A double over a gap in the bell times (or over periods that overlap): first global period * G + second -> the other
  /// global periods that fall between their first start and last end. The teacher is busy in those too.
  final gapOf = <int, List<int>>{};
  // teachers
  final teacherIndex = <String, int>{};
  final teacherAt = <Int32List>[]; // teacher: day * G + global -> unit
  final teacherLoad = <int>[];
  late final List<int> teacherCap;
  late final List<List<int>> teacherDay; // teacher * D + day -> units
  // allocations
  late final Int32List allocDay; // alloc * D + day -> units placed
  // rules: per allocation, null when no rule covers it; else day * L + local -> _hard, or "try" rules broken
  late final List<Uint8List?> ruleCells;
  late final List<List<TtLimit>> allocRules;
  final units = <_Unit>[];
  int iter = 0;

  int get nG => gStarts.length;

  void _setup() {
    for (final s in input.streams) {
      if (streamIndex.containsKey(s.id)) continue;
      final si = streamIds.length;
      streamIds.add(s.id);
      streamIndex[s.id] = si;
      final byDay = <List<TtPeriod>>[], gs = <Int32List>[], s1 = <List<int>>[], s2 = <List<int>>[], last = <int>[];
      for (var d = 0; d < nDays; d++) {
        final ps = [...s.on(input.days[d])]..sort((a, b) => a.position.compareTo(b.position));
        byDay.add(ps);
        final g = Int32List(ps.length);
        for (var i = 0; i < ps.length; i++) {
          g[i] = gIndex.putIfAbsent(ps[i].id, () {
            gStarts.add(ps[i].starts);
            gEnds.add(ps[i].ends);
            return gStarts.length - 1;
          });
        }
        gs.add(g);
        s1.add([
          for (var i = 0; i < ps.length; i++)
            if (ps[i].kind == 0) i,
        ]);
        s2.add([
          for (var i = 0; i + 1 < ps.length; i++)
            if (ps[i].kind == 0 && ps[i + 1].kind == 0 && ps[i + 1].position == ps[i].position + 1) i,
        ]);
        last.add(s1.last.isEmpty ? -1 : s1.last.last);
      }
      periods.add(byDay);
      gp.add(gs);
      starts1.add(s1);
      starts2.add(s2);
      lastLesson.add(last);
      final L = byDay.fold(0, (m, ps) => max(m, ps.length));
      lens.add(L);
      cells.add(Int32List(nDays * L)..fillRange(0, nDays * L, -1));
    }
    streamLessons = Int32List(streamIds.length * nDays);
    conflicts = [
      for (var a = 0; a < nG; a++)
        gEnds[a] <= gStarts[a]
            ? [a]
            : [
                for (var b = 0; b < nG; b++)
                  if (b == a || (gEnds[b] > gStarts[b] && gStarts[a] < gEnds[b] && gStarts[b] < gEnds[a])) b,
              ],
    ];
    for (var si = 0; si < streamIds.length; si++) {
      for (var d = 0; d < nDays; d++) {
        for (final i in starts2[si][d]) {
          final a = gp[si][d][i], b = gp[si][d][i + 1], key = a * nG + b;
          if (gapOf.containsKey(key)) continue;
          final from = min(gStarts[a], gStarts[b]), to = max(gEnds[a], gEnds[b]);
          final extra = [
            for (var q = 0; q < nG; q++)
              if (q != a && q != b && gEnds[q] > gStarts[q] && gStarts[q] < to && from < gEnds[q] && !conflicts[a].contains(q) && !conflicts[b].contains(q)) q,
          ];
          gapOf[key] = extra;
        }
      }
    }
    allocDay = Int32List(input.allocations.length * nDays);
    for (var ai = 0; ai < input.allocations.length; ai++) {
      final a = input.allocations[ai];
      final ti = teacherIndex.putIfAbsent(a.teacher, () {
        teacherAt.add(Int32List(nDays * nG)..fillRange(0, nDays * nG, -1));
        teacherLoad.add(0);
        return teacherAt.length - 1;
      });
      final si = streamIndex[a.stream] ?? -1;
      final weekly = max(0, a.weekly);
      final doubles = min(max(0, a.doubles), weekly ~/ 2);
      teacherLoad[ti] += weekly;
      for (var k = 0; k < doubles; k++) {
        units.add(_Unit(ai, si, ti, 2, a.heavy));
      }
      for (var k = 0; k < weekly - 2 * doubles; k++) {
        units.add(_Unit(ai, si, ti, 1, a.heavy));
      }
    }
    teacherCap = [for (final l in teacherLoad) (l / max(1, nDays)).ceil() + 1];
    // away: the teacher's cells hold _away, which no lesson can take or move
    for (final w in input.away) {
      final ti = teacherIndex[w.teacher], d = input.days.indexOf(w.day);
      if (ti == null || d < 0) continue;
      for (var g = 0; g < nG; g++) {
        if (gStarts[g] < w.to && w.from < max(gEnds[g], gStarts[g] + 1) && teacherAt[ti][d * nG + g] == -1) teacherAt[ti][d * nG + g] = _away;
      }
    }
    teacherDay = [for (var i = 0; i < teacherAt.length * nDays; i++) <int>[]];
    teacherLessons = Int32List(teacherAt.length * nDays);
    _setupRules();
    // lessons to keep: each takes one unit of its allocation with the same span
    final allocIndex = {for (var i = 0; i < input.allocations.length; i++) input.allocations[i].id: i};
    for (final k in input.keep) {
      final ai = allocIndex[k.allocation];
      final d = input.days.indexOf(k.day);
      if (ai == null || d < 0) continue;
      final u = units.indexWhere((x) => x.alloc == ai && x.span == k.span && !x.locked);
      if (u < 0) continue;
      final unit = units[u];
      if (unit.stream < 0) continue;
      final li = periods[unit.stream][d].indexWhere((p) => p.id == k.period);
      if (li < 0 || !(unit.span == 1 ? starts1 : starts2)[unit.stream][d].contains(li)) continue;
      if (!_free(u, d, li)) continue;
      _place(u, d, li);
      unit.locked = true;
    }
  }

  void _setupRules() {
    allocRules = [
      for (final a in input.allocations)
        [
          for (final l in input.limits)
            if (l.allocations.contains(a.id)) l,
        ],
    ];
    ruleCells = List<Uint8List?>.filled(input.allocations.length, null);
    for (var ai = 0; ai < input.allocations.length; ai++) {
      final rules = allocRules[ai];
      final si = streamIndex[input.allocations[ai].stream];
      if (rules.isEmpty || si == null) continue;
      final L = lens[si];
      final out = Uint8List(nDays * L);
      for (var d = 0; d < nDays; d++) {
        final day = input.days[d], ps = periods[si][d];
        for (var li = 0; li < ps.length; li++) {
          final pos = ps[li].position;
          out[d * L + li] = _cellRule(rules, true, day, pos) ? _hard : (_cellRule(rules, false, day, pos) ? 1 : 0);
        }
      }
      ruleCells[ai] = out;
    }
  }

  /// Whether the rules of one strength forbid (strong) or dislike (try) a period: inside a "never"
  /// rule, or outside every "only" rule of that strength.
  static bool _cellRule(List<TtLimit> rules, bool strong, int day, int pos) {
    var anyOnly = false, inOnly = false;
    for (final r in rules) {
      if (r.strong != strong) continue;
      if (r.never) {
        if (r.covers(day, pos)) return true;
      } else {
        anyOnly = true;
        if (r.covers(day, pos)) inOnly = true;
      }
    }
    return anyOnly && !inOnly;
  }

  /// A rule that must hold forbids `u` at (d, li).
  bool _ruled(int u, int d, int li) {
    final x = units[u];
    final rc = ruleCells[x.alloc];
    if (rc == null) return false;
    final L = _len(x.stream);
    for (var k = 0; k < x.span; k++) {
      if (rc[d * L + li + k] == _hard) return true;
    }
    return false;
  }

  int _len(int si) => lens[si];

  /// Placing `u` on day `d` would go over a daily limit (counting `u` once if it is there already).
  bool _overDaily(int u, int d) {
    final x = units[u];
    final mine = x.day == d ? x.span : 0;
    if (input.load > 0 && teacherLessons[x.teacher * nDays + d] - mine + x.span > input.load) return true;
    if (input.lessons > 0 && streamLessons[x.stream * nDays + d] - mine + x.span > input.lessons) return true;
    return false;
  }

  bool _free(int u, int d, int li) {
    if (_ruled(u, d, li) || _overDaily(u, d)) return false;
    final x = units[u];
    final c = cells[x.stream], L = _len(x.stream), g = gp[x.stream][d], t = teacherAt[x.teacher];
    for (var k = 0; k < x.span; k++) {
      final o = c[d * L + li + k];
      if (o >= 0 && o != u) return false;
      for (final q in conflicts[g[li + k]]) {
        final o2 = t[d * nG + q];
        if (o2 == _away || (o2 >= 0 && o2 != u)) return false;
      }
    }
    for (final q in _between(x, g, li)) {
      final o2 = t[d * nG + q];
      if (o2 == _away || (o2 >= 0 && o2 != u)) return false;
    }
    return true;
  }

  /// The other global periods a double at `li` covers between its two lessons (none for a single or a double with no gap).
  List<int> _between(_Unit x, Int32List g, int li) => x.span == 2 && gapOf.isNotEmpty ? (gapOf[g[li] * nG + g[li + 1]] ?? const []) : const [];

  /// Lessons in the way of placing `u` at (d, li).
  List<int> _blockers(int u, int d, int li) {
    if (_ruled(u, d, li) || _overDaily(u, d)) return _cannot;
    final x = units[u];
    final c = cells[x.stream], L = _len(x.stream), g = gp[x.stream][d], t = teacherAt[x.teacher];
    final out = <int>[];
    for (var k = 0; k < x.span; k++) {
      final o = c[d * L + li + k];
      if (o >= 0 && o != u && !out.contains(o)) out.add(o);
      for (final q in conflicts[g[li + k]]) {
        final o2 = t[d * nG + q];
        if (o2 == _away) return _cannot;
        if (o2 >= 0 && o2 != u && !out.contains(o2)) out.add(o2);
      }
    }
    for (final q in _between(x, g, li)) {
      final o2 = t[d * nG + q];
      if (o2 == _away) return _cannot;
      if (o2 >= 0 && o2 != u && !out.contains(o2)) out.add(o2);
    }
    return out;
  }

  void _place(int u, int d, int li) {
    final x = units[u];
    final c = cells[x.stream], L = _len(x.stream), g = gp[x.stream][d], t = teacherAt[x.teacher];
    for (var k = 0; k < x.span; k++) {
      c[d * L + li + k] = u;
      t[d * nG + g[li + k]] = u;
    }
    for (final q in _between(x, g, li)) {
      t[d * nG + q] = u;
    }
    x.day = d;
    x.start = li;
    teacherLessons[x.teacher * nDays + d] += x.span;
    streamLessons[x.stream * nDays + d] += x.span;
    allocDay[x.alloc * nDays + d]++;
    teacherDay[x.teacher * nDays + d].add(u);
  }

  void _remove(int u) {
    final x = units[u];
    final d = x.day, li = x.start;
    if (d < 0) return;
    final c = cells[x.stream], L = _len(x.stream), g = gp[x.stream][d], t = teacherAt[x.teacher];
    for (var k = 0; k < x.span; k++) {
      c[d * L + li + k] = -1;
      t[d * nG + g[li + k]] = -1;
    }
    for (final q in _between(x, g, li)) {
      if (t[d * nG + q] == u) t[d * nG + q] = -1;
    }
    teacherLessons[x.teacher * nDays + d] -= x.span;
    streamLessons[x.stream * nDays + d] -= x.span;
    allocDay[x.alloc * nDays + d]--;
    teacherDay[x.teacher * nDays + d].remove(u);
    x.day = -1;
    x.start = -1;
  }

  // ---------- cost ----------

  int _allocDayCost(int ai, int d) {
    final c = allocDay[ai * nDays + d];
    return c > 1 ? 8 * (c - 1) * (c - 1) : 0;
  }

  int _teacherDayCost(int ti, int d) {
    final us = teacherDay[ti * nDays + d];
    if (us.isEmpty) return 0;
    var n = 0;
    for (final u in us) {
      n += units[u].span;
    }
    final over = n - teacherCap[ti];
    var cost = over > 0 ? 4 * over * over : 0;
    if (us.length > 1) {
      // waiting between lessons: about one point per free period
      final spans = [for (final u in us) (gStarts[gp[units[u].stream][d][units[u].start]], gEnds[gp[units[u].stream][d][units[u].start + units[u].span - 1]])]
        ..sort((a, b) => a.$1.compareTo(b.$1));
      for (var i = 1; i < spans.length; i++) {
        final gap = spans[i].$1 - spans[i - 1].$2;
        if (gap > 0) cost += gap ~/ 35;
      }
    }
    return cost;
  }

  int _unitCost(int u) {
    final x = units[u];
    if (x.day < 0) return _unplacedCost * x.span;
    var cost = x.heavy && x.start + x.span - 1 == lastLesson[x.stream][x.day] ? 3 : 0;
    final rc = ruleCells[x.alloc];
    if (rc != null) {
      final L = _len(x.stream);
      for (var k = 0; k < x.span; k++) {
        if (rc[x.day * L + x.start + k] == 1) cost += _softCost;
      }
    }
    return cost;
  }

  /// Cost of everything that `us` and days `ds` touch.
  int _around(List<int> us, List<int> ds) {
    var cost = 0;
    final seenA = <int>{}, seenT = <int>{};
    for (final u in us) {
      final x = units[u];
      cost += _unitCost(u);
      for (final d in ds) {
        if (d < 0) continue;
        if (seenA.add(x.alloc * nDays + d)) cost += _allocDayCost(x.alloc, d);
        if (seenT.add(x.teacher * nDays + d)) cost += _teacherDayCost(x.teacher, d);
      }
    }
    return cost;
  }

  int _total() {
    var cost = 0;
    for (var u = 0; u < units.length; u++) {
      cost += _unitCost(u);
    }
    for (var a = 0; a < input.allocations.length; a++) {
      for (var d = 0; d < nDays; d++) {
        cost += _allocDayCost(a, d);
      }
    }
    for (var t = 0; t < teacherAt.length; t++) {
      for (var d = 0; d < nDays; d++) {
        cost += _teacherDayCost(t, d);
      }
    }
    return cost;
  }

  int _unplacedLessons() {
    var n = 0;
    for (final x in units) {
      if (x.day < 0 && x.stream >= 0) n += x.span;
    }
    return n;
  }

  /// Where `u` can start on day `d`.
  List<int> _startsOf(int u, int d) {
    final x = units[u];
    return x.stream < 0 ? const [] : (x.span == 1 ? starts1 : starts2)[x.stream][d];
  }

  /// Lesson periods of stream `si` in the whole week.
  int _room(int si, {bool doubles = false}) {
    var n = 0;
    for (var d = 0; d < nDays; d++) {
      final k = (doubles ? starts2 : starts1)[si][d].length;
      n += input.lessons > 0 && !doubles ? min(k, input.lessons) : k;
    }
    return n;
  }

  // ---------- construction ----------

  /// Puts `u` in its cheapest free place; false when there is none.
  bool _placeBest(int u) {
    var best = -1, bestD = -1, bestL = -1;
    for (var d = 0; d < nDays; d++) {
      for (final li in _startsOf(u, d)) {
        if (!_free(u, d, li)) continue;
        final before = _around([u], [d]);
        _place(u, d, li);
        final c = (_around([u], [d]) - before) * 4 + rng.nextInt(4);
        _remove(u);
        if (best < 0 || c < best) {
          best = c;
          bestD = d;
          bestL = li;
        }
      }
    }
    if (bestD < 0) return false;
    _place(u, bestD, bestL);
    return true;
  }

  /// Places `u` by moving the fewest lessons out of its way; they go back to `queue`.
  bool _eject(int u, List<int> queue) {
    var best = -1, bestD = -1, bestL = -1;
    List<int>? bestB;
    for (var d = 0; d < nDays; d++) {
      for (final li in _startsOf(u, d)) {
        final b = _blockers(u, d, li);
        if (b.isEmpty || b.length > 2) continue;
        var ok = true, w = 0;
        for (final v in b) {
          if (units[v].locked || units[v].tabu > iter) ok = false;
          w += units[v].span;
        }
        if (!ok) continue;
        final c = w * 100 + rng.nextInt(60);
        if (best < 0 || c < best) {
          best = c;
          bestD = d;
          bestL = li;
          bestB = b;
        }
      }
    }
    if (bestB == null) return false;
    for (final v in bestB) {
      _remove(v);
      queue.add(v);
    }
    _place(u, bestD, bestL);
    units[u].tabu = iter + 8 + rng.nextInt(8);
    return true;
  }

  /// Places the queued lessons, kicking others out of the way at most `kicks` times. Returns what
  /// is left unplaced.
  List<int> _fill(List<int> queue, int kicks) {
    final left = <int>[];
    var i = 0;
    while (i < queue.length) {
      final u = queue[i++];
      iter++;
      if (units[u].day >= 0 || units[u].stream < 0) continue;
      if (_placeBest(u)) continue;
      if (kicks > 0 && _eject(u, queue)) {
        kicks--;
        continue;
      }
      left.add(u);
    }
    return left;
  }

  void _clear() {
    for (var u = 0; u < units.length; u++) {
      if (!units[u].locked) _remove(u);
      units[u].tabu = -1;
    }
  }

  List<int> _order() {
    final load = List.filled(streamIds.length, 0);
    for (final x in units) {
      if (x.stream >= 0) load[x.stream] += x.span;
    }
    final key = <int, double>{};
    final order = <int>[];
    for (var u = 0; u < units.length; u++) {
      final x = units[u];
      if (x.locked || x.stream < 0) continue;
      final room = max(1, _room(x.stream));
      // lessons held by rules go early, while their allowed periods are still free
      final rules = allocRules[x.alloc];
      final ruled = rules.any((r) => r.strong) ? 600 : (rules.isNotEmpty ? 300 : 0);
      key[u] = (x.span == 2 ? 1000 : 0) + ruled + teacherLoad[x.teacher] * 3 + 100 * load[x.stream] / room + rng.nextDouble() * 12;
      order.add(u);
    }
    order.sort((a, b) => key[b]!.compareTo(key[a]!));
    return order;
  }

  bool get _late => watch.elapsedMilliseconds > input.budgetMs;

  TtResult run() {
    watch.start();
    _setup();
    final kicks = units.length * 30;
    List<(int, int)>? best;
    var bestU = 1 << 30, bestC = 1 << 30;
    for (var r = 0; r < max(1, input.restarts); r++) {
      if (r > 0 && watch.elapsedMilliseconds > input.budgetMs * 0.45) break;
      rng = Random(input.seed * 7919 + r);
      _clear();
      var left = _fill(_order(), kicks);
      // the ejection chain may have left lessons out that fit now
      left = _fill(left, 0);
      final un = _unplacedLessons(), c = _total();
      if (un < bestU || (un == bestU && c < bestC)) {
        bestU = un;
        bestC = c;
        best = _snapshot();
      }
      if (bestU == 0 && r >= 1 && bestC == 0) break;
    }
    _restore(best!);
    rng = Random(input.seed * 104729 + 1);
    _search();
    return _result();
  }

  List<(int, int)> _snapshot() => [for (final x in units) (x.day, x.start)];

  void _restore(List<(int, int)> s) {
    for (var u = 0; u < units.length; u++) {
      if (!units[u].locked) _remove(u);
    }
    for (var u = 0; u < units.length; u++) {
      if (!units[u].locked && s[u].$1 >= 0) _place(u, s[u].$1, s[u].$2);
    }
  }

  // ---------- local search ----------

  void _search() {
    final movable = [
      for (var u = 0; u < units.length; u++)
        if (!units[u].locked && units[u].stream >= 0) u,
    ];
    if (movable.isEmpty) return;
    final steps = input.steps > 0 ? input.steps : min(400000, 250 * movable.length);
    var cost = _total();
    var bestCost = cost;
    var best = _snapshot();
    const t0 = 3.0, t1 = 0.05;
    for (var step = 0; step < steps; step++) {
      if ((step & 255) == 0 && _late) break;
      final temp = t0 * pow(t1 / t0, step / steps);
      // now and then, try again to fit a lesson that has no place
      if (step % 50 == 0) {
        final un = [
          for (final u in movable)
            if (units[u].day < 0) u,
        ];
        if (un.isNotEmpty) {
          cost += _tryInsert(un[rng.nextInt(un.length)]);
          if (cost < bestCost) {
            bestCost = cost;
            best = _snapshot();
          }
          continue;
        }
      }
      final u = movable[rng.nextInt(movable.length)];
      final x = units[u];
      if (x.day < 0) continue;
      final d = rng.nextInt(nDays), ss = _startsOf(u, d);
      if (ss.isEmpty) continue;
      final li = ss[rng.nextInt(ss.length)];
      if (d == x.day && li == x.start) continue;
      final d0 = x.day, l0 = x.start;
      final b = _blockers(u, d, li);
      int delta;
      if (b.isEmpty) {
        final before = _around([u], [d0, d]);
        _remove(u);
        _place(u, d, li);
        delta = _around([u], [d0, d]) - before;
        if (!_accept(delta, temp)) {
          _remove(u);
          _place(u, d0, l0);
          continue;
        }
      } else if (b.length == 1 &&
          units[b.first].stream == x.stream &&
          units[b.first].span == x.span &&
          !units[b.first].locked &&
          units[b.first].start == li &&
          units[b.first].day == d) {
        // swap two lessons of the same class
        final v = b.first;
        final before = _around([u, v], [d0, d]);
        _remove(u);
        _remove(v);
        if (!_free(u, d, li) || !_free(v, d0, l0)) {
          _place(u, d0, l0);
          _place(v, d, li);
          continue;
        }
        _place(u, d, li);
        _place(v, d0, l0);
        delta = _around([u, v], [d0, d]) - before;
        if (!_accept(delta, temp)) {
          _remove(u);
          _remove(v);
          _place(u, d0, l0);
          _place(v, d, li);
          continue;
        }
      } else {
        continue;
      }
      cost += delta;
      if (cost < bestCost) {
        bestCost = cost;
        best = _snapshot();
      }
    }
    _restore(best);
  }

  bool _accept(int delta, num temp) => delta <= 0 || rng.nextDouble() < exp(-delta / temp);

  /// A short ejection chain for one unplaced lesson; kept only if fewer lessons are left out.
  /// Returns the change in cost.
  int _tryInsert(int u) {
    final before = _total();
    final unBefore = _unplacedLessons();
    final snap = _snapshot();
    iter += 1000;
    _fill([u], 40);
    // lessons kicked out and not put back stay out; keep the result only when it is better
    final after = _total();
    if (_unplacedLessons() < unBefore || (_unplacedLessons() == unBefore && after <= before)) return after - before;
    _restore(snap);
    return 0;
  }

  // ---------- result ----------

  TtResult _result() {
    final placements = <TtPlacement>[];
    final unplaced = <TtUnplaced>[];
    var lessons = 0, placed = 0;
    final streamNeed = List.filled(streamIds.length, 0);
    final teacherNeed = List.filled(teacherAt.length, 0);
    for (final x in units) {
      if (x.stream >= 0) streamNeed[x.stream] += x.span;
      teacherNeed[x.teacher] += x.span;
    }
    for (final x in units) {
      final a = input.allocations[x.alloc];
      lessons += x.span;
      if (x.day >= 0) {
        placed += x.span;
        placements.add(TtPlacement(stream: a.stream, day: input.days[x.day], period: periods[x.stream][x.day][x.start].id, span: x.span, allocation: a.id, kept: x.locked));
        continue;
      }
      final (reason, words) = _why(x, streamNeed, teacherNeed);
      unplaced.add(TtUnplaced(allocation: a.id, stream: a.stream, span: x.span, reason: reason, words: words));
    }
    var repeats = 0;
    for (final c in allocDay) {
      if (c > 1) repeats += c - 1;
    }
    return TtResult(
      placements: placements,
      unplaced: unplaced,
      score: _total() - _unplacedCost * (lessons - placed),
      lessons: lessons,
      placed: placed,
      repeats: repeats,
      millis: watch.elapsedMilliseconds,
      seed: input.seed,
    );
  }

  (TtReason, String) _why(_Unit x, List<int> streamNeed, List<int> teacherNeed) {
    if (x.stream < 0 || _room(x.stream) == 0) return (TtReason.noBellTimes, 'The class has no bell times with lesson periods.');
    if (x.span == 2 && _room(x.stream, doubles: true) == 0) {
      return (TtReason.noDoubleRoom, 'A double lesson needs two lesson periods in a row with no break between, and the bell times have none.');
    }
    final room = _room(x.stream);
    final perDay = input.lessons > 0 ? ' (at most ${input.lessons} a day)' : '';
    if (streamNeed[x.stream] > room) return (TtReason.classFull, 'The class has ${streamNeed[x.stream]} lessons a week but only $room lesson periods$perDay.');
    final cap = _teacherPeriods(x.teacher);
    if (teacherNeed[x.teacher] > cap) {
      final most = input.load > 0 ? ' (at most ${input.load} a day)' : '';
      return (TtReason.teacherFull, 'The teacher has ${teacherNeed[x.teacher]} lessons a week but there are only $cap lesson periods$most.');
    }
    final away = input.away.any((w) => teacherIndex[w.teacher] == x.teacher) ? ' (the teacher is away at some times)' : '';
    final strong = allocRules[x.alloc].where((r) => r.strong).toList();
    if (strong.isNotEmpty) {
      // would it fit without the rules? then the rules are why
      final rc = ruleCells[x.alloc]!, L = _len(x.stream);
      var allowed = 0;
      for (var d = 0; d < nDays; d++) {
        for (final li in (x.span == 1 ? starts1 : starts2)[x.stream][d]) {
          var ok = true;
          for (var k = 0; k < x.span; k++) {
            if (rc[d * L + li + k] == _hard) ok = false;
          }
          if (ok) allowed++;
        }
      }
      final words = strong.map((r) => r.words).toSet().join('; ');
      final need = units.where((v) => v.alloc == x.alloc && v.span == x.span).length;
      if (allowed < need) {
        return (
          TtReason.rules,
          allowed == 0
              ? 'The rule "$words" leaves no period for it.'
              : 'The rule "$words" leaves only ${allowed == 1 ? '1 period' : '$allowed periods'} for ${need == 1 ? '1 lesson' : '$need lessons'}.',
        );
      }
      return (TtReason.rules, 'No period left that the rule "$words" allows and where both the class and the teacher are free$away.');
    }
    final daily = input.load > 0 || input.lessons > 0 ? ' within the daily limits' : '';
    return (
      TtReason.noCommonFree,
      x.span == 2
          ? 'No two periods in a row left where both the class and the teacher are free$daily$away.'
          : 'No period left where both the class and the teacher are free$daily$away.',
    );
  }

  /// Most lessons a teacher can give in the week: per day, lesson periods of their classes that do
  /// not overlap (and no more than the daily limit).
  int _teacherPeriods(int ti) {
    var week = 0;
    for (var d = 0; d < nDays; d++) {
      final n = _teacherDayPeriods(ti, d);
      week += input.load > 0 ? min(n, input.load) : n;
    }
    return week;
  }

  int _teacherDayPeriods(int ti, int d) {
    final gs = <int>{};
    for (final x in units) {
      if (x.teacher != ti || x.stream < 0) continue;
      for (final li in starts1[x.stream][d]) {
        gs.add(gp[x.stream][d][li]);
      }
    }
    final list = gs.toList()..sort((a, b) => gEnds[a].compareTo(gEnds[b]));
    var n = 0, end = -1 << 30;
    final seenBad = <int>{};
    for (final g in list) {
      if (gEnds[g] <= gStarts[g]) {
        if (seenBad.add(g)) n++;
        continue;
      }
      if (gStarts[g] >= end) {
        n++;
        end = gEnds[g];
      }
    }
    return n;
  }
}

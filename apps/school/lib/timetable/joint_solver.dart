// Joint lessons for the generator. A joint subject is ONE lesson at one time for all its classes and all its teachers, so it is placed first, for the
// whole at once: at a time when every one of its classes has a lesson period that starts together (a double: two in a row, the same in each class) and
// every one of its teachers is free and allowed (their rules that must hold, the times they are away, the daily limits). What it places is kept where it
// is while the solver places everything else around it. It stays as fast as before: the joint lessons are a few, and the rest is the solver's own work.
// When a joint lesson cannot be placed it says plainly why (no time all its classes share, a teacher's rule, a day that is full).

import 'dart:isolate';
import 'dart:math';

import 'solver.dart';

/// A joint subject for the generator: [allocations] are all its members in all its classes; [weekly] and [doubles] are for the whole.
class TtJoint {
  const TtJoint({
    required this.id,
    required this.name,
    required this.weekly,
    required this.doubles,
    required this.allocations,
    this.classNames = const {},
    this.teacherNames = const {},
  });
  final String id;
  final String name;
  final int weekly;
  final int doubles;
  final List<TtAllocation> allocations;

  /// Names for the words that say why: stream id -> name, teacher id -> name.
  final Map<String, String> classNames;
  final Map<String, String> teacherNames;

  List<String> get streams => {for (final a in allocations) a.stream}.toList();
  List<String> get teachers => {for (final a in allocations) a.teacher}.toList();
}

class _Cand {
  _Cand(this.day, this.from, this.to, this.periodOf);
  final int day;
  final int from;
  final int to;

  /// stream -> (first period id, positions)
  final Map<String, ({String period, List<int> positions})> periodOf;
}

/// Places the joint lessons. [input] gives the classes, the ordinary allocations (for their lessons kept where they are), rules and limits.
({
  List<TtPlacement> placements,
  List<TtUnplaced> unplaced,
  Map<String, (int, int)> placed,
  List<({TtJoint joint, int day, int span, Map<String, String> periods})> lessons,
})
placeJoints(TtInput input, List<TtJoint> joints) {
  final streams = {for (final s in input.streams) s.id: s};
  final alloc = {for (final a in input.allocations) a.id: a};
  // what is already taken: lessons kept from before
  final classBusy = <String, List<(int, int)>>{}; // stream|day
  final teacherBusy = <String, List<(int, int)>>{}; // teacher|day
  final classDay = <String, int>{}, teacherDay = <String, int>{};
  bool clash(Map<String, List<(int, int)>> m, String key, int from, int to) => (m[key] ?? const []).any((x) => x.$1 < to && from < x.$2);
  void take(Map<String, List<(int, int)>> m, String key, int from, int to) => (m[key] ??= []).add((from, to));
  for (final k in input.keep) {
    final a = alloc[k.allocation];
    final s = a == null ? null : streams[a.stream];
    if (a == null || s == null) continue;
    final ps = [...s.on(k.day)]..sort((x, y) => x.position.compareTo(y.position));
    final i = ps.indexWhere((p) => p.id == k.period);
    if (i < 0) continue;
    final from = ps[i].starts, to = ps[min(ps.length - 1, i + k.span - 1)].ends;
    take(classBusy, '${a.stream}|${k.day}', from, to);
    take(teacherBusy, '${a.teacher}|${k.day}', from, to);
    classDay['${a.stream}|${k.day}'] = (classDay['${a.stream}|${k.day}'] ?? 0) + k.span;
    teacherDay['${a.teacher}|${k.day}'] = (teacherDay['${a.teacher}|${k.day}'] ?? 0) + k.span;
  }
  final out = <TtPlacement>[];
  final lessonsOut = <({TtJoint joint, int day, int span, Map<String, String> periods})>[];
  final unplaced = <TtUnplaced>[];
  final placed = <String, (int, int)>{};
  final perDay = <int, int>{};
  final order = [...joints]..sort((a, b) => (b.streams.length + b.teachers.length).compareTo(a.streams.length + a.teachers.length));
  for (final j in order) {
    // lessons of this joint subject that are kept where they were (from the published timetable) count towards its week
    final first = j.allocations.first.id;
    var keptWeekly = 0, keptDoubles = 0;
    for (final k in input.keep) {
      if (k.allocation != first) continue;
      keptWeekly += k.span;
      if (k.span == 2) keptDoubles++;
      // the same lesson in every class: the kept slot of any member of that class on that day
      final periods = <String, String>{};
      for (final c in j.streams) {
        final mine = input.keep.where((q) => q.stream == c && q.day == k.day && q.span == k.span && j.allocations.any((a) => a.id == q.allocation)).firstOrNull;
        if (mine != null) periods[c] = mine.period;
      }
      if (periods.length == j.streams.length) lessonsOut.add((joint: j, day: k.day, span: k.span, periods: periods));
    }
    final weeklyLeft = max(0, j.weekly - keptWeekly);
    final doubles = max(0, min(j.doubles - keptDoubles, weeklyLeft ~/ 2));
    final lessons = [for (var k = 0; k < doubles; k++) 2, for (var k = 0; k < weeklyLeft - 2 * doubles; k++) 1];
    var gotWeekly = keptWeekly, gotDoubles = keptDoubles;
    final usedDays = <int>{};
    for (final span in lessons) {
      final cands = _candidates(input, streams, j, span);
      final why = <String, int>{};
      _Cand? best;
      var bestCost = 1 << 30;
      for (final c in cands) {
        final block = _blocked(input, alloc, j, c, span, classBusy, teacherBusy, classDay, teacherDay, clash);
        if (block != null) {
          why[block] = (why[block] ?? 0) + 1;
          continue;
        }
        // spread: another day than this subject's other lessons, and days with fewer joint lessons; the earlier lesson of the day a little better
        final cost = (usedDays.contains(c.day) ? 1000 : 0) + (perDay[c.day] ?? 0) * 40 + c.from ~/ 30;
        if (cost < bestCost) {
          best = c;
          bestCost = cost;
        }
      }
      if (best == null) {
        final a0 = j.allocations.first;
        unplaced.add(TtUnplaced(allocation: a0.id, stream: a0.stream, span: span, reason: TtReason.noCommonFree, words: _words(j, span, cands.isEmpty, why)));
        continue;
      }
      for (final a in j.allocations) {
        final p = best.periodOf[a.stream]!;
        out.add(TtPlacement(stream: a.stream, day: best.day, period: p.period, span: span, allocation: a.id));
      }
      lessonsOut.add((joint: j, day: best.day, span: span, periods: {for (final e in best.periodOf.entries) e.key: e.value.period}));
      for (final s in j.streams) {
        take(classBusy, '$s|${best.day}', best.from, best.to);
        classDay['$s|${best.day}'] = (classDay['$s|${best.day}'] ?? 0) + span;
      }
      for (final t in j.teachers) {
        take(teacherBusy, '$t|${best.day}', best.from, best.to);
        teacherDay['$t|${best.day}'] = (teacherDay['$t|${best.day}'] ?? 0) + span;
      }
      usedDays.add(best.day);
      perDay[best.day] = (perDay[best.day] ?? 0) + 1;
      gotWeekly += span;
      if (span == 2) gotDoubles++;
    }
    placed[j.id] = (gotWeekly, gotDoubles);
  }
  return (placements: out, unplaced: unplaced, placed: placed, lessons: lessonsOut);
}

/// The times, on each day, when every class of the joint subject has lesson periods that start together (a double: two in a row, ending together).
List<_Cand> _candidates(TtInput input, Map<String, TtStream> streams, TtJoint j, int span) {
  final out = <_Cand>[];
  final ids = j.streams;
  for (final day in input.days) {
    final per = <String, List<({String id, int starts, int ends, List<int> positions})>>{};
    for (final id in ids) {
      final s = streams[id];
      if (s == null) {
        per[id] = const [];
        continue;
      }
      final ps = [...s.on(day)]..sort((a, b) => a.position.compareTo(b.position));
      final list = <({String id, int starts, int ends, List<int> positions})>[];
      for (var i = 0; i < ps.length; i++) {
        if (ps[i].kind != 0) continue;
        if (span == 1) {
          list.add((id: ps[i].id, starts: ps[i].starts, ends: ps[i].ends, positions: [ps[i].position]));
        } else if (i + 1 < ps.length && ps[i + 1].kind == 0 && ps[i + 1].position == ps[i].position + 1) {
          list.add((id: ps[i].id, starts: ps[i].starts, ends: ps[i + 1].ends, positions: [ps[i].position, ps[i + 1].position]));
        }
      }
      per[id] = list;
    }
    final first = per[ids.first] ?? const [];
    for (final c in first) {
      final periodOf = <String, ({String period, List<int> positions})>{};
      var all = true;
      for (final id in ids) {
        final m = (per[id] ?? const []).where((x) => x.starts == c.starts && x.ends == c.ends).firstOrNull;
        if (m == null) {
          all = false;
          break;
        }
        periodOf[id] = (period: m.id, positions: m.positions);
      }
      if (all) out.add(_Cand(day, c.starts, c.ends, periodOf));
    }
  }
  return out;
}

/// Why a time does not do, in a word, or null when it does.
String? _blocked(
  TtInput input,
  Map<String, TtAllocation> alloc,
  TtJoint j,
  _Cand c,
  int span,
  Map<String, List<(int, int)>> classBusy,
  Map<String, List<(int, int)>> teacherBusy,
  Map<String, int> classDay,
  Map<String, int> teacherDay,
  bool Function(Map<String, List<(int, int)>>, String, int, int) clash,
) {
  for (final s in j.streams) {
    if (clash(classBusy, '$s|${c.day}', c.from, c.to)) return 'class:$s';
    if (input.lessons > 0 && (classDay['$s|${c.day}'] ?? 0) + span > input.lessons) return 'classcap:$s';
  }
  for (final t in j.teachers) {
    if (clash(teacherBusy, '$t|${c.day}', c.from, c.to)) return 'teacher:$t';
    if (input.load > 0 && (teacherDay['$t|${c.day}'] ?? 0) + span > input.load) return 'teachercap:$t';
    for (final w in input.away) {
      if (w.teacher == t && w.day == c.day && w.from < c.to && c.from < max(w.to, w.from + 1)) return 'away:$t';
    }
  }
  for (final a in j.allocations) {
    final positions = c.periodOf[a.stream]!.positions;
    final strong = [
      for (final l in input.limits)
        if (l.strong && l.allocations.contains(a.id)) l,
    ];
    for (final l in strong.where((l) => l.never)) {
      if (positions.any((p) => l.covers(c.day, p))) return 'rule:${a.teacher}';
    }
    final only = strong.where((l) => !l.never).toList();
    if (only.isNotEmpty && !positions.every((p) => only.any((l) => l.covers(c.day, p)))) return 'rule:${a.teacher}';
  }
  return null;
}

String _words(TtJoint j, int span, bool noTime, Map<String, int> why) {
  final what = '${j.name}${span == 2 ? ' (a double)' : ''}';
  final classes = j.streams.map((s) => j.classNames[s] ?? 'a class').join(', ');
  if (noTime) {
    return '$what has no time when all its classes ($classes) have ${span == 2 ? 'two lessons in a row' : 'a lesson'} that start together. Look at the bell times of those classes.';
  }
  if (why.isEmpty) return '$what found no place.';
  final top = why.entries.reduce((a, b) => b.value > a.value ? b : a).key.split(':');
  String t(String id) => j.teacherNames[id] ?? 'a teacher';
  String c(String id) => j.classNames[id] ?? 'a class';
  return switch (top[0]) {
    'class' => '$what found no time when ${c(top[1])} is free: its other lessons take every time the classes share.',
    'teacher' => '$what found no time when ${t(top[1])} is free, as well as the others.',
    'away' => '$what found no time when ${t(top[1])} is not away.',
    'rule' => '$what found no time that ${t(top[1])}\'s rules allow, when all its classes and teachers are free together.',
    'classcap' => '$what would give ${c(top[1])} more lessons in a day than the school allows.',
    'teachercap' => '$what would give ${t(top[1])} more lessons in a day than the school allows.',
    _ => '$what found no place.',
  };
}

/// A joint lesson of the timetable being kept stays only when it is still whole: a class or member that was added since has no slot in it, and
/// the school refuses a timetable with a torn joint lesson. Such a lesson, and one over the week the joint subject has now, is placed again.
TtInput _wholeJointsOnly(TtInput input, List<TtJoint> joints) {
  final jointOf = {
    for (final j in joints)
      for (final a in j.allocations) a.id: j,
  };
  if (!input.keep.any((k) => jointOf.containsKey(k.allocation))) return input;
  final streams = {for (final s in input.streams) s.id: s};
  final groups = <String, List<TtPlacement>>{};
  for (final k in input.keep) {
    final j = jointOf[k.allocation];
    if (j == null) continue;
    final starts = streams[k.stream]?.on(k.day).where((p) => p.id == k.period).firstOrNull?.starts;
    (groups['${j.id}|${k.day}|$starts|${k.span}'] ??= []).add(k);
  }
  final drop = <TtPlacement>{}, week = <String, int>{};
  for (final g in groups.values) {
    final j = jointOf[g.first.allocation]!;
    final whole = {for (final k in g) k.allocation}.containsAll([for (final a in j.allocations) a.id]);
    final total = (week[j.id] ?? 0) + g.first.span;
    if (!whole || (j.weekly > 0 && total > j.weekly)) {
      drop.addAll(g);
    } else {
      week[j.id] = total;
    }
  }
  if (drop.isEmpty) return input;
  return TtInput(
    streams: input.streams,
    allocations: input.allocations,
    days: input.days,
    keep: [
      for (final k in input.keep)
        if (!drop.contains(k)) k,
    ],
    away: input.away,
    limits: input.limits,
    load: input.load,
    lessons: input.lessons,
    seed: input.seed,
    budgetMs: input.budgetMs,
    restarts: input.restarts,
    steps: input.steps,
  );
}

/// Solves with joint lessons: they are placed first, and the solver places the rest around them. The solver holds one lesson in a class's period and
/// one in a teacher's, so a joint lesson goes to it as what it takes from each: for every class, a lesson of a stand-in teacher in that class (the class
/// is busy, and counts the lesson once in its day), and for every teacher, a lesson in a stand-in class of their own (the teacher is busy, and counts
/// it once in theirs). What comes back is made into the real thing: one lesson for every member in every class.
TtResult solveWithJoints(TtInput given, List<TtJoint> joints) {
  if (joints.isEmpty) return solve(given);
  final input = _wholeJointsOnly(given, joints);
  final placed = placeJoints(input, joints);
  final jointIds = {
    for (final j in joints)
      for (final a in j.allocations) a.id,
  };
  final plain = [
    for (final a in input.allocations)
      if (!jointIds.contains(a.id)) a,
  ];
  final streams = {for (final s in input.streams) s.id: s};
  final extraStreams = <String, TtStream>{};
  final stand = <TtAllocation>[];
  final keep = <TtPlacement>[...input.keep.where((k) => !jointIds.contains(k.allocation))];
  final counts = <String, (int, int)>{};
  for (final l in placed.lessons) {
    for (final c in l.joint.streams) {
      final id = 'vc|${l.joint.id}|$c';
      counts[id] = ((counts[id]?.$1 ?? 0) + l.span, (counts[id]?.$2 ?? 0) + (l.span == 2 ? 1 : 0));
      keep.add(TtPlacement(stream: c, day: l.day, period: l.periods[c]!, span: l.span, allocation: id, kept: true));
    }
    final first = streams[l.joint.streams.first]!;
    for (final t in l.joint.teachers) {
      final id = 'vt|${l.joint.id}|$t', vs = 'vts|${l.joint.id}|$t';
      extraStreams.putIfAbsent(vs, () => TtStream(vs, first.periods, byDay: first.byDay));
      counts[id] = ((counts[id]?.$1 ?? 0) + l.span, (counts[id]?.$2 ?? 0) + (l.span == 2 ? 1 : 0));
      keep.add(TtPlacement(stream: vs, day: l.day, period: l.periods[l.joint.streams.first]!, span: l.span, allocation: id, kept: true));
    }
  }
  for (final j in joints) {
    for (final c in j.streams) {
      final n = counts['vc|${j.id}|$c'];
      if (n != null) stand.add(TtAllocation(id: 'vc|${j.id}|$c', stream: c, subject: j.name, teacher: 'vc|${j.id}|$c', weekly: n.$1, doubles: n.$2));
    }
    for (final t in j.teachers) {
      final n = counts['vt|${j.id}|$t'];
      if (n != null) stand.add(TtAllocation(id: 'vt|${j.id}|$t', stream: 'vts|${j.id}|$t', subject: j.name, teacher: t, weekly: n.$1, doubles: n.$2));
    }
  }
  final res = solve(
    TtInput(
      streams: [...input.streams, ...extraStreams.values],
      allocations: [...plain, ...stand],
      days: input.days,
      keep: keep,
      away: input.away,
      limits: input.limits,
      load: input.load,
      lessons: input.lessons,
      seed: input.seed,
      budgetMs: input.budgetMs,
      restarts: input.restarts,
      steps: input.steps,
    ),
  );
  bool stray(String id) => id.startsWith('vc|') || id.startsWith('vt|');
  final jointLessons = joints.fold<int>(0, (n, j) => n + j.weekly * j.allocations.length);
  final jointPlaced = placed.placed.entries.fold<int>(0, (n, e) => n + e.value.$1 * joints.firstWhere((j) => j.id == e.key).allocations.length);
  final standLessons = stand.fold<int>(0, (n, a) => n + a.weekly);
  return TtResult(
    placements: [
      for (final p in res.placements)
        if (!stray(p.allocation)) p,
      ...placed.placements,
      ...[
        for (final k in input.keep)
          if (jointIds.contains(k.allocation)) TtPlacement(stream: k.stream, day: k.day, period: k.period, span: k.span, allocation: k.allocation),
      ],
    ],
    unplaced: [
      for (final u in res.unplaced)
        if (!stray(u.allocation)) u,
      ...placed.unplaced,
    ],
    score: res.score + placed.unplaced.length * 1000,
    lessons: res.lessons - standLessons + jointLessons,
    placed: res.placed - standLessons + jointPlaced,
    repeats: res.repeats,
    millis: res.millis,
    seed: res.seed,
  );
}

/// Runs [solveWithJoints] off the UI isolate.
Future<TtResult> solveJointsInBackground(TtInput input, List<TtJoint> joints) async {
  if (joints.isEmpty) return solveInBackground(input);
  return Isolate.run(() => solveWithJoints(input, joints));
}

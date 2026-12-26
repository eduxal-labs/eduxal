import 'package:eduxal_school/timetable/solver.dart';
import 'package:flutter_test/flutter_test.dart';

/// P1 P2 break P3 P4 break P5 P6 lunch P7 P8 P9: nine lessons a day.
List<TtPeriod> bells(String prefix) {
  const plan = [
    (480, 520, 0),
    (520, 560, 0),
    (560, 580, 1),
    (580, 620, 0),
    (620, 660, 0),
    (660, 680, 1),
    (680, 720, 0),
    (720, 760, 0),
    (760, 820, 2),
    (820, 860, 0),
    (860, 900, 0),
    (900, 940, 0),
  ];
  return [for (var i = 0; i < plan.length; i++) TtPeriod('$prefix$i', kind: plan[i].$3, position: i, starts: plan[i].$1, ends: plan[i].$2)];
}

/// (subject, weekly, doubles, classes one teacher takes)
const subjects = [
  ('Maths', 6, 1, 4),
  ('English', 6, 1, 4),
  ('Kiswahili', 5, 0, 5),
  ('Science', 6, 2, 4),
  ('Social', 4, 0, 6),
  ('CRE', 3, 0, 8),
  ('Agriculture', 4, 1, 6),
  ('PE', 3, 0, 8),
  ('Arts', 3, 0, 8),
  ('Computer', 3, 0, 8),
];

TtInput school(int streams, {int seed = 1, int budgetMs = 60000, List<TtPlacement> keep = const [], int restarts = 6, int steps = 0}) {
  final p = bells('p');
  return TtInput(
    streams: [for (var s = 0; s < streams; s++) TtStream('s$s', p)],
    allocations: [
      for (var s = 0; s < streams; s++)
        for (final sub in subjects)
          TtAllocation(
            id: 's$s-${sub.$1}',
            stream: 's$s',
            subject: sub.$1,
            teacher: '${sub.$1}-${s ~/ sub.$4}',
            weekly: sub.$2,
            doubles: sub.$3,
            heavy: sub.$1 == 'Maths' || sub.$1 == 'Science',
          ),
    ],
    keep: keep,
    seed: seed,
    budgetMs: budgetMs,
    restarts: restarts,
    steps: steps,
  );
}

/// Checks every hard rule; returns the problems found.
List<String> problems(TtInput input, TtResult r) {
  final out = <String>[];
  final alloc = {for (final a in input.allocations) a.id: a};
  final streamOf = {for (final s in input.streams) s.id: s};
  List<TtPeriod> periodsOn(String stream, int day) => [...streamOf[stream]!.on(day)]..sort((a, b) => a.position.compareTo(b.position));
  final streamAt = <String, String>{};
  final teacherAt = <String, List<(int, int)>>{};
  final count = <String, int>{};
  final doubles = <String, int>{};
  for (final pl in r.placements) {
    final a = alloc[pl.allocation]!;
    if (a.stream != pl.stream) out.add('wrong class');
    final ps = periodsOn(pl.stream, pl.day);
    final i = ps.indexWhere((p) => p.id == pl.period);
    for (var k = 0; k < pl.span; k++) {
      if (i + k >= ps.length || ps[i + k].kind != 0) {
        out.add('${pl.allocation} on day ${pl.day} is not in lesson periods');
        continue;
      }
      final p = ps[i + k];
      final key = '${pl.stream}:${pl.day}:${p.id}';
      if (streamAt.containsKey(key)) out.add('class clash $key');
      streamAt[key] = pl.allocation;
      final tk = '${a.teacher}:${pl.day}';
      for (final (st, en) in teacherAt[tk] ?? const <(int, int)>[]) {
        if (st < p.ends && p.starts < en) out.add('teacher clash ${a.teacher} day ${pl.day} at ${p.starts}');
      }
      (teacherAt[tk] ??= []).add((p.starts, p.ends));
    }
    count[pl.allocation] = (count[pl.allocation] ?? 0) + pl.span;
    if (pl.span == 2) doubles[pl.allocation] = (doubles[pl.allocation] ?? 0) + 1;
  }
  for (final a in input.allocations) {
    if ((count[a.id] ?? 0) > a.weekly) out.add('${a.id} has ${count[a.id]} of ${a.weekly}');
    if ((doubles[a.id] ?? 0) > a.doubles) out.add('${a.id} has too many doubles');
  }
  // daily limits (a double counts 2)
  final tDay = <String, int>{}, sDay = <String, int>{};
  for (final pl in r.placements) {
    final t = '${alloc[pl.allocation]!.teacher}:${pl.day}', st = '${pl.stream}:${pl.day}';
    tDay[t] = (tDay[t] ?? 0) + pl.span;
    sDay[st] = (sDay[st] ?? 0) + pl.span;
  }
  if (input.load > 0)
    out.addAll([
      for (final e in tDay.entries)
        if (e.value > input.load) 'teacher ${e.key} has ${e.value} lessons',
    ]);
  if (input.lessons > 0)
    out.addAll([
      for (final e in sDay.entries)
        if (e.value > input.lessons) 'class ${e.key} has ${e.value} lessons',
    ]);
  return out;
}

void main() {
  test('a small school: everything placed, no clashes, weekly counts and doubles kept', () {
    final input = school(6);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    expect(r.unplaced, isEmpty);
    expect(r.placed, r.lessons);
    expect(r.lessons, 6 * 43);
    final doubles = r.placements.where((p) => p.span == 2).length;
    expect(doubles, 6 * 5);
    for (final a in input.allocations) {
      final ps = r.placements.where((p) => p.allocation == a.id);
      expect(ps.fold<int>(0, (n, p) => n + p.span), a.weekly, reason: a.id);
      expect(ps.where((p) => p.span == 2).length, a.doubles, reason: a.id);
    }
  });

  test('doubles are two lesson periods in a row, never across a break or lunch', () {
    final input = school(4);
    final r = solve(input);
    final ps = input.streams.first.periods;
    for (final p in r.placements.where((p) => p.span == 2)) {
      final i = ps.indexWhere((x) => x.id == p.period);
      expect(ps[i].kind, 0);
      expect(ps[i + 1].kind, 0, reason: 'double at ${p.period} runs into a break');
      expect(ps[i + 1].position, ps[i].position + 1);
    }
  });

  test('a teacher with more lessons than periods: lessons left out with a reason, no crash', () {
    final p = bells('p');
    final input = TtInput(
      streams: [for (var s = 0; s < 3; s++) TtStream('s$s', p)],
      allocations: [for (var s = 0; s < 3; s++) TtAllocation(id: 'a$s', stream: 's$s', subject: 'Maths', teacher: 'busy', weekly: 20, doubles: 2)],
      budgetMs: 3000,
    );
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    expect(r.placed, 45);
    expect(r.lessons, 60);
    expect(r.unplaced, isNotEmpty);
    expect(r.unplaced.every((u) => u.reason == TtReason.teacherFull), isTrue);
    expect(r.unplaced.first.words, contains('60 lessons'));
  });

  test('a class with no bell times and a double that cannot fit are reported', () {
    final noDouble = [
      const TtPeriod('a', position: 0, starts: 480, ends: 520),
      const TtPeriod('b', kind: 1, position: 1, starts: 520, ends: 540),
      const TtPeriod('c', position: 2, starts: 540, ends: 580),
    ];
    final input = TtInput(
      streams: [TtStream('x', noDouble), const TtStream('empty', [])],
      allocations: const [
        TtAllocation(id: 'd', stream: 'x', subject: 'Maths', teacher: 't', weekly: 4, doubles: 1),
        TtAllocation(id: 'e', stream: 'empty', subject: 'Maths', teacher: 't2', weekly: 2),
      ],
    );
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    expect(r.unplaced.map((u) => u.reason).toSet(), {TtReason.noDoubleRoom, TtReason.noBellTimes});
    expect(r.placed, 2);
  });

  test('different bell schedules: a teacher is not put in overlapping periods', () {
    final a = bells('a');
    final b = [for (final p in bells('b')) TtPeriod(p.id, kind: p.kind, position: p.position, starts: p.starts + 10, ends: p.ends + 10)];
    final input = TtInput(
      streams: [TtStream('s0', a), TtStream('s1', b)],
      allocations: const [
        TtAllocation(id: 'x', stream: 's0', subject: 'Maths', teacher: 't', weekly: 25, doubles: 3),
        TtAllocation(id: 'y', stream: 's1', subject: 'Maths', teacher: 't', weekly: 25, doubles: 3),
      ],
      budgetMs: 3000,
    );
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    expect(r.placed, 45);
    expect(r.unplaced.first.reason, TtReason.teacherFull);
  });

  test('kept lessons stay where they were', () {
    final first = solve(school(3, seed: 4, steps: 2000));
    final keep = [for (final p in first.placements.where((p) => p.stream == 's0')) p];
    final input = school(3, seed: 9, keep: keep, steps: 2000);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    for (final k in keep) {
      expect(r.placements.any((p) => p.allocation == k.allocation && p.day == k.day && p.period == k.period && p.span == k.span && p.kept), isTrue);
    }
  });

  test('a teacher away on Monday and on Wednesday mornings gets no lesson then', () {
    final base = school(3, steps: 4000);
    const away = [TtAway(teacher: 'Maths-0', day: 1), TtAway(teacher: 'Maths-0', day: 3, from: 0, to: 12 * 60)];
    final input = TtInput(streams: base.streams, allocations: base.allocations, keep: base.keep, away: away, seed: 3, budgetMs: 60000, steps: 4000);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    final p = {
      for (final s in input.streams)
        for (final x in s.periods) x.id: x,
    };
    for (final pl in r.placements.where((pl) => pl.allocation.endsWith('-Maths'))) {
      expect(pl.day, isNot(1));
      if (pl.day == 3) expect(p[pl.period]!.starts, greaterThanOrEqualTo(12 * 60));
    }
    expect(r.placements.where((pl) => pl.allocation.endsWith('-Maths')).fold<int>(0, (n, pl) => n + pl.span), 18);
  });

  TtInput withLimits(TtInput base, List<TtLimit> limits) =>
      TtInput(streams: base.streams, allocations: base.allocations, keep: base.keep, limits: limits, seed: 3, budgetMs: 60000, steps: 4000);
  Map<String, TtPeriod> periodsOf(TtInput i) => {
    for (final s in i.streams)
      for (final x in s.periods) x.id: x,
  };

  test('a subject that must never be on Friday or in the first lesson never is', () {
    final base = school(3, steps: 4000);
    final pe = {
      for (final a in base.allocations)
        if (a.subject == 'PE') a.id,
    };
    final input = withLimits(base, [
      TtLimit(allocations: pe, never: true, days: {5}, words: 'PE never on Friday'),
      TtLimit(allocations: pe, never: true, days: {1, 2, 3, 4, 5}, positions: {0}, words: 'PE never first'),
    ]);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    final p = periodsOf(input);
    final placed = r.placements.where((pl) => pe.contains(pl.allocation)).toList();
    expect(placed.fold<int>(0, (n, pl) => n + pl.span), 9);
    for (final pl in placed) {
      expect(pl.day, isNot(5));
      expect(p[pl.period]!.position, isNot(0));
    }
  });

  test('"only" rules add up, and a teacher rule covers all their classes', () {
    final base = school(3, steps: 4000);
    final cre = {
      for (final a in base.allocations)
        if (a.teacher == 'CRE-0') a.id,
    };
    final input = withLimits(base, [
      TtLimit(allocations: cre, never: false, days: {2}, words: 'Only Tuesday'),
      TtLimit(allocations: cre, never: false, days: {4}, positions: {0, 1, 3, 4}, words: 'Only Thursday mornings'),
    ]);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    final p = periodsOf(input);
    final placed = r.placements.where((pl) => cre.contains(pl.allocation)).toList();
    expect(placed.length, 9);
    for (final pl in placed) {
      expect(pl.day == 2 || (pl.day == 4 && {0, 1, 3, 4}.contains(p[pl.period]!.position)), isTrue);
    }
  });

  test('a rule that leaves too few periods explains itself', () {
    final base = school(1, steps: 2000);
    final maths = {
      for (final a in base.allocations)
        if (a.subject == 'Maths') a.id,
    };
    final input = withLimits(base, [
      TtLimit(allocations: maths, never: false, days: {1}, positions: {0, 1}, words: 'Maths only Monday first two'),
    ]);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    final out = r.unplaced.where((u) => maths.contains(u.allocation)).toList();
    expect(out, isNotEmpty);
    expect(out.every((u) => u.reason == TtReason.rules && u.words.contains('Maths only Monday first two')), isTrue);
  });

  test('a "try" rule is broken far less than with no rule', () {
    final base = school(2, steps: 6000);
    final arts = {
      for (final a in base.allocations)
        if (a.subject == 'Arts') a.id,
    };
    int early(TtInput input) {
      final r = solve(input);
      expect(problems(input, r), isEmpty);
      final placed = r.placements.where((pl) => arts.contains(pl.allocation)).toList();
      expect(placed.length, 6);
      return placed.where((pl) => pl.day <= 3).length;
    }

    final free = early(withLimits(base, const []));
    final ruled = early(
      withLimits(base, [
        TtLimit(allocations: arts, never: true, days: {1, 2, 3}, strong: false, words: 'Arts better late in the week'),
      ]),
    );
    expect(ruled, lessThanOrEqualTo(1));
    expect(ruled, lessThan(free));
  });

  test('the same seed gives the same timetable', () {
    String key(TtResult r) => [for (final p in r.placements) '${p.allocation}@${p.day}/${p.period}/${p.span}'].join(',');
    final a = solve(school(8, seed: 42, steps: 20000));
    final b = solve(school(8, seed: 42, steps: 20000));
    final c = solve(school(8, seed: 43, steps: 20000));
    expect(key(a), key(b));
    expect(a.score, b.score);
    expect(key(a), isNot(key(c)));
  });

  test('daily limits: no teacher or class goes over them, doubles count 2', () {
    final base = school(4);
    final input = TtInput(streams: base.streams, allocations: base.allocations, load: 5, lessons: 8, budgetMs: 20000);
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    // 43 lessons a week in 5 days of at most 8 cannot all fit: 3 left out, each with a reason naming the limit
    expect(r.placed, lessThanOrEqualTo(4 * 40));
    expect(r.unplaced, isNotEmpty);
    expect(r.unplaced.any((u) => u.words.contains('a day')), isTrue);
  });

  test('a short Friday: lessons on Friday use only the stand-in periods', () {
    final full = bells('p');
    final short = [
      const TtPeriod('f0', position: 1, starts: 480, ends: 520),
      const TtPeriod('f1', position: 2, starts: 520, ends: 560),
      const TtPeriod('fb', kind: 1, position: 3, starts: 560, ends: 580),
      const TtPeriod('f2', position: 4, starts: 580, ends: 620),
      const TtPeriod('f3', position: 5, starts: 620, ends: 660),
    ];
    final input = TtInput(
      streams: [
        for (var s = 0; s < 2; s++) TtStream('s$s', full, byDay: {5: short}),
      ],
      allocations: [
        for (var s = 0; s < 2; s++)
          for (final sub in subjects.take(6)) TtAllocation(id: 's$s-${sub.$1}', stream: 's$s', subject: sub.$1, teacher: '${sub.$1}-$s', weekly: sub.$2, doubles: sub.$3),
      ],
      budgetMs: 20000,
    );
    final r = solve(input);
    expect(problems(input, r), isEmpty);
    expect(r.placed, r.lessons);
    final friday = r.placements.where((p) => p.day == 5).toList();
    expect(friday, isNotEmpty);
    expect(friday.every((p) => p.period.startsWith('f')), isTrue);
    expect(r.placements.where((p) => p.day != 5).every((p) => p.period.startsWith('p')), isTrue);
    expect(friday.fold<int>(0, (n, p) => n + p.span), lessThanOrEqualTo(2 * 4));
  });

  test('40 classes of 43 lessons fit in about two seconds', () {
    final input = school(40, budgetMs: 2000);
    final r = solve(input);
    // ignore: avoid_print
    print('40 classes: placed ${r.placed} of ${r.lessons} in ${r.millis} ms, score ${r.score}, repeats ${r.repeats}');
    expect(problems(input, r), isEmpty);
    expect(r.millis, lessThan(4000));
    expect(r.placed / r.lessons, greaterThan(0.98));
  });
}

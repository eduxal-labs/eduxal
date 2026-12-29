// Classes with different bell times on the same day: a teacher is never in two overlapping lessons, by clock time, also
// for doubles over a gap, short days of some classes and periods whose positions skip. (lib/timetable/solver.dart)
import 'dart:math';

import 'package:eduxal_school/timetable/solver.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/clash.dart';

List<TtPeriod> bells(String p, {int start = 480, int lesson = 40, int lessons = 6, int gap = 0, int breakAfter = 3, bool skip = false}) {
  final out = <TtPeriod>[];
  var t = start, pos = 1;
  for (var i = 0; i < lessons; i++) {
    if (i > 0) t += gap;
    out.add(TtPeriod('$p$i', position: pos++, starts: t, ends: t + lesson));
    t += lesson;
    if (i + 1 == breakAfter) {
      out.add(TtPeriod('$p-b', kind: 1, position: pos++, starts: t, ends: t + 20));
      t += 20;
    }
    if (skip && i == 1) pos++;
  }
  return out;
}

TtAllocation alloc(String id, String stream, String teacher, int weekly, {int doubles = 0}) => TtAllocation(id: id, stream: stream, subject: id, teacher: teacher, weekly: weekly, doubles: doubles);

void main() {
  test('three classes with times 10 minutes apart share one teacher: no overlap by the clock', () {
    final input = TtInput(
      streams: [TtStream('a', bells('a')), TtStream('b', bells('b', start: 490)), TtStream('c', bells('c', start: 500, lesson: 45))],
      allocations: [for (final s in ['a', 'b', 'c']) alloc('m$s', s, 't', 10, doubles: 2), for (final s in ['a', 'b', 'c']) alloc('e$s', s, 'u$s', 8)],
      budgetMs: 4000,
    );
    final r = solve(input);
    expect(r.placements.length, greaterThan(0));
    expectNoClash(input, r);
  });

  test('a class with a short Friday: on that day it follows the short times, and the teacher is still in one place', () {
    final full = bells('f');
    final short = [for (final p in bells('s').take(4)) p];
    final input = TtInput(
      streams: [TtStream('a', full, byDay: {5: short}), TtStream('b', bells('b', start: 485))],
      allocations: [alloc('ma', 'a', 't', 12, doubles: 2), alloc('mb', 'b', 't', 12, doubles: 2), alloc('ea', 'a', 'x', 10), alloc('eb', 'b', 'y', 10)],
      budgetMs: 4000,
    );
    final r = solve(input);
    expectNoClash(input, r);
    for (final p in r.placements.where((p) => p.stream == 'a' && p.day == 5)) {
      expect(p.period.startsWith('s'), isTrue, reason: 'a lesson of class a on Friday sits in the short day');
    }
  });

  test('a double over a gap in the bell times: the time between the two lessons is theirs, a lesson in it clashes', () {
    // class a: lessons 08:00-08:40 and 08:55-09:35 (a gap of 15 minutes); class b has a lesson period 08:42-08:52 inside it
    final a = [
      const TtPeriod('a0', position: 1, starts: 480, ends: 520),
      const TtPeriod('a1', position: 2, starts: 535, ends: 575),
    ];
    final b = [const TtPeriod('b0', position: 1, starts: 522, ends: 532)];
    final input = TtInput(
      streams: [TtStream('a', a), TtStream('b', b)],
      allocations: [alloc('da', 'a', 't', 2, doubles: 1), alloc('sb', 'b', 't', 1)],
      days: const [1],
      budgetMs: 2000,
    );
    final r = solve(input);
    expectNoClash(input, r);
    // the teacher cannot do the double and the lesson in the gap on the one day
    expect(r.placements.length, 1, reason: 'only one of them fits on the single day');
    expect(r.unplaced.length, 1);
  });

  test('periods whose positions skip are not a double (the school asks for the next position)', () {
    final p = bells('a', lessons: 4, skip: true); // positions 1, 2, 4, 5 ... a lesson after a skip
    final input = TtInput(streams: [TtStream('a', p)], allocations: [alloc('m', 'a', 't', 4, doubles: 2)], budgetMs: 2000);
    final r = solve(input);
    expectNoClash(input, r);
    for (final x in r.placements.where((x) => x.span == 2)) {
      final ps = p.where((q) => q.id == x.period).single;
      expect(p.any((q) => q.position == ps.position + 1 && q.kind == 0), isTrue);
    }
  });

  test('overlapping periods of one class (odd data): the teacher is not asked to be in both', () {
    final a = [
      const TtPeriod('a0', position: 1, starts: 480, ends: 520),
      const TtPeriod('a1', position: 2, starts: 510, ends: 550), // starts before the one before ends
    ];
    final input = TtInput(streams: [TtStream('a', a)], allocations: [alloc('m', 'a', 't', 2)], days: const [1], budgetMs: 1000);
    final r = solve(input);
    expectNoClash(input, r);
    expect(r.placements.length, 1);
  });

  group('random schools', () {
    for (var seed = 1; seed <= 12; seed++) {
      test('seed $seed: classes with their own start, length, gaps and short days', () {
        final rnd = Random(seed);
        final n = 3 + rnd.nextInt(5);
        final streams = <TtStream>[];
        for (var i = 0; i < n; i++) {
          final p = bells('c$i', start: 450 + rnd.nextInt(8) * 5, lesson: [35, 40, 45][rnd.nextInt(3)], lessons: 5 + rnd.nextInt(3), gap: rnd.nextInt(3) == 0 ? 5 : 0, breakAfter: 2 + rnd.nextInt(3));
          final short = rnd.nextBool() ? {5: bells('c${i}s', start: 450 + rnd.nextInt(8) * 5, lessons: 3)} : const <int, List<TtPeriod>>{};
          streams.add(TtStream('c$i', p, byDay: short));
        }
        final teachers = ['t0', 't1', 't2', 't3'];
        final allocs = [
          for (var i = 0; i < n; i++)
            for (var k = 0; k < 4; k++) alloc('a$i-$k', 'c$i', teachers[(i + k) % teachers.length], 4 + rnd.nextInt(4), doubles: k == 0 ? 1 : 0),
        ];
        final input = TtInput(streams: streams, allocations: allocs, seed: seed, budgetMs: 3000, restarts: 3);
        final r = solve(input);
        expect(r.placed, greaterThan(0));
        expectNoClash(input, r);
      });
    }
  });
}

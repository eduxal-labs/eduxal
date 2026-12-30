// The generator with joint lessons: a joint subject is placed once for all its classes and teachers (ABC for Form 4 Blue, Green and Yellow with four
// teachers), never twice at the same time for a class or a teacher, counted once in the daily limits, kept at one time with its doubles; the rest is
// placed around it as before, and just as fast; and when it cannot be placed it says plainly why.
import 'package:eduxal_school/timetable/joint_solver.dart';
import 'package:eduxal_school/timetable/solver.dart';
import 'package:flutter_test/flutter_test.dart';

import 'solver_test.dart' show bells, school;

TtJoint abc(List<String> classes, {int weekly = 3, int doubles = 1, Map<String, String> names = const {}}) {
  final members = [('Arabic', 'tom'), ('Business', 'tina'), ('Computer', 'ben'), ('Computer', 'beth')];
  return TtJoint(
    id: 'abc',
    name: 'ABC',
    weekly: weekly,
    doubles: doubles,
    allocations: [
      for (final c in classes)
        for (final m in members) TtAllocation(id: '$c-${m.$1}-${m.$2}', stream: c, subject: m.$1, teacher: m.$2, weekly: 0),
    ],
    classNames: {for (final c in classes) c: names[c] ?? c},
    teacherNames: {'tom': 'Tom', 'tina': 'Tina', 'ben': 'Ben', 'beth': 'Beth'},
  );
}

void main() {
  test('a joint lesson is one lesson: every class and teacher at one time, doubles kept together, nothing twice', () {
    final p = bells('p');
    final classes = ['a', 'b', 'c'];
    final j = abc(classes);
    final input = TtInput(
      streams: [for (final c in classes) TtStream(c, p)],
      allocations: [
        for (final c in classes) ...[
          TtAllocation(id: '$c-maths', stream: c, subject: 'Maths', teacher: 'tom', weekly: 4, doubles: 1),
          TtAllocation(id: '$c-english', stream: c, subject: 'English', teacher: 'tina', weekly: 4),
        ],
        ...j.allocations,
      ],
      budgetMs: 20000,
    );
    final r = solveWithJoints(input, [j]);
    expect(r.unplaced, isEmpty);
    final mine = r.placements.where((x) => x.allocation.contains('Arabic') || x.allocation.contains('Business') || x.allocation.contains('Computer')).toList();
    // 4 members x 3 classes, 3 lessons a week with one double: each member of each class has the lessons of the whole
    expect(mine.length, 4 * 3 * 2, reason: 'a double and a single: two lessons for each member of each class');
    final at = <String, Set<String>>{};
    for (final x in mine) {
      (at['${x.day}|${x.period}|${x.span}'] ??= {}).add(x.allocation);
    }
    expect(at.length, 2, reason: 'two joint lessons in the week: a double and a single');
    expect(at.values.every((s) => s.length == 12), isTrue, reason: 'all twelve member allocations at each');
    expect(at.keys.where((k) => k.endsWith('|2')).length, 1);
    expect(at.keys.where((k) => k.endsWith('|1')).length, 1);
    // nobody twice: no class and no teacher has two lessons at once, other than the members of one joint lesson
    for (final x in r.placements) {
      for (final y in r.placements) {
        if (identical(x, y) || x.day != y.day) continue;
        final a = input.allocations.firstWhere((q) => q.id == x.allocation), b = input.allocations.firstWhere((q) => q.id == y.allocation);
        if (a.stream != b.stream && a.teacher != b.teacher) continue;
        final xs = p.firstWhere((q) => q.id == x.period), ys = p.firstWhere((q) => q.id == y.period);
        final xe = p[p.indexOf(xs) + x.span - 1].ends, ye = p[p.indexOf(ys) + y.span - 1].ends;
        final overlap = xs.starts < ye && ys.starts < xe;
        final sameLesson =
            x.period == y.period && x.span == y.span && a.subject != 'Maths' && a.subject != 'English' && b.subject != 'Maths' && b.subject != 'English';
        expect(overlap && !sameLesson, isFalse, reason: '${x.allocation} and ${y.allocation} on day ${x.day}');
      }
    }
    // the others are all placed too
    expect(r.placements.where((x) => x.allocation.endsWith('maths')).length, 3 * 3, reason: 'four lessons a week with one double: three units each');
  });

  test('the joint lessons keep to the daily limits once, however many members they have', () {
    final p = bells('p');
    final classes = ['a', 'b'];
    final j = abc(classes, weekly: 2, doubles: 0);
    final input = TtInput(streams: [for (final c in classes) TtStream(c, p)], allocations: j.allocations, lessons: 1, load: 1, budgetMs: 10000);
    final r = solveWithJoints(input, [j]);
    expect(r.unplaced, isEmpty, reason: 'one lesson a day for each class and teacher is enough for two joint lessons on two days');
    expect({for (final x in r.placements) x.day}.length, 2);
  });

  test('when it cannot be placed it says why: classes with no shared time, a teacher always away, a rule', () {
    final p = bells('p');
    // two classes whose bell times never start together
    final q = [for (final x in p) TtPeriod('q${x.id}', kind: x.kind, position: x.position, starts: x.starts + 7, ends: x.ends + 7)];
    final j = abc(['a', 'b'], names: {'a': 'Blue', 'b': 'Green'});
    var r = solveWithJoints(TtInput(streams: [TtStream('a', p), TtStream('b', q)], allocations: j.allocations, budgetMs: 5000), [j]);
    expect(r.unplaced, isNotEmpty);
    expect(r.unplaced.first.words, contains('no time when all its classes'));
    expect(r.unplaced.first.words, contains('Blue'));
    // a teacher away every day
    r = solveWithJoints(
      TtInput(
        streams: [TtStream('a', p), TtStream('b', p)],
        allocations: j.allocations,
        away: [
          for (final d in [1, 2, 3, 4, 5]) TtAway(teacher: 'ben', day: d),
        ],
        budgetMs: 5000,
      ),
      [j],
    );
    expect(r.unplaced.length, 2, reason: 'the double and the single');
    expect(r.unplaced.first.words, contains('Ben'));
    // a rule that must hold: Beth never in any lesson
    final rule = TtLimit(
      allocations: {
        for (final a in j.allocations)
          if (a.teacher == 'beth') a.id,
      },
      never: true,
      days: {1, 2, 3, 4, 5},
      positions: null,
      strong: true,
      words: 'Beth never',
    );
    r = solveWithJoints(TtInput(streams: [TtStream('a', p), TtStream('b', p)], allocations: j.allocations, limits: [rule], budgetMs: 5000), [j]);
    expect(r.unplaced, isNotEmpty);
    expect(r.unplaced.first.words, contains('Beth'));
    expect(r.unplaced.first.words, contains('rules'));
  });

  test('a rule with times of its own on each day is obeyed by day', () {
    final p = bells('p');
    // Tom never in the first lesson on Monday, never in the last lessons on Tuesday: the joint lesson avoids those cells
    final j = abc(['a'], weekly: 4, doubles: 0);
    final rule = TtLimit(
      allocations: {
        for (final a in j.allocations)
          if (a.teacher == 'tom') a.id,
      },
      never: true,
      days: {1, 2},
      positions: {0, 1, 3, 4, 6, 7, 9, 10, 11},
      byDay: {
        1: {0},
        2: {3, 4, 6, 7, 9, 10, 11},
      },
      strong: true,
    );
    final r = solveWithJoints(TtInput(streams: [TtStream('a', p)], allocations: j.allocations, limits: [rule], budgetMs: 10000), [j]);
    for (final x in r.placements.where((x) => x.allocation.contains('tom'))) {
      final pos = p.firstWhere((q) => q.id == x.period).position;
      if (x.day == 1) expect(pos, isNot(0));
      if (x.day == 2) expect({3, 4, 6, 7, 9, 10, 11}.contains(pos), isFalse);
    }
  });

  test('thirty classes with joint subjects solve as fast as without', () {
    final base = school(30, budgetMs: 30000);
    final classes = [for (var s = 0; s < 30; s++) 's$s'];
    // three joint subjects of three classes each, four teachers each, on top of the ordinary work
    final joints = [
      for (var k = 0; k < 3; k++)
        TtJoint(
          id: 'j$k',
          name: 'Joint $k',
          weekly: 3,
          doubles: 1,
          allocations: [
            for (final c in classes.sublist(k * 3, k * 3 + 3))
              for (final m in ['a$k', 'b$k', 'c$k', 'd$k']) TtAllocation(id: '$c-j$k-$m', stream: c, subject: 'Joint $k', teacher: 'jt-$m', weekly: 0),
          ],
        ),
    ];
    final sw = Stopwatch()..start();
    solve(base);
    final plain = sw.elapsedMilliseconds;
    sw.reset();
    // the joint subjects take the place of Computer in their classes, so the week is as full as before and no more
    final jointClasses = {for (final j in joints) ...j.streams};
    final input = TtInput(
      streams: base.streams,
      allocations: [
        for (final a in base.allocations)
          if (!(a.subject == 'Computer' && jointClasses.contains(a.stream))) a,
        for (final j in joints) ...j.allocations,
      ],
      budgetMs: 30000,
    );
    final r = solveWithJoints(input, joints);
    final withJoints = sw.elapsedMilliseconds;
    expect(r.unplaced.where((u) => u.allocation.contains('-j')), isEmpty);
    expect(withJoints, lessThan(plain * 2 + 5000), reason: 'joint lessons are a few: $plain ms without, $withJoints with');
    // keep the others from the lessons the joints took: all placed
    expect(r.unplaced, isEmpty);
    expect(bells('x').length, 12);
  }, timeout: const Timeout(Duration(minutes: 5)));
}

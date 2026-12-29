// Bell times as a week per class: reading, editing, and the actions that save it (lib/timetable/bell_plan.dart).
import 'dart:math';

import 'package:eduxal_school/timetable/bell_plan.dart';
import 'package:flutter_test/flutter_test.dart';

// ---------- builders ----------

BSlot l(int m, {String? name, int gap = 0}) => BSlot(kLesson, m, name: name, gap: gap);
BSlot br([int m = 10]) => BSlot(kBreak, m);
BSlot lu([int m = 40]) => BSlot(kLunch, m);

/// 08:00, four lessons, a break, two lessons, lunch, two lessons.
BDay std([int start = 480]) => BDay(start, [l(40), l(40), br(), l(40), l(40), lu(), l(40), l(40)]);
BDay shortDay() => BDay(480, [l(40), l(40), br(), l(40), l(40)]);

int _n = 0;
String nid() => 'id${(++_n).toString().padLeft(5, '0')}';

const mon2fri = 31;

/// A table set with the classes given as (id, grade, gradeName, name); schedules are added with [addWeek].
BTables school(List<(String, String, String, String)> classes) {
  final t = BTables();
  for (final c in classes) {
    t.streams[c.$1] = BStream(c.$1, c.$4, grade: c.$2, gradeName: c.$3);
  }
  return t;
}

/// Writes a week the way the server would hold it (by the same plan), returns the full schedule's id.
String addWeek(BTables t, String name, BWeek w, {int teaching = mon2fri}) {
  final p = _Make(t, teaching);
  return p.make(name, w);
}

class _Make {
  _Make(this.t, this.teaching);
  final BTables t;
  final int teaching;
  String make(String name, BWeek w) {
    final plan = planBells(_withOne(name), [ClassWant('__tmp', w, name)], teaching: teaching, newId: nid);
    // adopt what the plan made
    for (final a in plan.actions) {
      if (a is ClassSchedule) continue;
      t.apply(a);
    }
    return plan.actions.whereType<ScheduleCreate>().first.id;
  }

  BTables _withOne(String name) {
    final c = t.clone();
    c.streams['__tmp'] = BStream('__tmp', 'tmp');
    return c;
  }
}

void follow(BTables t, String stream, String schedule) => t.streams[stream]!.schedule = schedule;

BWeek weekWith(BDay d, {BDay? friday}) => friday == null ? BWeek.same(d) : BWeek.same(d).with_(5, friday);

BellPlan plan(BTables t, List<ClassWant> wants, {int teaching = mon2fri}) => planBells(t, wants, teaching: teaching, newId: nid);

BTables applied(BTables t, BellPlan p) {
  final c = t.clone();
  for (final a in p.actions) {
    c.apply(a);
  }
  return c;
}

Map<String, Object?> dump(BTables t) => {
  'schedules': {for (final s in t.schedules.values) s.id: (s.name, s.base, s.days)},
  'periods': {for (final p in t.periods.values) p.id: (p.schedule, p.name, p.kind, p.starts, p.ends, p.position)},
  'streams': {for (final s in t.streams.values) s.id: s.schedule},
};

List<T> only<T extends BAct>(BellPlan p) => p.actions.whereType<T>().toList();

void main() {
  group('reading a week', () {
    test('periods come back as the slots they were made from, names the app made stay the app\'s', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      final sid = addWeek(t, 'Day', BWeek.same(std()));
      final d = t.weekOf(sid)!.on(1);
      expect(d, std());
      expect(d.slots.map((s) => s.name), everyElement(isNull));
      expect(d.times.map((x) => x.name).take(4), ['Lesson 1', 'Lesson 2', 'Break', 'Lesson 3']);
      expect(d.times.last, (name: 'Lesson 6', kind: kLesson, starts: 480 + 40 * 2 + 10 + 40 * 2 + 40 + 40, ends: 480 + 40 * 2 + 10 + 40 * 2 + 40 + 80));
    });

    test('odd data opens as it is: gaps, custom names, kind other, positions that skip, overlap', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      t.schedules['s'] = BSchedule('s', 'Old');
      void p(String id, String name, int kind, int a, int b, int pos) => t.periods[id] = BPeriod(id, 's', name, kind, a, b, pos);
      p('p1', 'Assembly', kOther, 450, 470, 1);
      p('p2', 'Period 1', kLesson, 480, 520, 2);
      p('p3', 'Lesson 2', kLesson, 530, 570, 5); // a 10 minute gap, and the app's own name
      p('p4', 'Games', kLesson, 565, 600, 9); // overlaps the one before
      final d = t.weekOf('s')!.on(3);
      expect(d.start, 450);
      expect(d.slots.map((s) => s.gap), [0, 10, 10, -5]);
      expect(d.slots.map((s) => s.name), ['Assembly', 'Period 1', null, 'Games']);
      expect([for (final x in d.times) (x.starts, x.ends)], [(450, 470), (480, 520), (530, 570), (565, 600)]);
      // nothing to save: the same week read again is the same
      expect(BWeek.same(d), t.weekOf('s'));
      // a rewrite of its times changes nothing else, positions stay
      follow(t, 'a', 's');
      final w = t.weekOf('s')!;
      final moved = BWeek.same(d.withStart(460));
      final r = plan(t, [ClassWant('a', moved, 'Grade 1')]);
      expect(only<PeriodCreate>(r), isEmpty);
      expect(only<PeriodDelete>(r), isEmpty);
      expect(only<PeriodEdit>(r), hasLength(4));
      expect(applied(t, r).periods.values.map((p) => p.position).toList(), [1, 2, 5, 9]);
      expect(w, isNot(moved));
    });

    test('a lesson named like the app\'s name for another number is a custom name', () {
      final t = school([('a', 'g', 'G', 'A')]);
      t.schedules['s'] = BSchedule('s', 'S');
      t.periods['p1'] = BPeriod('p1', 's', 'Lesson 2', kLesson, 480, 520, 1);
      expect(t.weekOf('s')!.on(1).slots.single.name, 'Lesson 2');
    });
  });

  group('editing a day', () {
    test('lengths move every later time', () {
      final d = std();
      final e = d.replace(0, l(60));
      expect(e.times[1].starts, 540);
      expect(e.times.last.ends, d.times.last.ends + 20);
    });

    test('drag: a slot goes to another place, and the app\'s names renumber', () {
      final d = BDay(480, [l(40), br(), l(40), lu()]);
      final e = d.move(2, 0);
      expect(e.times.map((x) => x.kind), [kLesson, kLesson, kBreak, kLunch]);
      expect(e.times.map((x) => x.name), ['Lesson 1', 'Lesson 2', 'Break', 'Lunch']);
      expect(e.move(0, 3).times.map((x) => x.name), ['Lesson 1', 'Break', 'Lunch', 'Lesson 2']);
    });

    test('a custom name stays through a drag', () {
      final d = BDay(480, [l(40, name: 'Maths'), l(40), l(40)]);
      expect(d.move(0, 2).times.map((x) => x.name), ['Lesson 1', 'Lesson 2', 'Maths']);
    });

    test('the first slot has no gap', () {
      final d = BDay(480, [l(40, gap: 10), l(40, gap: 5)]);
      expect(d.times.map((x) => x.starts), [480, 525]);
      expect(d.move(1, 0).slots.first.gap, 0);
    });
  });

  group('days follow each other', () {
    test('the first teaching day takes the days that were equal to it', () {
      var w = BWeek.same(std()).with_(5, shortDay());
      w = setDay(w, 1, std(500), mon2fri);
      for (final d in [1, 2, 3, 4]) {
        expect(w.on(d), std(500), reason: 'day $d');
      }
      expect(w.on(5), shortDay());
      expect(w.on(6), std(500), reason: 'Saturday was equal to Monday');
    });

    test('another day changes only itself', () {
      final w = setDay(BWeek.same(std()), 3, shortDay(), mon2fri);
      expect(w.on(3), shortDay());
      expect([1, 2, 4, 5].map((d) => w.on(d)), everyElement(std()));
    });

    test('the first teaching day is the first of the school\'s days, not Monday', () {
      const tueToSat = 2 | 4 | 8 | 16 | 32;
      final w = setDay(BWeek.same(std()), 2, shortDay(), tueToSat);
      expect(w.on(1), shortDay(), reason: 'Monday was equal to Tuesday');
      final x = setDay(BWeek.same(std()), 1, shortDay(), tueToSat);
      expect(x.on(1), shortDay());
      expect(x.on(2), std());
    });
  });

  group('a week cut into stored parts', () {
    test('the day most teaching days use is the full one', () {
      final w = BWeek.same(std()).with_(5, shortDay());
      final d = decompose(w, mon2fri);
      expect(d.full, std());
      expect(d.stands.single.mask, 16);
      expect(d.stands.single.day, shortDay());
    });

    test('days with the same difference share one stand-in', () {
      final w = BWeek.same(std()).with_(4, shortDay()).with_(5, shortDay());
      final d = decompose(w, mon2fri);
      expect(d.stands, hasLength(1));
      expect(d.stands.single.mask, 8 | 16);
    });

    test('on a tie the longer day is the full one', () {
      final w = BWeek([std(), std(), shortDay(), shortDay(), shortDay(), std(), std()]);
      // Mon Tue std (2), Wed Thu Fri short (3): the short is the majority
      expect(decompose(w, mon2fri).full, shortDay());
      final tie = BWeek([std(), std(), shortDay(), shortDay(), std(), shortDay(), std()]);
      // teaching days Mon-Thu: std 2, short 2 -> the longer one
      expect(decompose(tie, 15).full, std());
    });

    test('Saturday that nobody teaches does not decide', () {
      final w = BWeek([shortDay(), shortDay(), shortDay(), shortDay(), shortDay(), std(), std()]);
      expect(decompose(w, mon2fri).full, shortDay());
    });
  });

  group('saving', () {
    test('a school from nothing: the first grade makes a schedule, the next copies share it', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue'), ('b', 'g2', 'Grade 2', 'Blue'), ('c', 'g3', 'Grade 3', 'Blue')]);
      final r1 = plan(t, [ClassWant('a', BWeek.same(std()), 'Grade 1')]);
      expect(only<ScheduleCreate>(r1), hasLength(1));
      expect(only<ScheduleCreate>(r1).single.name, 'Grade 1');
      expect(only<PeriodCreate>(r1).map((p) => p.position), [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(r1.actions.last, isA<ClassSchedule>());
      expect(r1.actions.indexWhere((a) => a is PeriodCreate), greaterThan(r1.actions.indexWhere((a) => a is ScheduleCreate)));
      final t1 = r1.after;
      final r2 = plan(t1, [ClassWant('b', BWeek.same(std()), 'Grade 2')]);
      expect(r2.actions, hasLength(1));
      expect(r2.actions.single, isA<ClassSchedule>());
      final t2 = r2.after;
      expect(t2.streams['b']!.schedule, t2.streams['a']!.schedule);
      final r3 = plan(t2, [ClassWant('a', BWeek.same(std()), 'Grade 1'), ClassWant('b', BWeek.same(std()), 'Grade 2')]);
      expect(r3.actions, isEmpty, reason: 'an unchanged week sends nothing');
    });

    test('the first grade of a shared schedule changes it in place, the copies follow, nothing else is made', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue'), ('b', 'g2', 'Grade 2', 'Blue'), ('c', 'g3', 'Grade 3', 'Blue')]);
      final s = addWeek(t, 'Grade 1', BWeek.same(std()));
      for (final c in ['a', 'b', 'c']) {
        follow(t, c, s);
      }
      final r = plan(t, [ClassWant('a', BWeek.same(std(450)), 'Grade 1')]);
      expect(r.actions.every((a) => a is PeriodEdit), isTrue);
      expect(r.actions, hasLength(8));
      final after = applied(t, r);
      for (final c in ['b', 'c']) {
        expect(after.weekOf(after.streams[c]!.schedule), BWeek.same(std(450)));
        expect(after.streams[c]!.schedule, s);
      }
    });

    test('another grade changing a shared schedule gets one of its own, named after it', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue'), ('b', 'g2', 'Grade 2', 'Blue'), ('c', 'g3', 'Grade 3', 'Blue')]);
      final s = addWeek(t, 'Grade 1', BWeek.same(std()));
      for (final c in ['a', 'b', 'c']) {
        follow(t, c, s);
      }
      final r = plan(t, [ClassWant('b', BWeek.same(std(500)), 'Grade 2')]);
      expect(only<ScheduleCreate>(r).single.name, 'Grade 2');
      final after = applied(t, r);
      expect(after.streams['a']!.schedule, s);
      expect(after.streams['c']!.schedule, s);
      expect(after.weekOf(after.streams['a']!.schedule), BWeek.same(std()));
      expect(after.weekOf(after.streams['b']!.schedule), BWeek.same(std(500)));
    });

    test('a changed week equal to another grade\'s shares that one', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue'), ('b', 'g2', 'Grade 2', 'Blue'), ('c', 'g3', 'Grade 3', 'Blue')]);
      final s1 = addWeek(t, 'Grade 1', BWeek.same(std()));
      final s3 = addWeek(t, 'Grade 3', BWeek.same(shortDay()));
      follow(t, 'a', s1);
      follow(t, 'b', s1);
      follow(t, 'c', s3);
      final r = plan(t, [ClassWant('b', BWeek.same(shortDay()), 'Grade 2')]);
      expect(r.actions.single, isA<ClassSchedule>());
      expect((r.actions.single as ClassSchedule).schedule, s3);
    });

    test('the first grade moving onto another grade\'s week takes its copies with it, and the old schedule goes', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue'), ('b', 'g2', 'Grade 2', 'Blue'), ('c', 'g3', 'Grade 3', 'Blue')]);
      final s1 = addWeek(t, 'Grade 1', BWeek.same(std()));
      final s3 = addWeek(t, 'Grade 3', BWeek.same(shortDay()));
      follow(t, 'a', s1);
      follow(t, 'b', s1);
      follow(t, 'c', s3);
      final r = plan(t, [ClassWant('a', BWeek.same(shortDay()), 'Grade 1')]);
      final after = applied(t, r);
      expect(after.streams.values.map((s) => s.schedule), everyElement(s3));
      expect(after.schedules.containsKey(s1), isFalse);
      expect(after.periods.values.every((p) => p.schedule == s3), isTrue);
    });

    test('a short Friday makes one stand-in; making it the same again takes it away', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      final r1 = plan(t, [ClassWant('a', weekWith(std(), friday: shortDay()), 'Grade 1')]);
      final creates = only<ScheduleCreate>(r1);
      expect(creates, hasLength(2));
      expect(creates[1].base, creates[0].id);
      expect(creates[1].days, 16);
      expect(creates[1].name, 'Grade 1 · Fri');
      final t1 = applied(t, r1);
      expect(t1.weekOf(t1.streams['a']!.schedule), weekWith(std(), friday: shortDay()));
      final r2 = plan(t1, [ClassWant('a', BWeek.same(std()), 'Grade 1')]);
      expect(only<ScheduleDelete>(r2), hasLength(1));
      final t2 = applied(t1, r2);
      expect(t2.schedules.values.where((s) => s.base != null), isEmpty);
      expect(t2.weekOf(t2.streams['a']!.schedule), BWeek.same(std()));
    });

    test('the short day moves from Friday to Thursday and Friday', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      final t1 = applied(t, plan(t, [ClassWant('a', weekWith(std(), friday: shortDay()), 'Grade 1')]));
      final w = BWeek.same(std()).with_(4, shortDay()).with_(5, shortDay());
      final r = plan(t1, [ClassWant('a', w, 'Grade 1')]);
      expect(only<ScheduleDays>(r).single.days, 8 | 16);
      expect(only<ScheduleCreate>(r), isEmpty);
      final t2 = applied(t1, r);
      expect(t2.weekOf(t2.streams['a']!.schedule), w);
      expect(t2.schedules.values.firstWhere((s) => s.base != null).name, 'Grade 1 · Thu to Fri'.replaceAll(' to ', ', '), reason: 'two days are listed, not run');
    });

    test('the day most days use becomes the full schedule', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      final t1 = applied(t, plan(t, [ClassWant('a', weekWith(std(), friday: shortDay()), 'Grade 1')]));
      // now four short days and one long one
      final w = BWeek([shortDay(), shortDay(), shortDay(), shortDay(), std(), shortDay(), shortDay()]);
      final t2 = applied(t1, plan(t1, [ClassWant('a', w, 'Grade 1')]));
      expect(t2.weekOf(t2.streams['a']!.schedule), w);
      final full = t2.schedules[t2.streams['a']!.schedule]!;
      expect(BDay.fromRows(t2.periodsOf(full.id)), shortDay());
      expect(t2.schedules.values.where((s) => s.base != null), hasLength(1));
    });

    test('positions are never renumbered: new periods go after the last one, old ones leave from the end', () {
      final t = school([('a', 'g', 'G', 'A')]);
      t.schedules['s'] = BSchedule('s', 'S');
      for (final (i, pos) in [1, 2, 5].indexed) {
        t.periods['p$i'] = BPeriod('p$i', 's', 'Lesson ${i + 1}', kLesson, 480 + 40 * i, 520 + 40 * i, pos);
      }
      follow(t, 'a', 's');
      final more = plan(t, [ClassWant('a', BWeek.same(BDay(480, [l(40), l(40), l(40), br(), l(40)])), 'G')]);
      final created = only<PeriodCreate>(more);
      expect(created.map((p) => p.position), [6, 7]);
      expect(only<PeriodEdit>(more), isEmpty, reason: 'the three that were there stay as they are');
      expect(applied(t, more).periods.values.map((p) => p.position).toList(), [1, 2, 5, 6, 7]);
    });

    test('a break added in the middle edits in place when no lesson sits in what changes', () {
      final t = school([('a', 'g', 'G', 'A')]);
      final s = addWeek(t, 'G', BWeek.same(BDay(480, [l(40), l(40), l(40)])));
      follow(t, 'a', s);
      final r = plan(t, [ClassWant('a', BWeek.same(BDay(480, [l(40), br(), l(40), l(40)])), 'G')]);
      expect(applied(t, r).weekOf(s), BWeek.same(BDay(480, [l(40), br(), l(40), l(40)])));
      expect(only<ScheduleCreate>(r), isEmpty);
    });

    test('a week with no lesson, or past midnight, is not saved', () {
      final t = school([('a', 'g', 'G', 'A')]);
      expect(() => plan(t, [ClassWant('a', BWeek.empty, 'G')]), throwsA(isA<BellProblem>()));
      expect(() => plan(t, [ClassWant('a', BWeek.same(BDay(480, [br()])), 'G')]), throwsA(isA<BellProblem>()));
      expect(() => plan(t, [ClassWant('a', BWeek.same(BDay(1400, [l(60)])), 'G')]), throwsA(isA<BellProblem>()));
      expect(weekProblem(BWeek.same(BDay(1400, [l(40)])), mon2fri), isNull);
      expect(weekProblem(BWeek.same(BDay(1400, [l(41)])), mon2fri), contains('midnight'));
    });

    test('names are unique, 60 letters at most, and clashes get a number', () {
      final long = 'G' * 70;
      final t = school([('a', 'g1', 'x', 'A'), ('b', 'g2', 'x', 'B'), ('c', 'g3', 'x', 'C')]);
      final r1 = plan(t, [ClassWant('a', BWeek.same(std()), long)]);
      expect(only<ScheduleCreate>(r1).single.name.length, 60);
      final t1 = r1.after;
      final r2 = plan(t1, [ClassWant('b', BWeek.same(shortDay()), long)]);
      final n2 = only<ScheduleCreate>(r2).single.name;
      expect(n2.length, lessThanOrEqualTo(60));
      expect(n2, isNot(only<ScheduleCreate>(r1).single.name));
      final r3 = plan(r2.after, [ClassWant('c', BWeek.same(std(400)), long)]);
      final names = {for (final s in r3.after.schedules.values) s.name};
      expect(names.length, 3);
    });

    test('a class with its own times gets a schedule named after it; Reset goes back to the grade\'s', () {
      final t = school([('a', 'g4', 'Grade 4', '4 East'), ('b', 'g4', 'Grade 4', '4 West')]);
      final t1 = applied(t, plan(t, [ClassWant('a', BWeek.same(std()), 'Grade 4'), ClassWant('b', BWeek.same(std()), 'Grade 4')]));
      expect(t1.schedules.length, 1);
      final r = plan(t1, [ClassWant('b', BWeek.same(shortDay()), '4 West')]);
      expect(only<ScheduleCreate>(r).single.name, '4 West');
      final t2 = applied(t1, r);
      expect(t2.weekOf(t2.streams['a']!.schedule), BWeek.same(std()));
      expect(t2.weekOf(t2.streams['b']!.schedule), BWeek.same(shortDay()));
      final back = plan(t2, [ClassWant('b', BWeek.same(std()), 'Grade 4')]);
      expect(back.actions.whereType<ClassSchedule>(), hasLength(1));
      final t3 = applied(t2, back);
      expect(t3.streams['b']!.schedule, t3.streams['a']!.schedule);
      expect(t3.schedules.length, 1, reason: 'the class\'s own schedule is gone');
    });

    test('a schedule nobody follows is not kept when no lesson sits in it, and is when one does', () {
      for (final keep in [false, true]) {
        final t = school([('a', 'g', 'G', 'A')]);
        final s = addWeek(t, 'G', BWeek.same(std()));
        follow(t, 'a', s);
        final other = addWeek(t, 'Other', BWeek.same(shortDay()));
        follow(t, 'a', other);
        // the class is on 'Other'; schedule 's' has nobody
        final r = plan(t, [ClassWant('a', BWeek.same(std()), 'G')]);
        expect(r.after.weekOf(r.after.streams['a']!.schedule), BWeek.same(std()));
        if (keep) t.used.add(t.periodsOf(other).first.id);
        final r2 = plan(t, [ClassWant('a', BWeek.same(std(600)), 'G')]);
        if (keep) {
          // 'other' has a lesson in its first period: its times may change (in place) and nothing disappears
          expect(r2.after.periods.containsKey(t.periodsOf(other).first.id), isTrue);
        }
      }
    });
  });

  group('timetables are not broken', () {
    BTables withLessons() {
      final t = school([('a', 'g1', 'Grade 1', 'Blue'), ('b', 'g2', 'Grade 2', 'Blue')]);
      final s = addWeek(t, 'Grade 1', BWeek.same(std()));
      follow(t, 'a', s);
      follow(t, 'b', s);
      // lessons of a published timetable in the first, second and fourth periods of Monday and Friday
      final ps = t.periodsOf(s);
      for (final i in [0, 1, 3]) {
        t.used.add(ps[i].id);
        for (final d in [1, 5]) {
          t.live.add((day: d, period: ps[i].id));
        }
      }
      return t;
    }

    test('only times change: in place', () {
      final t = withLessons();
      final r = plan(t, [ClassWant('a', BWeek.same(std(450)), 'Grade 1')]);
      expect(only<ScheduleCreate>(r), isEmpty);
      final after = applied(t, r);
      expect(after.used.every(after.periods.containsKey), isTrue);
    });

    test('a break in front of a used lesson makes a new schedule; the old one is left alone, both classes move', () {
      final t = withLessons();
      final want = BWeek.same(BDay(480, [l(40), br(), l(40), l(40), br(), l(40), l(40), lu(), l(40), l(40)]));
      final before = dump(t);
      final r = plan(t, [ClassWant('a', want, 'Grade 1')]);
      final after = applied(t, r);
      final old = t.streams['a']!.schedule!;
      for (final p in t.periodsOf(old)) {
        final q = after.periods[p.id]!;
        expect((q.name, q.kind, q.starts, q.ends, q.position), (p.name, p.kind, p.starts, p.ends, p.position));
      }
      expect(after.streams['a']!.schedule, isNot(old));
      expect(after.streams['b']!.schedule, after.streams['a']!.schedule, reason: 'the copy follows');
      expect(after.schedules.containsKey(old), isTrue, reason: 'lessons sit in it');
      expect(after.weekOf(after.streams['b']!.schedule), want);
      expect(dump(t), before, reason: 'the plan did not touch the tables it started from');
    });

    test('taking away the last periods that lessons sit in makes a new schedule', () {
      final t = withLessons();
      final r = plan(t, [ClassWant('a', BWeek.same(BDay(480, [l(40)])), 'Grade 1')]);
      expect(only<ScheduleCreate>(r), hasLength(1));
      expect(applied(t, r).used.every(r.after.periods.containsKey), isTrue);
    });

    test('taking away unused periods from the end stays in place', () {
      final t = withLessons();
      final r = plan(t, [ClassWant('a', BWeek.same(BDay(480, [l(40), l(40), br(), l(40), l(40)])), 'Grade 1')]);
      expect(only<ScheduleCreate>(r), isEmpty);
      expect(only<PeriodDelete>(r), hasLength(3));
    });

    test('a short Friday where lessons sit in the full periods is a new schedule, not a stand-in on the old one', () {
      final t = withLessons();
      final r = plan(t, [ClassWant('a', weekWith(std(), friday: shortDay()), 'Grade 1')]);
      final after = applied(t, r);
      final old = t.streams['a']!.schedule!;
      expect(after.variantsOf(old), isEmpty, reason: 'no stand-in hangs on the old schedule');
      expect(after.weekOf(after.streams['a']!.schedule), weekWith(std(), friday: shortDay()));
      for (final lesson in t.live) {
        expect(after.slotFits(lesson), isTrue);
      }
    });

    test('the days of a stand-in that lessons sit in are not changed: a new schedule', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      final s = addWeek(t, 'G', weekWith(std(), friday: shortDay()));
      follow(t, 'a', s);
      final v = t.variantsOf(s).single;
      final vp = t.periodsOf(v.id).first.id;
      t.used.add(vp);
      t.live.add((day: 5, period: vp));
      final r = plan(t, [ClassWant('a', BWeek.same(std()).with_(4, shortDay()), 'Grade 1')]);
      final after = applied(t, r);
      expect(after.schedules[v.id]!.days, 16);
      expect(after.weekOf(after.streams['a']!.schedule), BWeek.same(std()).with_(4, shortDay()));
      expect(after.slotFits((day: 5, period: vp)), isTrue);
    });

    test('a stand-in with lessons may change its times in place', () {
      final t = school([('a', 'g1', 'Grade 1', 'Blue')]);
      final s = addWeek(t, 'G', weekWith(std(), friday: shortDay()));
      follow(t, 'a', s);
      final v = t.variantsOf(s).single;
      final vp = t.periodsOf(v.id).first.id;
      t.used.add(vp);
      t.live.add((day: 5, period: vp));
      final r = plan(t, [ClassWant('a', weekWith(std(), friday: shortDay().withStart(500)), 'Grade 1')]);
      expect(only<ScheduleCreate>(r), isEmpty);
      expect(applied(t, r).slotFits((day: 5, period: vp)), isTrue);
    });
  });

  group('words', () {
    test('who follows whom', () {
      final all = ['Grade 1', 'Grade 2', 'Grade 3', 'Grade 4', 'Grade 5', 'Grade 6'];
      expect(followWords(['Grade 2', 'Grade 3', 'Grade 4', 'Grade 5', 'Grade 6'], all), 'Grades 2 to 6 follow these times.');
      expect(followWords(['Grade 3'], all), 'Grade 3 follows these times.');
      expect(followWords(['Grade 2', 'Grade 3'], all), 'Grades 2 and 3 follow these times.');
      expect(followWords(['Grade 2', 'Grade 4', 'Grade 6'], all), 'Grades 2, 4 and 6 follow these times.');
      expect(followWords(['PP1', 'PP2', 'PP3'], ['PP1', 'PP2', 'PP3', 'PP4']), 'PP1 to PP3 follow these times.');
      expect(followWords([], all), '');
    });

    test('short days in words', () {
      expect(shortDays(16), 'Fri');
      expect(shortDays(8 | 16), 'Thu, Fri');
      expect(shortDays(1 | 2 | 4), 'Mon to Wed');
    });
  });

  group('random edits', () {
    tearDownAll(() => print('random edits: $_counts'));
    for (var seed = 1; seed <= 1500; seed++) {
      test('seed $seed', () => _property(seed));
    }
  });
}

// ---------- the property test ----------

final _counts = <String, int>{};
void _stats(String k) => _counts[k] = (_counts[k] ?? 0) + 1;

BDay _randDay(Random r) {
  final start = 360 + r.nextInt(200);
  final n = 1 + r.nextInt(9);
  final slots = <BSlot>[];
  for (var i = 0; i < n; i++) {
    final k = r.nextInt(10);
    final kind = k < 6 ? kLesson : (k < 8 ? kBreak : (k < 9 ? kLunch : kOther));
    final name = r.nextInt(8) == 0 ? ['Assembly', 'Prayers', 'Games', 'Clubs'][r.nextInt(4)] : null;
    slots.add(BSlot(kind, 5 + r.nextInt(18) * 5, name: name, gap: r.nextInt(12) == 0 ? r.nextInt(15) - 3 : 0));
  }
  if (!slots.any((s) => s.kind == kLesson)) slots[0] = const BSlot(kLesson, 40);
  return BDay(start, slots);
}

BDay _tweak(Random r, BDay d) {
  switch (r.nextInt(6)) {
    case 0:
      return d.withStart(max(0, d.start + (r.nextInt(5) - 2) * 10));
    case 1:
      if (d.slots.isEmpty) return d;
      final i = r.nextInt(d.slots.length);
      return d.replace(i, d.slots[i].copyWith(minutes: 5 + r.nextInt(18) * 5));
    case 2:
      return d.add(BSlot(r.nextBool() ? kLesson : kBreak, 5 + r.nextInt(10) * 5));
    case 3:
      return d.slots.length > 1 ? d.removeAt(r.nextInt(d.slots.length)) : d;
    case 4:
      return d.slots.length > 1 ? d.move(r.nextInt(d.slots.length), r.nextInt(d.slots.length)) : d;
    default:
      if (d.slots.isEmpty) return d;
      final i = r.nextInt(d.slots.length);
      return d.replace(i, d.slots[i].copyWith(kind: r.nextInt(4)));
  }
}

BWeek _randWeek(Random r) {
  final a = _randDay(r);
  var w = BWeek.same(a);
  for (var k = r.nextInt(3); k > 0; k--) {
    final b = _tweak(r, a);
    for (var d = 1; d <= 7; d++) {
      if (r.nextInt(4) == 0) w = w.with_(d, b);
    }
  }
  return w;
}

bool _ok(BWeek w, int teaching) => weekProblem(w, teaching) == null;

void _property(int seed) {
  final r = Random(seed);
  _n = seed * 1000;
  final teaching = [31, 31, 63, 62, 15][r.nextInt(5)];
  // the school
  final grades = 1 + r.nextInt(4);
  final classes = <(String, String, String, String)>[];
  for (var g = 0; g < grades; g++) {
    for (var c = 0; c < 1 + r.nextInt(3); c++) {
      classes.add(('c$g$c', 'g$g', 'Grade ${g + 1}', 'Grade ${g + 1} ${'ABC'[c]}'));
    }
  }
  final t = school(classes);
  // closed classes
  final kinds = <BWeek>[];
  for (var k = 1 + r.nextInt(4); k > 0; k--) {
    final w = _randWeek(r);
    if (_ok(w, teaching)) kinds.add(w);
  }
  if (kinds.isEmpty) kinds.add(BWeek.same(std()));
  final ids = <String>[];
  for (var i = 0; i < kinds.length; i++) {
    ids.add(addWeek(t, r.nextInt(3) == 0 ? 'Bells $i' : 'Grade ${i + 1}', kinds[i], teaching: teaching));
  }
  for (final s in t.streams.values.toList()) {
    if (r.nextInt(6) == 0) continue; // no schedule yet
    follow(t, s.id, ids[r.nextInt(ids.length)]);
  }
  final streams = t.streams.values.toList();
  // some classes closed (they still follow a schedule)
  final closed = {for (final s in streams) if (r.nextInt(10) == 0) s.id};
  for (final id in closed) {
    final s = t.streams[id]!;
    t.streams[id] = BStream(s.id, s.name, grade: s.grade, gradeName: s.gradeName, schedule: s.schedule, closed: true);
  }
  // lessons of a draft or published timetable, and an archived one
  final withLessons = r.nextInt(3) == 0;
  for (final s in t.streams.values) {
    final sid = s.schedule;
    if (!withLessons || sid == null || r.nextInt(3) == 0) continue;
    final fam = [sid, ...t.variantsOf(sid).map((v) => v.id)];
    for (final f in fam) {
      for (final p in t.periodsOf(f)) {
        if (p.kind != kLesson || r.nextInt(3) != 0) continue;
        t.used.add(p.id);
        for (var d = 1; d <= 7; d++) {
          if (r.nextInt(3) == 0 && t.slotFits((day: d, period: p.id))) t.live.add((day: d, period: p.id));
        }
      }
    }
  }
  for (final s in t.schedules.values) {
    if (withLessons && r.nextInt(12) == 0) {
      final ps = t.periodsOf(s.id);
      if (ps.isNotEmpty) t.used.add(ps[r.nextInt(ps.length)].id); // archived lessons
    }
  }

  // what is wanted
  final wants = <ClassWant>[];
  final open = t.streams.values.where((s) => !s.closed).toList();
  final mode = r.nextInt(4);
  if (mode == 0) {
    // a whole grade gets one new week (a tweak of what its first class has, or another class's week)
    final g = 'g${r.nextInt(grades)}';
    final mine = open.where((s) => s.grade == g).toList();
    if (mine.isEmpty) return;
    final base = t.weekOf(mine.first.schedule) ?? kinds.first;
    var w = base;
    for (var d = 1 + r.nextInt(7); d > 0; d--) {
      final day = r.nextInt(7) + 1;
      w = setDay(w, day, _tweak(r, w.on(day)), teaching);
    }
    if (r.nextInt(3) == 0) w = t.weekOf(open[r.nextInt(open.length)].schedule) ?? w;
    if (!_ok(w, teaching)) return;
    for (final s in mine) {
      wants.add(ClassWant(s.id, w, mine.first.gradeName));
    }
  } else {
    for (final s in open) {
      if (r.nextInt(3) != 0) continue;
      var w = t.weekOf(s.schedule) ?? kinds.first;
      switch (r.nextInt(4)) {
        case 0:
          w = t.weekOf(open[r.nextInt(open.length)].schedule) ?? w;
        case 1:
          w = kinds[r.nextInt(kinds.length)];
        default:
          w = setDay(w, r.nextInt(7) + 1, _tweak(r, w.on(r.nextInt(7) + 1)), teaching);
          if (r.nextBool()) w = setDay(w, r.nextInt(7) + 1, _tweak(r, w.on(r.nextInt(7) + 1)), teaching);
      }
      if (!_ok(w, teaching)) continue;
      wants.add(ClassWant(s.id, w, r.nextBool() ? s.gradeName : s.name));
    }
  }
  if (wants.isEmpty) return;

  final start = t.clone();
  final startDump = dump(start);
  final p = planBells(t, wants, teaching: teaching, newId: nid);
  _stats('plans');
  if (p.actions.isEmpty) _stats('nothing');
  if (p.actions.any((a) => a is PeriodEdit)) _stats('edits');
  if (p.actions.any((a) => a is ScheduleCreate)) _stats('new schedule');
  if (p.actions.any((a) => a is ScheduleCreate && a.base != null)) _stats('new stand-in');
  if (p.actions.any((a) => a is ScheduleDays)) _stats('days');
  if (p.actions.any((a) => a is ScheduleDelete)) _stats('delete');
  if (p.actions.any((a) => a is PeriodDelete)) _stats('period delete');
  if (p.actions.any((a) => a is ClassSchedule)) _stats('class moves');
  if (start.used.isNotEmpty && p.actions.any((a) => a is ScheduleCreate) && start.live.isNotEmpty) _stats('new with lessons');
  expect(dump(t), startDump, reason: 'the tables a plan starts from are not changed');

  // the same list on the starting tables: the server's rules accept it and give the same tables
  final again = start.clone();
  for (final a in p.actions) {
    again.apply(a);
  }
  expect(dump(again), dump(p.after));
  final after = again;

  // every class wanted has its week
  for (final w in wants) {
    expect(after.weekOf(after.streams[w.stream]!.schedule), w.week, reason: 'class ${w.stream}');
  }
  // others change only when they follow: their schedule was the first user's
  final wanted = {for (final w in wants) w.stream};
  for (final s in open) {
    if (wanted.contains(s.id)) continue;
    final was = start.weekOf(s.schedule);
    final now = after.weekOf(after.streams[s.id]!.schedule);
    if (was == now) continue;
    final sch = s.schedule;
    final firstUser = start.openUsers(sch!).first;
    expect(wanted.contains(firstUser.id), isTrue, reason: '${s.id} changed without the first class of its schedule being changed');
  }
  // closed classes keep what they had unless they followed in place
  for (final s in t.streams.values.where((s) => s.closed)) {
    final now = after.streams[s.id]!.schedule;
    if (now != s.schedule) fail('a closed class was moved');
  }
  // positions are unique, nothing used disappears, a used lesson stays a lesson
  final seen = <String>{};
  for (final q in after.periods.values) {
    expect(seen.add('${q.schedule}|${q.position}'), isTrue, reason: 'a position twice');
  }
  for (final id in start.used) {
    final was = start.periods[id]!;
    final q = after.periods[id];
    expect(q, isNotNull, reason: 'a used period went');
    expect(q!.schedule, was.schedule);
    if (was.kind == kLesson) expect(q.kind, kLesson, reason: 'a used lesson became something else');
  }
  // lessons of timetables still sit where their schedule has them
  for (final l in start.live) {
    if (start.slotFits(l)) expect(after.slotFits(l), isTrue, reason: 'a lesson no longer fits its bell times');
  }
  // names unique, classes on full schedules, stand-ins do not share a day
  expect({for (final s in after.schedules.values) s.name}.length, after.schedules.length);
  for (final s in after.streams.values) {
    if (s.schedule != null) expect(after.schedules[s.schedule]!.base, isNull);
  }
  for (final s in after.schedules.values.where((s) => s.base == null)) {
    var seenDays = 0;
    for (final v in after.variantsOf(s.id)) {
      expect(seenDays & v.days!, 0, reason: 'a day twice');
      seenDays |= v.days!;
    }
  }
  // a grade with the same times shares: no two open classes with an equal week on different schedules among those wanted
  final byWeek = <BWeek, String>{};
  for (final w in wants) {
    final sch = after.streams[w.stream]!.schedule!;
    final other = byWeek[w.week];
    if (other != null) expect(sch, other, reason: 'the same times, two schedules');
    byWeek[w.week] = sch;
  }
}

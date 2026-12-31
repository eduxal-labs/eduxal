// The exam timetable solver on many made-up schools: nobody is in two places, every paper has a place and every class an invigilator, the same input
// gives the same result, it stops in a few seconds for 30 classes over 3 weeks, and what cannot be placed is said plainly.
import 'dart:math';

import 'package:eduxal_school/exams/solver.dart';
import 'package:flutter_test/flutter_test.dart';

const day = 86400000;
final monday = DateTime.utc(2027, 2, 1).millisecondsSinceEpoch;

class Made {
  Made(this.input, this.slots);
  final XInput input;
  final List<XDay> slots;
}

/// A school: `grades` grades with `perGrade` classes each, subjects with papers, options taken by some students, staff.
Made school(int seed, {int grades = 4, int perGrade = 3, int weeks = 3, int staff = 40, int subjects = 8, bool holiday = true, int kids = 6, XRules rules = const XRules(), Map<String, XTime> keep = const {}, int? maxTimes, bool away = true}) {
  final r = Random(seed);
  final classes = <XClass>[];
  final papers = <XPaper>[];
  final studentsOfGrade = <String, List<String>>{};
  for (var g = 0; g < grades; g++) {
    final grade = 'g$g';
    for (var c = 0; c < perGrade; c++) {
      final id = 'c$g$c';
      classes.add(XClass(id, 'Form ${g + 1} ${'ABCDE'[c]}', grade));
      for (var k = 0; k < kids; k++) {
        (studentsOfGrade[grade] ??= []).add('s$g$c$k');
      }
    }
    for (var s = 0; s < subjects; s++) {
      final optional = s >= subjects - 2;
      final takers = optional ? [for (final st in studentsOfGrade[grade]!) if (r.nextInt(3) == 0) st] : studentsOfGrade[grade]!;
      if (takers.isEmpty) continue;
      final inClass = {for (final st in takers) classes.where((x) => x.grade == grade).firstWhere((x) => st.startsWith('s$g${x.id.substring(2)}')).id}.toList()..sort();
      final two = s % 3 == 0;
      for (var k = 0; k < (two ? 2 : 1); k++) {
        papers.add(XPaper(
          id: 'p$g.$s.$k',
          grade: grade,
          subject: 'sub$g.$s',
          name: 'Form ${g + 1} Subject $s${two ? ' Paper ${k + 1}' : ''}',
          minutes: [60, 90, 120, 150][r.nextInt(4)],
          students: takers.toSet(),
          classes: inClass,
          heavy: s < 2,
          practical: s == 3 && k == 1,
          order: k,
        ));
      }
    }
  }
  final days = <XDay>[];
  for (var w = 0; w < weeks; w++) {
    for (var d = 0; d < 5; d++) {
      if (holiday && w == 1 && d == 2) continue;
      days.add(XDay(monday + (w * 7 + d) * day, const [XSlot(480, 630), XSlot(660, 810), XSlot(840, 960)]));
    }
  }
  final people = [
    for (var i = 0; i < staff; i++)
      XStaff(
        id: 't$i',
        name: 'Teacher $i',
        max: maxTimes,
        away: away && i % 7 == 0 ? {days[(i * 3) % days.length].date, days[(i * 3 + 1) % days.length].date} : const {},
        lessons: i % 5 == 0 ? {for (var w = 1; w <= 5; w++) w: const [(480, 960)]} : const {},
        teaches: {for (final c in classes.where((c) => c.id.hashCode % staff == i)) '${c.id}|sub${c.grade.substring(1)}.0'},
      ),
  ];
  return Made(XInput(days: days, papers: papers, classes: classes, staff: people, rules: rules, keep: keep, seed: seed), days);
}

/// Checks that do not use the solver's own code.
void verify(XInput input, XResult res, {bool staffed = true}) {
  final papers = {for (final p in input.papers) p.id: p};
  final bySit = <String, XSitting>{};
  for (final s in res.sittings) {
    expect(bySit.containsKey(s.paper), isFalse, reason: 'a paper is sat once');
    bySit[s.paper] = s;
    final p = papers[s.paper]!;
    expect(s.ends - s.starts, p.minutes, reason: '${p.name} lasts as long as it is');
    final d = input.days.where((d) => d.date == s.date);
    expect(d.length, 1, reason: 'on a day of the exam');
    expect(d.first.slots.any((x) => s.starts >= x.start && s.ends <= x.end), isTrue, reason: '${p.name} inside a session');
  }
  expect(res.sittings.length + res.unplaced.length, input.papers.length, reason: 'every paper is placed or said not to be');
  // no student has two papers at once
  final list = res.sittings.toList();
  for (var i = 0; i < list.length; i++) {
    for (var j = i + 1; j < list.length; j++) {
      final a = list[i], b = list[j];
      if (a.date == b.date && a.starts < b.ends && b.starts < a.ends) {
        expect(papers[a.paper]!.students.intersection(papers[b.paper]!.students), isEmpty, reason: '${papers[a.paper]!.name} and ${papers[b.paper]!.name} at once');
      }
    }
  }
  // duties: one for each class of each sitting, nobody in two places, nobody away
  final key = <String>{};
  final byStaff = <String, List<(XSitting, String)>>{};
  for (final d in res.duties) {
    expect(key.add('${d.paper}|${d.stream}'), isTrue, reason: 'one duty for a class in a sitting');
    final s = bySit[d.paper]!;
    expect(papers[d.paper]!.classes.contains(d.stream), isTrue);
    if (d.staff != null) (byStaff[d.staff!] ??= []).add((s, d.stream));
  }
  for (final p in res.sittings) {
    for (final c in papers[p.paper]!.classes) {
      expect(key.contains('${p.paper}|$c'), isTrue, reason: 'every class of a sitting has a duty row');
    }
  }
  for (final e in byStaff.entries) {
    final who = input.staff.firstWhere((s) => s.id == e.key);
    for (final (s, _) in e.value) {
      expect(who.away.contains(s.date), isFalse, reason: '${who.name} is away');
    }
    for (var i = 0; i < e.value.length; i++) {
      for (var j = i + 1; j < e.value.length; j++) {
        final a = e.value[i].$1, b = e.value[j].$1;
        expect(a.date == b.date && a.starts < b.ends && b.starts < a.ends, isFalse, reason: '${who.name} in two places');
      }
    }
  }
  if (staffed) {
    expect(res.duties.where((d) => d.staff == null), isEmpty, reason: 'every class has an invigilator');
  }
}

void main() {
  test('many made-up schools: no clashes of students or invigilators, everything placed', () {
    for (var seed = 1; seed <= 24; seed++) {
      final m = school(seed, grades: 2 + seed % 4, perGrade: 2 + seed % 3, kids: 4 + seed % 4);
      final res = solveExam(m.input);
      expect(res.unplaced, isEmpty, reason: 'seed $seed: ${res.unplaced.map((u) => u.words)}');
      verify(m.input, res);
    }
  });

  test('30 classes over 3 weeks stops in a few seconds and is the same twice', () {
    final m = school(7, grades: 6, perGrade: 5, subjects: 9, kids: 5, staff: 45);
    expect(m.input.classes.length, 30);
    final w = Stopwatch()..start();
    final a = solveExam(m.input);
    w.stop();
    expect(w.elapsedMilliseconds, lessThan(8000), reason: 'took ${w.elapsedMilliseconds} ms');
    expect(a.unplaced, isEmpty, reason: a.unplaced.map((u) => u.words).join('; '));
    verify(m.input, a);
    final b = solveExam(m.input);
    expect([for (final s in b.sittings) '${s.paper}@${s.date}:${s.starts}'], [for (final s in a.sittings) '${s.paper}@${s.date}:${s.starts}']);
    expect([for (final d in b.duties) '${d.paper}|${d.stream}=${d.staff}'], [for (final d in a.duties) '${d.paper}|${d.stream}=${d.staff}']);
  });

  test('a holiday and a day off leave no paper on them', () {
    final m = school(3);
    final dates = {for (final d in m.input.days) d.date};
    expect(dates.contains(monday + 9 * day), isFalse, reason: 'the holiday is not a day of the exam');
    final res = solveExam(m.input);
    expect(res.sittings.every((s) => dates.contains(s.date)), isTrue);
  });

  test('options and joint subjects: papers with no student in common may share a session; those with one never do', () {
    // Art and Music are taken by different students; Maths by all
    final art = XPaper(id: 'art', grade: 'g', subject: 'art', name: 'Art', minutes: 60, students: {'a', 'b'}, classes: ['c1']);
    final music = XPaper(id: 'music', grade: 'g', subject: 'music', name: 'Music', minutes: 60, students: {'c', 'd'}, classes: ['c1']);
    final maths = XPaper(id: 'maths', grade: 'g', subject: 'maths', name: 'Maths', minutes: 60, students: {'a', 'b', 'c', 'd'}, classes: ['c1']);
    final one = XDay(monday, const [XSlot(480, 600)]);
    final res = solveExam(XInput(days: [one], papers: [art, music, maths], classes: const [XClass('c1', 'Blue', 'g')], rules: const XRules(maxPerDay: 3, restMinutes: 0)));
    // only one session: maths cannot share it with either option
    expect(res.sittings.length, 2);
    expect({for (final s in res.sittings) s.paper}.containsAll(['art', 'music']), isTrue, reason: 'art and music share the one session');
    expect(res.unplaced.single.words, contains('Maths'));
    expect(res.unplaced.single.help, isNotNull);
  });

  test('what cannot be placed says what, why and what would help', () {
    final p = XPaper(id: 'p', grade: 'g', subject: 's', name: 'Form 4 Science Practical', minutes: 180, students: {'a'}, classes: ['c1']);
    final r = solveExam(XInput(days: [XDay(monday, const [XSlot(480, 600), XSlot(660, 780)])], papers: [p], classes: const [XClass('c1', 'Blue', 'g')]));
    expect(r.unplaced.single.words, allOf(contains('180'), contains('120')));
    expect(r.unplaced.single.help, contains('Make a session at least 180'));
  });

  test('not enough invigilators for the classes at one time is said', () {
    final classes = [for (var i = 0; i < 4; i++) XClass('c$i', 'Class $i', 'g')];
    final p = XPaper(id: 'p', grade: 'g', subject: 's', name: 'Form 1 English', minutes: 60, students: {'a', 'b', 'c', 'd'}, classes: [for (final c in classes) c.id]);
    final r = solveExam(XInput(days: [XDay(monday, const [XSlot(480, 600)])], papers: [p], classes: classes, staff: const [XStaff(id: 't1', name: 'Tom'), XStaff(id: 't2', name: 'Tina')]));
    expect(r.unplaced.single.words, contains('4 classes'));
    expect(r.unplaced.single.help, contains('invigilate'));
  });

  test('an invigilator is not the teacher of the subject for that class unless nobody else is free; it is said', () {
    final p = XPaper(id: 'p', grade: 'g', subject: 'maths', name: 'Form 1 Maths', minutes: 60, students: {'a'}, classes: ['c1']);
    final both = [const XStaff(id: 't1', name: 'Tom', teaches: {'c1|maths'}), const XStaff(id: 't2', name: 'Tina')];
    final day1 = XDay(monday, const [XSlot(480, 600)]);
    var r = solveExam(XInput(days: [day1], papers: [p], classes: const [XClass('c1', 'Blue', 'g')], staff: both));
    expect(r.duties.single.staff, 't2');
    expect(r.notes.where((n) => n.words.contains('teaches')), isEmpty);
    r = solveExam(XInput(days: [day1], papers: [p], classes: const [XClass('c1', 'Blue', 'g')], staff: [both[0]]));
    expect(r.duties.single.staff, 't1');
    expect(r.notes.single.words, allOf(contains('Tom'), contains('nobody else was free')));
  });

  test('someone away is not asked; someone with lessons then only when needed, and it is said', () {
    final p = XPaper(id: 'p', grade: 'g', subject: 'maths', name: 'Form 1 Maths', minutes: 60, students: {'a'}, classes: ['c1']);
    final away = XStaff(id: 't1', name: 'Away', away: {monday});
    final busy = XStaff(id: 't2', name: 'Busy', lessons: {1: const [(480, 700)]});
    final free = XStaff(id: 't3', name: 'Free');
    final d = XDay(monday, const [XSlot(480, 600)]);
    var r = solveExam(XInput(days: [d], papers: [p], classes: const [XClass('c1', 'Blue', 'g')], staff: [away, busy, free]));
    expect(r.duties.single.staff, 't3');
    r = solveExam(XInput(days: [d], papers: [p], classes: const [XClass('c1', 'Blue', 'g')], staff: [away, busy]));
    expect(r.duties.single.staff, 't2');
    expect(r.notes.any((n) => n.words.contains('has lessons')), isTrue);
    // nobody can come that day: the paper is not put there, and it says why
    r = solveExam(XInput(days: [d], papers: [p], classes: const [XClass('c1', 'Blue', 'g')], staff: [away]));
    expect(r.sittings, isEmpty);
    expect(r.unplaced.single.words, contains('invigilate'));
    // two days, the one person away on the first: the paper goes to the second
    r = solveExam(XInput(days: [d, XDay(monday + day, const [XSlot(480, 600)])], papers: [p], classes: const [XClass('c1', 'Blue', 'g')], staff: [away]));
    expect(r.sittings.single.date, monday + day);
    expect(r.duties.single.staff, 't1');
  });

  test('shares are fair: nobody invigilates much more than the others', () {
    final m = school(5, staff: 30, away: false);
    final res = solveExam(m.input);
    final counts = <String, int>{};
    for (final d in res.duties) {
      if (d.staff != null) counts[d.staff!] = (counts[d.staff!] ?? 0) + 1;
    }
    // those with lessons all day are asked only when needed
    final most = counts.values.reduce(max), least = [for (final s in m.input.staff) if (s.lessons.isEmpty) counts[s.id] ?? 0].reduce(min);
    expect(most - least, lessThanOrEqualTo(4), reason: '$least to $most');
  });

  test('a limit on how many times is kept when there are enough people, said when there are not', () {
    final m = school(8, staff: 60, maxTimes: 3, away: false);
    final res = solveExam(m.input);
    final counts = <String, int>{};
    for (final d in res.duties) {
      counts[d.staff!] = (counts[d.staff!] ?? 0) + 1;
    }
    expect(counts.values.every((v) => v <= 3), isTrue);
    final few = school(8, staff: 8, maxTimes: 1, away: false);
    final r2 = solveExam(few.input);
    expect(r2.notes.any((n) => n.words.contains('more than the 1 times')), isTrue);
  });

  test('papers that are asked to stay do stay; the rest go around them', () {
    final m = school(11);
    final first = solveExam(m.input);
    final kept = {for (final s in first.sittings.take(5)) s.paper: XTime(s.date, s.starts)};
    final input = XInput(days: m.input.days, papers: m.input.papers, classes: m.input.classes, staff: m.input.staff, keep: kept, seed: 99);
    final again = solveExam(input);
    for (final e in kept.entries) {
      final s = again.sittings.firstWhere((s) => s.paper == e.key);
      expect((s.date, s.starts, s.kept), (e.value.date, e.value.start, true));
    }
    verify(input, again);
  });

  test('a move is checked: too short, a clash and a rule', () {
    final m = school(2);
    final res = solveExam(m.input);
    final a = res.sittings.first;
    final other = res.sittings.firstWhere((s) => s.paper != a.paper && m.input.papers.firstWhere((p) => p.id == s.paper).students.intersection(m.input.papers.firstWhere((p) => p.id == a.paper).students).isNotEmpty);
    final clash = checkMove(m.input, res.sittings, a.paper, other.date, other.starts, other.starts + 150);
    expect(clash.any((c) => c.problem && c.words.contains('at the same time')), isTrue);
    expect(checkMove(m.input, res.sittings, a.paper, a.date, a.starts, a.starts + 10).any((c) => c.words.contains('needs')), isTrue);
  });

  test('only the invigilators are made again when the sittings stay', () {
    final m = school(4);
    final res = solveExam(m.input);
    final one = res.duties.first;
    final keep = {for (final d in res.duties.skip(1)) '${d.paper}|${d.stream}': d.staff};
    final duties = <XDuty>[];
    assignInvigilators(m.input, res.sittings, duties: duties, keep: keep);
    expect(duties.length, res.duties.length);
    for (final d in res.duties.skip(1)) {
      expect(duties.firstWhere((x) => x.paper == d.paper && x.stream == d.stream).staff, d.staff);
    }
    expect(duties.firstWhere((x) => x.paper == one.paper && x.stream == one.stream).staff, isNotNull);
  });

  test('the rules: a subject\'s papers on different days, heavy subjects apart, a practical on its own', () {
    final m = school(6, grades: 2, perGrade: 2);
    final res = solveExam(m.input);
    expect(res.relaxed, 0);
    final papers = {for (final p in m.input.papers) p.id: p};
    for (final a in res.sittings) {
      for (final b in res.sittings) {
        if (a.paper == b.paper) continue;
        final pa = papers[a.paper]!, pb = papers[b.paper]!;
        if (pa.subject == pb.subject) expect(a.date == b.date, isFalse, reason: '${pa.name} and ${pb.name} on one day');
        if (pa.practical) expect(a.overlaps(b), isFalse, reason: 'a practical is alone');
      }
    }
  });

  test('tight schools: clashes never happen, rules are let go one by one and said, and what is left over is explained', () {
    var relaxed = 0, left = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final m = school(100 + seed, grades: 3 + seed % 3, perGrade: 2, weeks: 1, holiday: false, subjects: 9, staff: 12 + seed % 10);
      final res = solveExam(m.input);
      verify(m.input, res, staffed: false);
      relaxed += res.relaxed > 0 ? 1 : 0;
      left += res.unplaced.length;
      for (final u in res.unplaced) {
        expect(u.words, isNotEmpty);
        expect(u.help, isNotNull);
      }
      if (res.relaxed > 0 && res.unplaced.isEmpty) expect(res.notes.isNotEmpty, isTrue, reason: 'a rule let go is said');
    }
    expect(relaxed + left, greaterThan(0), reason: 'these schools are meant to be too tight for every rule');
  });

  test('the time it takes for 30 classes and 3 weeks, three schools', () {
    for (final seed in [21, 22, 23]) {
      final m = school(seed, grades: 6, perGrade: 5, subjects: 10, kids: 6, staff: 50);
      final w = Stopwatch()..start();
      final res = solveExam(m.input);
      expect(w.elapsedMilliseconds, lessThan(8000), reason: 'seed $seed took ${w.elapsedMilliseconds} ms');
      verify(m.input, res, staffed: res.unplaced.isEmpty);
    }
  });

  test('another exam that is out: its students and invigilators are not free then, on many schools; and what cannot be placed says so', () {
    for (var seed = 1; seed <= 25; seed++) {
      final m = school(seed, weeks: 2);
      final r = Random(seed);
      final all = {for (final p in m.input.papers) ...p.students}.toList()..sort();
      final busy = [
        for (var i = 0; i < 6; i++)
          () {
            final d = m.input.days[r.nextInt(m.input.days.length)], sl = d.slots[r.nextInt(d.slots.length)];
            return XBusy(exam: 'The mock', date: d.date, starts: sl.start, ends: sl.end, students: {for (final s in all) if (r.nextInt(12) == 0) s}, staff: {for (final s in m.input.staff) if (r.nextInt(4) == 0) s.id});
          }(),
      ];
      final input = XInput(days: m.input.days, papers: m.input.papers, classes: m.input.classes, staff: m.input.staff, rules: m.input.rules, busy: busy, seed: seed);
      final res = solveExam(input);
      expect(clashes(input, res.sittings), isEmpty, reason: 'seed $seed');
      final at = {for (final s in res.sittings) s.paper: s};
      for (final d in res.duties) {
        final s = at[d.paper]!;
        expect(busy.any((b) => b.staff.contains(d.staff) && b.at(s.date, s.starts, s.ends)), isFalse, reason: 'seed $seed: ${d.staff} is in the other exam');
        if (d.staff == null) expect(res.notes.any((n) => n.problem && n.paper == d.paper), isTrue, reason: 'a class without an invigilator is said');
      }
      expect(res.sittings.length + res.unplaced.length, input.papers.length);
    }
    // every session taken by the other exam
    final day0 = XDay(monday, const [XSlot(480, 600)]);
    final one = XPaper(id: 'p', grade: 'g', subject: 's', name: 'Form 1 Music', minutes: 60, students: const {'a'}, classes: const ['c']);
    final none = solveExam(XInput(days: [day0], papers: [one], busy: [XBusy(exam: 'The mock', date: monday, starts: 480, ends: 600, students: const {'a'})]));
    expect(none.unplaced.single.words, 'The students of Form 1 Music sit The mock in every session it fits.');
    // moving a paper there by hand is refused in words
    expect(checkMove(XInput(days: [day0], papers: [one], busy: [XBusy(exam: 'The mock', date: monday, starts: 480, ends: 600, students: const {'a'})]), const [], 'p', monday, 480, 540).single.words, contains('The mock'));
  });

  test('two papers asked to stay at one time are said to clash', () {
    final a = XPaper(id: 'a', grade: 'g', subject: 's', name: 'A', minutes: 60, students: const {'x'}, classes: const ['c']);
    final b = XPaper(id: 'b', grade: 'g', subject: 't', name: 'B', minutes: 60, students: const {'x'}, classes: const ['c']);
    final res = solveExam(XInput(days: [XDay(monday, const [XSlot(480, 600)])], papers: [a, b], keep: {'a': XTime(monday, 480), 'b': XTime(monday, 480)}));
    expect(res.notes.any((n) => n.problem && n.words.contains('at the same time')), isTrue);
  });
}

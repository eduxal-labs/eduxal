// The exam timetable solver, run on the device (phone or PC); the school only checks the result for clashes.
// Pure Dart: no Flutter, no database. Given the days of the exam with their sessions, the papers (each with the students who
// really take it, how long it is, and the classes that sit it) and the staff who may invigilate, it:
//   * puts every paper in a session of a day that is long enough; all classes of a grade sit a paper together,
//   * never gives a student two papers at once (papers of different options with no student in common may share a session),
//   * keeps what is asked to stay where it is, and follows the rules: papers a day at most, rest between a student's papers,
//     heavy subjects on different days, the papers of a subject on different days, a practical in a session of its own,
//   * then gives each class of each sitting an invigilator: nobody in two places or away, not the teacher of that subject
//     for that class when another is free, fair shares, and someone with lessons then only when nobody else is free.
// When something cannot be placed it says what and why and what would help. The same input and seed give the same result:
// the work is counted in steps, not in time. Several tries, relaxing one rule more each time, keep the best.

import 'dart:isolate';
import 'dart:math';

/// A class (a stream) that may sit papers: its grade, and the room it sits in (its own to begin with).
class XClass {
  const XClass(this.id, this.name, this.grade, {this.room});
  final String id;
  final String name;
  final String grade;
  final String? room;
}

/// A session of a day: papers start at its start and must end by its end (minutes after midnight).
class XSlot {
  const XSlot(this.start, this.end);
  final int start;
  final int end;
  int get length => end - start;
}

/// A day of the exam: a date (00:00 UTC, in milliseconds) and the sessions that day has.
class XDay {
  const XDay(this.date, this.slots);
  final int date;
  final List<XSlot> slots;
  int get weekday => DateTime.fromMillisecondsSinceEpoch(date, isUtc: true).weekday;
}

/// A paper to be sat: all the classes of a grade that have students who take it sit it together.
class XPaper {
  const XPaper({
    required this.id,
    required this.grade,
    required this.subject,
    required this.name,
    required this.minutes,
    required this.students,
    required this.classes,
    this.heavy = false,
    this.practical = false,
    this.order = 0,
  });
  final String id;
  final String grade;
  final String subject;

  /// What it is called in words ("Form 4 Mathematics Paper 1").
  final String name;
  final int minutes;

  /// The students who take it (the options and joint subjects already decided).
  final Set<String> students;

  /// The classes that have a student who takes it.
  final List<String> classes;
  final bool heavy;
  final bool practical;

  /// Paper 1 before Paper 2 of one subject when it costs nothing.
  final int order;
}

/// A time a paper is asked to keep: its date (00:00 UTC) and start, in minutes.
class XTime {
  const XTime(this.date, this.start);
  final int date;
  final int start;
}

/// Someone who may invigilate. `away` are dates (00:00 UTC) they cannot come. `lessons` are the lessons they give anyway at those times
/// (weekday, 1 = Monday, to a list of (from, to) in minutes): they invigilate then only when nobody else is free. `teaches` is 'class|subject'.
class XStaff {
  const XStaff({required this.id, required this.name, this.max, this.away = const {}, this.lessons = const {}, this.teaches = const {}});
  final String id;
  final String name;

  /// The most times they invigilate in all (null = no limit).
  final int? max;
  final Set<int> away;
  final Map<int, List<(int, int)>> lessons;
  final Set<String> teaches;
}

class XRules {
  const XRules({this.maxPerDay = 2, this.restMinutes = 30, this.heavyApart = true, this.subjectApart = true, this.practicalAlone = true});

  /// Papers a student sits in a day at most.
  final int maxPerDay;

  /// The least time between the end of one paper of a student and the start of the next on the same day.
  final int restMinutes;

  /// Two heavy subjects (Mathematics, the sciences) not on one day for the same students.
  final bool heavyApart;

  /// The papers of one subject (Paper 1, Paper 2) on different days.
  final bool subjectApart;

  /// A practical in a session where no other paper is sat (it needs the laboratory and its own invigilators).
  final bool practicalAlone;

  XRules relaxed(int step) => XRules(
    maxPerDay: step >= 5 ? maxPerDay + 1 : maxPerDay,
    restMinutes: step >= 2 ? 0 : restMinutes,
    heavyApart: step >= 3 ? false : heavyApart,
    subjectApart: step >= 4 ? false : subjectApart,
    practicalAlone: step >= 1 ? false : practicalAlone,
  );
}

/// A sitting of another exam whose exam timetable is out: its students and invigilators are not free then.
class XBusy {
  const XBusy({required this.exam, required this.date, required this.starts, required this.ends, this.students = const {}, this.staff = const {}});

  /// The name of the other exam.
  final String exam;
  final int date;
  final int starts;
  final int ends;
  final Set<String> students;
  final Set<String> staff;
  bool at(int d, int from, int to) => date == d && starts < to && from < ends;
}

class XInput {
  const XInput({
    required this.days,
    required this.papers,
    this.classes = const [],
    this.staff = const [],
    this.rules = const XRules(),
    this.keep = const {},
    this.busy = const [],
    this.seed = 1,
    this.effort = 1,
  });

  /// Sittings of other exams on these days.
  final List<XBusy> busy;
  final List<XDay> days;
  final List<XPaper> papers;
  final List<XClass> classes;

  /// Who may invigilate. Empty: nobody is named, no invigilator is given and the number of classes at once is not limited.
  final List<XStaff> staff;
  final XRules rules;

  /// Papers that stay where they are (paper id to its time): they are placed first and never moved.
  final Map<String, XTime> keep;
  final int seed;

  /// More steps for a harder school (1 = the usual).
  final int effort;
}

/// One paper at one time.
class XSitting {
  const XSitting({required this.paper, required this.date, required this.starts, required this.ends, this.kept = false});
  final String paper;
  final int date;
  final int starts;
  final int ends;
  final bool kept;
  bool overlaps(XSitting o) => date == o.date && starts < o.ends && o.starts < ends;
}

/// A class sitting a paper: its invigilator (null when none could be found) and room.
class XDuty {
  const XDuty({required this.paper, required this.stream, this.staff, this.room});
  final String paper;
  final String stream;
  final String? staff;
  final String? room;
}

/// Something worth saying: `problem` is a paper or class left without what it needs, a warning is something the school may want to look at.
class XNote {
  const XNote(this.words, {this.problem = false, this.paper, this.help});
  final String words;
  final bool problem;
  final String? paper;

  /// What would help.
  final String? help;
}

class XResult {
  const XResult({required this.sittings, required this.duties, required this.unplaced, required this.notes, required this.relaxed, this.staffed = false});
  final List<XSitting> sittings;
  final List<XDuty> duties;

  /// Papers that found no place, each with the reason and what would help.
  final List<XNote> unplaced;

  /// Warnings: a rule that had to be broken, an invigilator who has lessons then, a class without an invigilator.
  final List<XNote> notes;

  /// How many rules were let go to place everything (0 = none).
  final int relaxed;

  /// Whether people who may invigilate were named (otherwise no invigilator was looked for).
  final bool staffed;
  int get placed => sittings.length;

  /// Every paper has a place and, when people were named, every class an invigilator.
  bool get complete => unplaced.isEmpty && (!staffed || !duties.any((d) => d.staff == null));
}

// ---------------------------------------------------------------------------------------------------------------------------------

String two(int n) => n.toString().padLeft(2, '0');
String clock(int m) => '${two(m ~/ 60)}:${two(m % 60)}';
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String dateWords(int date) {
  final d = DateTime.fromMillisecondsSinceEpoch(date, isUtc: true);
  return '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

/// Solve in the background, so the page stays alive.
Future<XResult> solveExamInBackground(XInput input) => Isolate.run(() => solveExam(input));

class _Cand {
  const _Cand(this.day, this.slot, this.start, this.end);
  final int day;
  final int slot;
  final int start;
  final int end;
}

/// Do students of this paper sit another exam at that time?
bool _taken(XInput input, XPaper p, int date, int start) => input.busy.any((b) => b.at(date, start, start + p.minutes) && b.students.any(p.students.contains));

/// The solver's working state for one try.
class _Try {
  _Try(this.input, this.rules, this.rng, this.names) {
    n = input.papers.length;
    for (var i = 0; i < n; i++) {
      byId[input.papers[i].id] = i;
    }
    // students as numbers, and who shares a student with whom
    final index = <String, int>{};
    final of = <int, List<int>>{};
    studentsOf = [
      for (final p in input.papers)
        [
          for (final s in p.students.toList()..sort()) index.putIfAbsent(s, () => index.length),
        ],
    ];
    for (var i = 0; i < n; i++) {
      for (final s in studentsOf[i]) {
        (of[s] ??= []).add(i);
      }
    }
    final adjSets = List.generate(n, (_) => <int>{});
    for (final list in of.values) {
      for (final a in list) {
        for (final b in list) {
          if (a != b) adjSets[a].add(b);
        }
      }
    }
    adj = [for (final s in adjSets) s.toList()..sort()];
    studentCount = index.length;
    perDay = List.generate(input.days.length, (_) => List<int>.filled(studentCount, 0));
    at = List<_Cand?>.filled(n, null);
    fixed = List<bool>.filled(n, false);
    staffOn = [
      for (final d in input.days) input.staff.where((s) => !s.away.contains(d.date)).length,
    ];
    cands = [
      for (final p in input.papers)
        [
          for (var d = 0; d < input.days.length; d++)
            for (var s = 0; s < input.days[d].slots.length; s++)
              if (input.days[d].slots[s].length >= p.minutes && !_taken(input, p, input.days[d].date, input.days[d].slots[s].start)) _Cand(d, s, input.days[d].slots[s].start, input.days[d].slots[s].start + p.minutes),
        ],
    ];
  }

  final XInput input;
  final XRules rules;
  final Random rng;
  final Map<String, String> names;
  late final int n;
  final byId = <String, int>{};
  late final List<List<int>> studentsOf;
  late final List<List<int>> adj;
  late final int studentCount;
  late final List<List<int>> perDay;
  late final List<_Cand?> at;
  late final List<bool> fixed;
  late final List<int> staffOn;
  late final List<List<_Cand>> cands;

  XPaper paper(int i) => input.papers[i];
  bool overlap(_Cand a, _Cand b) => a.day == b.day && a.start < b.end && b.start < a.end;

  /// Classes sitting at the same time as this candidate (not counting paper `except`).
  int classesAt(_Cand c, int except) {
    var k = 0;
    for (var q = 0; q < n; q++) {
      final a = at[q];
      if (q != except && a != null && overlap(a, c)) k += paper(q).classes.length;
    }
    return k;
  }

  /// The papers in the way of putting paper `p` at `c`: null when something that cannot move is in the way.
  /// An empty list means it fits.
  List<int>? blockers(int p, _Cand c) {
    final out = <int>{};
    final me = paper(p);
    for (final q in adj[p]) {
      final a = at[q];
      if (a == null) continue;
      if (overlap(a, c)) {
        if (fixed[q]) return null;
        out.add(q);
        continue;
      }
      if (a.day != c.day) {
        if (rules.subjectApart && paper(q).subject == me.subject && paper(q).grade == me.grade) {
          // different days: fine
        }
        continue;
      }
      // the same day
      final gap = a.end <= c.start ? c.start - a.end : a.start - c.end;
      var bad = gap < rules.restMinutes;
      if (rules.heavyApart && me.heavy && paper(q).heavy) bad = true;
      if (rules.subjectApart && paper(q).subject == me.subject && paper(q).grade == me.grade) bad = true;
      if (bad) {
        if (fixed[q]) return null;
        out.add(q);
      }
    }
    // the papers of one subject on one day need not share a student to be on different days
    if (rules.subjectApart) {
      for (var q = 0; q < n; q++) {
        final a = at[q];
        if (q == p || a == null || a.day != c.day || paper(q).subject != me.subject || paper(q).grade != me.grade) continue;
        if (fixed[q]) return null;
        out.add(q);
      }
    }
    // papers a day for every student
    final here = perDay[c.day];
    for (final s in studentsOf[p]) {
      if (here[s] < rules.maxPerDay) continue;
      int? pick;
      for (var q = 0; q < n; q++) {
        final a = at[q];
        if (q == p || a == null || a.day != c.day || out.contains(q) || !studentsOf[q].contains(s)) continue;
        if (fixed[q]) continue;
        if (pick == null || paper(q).minutes > paper(pick).minutes) pick = q;
      }
      if (pick == null) {
        // already counted among those to remove, or fixed
        final inOut = [for (var q = 0; q < n; q++) if (out.contains(q) && at[q]!.day == c.day && studentsOf[q].contains(s)) q];
        if (inOut.isEmpty) return null;
      } else {
        out.add(pick);
      }
    }
    // a practical alone in its session, and no paper in a session that has a practical
    if (rules.practicalAlone) {
      for (var q = 0; q < n; q++) {
        final a = at[q];
        if (q == p || a == null || !overlap(a, c)) continue;
        if (me.practical || paper(q).practical) {
          if (fixed[q]) return null;
          out.add(q);
        }
      }
    }
    // the invigilators: the classes at once cannot be more than those who can come
    if (input.staff.isNotEmpty) {
      final room = staffOn[c.day];
      if (me.classes.length > room) return null;
      var load = classesAt(c, p) - out.fold<int>(0, (t, q) => t + (at[q] != null && overlap(at[q]!, c) ? paper(q).classes.length : 0));
      if (load + me.classes.length > room) {
        final over = [for (var q = 0; q < n; q++) if (q != p && at[q] != null && overlap(at[q]!, c) && !out.contains(q)) q]..sort((a, b) => paper(b).classes.length.compareTo(paper(a).classes.length));
        for (final q in over) {
          if (load + me.classes.length <= room) break;
          if (fixed[q]) continue;
          out.add(q);
          load -= paper(q).classes.length;
        }
        if (load + me.classes.length > room) return null;
      }
    }
    return out.toList()..sort();
  }

  /// How much a place costs (lower is better); only compared between places of one paper.
  double cost(int p, _Cand c) {
    final me = paper(p);
    var k = 0.0;
    var onDay = 0;
    for (var q = 0; q < n; q++) {
      final a = at[q];
      if (q != p && a != null && a.day == c.day && paper(q).grade == me.grade) onDay++;
    }
    k += onDay * 9.0 + c.day * 0.35 + c.slot * 0.6;
    // one subject's papers in their order
    for (var q = 0; q < n; q++) {
      final a = at[q];
      if (q == p || a == null || paper(q).subject != me.subject || paper(q).grade != me.grade) continue;
      final before = a.day < c.day || (a.day == c.day && a.start < c.start);
      if (paper(q).order < me.order && !before) k += 15;
      if (paper(q).order > me.order && before) k += 15;
    }
    if (input.staff.isNotEmpty) k += (classesAt(c, p) + me.classes.length) / max(1, staffOn[c.day]) * 6;
    // students: the fewer a day has for them, the better
    var heavyDay = 0;
    for (final s in studentsOf[p]) {
      heavyDay += perDay[c.day][s];
    }
    if (studentsOf[p].isNotEmpty) k += heavyDay / studentsOf[p].length * 4;
    return k;
  }

  void put(int p, _Cand c) {
    at[p] = c;
    for (final s in studentsOf[p]) {
      perDay[c.day][s]++;
    }
  }

  void take(int p) {
    final c = at[p];
    if (c == null) return;
    for (final s in studentsOf[p]) {
      perDay[c.day][s]--;
    }
    at[p] = null;
  }

  /// Place everything it can. Returns the papers left over.
  List<int> run(List<int> order, int steps) {
    final queue = List<int>.of(order);
    final tabu = List<int>.filled(n, 0);
    final left = <int>[];
    var step = 0;
    while (queue.isNotEmpty) {
      final p = queue.removeAt(0);
      if (at[p] != null) continue;
      var best = -1;
      var bestCost = double.infinity;
      final cs = cands[p];
      for (var i = 0; i < cs.length; i++) {
        final b = blockers(p, cs[i]);
        if (b == null || b.isNotEmpty) continue;
        final k = cost(p, cs[i]) + rng.nextDouble() * 0.01;
        if (k < bestCost) {
          bestCost = k;
          best = i;
        }
      }
      if (best >= 0) {
        put(p, cs[best]);
        continue;
      }
      // nothing is free: move the fewest papers out of the way, but not one that has just been moved
      if (step++ >= steps) {
        left.add(p);
        continue;
      }
      var pick = -1;
      List<int>? pickOut;
      var pickCost = double.infinity;
      for (var i = 0; i < cs.length; i++) {
        final b = blockers(p, cs[i]);
        if (b == null || b.isEmpty || b.length > 2 || b.any((q) => tabu[q] > step)) continue;
        final k = b.length * 100 + cost(p, cs[i]) + rng.nextDouble();
        if (k < pickCost) {
          pickCost = k;
          pick = i;
          pickOut = b;
        }
      }
      if (pick < 0) {
        left.add(p);
        continue;
      }
      for (final q in pickOut!) {
        take(q);
        tabu[q] = step + 4 + rng.nextInt(6);
        queue.add(q);
      }
      put(p, cs[pick]);
    }
    return left;
  }

  /// Hill climbing: move a paper to a better place when there is one.
  void improve(int rounds) {
    final movable = [for (var p = 0; p < n; p++) if (at[p] != null && !fixed[p]) p];
    if (movable.isEmpty) return;
    for (var r = 0; r < rounds; r++) {
      final p = movable[rng.nextInt(movable.length)];
      final was = at[p]!;
      final wasCost = cost(p, was);
      take(p);
      var best = was;
      var bestCost = wasCost;
      for (final c in cands[p]) {
        final b = blockers(p, c);
        if (b == null || b.isNotEmpty) continue;
        final k = cost(p, c);
        if (k < bestCost - 1e-9) {
          bestCost = k;
          best = c;
        }
      }
      put(p, best);
    }
  }
}

/// Solve: place the papers, then give the sittings their invigilators.
XResult solveExam(XInput input) {
  final names = {for (final p in input.papers) p.id: p.name};
  final n = input.papers.length;
  _Try? best;
  var bestLeft = <int>[];
  var bestRelax = 0;
  for (var relax = 0; relax <= 5; relax++) {
    final rules = input.rules.relaxed(relax);
    // a rule that was not on needs no relaxing: skip steps that change nothing
    if (relax > 0 && _same(rules, input.rules.relaxed(relax - 1))) continue;
    final tries = <(_Try, List<int>)>[];
    for (var k = 0; k < (relax == 0 ? 4 : 2) * input.effort; k++) {
      final t = _Try(input, rules, Random(input.seed * 7919 + relax * 131 + k), names);
      // what is asked to stay goes first
      for (final e in input.keep.entries) {
        final i = t.byId[e.key];
        if (i == null) continue;
        final p = input.papers[i];
        final end = e.value.start + p.minutes;
        final c = _Cand(max(0, input.days.indexWhere((d) => d.date == e.value.date)), 0, e.value.start, end);
        if (input.days.indexWhere((d) => d.date == e.value.date) < 0) continue;
        t.put(i, c);
        t.fixed[i] = true;
      }
      final order = [for (var i = 0; i < n; i++) if (!t.fixed[i]) i];
      final rng = Random(input.seed + relax * 17 + k);
      order.sort((a, b) {
        final pa = input.papers[a], pb = input.papers[b];
        final c = (t.adj[b].length + (pb.practical ? 50 : 0)).compareTo(t.adj[a].length + (pa.practical ? 50 : 0));
        if (c != 0) return c;
        final m = pb.minutes.compareTo(pa.minutes);
        return m != 0 ? m : pa.id.compareTo(pb.id);
      });
      // later tries shuffle a little so that they differ
      if (k > 0) {
        for (var i = 0; i < order.length; i++) {
          if (rng.nextInt(4) == 0 && i + 1 < order.length) {
            final x = order[i];
            order[i] = order[i + 1];
            order[i + 1] = x;
          }
        }
      }
      final left = t.run(order, 60 * input.effort + n * 4);
      if (left.isEmpty) t.improve(n * 12 * input.effort);
      tries.add((t, left));
      if (left.isEmpty && k >= 1) break;
    }
    tries.sort((a, b) => a.$2.length.compareTo(b.$2.length));
    final (t, left) = tries.first;
    if (best == null || left.length < bestLeft.length) {
      best = t;
      bestLeft = left;
      bestRelax = relax;
    }
    if (left.isEmpty) break;
  }
  final t = best!;
  final sittings = [
    for (var i = 0; i < n; i++)
      if (t.at[i] != null) XSitting(paper: input.papers[i].id, date: input.days[t.at[i]!.day].date, starts: t.at[i]!.start, ends: t.at[i]!.end, kept: t.fixed[i]),
  ];
  final unplaced = [for (final i in bestLeft) _why(t, i)];
  final notes = <XNote>[];
  final duties = <XDuty>[];
  final inv = assignInvigilators(input, sittings, duties: duties);
  void note(XNote x) => notes.add(x);
  // two papers that were asked to stay may be at one time: that is said, never passed over
  for (final x in clashes(input, sittings)) {
    note(x);
  }
  for (final x in checkRules(input, sittings)) {
    note(x);
  }
  for (final x in inv) {
    note(x);
  }
  return XResult(sittings: sittings, duties: duties, unplaced: unplaced, notes: notes, relaxed: bestRelax, staffed: input.staff.isNotEmpty);
}

bool _same(XRules a, XRules b) => a.maxPerDay == b.maxPerDay && a.restMinutes == b.restMinutes && a.heavyApart == b.heavyApart && a.subjectApart == b.subjectApart && a.practicalAlone == b.practicalAlone;

/// Why a paper found no place, and what would help.
XNote _why(_Try t, int p) {
  final me = t.paper(p);
  if (t.cands[p].isEmpty && t.input.days.any((d) => d.slots.any((s) => s.length >= me.minutes))) {
    final names = {for (final b in t.input.busy) if (b.students.any(me.students.contains)) b.exam};
    return XNote('The students of ${me.name} sit ${names.join(' and ')} in every session it fits.', problem: true, paper: me.id, help: 'Add a day or a session.');
  }
  if (t.cands[p].isEmpty) {
    final longest = t.input.days.expand((d) => d.slots).fold<int>(0, (m, s) => max(m, s.length));
    return XNote('${me.name} needs ${me.minutes} minutes and the longest session is $longest.', problem: true, paper: me.id, help: 'Make a session at least ${me.minutes} minutes long, or shorten the paper.');
  }
  final why = <String, int>{};
  for (final c in t.cands[p]) {
    String r = 'free';
    for (final q in t.adj[p]) {
      final a = t.at[q];
      if (a != null && t.overlap(a, c)) {
        r = 'students';
        break;
      }
    }
    if (r == 'free') {
      final b = t.blockers(p, c);
      r = b == null ? (t.input.staff.isNotEmpty && me.classes.length > t.staffOn[c.day] ? 'staff' : 'fixed') : (b.isEmpty ? 'free' : 'rules');
    }
    why[r] = (why[r] ?? 0) + 1;
  }
  String top = 'students';
  var most = -1;
  for (final e in why.entries) {
    if (e.value > most) {
      most = e.value;
      top = e.key;
    }
  }
  return switch (top) {
    'staff' => XNote('${me.name} has ${me.classes.length} classes and fewer people can invigilate.', problem: true, paper: me.id, help: 'Add people who may invigilate, or let fewer classes sit at once.'),
    'rules' => XNote('${me.name} found no day that keeps the rules (${_rulesWords(t.rules)}).', problem: true, paper: me.id, help: 'Add a day, allow more papers a day, or let a rule go.'),
    'fixed' => XNote('${me.name} cannot go where the papers that stay in place leave room.', problem: true, paper: me.id, help: 'Let one of the papers that stay in place move.'),
    _ => XNote('Every session where ${me.name} fits already has a paper sat by the same students.', problem: true, paper: me.id, help: 'Add a day or a session, or lengthen the days.'),
  };
}

String _rulesWords(XRules r) => [
  'at most ${r.maxPerDay} a day',
  if (r.restMinutes > 0) 'a rest of ${r.restMinutes} minutes',
  if (r.heavyApart) 'heavy subjects on different days',
  if (r.subjectApart) 'the papers of a subject on different days',
  if (r.practicalAlone) 'practicals on their own',
].join(', ');

// ---------------------------------------------------------------------------------------------------------------------------------
// Checking: what is wrong with a set of sittings (for a move the person tries, and for the report after making them).

/// The rules the sittings break, as warnings. (A student with two papers at once is not a warning: see [clashes].)
List<XNote> checkRules(XInput input, List<XSitting> sittings, {XRules? rules}) {
  final r = rules ?? input.rules;
  final byPaper = {for (final p in input.papers) p.id: p};
  final out = <XNote>[];
  final seen = <String>{};
  void warn(String key, String words, String paper, String help) {
    if (seen.add(key)) out.add(XNote(words, paper: paper, help: help));
  }
  for (var i = 0; i < sittings.length; i++) {
    for (var j = i + 1; j < sittings.length; j++) {
      final a = sittings[i], b = sittings[j];
      if (a.date != b.date) continue;
      final pa = byPaper[a.paper], pb = byPaper[b.paper];
      if (pa == null || pb == null) continue;
      final shared = pa.students.any(pb.students.contains);
      final first = a.starts <= b.starts ? a : b, second = identical(first, a) ? b : a;
      final gap = second.starts - first.ends;
      if (shared && gap >= 0 && gap < r.restMinutes) warn('r${pa.id}${pb.id}', '${pa.name} and ${pb.name} are ${gap == 0 ? 'one after the other' : 'only $gap minutes apart'} for the same students on ${dateWords(a.date)}.', pa.id, 'Move one to another day or leave ${r.restMinutes} minutes between them.');
      if (shared && r.heavyApart && pa.heavy && pb.heavy) warn('h${pa.id}${pb.id}', '${pa.name} and ${pb.name} are both heavy subjects on ${dateWords(a.date)}.', pa.id, 'Move one to another day.');
      if (r.subjectApart && pa.subject == pb.subject && pa.grade == pb.grade) warn('s${pa.id}${pb.id}', '${pa.name} and ${pb.name} are on the same day, ${dateWords(a.date)}.', pa.id, 'Move one to another day.');
      if (r.practicalAlone && a.overlaps(b) && (pa.practical || pb.practical)) warn('p${pa.id}${pb.id}', '${pa.practical ? pa.name : pb.name} is a practical but shares its session with another paper.', pa.id, 'Move it to a session of its own.');
    }
  }
  // papers a day
  final perDay = <String, Map<int, int>>{};
  final who = <String, Set<String>>{};
  for (final s in sittings) {
    final p = byPaper[s.paper];
    if (p == null) continue;
    for (final st in p.students) {
      final m = perDay.putIfAbsent(st, () => {});
      m[s.date] = (m[s.date] ?? 0) + 1;
      if (m[s.date]! > r.maxPerDay) (who[p.grade + s.date.toString()] ??= {}).add(st);
    }
  }
  for (final e in who.entries) {
    final sample = sittings.firstWhere((s) => byPaper[s.paper] != null && e.key == byPaper[s.paper]!.grade + s.date.toString(), orElse: () => sittings.first);
    out.add(XNote('${e.value.length} ${e.value.length == 1 ? 'student has' : 'students have'} more than ${r.maxPerDay} papers on ${dateWords(sample.date)}.', paper: sample.paper, help: 'Move a paper to another day.'));
  }
  return out;
}

/// Students with two papers at once, as one note for each pair (empty when the sittings are clear).
List<XNote> clashes(XInput input, List<XSitting> sittings) {
  final byPaper = {for (final p in input.papers) p.id: p};
  final out = <XNote>[];
  for (var i = 0; i < sittings.length; i++) {
    for (var j = i + 1; j < sittings.length; j++) {
      final a = sittings[i], b = sittings[j];
      if (!a.overlaps(b)) continue;
      final pa = byPaper[a.paper], pb = byPaper[b.paper];
      if (pa == null || pb == null) continue;
      final n = pa.students.where(pb.students.contains).length;
      if (n > 0) out.add(XNote('${pa.name} and ${pb.name} are at the same time for $n ${n == 1 ? 'student' : 'students'}.', problem: true, paper: pa.id, help: 'Move one of them to another session.'));
    }
  }
  for (final s in sittings) {
    final p = byPaper[s.paper];
    if (p == null) continue;
    for (final b in input.busy) {
      if (!b.at(s.date, s.starts, s.ends)) continue;
      final n = p.students.where(b.students.contains).length;
      if (n > 0) out.add(XNote('${p.name} is at the same time as a paper of ${b.exam} for $n ${n == 1 ? 'student' : 'students'}.', problem: true, paper: p.id, help: 'Move it to another session.'));
    }
  }
  return out;
}

/// Is a sitting at this time sensible: long enough for the paper, and clear of students' other papers? The problems in plain words (empty: fine).
List<XNote> checkMove(XInput input, List<XSitting> sittings, String paper, int date, int starts, int ends) {
  final p = input.papers.where((x) => x.id == paper).firstOrNull;
  if (p == null) return const [];
  final out = <XNote>[];
  if (ends - starts < p.minutes) out.add(XNote('${p.name} needs ${p.minutes} minutes.', problem: true, paper: paper, help: 'Choose a session that is at least ${p.minutes} minutes long.'));
  final moved = [
    for (final s in sittings)
      if (s.paper != paper) s,
    XSitting(paper: paper, date: date, starts: starts, ends: ends, kept: true),
  ];
  out.addAll(clashes(input, moved).where((c) => c.paper == paper || c.words.contains(p.name)));
  out.addAll(checkRules(input, moved).where((c) => c.paper == paper || c.words.contains(p.name)));
  return out;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Invigilators

/// Give each class of each sitting an invigilator, sitting by sitting in time. `keep` are duties that stay as they are ('paper|stream' to the person).
/// Returns the notes; fills [duties] when given.
List<XNote> assignInvigilators(XInput input, List<XSitting> sittings, {List<XDuty>? duties, Map<String, String?> keep = const {}}) {
  final out = <XNote>[];
  final byPaper = {for (final p in input.papers) p.id: p};
  final classes = {for (final c in input.classes) c.id: c};
  final staff = input.staff;
  final rooms = <String, String>{for (final c in input.classes) c.id: c.room ?? c.name};
  final order = [...sittings]..sort((a, b) => a.date != b.date ? a.date.compareTo(b.date) : a.starts != b.starts ? a.starts.compareTo(b.starts) : a.paper.compareTo(b.paper));
  // sittings that overlap in time are matched together
  final groups = <List<XSitting>>[];
  for (final s in order) {
    if (groups.isNotEmpty && groups.last.any((o) => o.overlaps(s))) {
      groups.last.add(s);
    } else {
      groups.add([s]);
    }
  }
  final load = {for (final s in staff) s.id: 0};
  final busy = {for (final s in staff) s.id: <XSitting>[]};
  final daily = <String, int>{};
  final made = <XDuty>[];
  for (final g in groups) {
    // the classes to cover
    final jobs = <(XSitting, String)>[
      for (final s in g)
        for (final c in byPaper[s.paper]?.classes ?? const <String>[]) (s, c),
    ];
    if (staff.isEmpty) {
      for (final (s, c) in jobs) {
        made.add(XDuty(paper: s.paper, stream: c, room: rooms[c]));
      }
      continue;
    }
    // duties that stay
    final todo = <(XSitting, String)>[];
    for (final j in jobs) {
      final k = '${j.$1.paper}|${j.$2}';
      if (keep.containsKey(k)) {
        final who = keep[k];
        made.add(XDuty(paper: j.$1.paper, stream: j.$2, staff: who, room: rooms[j.$2]));
        if (who != null && busy.containsKey(who)) {
          busy[who]!.add(j.$1);
          load[who] = load[who]! + 1;
          daily['$who|${j.$1.date}'] = (daily['$who|${j.$1.date}'] ?? 0) + 1;
        }
      } else {
        todo.add(j);
      }
    }
    if (todo.isEmpty) continue;
    // costs: rows are the classes, columns the people (then as many "nobody"s)
    const none = 1e12;
    final cols = staff.length + todo.length;
    final cost = List.generate(todo.length, (_) => List<double>.filled(cols, none));
    final why = List.generate(todo.length, (_) => List<String?>.filled(staff.length, null));
    for (var r = 0; r < todo.length; r++) {
      final (s, c) = todo[r];
      final paper = byPaper[s.paper]!;
      for (var k = 0; k < staff.length; k++) {
        final w = staff[k];
        if (w.away.contains(s.date) || busy[w.id]!.any((o) => o.overlaps(s)) || input.busy.any((b) => b.staff.contains(w.id) && b.at(s.date, s.starts, s.ends))) continue;
        var v = 0.0;
        String? warn;
        if (w.max != null && load[w.id]! >= w.max!) {
          v += 5e6;
          warn = 'over';
        }
        if (w.teaches.contains('$c|${paper.subject}')) {
          v += 4e5;
          warn = 'teaches';
        }
        if (_hasLesson(w, s)) {
          v += 2e5;
          warn = warn == null ? 'lesson' : '$warn+lesson';
        }
        v += load[w.id]! * 100.0 + (daily['${w.id}|${s.date}'] ?? 0) * 30.0 + k * 0.001;
        cost[r][k] = v;
        why[r][k] = warn;
      }
      // not covered: more than anything else, so everyone who can be is
      for (var k = staff.length; k < cols; k++) {
        cost[r][k] = 1e10;
      }
    }
    final pick = _assign(cost);
    for (var r = 0; r < todo.length; r++) {
      final (s, c) = todo[r];
      final k = pick[r];
      final paper = byPaper[s.paper]!;
      if (k >= staff.length || cost[r][k] >= none) {
        made.add(XDuty(paper: s.paper, stream: c, room: rooms[c]));
        out.add(XNote('${classes[c]?.name ?? 'A class'} has no invigilator for ${paper.name} on ${dateWords(s.date)}.', problem: true, paper: s.paper, help: 'Add someone who may invigilate on that day.'));
        continue;
      }
      final w = staff[k];
      made.add(XDuty(paper: s.paper, stream: c, staff: w.id, room: rooms[c]));
      busy[w.id]!.add(s);
      load[w.id] = load[w.id]! + 1;
      daily['${w.id}|${s.date}'] = (daily['${w.id}|${s.date}'] ?? 0) + 1;
      final warn = why[r][k];
      if (warn != null) {
        final cls = classes[c]?.name ?? 'a class';
        if (warn.contains('over')) out.add(XNote('${w.name} invigilates more than the ${w.max} times asked.', paper: s.paper, help: 'Add more people who may invigilate, or allow more times.'));
        if (warn.contains('teaches')) out.add(XNote('${w.name} teaches ${paper.name.split(' ').skip(1).join(' ')} to $cls and invigilates it too: nobody else was free.', paper: s.paper, help: 'Add someone who may invigilate at that time.'));
        if (warn.contains('lesson')) out.add(XNote('${w.name} has lessons on ${dateWords(s.date)} at ${clock(s.starts)} and invigilates then: nobody else was free.', paper: s.paper, help: 'Add someone who may invigilate at that time.'));
      }
    }
  }
  // the rooms two classes share at one time
  final byTime = <String, List<XDuty>>{};
  for (final d in made) {
    final s = sittings.where((x) => x.paper == d.paper).firstOrNull;
    if (s == null || d.room == null) continue;
    byTime.putIfAbsent('${s.date}|${d.room}', () => []).add(d);
  }
  for (final e in byTime.entries) {
    for (var i = 0; i < e.value.length; i++) {
      for (var j = i + 1; j < e.value.length; j++) {
        final a = sittings.firstWhere((x) => x.paper == e.value[i].paper), b = sittings.firstWhere((x) => x.paper == e.value[j].paper);
        if (a.overlaps(b)) out.add(XNote('Room ${e.value[i].room} is used by two classes at the same time on ${dateWords(a.date)}.', paper: a.paper, help: 'Give one of the classes another room.'));
      }
    }
  }
  duties?.addAll(made);
  return out;
}

bool _hasLesson(XStaff w, XSitting s) {
  final weekday = DateTime.fromMillisecondsSinceEpoch(s.date, isUtc: true).weekday;
  for (final (a, b) in w.lessons[weekday] ?? const <(int, int)>[]) {
    if (a < s.ends && s.starts < b) return true;
  }
  return false;
}

/// Minimum cost assignment of rows to columns (Hungarian method); one column for each row at most. Returns the column of each row.
List<int> _assign(List<List<double>> cost) {
  final n = cost.length, m = cost.first.length;
  final u = List<double>.filled(n + 1, 0), v = List<double>.filled(m + 1, 0);
  final p = List<int>.filled(m + 1, 0), way = List<int>.filled(m + 1, 0);
  for (var i = 1; i <= n; i++) {
    p[0] = i;
    var j0 = 0;
    final minv = List<double>.filled(m + 1, double.infinity);
    final used = List<bool>.filled(m + 1, false);
    do {
      used[j0] = true;
      final i0 = p[j0];
      var delta = double.infinity;
      var j1 = 0;
      for (var j = 1; j <= m; j++) {
        if (used[j]) continue;
        final cur = cost[i0 - 1][j - 1] - u[i0] - v[j];
        if (cur < minv[j]) {
          minv[j] = cur;
          way[j] = j0;
        }
        if (minv[j] < delta) {
          delta = minv[j];
          j1 = j;
        }
      }
      for (var j = 0; j <= m; j++) {
        if (used[j]) {
          u[p[j]] += delta;
          v[j] -= delta;
        } else {
          minv[j] -= delta;
        }
      }
      j0 = j1;
    } while (p[j0] != 0);
    do {
      final j1 = way[j0];
      p[j0] = p[j1];
      j0 = j1;
    } while (j0 != 0);
  }
  final out = List<int>.filled(n, -1);
  for (var j = 1; j <= m; j++) {
    if (p[j] != 0) out[p[j] - 1] = j - 1;
  }
  return out;
}

/// Solve with what is kept in place, or only give the invigilators again when [onlyInvigilators]: the sittings given stay as they are.
XResult solveAgain(XInput input, {List<XSitting> keepSittings = const [], bool onlyInvigilators = false}) {
  if (onlyInvigilators) {
    final duties = <XDuty>[];
    final notes = <XNote>[...assignInvigilators(input, keepSittings, duties: duties), ...clashes(input, keepSittings), ...checkRules(input, keepSittings)];
    final placed = {for (final s in keepSittings) s.paper};
    return XResult(sittings: keepSittings, duties: duties, unplaced: [for (final p in input.papers) if (!placed.contains(p.id)) XNote('${p.name} has no sitting yet.', problem: true, paper: p.id, help: 'Make the whole exam timetable again.')], notes: notes, relaxed: 0, staffed: input.staff.isNotEmpty);
  }
  final keep = {for (final s in keepSittings) s.paper: XTime(s.date, s.starts)};
  return solveExam(XInput(days: input.days, papers: input.papers, classes: input.classes, staff: input.staff, rules: input.rules, busy: input.busy, keep: {...input.keep, ...keep}, seed: input.seed, effort: input.effort));
}

Future<XResult> solveAgainInBackground(XInput input, {List<XSitting> keepSittings = const [], bool onlyInvigilators = false}) => Isolate.run(() => solveAgain(input, keepSittings: keepSittings, onlyInvigilators: onlyInvigilators));

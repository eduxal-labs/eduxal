// "Check all" before an exam is made: what is missing or cannot work, in plain words, with the step that fixes it, and whether the time is enough.

import 'dart:math';

import '../data/db.dart';
import '../data/ids.dart';
import 'plan.dart';
import 'solver.dart';

class PlanIssue {
  const PlanIssue(this.step, this.words, {this.problem = true});

  /// The step (0 to 6) where it is fixed.
  final int step;
  final String words;

  /// A problem stops the exam from being made; otherwise it is a warning.
  final bool problem;
}

/// How much room the days give the papers.
class Room {
  const Room({required this.papers, required this.days, required this.sessions, required this.needSessions, required this.needDays, required this.longestPaper, required this.longestSession});
  final int papers;
  final int days;
  final int sessions;

  /// The least sessions one grade's papers need (a student sits one paper in a session), and the least days at the daily limit.
  final int needSessions;
  final int needDays;
  final int longestPaper;
  final int longestSession;
  bool get enough => sessions >= needSessions && days >= needDays && longestSession >= longestPaper;
}

Room roomFor(ExamPlan p, int starts, int ends, {List<XPaper>? papers}) {
  final dates = examDates(p, starts, ends);
  final sessions = dates.fold<int>(0, (n, d) => n + slotsOn(p, d).length);
  final byGrade = <String, int>{};
  var longest = 0;
  var count = 0;
  for (final g in p.grades) {
    for (final s in p.subjects[g] ?? const <PlanSubject>[]) {
      if (!s.on) continue;
      for (final pp in s.papers) {
        byGrade[g] = (byGrade[g] ?? 0) + 1;
        longest = max(longest, pp.minutes);
        count++;
      }
    }
  }
  final most = byGrade.values.fold<int>(0, max);
  final longestSession = dates.fold<int>(0, (m, d) => max(m, slotsOn(p, d).fold<int>(0, (x, s) => max(x, s.length))));
  return Room(papers: count, days: dates.length, sessions: sessions, needSessions: most, needDays: most == 0 ? 0 : (most / max(1, p.rules.maxPerDay)).ceil(), longestPaper: longest, longestSession: longestSession);
}

/// What is wrong with the plan, step by step.
List<PlanIssue> checkPlan(Db db, ExamPlan p, {required int starts, required int ends, required String name, required String? term}) {
  final out = <PlanIssue>[];
  if (name.trim().isEmpty) out.add(const PlanIssue(0, 'The exam has no name.'));
  if (term == null) out.add(const PlanIssue(0, 'No term is chosen.'));
  if (ends < starts) out.add(const PlanIssue(0, 'The last day comes before the first day.'));
  if (p.grades.isEmpty) out.add(const PlanIssue(1, 'No grade is chosen.'));
  var papers = 0;
  for (final g in p.grades) {
    final gname = (db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(g)]) as String?) ?? 'A grade';
    final classes = [for (final c in classesOfGrade(db, g)) if (!p.leftOut.contains(c.id)) c];
    if (classes.isEmpty) out.add(PlanIssue(1, '$gname has no class in this exam.'));
    final on = [for (final s in p.subjects[g] ?? const <PlanSubject>[]) if (s.on) s];
    if (on.isEmpty) out.add(PlanIssue(2, '$gname has no subject in this exam.'));
    for (final s in on) {
      if (s.papers.isEmpty) out.add(PlanIssue(2, '$gname ${s.name} has no paper.'));
      for (final pp in s.papers) {
        papers++;
        final label = '$gname ${s.name}${pp.name.isEmpty ? '' : ' ${pp.name}'}';
        if (pp.marks < 1 || pp.marks > 1000) out.add(PlanIssue(2, '$label: marks must be between 1 and 1000.'));
        if (pp.minutes < 5 || pp.minutes > 600) out.add(PlanIssue(2, '$label: the time must be between 5 and 600 minutes.'));
        if (p.cover[pp.id]?.isEmpty ?? true) out.add(PlanIssue(3, '$label covers no topic.'));
      }
    }
  }
  if (papers == 0 && p.grades.isNotEmpty) out.add(const PlanIssue(2, 'There are no papers.'));
  final r = roomFor(p, starts, ends);
  if (r.days == 0) {
    out.add(const PlanIssue(4, 'No day is chosen for the exam.'));
  } else if (r.sessions == 0) {
    out.add(const PlanIssue(4, 'The days have no session.'));
  } else {
    if (r.longestSession < r.longestPaper) out.add(PlanIssue(4, 'The longest paper takes ${r.longestPaper} minutes and the longest session is ${r.longestSession}. Make a session longer.'));
    if (r.sessions < r.needSessions) out.add(PlanIssue(4, 'One grade has ${r.needSessions} papers and the days have only ${r.sessions} sessions. Add days or sessions.'));
    if (r.days < r.needDays) out.add(PlanIssue(4, 'With ${plural2(p.rules.maxPerDay, 'paper')} a day at most, ${r.needDays} days are needed and ${r.days} are chosen. Add days or allow more papers a day.'));
  }
  final pool = p.invigilators ?? [for (final t in db.select('SELECT user FROM teachers')) hexOf(t['user'])];
  final classes = {for (final g in p.grades) for (final c in classesOfGrade(db, g)) if (!p.leftOut.contains(c.id)) c.id};
  if (pool.isEmpty) {
    out.add(const PlanIssue(5, 'Nobody is chosen to invigilate. The exam timetable will have no invigilators.', problem: false));
  } else {
    final bigGrade = p.grades.fold<int>(0, (m, g) => max(m, classesOfGrade(db, g).where((c) => !p.leftOut.contains(c.id)).length));
    if (pool.length < bigGrade) out.add(PlanIssue(5, 'A grade has $bigGrade classes sitting together and only ${pool.length} people may invigilate.'));
    if (p.maxTimes != null && papers > 0 && pool.length * p.maxTimes! < classes.length) out.add(PlanIssue(5, 'Each person invigilates at most ${p.maxTimes} times: that cannot cover ${classes.length} classes.', problem: false));
  }
  return out;
}

String plural2(int n, String w) => '$n ${n == 1 ? w : '${w}s'}';

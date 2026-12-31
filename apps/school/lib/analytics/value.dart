// Fair comparisons: what a class did against what the SAME students did elsewhere (value added), a careful forecast for one student,
// and what a goal needs. Few students are never judged: below [fewStudents] the answer is "too few to say".

import 'dart:math' as math;

import 'dataset.dart';
import 'engine.dart';
import 'series.dart';

/// Fewer students than this are too few to judge a class or a teacher by.
const fewStudents = 8;

/// The result of a value-added check, in hundredths of a percent.
class ValueAdded {
  const ValueAdded(this.n, this.vsOthers, this.seOthers, this.vsBefore, this.nBefore, this.seBefore);
  final int n;

  /// How much better (+) or worse (−) this class did in the subject than in the same students' other subjects, against how the whole grade did.
  final double? vsOthers;
  final double seOthers;

  /// The same against the students' own marks in the subject last time, against the grade's change.
  final double? vsBefore;
  final int nBefore;
  final double seBefore;

  bool get few => n < fewStudents;

  /// Clear: further from nothing than two times the usual wobble of such a figure.
  bool get clearOthers => !few && vsOthers != null && vsOthers!.abs() > 2 * seOthers;
  bool get clearBefore => nBefore >= fewStudents && vsBefore != null && vsBefore!.abs() > 2 * seBefore;
  static const none = ValueAdded(0, null, 0, null, 0, 0);
}

double _mean(List<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
double _se(List<double> v) {
  if (v.length < 2) return 0;
  final m = _mean(v);
  var sq = 0.0;
  for (final x in v) {
    sq += (x - m) * (x - m);
  }
  return math.sqrt(sq / (v.length - 1)) / math.sqrt(v.length);
}

/// A student's score in [subject] against the mean of their other subjects, or null when they have no other.
double? _gap(StudentExam s, String subject) {
  final l = s.lines[subject];
  if (l == null || s.lines.length < 2) return null;
  var sum = 0;
  for (final e in s.lines.entries) {
    if (e.key != subject) sum += e.value.score;
  }
  return l.score - sum / (s.lines.length - 1);
}

/// Value added of one class in one subject. [before]: the grade as it was in the exam before, to compare each student with their own last mark.
ValueAdded valueAdded(Dataset ds, GradeResult g, String subject, String cls, {GradeResult? before}) {
  final mine = <double>[], all = <double>[];
  for (final s in g.students) {
    final d = _gap(s, subject);
    if (d == null) continue;
    all.add(d);
    if (s.cls == cls) mine.add(d);
  }
  double? va;
  var se = 0.0;
  if (mine.isNotEmpty && all.isNotEmpty) {
    va = _mean(mine) - _mean(all);
    se = _se(mine);
  }
  double? vb;
  var nb = 0;
  var seb = 0.0;
  if (before != null) {
    final name = ds.subject(subject)?.name;
    String? old;
    for (final id in before.subjects.keys) {
      if (subjectKey(ds.subject(id)?.name ?? '') == subjectKey(name ?? '')) old = id;
    }
    if (old != null) {
      final mineD = <double>[], allD = <double>[];
      for (final s in g.students) {
        final a = s.lines[subject]?.score, b = before.byStudent[s.student.id]?.lines[old]?.score;
        if (a == null || b == null) continue;
        allD.add((a - b).toDouble());
        if (s.cls == cls) mineD.add((a - b).toDouble());
      }
      if (mineD.isNotEmpty && allD.isNotEmpty) {
        vb = _mean(mineD) - _mean(allD);
        nb = mineD.length;
        seb = _se(mineD);
      }
    }
  }
  return ValueAdded(mine.length, va, se, vb, nb, seb);
}

/// A forecast for the next exam: most likely value and a range, all in hundredths of a percent.
class Forecast {
  const Forecast(this.n, this.expected, this.low, this.high, this.trend, this.sure);
  final int n;
  final double expected;
  final double low;
  final double high;

  /// Change per exam as the line through the marks goes, before it is made careful.
  final double trend;

  /// 2 fairly sure, 1 not very sure, 0 a rough guess.
  final int sure;

  String get sureWords => switch (sure) { 2 => 'fairly sure', 1 => 'not very sure', _ => 'a rough guess' };
}

const _t80 = {1: 3.08, 2: 1.89, 3: 1.64, 4: 1.53, 5: 1.48, 6: 1.44, 7: 1.41, 8: 1.40, 9: 1.38};

/// The marks of the last exams (means, oldest first), forecast one exam on. Needs at least three. The line is made careful: only part of the
/// trend is carried forward, the range is wide while there are few exams, and never goes under 0 or over 100.
Forecast? forecast(List<num> means) {
  final n = means.length;
  if (n < 3) return null;
  final y = [for (final m in means) m.toDouble()];
  final xbar = (n - 1) / 2, ybar = _mean(y);
  var sxx = 0.0, sxy = 0.0;
  for (var i = 0; i < n; i++) {
    sxx += (i - xbar) * (i - xbar);
    sxy += (i - xbar) * (y[i] - ybar);
  }
  final b = sxx == 0 ? 0.0 : sxy / sxx;
  final a = ybar - b * xbar;
  var sse = 0.0;
  for (var i = 0; i < n; i++) {
    final r = y[i] - (a + b * i);
    sse += r * r;
  }
  final dof = n - 2;
  final s = math.max(math.sqrt(sse / dof), 300.0); // no exam is ever sure to within less than 3 points
  final level = a + b * (n - 1);
  final carry = n / (n + 3);
  final expected = (level + b * carry).clamp(0.0, 10000.0);
  final t = dof >= 10 ? 1.37 : _t80[dof]!;
  final width = t * s * math.sqrt(1 + 1 / n + (n - xbar) * (n - xbar) / sxx);
  final low = (expected - width).clamp(0.0, 10000.0), high = (expected + width).clamp(0.0, 10000.0);
  final span = (high - low);
  final sure = span <= 1600 && n >= 4 ? 2 : (span <= 3000 ? 1 : 0);
  return Forecast(n, expected, low, high, b, sure);
}

/// One step of a plan towards a goal.
class Step {
  const Step(this.subject, this.now, this.raise);
  final String subject;
  final int now;

  /// Hundredths of a percent to add.
  final int raise;
}

class GoalPlan {
  const GoalPlan(this.goal, this.now, this.gap, this.steps, this.hard, this.reached);
  final int goal;
  final int now;

  /// Hundredths still to find in the mean (0 when reached).
  final int gap;
  final List<Step> steps;

  /// More than 15 points in one exam is a big step: say so.
  final bool hard;
  final bool reached;
}

/// What it takes for [now] (a student's mean, with their subject scores) to reach [goal] (hundredths). The rise is shared among the weakest
/// subjects, each asked for at most 25 points more and never beyond 100%.
GoalPlan planGoal(int now, Map<String, int> subjects, int goal) {
  final gap = goal - now;
  if (gap <= 0) return GoalPlan(goal, now, 0, const [], false, true);
  final order = subjects.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
  var need = gap * order.length; // total raise over all subjects
  final raise = {for (final e in order) e.key: 0};
  const cap = 2500;
  // lift the lowest subject a little at a time until the total is found or nothing can rise any more
  while (need > 0) {
    MapEntry<String, int>? low;
    for (final e in order) {
      final room = math.min(cap, 10000 - e.value) - raise[e.key]!;
      if (room <= 0) continue;
      if (low == null || e.value + raise[e.key]! < low.value + raise[low.key]!) low = e;
    }
    if (low == null) break;
    final room = math.min(cap, 10000 - low.value) - raise[low.key]!;
    final step = math.min(math.min(50, room), need);
    raise[low.key] = raise[low.key]! + step;
    need -= step;
  }
  final steps = [for (final e in order) if (raise[e.key]! > 0) Step(e.key, e.value, raise[e.key]!)];
  return GoalPlan(goal, now, gap, steps, gap > 1500 || need > 0, false);
}

/// The mean the remaining exams must have so that all of the term's exams average [goal]: with [done] marks so far and [total] exams in all.
double? neededOnAverage(List<num> done, int goal, int total) {
  if (total <= done.length) return null;
  var sum = 0.0;
  for (final d in done) {
    sum += d;
  }
  return (goal * total - sum) / (total - done.length);
}

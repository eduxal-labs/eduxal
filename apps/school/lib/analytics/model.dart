// The plain shapes the analysis works on. Nothing here knows about the screen or the database: the sums are
// the same wherever they run, and the tests check them by hand.
//
// Scores are whole numbers in hundredths of a percent (10000 = 100%), as the school keeps them on report
// cards. Means and spreads are doubles in the same unit.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' show gradeSwatches;

/// Rounds like the school's server does (half goes up).
int roundUp(double x) => (x + 0.5).floor();

/// A mark as a score out of 10000, as the school works it out for one paper.
int paperPercent(int score, int marks) => marks > 0 ? roundUp(score * 10000 / marks) : 0;

/// One grade of a curriculum's scale.
class Band {
  const Band(this.id, this.label, this.min, this.max, this.points, this.position, [this.subject, this.colour]);
  final String id;
  final String label;
  final int min;
  final int max;
  final int points;
  final int position;

  /// Set when this scale is only for one subject.
  final String? subject;

  /// The swatch (0 to 47) chosen for this grade, or null: its colour is worked out from its place in the scale ([Scale.swatchOf]).
  final int? colour;
}

/// The grades a curriculum gives, and whether it ranks students.
class Scale {
  Scale(List<Band> bands, {this.ranks = true}) : bands = List.unmodifiable(bands);
  final List<Band> bands;

  /// A curriculum that does not rank shows no positions anywhere.
  final bool ranks;

  static final none = Scale(const [], ranks: false);

  /// Bands written as 0 to 100 are compared with whole percents; bands in hundredths are compared as they are.
  late final int unit = bands.isNotEmpty && bands.every((b) => b.max <= 100) ? 100 : 1;

  List<Band> _of(String? subject) {
    final own = subject == null ? const <Band>[] : bands.where((b) => b.subject == subject).toList();
    return own.isNotEmpty ? own : bands.where((b) => b.subject == null).toList();
  }

  int _key(int score) => unit == 100 ? roundUp(score / 100) : score;

  /// The band a score falls in (the subject's own scale when it has one), or null.
  Band? find(int score, [String? subject]) {
    final k = _key(score);
    for (final b in _of(subject)) {
      if (k >= b.min && k <= b.max) return b;
    }
    return null;
  }

  Band? byId(String? id) {
    if (id == null) return null;
    for (final b in bands) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// The best band of the scale, and the lowest.
  Band? top([String? subject]) => _pick(subject, (a, b) => a.min > b.min);
  Band? bottom([String? subject]) => _pick(subject, (a, b) => a.min < b.min);
  Band? _pick(String? subject, bool Function(Band, Band) better) {
    Band? best;
    for (final b in _of(subject)) {
      if (best == null || better(b, best)) best = b;
    }
    return best;
  }

  /// The next better band above [b] on the same scale, or null at the top.
  Band? above(Band b) {
    Band? best;
    for (final x in _of(b.subject)) {
      if (x.min > b.min && (best == null || x.min < best.min)) best = x;
    }
    return best;
  }

  /// Hundredths of a percent still missing to reach the next band from [score], or null at the top or without bands.
  int? toNext(int score, [String? subject]) {
    final b = find(score, subject);
    if (b == null) return null;
    final up = above(b);
    if (up == null) return null;
    return up.min * unit - score;
  }

  /// The bands of the scale from best to lowest.
  List<Band> ordered([String? subject]) => [..._of(subject)]..sort((a, b) => b.min.compareTo(a.min));

  late final Map<String, int> _swatches = _workOutSwatches();

  Map<String, int> _workOutSwatches() {
    final out = <String, int>{};
    for (final subject in {null, for (final b in bands) b.subject}) {
      final list = ordered(subject);
      final s = gradeSwatches([for (final b in list) b.label], [for (final b in list) b.colour]);
      for (var i = 0; i < list.length; i++) {
        out[list[i].id] = s[i];
      }
    }
    return out;
  }

  /// The swatch a grade of this scale is shown in, always the same: the one chosen for it, or else the one its place in the scale gives.
  int swatchOf(Band b) => _swatches[b.id] ?? 0;

  /// The swatch of the grade written [label] on the scale that grades [subject] (the overall scale when it has none of its own), or null when no scale has such a grade.
  int? swatchByLabel(String? label, [String? subject]) {
    if (label == null) return null;
    for (final b in _of(subject)) {
      if (b.label == label) return swatchOf(b);
    }
    // not on that scale (a family's card names the grade, not the subject): the same word on any other scale of the curriculum
    for (final b in bands) {
      if (b.label == label) return swatchOf(b);
    }
    return null;
  }
}

/// What a set of scores looks like. All in hundredths of a percent.
class Stat {
  const Stat(this.n, this.mean, this.median, this.sd, this.min, this.max, this.q1, this.q3);
  final int n;
  final double mean;
  final double median;
  final double sd;
  final double min;
  final double max;
  final double q1;
  final double q3;

  double get iqr => q3 - q1;

  static const empty = Stat(0, 0, 0, 0, 0, 0, 0, 0);
  bool get isEmpty => n == 0;

  /// The share of scores at or above [line] (hundredths), 0 to 1, given the scores.
  static double share(Iterable<num> xs, num line) {
    var n = 0, k = 0;
    for (final x in xs) {
      n++;
      if (x >= line) k++;
    }
    return n == 0 ? 0 : k / n;
  }

  factory Stat.of(Iterable<num> xs) {
    final v = [for (final x in xs) x.toDouble()]..sort();
    final n = v.length;
    if (n == 0) return empty;
    var sum = 0.0;
    for (final x in v) {
      sum += x;
    }
    final mean = sum / n;
    var sq = 0.0;
    for (final x in v) {
      sq += (x - mean) * (x - mean);
    }
    final sd = n > 1 ? math.sqrt(sq / (n - 1)) : 0.0;
    return Stat(n, mean, quantile(v, 0.5), sd, v.first, v.last, quantile(v, 0.25), quantile(v, 0.75));
  }
}

/// A quantile of a sorted list by straight-line steps between neighbours.
double quantile(List<double> sorted, double q) {
  if (sorted.isEmpty) return 0;
  if (sorted.length == 1) return sorted.first;
  final at = q * (sorted.length - 1);
  final lo = at.floor(), hi = at.ceil();
  return sorted[lo] + (sorted[hi] - sorted[lo]) * (at - lo);
}

/// Competition ranking, as the school ranks: students with the same score share a position, and the next one skips.
/// [order] is the scores, best first. Returns the position of each in that order.
List<int> positionsOf(List<int> bestFirst) {
  final out = <int>[];
  var rank = 0;
  for (var i = 0; i < bestFirst.length; i++) {
    if (i == 0 || bestFirst[i] != bestFirst[i - 1]) rank = i + 1;
    out.add(rank);
  }
  return out;
}

/// A number with what it is made of, for the tap that explains it.
class Fig {
  const Fig(this.label, this.value, this.basis);
  final String label;
  final String value;

  /// Plain lines: how the number came about, with the numbers that went into it.
  final List<String> basis;
}

/// Percent text from hundredths: 58.4 -> "58%". [digits] 1 gives "58.4%".
String pc(num? hundredths, {int digits = 0}) => hundredths == null ? '—' : '${(hundredths / 100).toStringAsFixed(digits)}%';

/// A change in percentage points with its sign: "+4", "−2", "0".
String signed(num? hundredths, {int digits = 0}) {
  if (hundredths == null) return '—';
  final v = hundredths / 100;
  final s = v.abs().toStringAsFixed(digits);
  if (double.parse(s) == 0) return '0';
  return '${v > 0 ? '+' : '−'}$s';
}

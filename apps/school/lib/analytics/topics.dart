// Topics and questions, when the school has the answers to single questions: how well each topic went in each class, which questions
// went worst, which did not tell strong from weak, and what to teach again. Without answers the page says so and shows nothing else.

import 'dart:math' as math;

import 'dataset.dart';
import 'engine.dart';

/// Fewer answers than this to a question say too little about it.
const fewAnswers = 15;

class QuestionStat {
  QuestionStat(this.paper, this.question, this.number, this.n, this.marks, this.ratio, this.full, this.zero, this.tells, this.topic);
  final String paper;
  final String question;
  final int number;
  final int n;
  final int marks;

  /// Mean share of the marks won, 0 to 1.
  final double ratio;

  /// Share who won every mark; share who won none.
  final double full;
  final double zero;

  /// How well the question told strong from weak: how the marks on it go with the marks on the rest of the paper (-1 to 1), or null with too few answers.
  final double? tells;
  final String? topic;
  bool get reliable => n >= fewAnswers;
}

class TopicStat {
  TopicStat(this.topic, this.name, this.subject);
  final String topic;
  final String name;
  final String? subject;
  final Map<String, ({int students, double ratio, int under})> byClass = {};
  int students = 0;
  double ratio = 0;

  /// Students under half of the topic's marks.
  int under = 0;
  int questions = 0;
}

class Verdict {
  Verdict(this.questions, this.topics, this.worst, this.blunt, this.reteach, this.answers);
  final List<QuestionStat> questions;
  final List<TopicStat> topics;

  /// The questions that went worst (reliable ones, lowest first).
  final List<QuestionStat> worst;

  /// Questions that did not tell strong from weak (not simply too easy or too hard).
  final List<QuestionStat> blunt;

  /// Topics to teach again, weakest first.
  final List<TopicStat> reteach;
  final int answers;
  bool get empty => answers == 0;
}

double? _correlation(List<double> x, List<double> y) {
  final n = x.length;
  if (n < 3) return null;
  var sx = 0.0, sy = 0.0;
  for (var i = 0; i < n; i++) {
    sx += x[i];
    sy += y[i];
  }
  final mx = sx / n, my = sy / n;
  var sxy = 0.0, sxx = 0.0, syy = 0.0;
  for (var i = 0; i < n; i++) {
    sxy += (x[i] - mx) * (y[i] - my);
    sxx += (x[i] - mx) * (x[i] - mx);
    syy += (y[i] - my) * (y[i] - my);
  }
  if (sxx == 0 || syy == 0) return null;
  return sxy / math.sqrt(sxx * syy);
}

/// Works the answers of one exam out for one grade.
Verdict analyseAnswers(Dataset ds, GradeResult g, List<AAnswer> answers) {
  final mine = [for (final a in answers) if (g.byStudent.containsKey(a.student)) a];
  if (mine.isEmpty) return Verdict(const [], const [], const [], const [], const [], 0);
  // per paper: each student's total, and their answers by question
  final byPaper = <String, Map<String, List<AAnswer>>>{};
  for (final a in mine) {
    ((byPaper[a.paper] ??= {})[a.student] ??= []).add(a);
  }
  final qs = <QuestionStat>[];
  for (final p in byPaper.entries) {
    final totals = <String, (int, int)>{};
    for (final s in p.value.entries) {
      totals[s.key] = (s.value.fold(0, (a, x) => a + x.score), s.value.fold(0, (a, x) => a + x.marks));
    }
    final byQ = <String, List<AAnswer>>{};
    for (final list in p.value.values) {
      for (final a in list) {
        (byQ[a.question] ??= []).add(a);
      }
    }
    for (final q in byQ.entries) {
      final list = q.value;
      var got = 0, out = 0, full = 0, zero = 0;
      for (final a in list) {
        got += a.score;
        out += a.marks;
        if (a.score >= a.marks && a.marks > 0) full++;
        if (a.score == 0) zero++;
      }
      double? tells;
      if (list.length >= fewAnswers) {
        final xs = <double>[], ys = <double>[];
        for (final a in list) {
          final t = totals[a.student]!;
          final restMarks = t.$2 - a.marks;
          if (restMarks <= 0 || a.marks <= 0) continue;
          xs.add(a.score / a.marks);
          ys.add((t.$1 - a.score) / restMarks);
        }
        tells = _correlation(xs, ys);
      }
      final number = list.map((a) => a.number).fold(0, math.max);
      final topics = <String, int>{};
      for (final a in list) {
        if (a.topic != null) topics[a.topic!] = (topics[a.topic!] ?? 0) + 1;
      }
      String? topic;
      var best = 0;
      for (final t in topics.entries) {
        if (t.value > best) {
          best = t.value;
          topic = t.key;
        }
      }
      qs.add(QuestionStat(p.key, q.key, number, list.length, list.isEmpty ? 0 : (out / list.length).round(), out == 0 ? 0 : got / out, full / list.length, zero / list.length, tells, topic));
    }
  }
  // topics
  final names = {for (final t in ds.topics) t.id: t};
  final tops = <String, TopicStat>{};
  final cells = <String, Map<String, (double, double)>>{}; // topic -> student -> (got, out)
  for (final a in mine) {
    final id = a.topic ?? '';
    if (id.isEmpty) continue;
    final t = tops.putIfAbsent(id, () => TopicStat(id, names[id]?.name ?? 'Other', names[id]?.subject));
    final c = (cells[id] ??= {})[a.student] ?? (0.0, 0.0);
    cells[id]![a.student] = (c.$1 + a.score, c.$2 + a.marks);
    t.questions++;
  }
  for (final e in cells.entries) {
    final t = tops[e.key]!;
    var got = 0.0, out = 0.0;
    final perClass = <String, List<(double, double)>>{};
    for (final s in e.value.entries) {
      got += s.value.$1;
      out += s.value.$2;
      final cls = g.byStudent[s.key]!.cls;
      (perClass[cls] ??= []).add(s.value);
      t.students++;
      if (s.value.$2 > 0 && s.value.$1 / s.value.$2 < 0.5) t.under++;
    }
    t.ratio = out == 0 ? 0 : got / out;
    for (final c in perClass.entries) {
      var cg = 0.0, co = 0.0;
      var under = 0;
      for (final v in c.value) {
        cg += v.$1;
        co += v.$2;
        if (v.$2 > 0 && v.$1 / v.$2 < 0.5) under++;
      }
      t.byClass[c.key] = (students: c.value.length, ratio: co == 0 ? 0 : cg / co, under: under);
    }
  }
  final topicList = tops.values.toList()..sort((a, b) => a.ratio.compareTo(b.ratio));
  final reliable = [for (final q in qs) if (q.reliable) q];
  final worst = ([...reliable]..sort((a, b) => a.ratio.compareTo(b.ratio))).take(5).toList();
  final blunt = [
    for (final q in reliable)
      if (q.tells != null && q.tells! < 0.15 && q.ratio > 0.1 && q.ratio < 0.9) q,
  ]..sort((a, b) => a.tells!.compareTo(b.tells!));
  final reteach = [for (final t in topicList) if (t.students >= 5 && (t.ratio < 0.5 || t.under * 10 >= t.students * 4)) t];
  qs.sort((a, b) => a.number != b.number ? a.number.compareTo(b.number) : a.question.compareTo(b.question));
  return Verdict(qs, topicList, worst, blunt, reteach, mine.length);
}

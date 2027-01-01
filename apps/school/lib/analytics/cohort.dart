// The few figures at the top of a grade's or a class's page of an exam: who sat, the mean and its grade, how many passed, the best student,
// how the grades are spread, the strongest and weakest subjects, and the classes side by side. All of it is read from the engine's result
// (engine.dart); nothing is worked out twice. A person who sees only some subjects gets the figures of those subjects and nothing else.

import 'attention.dart' show passLine;
import 'dataset.dart';
import 'engine.dart';
import 'merit.dart';
import 'model.dart';

/// A set of students of one exam: the whole grade or one class.
class Cohort {
  Cohort(this.g, this.students, this.stat, this.bands, this.subjects, {this.cls});
  final GradeResult g;
  final List<StudentExam> students;
  final Stat stat;

  /// Band id -> how many students have it as their overall grade.
  final Map<String, int> bands;
  final Map<String, SubjectStat> subjects;
  final ClassResult? cls;

  int get sat => students.where((s) => s.hasMarks).length;

  /// Students with a mean, and how many of them are at or over the pass line (40%, as the attention list uses).
  int get ranked => students.where((s) => s.mean != null).length;
  int get passed => students.where((s) => s.mean != null && s.mean! >= passLine).length;
  double? get passRate => ranked == 0 ? null : passed / ranked;
  Band? get meanBand => stat.n == 0 ? null : g.scale.find(stat.mean.round());
  int get absent => students.fold(0, (a, s) => a + s.absent);
  int get missing => students.fold(0, (a, s) => a + s.missing);
}

Cohort cohortOf(GradeResult g, {String? cls}) {
  if (cls == null) return Cohort(g, g.students, g.stat, g.bands, {for (final e in g.subjects.entries) e.key: e.value.grade});
  final c = g.classes[cls];
  if (c == null) return Cohort(g, const [], Stat.empty, const {}, const {});
  return Cohort(g, c.students, c.stat, c.bands, c.subjects, cls: c);
}

/// A subject and how it went.
class SubjectMean {
  const SubjectMean(this.subject, this.name, this.mean, this.n);
  final String subject;
  final String name;

  /// Hundredths of a percent.
  final double mean;
  final int n;
}

/// The subjects with marks, best first.
List<SubjectMean> subjectMeans(Dataset ds, Cohort c, {Set<String>? only}) {
  final out = [
    for (final e in c.subjects.entries)
      if (e.value.stat.n > 0 && (only == null || only.contains(e.key))) SubjectMean(e.key, ds.subject(e.key)?.name ?? '', e.value.stat.mean, e.value.stat.n),
  ];
  out.sort((a, b) {
    final x = b.mean.compareTo(a.mean);
    return x != 0 ? x : a.name.compareTo(b.name);
  });
  return out;
}

/// The strongest and the weakest subjects: up to two each, never the same subject twice.
({List<SubjectMean> strongest, List<SubjectMean> weakest}) extremes(List<SubjectMean> all) {
  if (all.length < 2) return (strongest: all, weakest: const []);
  final k = all.length >= 4 ? 2 : 1;
  return (strongest: all.take(k).toList(), weakest: all.reversed.take(k).toList());
}

/// One class in the table of classes side by side.
class ClassLine {
  const ClassLine(this.cls, this.students, this.sat, this.mean, this.spread, this.passRate, this.best, this.place);
  final AClass cls;
  final int students;
  final int sat;

  /// Hundredths of a percent, or null.
  final double? mean;

  /// The lowest and the highest student mean, or null.
  final (double, double)? spread;
  final double? passRate;

  /// The class's best subject.
  final SubjectMean? best;
  final int? place;
}

/// The classes of a grade side by side, best mean first, for those named in [only] (all when null).
List<ClassLine> classLines(Dataset ds, GradeResult g, {Set<String>? only}) {
  final out = <ClassLine>[];
  for (final cr in g.classes.values) {
    if (only != null && !only.contains(cr.cls.id)) continue;
    final c = cohortOf(g, cls: cr.cls.id);
    final subs = subjectMeans(ds, c);
    out.add(ClassLine(
      cr.cls,
      cr.students.length,
      c.sat,
      cr.stat.n == 0 ? null : cr.stat.mean,
      cr.stat.n == 0 ? null : (cr.stat.min, cr.stat.max),
      c.passRate,
      subs.firstOrNull,
      cr.place,
    ));
  }
  out.sort((a, b) {
    if (a.mean == null || b.mean == null) return a.mean == null ? (b.mean == null ? a.cls.name.compareTo(b.cls.name) : 1) : -1;
    final x = b.mean!.compareTo(a.mean!);
    return x != 0 ? x : a.cls.name.compareTo(b.cls.name);
  });
  return out;
}

/// What a subject teacher sees of a subject in a class: how many have a mark, the mean, how many passed and the best mark.
class SubjectLine {
  const SubjectLine(this.subject, this.name, this.taken, this.entered, this.absent, this.mean, this.passRate, this.best);
  final String subject;
  final String name;
  final int taken;
  final int entered;
  final int absent;
  final double? mean;
  final double? passRate;
  final int? best;
}

List<SubjectLine> subjectLines(Dataset ds, Cohort c, Set<String> subjects) {
  final out = <SubjectLine>[];
  for (final id in subjects) {
    final st = c.subjects[id];
    if (st == null) continue;
    out.add(SubjectLine(
      id,
      ds.subject(id)?.name ?? '',
      st.taken,
      st.entered,
      st.absent,
      st.stat.n == 0 ? null : st.stat.mean,
      st.scores.isEmpty ? null : Stat.share(st.scores, passLine),
      st.scores.isEmpty ? null : st.scores.reduce((a, b) => a > b ? a : b),
    ));
  }
  out.sort((a, b) => a.name.compareTo(b.name));
  return out;
}

/// How many marks are entered and how many there should be (for the empty page: what is missing).
({int entered, int expected}) progressOf(Dataset ds, GradeResult g, {String? cls}) {
  var entered = 0, expected = 0;
  for (final s in g.students) {
    if (cls != null && s.cls != cls) continue;
    final got = s.lines.values.fold(0, (a, l) => a + l.marksIn);
    entered += got;
    expected += got + s.misses.length;
  }
  return (entered: entered, expected: expected);
}

/// The best student of a merit list: the highest total (the highest mean when totals are out of different maximums); the first by name when tied.
MeritRow? bestOf(MeritList l) {
  MeritRow? best;
  int? key(MeritRow r) => l.comparable ? r.total : r.mean;
  for (final r in l.rows) {
    final k = key(r);
    if (k == null) continue;
    if (best == null || k > key(best)!) best = r;
  }
  return best;
}

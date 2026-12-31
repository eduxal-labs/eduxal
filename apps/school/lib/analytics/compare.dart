// Any two or more exams, classes, terms or years side by side: the same students only, or all. Students are matched by who they are;
// a term's mark is worked out as the school's term report does (each subject's mean over the exams of the term, then the mean of the subjects).

import 'engine.dart';
import 'model.dart';
import 'series.dart';

enum CompareBy { exams, classes, terms, years }

class CompareRow {
  CompareRow(this.id, this.label, this.stat, this.bands, this.scale, this.means);
  final String id;
  final String label;
  final Stat stat;
  final Map<String, int> bands;
  final Scale scale;

  /// student -> mean (hundredths) in this row.
  final Map<String, int> means;
  int get n => stat.n;
}

class Comparison {
  Comparison(this.rows, {this.sameOnly = false, this.same = 0, this.note});
  final List<CompareRow> rows;
  final bool sameOnly;

  /// Students in every row, when [sameOnly].
  final int same;
  final String? note;
}

Stat _stat(Map<String, int> means) => Stat.of(means.values);

CompareRow _row(String id, String label, Map<String, int> means, Scale scale) {
  final bands = <String, int>{};
  for (final m in means.values) {
    final b = scale.find(m);
    if (b != null) bands[b.id] = (bands[b.id] ?? 0) + 1;
  }
  return CompareRow(id, label, _stat(means), bands, scale, means);
}

Map<String, int> _meansOf(GradeResult g, {String? cls, bool Function(String cls)? sees}) => {
  for (final s in g.students)
    if (s.mean != null && (cls == null || s.cls == cls) && (sees == null || sees(s.cls))) s.student.id: s.mean!,
};

Comparison _restrict(List<CompareRow> rows, bool sameOnly) {
  if (!sameOnly || rows.length < 2) return Comparison(rows);
  var common = rows.first.means.keys.toSet();
  for (final r in rows.skip(1)) {
    common = common.intersection(r.means.keys.toSet());
  }
  final out = [
    for (final r in rows) _row(r.id, r.label, {for (final id in common) id: r.means[id]!}, r.scale),
  ];
  return Comparison(out, sameOnly: true, same: common.length, note: common.isEmpty ? 'No student has marks in all of these.' : null);
}

/// Exams of one grade (and a class of it) side by side.
Comparison compareExams(Lens lens, String grade, List<String> exams, {String? cls, bool sameOnly = false, bool Function(String cls)? sees}) {
  final rows = <CompareRow>[];
  for (final id in exams) {
    final g = lens.grade(id, grade);
    final e = lens.ds.exam(id);
    if (g == null || e == null) continue;
    rows.add(_row(id, e.name, _meansOf(g, cls: cls, sees: sees), g.scale));
  }
  rows.sort((a, b) => lens.ds.exam(a.id)!.starts.compareTo(lens.ds.exam(b.id)!.starts));
  return _restrict(rows, sameOnly);
}

/// Classes of one grade in one exam side by side.
Comparison compareClasses(Lens lens, String exam, String grade, List<String> classes) {
  final g = lens.grade(exam, grade);
  if (g == null) return Comparison(const []);
  return Comparison([for (final c in classes) _row(c, lens.ds.cls(c)?.name ?? '', _meansOf(g, cls: c), g.scale)]);
}

/// A student's mark for a term, as the school's term report works it out.
Map<String, int> termMeans(Lens lens, String term, String grade, {String? cls, bool Function(String cls)? sees}) {
  final ds = lens.ds;
  final sums = <String, Map<String, List<int>>>{};
  for (final e in ds.examsInOrder) {
    // the school's term report is the average of the written exams of the term, never of what is made out of them
    if (e.term != term || !e.written) continue;
    final g = lens.grade(e.id, grade);
    if (g == null) continue;
    for (final s in g.students) {
      if ((cls != null && s.cls != cls) || (sees != null && !sees(s.cls))) continue;
      for (final l in s.lines.entries) {
        ((sums[s.student.id] ??= {})[l.key] ??= []).add(l.value.score);
      }
    }
  }
  final out = <String, int>{};
  for (final st in sums.entries) {
    var total = 0.0;
    for (final sub in st.value.values) {
      total += sub.reduce((a, b) => a + b) / sub.length;
    }
    out[st.key] = roundUp(total / st.value.length);
  }
  return out;
}

/// Terms of one grade side by side.
Comparison compareTerms(Lens lens, String grade, List<String> terms, {String? cls, bool sameOnly = false, bool Function(String cls)? sees}) {
  final ds = lens.ds;
  final rows = [
    for (final t in terms)
      if (ds.term(t) != null) _row(t, ds.term(t)!.name, termMeans(lens, t, grade, cls: cls, sees: sees), ds.scaleOf(grade)),
  ]..sort((a, b) => ds.term(a.id)!.starts.compareTo(ds.term(b.id)!.starts));
  return _restrict(rows, sameOnly);
}

/// The same exam over years: each given exam, with the grade of that name in its year.
Comparison compareYears(Lens lens, String gradeName, List<String> exams, {String? cls, bool Function(String cls)? sees}) {
  final ds = lens.ds;
  final rows = <CompareRow>[];
  for (final id in exams) {
    final e = ds.exam(id);
    final t = e == null ? null : ds.term(e.term);
    if (e == null || t == null) continue;
    for (final g in ds.grades) {
      if (g.name.toLowerCase() != gradeName.toLowerCase()) continue;
      final r = lens.grade(id, g.id);
      if (r == null || r.entered == 0) continue;
      rows.add(_row(id, '${e.name}, ${t.year}', _meansOf(r, cls: cls, sees: sees), r.scale));
    }
  }
  rows.sort((a, b) => ds.exam(a.id)!.starts.compareTo(ds.exam(b.id)!.starts));
  return Comparison(rows, note: 'Different students each year, so this shows the cohorts, not progress.');
}

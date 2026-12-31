// One student over all their exams. Staff see it worked out from the marks; a family sees only what was published on report cards,
// built from the lines of those cards, so what they see is what the card says.

import 'dataset.dart';
import 'series.dart';

/// One exam in a student's story.
class HistoryPoint {
  HistoryPoint({
    required this.exam,
    required this.grade,
    required this.mean,
    required this.bandLabel,
    required this.subjects,
    required this.names,
    this.rank,
    this.cohort,
    this.points = 0,
    this.classMean,
    this.classSubjects = const {},
    this.missing = 0,
    this.absent = 0,
    this.subjectBands = const {},
  });
  final AExam exam;
  final AGrade grade;
  final int? mean;
  final String? bandLabel;
  final int? rank;
  final int? cohort;
  final int points;

  /// subject key (the name) -> score
  final Map<String, int> subjects;
  final Map<String, String> names;
  final Map<String, String> subjectBands;

  /// The class's mean and its mean by subject, for staff only.
  final int? classMean;
  final Map<String, int> classSubjects;
  final int missing;
  final int absent;
}

/// Staff: from the marks.
List<HistoryPoint> staffHistory(Lens lens, String student) {
  final ds = lens.ds;
  final out = <HistoryPoint>[];
  for (final p in lens.history(student)) {
    final g = lens.grade(p.exam.id, p.grade.id)!;
    final c = g.classes[p.entry.cls];
    final subs = <String, int>{}, names = <String, String>{}, bands = <String, String>{};
    for (final e in p.entry.lines.entries) {
      final name = ds.subject(e.key)?.name ?? '';
      final k = subjectKey(name);
      subs[k] = e.value.score;
      names[k] = name;
      if (e.value.band != null) bands[k] = e.value.band!.label;
    }
    final cs = <String, int>{};
    if (c != null) {
      for (final e in c.subjects.entries) {
        if (e.value.stat.n > 0) cs[subjectKey(ds.subject(e.key)?.name ?? '')] = e.value.stat.mean.round();
      }
    }
    out.add(HistoryPoint(
      exam: p.exam,
      grade: p.grade,
      mean: p.entry.mean,
      bandLabel: p.entry.band?.label,
      rank: p.entry.rank,
      cohort: p.entry.rank == null ? null : p.entry.cohort,
      points: p.entry.points,
      subjects: subs,
      names: names,
      subjectBands: bands,
      classMean: c == null || c.stat.n == 0 ? null : c.stat.mean.round(),
      classSubjects: cs,
      missing: p.entry.missing,
      absent: p.entry.absent,
    ));
  }
  return out;
}

/// A family: the published report cards only. A consolidated exam or a year average is left out when the card of an exam it is made of is there too, and a
/// supplementary exam when the first exam's is, so nothing counts twice; the card itself always shows the result.
List<HistoryPoint> familyHistory(Dataset ds, String student) {
  final all = _cards(ds, student);
  final shown = {for (final p in all) p.exam.id};
  bool twice(AExam e) {
    if (e.written) return false;
    final seen = <String>{e.id}, todo = [...e.sources];
    while (todo.isNotEmpty) {
      final id = todo.removeLast();
      if (!seen.add(id)) continue;
      if (shown.contains(id)) return true;
      todo.addAll(ds.exam(id)?.sources ?? const []);
    }
    // what it is made of is not known on a family's device: beside other cards of the same term (or year) it would count them again
    if (e.sources.isNotEmpty && e.type != 4) return false;
    final t = ds.term(e.term);
    return all.any((p) {
      final x = ds.term(p.exam.term);
      return p.exam.id != e.id && p.exam.type != e.type && t != null && x != null && x.year == t.year && (e.type == 4 || x.id == t.id);
    });
  }

  return [for (final p in all) if (!twice(p.exam)) p];
}

/// The exams of [all] up to [exam]: those before it and itself. An exam that is not on the line (a consolidated exam beside its parts, a supplementary exam) ends the
/// line at the last exam it is made of, or at its own date.
List<HistoryPoint> historyUpTo(List<HistoryPoint> all, AExam? exam) {
  if (exam == null || all.isEmpty) return all;
  final i = all.indexWhere((p) => p.exam.id == exam.id);
  if (i >= 0) return all.sublist(0, i + 1);
  var last = -1;
  for (var k = 0; k < all.length; k++) {
    if (exam.sources.contains(all[k].exam.id)) last = k;
  }
  if (last < 0) last = all.lastIndexWhere((p) => p.exam.starts <= exam.starts);
  return last < 0 ? all : all.sublist(0, last + 1);
}

List<HistoryPoint> _cards(Dataset ds, String student) {
  final out = <HistoryPoint>[];
  for (final r in ds.reportsOfStudent(student)) {
    if (!r.published || r.exam == null) continue;
    final e = ds.exam(r.exam!);
    final c = ds.cls(r.stream);
    final g = c == null ? null : ds.grade(c.grade);
    if (e == null || g == null) continue;
    final scale = ds.scaleOf(g.id);
    final subs = <String, int>{}, names = <String, String>{}, bands = <String, String>{};
    var points = 0;
    for (final l in r.lines.entries) {
      final sc = l.value.$1;
      if (sc == null) continue;
      final name = ds.subject(l.key)?.name ?? '';
      final k = subjectKey(name);
      subs[k] = sc;
      names[k] = name;
      final b = scale.byId(l.value.$2);
      if (b != null) {
        bands[k] = b.label;
        points += b.points;
      }
    }
    out.add(HistoryPoint(
      exam: e,
      grade: g,
      mean: r.mean,
      bandLabel: scale.byId(r.band)?.label,
      rank: scale.ranks ? r.rank : null,
      cohort: scale.ranks ? r.cohort : null,
      points: points,
      subjects: subs,
      names: names,
      subjectBands: bands,
    ));
  }
  out.sort((a, b) => a.exam.starts.compareTo(b.exam.starts));
  return out;
}

/// A subject of the student's, now and against what it was.
class SubjectLook {
  const SubjectLook(this.key, this.name, this.score, this.band, this.vsClass, this.change, this.series);
  final String key;
  final String name;
  final int score;
  final String? band;

  /// Against the class's mean in the subject (staff only).
  final int? vsClass;

  /// Against the exam before.
  final int? change;

  /// The subject's scores over all exams, oldest first (null where it was not there).
  final List<int?> series;
}

class Profile {
  Profile(this.points, this.latest, this.subjects, this.change);
  final List<HistoryPoint> points;
  final HistoryPoint? latest;

  /// Best first.
  final List<SubjectLook> subjects;

  /// The mean's change since the exam before.
  final int? change;
  SubjectLook? get strongest => subjects.isEmpty ? null : subjects.first;
  SubjectLook? get weakest => subjects.length < 2 ? null : subjects.last;
}

/// The student's story as of [upTo] (their latest exam when null).
Profile profileOf(List<HistoryPoint> all, {String? upTo}) {
  var points = all;
  if (upTo != null) {
    final i = all.indexWhere((p) => p.exam.id == upTo);
    if (i >= 0) points = all.sublist(0, i + 1);
  }
  if (points.isEmpty) return Profile(points, null, const [], null);
  final last = points.last;
  final prev = points.length > 1 ? points[points.length - 2] : null;
  final looks = <SubjectLook>[];
  for (final e in last.subjects.entries) {
    final cm = last.classSubjects[e.key];
    looks.add(SubjectLook(
      e.key,
      last.names[e.key] ?? e.key,
      e.value,
      last.subjectBands[e.key],
      cm == null ? null : e.value - cm,
      prev?.subjects[e.key] == null ? null : e.value - prev!.subjects[e.key]!,
      [for (final p in points) p.subjects[e.key]],
    ));
  }
  looks.sort((a, b) => b.score.compareTo(a.score));
  final change = prev?.mean != null && last.mean != null ? last.mean! - prev!.mean! : null;
  return Profile(points, last, looks, change);
}

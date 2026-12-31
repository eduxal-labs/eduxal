// Exams side by side: the exam before, the same exam last year, one student over all their exams, and what the same students did.
// A [Lens] keeps what it has worked out, so a screen that asks again gets the answer at once.

import 'dataset.dart';
import 'engine.dart';

/// The key to match a subject across grades and years: its name.
String subjectKey(String name) => name.trim().toLowerCase();

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\b(19|20)\d\d\b'), '').replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// One exam of one student, for the line over time.
class ExamPoint {
  ExamPoint(this.exam, this.grade, this.entry);
  final AExam exam;
  final AGrade grade;
  final StudentExam entry;
  int? get mean => entry.mean;
}

class Lens {
  Lens(this.ds);
  final Dataset ds;
  final _grades = <String, GradeResult?>{};

  /// The exam as worked out for one grade, or null when the grade is not in it.
  GradeResult? grade(String exam, String grade) => _grades.putIfAbsent('$exam|$grade', () => computeExam(ds, exam, onlyGrade: grade).grades[grade]);

  /// Exams of this grade that stand on their own (no consolidated exam beside its parts, no supplementary exam), oldest first.
  List<AExam> examsOfGrade(String grade) => [for (final e in ds.examsInOrder) if (ds.gradesIn(e.id).contains(grade)) e];

  /// Exams of this grade a person may put side by side: every type but a supplementary exam, which only some students sat.
  List<AExam> comparable(String grade) => [for (final e in ds.allExams) if (!e.second && ds.gradesIn(e.id).contains(grade)) e];

  /// Exams of any grade of this curriculum-position (the same grade name across years), oldest first.
  List<AExam> examsOfGradeName(String name) {
    final ids = {for (final g in ds.grades) if (_norm(g.name) == _norm(name)) g.id};
    return [for (final e in ds.allExams) if (!e.second && ds.gradesIn(e.id).any(ids.contains)) e];
  }

  /// The exam before this one for the grade that has marks, or null. It is one of the same type: a consolidated exam is set against the consolidated exam
  /// before it, never against its own parts, and a supplementary exam against nothing.
  AExam? before(String exam, String grade) {
    final me = ds.exam(exam);
    if (me == null || me.second) return null;
    // the nearest earlier exam that has marks: look back from the newest, and stop at the first
    final older = [for (final e in me.written ? examsOfGrade(grade) : comparable(grade)) if (e.id != exam && e.type == me.type && e.starts < me.starts) e]..sort((a, b) => b.starts.compareTo(a.starts));
    for (final e in older) {
      final g = this.grade(e.id, grade);
      if (g != null && g.entered > 0) return e;
    }
    return null;
  }

  /// The same exam a year before: same term number, same name (without the year), for the grade of that name.
  ({AExam exam, GradeResult grade})? lastYear(String exam, String gradeId) {
    final me = ds.exam(exam);
    final t = me == null ? null : ds.term(me.term);
    final g = ds.grade(gradeId);
    if (me == null || t == null || g == null || me.second) return null;
    final ids = {for (final x in ds.grades) if (_norm(x.name) == _norm(g.name)) x.id};
    ({AExam exam, GradeResult grade})? found;
    final same = [for (final e in ds.allExams) if (e.type == me.type) e];
    for (final e in same) {
      final et = ds.term(e.term);
      if (et == null || et.year != t.year - 1 || et.number != t.number) continue;
      final byName = _norm(e.name) == _norm(me.name);
      for (final id in ids) {
        final r = grade(e.id, id);
        if (r == null || r.entered == 0) continue;
        if (byName) return (exam: e, grade: r);
        found ??= (exam: e, grade: r);
      }
    }
    // no exam of the same name: the only one of that term, when there is just one
    final sameTerm = [for (final e in same) if (ds.term(e.term)?.year == t.year - 1 && ds.term(e.term)?.number == t.number) e];
    return sameTerm.length == 1 ? found : null;
  }

  /// Every exam this student has marks in that stands on its own, oldest first (across grades and years).
  List<ExamPoint> history(String student) {
    final out = <ExamPoint>[];
    final grades = <String>{for (final p in ds.placements) if (p.student == student) ?ds.cls(p.stream)?.grade};
    for (final e in ds.examsInOrder) {
      for (final gid in grades) {
        if (!ds.gradesIn(e.id).contains(gid)) continue;
        final g = grade(e.id, gid);
        final s = g?.byStudent[student];
        if (g != null && s != null && s.hasMarks) out.add(ExamPoint(e, g.grade, s));
      }
    }
    return out;
  }
}

/// How the same students did in two sittings of the exam, for the grade, a class or a subject.
class Moved {
  const Moved(this.n, this.mean, this.up, this.down);

  /// Students in both exams.
  final int n;

  /// Mean change in hundredths of a percent.
  final double mean;
  final int up;
  final int down;
  static const none = Moved(0, 0, 0, 0);
}

/// The change of each student's mean between two exams (those in both).
Map<String, int> studentChange(GradeResult now, GradeResult? before, {String? cls}) {
  final out = <String, int>{};
  if (before == null) return out;
  for (final s in now.students) {
    if (cls != null && s.cls != cls) continue;
    final b = before.byStudent[s.student.id];
    if (s.mean != null && b?.mean != null) out[s.student.id] = s.mean! - b!.mean!;
  }
  return out;
}

/// Mean change in a subject for those who have it in both exams (matched by the subject's name).
Moved subjectMoved(Dataset ds, GradeResult now, GradeResult before, String subject, {String? cls}) {
  final name = ds.subject(subject)?.name;
  if (name == null) return Moved.none;
  String? old;
  for (final id in before.subjects.keys) {
    if (subjectKey(ds.subject(id)?.name ?? '') == subjectKey(name)) old = id;
  }
  if (old == null) return Moved.none;
  var n = 0, up = 0, down = 0;
  var sum = 0.0;
  for (final s in now.students) {
    if (cls != null && s.cls != cls) continue;
    final a = s.lines[subject]?.score;
    final b = before.byStudent[s.student.id]?.lines[old]?.score;
    if (a == null || b == null) continue;
    n++;
    sum += a - b;
    if (a > b) up++;
    if (a < b) down++;
  }
  return n == 0 ? Moved.none : Moved(n, sum / n, up, down);
}

/// Mean change of the students' means (those in both exams).
Moved meanMoved(GradeResult now, GradeResult before, {String? cls}) {
  var n = 0, up = 0, down = 0;
  var sum = 0.0;
  for (final e in studentChange(now, before, cls: cls).values) {
    n++;
    sum += e;
    if (e > 0) up++;
    if (e < 0) down++;
  }
  return n == 0 ? Moved.none : Moved(n, sum / n, up, down);
}

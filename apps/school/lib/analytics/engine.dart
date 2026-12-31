// The sums of one exam, worked out the way the school works out report cards (services school/src/derive.ts, recomputeExam):
//  - only marked papers count (status 1 or 2); a paper nobody marked yet, or a student who was absent, is not 0, it is left out and counted;
//  - a subject is the weighted mean of its papers' percents when every paper has a weight, else the marks added up over the marks possible;
//  - a student's mean is the mean of their subjects; positions are within the class, equal means share one and the next is skipped;
//  - a curriculum that does not rank gives no positions.
// A consolidated exam and a year average have no papers: their lines are the marks the school worked out (exam_marks). A supplementary exam is about the
// students on its list only: their second marks, with no positions and no place among classes, since it is not a whole class that sat it.
// On top of that: spreads, grade counts, points, missing marks and who took what.

import 'dataset.dart';
import 'model.dart';

/// One paper's part in a subject line.
class PaperScore {
  const PaperScore(this.paper, this.name, this.got, this.outOf, this.percent, this.weight);
  final String paper;
  final String name;
  final int got;
  final int outOf;
  final int percent;
  final int weight;
}

/// One subject of one student in one exam.
class LineScore {
  LineScore(this.subject, this.score, this.band, this.papers, {required this.expected});
  final String subject;

  /// Hundredths of a percent.
  final int score;
  final Band? band;
  final List<PaperScore> papers;

  /// Papers the student should have had in this subject (some may be missing).
  final int expected;
  int get points => band?.points ?? 0;
  int get got => papers.fold(0, (a, p) => a + p.got);
  int get outOf => papers.fold(0, (a, p) => a + p.outOf);
  bool get partial => papers.length < expected;

  /// How many marks the line stands on (one for a mark worked out from other exams).
  int get marksIn => papers.isEmpty ? 1 : papers.length;
}

/// A paper a student should have a mark for and has not.
class Miss {
  const Miss(this.paper, this.subject, this.absent);
  final String paper;
  final String subject;

  /// Said to be absent (not counted, not a missing mark); otherwise the mark is missing.
  final bool absent;
}

/// One student's whole exam.
class StudentExam {
  StudentExam(this.student, this.grade, this.cls);
  final AStudent student;
  final String grade;
  final String cls;
  final Map<String, LineScore> lines = {};
  final List<Miss> misses = [];

  /// Subjects with papers that the student takes.
  int expectedLines = 0;
  int? mean;
  Band? band;
  int points = 0;

  /// Sum of the subject scores (hundredths).
  int total = 0;

  /// Position in the class and in the grade; null when the curriculum does not rank or there is no mean.
  int? rank;
  int? gradeRank;

  /// The ranks of those who have a mean (class, grade).
  int cohort = 0;
  int gradeCohort = 0;
  int get missing => misses.where((m) => !m.absent).length;
  int get absent => misses.where((m) => m.absent).length;
  bool get hasMarks => lines.isNotEmpty;
}

/// A subject over a set of students.
class SubjectStat {
  SubjectStat(this.subject, this.stat, this.scores, this.bands, {this.taken = 0, this.absent = 0, this.missing = 0});
  final String subject;
  final Stat stat;

  /// Each student's line score, for the charts and the proof.
  final List<int> scores;

  /// Band id -> number of students.
  final Map<String, int> bands;

  /// Students who take the subject, of whom [absent] were absent and [missing] have no mark yet.
  final int taken;
  final int absent;
  final int missing;
  int get entered => stat.n;
}

class ClassResult {
  ClassResult(this.cls, this.students);
  final AClass cls;

  /// Best first (those without a mean last).
  final List<StudentExam> students;
  Stat stat = Stat.empty;
  final Map<String, SubjectStat> subjects = {};
  final Map<String, int> bands = {};
  int? place;
  int absentStudents = 0;
  int missing = 0;
  Stat girls = Stat.empty;
  Stat boys = Stat.empty;
  int get entered => students.where((s) => s.hasMarks).length;
}

class SubjectResult {
  SubjectResult(this.subject, this.grade);
  final ASubject subject;
  late SubjectStat grade;
  final Map<String, SubjectStat> byClass = {};

  /// Each paper (Paper 1, Paper 2 ...): its percents over the grade.
  final Map<String, Stat> byPaper = {};
  final Map<String, String> paperNames = {};
  final Map<String, int> paperMarks = {};

  /// The marks possible when every paper is the same, else null; the mean in marks of the grade then.
  int? outOf;
  double? meanMarks;
}

class GradeResult {
  GradeResult(this.grade, this.scale, {this.exam});
  final AExam? exam;
  final AGrade grade;

  /// A consolidated exam or a year average: worked out, not sat.
  bool get blend => exam?.blend ?? false;

  /// A supplementary exam: only the students on its list.
  bool get second => exam?.second ?? false;
  final Scale scale;
  final List<StudentExam> students = [];
  final Map<String, ClassResult> classes = {};
  final Map<String, SubjectResult> subjects = {};
  Stat stat = Stat.empty;
  Stat girls = Stat.empty;
  Stat boys = Stat.empty;
  final Map<String, int> bands = {};

  /// Students placed in the grade now who take at least one subject with a paper.
  int expected = 0;
  int entered = 0;

  /// Students with no mark at all who were said to be absent; and students with no mark and no absence.
  int absentAll = 0;
  int noMarks = 0;

  /// Papers (one student, one paper) said to be absent, and papers with no mark.
  int absentPapers = 0;
  int missingMarks = 0;
  int totalPapers = 0;
  double get missingShare => totalPapers == 0 ? 0 : missingMarks / totalPapers;
  Map<String, StudentExam> get byStudent => _by ??= {for (final s in students) s.student.id: s};
  Map<String, StudentExam>? _by;
}

class ExamResult {
  ExamResult(this.exam);
  final AExam exam;
  final Map<String, GradeResult> grades = {};

  /// Grades in the school's order.
  List<GradeResult> get ordered => grades.values.toList()..sort((a, b) => a.grade.position.compareTo(b.grade.position));

  StudentExam? student(String id) {
    for (final g in grades.values) {
      final s = g.byStudent[id];
      if (s != null) return s;
    }
    return null;
  }
}

/// A subject's score from its papers, exactly as the school does.
({int score, bool weighted}) subjectScore(List<PaperScore> papers) {
  final weighted = papers.every((p) => p.weight > 0);
  if (weighted) {
    var sum = 0, w = 0;
    for (final p in papers) {
      sum += p.percent * p.weight;
      w += p.weight;
    }
    return (score: roundUp(sum / w), weighted: true);
  }
  var got = 0, out = 0;
  for (final p in papers) {
    got += p.got;
    out += p.outOf;
  }
  return (score: paperPercent(got, out), weighted: false);
}

/// Works out one exam. Cheap enough to run for every exam of a large school; callers keep the result.
ExamResult computeExam(Dataset ds, String examId, {String? onlyGrade}) {
  final exam = ds.exam(examId);
  if (exam == null) throw ArgumentError('no such exam');
  final out = ExamResult(exam);
  final byGrade = <String, List<APaper>>{};
  if (exam.blend) {
    for (final id in ds.gradesIn(examId)) {
      byGrade[id] = const [];
    }
  }
  for (final p in exam.blend ? const <APaper>[] : ds.papersOf(examId)) {
    if (ds.subject(p.subject)?.exams == false) continue;
    (byGrade[p.grade] ??= []).add(p);
  }
  for (final entry in byGrade.entries) {
    if (onlyGrade != null && entry.key != onlyGrade) continue;
    final grade = ds.grade(entry.key);
    if (grade == null) continue;
    out.grades[grade.id] = _grade(ds, exam, grade, entry.value);
  }
  return out;
}

GradeResult _grade(Dataset ds, AExam exam, AGrade grade, List<APaper> papers) {
  final own = ds.scaleOf(grade.id);
  final scale = exam.second ? Scale(own.bands, ranks: false) : own;
  final g = GradeResult(grade, scale, exam: exam);
  // a supplementary exam: who is to sit what
  final listed = exam.second ? (ds.takers[exam.id] ?? const <String>{}) : null;
  final onList = listed == null ? null : {for (final k in listed) k.split('|').first};
  // a consolidated exam or a year average: the marks worked out, by student and subject
  final given = <String, Map<String, int>>{};
  final bySubject = <String, List<APaper>>{};
  for (final p in papers) {
    (bySubject[p.subject] ??= []).add(p);
  }
  if (exam.blend) {
    for (final id in ds.subjectsIn(exam.id)) {
      if (ds.subject(id)?.grade == grade.id) bySubject[id] = const [];
    }
    for (final m in ds.marksOf(exam.id)) {
      if (m.mark != null && bySubject.containsKey(m.subject)) (given[m.student] ??= {})[m.subject] = m.mark!;
    }
  }
  // the papers' counted sittings by student
  final sat = <String, Map<String, ASitting>>{};
  final other = <String>{};
  for (final p in papers) {
    for (final s in ds.sittingsOf(p.id)) {
      if (s.counts) (sat[s.student] ??= {})[p.id] = s;
      other.add(s.student);
    }
  }
  // who is in the list: those placed here now, and anyone who has a mark of this exam in this grade
  final members = <String, String>{};
  for (final c in ds.classes) {
    if (c.grade != grade.id || c.group) continue;
    for (final id in ds.currentMembers(c.id)) {
      if (ds.classOf(id, grade.id) == c.id) members[id] = c.id;
    }
  }
  final ids = <String>{...members.keys, ...sat.keys, ...given.keys};
  final students = <StudentExam>[];
  for (final id in ids) {
    final st = ds.student(id);
    final cls = ds.classOf(id, grade.id);
    if (st == null || cls == null || (onList != null && !onList.contains(id))) continue;
    final se = StudentExam(st, grade.id, cls);
    final now = members.containsKey(id);
    for (final sub in bySubject.entries) {
      final ps = sub.value;
      final mine = sat[id];
      final has = mine != null && ps.any((p) => mine.containsKey(p.id));
      final takes = listed == null ? ds.takes(id, sub.key) : listed.contains('$id|${sub.key}');
      if (exam.blend) {
        final m = given[id]?[sub.key];
        if (m == null && !(now && takes)) continue;
        se.expectedLines++;
        if (m == null) {
          se.misses.add(Miss('', sub.key, false));
        } else {
          se.lines[sub.key] = LineScore(sub.key, m, scale.find(m, sub.key), const [], expected: 0);
        }
        continue;
      }
      if (listed != null && !takes) continue;
      if (!has && !(now && takes)) {
        // they neither take it nor sat it: nothing is expected; a paper they hold an absence or an unmarked row for is still said
        for (final p in ps) {
          if (ds.absent(id, p.id)) se.misses.add(Miss(p.id, sub.key, true));
        }
        continue;
      }
      se.expectedLines++;
      final got = <PaperScore>[];
      for (final p in ps) {
        final s = mine?[p.id];
        if (s != null) {
          got.add(PaperScore(p.id, p.formatName ?? 'Paper', s.score, p.marks, paperPercent(s.score, p.marks), p.weight));
        } else {
          se.misses.add(Miss(p.id, sub.key, ds.absent(id, p.id)));
        }
      }
      if (got.isEmpty) continue;
      final r = subjectScore(got);
      final line = LineScore(sub.key, r.score, scale.find(r.score, sub.key), got, expected: ps.length);
      se.lines[sub.key] = line;
    }
    if (se.lines.isNotEmpty) {
      var sum = 0;
      for (final l in se.lines.values) {
        sum += l.score;
        se.points += l.points;
      }
      se.total = sum;
      se.mean = roundUp(sum / se.lines.length);
      se.band = scale.find(se.mean!);
    }
    if (se.hasMarks || se.misses.isNotEmpty || (now && se.expectedLines > 0)) students.add(se);
  }
  _rank(g, students);
  _summarise(ds, g, students, bySubject);
  return g;
}

void _rank(GradeResult g, List<StudentExam> students) {
  g.students.addAll(students);
  // position in each class, then in the grade
  final byClass = <String, List<StudentExam>>{};
  for (final s in students) {
    (byClass[s.cls] ??= []).add(s);
  }
  for (final list in byClass.values) {
    final ranked = [for (final s in list) if (s.mean != null) s]..sort(_better);
    final pos = positionsOf([for (final s in ranked) s.mean!]);
    for (var i = 0; i < ranked.length; i++) {
      ranked[i].cohort = ranked.length;
      ranked[i].rank = g.scale.ranks ? pos[i] : null;
    }
  }
  final all = [for (final s in students) if (s.mean != null) s]..sort(_better);
  final pos = positionsOf([for (final s in all) s.mean!]);
  for (var i = 0; i < all.length; i++) {
    all[i].gradeCohort = all.length;
    all[i].gradeRank = g.scale.ranks ? pos[i] : null;
  }
}

int _better(StudentExam a, StudentExam b) {
  final c = b.mean!.compareTo(a.mean!);
  return c != 0 ? c : a.student.name.compareTo(b.student.name);
}

SubjectStat _subjectStat(String subject, Iterable<StudentExam> students, List<APaper> papers) {
  final scores = <int>[];
  final bands = <String, int>{};
  var taken = 0, absent = 0, missing = 0;
  for (final s in students) {
    final l = s.lines[subject];
    if (l != null) {
      scores.add(l.score);
      final b = l.band;
      if (b != null) bands[b.id] = (bands[b.id] ?? 0) + 1;
      taken++;
      if (l.partial && s.misses.any((m) => m.subject == subject && !m.absent)) missing++;
    } else {
      final miss = s.misses.where((m) => m.subject == subject).toList();
      if (miss.isEmpty) continue;
      taken++;
      if (miss.every((m) => m.absent)) {
        absent++;
      } else {
        missing++;
      }
    }
  }
  return SubjectStat(subject, Stat.of(scores), scores, bands, taken: taken, absent: absent, missing: missing);
}

void _summarise(Dataset ds, GradeResult g, List<StudentExam> students, Map<String, List<APaper>> bySubject) {
  g.stat = Stat.of([for (final s in students) if (s.mean != null) s.mean!]);
  g.girls = Stat.of([for (final s in students) if (s.mean != null && s.student.gender == 1) s.mean!]);
  g.boys = Stat.of([for (final s in students) if (s.mean != null && s.student.gender == 0) s.mean!]);
  for (final s in students) {
    final b = s.band;
    if (b != null) g.bands[b.id] = (g.bands[b.id] ?? 0) + 1;
    g.expected += s.expectedLines > 0 || s.hasMarks ? 1 : 0;
    if (s.hasMarks) {
      g.entered++;
    } else if (s.absent > 0 && s.missing == 0) {
      g.absentAll++;
    } else {
      g.noMarks++;
    }
    g.absentPapers += s.absent;
    g.missingMarks += s.missing;
    g.totalPapers += s.lines.values.fold(0, (a, l) => a + l.marksIn) + s.misses.length;
  }
  // classes
  final byClass = <String, List<StudentExam>>{};
  for (final s in students) {
    (byClass[s.cls] ??= []).add(s);
  }
  for (final e in byClass.entries) {
    final c = ds.cls(e.key);
    if (c == null) continue;
    final list = [...e.value]..sort((a, b) {
      if (a.mean == null || b.mean == null) return a.mean == null ? (b.mean == null ? a.student.name.compareTo(b.student.name) : 1) : -1;
      return _better(a, b);
    });
    final cr = ClassResult(c, list);
    cr.stat = Stat.of([for (final s in list) if (s.mean != null) s.mean!]);
    cr.girls = Stat.of([for (final s in list) if (s.mean != null && s.student.gender == 1) s.mean!]);
    cr.boys = Stat.of([for (final s in list) if (s.mean != null && s.student.gender == 0) s.mean!]);
    for (final s in list) {
      final b = s.band;
      if (b != null) cr.bands[b.id] = (cr.bands[b.id] ?? 0) + 1;
      cr.missing += s.missing;
      if (!s.hasMarks && s.absent > 0 && s.missing == 0) cr.absentStudents++;
    }
    for (final sub in bySubject.keys) {
      cr.subjects[sub] = _subjectStat(sub, list, bySubject[sub]!);
    }
    g.classes[c.id] = cr;
  }
  // the place of each class among the classes of its grade (by the mean of its students' means)
  final placed = [for (final c in g.classes.values) if (c.stat.n > 0) c]..sort((a, b) => b.stat.mean.compareTo(a.stat.mean));
  final pos = positionsOf([for (final c in placed) c.stat.mean.round()]);
  for (var i = 0; i < placed.length; i++) {
    placed[i].place = g.second ? null : pos[i];
  }
  // subjects over the grade
  for (final entry in bySubject.entries) {
    final sub = ds.subject(entry.key);
    if (sub == null) continue;
    final sr = SubjectResult(sub, _subjectStat(entry.key, students, entry.value));
    for (final c in g.classes.values) {
      final st = c.subjects[entry.key];
      if (st != null && st.taken > 0) sr.byClass[c.cls.id] = st;
    }
    final marks = {for (final p in entry.value) p.marks};
    for (final p in entry.value) {
      final xs = <int>[
        for (final s in ds.sittingsOf(p.id))
          if (s.counts && g.byStudent.containsKey(s.student)) paperPercent(s.score, p.marks),
      ];
      sr.byPaper[p.id] = Stat.of(xs);
      sr.paperNames[p.id] = p.formatName ?? 'Paper';
      sr.paperMarks[p.id] = p.marks;
    }
    if (entry.value.length == 1 && marks.length == 1) {
      sr.outOf = marks.first;
      var sum = 0, n = 0;
      for (final s in students) {
        final l = s.lines[entry.key];
        if (l != null) {
          sum += l.got;
          n++;
        }
      }
      sr.meanMarks = n == 0 ? null : sum / n;
    }
    g.subjects[entry.key] = sr;
  }
}

/// What a second chance changed, over the students and subjects on the list of a supplementary exam (of a grade, or one class of it).
class SecondChance {
  const SecondChance(this.rows);
  final List<({String student, String cls, String subject, int? first, int? second, int? counts, bool absent})> rows;
  int get sat => rows.where((r) => r.second != null).length;
  int get absent => rows.where((r) => r.second == null && r.absent).length;
  int get waiting => rows.length - sat - absent;

  /// Marks that counted for more than the first, and those that count for less (a school may let the second mark replace the first).
  int get raised => rows.where((r) => r.counts != null && (r.first == null || r.counts! > r.first!)).length;
  int get lowered => rows.where((r) => r.counts != null && r.first != null && r.counts! < r.first!).length;

  /// The means of those who have both marks, so that the same students are compared.
  List<({String student, String cls, String subject, int? first, int? second, int? counts, bool absent})> get both => [for (final r in rows) if (r.first != null && r.second != null) r];
  double? get firstMean => both.isEmpty ? null : both.fold<int>(0, (a, r) => a + r.first!) / both.length;
  double? get secondMean => both.isEmpty ? null : both.fold<int>(0, (a, r) => a + r.second!) / both.length;
}

/// The first and the second mark of everyone on the list, from the lines of [g] and the school's worked out marks.
SecondChance secondChance(Dataset ds, GradeResult g, {String? cls, bool Function(String cls, String subject)? sees}) {
  final exam = g.exam;
  if (exam == null || !exam.second) return const SecondChance([]);
  final marks = {for (final m in ds.marksOf(exam.id)) '${m.student}|${m.subject}': m};
  final listed = ds.takers[exam.id] ?? const <String>{};
  return SecondChance([
    for (final s in g.students)
      if (cls == null || s.cls == cls)
        for (final sub in g.subjects.keys)
          if (listed.contains('${s.student.id}|$sub') && (sees == null || sees(s.cls, sub)))
            (
              student: s.student.id,
              cls: s.cls,
              subject: sub,
              first: marks['${s.student.id}|$sub']?.first,
              second: s.lines[sub]?.score,
              counts: marks['${s.student.id}|$sub']?.mark,
              absent: s.misses.where((m) => m.subject == sub).isNotEmpty && s.misses.where((m) => m.subject == sub).every((m) => m.absent),
            ),
  ]);
}

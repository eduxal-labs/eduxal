// What the exam page shows, read in one go from the rows on this device: the exam, its grades with the classes that take part, how far the results are and the mean when
// there is one, and for a teacher their own subjects with the classes they teach, how many are done, and who last changed what a paper is out of.

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'types_data.dart';

/// One grade that takes part in an exam.
class ExamGradeRow {
  const ExamGradeRow({required this.id, required this.name, required this.classes, required this.papers, required this.done, required this.total, this.mean});
  final String id;
  final String name;
  final List<XmClass> classes;

  /// How many papers it sits (0 for a consolidated exam or a year average, in which nothing is sat).
  final int papers;

  /// Results in, of those expected (0 of 0 when nothing is sat).
  final int done;
  final int total;

  /// The mean of its report cards, in hundredths of a percent.
  final int? mean;
  int get students => classes.fold(0, (n, c) => n + c.students);
  bool get complete => total > 0 && done >= total;
  int? get percentDone => total == 0 ? null : (done * 100 / total).floor();
}

/// What a paper was last changed from and to, and by whom.
class PaperChange {
  const PaperChange(this.paper, this.before, this.after, this.who, this.at, this.mine);
  final String paper;
  final int before;
  final int after;
  final String who;
  final int at;
  final bool mine;
}

/// One class of a subject a teacher has to fill in.
class MyClass {
  const MyClass(this.stream, this.name, this.done, this.total);
  final String stream;
  final String name;
  final int done;
  final int total;
}

/// A subject of a grade that the person teaches in this exam: its papers, the classes they teach it in, and the last change of its most marks.
class MySubject {
  const MySubject({required this.grade, required this.gradeName, required this.subject, required this.subjectName, required this.papers, required this.classes, this.change});
  final String grade;
  final String gradeName;
  final String subject;
  final String subjectName;
  final List<XmPaper> papers;
  final List<MyClass> classes;
  final PaperChange? change;
  int get done => classes.fold(0, (n, c) => n + c.done);
  int get total => classes.fold(0, (n, c) => n + c.total);

  /// "100" or "60 + 40": what the papers are out of.
  String get outOf => papers.map((p) => '${p.marks}').join(' + ');
}

class ExamView {
  const ExamView({required this.e, required this.papers, required this.classes, required this.fill, required this.grades, required this.mine, required this.changes, required this.term, required this.reports, required this.published, required this.marksIn, required this.marksTotal, required this.results});
  final Map<String, Object?>? e;
  final List<XmPaper> papers;
  final List<XmClass> classes;
  final Map<String, Fill> fill;
  final List<ExamGradeRow> grades;
  final List<MySubject> mine;
  final Map<String, PaperChange> changes;
  final String term;

  /// Report cards of the exam, and how many of them are published.
  final int reports;
  final int published;

  /// Results in and expected, all grades together.
  final int marksIn;
  final int marksTotal;

  /// Results saved for its papers (what goes with it when it is deleted).
  final int results;

  int get type => examTypeOf(e);
  bool get blend => isBlendType(type);
  int? get kind => examKind(e);
  int get status => (((e?['status'] as int?) ?? 0)).clamp(0, 4);
  bool get finished => status >= 4;
  int get students => grades.fold(0, (n, g) => n + g.students);
  int? get percentDone => marksTotal == 0 ? null : (marksIn * 100 / marksTotal).floor();

  static ExamView read(Db db, SchoolCtx s, String exam) {
    final id = bytesOf(exam);
    final e = db.first('SELECT * FROM exams WHERE id = ?', [id]);
    if (e == null) return const ExamView(e: null, papers: [], classes: [], fill: {}, grades: [], mine: [], changes: {}, term: '', reports: 0, published: 0, marksIn: 0, marksTotal: 0, results: 0);
    final type = examTypeOf(e);
    final blend = isBlendType(type);
    final papers = examPapers(db, exam);
    var gradeIds = <String>[];
    if (blend) {
      if (db.hasTable('exam_marks')) {
        gradeIds = [for (final r in db.select('SELECT DISTINCT sub.grade FROM exam_marks m JOIN subjects sub ON sub.id = m.subject JOIN grades g ON g.id = sub.grade WHERE m.exam = ? AND m.mark IS NOT NULL ORDER BY g.position', [id])) hexOf(r['grade'])];
      }
    } else {
      for (final p in papers) {
        if (!gradeIds.contains(p.grade)) gradeIds.add(p.grade);
      }
    }
    final classes = [for (final c in classesWithStudents(db)) if (gradeIds.contains(c.grade)) c];
    final fill = blend ? const <String, Fill>{} : fillOf(db, exam, papers, classes);
    final means = <String, int>{};
    for (final r in db.select('SELECT st.grade AS grade, avg(r.mean) AS m FROM reports r JOIN streams st ON st.id = r.stream WHERE r.exam = ? AND r.mean IS NOT NULL GROUP BY st.grade', [id])) {
      means[hexOf(r['grade'])] = ((r['m'] as num?) ?? 0).round();
    }
    final names = {for (final r in db.select('SELECT id, name FROM grades')) hexOf(r['id']): (r['name'] as String?) ?? ''};
    final grades = [
      for (final g in gradeIds)
        () {
          final cs = [for (final c in classes) if (c.grade == g) c];
          var done = 0, total = 0;
          for (final c in cs) {
            for (final p in papers) {
              final f = fill['${c.id}|${p.id}'];
              if (f != null) {
                done += f.done;
                total += f.total;
              }
            }
          }
          return ExamGradeRow(id: g, name: names[g] ?? 'Grade', classes: cs, papers: papers.where((p) => p.grade == g).length, done: done, total: total, mean: means[g]);
        }(),
    ];
    final changes = <String, PaperChange>{};
    if (db.hasTable('paper_log')) {
      final me = hexOf(s.meBytes);
      for (final r in db.select('SELECT l.paper, l.before, l.after, l.staff, l.at, u.name AS who FROM paper_log l LEFT JOIN users u ON u.id = l.staff WHERE l.exam = ? ORDER BY l.at', [id])) {
        changes[hexOf(r['paper'])] = PaperChange(hexOf(r['paper']), (r['before'] as int?) ?? 0, (r['after'] as int?) ?? 0, (r['who'] as String?) ?? 'Someone', (r['at'] as int?) ?? 0, hexOf(r['staff']) == me);
      }
    }
    // the subjects this person teaches in the exam, with the classes
    final teaching = s.access.teaching;
    final mine = <MySubject>[];
    if (!blend && teaching.isNotEmpty) {
      final keys = <String>[];
      final bySubject = <String, List<XmPaper>>{};
      for (final p in papers) {
        final k = '${p.grade}|${p.subject}';
        if (!bySubject.containsKey(k)) keys.add(k);
        (bySubject[k] ??= []).add(p);
      }
      for (final k in keys) {
        final ps = bySubject[k]!;
        final first = ps.first;
        final cs = <MyClass>[];
        for (final c in classes) {
          if (c.grade != first.grade || !teaching.any((t) => t.stream == c.id && t.subject == first.subject)) continue;
          var done = 0, total = 0;
          for (final p in ps) {
            final f = fill['${c.id}|${p.id}'];
            if (f != null) {
              done += f.done;
              total += f.total;
            }
          }
          cs.add(MyClass(c.id, c.name, done, total));
        }
        if (cs.isEmpty) continue;
        PaperChange? last;
        for (final p in ps) {
          final c = changes[p.id];
          if (c != null && (last == null || c.at > last.at)) last = c;
        }
        mine.add(MySubject(grade: first.grade, gradeName: first.gradeName, subject: first.subject, subjectName: first.subjectName, papers: ps, classes: cs, change: last));
      }
    }
    final rep = db.first('SELECT count(*) AS n, sum(status = 1) AS p FROM reports WHERE exam = ?', [id]);
    final results = blend ? 0 : db.count('SELECT count(*) FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ?', [id]);
    final term = (db.value('SELECT name FROM terms WHERE id = ?', [e['term']]) as String?) ?? '';
    return ExamView(
      e: e,
      papers: papers,
      classes: classes,
      fill: fill,
      grades: grades,
      mine: mine,
      changes: changes,
      term: term,
      reports: (rep?['n'] as int?) ?? 0,
      published: (rep?['p'] as int?) ?? 0,
      marksIn: grades.fold(0, (n, g) => n + g.done),
      marksTotal: grades.fold(0, (n, g) => n + g.total),
      results: results,
    );
  }
}

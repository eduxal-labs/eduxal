// What a teacher's Classes page needs of exams: the words for the state of an exam, and the papers of exams open for results that this person may fill in, class by class.
// Results are results with kind 2 (paper); the school derives the report means and positions. The exam itself is lib/exams/exam_page.dart.


import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/scope.dart';
import 'classes_data.dart' show streamName;
import '../data/takes.dart';

const examStates = ['Draft', 'Scheduled', 'Running', 'Marking', 'Finished'];

/// The streams of a grade that are open now.
List<Map<String, Object?>> _gradeStreams(Db db, Object? grade) => db.select('SELECT id, name FROM streams WHERE grade = ? AND closed IS NULL ORDER BY name', [grade]);

/// Streams of a paper this user may enter marks for: every stream of the grade for whoever may
/// score there (owner, exams officer), else the ones they teach the subject in.
List<String> markableStreams(SchoolCtx s, Map<String, Object?> paper) {
  final a = s.access;
  final subject = hexOf(paper['subject']);
  final grade = hexOf(paper['grade']);
  return [
    for (final st in _gradeStreams(s.db, paper['grade']))
      if (a.teaching.any((t) => t.stream == hexOf(st['id']) && t.subject == subject) ||
          a.can('results', 'score', [(scope: Scope.stream, object: hexOf(st['id'])), (scope: Scope.subject, object: subject), (scope: Scope.grade, object: grade)]))
        hexOf(st['id']),
  ];
}

/// One paper in one class, waiting for marks (Classes > Exam marks).
class PaperToMark {
  PaperToMark(this.paper, this.stream, this.title, this.streamName, this.entered, this.students);
  final String paper;
  final String stream;
  final String title;
  final String streamName;
  final int entered;
  final int students;
}

/// Papers of exams open for marking that this user can mark, class by class.
List<PaperToMark> papersToMark(SchoolCtx s) {
  final out = <PaperToMark>[];
  // only those who take the subject (optional and joint subjects)
  final takes = Takes.of(s.db);
  for (final p in s.db.select(
    '''SELECT p.id, p.grade, p.subject, e.name AS exam, sub.name || coalesce(' · ' || (SELECT f.name FROM formats f WHERE f.id = p.format), '') AS subject_name FROM papers p
       JOIN exams e ON e.id = p.exam LEFT JOIN subjects sub ON sub.id = p.subject
       WHERE e.status IN (2, 3) ORDER BY e.starts, sub.position''',
  )) {
    for (final st in markableStreams(s, p)) {
      final sub = p['subject'] == null ? null : hexOf(p['subject']);
      final kids = [
        for (final r in s.db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(st)]))
          if (sub == null || takes.takes(hexOf(r['student']), sub)) r,
      ];
      final marked = {for (final r in s.db.select('SELECT student FROM results WHERE item = ?', [p['id']])) hexOf(r['student'])};
      final got = kids.where((r) => marked.contains(hexOf(r['student']))).length;
      out.add(PaperToMark(hexOf(p['id']), st, '${p['exam']} · ${p['subject_name'] ?? 'Paper'}', streamName(s.db, st), got, kids.length));
    }
  }
  return out;
}

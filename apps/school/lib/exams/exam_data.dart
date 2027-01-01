// What the exam pages share: the kind of an exam, its papers, the students who sit them, what is saved for each (score, absent, who and when),
// who may enter what, and the one action that saves results (exam_work.enter) with its local effect.

import 'package:fixnum/fixnum.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../screens/classes_data.dart' show streamName;
import '../ui/scope.dart';

/// exams.kind: the app makes the questions, the papers and the exam timetable.
const kindAutomatic = 1;

/// exams.kind: the school sets and marks its exam and keeps the results.
const kindKept = 2;

/// The kind of an exam row (null: made one paper at a time).
int? examKind(Map<String, Object?>? e) => e == null ? null : e['kind'] as int?;

const keptStates = ['Setting up', 'Setting up', 'Entering results', 'Entering results', 'Finished'];

/// A paper of an exam as the pages show it.
class XmPaper {
  const XmPaper({required this.id, required this.grade, required this.gradeName, required this.subject, required this.subjectName, required this.name, required this.marks, this.minutes, this.position = 0, this.format});
  final String id;
  final String grade;
  final String gradeName;
  final String subject;
  final String subjectName;

  /// "Paper 1", "Practical", or empty when the subject has one paper.
  final String name;
  final int marks;
  final int? minutes;
  final int position;
  final String? format;

  /// "Mathematics" or "Science · Paper 1".
  String get title => name.isEmpty ? subjectName : '$subjectName · $name';

  /// A short head for a column: the first word of the subject (or two short ones) and the paper.
  String get head {
    final words = subjectName.split(' ');
    final s = words.length > 1 && subjectName.length > 12 ? words.map((w) => w[0]).join() : subjectName;
    return name.isEmpty ? s : '$s $name';
  }
}

List<XmPaper> examPapers(Db db, String exam) => [
  for (final p in db.select(
    '''SELECT p.id, p.grade, p.subject, p.marks, p.name, p.minutes, p.position, p.format, g.name AS gname, s.name AS sname, f.name AS fname
       FROM papers p LEFT JOIN grades g ON g.id = p.grade LEFT JOIN subjects s ON s.id = p.subject LEFT JOIN formats f ON f.id = p.format
       WHERE p.exam = ? ORDER BY g.position, s.position, p.position, p.name''',
    [bytesOf(exam)],
  ))
    XmPaper(
      id: hexOf(p['id']),
      grade: hexOf(p['grade']),
      gradeName: (p['gname'] as String?) ?? '',
      subject: hexOf(p['subject']),
      subjectName: (p['sname'] as String?) ?? 'Subject',
      name: (p['name'] as String?) ?? (p['fname'] as String?) ?? '',
      marks: (p['marks'] as int?) ?? 0,
      minutes: p['minutes'] as int?,
      position: (p['position'] as int?) ?? 0,
      format: p['format'] == null ? null : hexOf(p['format']),
    ),
];

class XmClass {
  const XmClass(this.id, this.name, this.grade, this.gradeName, this.students);
  final String id;
  final String name;
  final String grade;
  final String gradeName;
  final int students;
}

/// The open classes that have students, in school order.
List<XmClass> classesWithStudents(Db db) => [
  for (final r in db.select(
    '''SELECT s.id, s.grade, g.name AS gname, (SELECT count(*) FROM placements p WHERE p.stream = s.id AND p."left" IS NULL) AS n
       FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name''',
  ))
    if (((r['n'] as int?) ?? 0) > 0) XmClass(hexOf(r['id']), streamName(db, hexOf(r['id'])), hexOf(r['grade']), (r['gname'] as String?) ?? '', r['n'] as int),
];

class XmStudent {
  const XmStudent(this.id, this.name, this.number, this.stream);
  final String id;
  final String name;
  final int number;
  final String stream;
}

/// The students placed in a class now, by name.
List<XmStudent> classStudents(Db db, String stream) => [
  for (final r in db.select('SELECT st.id, st.name, st.number FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name', [bytesOf(stream)]))
    XmStudent(hexOf(r['id']), (r['name'] as String?) ?? '', (r['number'] as int?) ?? 0, stream),
];

/// What is saved for one student and paper.
class Saved {
  const Saved({this.score, this.absent = false, this.staff, this.at, this.changes = 0});
  final int? score;
  final bool absent;
  final String? staff;
  final int? at;
  final int changes;
  bool get empty => score == null && !absent;
}

String cellKey(String student, String paper) => '$student|$paper';

/// The students on the list of a supplementary exam, by subject; null for any other exam (everyone who takes the subject sits it).
Map<String, Set<String>>? suppListOf(Db db, String exam) {
  if (!db.hasTable('exam_takers')) return null;
  final rule = db.first('SELECT type FROM exam_rules WHERE exam = ?', [bytesOf(exam)]);
  if (rule == null || rule['type'] != 3) return null;
  final out = <String, Set<String>>{};
  for (final r in db.select('SELECT student, subject FROM exam_takers WHERE exam = ?', [bytesOf(exam)])) {
    (out[hexOf(r['subject'])] ??= {}).add(hexOf(r['student']));
  }
  return out;
}

/// Does this student sit this subject, by the list of the exam (none: whoever takes it)?
bool onList(Map<String, Set<String>>? list, String student, String subject) => list == null || (list[subject]?.contains(student) ?? false);

/// Every saved result and absence of an exam, by `student|paper`.
Map<String, Saved> savedCells(Db db, String exam) {
  final out = <String, Saved>{};
  for (final r in db.select('SELECT r.student, r.item, r.score FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ?', [bytesOf(exam)])) {
    out[cellKey(hexOf(r['student']), hexOf(r['item']))] = Saved(score: r['score'] as int?);
  }
  if (db.hasTable('exam_entries')) {
    for (final e in db.select('SELECT e.student, e.paper, e.absent, e.staff, e.at, e.changes FROM exam_entries e JOIN papers p ON p.id = e.paper WHERE p.exam = ?', [bytesOf(exam)])) {
      final k = cellKey(hexOf(e['student']), hexOf(e['paper']));
      final was = out[k];
      out[k] = Saved(score: was?.score, absent: e['absent'] == 1 || e['absent'] == true, staff: hexOf(e['staff']), at: e['at'] as int?, changes: (e['changes'] as int?) ?? 0);
    }
  }
  return out;
}

/// How much of a paper a class has filled in: students who sit it, and how many of them have a result or an absence.
class Fill {
  const Fill(this.done, this.total);
  final int done;
  final int total;
  bool get complete => total > 0 && done >= total;
}

/// Fill of every class and paper of an exam, by `stream|paper`.
Map<String, Fill> fillOf(Db db, String exam, List<XmPaper> papers, List<XmClass> classes) {
  final takes = Takes.of(db);
  final saved = savedCells(db, exam);
  final list = suppListOf(db, exam);
  final out = <String, Fill>{};
  for (final c in classes) {
    final kids = classStudents(db, c.id);
    for (final p in papers) {
      if (p.grade != c.grade) continue;
      var total = 0, got = 0;
      for (final k in kids) {
        final s = saved[cellKey(k.id, p.id)];
        final takesIt = takes.takes(k.id, p.subject) && onList(list, k.id, p.subject);
        if (!takesIt && (s?.empty ?? true)) continue;
        total++;
        if (s != null && !s.empty) got++;
      }
      if (total > 0) out['${c.id}|${p.id}'] = Fill(got, total);
    }
  }
  return out;
}

/// May this person enter results of this paper in this class? An owner, or whoever may score it there: a teacher of the subject in the class.
bool mayEnter(SchoolCtx s, XmPaper p, String stream) {
  final a = s.access;
  if (!a.anywhere('exam_work', 'enter')) return false;
  if (a.owner) return true;
  return a.teaching.any((t) => t.stream == stream && t.subject == p.subject) ||
      a.can('results', 'score', [(scope: Scope.stream, object: stream), (scope: Scope.subject, object: p.subject), (scope: Scope.grade, object: p.grade)]);
}

/// The classes whose results of this paper the person may enter.
List<String> enterableStreams(SchoolCtx s, XmPaper p) => [for (final c in classesWithStudents(s.db)) if (c.grade == p.grade && mayEnter(s, p, c.id)) c.id];

/// The students of a class who sit a paper: those who take the subject, and any who has a result or an absence of it already.
List<XmStudent> sitters(Db db, Takes takes, XmPaper p, String stream, Map<String, Saved> saved) => [
  for (final st in classStudents(db, stream))
    if (takes.takes(st.id, p.subject) || !(saved[cellKey(st.id, p.id)]?.empty ?? true)) st,
];

/// One cell change: a score, absent, or empty (taken away).
class CellEdit {
  const CellEdit({this.score, this.absent = false});
  final int? score;
  final bool absent;
  bool get empty => score == null && !absent;
  @override
  bool operator ==(Object other) => other is CellEdit && other.score == score && other.absent == absent;
  @override
  int get hashCode => Object.hash(score, absent);
}

/// Save changed cells: one action to the school, and at once on this device (results, who and when, the history).
/// `cells` are `student|paper` to the change. Returns how many were sent.
int saveCells(SchoolCtx s, String exam, Map<String, CellEdit> cells, {required String what}) {
  if (cells.isEmpty) return 0;
  final now = DateTime.now().millisecondsSinceEpoch;
  final saved = savedCells(s.db, exam);
  final list = cells.entries.toList();
  s.sync.act(
    'exam_work',
    'enter',
    ExamWorkEnter(
      exam: bytesOf(exam),
      entries: [
        for (final e in list)
          ExamWorkEnter_EntriesItem(
            student: bytesOf(e.key.split('|')[0]),
            paper: bytesOf(e.key.split('|')[1]),
            score: e.value.score == null ? null : Int64(e.value.score!),
            absent: e.value.absent ? true : null,
          ),
      ],
    ),
    what: what,
    local: (l) {
      for (final e in list) {
        final (st, paper) = (e.key.split('|')[0], e.key.split('|')[1]);
        final was = saved[e.key];
        if (e.value.score != null) {
          l.put('results', {'student': bytesOf(st), 'item': bytesOf(paper), 'kind': 2, 'score': e.value.score, 'marker': 1, 'status': 1, 'updated': now});
        } else if (was?.score != null) {
          l.remove('results', {'student': bytesOf(st), 'item': bytesOf(paper)});
        }
        if (s.db.hasTable('exam_entries')) {
          l.put('exam_entries', {'student': bytesOf(st), 'paper': bytesOf(paper), 'absent': e.value.absent ? 1 : 0, 'staff': s.meBytes, 'at': now, 'changes': (was?.changes ?? 0) + 1});
        }
      }
    },
  );
  return list.length;
}

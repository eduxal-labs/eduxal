// Test schools only: one button that fills in believable results for a whole exam, a grade, a class or a subject, so that a page can be looked at with marks on it.
// The school writes them the way typed results are written (only what is empty, or everything again when asked, only students who sit the paper), and they can be
// taken away again: only what the button filled, never what a person typed.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';

/// May this person fill in test results? Only in a Test school, and only those who hold the action.
bool mayFillMarks(SchoolCtx s) => s.access.test && s.access.anywhere('exam_work', 'fill');

/// Fill in results for the exam, or for one grade, class or subject of it. Asks what to do first: fill what is empty, fill everything again, or take away what was filled.
Future<void> fillMarks(BuildContext context, {required String exam, String? grade, String? stream, String? subject}) async {
  final s = School.of(context);
  if (!mayFillMarks(s)) return toast('Test results can be filled in only in a Test school.', bad: true);
  final db = s.db;
  final name = (db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(exam)]) as String?) ?? 'the exam';
  final status = (db.value('SELECT status FROM exams WHERE id = ?', [bytesOf(exam)]) as int?) ?? 0;
  if (status < 2) return toast('$name is not open for results yet.', bad: true);
  // what it is about, in words
  final papers = examPapers(db, exam);
  final classes = classesWithStudents(db);
  final cls = stream == null ? null : classes.where((c) => c.id == stream).firstOrNull;
  final g = grade ?? cls?.grade;
  final where = [
    if (cls != null) cls.name else if (g != null) (papers.where((p) => p.grade == g).firstOrNull?.gradeName ?? 'the grade'),
    if (subject != null) (papers.where((p) => p.subject == subject).firstOrNull?.subjectName ?? 'the subject'),
  ];
  final about = where.isEmpty ? name : where.join(' · ');
  final fill = fillOf(db, exam, papers, classes);
  var empty = 0, filled = 0;
  for (final c in classes) {
    if ((stream != null && c.id != stream) || (g != null && c.grade != g)) continue;
    for (final p in papers) {
      if (p.grade != c.grade || (subject != null && p.subject != subject)) continue;
      final f = fill['${c.id}|${p.id}'];
      if (f == null) continue;
      empty += f.total - f.done;
      filled += f.done;
    }
  }
  final pick = await pickOne<String>(
    context,
    title: 'Test results for $about',
    options: [
      ('empty', 'Fill what is empty', empty == 0 ? 'Nothing is empty here' : '${plural(empty, 'result')} to come; the ones typed stay'),
      if (filled > 0) ('again', 'Fill everything again', 'All ${plural(filled + empty, 'result')} are made again, also those typed by hand'),
      if (filled > 0) ('clear', 'Take away what was filled', 'Only the results this button made; results typed by hand stay'),
    ],
  );
  if (pick == null || !context.mounted) return;
  if (pick == 'empty' && empty == 0) return toast('Nothing is empty here.');
  if (pick == 'again') {
    final ok = await confirm(context, title: 'Fill $about again?', body: 'Every result here is made again, also those typed by hand. They are written in the history.', yes: 'Fill again', danger: true);
    if (!ok) return;
  }
  final id = bytesOf(exam);
  final gradeId = g == null ? null : bytesOf(g);
  final streamId = stream == null ? null : bytesOf(stream);
  final subjectId = subject == null ? null : bytesOf(subject);
  if (pick == 'clear') {
    s.sync.act('exam_work', 'clear', ExamWorkClear(exam: id, grade: gradeId, stream: streamId, subject: subjectId), what: 'Take away the test results of $about');
    done('The test results of $about are being taken away.', offline: !s.sync.online);
    return;
  }
  s.sync.act('exam_work', 'fill', ExamWorkFill(exam: id, grade: gradeId, stream: streamId, subject: subjectId, again: pick == 'again' ? true : null), what: 'Fill in test results for $about');
  done('Test results for $about are being filled in.', offline: !s.sync.online);
}

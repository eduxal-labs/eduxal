// Change the kind of an exam, when nothing would be lost, and say what happens.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'types_data.dart';

/// What switching would do, in words, and whether it is allowed: (allowed, what happens or why not).
({bool allowed, String words}) switchPlan(SchoolCtx s, String exam, int to) {
  final db = s.db;
  final e = db.first('SELECT status, kind, type FROM exams WHERE id = ?', [bytesOf(exam)]);
  if (e == null) return (allowed: false, words: 'This exam is no longer here.');
  if (((e['status'] as int?) ?? 0) >= 4) return (allowed: false, words: 'A finished exam keeps its kind.');
  if (isBlendType(examTypeOf(e))) {
    final typed = db.hasTable('exam_marks') ? db.count('SELECT count(*) FROM exam_marks WHERE exam = ? AND changed = 1', [bytesOf(exam)]) : 0;
    if (to == kindKept) return (allowed: true, words: 'The app stops following the exams it is made of by itself. The marks stay as they are, and you may type or import your own: where you change one, the page shows both and who changed it.');
    if (typed > 0) return (allowed: false, words: '${plural(typed, 'mark')} you typed would be lost. Work the marks out again first, from the page of the exam.');
    return (allowed: true, words: 'The app works every mark out from the exams it is made of, and follows them until you finish.');
  }
  final papers = db.count('SELECT count(*) FROM papers WHERE exam = ?', [bytesOf(exam)]);
  final results = db.count('SELECT count(*) FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ?', [bytesOf(exam)]);
  if (to == kindKept) {
    final made = db.count('SELECT count(*) FROM papers WHERE exam = ? AND (content IS NOT NULL OR accepted IS NOT NULL OR EXISTS (SELECT 1 FROM picks k WHERE k.item = papers.id) OR EXISTS (SELECT 1 FROM sheets h WHERE h.item = papers.id))', [bytesOf(exam)]);
    final sittings = db.hasTable('exam_sittings') ? db.count('SELECT count(*) FROM exam_sittings WHERE exam = ?', [bytesOf(exam)]) : 0;
    if (made > 0) return (allowed: false, words: 'It cannot become a kept exam: its question papers or scanned pages would be lost.');
    if (sittings > 0) return (allowed: false, words: 'It cannot become a kept exam while it has an exam timetable. Take the exam timetable away first.');
    return (allowed: true, words: 'The app stops making the questions, papers and exam timetable for it. Its papers${results > 0 ? ' and ${plural(results, 'result')}' : ''} stay, and you type the results. Any draft of its steps is dropped.');
  }
  return (allowed: true, words: 'The app will make the questions, the papers and the exam timetable for it. The ${plural(papers, 'paper')}${results > 0 ? ' with ${plural(results, 'result')}' : ''} it has stay as they are; papers that have results are not made again.');
}

Future<void> switchKind(BuildContext context, String exam, int to) async {
  final s = School.of(context);
  final p = switchPlan(s, exam, to);
  final name = (s.db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(exam)]) as String?) ?? 'the exam';
  if (!p.allowed) {
    await confirm(context, title: 'It cannot be changed', body: p.words, yes: 'OK', no: 'Close');
    return;
  }
  final ok = await confirm(context, title: to == kindKept ? 'Keep the results of $name yourselves?' : 'Let the app make $name?', body: p.words, yes: 'Change it');
  if (!ok) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'exam_work',
    'switch',
    ExamWorkSwitch(exam: bytesOf(exam), kind: Int64(to)),
    what: 'Change the kind of $name',
    local: (l) {
      final cur = s.db.first('SELECT status FROM exams WHERE id = ?', [bytesOf(exam)]);
      l.put('exams', {'id': bytesOf(exam), 'kind': to, 'status': to == kindKept && ((cur?['status'] as int?) ?? 0) < 3 ? 3 : cur?['status'], 'updated': now});
      l.put('exam_setups', {'exam': bytesOf(exam), 'kind': to, 'step': 0, 'staff': s.meBytes, 'created': now, 'updated': now, if (to == kindKept) 'plan': null});
    },
  );
  done('$name is now ${to == kindKept ? 'a kept exam' : 'made by the app'}.', offline: !s.sync.online);
}

/// The row on an exam's page that offers the other kind.
class SwitchKindRow extends StatelessWidget {
  const SwitchKindRow({super.key, required this.exam});
  final String exam;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final row = s.db.first('SELECT kind, type FROM exams WHERE id = ?', [bytesOf(exam)]);
    final kind = examKind(row);
    final to = kind == kindKept ? kindAutomatic : kindKept;
    final blend = isBlendType(examTypeOf(row));
    final p = switchPlan(s, exam, to);
    return Group(
      title: 'Kind of exam',
      top: 8,
      children: [
        Item(
          icon: Icons.swap_horiz,
          title: to == kindKept ? (blend ? 'Keep the marks yourselves' : 'Keep the results yourselves') : (blend ? 'Let the app work them out' : 'Let the app make it'),
          meta: p.allowed ? 'Nothing is lost. Tap to see what happens.' : p.words,
          tint: p.allowed ? Tint.ink : Tint.muted,
          onTap: () => switchKind(context, exam, to),
        ),
      ],
    );
  }
}

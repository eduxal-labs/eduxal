// Making an exam starts with one question: who makes it. Two large plain choices, then the pages of that kind.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../screens/exam_marks.dart' show ExamPage, newExam;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'auto_exam.dart';
import 'exam_data.dart';
import 'kept_page.dart';
import 'kept_setup.dart';
import 'steps_page.dart';

/// The plus of the list of exams: the choice of kind when the person may make exams that way, else the old way (one paper at a time).
Future<void> startNewExam(BuildContext context, {required Object? term, required String termName}) async {
  final s = School.of(context);
  if (!s.access.anywhere('exam_work', 'start')) return newExam(context, term: term, termName: termName);
  if (term == null) return toast('Create the term first, in Academics.', bad: true);
  return go<void>(context, NewExamPage(term: hexOf(term), termName: termName));
}

/// Opens an exam on the page of its kind.
Future<void> openExam(BuildContext context, String exam) {
  final s = School.of(context);
  final e = s.db.first('SELECT kind, status FROM exams WHERE id = ?', [bytesOf(exam)]);
  return switch (examKind(e)) {
    kindKept => go<void>(context, KeptExamPage(exam: exam)),
    kindAutomatic => go<void>(context, AutoExamPage(exam: exam)),
    _ => go<void>(context, ExamPage(exam: exam)),
  };
}

/// The marks of a paper in a class: the table of a kept exam, the list of an exam made one paper at a time.
Future<void> openPaperMarks(BuildContext context, {required String paper, required String stream, required Widget Function() old}) {
  final s = School.of(context);
  final e = s.db.first('SELECT e.id, e.kind FROM papers p JOIN exams e ON e.id = p.exam WHERE p.id = ?', [bytesOf(paper)]);
  if (examKind(e) == null) return go<void>(context, old());
  return go<void>(context, KeptResultsPage(exam: hexOf(e!['id']), stream: stream, paper: paper, view: 1));
}

class NewExamPage extends StatelessWidget {
  const NewExamPage({super.key, required this.term, required this.termName});
  final String term;
  final String termName;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final auto = _Choice(
      icon: Icons.auto_awesome_outlined,
      title: 'The app makes it',
      words: 'The app makes the questions, the papers and the exam timetable. You print the papers, scan them, and the app marks them.',
      onTap: () => goReplace<void, void>(context, ExamStepsPage(term: term, termName: termName)),
    );
    final kept = _Choice(
      icon: Icons.fact_check_outlined,
      title: 'I keep the results',
      words: 'You set and mark the exam yourselves. You only fill in the results, and the app works out the means, grades and positions.',
      onTap: () => goReplace<void, void>(context, const KeptSetupPage()),
    );
    return DrillPage(
      title: 'New exam',
      subtitle: termName,
      children: [
        const SizedBox(height: 8),
        Text('Who makes this exam?', style: Ex.heading(size: 19)),
        const SizedBox(height: 14),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: auto), const SizedBox(width: 18), Expanded(child: kept)])
        else ...[auto, const SizedBox(height: 14), kept],
        const SizedBox(height: 16),
        Text('You can change your mind later, as long as nothing would be lost.', style: Ex.text(size: 13, color: kMuted)),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.icon, required this.title, required this.words, required this.onTap});
  final IconData icon;
  final String title;
  final String words;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title. $words',
    excludeSemantics: true,
    child: Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: kCardBorder)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: Ex.infoSoft, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, size: 26, color: Ex.ink),
              ),
              const SizedBox(height: 14),
              Text(title, style: Ex.heading(size: 20)),
              const SizedBox(height: 6),
              Text(words, style: Ex.text(size: 15, color: kBody, height: 1.4)),
            ],
          ),
        ),
      ),
    ),
  );
}

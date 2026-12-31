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
import 'blend_page.dart';
import 'blend_setup.dart';
import 'steps_page.dart';
import 'supp_setup.dart';
import 'types_data.dart';

/// The plus of the list of exams: the choice of kind when the person may make exams that way, else the old way (one paper at a time).
Future<void> startNewExam(BuildContext context, {required Object? term, required String termName}) async {
  final s = School.of(context);
  if (!s.access.anywhere('exam_work', 'start')) return newExam(context, term: term, termName: termName);
  if (term == null) return toast('Create the term first, in Academics.', bad: true);
  return go<void>(context, NewExamPage(term: hexOf(term), termName: termName));
}

/// Opens an exam on the page of its type and kind.
Future<void> openExam(BuildContext context, String exam) {
  final s = School.of(context);
  final e = s.db.first('SELECT kind, status, type FROM exams WHERE id = ?', [bytesOf(exam)]);
  if (isBlendType(examTypeOf(e))) return go<void>(context, BlendExamPage(exam: exam));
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

/// Making an exam starts with a question: who makes it (two large plain choices), then what kind of exam it is (its type). Each choice says in a line what it is.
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
      onTap: () => goReplace<void, void>(context, NewExamTypePage(term: term, termName: termName, kind: kindAutomatic)),
    );
    final kept = _Choice(
      icon: Icons.fact_check_outlined,
      title: 'I keep the results',
      words: 'You set and mark the exam yourselves. You only fill in the results, and the app works out the means, grades and positions.',
      onTap: () => goReplace<void, void>(context, NewExamTypePage(term: term, termName: termName, kind: kindKept)),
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

/// The second question: what kind of exam it is. Four choices, each with a line that says what it is; the choice opens the pages of that type.
class NewExamTypePage extends StatelessWidget {
  const NewExamTypePage({super.key, required this.term, required this.termName, required this.kind});
  final String term;
  final String termName;
  final int kind;

  void _next(BuildContext context, int type) {
    final Widget page = switch ((type, kind)) {
      (typeWritten, kindAutomatic) => ExamStepsPage(term: term, termName: termName),
      (typeWritten, _) => const KeptSetupPage(),
      (typeSupplementary, _) => SuppSetupPage(term: term, termName: termName, kind: kind),
      _ => BlendSetupPage(term: term, termName: termName, type: type, kind: kind),
    };
    goReplace<void, void>(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    // only the kinds of exam the person may make: a written test always, the others where they hold the rights that make them
    final a = School.of(context).access;
    final types = [
      for (final t in const [typeWritten, typeConsolidated, typeSupplementary, typeYear])
        if (t == typeWritten || (isBlendType(t) && a.anywhere('exam_work', 'sources')) || (t == typeSupplementary && a.anywhere('exam_work', 'extra'))) t,
    ];
    final rows = [for (final t in types) _TypeRow(type: t, onTap: () => _next(context, t))];
    return DrillPage(
      title: 'New exam',
      subtitle: '$termName · ${kind == kindAutomatic ? 'the app makes it' : 'you keep the results'}',
      children: [
        const SizedBox(height: 8),
        Text('What kind of exam is it?', style: Ex.heading(size: 19)),
        const SizedBox(height: 14),
        if (wide)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i += 2)
                Padding(
                  padding: EdgeInsets.only(bottom: i + 2 < rows.length ? 12 : 0),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: rows[i]), const SizedBox(width: 12), Expanded(child: i + 1 < rows.length ? rows[i + 1] : const SizedBox.shrink())]),
                ),
            ],
          )
        else
          for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 10), child: r),
        const SizedBox(height: 10),
        Text(
          kind == kindAutomatic
              ? 'The app makes it: for a written test or a supplementary exam it makes the papers and the exam timetable. For a consolidated exam or a year average it works every mark out, and works it out again when a mark in one of its exams changes, until you finish.'
              : 'You keep the results: you set and mark a written test or a supplementary exam yourselves. For a consolidated exam or a year average the app starts you with the marks worked out from its exams, and you type or import your own.',
          style: Ex.text(size: 13, color: kMuted, height: 1.4),
        ),
      ],
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({required this.type, required this.onTap});
  final int type;
  final VoidCallback onTap;

  static IconData _icon(int t) => switch (t) {
    typeConsolidated => Icons.layers_outlined,
    typeSupplementary => Icons.replay_outlined,
    typeYear => Icons.calendar_month_outlined,
    _ => Icons.description_outlined,
  };

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${typeName(type)}. ${typeLine(type)}',
    excludeSemantics: true,
    child: Material(
      color: Ex.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kCardBorder)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_icon(type), size: 24, color: Ex.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(typeName(type), style: Ex.heading(size: 16)),
                      const SizedBox(height: 2),
                      Text(typeLine(type), style: Ex.text(size: 13.5, color: kBody, height: 1.35)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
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

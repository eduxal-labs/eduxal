// A student's own questions for a piece of work, as they are on their paper (wording, maths, pictures, marks), and the PDF of papers for one
// student or the whole class. What is shown is the pinned choice (content/pins.dart), so it is what was printed and what is marked.
// Offline it works from what is on the device; otherwise it says plainly that the questions are not here yet.

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../content/compose.dart';
import '../content/paper_pdf.dart';
import '../content/pins.dart';
import '../content/store.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../work/papers_preview.dart';
import '../work/question_tools.dart';

/// Does this person see this class's papers? Whoever teaches the work: the same people who open it in the app (the school decides the rest).
bool mayOpenPapers(SchoolCtx s, String item) => workSpec(s, item) != null;

void openQuestions(BuildContext context, String item, String student) => go(context, QuestionsPage(item: item, student: student));

/// Asks "Space for answers" (on: the paper as printed today; off: compact) and says what was chosen, or null when it was left.
Future<bool?> askSpace(BuildContext context, {required String title}) {
  var space = true;
  return openSheet<bool>(
    context,
    title: title,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => ExSwitchTile(
        key: const Key('spaceForAnswers'),
        contentPadding: EdgeInsets.zero,
        value: space,
        onChanged: (v) => set(() => space = v),
        title: Text('Space for answers', style: Ex.text(size: 15, weight: FontWeight.w600)),
        subtitle: Text(
          space ? 'Answers go under each question. Scan the pages to have them marked.' : 'Only the questions, close together, on as few pages as possible. Answers go in an exercise book.',
          style: Ex.text(size: 13, color: kMuted, height: 1.4),
        ),
      ),
    ),
    action: 'Make PDF',
    onAction: (c) async => space,
  );
}

class QuestionsPage extends StatefulWidget {
  const QuestionsPage({super.key, required this.item, required this.student});
  final String item;
  final String student;
  @override
  State<QuestionsPage> createState() => _QuestionsPageState();
}

class _QuestionsPageState extends State<QuestionsPage> {
  Future<StudentPaper?>? _paper;
  WorkSpec? _w;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_paper != null) return;
    final s = School.of(context);
    _w = mayOpenPapers(s, widget.item) ? workSpec(s, widget.item) : null;
    final w = _w;
    if (w != null) _paper = papersFor(s, w, only: {widget.student}).then((p) => p.firstOrNull);
  }

  Future<void> _pdf() async {
    final s = School.of(context);
    if (_w == null) return;
    await openPapers(context, s, _w!, student: widget.student);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final w = _w;
    if (w == null) {
      return const DrillPage(
        title: 'Questions',
        children: [SizedBox(height: 16), Note('This is not work you can open.', tint: Tint.muted)],
      );
    }
    final store = contentStoreFor(s.id);
    return DrillPage(
      title: 'Questions',
      subtitle: '${w.title} · ${w.streamName}',
      action: 'Papers',
      onAction: _pdf,
      children: [
        FutureBuilder<StudentPaper?>(
          future: _paper,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(padding: EdgeInsets.all(32), child: Center(child: ExSpinner()));
            }
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Note(snap.error is ContentMissing ? notOnDevice : 'The questions could not be shown: ${snap.error}', tint: Tint.amber, key: const Key('questionsMissing')),
              );
            }
            final p = snap.data;
            if (p == null || p.questions.isEmpty) {
              return const Padding(padding: EdgeInsets.only(top: 16), child: Note('No published questions for this yet.', tint: Tint.muted));
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Text(p.name, style: Ex.heading(size: 20, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${p.number} · ${p.klass} · ${plural(p.questions.length, 'question')} · ${p.marks} marks', style: Ex.text(size: 13.5, color: kMuted)),
                const SizedBox(height: 12),
                for (final (i, q) in p.questions.indexed)
                  Container(
                    key: Key('question-${i + 1}'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE3E6EE))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(alignment: Alignment.centerRight, child: QuestionTools(question: q.id, lesson: q.lesson, version: q.version, item: widget.item)),
                        QuestionView(q: q.q, lesson: q.lesson, load: store.media, number: i + 1, spaces: false),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

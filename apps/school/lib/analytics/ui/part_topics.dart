// Topics and questions, when the school has the answers to single questions: how each topic went in each class, the questions that went
// worst with their marks, the questions that did not tell strong from weak, and what to teach again. Without answers it says so.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../model.dart';
import '../topics.dart';
import 'common.dart';
import 'env.dart';

class TopicsPart extends StatelessWidget {
  const TopicsPart(this.env, {super.key});
  final Env env;

  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final e = sel.exam, gid = sel.grade;
    if (e == null || gid == null) return const SizedBox.shrink();
    final g = c.lens.grade(e, gid);
    if (g == null) return const SizedBox.shrink();
    final v = Viz.of(context);
    final verdict = c.verdict(e, gid);
    if (verdict.empty) {
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: Note(
          'There are no answers to single questions for this exam. When a test is marked question by question, this part shows how each topic went, which questions went worst and what to teach again. The other parts do not need it.',
          tint: Tint.muted,
          icon: LucideIcons.circleQuestionMark,
        ),
      );
    }
    // only what the person may see: classes they see, subjects they see in them
    final seen = c.classes(gid);
    bool seesPaper(String paper) {
      final p = c.ds.paper(paper);
      return p != null && seen.any((k) => c.reach.seesSubject(k.id, p.subject));
    }

    final qs = [for (final q in verdict.questions) if (seesPaper(q.paper)) q];
    String qName(QuestionStat q) {
      final p = c.ds.paper(q.paper);
      final sub = c.ds.subject(p?.subject ?? '')?.name ?? '';
      return '${q.number == 0 ? 'A question' : 'Question ${q.number}'}${sub.isEmpty ? '' : ' · $sub'}${p?.formatName == null ? '' : ' · ${p!.formatName}'}';
    }

    final worst = [for (final q in verdict.worst) if (seesPaper(q.paper)) q];
    final blunt = [for (final q in verdict.blunt) if (seesPaper(q.paper)) q];
    final topics = [for (final t in verdict.topics) if (t.subject == null || seen.any((k) => c.reach.seesSubject(k.id, t.subject!))) t];
    final reteach = [for (final t in verdict.reteach) if (topics.contains(t)) t];
    final gradeSeen = c.reach.seesGrade(gid);
    final shown = topics.take(12).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Block(
          title: 'What to teach again',
          about: 'Topics where under half of the marks were won, or where four in ten students got under half.',
          child: reteach.isEmpty
              ? Text('No topic stands out. Every topic with enough answers went reasonably well.', style: Ex.text(size: 14, color: v.ink, height: 1.4))
              : Column(
                  children: [
                    for (final t in reteach.take(6))
                      Item(
                        icon: LucideIcons.rotateCcw,
                        tint: Tint.amber,
                        title: t.name,
                        meta: '${pc((t.ratio * 10000).round())} of the marks won · ${students(t.under)} of ${t.students} under half${t.subject == null ? '' : ' · ${c.ds.subject(t.subject!)?.name ?? ''}'}',
                        onTap: () => showProof(context, title: t.name, figs: [
                          Fig('Marks won', pc((t.ratio * 10000).round(), digits: 1), [
                            '${students(t.students)} answered ${t.questions} questions of this topic.',
                            '${t.under} of them won under half of its marks.',
                            for (final k in seen) if (t.byClass[k.id] case final x?) '${k.name}: ${pc((x.ratio * 10000).round())} (${students(x.under)} under half of ${x.students})',
                          ]),
                        ]),
                      ),
                  ],
                ),
        ),
        if (shown.isNotEmpty)
          Block(
            title: 'Each topic, by class',
            about: 'Share of the marks won in each topic (the weakest topics first). The number is written in every cell.',
            child: ValueGrid(
              columns: [for (final t in shown) t.name],
              rows: [
                if (gradeSeen) ('Whole grade', [for (final t in shown) t.ratio * 100]),
                for (final k in seen)
                  if (c.reach.seesClass(k.id) || c.reach.everything) (k.name, [for (final t in shown) t.byClass[k.id]?.ratio == null ? null : t.byClass[k.id]!.ratio * 100]),
              ],
              summary: 'Share of marks won in each topic by class.',
            ),
          ),
        Block(
          title: 'Questions that went worst',
          about: 'The lowest share of the marks won, among questions with at least $fewAnswers answers.',
          child: worst.isEmpty
              ? const Text('No question has enough answers yet.')
              : Column(
                  children: [
                    for (final q in worst)
                      Item(
                        icon: LucideIcons.circleQuestionMark,
                        tint: Tint.red,
                        title: qName(q),
                        meta: '${pc((q.ratio * 10000).round())} of ${q.marks} marks won on average · ${(q.zero * 100).round()}% won none · ${(q.full * 100).round()}% won all · ${q.n} answers',
                      ),
                  ],
                ),
        ),
        Block(
          title: 'Questions that did not tell strong from weak',
          about: 'Students who did well on the rest of the paper did no better on these. The question may be unclear, or its marking should be looked at again.',
          child: blunt.isEmpty
              ? const Text('Every question with enough answers told strong students from weak ones.')
              : Column(
                  children: [
                    for (final q in blunt.take(6))
                      Item(
                        icon: LucideIcons.scale,
                        tint: Tint.amber,
                        title: qName(q),
                        meta: q.tells! < 0 ? 'Weak students did better on this than strong students did (${q.tells!.toStringAsFixed(2)})' : 'Hardly any link with the rest of the paper (${q.tells!.toStringAsFixed(2)})',
                        onTap: () => showProof(context, title: qName(q), figs: [
                          Fig('How well it told strong from weak', q.tells!.toStringAsFixed(2), [
                            'The link (from -1 to 1) between the marks won on this question and on the rest of the paper, over ${q.n} answers.',
                            'Above 0.3 is a question that separates well; under 0.15 it hardly does.',
                          ]),
                        ]),
                      ),
                  ],
                ),
        ),
        Caption('${qs.length} questions from ${verdict.answers} answers.'),
      ],
    );
  }
}

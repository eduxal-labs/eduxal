// The first page of the analysis: the few things that matter, written out, and the figures they stand on.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../attention.dart';
import '../insights.dart';
import '../model.dart';
import '../series.dart';
import 'common.dart';
import 'env.dart';

class OverviewPart extends StatelessWidget {
  const OverviewPart(this.env, {super.key});
  final Env env;

  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final e = sel.exam, gid = sel.grade;
    if (e == null || gid == null) return const SizedBox.shrink();
    final g = c.lens.grade(e, gid);
    if (g == null) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('This exam has no papers for this grade.', tint: Tint.muted));
    final v = Viz.of(context);
    final cr = sel.cls == null ? null : g.classes[sel.cls];
    final scope = cr?.students ?? g.students;
    final stat = cr?.stat ?? g.stat;
    final before = c.lens.before(e, gid);
    final prev = before == null ? null : c.lens.grade(before.id, gid);
    final prevStat = cr == null ? prev?.stat : prev?.classes[sel.cls]?.stat;
    final moved = prev == null ? null : meanMoved(g, prev, cls: sel.cls);
    final change = prevStat == null || prevStat.n == 0 || stat.n == 0 ? null : stat.mean - prevStat.mean;
    final entered = scope.where((s) => s.hasMarks).length;
    final absentAll = scope.where((s) => !s.hasMarks && s.absent > 0 && s.missing == 0).length;
    final missing = scope.fold<int>(0, (a, s) => a + s.missing);
    final points = [for (final s in scope) if (s.hasMarks) s.points];
    final meanPoints = points.isEmpty ? null : points.reduce((a, b) => a + b) / points.length;
    final lines = [for (final s in scope) if (s.hasMarks) s.lines.length];
    final top = g.scale.top();
    final topShare = top == null || stat.n == 0 ? null : (cr?.bands[top.id] ?? g.bands[top.id] ?? 0) / stat.n;
    final sentences = c.sentences(sel).take(5).toList();
    final what = cr?.cls.name ?? g.grade.name;
    final ex = c.ds.exam(e)!;
    void openIt(Insight i) => env.open(switch (i.part) {
      Part.grade => PageTab.grade,
      Part.klass => PageTab.klass,
      Part.subject => PageTab.subject,
      Part.topics => PageTab.topics,
      Part.student => PageTab.student,
      Part.attention => PageTab.attention,
      Part.compare => PageTab.compare,
    }, cls: i.cls, subject: i.subject);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        if (sentences.isEmpty)
          const Note('Nothing stands out in these marks. The parts below show every number.', tint: Tint.muted)
        else ...[
          Text('What matters', style: Ex.heading(size: 20, color: v.ink)),
          const SizedBox(height: 4),
          Text('Worked out from the marks by fixed rules. Tap one to see what it is made of.', style: Ex.text(size: 13, color: v.muted)),
          const SizedBox(height: 10),
          SentenceCard(sentences.first, big: true, onOpen: openIt),
          const SizedBox(height: 8),
          if (isWide(context))
            LayoutBuilder(
              builder: (context, box) {
                final rest = sentences.skip(1).toList();
                const gap = 8.0;
                final w = (box.maxWidth - gap) / 2;
                return Wrap(spacing: gap, runSpacing: gap, children: [for (final i in rest) SizedBox(width: w, child: SentenceCard(i, onOpen: openIt))]);
              },
            )
          else
            for (final i in sentences.skip(1)) Padding(padding: const EdgeInsets.only(bottom: 8), child: SentenceCard(i, onOpen: openIt)),
        ],
        const SizedBox(height: 18),
        FigureGrid([
          Figure(
            label: 'Mean',
            value: stat.n == 0 ? '—' : pc(stat.mean, digits: 1),
            change: change,
            note: before == null ? 'The first exam with marks' : 'Since ${c.ds.examTitle(before)}',
            fig: Fig('Mean of $what', stat.n == 0 ? '—' : pc(stat.mean, digits: 1), [
              'The mean of ${students(stat.n)}\'s means: each student\'s mean is the mean of their subject scores.',
              'Marks of papers said to be missed are left out, never counted as 0.',
              if (prevStat != null && prevStat.n > 0) '${c.ds.examTitle(before!)}: ${pc(prevStat.mean, digits: 1)} over ${students(prevStat.n)}.',
              if (moved != null && moved.n > 0) 'The same ${moved.n} students in both exams: ${signed(moved.mean, digits: 1)} points on average (${moved.up} up, ${moved.down} down).',
            ]),
          ),
          Figure(
            label: 'Students with marks',
            value: '$entered',
            note: [if (absentAll > 0) '$absentAll absent', if (scope.length - entered - absentAll > 0) '${scope.length - entered - absentAll} with none yet'].join(' · ').isEmpty ? 'of ${scope.length}' : 'of ${scope.length} · ${[if (absentAll > 0) '$absentAll absent', if (scope.length - entered - absentAll > 0) '${scope.length - entered - absentAll} with none yet'].join(' · ')}',
            fig: Fig('Students with marks', '$entered of ${scope.length}', [
              '$entered have at least one mark.',
              '$absentAll were absent from every paper (not counted as 0).',
              '${scope.length - entered - absentAll} have no mark at all yet.',
            ]),
          ),
          Figure(
            label: 'Marks missing',
            value: '$missing',
            color: missing > 0 ? v.bad : null,
            note: missing == 0 ? 'Every mark is in' : 'Papers with no mark and no absence',
            fig: Fig('Marks missing', '$missing', [
              'A paper a student should have sat, with no mark and not said to be absent.',
              'Until they are in, the means above are of the marks that are there.',
            ]),
          ),
          if (meanPoints != null && lines.isNotEmpty)
            Figure(
              label: 'Mean points',
              value: meanPoints.toStringAsFixed(1),
              note: 'Over ${lines.reduce((a, b) => a > b ? a : b)} subjects',
              fig: Fig('Mean points', meanPoints.toStringAsFixed(1), [
                'Each subject score has a grade, and each grade is worth points on the school\'s scale.',
                'A student\'s points are the sum over their subjects; this is the mean of ${students(points.length)}.',
              ]),
            )
          else if (topShare != null)
            Figure(label: 'In the top grade', value: '${(topShare * 100).round()}%', note: top!.label),
        ]),
        Block(
          title: 'Grades',
          about: 'How many students are in each grade${prev == null ? '' : ', and in the exam before'}.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StackRow(label: c.ds.examTitle(ex), sub: students(stat.n), parts: bandParts(v, g.scale, cr?.bands ?? g.bands)),
              if (prev != null && before != null)
                StackRow(label: c.ds.examTitle(before), sub: students((cr == null ? prev.stat.n : prev.classes[sel.cls]?.stat.n) ?? 0), parts: bandParts(v, prev.scale, (cr == null ? prev.bands : prev.classes[sel.cls]?.bands) ?? const {})),
              const SizedBox(height: 6),
              BandKey(g.scale),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _Next(env: env, g: g),
      ],
    );
  }
}

class _Next extends StatelessWidget {
  const _Next({required this.env, required this.g});
  final Env env;
  final dynamic g;
  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final gid = sel.grade!;
    final prevExam = c.lens.before(sel.exam!, gid);
    final att = attentionFor(c.ds, g, before: prevExam == null ? null : c.lens.grade(prevExam.id, gid), onlyClass: sel.cls);
    final n = att.total;
    if (n == 0) return const SizedBox.shrink();
    return Block(
      title: 'What to do next',
      about: 'Students who may need a conversation, by fixed rules.',
      child: Column(
        children: [
          for (final why in Why.values)
            if (att.count(why, cls: sel.cls) > 0)
              Item(
                icon: LucideIcons.userSearch,
                title: why.title,
                meta: '${students(att.count(why, cls: sel.cls))} · see the reason for each',
                chevron: true,
                onTap: () => env.open(PageTab.attention),
              ),
        ],
      ),
    );
  }
}

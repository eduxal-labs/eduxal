// School and grade: the mean in marks and in points, the change from the exam before and from the same exam last year, how the grades are
// spread, girls and boys, the classes side by side, and who sat, who was absent and what is missing.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../exams/results/grade_page.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart' show go;
import '../engine.dart';
import '../model.dart';
import '../series.dart';
import 'common.dart';
import 'env.dart';

class GradePart extends StatelessWidget {
  const GradePart(this.env, {super.key});
  final Env env;

  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final e = sel.exam, gid = sel.grade;
    if (e == null || gid == null) return const SizedBox.shrink();
    final g = c.lens.grade(e, gid);
    if (g == null) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('This exam has no marks for this grade.', tint: Tint.muted));
    final v = Viz.of(context);
    final ex = c.ds.exam(e)!;
    final beforeExam = c.lens.before(e, gid);
    final prev = beforeExam == null ? null : c.lens.grade(beforeExam.id, gid);
    final ly = c.lens.lastYear(e, gid);
    final moved = prev == null ? null : meanMoved(g, prev);
    final dPrev = prev == null || prev.stat.n == 0 ? null : g.stat.mean - prev.stat.mean;
    final dYear = ly == null || ly.grade.stat.n == 0 ? null : g.stat.mean - ly.grade.stat.mean;
    final points = [for (final s in g.students) if (s.hasMarks) s.points];
    final nSub = g.subjects.length;
    final topPts = g.scale.top()?.points;
    final classes = [for (final k in g.classes.values) if (c.reach.seesClass(k.cls.id) || c.reach.everything) k]..sort((a, b) => b.stat.mean.compareTo(a.stat.mean));
    final subjects = g.subjects.values.where((s) => s.grade.stat.n > 0).toList()..sort((a, b) => b.grade.stat.mean.compareTo(a.grade.stat.mean));
    final others = [for (final x in c.grades) if (x.id != gid && c.has(e, x.id)) x];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        if (c.reach.seesGrade(gid) || c.reach.everything)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => go<void>(context, ExamGradePage(exam: e, grade: gid)),
                icon: const Icon(LucideIcons.listOrdered, size: 18),
                label: const Text('Merit list'),
              ),
            ),
          ),
        FigureGrid([
          Figure(
            label: 'Mean',
            value: g.stat.n == 0 ? '—' : pc(g.stat.mean, digits: 1),
            change: dPrev,
            note: beforeExam == null ? (g.blend ? 'Worked out from other exams' : 'First exam with marks') : 'Since ${c.ds.examTitle(beforeExam)}',
            fig: Fig('Mean of ${g.grade.name}', pc(g.stat.mean, digits: 1), [
              'The mean of ${students(g.stat.n)}\'s means in ${c.ds.examTitle(ex)}.',
              if (prev != null && prev.stat.n > 0) '${c.ds.examTitle(beforeExam!)}: ${pc(prev.stat.mean, digits: 1)} over ${students(prev.stat.n)}.',
              if (moved != null && moved.n > 0) 'The same ${moved.n} students in both: ${signed(moved.mean, digits: 1)} points (${moved.up} up, ${moved.down} down).',
            ]),
          ),
          Figure(
            label: 'Mean points',
            value: points.isEmpty ? '—' : (points.reduce((a, b) => a + b) / points.length).toStringAsFixed(1),
            note: topPts == null ? 'Over ${plural(nSub, 'subject')}' : 'of ${topPts * nSub} over ${plural(nSub, 'subject')}',
            fig: Fig('Mean points', points.isEmpty ? '—' : (points.reduce((a, b) => a + b) / points.length).toStringAsFixed(1), [
              'Each subject score has a grade and each grade has points on the school\'s scale.',
              'A student\'s points are the sum over their subjects. Mean of ${students(points.length)}.',
            ]),
          ),
          Figure(
            label: 'Against last year',
            value: dYear == null ? '—' : signed(dYear, digits: 1),
            note: ly == null ? 'No exam of the same name last year' : '${pc(ly.grade.stat.mean, digits: 1)} in ${c.ds.examTitle(ly.exam)}',
            fig: ly == null ? null : Fig('Against last year', signed(dYear, digits: 1), ['This year: ${pc(g.stat.mean, digits: 1)} over ${students(g.stat.n)}.', 'Last year: ${pc(ly.grade.stat.mean, digits: 1)} over ${students(ly.grade.stat.n)}.', 'Different students: a guide only.']),
          ),
          Figure(
            label: 'Spread',
            value: g.stat.n == 0 ? '—' : '${(g.stat.iqr / 100).toStringAsFixed(0)} pts',
            note: g.stat.n == 0 ? null : 'The middle half lie between ${pc(g.stat.q1)} and ${pc(g.stat.q3)}',
            fig: Fig('Spread', '${(g.stat.iqr / 100).toStringAsFixed(1)} points', ['Lower quarter ${pc(g.stat.q1, digits: 1)}, middle ${pc(g.stat.median, digits: 1)}, upper quarter ${pc(g.stat.q3, digits: 1)}.', 'The lowest mean is ${pc(g.stat.min)} and the highest ${pc(g.stat.max)}.', 'A wide spread means very different students share one class.']),
          ),
        ]),
        Block(
          title: 'How the grades are spread',
          about: 'Students in each grade of ${g.grade.name}, against the exam before and the same exam last year.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StackRow(label: c.ds.examTitle(ex), sub: students(g.stat.n), parts: bandParts(v, g.scale, g.bands)),
              if (prev != null && beforeExam != null) StackRow(label: c.ds.examTitle(beforeExam), sub: students(prev.stat.n), parts: bandParts(v, prev.scale, prev.bands)),
              if (ly != null) StackRow(label: '${c.ds.examTitle(ly.exam)} last year', sub: students(ly.grade.stat.n), parts: bandParts(v, ly.grade.scale, ly.grade.bands)),
              const SizedBox(height: 6),
              BandKey(g.scale),
            ],
          ),
        ),
        Block(
          title: 'Girls and boys',
          about: 'Mean of each group. Small groups are not set against each other.',
          child: _Gender(g: g),
        ),
        if (classes.length > 1)
          Block(
            title: 'Classes side by side',
            about: 'Mean of each class' ' with a ◆ for where it was in the exam before. Tap a class to open it.',
            child: HBars(
              rows: [
                for (final k in classes)
                  BarRow(
                    k.cls.name,
                    k.stat.n == 0 ? null : k.stat.mean / 100,
                    sub: '${students(k.stat.n)}${k.place == null || k.stat.n < fewClass ? '' : ' · place ${k.place} of ${classes.where((x) => x.stat.n >= fewClass).length}'}',
                    note: k.stat.n == 0 ? '—' : pc(k.stat.mean, digits: 1),
                    before: prev?.classes[k.cls.id]?.stat.n == null || prev!.classes[k.cls.id]!.stat.n == 0 ? null : prev.classes[k.cls.id]!.stat.mean / 100,
                    onTap: () => env.open(PageTab.klass, cls: k.cls.id),
                  ),
              ],
              reference: g.stat.n == 0 ? null : g.stat.mean / 100,
              referenceLabel: 'Grade mean',
              beforeLabel: prev == null ? null : 'In ${c.ds.examTitle(beforeExam!)}',
              summary: 'Classes of ${g.grade.name}: ${classes.map((k) => '${k.cls.name} ${pc(k.stat.mean)}').join(', ')}.',
            ),
          ),
        Block(
          title: 'Spread in each class',
          about: 'The least and the most, the middle half and the middle student of the class\'s means.',
          child: Spread(
            rows: [
              if (g.stat.n > 0) SpreadRow(g.grade.name, g.stat.min / 100, g.stat.q1 / 100, g.stat.median / 100, g.stat.q3 / 100, g.stat.max / 100, g.stat.mean / 100, n: g.stat.n),
              for (final k in classes)
                if (k.stat.n > 0) SpreadRow(k.cls.name, k.stat.min / 100, k.stat.q1 / 100, k.stat.median / 100, k.stat.q3 / 100, k.stat.max / 100, k.stat.mean / 100, n: k.stat.n),
            ],
            summary: 'Spread of the means of ${g.grade.name} and its classes.',
          ),
        ),
        Block(
          title: 'Subjects, strongest first',
          about: 'Mean of each subject over the grade; the bar is the subject, the line the mean of all subjects.',
          child: HBars(
            rows: [
              for (final s in subjects)
                BarRow(
                  s.subject.name,
                  s.grade.stat.mean / 100,
                  sub: '${students(s.grade.stat.n)}${s.outOf != null && s.meanMarks != null ? ' · ${s.meanMarks!.toStringAsFixed(1)} of ${s.outOf} marks' : ''}',
                  note: pc(s.grade.stat.mean, digits: 1),
                  onTap: () => env.open(PageTab.subject, subject: s.subject.id),
                ),
            ],
            reference: g.stat.n == 0 ? null : g.stat.mean / 100,
            referenceLabel: 'All subjects',
            summary: 'Subjects of ${g.grade.name} from strongest to weakest: ${subjects.map((s) => '${s.subject.name} ${pc(s.grade.stat.mean)}').join(', ')}.',
          ),
        ),
        Block(
          title: g.blend ? 'Who has a mark, and what could not be worked out' : 'Who sat, who was absent, what is missing',
          about: g.blend ? 'A mark is left out when too little is there in the exams this one is made of. It is never counted as 0.' : 'Absent is never counted as 0 and missing marks are left out of every mean.',
          child: Column(
            children: [
              _Count('Students with marks', '${g.entered}'),
              if (!g.blend) _Count('Absent from every paper', '${g.absentAll}'),
              _Count(g.blend ? 'No mark at all' : 'No mark at all yet', '${g.noMarks}'),
              if (!g.blend) _Count('Papers said to be absent', '${g.absentPapers}'),
              _Count(g.blend ? 'Marks not worked out' : 'Marks missing', '${g.missingMarks}', warn: g.missingMarks > 0),
            ],
          ),
        ),
        if (others.isNotEmpty && c.reach.seesSchool(c.ds))
          Block(
            title: 'The other grades',
            about: 'Mean of each grade in the same exam.',
            child: HBars(
              rows: [
                for (final o in others)
                  if (c.lens.grade(e, o.id) case final r?)
                    BarRow(o.name, r.stat.n == 0 ? null : r.stat.mean / 100, sub: students(r.stat.n), onTap: () => env.to((s) => s.copy(grade: o.id, cls: null, subject: null, student: null))),
              ],
              summary: 'Mean of the other grades.',
            ),
          ),
      ],
    );
  }
}

/// A class with fewer students than this is not set against the others.
const fewClass = 8;

class _Gender extends StatelessWidget {
  const _Gender({required this.g});
  final GradeResult g;
  @override
  Widget build(BuildContext context) {
    final rows = <BarRow>[];
    if (g.girls.n > 0) rows.add(BarRow('Girls', g.girls.mean / 100, sub: students(g.girls.n), note: pc(g.girls.mean, digits: 1), color: Viz.of(context).main));
    if (g.boys.n > 0) rows.add(BarRow('Boys', g.boys.mean / 100, sub: students(g.boys.n), note: pc(g.boys.mean, digits: 1), color: Viz.of(context).other));
    if (rows.isEmpty) return const Text('No marks yet.');
    final gap = g.girls.n >= 10 && g.boys.n >= 10 ? g.girls.mean - g.boys.mean : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HBars(rows: rows, summary: 'Girls ${pc(g.girls.mean)} and boys ${pc(g.boys.mean)}.'),
        if (gap != null) Caption('${gap >= 0 ? 'Girls' : 'Boys'} are ${(gap.abs() / 100).toStringAsFixed(1)} points ahead.') else const Caption('Too few in one group to say which is ahead.'),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value, {this.warn = false});
  final String label, value;
  final bool warn;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Ex.text(size: 14, color: v.ink))),
          Text(value, style: Ex.text(size: 15, weight: FontWeight.w700, color: warn ? v.bad : v.ink)),
        ],
      ),
    );
  }
}

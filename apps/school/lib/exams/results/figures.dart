// What is shown above the merit list of a grade or a class: a strip of a few figures, how the grades are spread with the strongest and weakest
// subjects, and (on the All tab) the classes side by side. A person who sees only some subjects gets a line for each of them instead.
// All numbers come from analytics/cohort.dart, which reads the engine's result.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../analytics/cohort.dart';
import '../../analytics/dataset.dart';
import '../../analytics/merit.dart';
import '../../analytics/model.dart';
import '../../analytics/ui/common.dart' show Block, Caption, bandParts, showProof, students;
import '../../ui/charts.dart';

/// One small figure of the strip: the value large, its name under it; a tap says what it is made of.
class _Cell extends StatelessWidget {
  const _Cell(this.label, this.value, {this.note, this.fig, this.gradeSwatch});
  final String label;
  final String value;
  final String? note;
  final Fig? fig;

  /// The value is a grade, shown in this swatch.
  final int? gradeSwatch;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: gradeSwatch == null ? Text(value, maxLines: 1, style: Ex.heading(size: 22, color: v.ink)) : GradeChip(value, swatchNumber: gradeSwatch, fontSize: 20)),
          Text(label, maxLines: 2, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: v.muted)),
          if (note != null) Text(note!, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 11.5, color: v.muted, height: 1.3)),
        ],
      ),
    );
    if (fig == null) return ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: body);
    return Semantics(
      button: true,
      label: '$label $value',
      hint: 'Shows what this is made of',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showProof(context, title: label, figs: [fig!]),
        child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: body),
      ),
    );
  }
}

/// The strip: students, sat, mean, mean grade, pass rate, and the best student under it.
class FigureStrip extends StatelessWidget {
  const FigureStrip({super.key, required this.ds, required this.cohort, required this.best, this.list});
  final Dataset ds;
  final Cohort cohort;
  final MeritRow? best;
  final MeritList? list;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final c = cohort;
    final mean = c.stat.n == 0 ? '—' : pc(c.stat.mean, digits: 1);
    final cells = <Widget>[
      _Cell('Students', '${c.students.length}', fig: Fig('Students', '${c.students.length}', ['Students placed in ${c.cls?.cls.name ?? c.g.grade.name} now, and anyone who has a mark in this exam there.'])),
      _Cell(
        'Sat',
        '${c.sat}',
        note: c.students.length == c.sat ? null : '${c.students.length - c.sat} without marks',
        fig: Fig('Sat', '${c.sat}', [
          'Students with a mark in at least one subject: ${c.sat} of ${c.students.length}.',
          if (c.absent > 0) '${c.absent} papers were said to be absent.',
          if (c.missing > 0) '${c.missing} marks are not entered yet.',
        ]),
      ),
      _Cell('Mean', mean, fig: Fig('Mean', mean, ['The mean of the ${students(c.stat.n)}\'s means.', 'A student\'s mean is the mean of their subjects, each as a percent.'])),
      _Cell('Mean grade', c.meanBand?.label ?? '—', gradeSwatch: c.meanBand == null ? null : c.g.scale.swatchOf(c.meanBand!), fig: Fig('Mean grade', c.meanBand?.label ?? '—', ['The grade of the mean, $mean, on the scale of the curriculum.'])),
      _Cell(
        'Passed',
        c.passRate == null ? '—' : '${(c.passRate! * 100).round()}%',
        note: c.passRate == null ? null : '${c.passed} of ${c.ranked}',
        fig: Fig('Passed', c.passRate == null ? '—' : '${(c.passRate! * 100).round()}%', ['Students whose mean is ${pc(4000)} or more: ${c.passed} of ${c.ranked}.', 'The same pass line as the attention list.']),
      ),
    ];
    return Container(
      decoration: BoxDecoration(color: v.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: v.grid)),
      padding: const EdgeInsets.all(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final sc = MediaQuery.textScalerOf(context).scale(1);
              final per = box.maxWidth >= 560 * (sc > 1.3 ? 1.5 : 1) ? 5 : (box.maxWidth / sc >= 300 ? 3 : 2);
              final w = box.maxWidth / per;
              return Wrap(children: [for (final c in cells) SizedBox(width: w, child: c)]);
            },
          ),
          if (best != null && list != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
              child: Row(
                children: [
                  Icon(LucideIcons.trophy, size: 16, color: v.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: Ex.text(size: 13.5, color: v.muted),
                        children: [
                          const TextSpan(text: 'Best: '),
                          TextSpan(text: best!.student.name, style: Ex.text(size: 13.5, weight: FontWeight.w700, color: v.ink)),
                          TextSpan(text: ' · ${best!.className}${list!.comparable ? ' · ${meritNumber(best!.total)} of ${meritNumber(best!.possible)}' : ' · mean ${pc(best!.mean, digits: 1)}'}'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// How the grades are spread, with the strongest and the weakest subjects.
class SpreadBlock extends StatelessWidget {
  const SpreadBlock({super.key, required this.ds, required this.cohort});
  final Dataset ds;
  final Cohort cohort;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final c = cohort;
    final subs = subjectMeans(ds, c);
    final x = extremes(subs);
    Widget side(String title, List<SubjectMean> list, Color tone, bool stack) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Ex.text(size: 12.5, weight: FontWeight.w700, color: v.muted)),
          const SizedBox(height: 4),
          if (list.isEmpty) Text('—', style: Ex.text(size: 14, color: v.muted)),
          for (final s in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(s.name, style: Ex.text(size: 14, weight: FontWeight.w600, color: v.ink))),
                  const SizedBox(width: 6),
                  Text(pc(s.mean), style: Ex.text(size: 14, weight: FontWeight.w700, color: tone)),
                ],
              ),
            ),
        ],
      );

    return Block(
      title: 'How it went',
      top: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StackRow(label: 'Grades of the students', parts: bandParts(c.g.scale, c.bands)),
          if (subs.isNotEmpty) ...[
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, box) {
                final stack = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 330;
                final a = side('Strongest', x.strongest, v.good, stack), b = side('Weakest', x.weakest, v.bad, stack);
                if (stack) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, if (x.weakest.isNotEmpty) ...[const SizedBox(height: 10), b]]);
                return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), if (x.weakest.isNotEmpty) ...[const SizedBox(width: 16), Expanded(child: b)]]);
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// The classes of the grade side by side (the All tab).
class ClassesBlock extends StatelessWidget {
  const ClassesBlock({super.key, required this.ds, required this.lines, required this.ranks});
  final Dataset ds;
  final List<ClassLine> lines;
  final bool ranks;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    if (lines.length < 2) return const SizedBox.shrink();
    return Block(
      title: 'The classes side by side',
      top: 20,
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 640;
          Widget cells(ClassLine c) {
            final spread = c.spread == null ? '—' : '${(c.spread!.$1 / 100).round()}–${(c.spread!.$2 / 100).round()}%';
            final pass = c.passRate == null ? '—' : '${(c.passRate! * 100).round()}%';
            final best = c.best == null ? '—' : '${c.best!.name} ${pc(c.best!.mean)}';
            if (wide) {
              return Row(
                children: [
                  SizedBox(width: 100, child: Text(c.cls.name, style: Ex.text(size: 14, weight: FontWeight.w700, color: v.ink))),
                  SizedBox(width: 64, child: Text('${c.students}', style: Ex.text(size: 14, color: v.ink))),
                  Expanded(flex: 3, child: _MeanBar(mean: c.mean)),
                  SizedBox(width: 92, child: Text(spread, textAlign: TextAlign.right, style: Ex.text(size: 14, color: v.ink))),
                  SizedBox(width: 72, child: Text(pass, textAlign: TextAlign.right, style: Ex.text(size: 14, color: v.ink))),
                  Expanded(flex: 2, child: Padding(padding: const EdgeInsets.only(left: 16), child: Text(best, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14, color: v.ink)))),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(c.cls.name, style: Ex.text(size: 14.5, weight: FontWeight.w700, color: v.ink))),
                    Text('${c.students} students', style: Ex.text(size: 12.5, color: v.muted)),
                  ],
                ),
                const SizedBox(height: 4),
                _MeanBar(mean: c.mean),
                const SizedBox(height: 4),
                Text('Spread $spread · passed $pass${c.best == null ? '' : ' · best ${c.best!.name}'}', style: Ex.text(size: 12.5, color: v.muted, height: 1.35)),
              ],
            );
          }

          Widget head(String t, {double? w, int flex = 0, TextAlign align = TextAlign.left}) {
            final text = Text(t, textAlign: align, style: Ex.text(size: 12, weight: FontWeight.w700, color: v.muted));
            return w != null ? SizedBox(width: w, child: text) : Expanded(flex: flex, child: Padding(padding: EdgeInsets.only(left: flex == 2 ? 16 : 0), child: text));
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [head('Class', w: 100), head('Students', w: 64), head('Mean', flex: 3), head('Spread', w: 92, align: TextAlign.right), head('Passed', w: 72, align: TextAlign.right), head('Best subject', flex: 2)]),
                ),
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0 || wide) Container(height: 1, color: v.grid),
                Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: cells(lines[i])),
              ],
              Caption('Spread is the lowest and the highest mean in the class.${ranks ? ' Best first.' : ''}'),
            ],
          );
        },
      ),
    );
  }
}

class _MeanBar extends StatelessWidget {
  const _MeanBar({required this.mean});
  final double? mean;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final p = mean == null ? 0.0 : (mean! / 10000).clamp(0.0, 1.0);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Stack(
              children: [
                Container(height: 10, color: v.track),
                FractionallySizedBox(widthFactor: p, child: Container(height: 10, color: v.main)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(width: 54 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6), child: Text(mean == null ? '—' : pc(mean, digits: 1), textAlign: TextAlign.right, style: Ex.text(size: 14, weight: FontWeight.w700, color: v.ink))),
      ],
    );
  }
}

/// What a subject teacher sees instead of the figures: one line for each of their subjects in the class.
class SubjectLinesBlock extends StatelessWidget {
  const SubjectLinesBlock({super.key, required this.lines, required this.whole});
  final List<SubjectLine> lines;
  final bool whole;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Block(
      title: lines.length == 1 ? 'Your subject' : 'Your subjects',
      top: 0,
      about: 'Only the subjects you teach in this class are shown, with no totals or positions.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) Container(margin: const EdgeInsets.symmetric(vertical: 8), height: 1, color: v.grid),
            Text(lines[i].name, style: Ex.text(size: 15, weight: FontWeight.w700, color: v.ink)),
            const SizedBox(height: 2),
            Text(
              '${lines[i].entered} of ${lines[i].taken} have a mark${lines[i].absent > 0 ? ' · ${lines[i].absent} absent' : ''}'
              '${lines[i].mean == null ? '' : ' · mean ${pc(lines[i].mean, digits: 1)}'}'
              '${lines[i].passRate == null ? '' : ' · passed ${(lines[i].passRate! * 100).round()}%'}'
              '${lines[i].best == null ? '' : ' · best ${pc(lines[i].best)}'}',
              style: Ex.text(size: 13.5, color: v.muted, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

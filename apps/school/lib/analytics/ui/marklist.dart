// The full mark list of a class: students by subjects, with total, mean, grade, points, position and change; sorted by any column; a band's
// colour is always written as its letter too. A teacher who sees only some subjects gets only those columns: no total, no mean, no position.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../dataset.dart';
import '../engine.dart';
import '../model.dart';
import 'common.dart';

/// One student's row of the list, ready to show, sort and print.
class MarkRow {
  MarkRow(this.s, this.change);
  final StudentExam s;

  /// Hundredths since the exam before, or null.
  final int? change;
}

enum MarkCol { name, total, mean, grade, points, position, change }

/// The rows of a class for the list, in the order of position; [change] is each student's change since the exam before.
List<MarkRow> markRows(ClassResult cr, Map<String, int> change) => [for (final s in cr.students) MarkRow(s, change[s.student.id])];

class MarkList extends StatefulWidget {
  const MarkList({super.key, required this.rows, required this.subjects, required this.ds, required this.scale, required this.whole, this.onStudent, this.ranks = true});
  final List<MarkRow> rows;

  /// Subject ids in the order of the columns.
  final List<String> subjects;
  final Dataset ds;
  final Scale scale;

  /// The whole class is seen: total, mean, grade, points, position and change are shown.
  final bool whole;
  final bool ranks;
  final void Function(String student)? onStudent;

  @override
  State<MarkList> createState() => _MarkListState();
}

class _MarkListState extends State<MarkList> {
  Object _by = MarkCol.position;
  bool _desc = false;

  static const _position = 'position';

  List<MarkRow> get _sorted {
    final r = [...widget.rows];
    int cmp(num? a, num? b) => a == null && b == null ? 0 : a == null ? 1 : b == null ? -1 : a.compareTo(b);
    int Function(MarkRow, MarkRow) f = switch (_by) {
      MarkCol.name => (a, b) => a.s.student.name.compareTo(b.s.student.name),
      MarkCol.total => (a, b) => cmp(b.s.total, a.s.total),
      MarkCol.mean => (a, b) => cmp(b.s.mean, a.s.mean),
      MarkCol.grade => (a, b) => cmp(b.s.mean, a.s.mean),
      MarkCol.points => (a, b) => cmp(b.s.points, a.s.points),
      MarkCol.change => (a, b) => cmp(b.change, a.change),
      String id when id != _position => (a, b) => cmp(b.s.lines[id]?.score, a.s.lines[id]?.score),
      _ => (a, b) => cmp(a.s.rank ?? a.s.gradeRank, b.s.rank ?? b.s.gradeRank) != 0 ? cmp(a.s.rank, b.s.rank) : cmp(b.s.mean, a.s.mean),
    };
    r.sort(f);
    return _desc ? r.reversed.toList() : r;
  }

  void _sort(Object by) => setState(() {
    if (_by == by) {
      _desc = !_desc;
    } else {
      _by = by;
      _desc = false;
    }
  });

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final scale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2.0).scale(1);
    final k = scale > 1 ? 1 + (scale - 1) * 0.9 : 1.0;
    final rowH = 52.0 * k;
    final cw = 70.0 * k;
    final nameW = 150.0 * (scale > 1.4 ? 1.3 : 1.0);
    final names = {for (final s in widget.subjects) s: widget.ds.subject(s)?.name ?? ''};
    final cols = <(Object, String, double)>[
      for (final s in widget.subjects) (s, names[s]!, cw + 16),
      if (widget.whole) ...[
        (MarkCol.total, 'Total', cw),
        (MarkCol.mean, 'Mean', cw),
        (MarkCol.grade, 'Grade', cw),
        (MarkCol.points, 'Points', cw),
        if (widget.ranks) (MarkCol.position, 'Position', cw + 14),
        (MarkCol.change, 'Change', cw + 4),
      ],
    ];
    final rows = _sorted;
    final sorted = _by;
    Widget head(Object key, String label, double w, {bool left = false}) {
      final on = sorted == key;
      return SizedBox(
        width: w,
        height: 56 * k,
        child: InkWell(
          onTap: () => _sort(key),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: left ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: left ? TextAlign.left : TextAlign.center, style: Ex.text(size: 11.5, weight: FontWeight.w700, color: on ? v.ink : v.muted)),
                if (on) Icon(_desc ? LucideIcons.arrowDown : LucideIcons.arrowUp, size: 13, color: v.ink),
              ],
            ),
          ),
        ),
      );
    }

    Widget cell(Widget child, double w, {Color? bg}) => Container(
      width: w,
      height: rowH,
      margin: const EdgeInsets.symmetric(horizontal: 0),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, border: Border(bottom: BorderSide(color: v.grid))),
      child: child,
    );

    Widget scoreCell(StudentExam s, String subject, double w) {
      final l = s.lines[subject];
      if (l == null) {
        final miss = s.misses.where((m) => m.subject == subject).toList();
        return cell(Text(miss.isEmpty ? '' : (miss.every((m) => m.absent) ? 'abs' : 'none'), style: Ex.text(size: 12, color: v.muted, weight: FontWeight.w600)), w);
      }
      final bands = widget.scale.ordered(subject);
      final i = bands.indexWhere((b) => b.id == l.band?.id);
      final bg = i < 0 ? null : v.band(i, bands.length).withValues(alpha: 0.2);
      return cell(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text((l.score / 100).toStringAsFixed(0), style: Ex.text(size: 14, weight: FontWeight.w700, color: v.ink)),
            if (l.band != null) Text(l.band!.label, style: Ex.text(size: 11, weight: FontWeight.w700, color: v.muted)),
          ],
        ),
        w,
        bg: bg,
      );
    }

    final scaleBands = widget.scale.ordered();
    return Semantics(
      container: true,
      label: 'Mark list of ${rows.length} students',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: nameW,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                head(MarkCol.name, 'Student', nameW, left: true),
                for (final r in rows)
                  InkWell(
                    onTap: widget.onStudent == null || !widget.whole ? null : () => widget.onStudent!(r.s.student.id),
                    child: Container(
                      height: rowH,
                      padding: const EdgeInsets.only(right: 6),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: v.grid))),
                      child: Text(r.s.student.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: v.ink)),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [for (final c in cols) head(c.$1, c.$2, c.$3)]),
                  for (final r in rows)
                    Row(
                      children: [
                        for (final c in cols)
                          switch (c.$1) {
                            final String id => scoreCell(r.s, id, c.$3),
                            MarkCol.total => cell(Text(r.s.hasMarks ? (r.s.total / 100).toStringAsFixed(0) : '', style: Ex.text(size: 14, weight: FontWeight.w600, color: v.ink)), c.$3),
                            MarkCol.mean => cell(Text(r.s.mean == null ? '' : pc(r.s.mean, digits: 1), style: Ex.text(size: 14, weight: FontWeight.w700, color: v.ink)), c.$3),
                            MarkCol.grade => () {
                              final b = r.s.band;
                              final i = scaleBands.indexWhere((x) => x.id == b?.id);
                              final col = i < 0 ? null : v.band(i, scaleBands.length);
                              return cell(
                                b == null
                                    ? const SizedBox.shrink()
                                    : Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(6)),
                                        child: Text(b.label, maxLines: 1, style: Ex.text(size: 13, weight: FontWeight.w800, color: col == null ? v.ink : v.on(col))),
                                      ),
                                c.$3,
                              );
                            }(),
                            MarkCol.points => cell(Text(r.s.hasMarks ? '${r.s.points}' : '', style: Ex.text(size: 14, color: v.ink)), c.$3),
                            MarkCol.position => cell(Text(r.s.rank == null ? '' : '${r.s.rank} of ${r.s.cohort}', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: v.ink)), c.$3),
                            MarkCol.change => cell(Text(r.change == null ? '' : arrow(r.change, digits: 0), style: Ex.text(size: 13, weight: FontWeight.w700, color: changeColor(v, r.change))), c.$3),
                            _ => cell(const SizedBox.shrink(), c.$3),
                          },
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

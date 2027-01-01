// The merit list as a table: position and name on the left stay in view while the subjects scroll sideways; the head stays on top while the
// students scroll. Rows are built only when they come into view, so 600 students and 14 subjects scroll as smoothly as 20.
// The sums are not here (analytics/merit.dart makes them); this only draws them, the same as the PDF does.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../analytics/merit.dart';
import '../../ui/charts.dart';

class MeritTable extends StatefulWidget {
  const MeritTable({super.key, required this.list, required this.view, required this.onOrder, this.grades = false, this.mean = false, this.classes = false});
  final MeritList list;
  final MeritView view;
  final ValueChanged<MeritOrder> onOrder;

  /// Write the grade of each subject under its mark.
  final bool grades;

  /// A column with the mean.
  final bool mean;

  /// A line with the class under each name (the All tab).
  final bool classes;

  @override
  State<MeritTable> createState() => _MeritTableState();
}

class _MeritTableState extends State<MeritTable> {
  final _h = ScrollController();
  final _v = ScrollController();

  @override
  void dispose() {
    _h.dispose();
    _v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final l = widget.list;
    final lines = widget.view.lines;
    final mq = MediaQuery.of(context);
    final scale = mq.textScaler.clamp(maxScaleFactor: 2.0).scale(1);
    final k = scale > 1 ? 1 + (scale - 1) * 0.9 : 1.0;
    final rowH = 50.0 * k, headH = 56.0 * k;
    final showPos = l.whole && l.ranks;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth.isFinite ? box.maxWidth : mq.size.width;
        final posW = showPos ? 40.0 * k : 0.0;
        var nameW = (isWide(context) ? 210.0 : 148.0) * (scale > 1.4 ? 1.25 : 1.0);
        // the name never takes more than half of the room, so some subjects always show beside it
        nameW = nameW.clamp(96.0, (width * 0.5 - posW).clamp(96.0, 400.0));
        final frozenW = posW + nameW;
        final cw = (widget.grades ? 66.0 : 56.0) * k;
        final cols = <_Col>[
          for (final c in l.cols) _Col(c.id, c.code, c.percent ? '%' : '/${c.outOf}', c.name, cw, MeritOrder.of(c.id)),
          if (l.whole) _Col('total', 'Total', l.comparable && l.possible != null ? '/${meritNumber(l.possible)}' : '', 'Total', (l.comparable ? 62.0 : 78.0) * k, l.ranks && l.comparable ? const MeritOrder.total() : null),
          if (l.whole && widget.mean) _Col('mean', 'Mean', '%', 'Mean', 62.0 * k, l.ranks && !l.comparable ? const MeritOrder.total() : null),
          if (l.whole) _Col('grade', 'Grade', '', 'Grade', 58.0 * k, l.ranks ? null : const MeritOrder.grade()),
        ];
        final colsW = cols.fold<double>(0, (a, c) => a + c.width);
        final total = frozenW + colsW;
        final cap = isWide(context) ? (mq.size.height * 0.72).clamp(420.0, 760.0) : (mq.size.height * 0.68).clamp(360.0, 640.0);
        final listH = (lines.length * rowH).clamp(rowH, cap - headH);
        final order = widget.view.order;
        final frozenHead = _Frozen(_h, frozenW, _head(v, posW, nameW, showPos, headH, order));
        return Semantics(
          container: true,
          label: 'Merit list',
          child: Container(
            decoration: BoxDecoration(color: v.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: v.grid)),
            clipBehavior: Clip.antiAlias,
            child: Scrollbar(
              controller: _h,
              thumbVisibility: isWide(context) && total > width,
              child: SingleChildScrollView(
                controller: _h,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: total < width ? width : total,
                  child: Column(
                    children: [
                      SizedBox(
                        height: headH,
                        child: Stack(
                          children: [
                            Row(
                              children: [
                                SizedBox(width: frozenW),
                                for (final c in cols) _headCell(v, c, headH, order),
                              ],
                            ),
                            Positioned(left: 0, top: 0, bottom: 0, width: frozenW, child: frozenHead),
                          ],
                        ),
                      ),
                      Container(height: 1, color: v.grid),
                      SizedBox(
                        height: listH,
                        child: lines.isEmpty
                            ? Center(child: Text('Nobody matches.', style: Ex.text(size: 14, color: v.muted)))
                            : ListView.builder(
                                controller: _v,
                                itemExtent: rowH,
                                itemCount: lines.length,
                                itemBuilder: (context, i) => _row(context, v, lines[i], i, cols, frozenW, posW, nameW, showPos, rowH),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _head(Viz v, double posW, double nameW, bool showPos, double h, MeritOrder order) {
    final on = order.by == MeritBy.name;
    return Material(
      color: v.surface,
      child: InkWell(
        onTap: () => widget.onOrder(const MeritOrder.name()),
        child: Row(
          children: [
            if (showPos) SizedBox(width: posW, child: Center(child: Text('Pos', style: Ex.text(size: 11.5, weight: FontWeight.w700, color: v.muted)))),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: showPos ? 0 : 12, right: 6),
                child: Text('Student', style: Ex.text(size: 12, weight: FontWeight.w700, color: on ? v.ink : v.muted)),
              ),
            ),
            Container(width: 1, height: h * 0.6, color: v.grid),
          ],
        ),
      ),
    );
  }

  Widget _headCell(Viz v, _Col c, double h, MeritOrder order) {
    final order0 = c.order;
    final on = order0 != null && order0 == order;
    final cell = Container(
      width: c.width,
      height: h,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      color: on ? v.scale(0.12) : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(c.code, maxLines: 1, overflow: TextOverflow.clip, style: Ex.text(size: 12, weight: FontWeight.w700, color: on ? v.ink : v.muted)),
          if (c.sub.isNotEmpty) Text(c.sub, maxLines: 1, style: Ex.text(size: 10.5, color: v.muted)),
          if (on) Container(margin: const EdgeInsets.only(top: 2), height: 2, width: 18, color: v.main),
        ],
      ),
    );
    final tip = c.full == c.code ? c.full : '${c.code}: ${c.full}';
    if (order0 == null) return Tooltip(message: tip, child: cell);
    return Semantics(
      button: true,
      selected: on,
      label: 'Order by ${c.full}',
      excludeSemantics: true,
      child: Tooltip(
        message: tip,
        child: InkWell(onTap: () => widget.onOrder(order0), child: cell),
      ),
    );
  }

  Widget _row(BuildContext context, Viz v, MeritLine line, int i, List<_Col> cols, double frozenW, double posW, double nameW, bool showPos, double rowH) {
    final r = line.row;
    final l = widget.list;
    final band = l.g.scale.ordered();
    Widget gradeChip(String label) {
      final at = band.indexWhere((b) => b.label == label);
      final color = at < 0 ? v.track : v.band(at, band.length);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
        child: Text(label, style: Ex.text(size: 12.5, weight: FontWeight.w700, color: at < 0 ? v.ink : v.on(color))),
      );
    }

    final bg = i.isOdd ? v.scale(0.04) : v.surface;
    final cells = <Widget>[];
    for (final c in cols) {
      Widget child;
      switch (c.id) {
        case 'total':
          child = r.total == null
              ? _dash(v)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(meritNumber(r.total), style: Ex.text(size: 14.5, weight: FontWeight.w700, color: v.ink)),
                    if (!l.comparable) Text('/${meritNumber(r.possible)}', style: Ex.text(size: 10.5, color: v.muted)),
                  ],
                );
        case 'mean':
          child = r.mean == null ? _dash(v) : Text((r.mean! / 100).toStringAsFixed(1), style: Ex.text(size: 14, color: v.ink));
        case 'grade':
          child = r.grade == null ? _dash(v) : gradeChip(r.grade!);
        default:
          child = _cell(v, r.cells[c.id] ?? MeritCell.empty);
      }
      cells.add(Container(width: c.width, alignment: Alignment.center, child: child));
    }
    final who = Semantics(
      container: true,
      label: '${showPos && line.position != null ? 'Position ${line.position}, ' : ''}${r.student.name}',
      child: Container(
        decoration: BoxDecoration(color: bg, border: Border(right: BorderSide(color: v.grid))),
        child: Row(
          children: [
            if (showPos)
              SizedBox(
                width: posW,
                child: Center(child: Text(line.position == null ? '' : '${line.position}', style: Ex.text(size: 14, weight: FontWeight.w700, color: (line.position ?? 99) <= 3 ? v.ink : v.muted))),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: showPos ? 0 : 12, right: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.student.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14, weight: FontWeight.w600, color: v.ink)),
                    Text(widget.classes ? '${r.student.number} · ${r.className}' : '${r.student.number}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 11.5, color: v.muted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Container(
      color: bg,
      child: Stack(
        children: [
          Row(children: [SizedBox(width: frozenW), ...cells]),
          Positioned(left: 0, top: 0, bottom: 0, width: frozenW, child: _Frozen(_h, frozenW, who)),
        ],
      ),
    );
  }

  Widget _dash(Viz v) => Text('—', style: Ex.text(size: 14, color: v.muted));

  Widget _cell(Viz v, MeritCell c) {
    switch (c.state) {
      case CellState.none:
        return const SizedBox.shrink();
      case CellState.absent:
        return Semantics(label: 'Absent', excludeSemantics: true, child: Text('AB', style: Ex.text(size: 13, weight: FontWeight.w700, color: v.other)));
      case CellState.missing:
        return Semantics(label: 'No mark yet', excludeSemantics: true, child: _dash(v));
      case CellState.mark:
        final text = '${meritNumber(c.value)}${c.partial ? '*' : ''}';
        if (!widget.grades || c.label == null) return Text(text, style: Ex.text(size: 14.5, weight: FontWeight.w600, color: v.ink));
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(text, style: Ex.text(size: 14.5, weight: FontWeight.w600, color: v.ink)),
            Text(c.label!, style: Ex.text(size: 11, weight: FontWeight.w600, color: v.muted)),
          ],
        );
    }
  }
}

class _Col {
  const _Col(this.id, this.code, this.sub, this.full, this.width, this.order);
  final String id;
  final String code;

  /// The maximum, or % for a percent column.
  final String sub;
  final String full;
  final double width;
  final MeritOrder? order;
}

/// A cell that keeps its place on the left while the table is scrolled sideways: it is moved by the scroll, and covers what passes under it.
class _Frozen extends StatelessWidget {
  const _Frozen(this.controller, this.width, this.child);
  final ScrollController controller;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return AnimatedBuilder(
      animation: controller,
      child: SizedBox(width: width, child: child),
      builder: (context, child) {
        final at = controller.hasClients ? controller.offset : 0.0;
        return Transform.translate(
          offset: Offset(at, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(color: v.surface, boxShadow: at > 1 ? const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(2, 0))] : null),
            child: child,
          ),
        );
      },
    );
  }
}

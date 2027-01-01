// A table to type results into: students down, papers across (or one paper, or one student). One cell is being typed in at a time; Enter goes down,
// Tab and Right go along, the arrows move, "a" is absent, an empty cell is no result. The name column stays while the marks scroll. Cells the person
// may not change are grey. Long press (or the small dot) tells who entered a mark and when.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';
import 'exam_data.dart';

class GridCol {
  const GridCol(this.id, this.head, this.marks);
  final String id;
  final String head;
  final int marks;
}

class GridRow {
  const GridRow(this.id, this.name, this.meta, {this.max});
  final String id;
  final String name;
  final String meta;

  /// The most marks a cell of this row can have, when it differs from its column's (a student's row of papers).
  final int? max;
}

/// What typing in a cell means: absent for "a" or "abs", a whole number, or empty. Null when it is none of these.
CellEdit? readCell(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return const CellEdit();
  if (t == 'a' || t == 'abs' || t == 'absent') return const CellEdit(absent: true);
  final n = int.tryParse(t);
  return n == null || n < 0 ? null : CellEdit(score: n);
}

class EntryGrid extends StatefulWidget {
  const EntryGrid({
    super.key,
    required this.rows,
    required this.cols,
    required this.cell,
    required this.keyOf,
    required this.editable,
    required this.onEdit,
    this.onInfo,
    this.corner = 'Student',
  });
  final List<GridRow> rows;
  final List<GridCol> cols;

  /// What a cell shows now: the saved value with the person's change on it.
  final ({CellEdit value, bool changed, bool saved}) Function(GridRow row, GridCol col) cell;
  final String Function(GridRow row, GridCol col) keyOf;
  final bool Function(GridRow row, GridCol col) editable;

  /// A cell was typed in: its key and the change (empty = take the result away), or null to put back what is saved.
  final void Function(String key, CellEdit? edit) onEdit;
  final void Function(String key, GridRow row, GridCol col)? onInfo;
  final String corner;

  @override
  State<EntryGrid> createState() => EntryGridState();
}

class EntryGridState extends State<EntryGrid> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _hold = FocusNode(debugLabel: 'grid');
  int? _r;
  int? _c;

  /// The cell being typed in, for tests.
  (int, int)? get active => _r == null ? null : (_r!, _c!);

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _hold.dispose();
    super.dispose();
  }

  /// Leave the cell being typed in, keeping what was typed (before saving, or changing what is shown).
  void leave() {
    if (_r == null) return;
    if (_commit()) {
      _r = _c = null;
      if (mounted) setState(() {});
    }
  }

  String _show(CellEdit v) => v.absent ? 'A' : (v.score?.toString() ?? '');

  /// Leave the cell being typed in, keeping what was typed when it is a mark. Returns false (and says why) when it is not one.
  bool _commit() {
    final r = _r, c = _c;
    if (r == null || c == null || r >= widget.rows.length || c >= widget.cols.length) return true;
    final row = widget.rows[r], col = widget.cols[c];
    final v = readCell(_text.text);
    if (v == null) {
      toast('Type a mark, or A for absent.', bad: true);
      return false;
    }
    final limit = row.max ?? col.marks;
    if (v.score != null && v.score! > limit) {
      toast('${row.max == null ? col.head : row.name} is out of $limit.', bad: true);
      return false;
    }
    final now = widget.cell(row, col);
    final key = widget.keyOf(row, col);
    if (v != now.value) widget.onEdit(key, v);
    return true;
  }

  void _open(int r, int c) {
    if (r < 0 || c < 0 || r >= widget.rows.length || c >= widget.cols.length) return;
    if (_r == r && _c == c) return;
    if (!_commit()) return;
    final row = widget.rows[r], col = widget.cols[c];
    if (!widget.editable(row, col)) {
      setState(() => _r = _c = null);
      return;
    }
    setState(() {
      _r = r;
      _c = c;
      _text.text = _show(widget.cell(row, col).value);
      _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    });
    _focus.requestFocus();
  }

  /// The next cell in a direction that may be typed in.
  void _move(int dr, int dc) {
    var r = (_r ?? 0) + dr, c = (_c ?? 0) + dc;
    while (r >= 0 && c >= 0 && r < widget.rows.length && c < widget.cols.length) {
      if (widget.editable(widget.rows[r], widget.cols[c])) return _open(r, c);
      r += dr;
      c += dc;
      if (dr == 0 && dc == 0) break;
    }
    // nothing further: stay, but keep what was typed
    _commit();
  }

  /// Move to the next student, or past the last, leave typing.
  void _enter() {
    if (!_commit()) return;
    final r = _r!, c = _c!;
    var n = r + 1;
    while (n < widget.rows.length && !widget.editable(widget.rows[n], widget.cols[c])) {
      n++;
    }
    if (n < widget.rows.length) {
      _r = null;
      _open(n, c);
    } else {
      setState(() => _r = _c = null);
      _focus.unfocus();
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent || _r == null) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowDown) {
      _move(1, 0);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowUp) {
      _move(-1, 0);
      return KeyEventResult.handled;
    }
    final sel = _text.selection;
    final atStart = !sel.isValid || (sel.start == 0 && sel.end == 0) || (sel.start == 0 && sel.end == _text.text.length);
    final atEnd = !sel.isValid || (sel.end == _text.text.length && sel.start == sel.end) || (sel.start == 0 && sel.end == _text.text.length);
    if (k == LogicalKeyboardKey.arrowRight && atEnd) {
      _move(0, 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft && atStart) {
      _move(0, -1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.tab) {
      _move(0, HardwareKeyboard.instance.isShiftPressed ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape) {
      setState(() => _r = _c = null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) => _grid(context, box.maxWidth));

  Widget _grid(BuildContext context, double room) {
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final ts = MediaQuery.textScalerOf(context);
    final rowH = (ts.scale(13.5) * 1.4 * 2 + ts.scale(11.5) * 1.4 + 16).clamp(60.0, 400.0);
    final nameW = (118 * scale.clamp(1.0, 1.7)).toDouble();
    // a table of one or two columns (one subject of a class) spreads over the room it has, so that a mark is a big target; more columns scroll sideways
    final base = (100 * scale.clamp(1.0, 1.7)).toDouble();
    final spread = widget.cols.length <= 2 && room.isFinite ? ((room - nameW - 2) / widget.cols.length).clamp(base, widget.cols.length == 1 ? 260.0 : 200.0).toDouble() : base;
    final colW = spread;
    final headH = (ts.scale(12) * 1.4 * 2 + ts.scale(11.5) * 1.4 + 16).clamp(66.0, 400.0);
    final cols = widget.cols;
    Widget head(GridCol c) => Container(
      width: colW,
      height: headH,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(c.head, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12, weight: FontWeight.w600)),
          if (c.marks > 0) Text('out of ${c.marks}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 11.5, color: kMuted)),
        ],
      ),
    );
    Widget nameCell(GridRow r) => Container(
      width: nameW,
      height: rowH,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5, weight: FontWeight.w600)),
          if (r.meta.isNotEmpty) Text(r.meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 11.5, color: kMuted)),
        ],
      ),
    );
    Widget cellBox(int ri, int ci) {
      final row = widget.rows[ri], col = cols[ci];
      final info = widget.cell(row, col);
      final ok = widget.editable(row, col);
      final key = widget.keyOf(row, col);
      final isActive = _r == ri && _c == ci;
      final shown = _show(info.value);
      final Widget inner = isActive
          ? Focus(
              onKeyEvent: _key,
              child: ExTextField(
                key: ValueKey('cell-$ri-$ci'),
                controller: _text,
                focusNode: _focus,
                autofocus: true,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9aAbBsSeEnNtT]')), LengthLimitingTextInputFormatter(6)],
                onSubmitted: (_) => _enter(),
                onTapOutside: (_) {},
                style: Ex.text(size: 15, weight: FontWeight.w700),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Ex.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Ex.ink, width: 1.5)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Ex.ink, width: 1.5)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Ex.ink, width: 1.5)),
                ),
              ),
            )
          : Center(
              child: Text(
                shown.isEmpty ? (ok ? '' : '·') : shown,
                style: Ex.text(size: 15, weight: info.changed ? FontWeight.w800 : FontWeight.w600, color: !ok ? Ex.faint : (info.value.absent ? kMuted : Ex.ink)),
              ),
            );
      return Semantics(
        label: '${row.name}, ${col.head}, ${shown.isEmpty ? 'no result' : (info.value.absent ? 'absent' : shown)}',
        button: ok,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ok ? () => _open(ri, ci) : null,
          onLongPress: widget.onInfo == null ? null : () => widget.onInfo!(key, row, col),
          child: Container(
            width: colW,
            height: rowH,
            padding: isActive ? const EdgeInsets.all(5) : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: isActive ? null : (info.changed ? Ex.amberSoft : (ok ? null : Ex.paper2)),
              border: const Border(top: BorderSide(color: kLine), left: BorderSide(color: kLine)),
            ),
            child: inner,
          ),
        ),
      );
    }

    final card = Focus(
      focusNode: _hold,
      skipTraversal: true,
      child: Container(
        decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: nameW,
                  height: headH,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.centerLeft,
                  child: Text(widget.corner, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: kMuted)),
                ),
                for (final r in widget.rows) nameCell(r),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [for (final c in cols) head(c)]),
                    for (var ri = 0; ri < widget.rows.length; ri++) Row(children: [for (var ci = 0; ci < cols.length; ci++) cellBox(ri, ci)]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    // one or two columns on a wide screen: the table is as wide as its columns, not the page
    return widget.cols.length <= 2 && room.isFinite && room > nameW + colW * widget.cols.length + 40 ? Align(alignment: Alignment.topLeft, child: SizedBox(width: nameW + colW * widget.cols.length + 2, child: card)) : card;
  }
}

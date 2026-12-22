// Small pieces the Classes screens share: a desktop table with column headings (phones get
// stacked rows instead), a scanned-paper placeholder and a labelled form field.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';

/// A column: heading and flex (or fixed width when `width` is set).
class Col {
  const Col(this.label, {this.flex = 1, this.width});
  final String label;
  final int flex;
  final double? width;
}

/// A titled desktop table in a white card. Rows are lists of cells (String or Widget).
class TableCard extends StatelessWidget {
  const TableCard({super.key, required this.title, required this.cols, required this.rows, this.onTap, this.empty, this.top = 22, this.trailing});
  final String title;
  final List<Col> cols;
  final List<List<Object?>> rows;
  final void Function(int index)? onTap;
  final String? empty;
  final double top;
  final Widget? trailing;

  Widget _cell(Col c, Widget child) => c.width != null ? SizedBox(width: c.width, child: child) : Expanded(flex: c.flex, child: child);

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty && empty == null) return const SizedBox.shrink();
    final head = Ex.text(size: 12, weight: FontWeight.w700, color: kMuted).copyWith(letterSpacing: 0.72);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [Expanded(child: GroupTitle(title)), ?trailing]),
            ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: const Color(0xFFF6F5EF),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(children: [for (final c in cols) _cell(c, Text(c.label.toUpperCase(), style: head, overflow: TextOverflow.ellipsis))]),
                ),
                if (rows.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(empty!, style: Ex.text(size: 14, color: kMuted))),
                for (var i = 0; i < rows.length; i++)
                  Material(
                    color: Ex.white,
                    child: InkWell(
                      onTap: onTap == null ? null : () => onTap!(i),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
                        child: Row(
                          children: [
                            for (var j = 0; j < cols.length; j++)
                              _cell(
                                cols[j],
                                Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: switch (j < rows[i].length ? rows[i][j] : null) {
                                    final Widget w => Align(alignment: Alignment.centerLeft, child: w),
                                    final Object? v => Text('${v ?? ''}', style: Ex.text(size: 14, weight: j == 0 ? FontWeight.w600 : FontWeight.w400, color: j == 0 ? Ex.ink : kBody)),
                                  },
                                ),
                              ),
                          ],
                        ),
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

/// Where the scanned answer would show: ruled paper with the question line on top.
class PaperBox extends StatelessWidget {
  const PaperBox({super.key, required this.question, this.lines = const [], this.placeholder});
  final String question;
  final List<String> lines;
  final String? placeholder;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Ex.white,
        border: Border.all(color: const Color(0xFFDAD7CD)),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [BoxShadow(color: Color(0xFFECE9E0), offset: Offset(0, 2))],
      ),
      child: CustomPaint(
        painter: _Ruled(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 38, child: Align(alignment: Alignment.bottomLeft, child: Text(question, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'serif', fontSize: 16, color: Color(0xFF22252E))))),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 114),
                child: lines.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: 14, left: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.image_outlined, color: Ex.faint),
                            const SizedBox(width: 10),
                            Expanded(child: Text(placeholder ?? 'The scanned answer shows here.', style: Ex.text(size: 14, color: kMuted, height: 1.4))),
                          ],
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [for (final l in lines) SizedBox(height: 38, child: Align(alignment: Alignment.bottomLeft, child: Text(l, style: const TextStyle(fontSize: 24, fontStyle: FontStyle.italic, color: Color(0xFF1B2A7A)))))],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ruled extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE4E9F5)
      ..strokeWidth = 1;
    for (var y = 38.0; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_Ruled old) => false;
}

/// A label over a control, with an optional hint under it (forms in the work steps).
class Field extends StatelessWidget {
  const Field({super.key, required this.label, required this.child, this.hint});
  final String label;
  final Widget child;
  final String? hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: kBody)),
        const SizedBox(height: 6),
        child,
        if (hint != null) ...[const SizedBox(height: 4), Text(hint!, style: Ex.text(size: 12.5, color: kMuted))],
      ],
    ),
  );
}

/// A white card around form fields.
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.children, this.top = 16});
  final List<Widget> children;
  final double top;
  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(top: top),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

/// A choice in a list of options (radio look).
class OptionTile extends StatelessWidget {
  const OptionTile({super.key, required this.title, this.meta, required this.on, required this.onTap});
  final String title;
  final String? meta;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: on ? const Color(0xFFF4F5FA) : Ex.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: on ? Ex.ink : const Color(0xFFD5D2C8), width: on ? 2 : 1)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Ex.white, border: Border.all(color: on ? Ex.ink : const Color(0xFF9AA0B8), width: on ? 6 : 2)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Ex.text(size: 15, weight: FontWeight.w600)),
                    if (meta != null) Text(meta!, style: Ex.text(size: 13, color: kMuted, height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Lays out its child as on a phone (stacked rows), for lists in the 360 px desktop rail where the
/// desktop row (title and details side by side) has no room.
class Narrow extends StatelessWidget {
  const Narrow(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(data: mq.copyWith(size: Size(Ex.wide - 1, mq.size.height)), child: child);
  }
}

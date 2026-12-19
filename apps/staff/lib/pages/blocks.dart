// Drawer pieces the web dashboard uses on the staff, department, role and hiring pages: the two-column facts
// grid (.facts), a titled block (.block with its 15 px h3) and a line item (.line-item, a hairline under it).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

/// Label over value, two to a row (wide: as many 160 px columns as fit, in one band), lines between rows.
class FactGrid extends StatelessWidget {
  const FactGrid(this.facts, {super.key, this.wide = false});
  final List<(String, Widget)> facts;
  final bool wide;

  static Widget text(String v) => Text(v);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = wide ? (box.maxWidth / 160).floor().clamp(1, facts.length) : 2;
      final w = box.maxWidth / cols;
      final rows = (facts.length / cols).ceil();
      Widget fact((String, Widget) f) => Container(
        width: w,
        padding: const EdgeInsets.fromLTRB(0, 12, 8, 12),
        decoration: BoxDecoration(
          border: wide ? null : const Border(bottom: BorderSide(color: Ex.line2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.$1, style: Ex.text(size: 12.5, color: Ex.muted, height: 1.5)),
            DefaultTextStyle.merge(
              style: Ex.text(size: 15, weight: FontWeight.w600, height: 1.45),
              child: f.$2,
            ),
          ],
        ),
      );
      return Container(
        decoration: BoxDecoration(
          border: Border(
            top: const BorderSide(color: Ex.line),
            bottom: wide ? const BorderSide(color: Ex.line) : BorderSide.none,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var r = 0; r < rows; r++)
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final f in facts.skip(r * cols).take(cols)) fact(f)]),
              ),
          ],
        ),
      );
    },
  );
}

/// A drawer block: a 15 px heading (with an optional count and trailing control), then its rows.
class DrawerBlock extends StatelessWidget {
  const DrawerBlock({super.key, required this.title, this.count, this.trailing, this.sub, required this.children, this.empty});
  final String title;
  final int? count;
  final Widget? trailing;
  final Widget? sub;
  final List<Widget> children;
  final String? empty;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: title),
                      if (count != null)
                        TextSpan(
                          text: ' ${n(count!)}',
                          style: Ex.text(size: 13, color: Ex.muted),
                        ),
                    ],
                  ),
                  style: Ex.heading(size: 15),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        ?sub,
        if (children.isEmpty && empty != null) Text(empty!, style: Ex.mutedSmall),
        ...children,
      ],
    ),
  );
}

/// The web's .line-item: leading, a column of lines and a trailing control, a hairline under it.
class LineItem extends StatelessWidget {
  const LineItem({super.key, this.leading, required this.children, this.trailing, this.top = false, this.last = false, this.onTap});
  final Widget? leading;
  final List<Widget> children;
  final Widget? trailing;
  final bool top;
  final bool last;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final row = Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Row(
        crossAxisAlignment: top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// A link-coloured piece of text (the web's <a>).
class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, required this.onTap, this.style});
  final String text;
  final VoidCallback onTap;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      onTap: onTap,
      child: Text(text, style: (style ?? Ex.text(size: 15)).copyWith(color: Ex.tealInk)),
    ),
  );
}

/// The web's plain <select> in a filter row: as wide as its text, 42 px high, 12 px corners.
class PlainSelect<T> extends StatelessWidget {
  const PlainSelect({super.key, required this.value, required this.options, required this.onChanged, this.label});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? label;
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.only(left: 12, right: 8),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Ex.line3),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: options.any((o) => o.$1 == value) ? value : null,
          isDense: true,
          borderRadius: BorderRadius.circular(12),
          dropdownColor: Ex.white,
          icon: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(LucideIcons.chevronDown, size: 16, color: Ex.muted),
          ),
          style: Ex.text(size: 15),
          items: [for (final o in options) DropdownMenuItem(value: o.$1, child: Text(o.$2))],
          onChanged: (v) {
            if (v is T) onChanged(v);
          },
        ),
      ),
    ),
  );
}

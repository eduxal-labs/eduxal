// A list of grades, each closed with one plain line about what is set in it. A tap opens a grade and closes the one that was open, so there is always at most one grade
// open and the page never turns into one long list of subjects. Used wherever an exam lists the subjects of several grades (marks, coverage, times).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';

class GradeFoldItem {
  const GradeFoldItem({required this.id, required this.title, required this.summary, required this.body, this.tint = Tint.ink, this.right});
  final String id;

  /// The grade's name.
  final String title;

  /// What is set in it, in one line, shown while it is closed (and under the name when it is open).
  final String summary;

  /// What is inside when it is open: rows, joined by [foldRows].
  final Widget Function(BuildContext context) body;
  final Tint tint;
  final String? right;
}

/// Rows of one grade with a line between them, and one above the first (it sits under the grade's own row).
Widget foldRows(List<Widget> rows) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final r in rows) ...[const Divider(height: 1, thickness: 1, color: kLine), r],
  ],
);

class GradeFolds extends StatefulWidget {
  const GradeFolds({super.key, required this.items, this.title = '', this.top = 22, this.trailing, this.empty, this.open, this.onOpen});
  final List<GradeFoldItem> items;
  final String title;
  final double top;
  final Widget? trailing;
  final String? empty;

  /// The grade open at first (none: all closed; a list of one grade opens it).
  final String? open;

  /// A grade was opened, or the open one closed (null).
  final void Function(String? id)? onOpen;

  @override
  State<GradeFolds> createState() => _GradeFoldsState();
}

class _GradeFoldsState extends State<GradeFolds> {
  String? _open;

  @override
  void initState() {
    super.initState();
    _open = widget.open ?? (widget.items.length == 1 ? widget.items.first.id : null);
  }

  void _toggle(String id) {
    setState(() => _open = _open == id ? null : id);
    widget.onOpen?.call(_open);
  }

  @override
  Widget build(BuildContext context) {
    // a grade that is gone (the list changed) cannot stay open
    final open = widget.items.any((i) => i.id == _open) ? _open : null;
    return Group(
      title: widget.title,
      top: widget.top,
      trailing: widget.trailing,
      empty: widget.empty,
      children: [
        for (final g in widget.items)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                expanded: open == g.id,
                label: '${g.title}. ${g.summary}',
                excludeSemantics: true,
                onTap: () => _toggle(g.id),
                child: Item(
                  icon: Icons.school_outlined,
                  tint: g.tint,
                  title: g.title,
                  meta: g.summary,
                  right: g.right,
                  rightTint: Tint.muted,
                  trailing: SizedBox(width: 40, height: 40, child: Icon(open == g.id ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: Ex.faint)),
                  onTap: () => _toggle(g.id),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: open == g.id ? g.body(context) : const SizedBox(width: double.infinity),
              ),
            ],
          ),
      ],
    );
  }
}

/// "All subjects out of ..." with a small box for the number and the button that gives it to everything in reach (all grades at the top, one grade inside it).
class AllOutOfRow extends StatelessWidget {
  const AllOutOfRow({super.key, required this.label, required this.controller, required this.onApply, this.padding = const EdgeInsets.fromLTRB(16, 6, 8, 6)});

  /// What the number is for, read out and shown: "All subjects out of".
  final String label;
  final TextEditingController controller;
  final VoidCallback onApply;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(child: Text(label, style: Ex.text(size: 14.5, weight: FontWeight.w500))),
        const SizedBox(width: 8),
        SizedBox(
          width: 84,
          child: Semantics(
            label: label,
            textField: true,
            child: ExTextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
              onSubmitted: (_) => onApply(),
              decoration: InputDecoration(isDense: true, filled: true, fillColor: Ex.white, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Tip(icon: Icons.check, label: 'Apply', hint: '$label: apply', onPressed: onApply),
      ],
    ),
  );
}

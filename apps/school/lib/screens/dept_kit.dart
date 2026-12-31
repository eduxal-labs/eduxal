// Small pieces the Departments pages share: buttons that are rectangles with a small corner (never a pill), icon buttons that are at least 44 px with a
// tooltip, the three kinds of an entry of the minutes, and the rank of a person in a department. Everything else (rows, groups, sheets, forms, selects,
// date fields, the tabs row) is the kit's, so that whatever look the kit takes reaches these pages too.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';

const kRadius = 8.0;
final _rect = RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius));

/// A button with words: the main action of a page or a form ([primary]), or a quieter one. Always at least 44 px high.
class DeptButton extends StatelessWidget {
  const DeptButton(this.label, {super.key, required this.onPressed, this.icon, this.primary = true, this.danger = false, this.expand = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final bool danger;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, maxLines: 2, textAlign: TextAlign.center);
    final child = icon == null
        ? text
        : Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 18), const SizedBox(width: 8), Flexible(child: text)]);
    final size = Size(expand ? double.infinity : 0, 44);
    final button = primary
        ? FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(shape: _rect, minimumSize: size, backgroundColor: danger ? Ex.redInk : null, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
            child: child,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(shape: _rect, minimumSize: size, foregroundColor: danger ? Ex.redInk : null, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
            child: child,
          );
    return button;
  }
}

/// An icon button of 44 by 44 px with a tooltip (and the same words for a screen reader).
class DeptIcon extends StatelessWidget {
  const DeptIcon({super.key, required this.icon, required this.tooltip, required this.onPressed, this.danger = false, this.selected = false, this.size = 20});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool danger;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final on = onPressed != null;
    final color = danger ? Ex.redInk : (selected ? Ex.tealInk : Ex.ink);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Material(
            color: selected ? Ex.tealSoft : Colors.transparent,
            shape: _rect,
            clipBehavior: Clip.antiAlias,
            child: InkWell(onTap: onPressed, child: Center(child: Icon(icon, size: size, color: on ? color : color.withValues(alpha: 0.4)))),
          ),
        ),
      ),
    );
  }
}

/// What an entry of the minutes is: something said, a decision, or a task.
enum Kind {
  talk('Said', 'Something said', LucideIcons.messageSquare, Tint.ink),
  decision('Decision', 'A decision', LucideIcons.gavel, Tint.teal),
  task('Task', 'A task', LucideIcons.listTodo, Tint.amber);

  const Kind(this.label, this.long, this.icon, this.tint);
  final String label;
  final String long;
  final IconData icon;
  final Tint tint;
  static Kind of(Object? n) => values[(n is int && n >= 0 && n < values.length) ? n : 0];
}

/// The rank of a person in a department, as the school stores it (head and deputy are two flags that are never both set).
enum Rank {
  member('Member', 'Takes part, and sees what the department keeps'),
  deputy('Deputy', 'Does what the head does, except choosing the head and the deputies'),
  head('Head', 'Runs the department: the one head, and it can have deputies');

  const Rank(this.label, this.hint);
  final String label;
  final String hint;
  static Rank of(Object? head, Object? deputy) => head == 1 ? Rank.head : (deputy == 1 ? Rank.deputy : Rank.member);
}

/// "Head" and "Deputy" as tags, as the kit draws a tag; a member has none.
String? rankTag(Rank r) => r == Rank.member ? null : r.label;
Tint rankTint(Rank r) => r == Rank.head ? Tint.teal : Tint.amber;

/// A short heading for a block of a page: bigger than a group's caption, with a line of help under it when there is one.
class DeptHeading extends StatelessWidget {
  const DeptHeading(this.title, {super.key, this.help, this.trailing});
  final String title;
  final String? help;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Ex.heading(size: 17)),
            if (help != null) ...[const SizedBox(height: 2), Text(help!, style: Ex.text(size: 13.5, color: kMuted, height: 1.4))],
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

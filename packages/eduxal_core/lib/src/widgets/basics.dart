// Small building blocks shared by every page: chips, avatars, empty and error states, headings, facts.

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api/client.dart';
import '../format.dart';
import '../theme.dart';

class ToneChip extends StatelessWidget {
  const ToneChip(this.text, {super.key, this.tone = Tone.off, this.icon});
  final String text;
  final Tone tone;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 13, color: tone.fg), const SizedBox(width: 4)],
        Text(
          text,
          style: Ex.text(size: 12, weight: FontWeight.w600, color: tone.fg),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});
  final Label label;
  @override
  Widget build(BuildContext context) => ToneChip(label.$1, tone: label.$2);
}

const _palette = [Color(0xFF141A4A), Color(0xFF00695C), Color(0xFF7A4D00), Color(0xFF6A3D9A), Color(0xFF1F5FA8), Color(0xFFB8302A), Color(0xFF2E7D32)];

/// Initials on a colour picked from the name.
class Initials extends StatelessWidget {
  const Initials({super.key, required this.name, this.size = 36, this.square = false});
  final String name;
  final double size;
  final bool square;
  @override
  Widget build(BuildContext context) {
    final c = _palette[hashIndex(name, _palette.length)];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(square ? size * 0.28 : size)),
      child: Text(
        initials(name),
        style: Ex.text(size: size * 0.36, weight: FontWeight.w700, color: c),
      ),
    );
  }
}

/// Loaded photo bytes, kept for the app's life, keyed by user id and upload stamp.
final Map<String, Future<Uint8List?>> _photos = {};

void forgetPhoto(String id) => _photos.removeWhere((k, _) => k.startsWith('$id:'));

/// A person's photo when they have one (photo is its upload stamp), else their initials.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.id, this.photo, this.size = 36, this.load});
  final String name;
  final String? id;
  final int? photo;
  final double size;

  /// Fetches the photo bytes (e.g. GET /users/{id}/photo).
  final Future<Uint8List> Function(String id)? load;

  @override
  Widget build(BuildContext context) {
    final fallback = Initials(name: name, size: size);
    if (id == null || photo == null || load == null) return fallback;
    final key = '$id:$photo';
    final f = _photos.putIfAbsent(key, () => load!(id!).then<Uint8List?>((b) => b).catchError((_) => null));
    return FutureBuilder<Uint8List?>(
      future: f,
      builder: (context, snap) {
        final b = snap.data;
        if (b == null || b.isEmpty) return fallback;
        return ClipOval(
          child: Image.memory(b, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => fallback),
        );
      },
    );
  }
}

/// A school's logo slot: initials on a colour until schools carry logos.
class SchoolMark extends StatelessWidget {
  const SchoolMark({super.key, required this.name, this.size = 36});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => Initials(name: name, size: size, square: true);
}

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.rows = 5, this.height = 52});
  final int rows;
  final double height;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
      child: Column(
        children: [
          for (var i = 0; i < widget.rows; i++)
            Container(
              height: widget.height - 12,
              margin: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(10)),
            ),
        ],
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.icon = Icons.inbox_outlined, required this.title, this.body, this.action});
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(color: Ex.paper3, shape: BoxShape.circle),
            child: Icon(icon, color: Ex.muted, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: Ex.text(size: 15, weight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          if (body != null) ...[
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(body!, style: Ex.mutedSmall, textAlign: TextAlign.center),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.retry});
  final Object? error;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.error_outline,
    title: error is ApiError && (error as ApiError).status == 403 ? 'You do not have access to this' : 'Could not load this',
    body: errorText(error),
    action: retry == null ? null : OutlinedButton.icon(onPressed: retry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Try again')),
  );
}

/// Page title, an optional line under it, and actions on the right (wrapping under on phones).
class PageHead extends StatelessWidget {
  const PageHead({super.key, required this.title, this.sub, this.actions = const [], this.back});
  final String title;
  final String? sub;
  final List<Widget> actions;

  /// Shown as a back link above the title (drill-downs).
  final Widget? back;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back != null) ...[back!, const SizedBox(height: 6)],
        Text(
          title,
          style: Ex.heading(size: wide ? 28 : 24, weight: FontWeight.w800),
        ),
        if (sub != null) ...[const SizedBox(height: 4), Text(sub!, style: Ex.text(size: 14, color: Ex.muted))],
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: head),
                if (actions.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                head,
                if (actions.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: actions)],
              ],
            ),
    );
  }
}

/// A small heading over a block of a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.top = 22});
  final String text;
  final Widget? trailing;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(text, style: Ex.heading(size: 16))),
        ?trailing,
      ],
    ),
  );
}

/// A label and its value, as in a detail panel.
class Fact extends StatelessWidget {
  const Fact(this.k, this.child, {super.key});
  Fact.text(this.k, String v, {super.key}) : child = SelectableText(v, style: Ex.text(size: 14));
  final String k;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(k, style: Ex.text(size: 13.5, color: Ex.muted)),
        ),
        Expanded(
          child: DefaultTextStyle.merge(style: Ex.text(size: 14), child: child),
        ),
      ],
    ),
  );
}

/// An icon button with a tooltip that is also its accessible label.
class Tip extends StatelessWidget {
  const Tip({super.key, required this.icon, required this.label, this.onPressed, this.danger = false, this.size = 20});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool danger;
  final double size;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: size, color: danger ? Ex.redInk : null),
    style: IconButton.styleFrom(
      side: const BorderSide(color: Ex.line3),
      backgroundColor: Ex.white,
    ),
  );
}

/// One row of a list: lines between rows, no cards.
class LineTile extends StatelessWidget {
  const LineTile({super.key, this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.selected = false, this.dense = false});
  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final bool dense;
  @override
  Widget build(BuildContext context) => Material(
    color: selected ? Ex.tealSoft.withValues(alpha: 0.6) : Colors.transparent,
    child: InkWell(
      onTap: onTap,
      hoverColor: Ex.paper2,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Ex.line2)),
        ),
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: dense ? 9 : 12),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DefaultTextStyle.merge(
                    style: Ex.text(size: 15, weight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    child: title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: Ex.text(size: 13, color: Ex.muted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    ),
  );
}

/// Filter tabs as pill chips, with optional counts; scrolls sideways on phones.
class FilterTabs<T> extends StatelessWidget {
  const FilterTabs({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, String, Object?)> options;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final o in options)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(selected: o.$1 == value, onSelected: (_) => onChanged(o.$1), label: Text(o.$3 == null ? o.$2 : '${o.$2}  ${o.$3}')),
          ),
      ],
    ),
  );
}

/// Content width cap and page padding.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.max = 1180});
  final Widget child;
  final double max;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: Padding(padding: EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 16, wide ? 32 : 16, 32), child: child),
      ),
    );
  }
}

/// A stat with a label, as in the overview's totals.
class Stat extends StatelessWidget {
  const Stat({super.key, required this.label, required this.value, this.icon, this.onTap});
  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: Ex.tealInk), const SizedBox(width: 6)],
              Expanded(
                child: Text(
                  label,
                  style: Ex.text(size: 13, color: Ex.muted, weight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: Ex.heading(size: 26, weight: FontWeight.w800)),
        ],
      ),
    ),
  );
}

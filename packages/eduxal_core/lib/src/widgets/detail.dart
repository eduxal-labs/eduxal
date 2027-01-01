// Detail pages with a clear hierarchy (Geek, Dec 25 2026): people skim, so every page about one thing reads
// the same way, top to bottom: hero (who or what) → needs attention → labelled actions → key facts →
// sections (white groups) → details. Spec: /mnt/project-files/design/detail-pages-spec.md.
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../format.dart';
import '../theme.dart';
import '../grade_colours.dart';
import 'basics.dart';

/// Who or what the page is about: picture, name (the biggest text), one plain subtitle line, status chips.
/// Phones centre it; wide screens line it up at the left (leaving room for a panel's close button).
class DetailHero extends StatelessWidget {
  const DetailHero({super.key, required this.leading, required this.title, this.subtitle, this.lines = const [], this.chips = const [], this.closeRoom = true});
  final Widget leading;
  final String title;
  final String? subtitle;

  /// Extra muted lines under the subtitle (keep to one where possible).
  final List<Widget> lines;
  final List<Widget> chips;

  /// Wide panels keep 48px at the right for their close button.
  final bool closeRoom;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final texts = [
      Semantics(
        header: true,
        child: Text(
          title,
          style: Ex.heading(size: wide ? 21 : 22, weight: FontWeight.w700),
          textAlign: wide ? TextAlign.start : TextAlign.center,
        ),
      ),
      if (subtitle != null && subtitle!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            subtitle!,
            style: Ex.text(size: 14, color: Ex.muted),
            textAlign: wide ? TextAlign.start : TextAlign.center,
          ),
        ),
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: DefaultTextStyle.merge(style: Ex.mutedSmall, textAlign: wide ? TextAlign.start : TextAlign.center, child: l),
        ),
      if (chips.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(alignment: wide ? WrapAlignment.start : WrapAlignment.center, spacing: 6, runSpacing: 6, children: chips),
        ),
    ];
    if (!wide) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: leading),
            const SizedBox(height: 12),
            ...texts,
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: 16, right: closeRoom ? 48 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: texts),
          ),
        ],
      ),
    );
  }
}

/// One thing that needs someone's attention, shown at the top of a detail page.
typedef Attention = ({String text, Tone tone});

/// A soft amber or red box listing what needs attention. Nothing to show: nothing drawn.
class NeedsAttention extends StatelessWidget {
  const NeedsAttention(this.items, {super.key});
  final List<Attention> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final bad = items.any((i) => i.tone == Tone.bad);
    final tone = bad ? Tone.bad : Tone.wait;
    return Semantics(
      container: true,
      label: 'Needs attention',
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final i in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(i.tone == Tone.bad ? LucideIcons.circleAlert : LucideIcons.triangleAlert, size: 17, color: i.tone.fg),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        i.text,
                        style: Ex.text(size: 14, weight: FontWeight.w600, color: i.tone.fg),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The page's actions, always with words. Phones: round icons with a caption under each (4 at most, the rest
/// under More). Wide: pill buttons with icon and label (4 at most, the rest under ⋯). Danger actions go last.
class DetailActions extends StatelessWidget {
  const DetailActions(this.actions, {super.key, this.keep = 4});
  final List<Tip> actions;
  final int keep;
  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final sorted = [...actions.where((a) => !a.danger), ...actions.where((a) => a.danger)];
    final over = sorted.length > keep;
    final shown = over ? sorted.take(keep - 1).toList() : sorted;
    final rest = over ? sorted.skip(keep - 1).toList() : const <Tip>[];
    if (!isWide(context)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final a in shown) Expanded(child: _Captioned(a)),
            if (rest.isNotEmpty) Expanded(child: _MoreCaptioned(rest)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final a in shown) _Pill(a),
          if (rest.isNotEmpty) MoreTips(tips: rest),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.t);
  final Tip t;
  @override
  Widget build(BuildContext context) {
    final fg = t.onPressed == null ? Ex.faint : (t.danger ? Ex.redInk : (t.primary ? Colors.white : Ex.ink));
    return Semantics(
      button: true,
      label: t.label,
      enabled: t.onPressed != null,
      onTap: t.onPressed,
      excludeSemantics: true,
      child: Material(
        color: t.primary ? Ex.ink : Ex.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: t.primary ? Ex.ink : (t.danger ? const Color(0xFFF3C6C2) : Ex.line3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: t.onPressed,
          hoverColor: t.danger ? Ex.redSoft : Ex.paper3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(t.icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  t.label,
                  style: Ex.text(size: 13, weight: FontWeight.w600, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Captioned extends StatelessWidget {
  const _Captioned(this.t);
  final Tip t;
  @override
  Widget build(BuildContext context) {
    final fg = t.onPressed == null ? Ex.faint : (t.danger ? Ex.redInk : (t.primary ? Colors.white : Ex.ink));
    return Semantics(
      button: true,
      label: t.label,
      enabled: t.onPressed != null,
      onTap: t.onPressed,
      excludeSemantics: true,
      child: InkWell(
        onTap: t.onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: t.primary ? Ex.ink : Ex.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.primary ? Ex.ink : Ex.line3),
                ),
                child: Icon(t.icon, size: 20, color: fg),
              ),
              const SizedBox(height: 6),
              Text(
                t.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Ex.text(size: 12, weight: FontWeight.w500, color: t.danger ? Ex.redInk : Ex.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreCaptioned extends StatelessWidget {
  const _MoreCaptioned(this.tips);
  final List<Tip> tips;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: MoreTips(tips: tips, label: 'More'),
      ),
      const SizedBox(height: 6),
      Text('More', style: Ex.text(size: 12, weight: FontWeight.w500)),
    ],
  );
}

/// One fact a person comes to the page for: a big value over a small label.
class KeyFact {
  const KeyFact(this.label, this.value, {this.tone, this.onTap, this.gradeSwatch});
  final String label;
  final String value;

  /// The value is a grade (A-, EE1) and is shown in this swatch, as a chip.
  final int? gradeSwatch;

  /// Colours the value when it is a problem (bad) or waiting (wait).
  final Tone? tone;
  final VoidCallback? onTap;
}

/// 2 to 4 key facts as tiles in one white card (2 per row on phones).
class KeyFacts extends StatelessWidget {
  const KeyFacts(this.facts, {super.key});
  final List<KeyFact> facts;
  @override
  Widget build(BuildContext context) {
    if (facts.isEmpty) return const SizedBox.shrink();
    final perRow = isWide(context) ? facts.length.clamp(1, 4) : (facts.length == 3 ? 3 : 2);
    final rows = <List<KeyFact>>[for (var i = 0; i < facts.length; i += perRow) facts.sublist(i, (i + perRow).clamp(0, facts.length))];
    Widget tile(KeyFact f) {
      final color = switch (f.tone) {
        Tone.bad => Ex.redInk,
        Tone.wait => Ex.amberInk,
        Tone.ok => Ex.tealInk,
        _ => Ex.ink,
      };
      return Semantics(
        button: f.onTap != null,
        label: '${f.label}: ${f.value}',
        onTap: f.onTap,
        excludeSemantics: true,
        child: InkWell(
          onTap: f.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Long values (a date) shrink to fit rather than being cut.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: f.gradeSwatch != null
                      ? GradeChip(f.value, swatchNumber: f.gradeSwatch, fontSize: 17)
                      : Text(
                          f.value,
                          maxLines: 1,
                          style: Ex.heading(size: 18, weight: FontWeight.w700).copyWith(color: color),
                        ),
                ),
                const SizedBox(height: 2),
                Text(
                  f.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ex.text(size: 12.5, color: Ex.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Ex.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (r, row) in rows.indexed) ...[
            if (r > 0) const Divider(height: 1, thickness: 1, color: Ex.paper2),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < perRow; i++) ...[
                    if (i > 0) const VerticalDivider(width: 1, thickness: 1, color: Ex.paper2),
                    Expanded(child: i < row.length ? tile(row[i]) : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A section: uppercase label with its count and icon actions at the right, then a white group of rows.
/// [empty] is shown inside the group when there are no rows.
class DetailSection extends StatelessWidget {
  const DetailSection({super.key, required this.title, this.count, this.trailing, required this.children, this.empty, this.flat = false});
  final String title;
  final int? count;
  final Widget? trailing;
  final List<Widget> children;
  final String? empty;

  /// Children are not rows (e.g. chips, a chart): one padded white card instead of divided rows.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final rows = children.isEmpty && empty != null ? [_EmptyLine(empty!)] : children;
    return Semantics(
      container: true,
      label: title,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 2, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: title.toUpperCase(),
                      children: [
                        if (count != null)
                          TextSpan(
                            text: '  $count',
                            style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.faint),
                          ),
                      ],
                    ),
                    style: Ex.text(size: 13, weight: FontWeight.w600, color: Ex.muted).copyWith(letterSpacing: 0.78),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          if (rows.isNotEmpty)
            flat
                ? Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Ex.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Ex.line),
                    ),
                    child: InGroup(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
                    ),
                  )
                : Group(children: rows),
        ],
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Text(text, style: Ex.text(size: 14, color: Ex.muted)),
  );
}

/// Reference facts, label at the left and value at the right, in one white group: the "Details" section.
class InfoRows extends StatelessWidget {
  const InfoRows(this.rows, {super.key, this.title = 'Details'});
  final List<(String, String)> rows;
  final String title;
  @override
  Widget build(BuildContext context) => DetailSection(
    title: title,
    children: [
      for (final (k, v) in rows)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(k, style: Ex.text(size: 14, color: Ex.muted)),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: SelectableText(
                  v,
                  textAlign: TextAlign.end,
                  style: Ex.text(size: 14, weight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Label-over-value facts in a white card, in columns (2 in a side panel or on a phone, up to 4 when wide).
/// For pages whose facts are all worth seeing together (an invoice's amount, due date, paid…).
class FactCard extends StatelessWidget {
  const FactCard(this.facts, {super.key, this.maxColumns = 4});
  final List<(String, Widget)> facts;
  final int maxColumns;
  @override
  Widget build(BuildContext context) {
    if (facts.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final cols = (box.maxWidth >= 720 ? 4 : (box.maxWidth >= 540 ? 3 : 2)).clamp(1, maxColumns).clamp(1, facts.length);
        final rows = (facts.length / cols).ceil();
        Widget cell((String, Widget) f) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.$1, style: Ex.text(size: 12.5, color: Ex.muted)),
              const SizedBox(height: 2),
              DefaultTextStyle.merge(
                style: Ex.text(size: 15, weight: FontWeight.w600),
                child: f.$2,
              ),
            ],
          ),
        );
        return Container(
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: Ex.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Ex.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var r = 0; r < rows; r++) ...[
                if (r > 0) const Divider(height: 1, thickness: 1, color: Ex.paper2),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cols; i++) ...[
                        if (i > 0) const VerticalDivider(width: 1, thickness: 1, color: Ex.paper2),
                        Expanded(child: r * cols + i < facts.length ? cell(facts[r * cols + i]) : const SizedBox.shrink()),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

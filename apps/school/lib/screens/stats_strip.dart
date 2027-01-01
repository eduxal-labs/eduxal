// The numbers at the top of a page (a grade, a class ...) in ONE low strip, so the tabs and the first rows below are in view without
// scrolling: every number the big tiles showed, small, with its label, in one line on wide screens (about 72 px high) and a row that
// scrolls sideways on phones (about 84 px). A tiny sparkline stays where a tile had a trend. A tap on the strip's charts button opens the
// full tiles and charts in a sheet; a number that goes somewhere (the best class) still goes there.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/charts.dart';
import '../ui/kit.dart';
import 'home_board.dart';

class StatsStrip extends StatelessWidget {
  const StatsStrip({super.key, required this.tiles, this.minis = const [], this.title = 'Numbers', this.lead});
  final List<Tile> tiles;
  final List<Mini> minis;
  final String title;

  /// The first figure, a cell of its own (the class teacher of a class).
  final Widget? lead;

  void _charts(BuildContext context) => openSheet<void>(
    context,
    title: title,
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TileDeck(tiles: [for (final t in tiles) Tile(icon: t.icon, tint: t.tint, label: t.label, value: t.value, sub: t.sub, side: t.side, picture: t.picture)]),
        if (minis.isNotEmpty) ...[const SizedBox(height: 14), MiniRow(minis: minis)],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    // big text grows the strip a little, never to a page of its own
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final grow = scale.clamp(1.0, 1.3);
    return MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(grow)), child: _build(context, wide, grow));
  }

  Widget _build(BuildContext context, bool wide, double grow) {
    final cells = <Widget>[
      for (final t in tiles) _Cell(value: t.value, label: t.label, tint: t.tint, spark: t.picture is Spark ? t.picture as Spark : null, hint: t.sub, onTap: t.onTap ?? () => _charts(context), wide: wide),
      for (final m in minis) _Cell(value: m.value, label: m.label, tint: m.tint, onTap: m.onTap ?? () => _charts(context), wide: wide),
    ];
    final charts = Tip(icon: LucideIcons.chartNoAxesColumn, label: 'Charts', size: 18, onPressed: () => _charts(context));
    return Container(
      height: (wide ? 72 : 84) * grow,
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
      child: wide
          ? Row(
              children: [
                if (lead != null) Expanded(flex: 2, child: lead!),
                for (final (i, c) in cells.indexed) ...[if (i > 0 || lead != null) const VerticalDivider(width: 1, indent: 16, endIndent: 16, color: kLine), Expanded(child: c)],
                Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: charts),
              ],
            )
          : ListView(
              scrollDirection: Axis.horizontal,
              // a dozen small cells: all are built, so each is there for a screen reader and a search
              cacheExtent: 2000,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              children: [
                if (lead != null) SizedBox(width: 168 * grow, child: lead),
                Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: charts)),
                for (final c in cells) SizedBox(width: 118 * grow, child: c),
              ],
            ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.value, required this.label, required this.tint, required this.onTap, required this.wide, this.spark, this.hint});
  final String value;
  final String label;
  final Tint tint;
  final VoidCallback onTap;
  final bool wide;
  final Spark? spark;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    final tone = tint == Tint.muted ? kMuted : (tint == Tint.ink ? Ex.ink : tint.fg);
    return Semantics(
      button: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: ExHint(
        message: hint ?? label,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.heading(size: wide ? 20 : 19, weight: FontWeight.w700, color: tone))),
                    if (spark != null) ...[const SizedBox(width: 8), SizedBox(width: 34, child: Spark(values: spark!.values, color: spark!.color, height: 16))],
                  ],
                ),
                const SizedBox(height: 2),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12, color: kMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

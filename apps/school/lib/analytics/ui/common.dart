// The small pieces every part of the analysis page is made of: a big figure that explains itself when tapped, a sentence that opens its
// proof, a section title, a band key, and the words for numbers.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../insights.dart';
import '../model.dart';

/// The text colour and tint for a mood.
Tint tintOf(Mood m) => switch (m) { Mood.good => Tint.teal, Mood.watch => Tint.amber, Mood.bad => Tint.red, Mood.info => Tint.ink };

IconData iconOf(Mood m) => switch (m) { Mood.good => LucideIcons.trendingUp, Mood.watch => LucideIcons.triangleAlert, Mood.bad => LucideIcons.circleAlert, Mood.info => LucideIcons.lightbulb };

/// A change with an arrow and a sign, so it reads without colour: ▲ +3.2, ▼ −1.0, ■ 0.
String arrow(num? hundredths, {int digits = 1}) {
  if (hundredths == null) return '';
  final s = signed(hundredths, digits: digits);
  if (s == '0') return '■ 0';
  return '${hundredths > 0 ? '▲' : '▼'} $s';
}

Color changeColor(Viz v, num? h) => h == null || h.abs() < 50 ? v.muted : (h > 0 ? v.good : v.bad);

/// Shows what a number is made of.
void showProof(BuildContext context, {required String title, required List<Fig> figs, String? sentence, String? open, VoidCallback? onOpen}) {
  openSheet<void>(
    context,
    title: title,
    builder: (c) {
      final v = Viz.of(c);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sentence != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(sentence, style: Ex.text(size: 15.5, height: 1.45, color: v.ink))),
          for (final f in figs) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: Text(f.label, style: Ex.text(size: 13, weight: FontWeight.w600, color: v.muted))),
                Text(f.value, style: Ex.heading(size: 22, color: v.ink)),
              ],
            ),
            const SizedBox(height: 6),
            Text('Made of', style: Ex.text(size: 11.5, weight: FontWeight.w700, color: v.muted)),
            for (final b in f.basis)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: Ex.text(size: 14, color: v.muted)),
                    Expanded(child: Text(b, style: Ex.text(size: 14, height: 1.4, color: v.ink))),
                  ],
                ),
              ),
            const SizedBox(height: 14),
          ],
          if (onOpen != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () {
                  Navigator.of(c).pop();
                  onOpen();
                },
                child: Text(open ?? 'Open'),
              ),
            ),
        ],
      );
    },
  );
}

/// One large figure with its name, a change, and a note; tapping it shows what it is made of.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.label, required this.value, this.change, this.note, this.fig, this.big = false, this.color, this.words = false});
  final String label;
  final String value;

  /// Hundredths: the change in percentage points, drawn with an arrow.
  final num? change;
  final String? note;
  final Fig? fig;
  final bool big;
  final Color? color;

  /// The value is a name (a subject), not a number: smaller, and it wraps between words.
  final bool words;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final body = Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: v.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: v.grid)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: v.muted)),
          const SizedBox(height: 2),
          Text(value, style: Ex.heading(size: words ? 18 : (big ? 34 : 26), color: color ?? v.ink)),
          if (change != null) Text(arrow(change), style: Ex.text(size: 13, weight: FontWeight.w700, color: changeColor(v, change))),
          if (note != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(note!, style: Ex.text(size: 12.5, color: v.muted, height: 1.35))),
        ],
      ),
    );
    if (fig == null) return body;
    return Semantics(
      button: true,
      hint: 'Shows what this is made of',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showProof(context, title: label, figs: [fig!]),
        child: body,
      ),
    );
  }
}

/// Figures laid out in a row on a wide screen and two by two on a phone.
class FigureGrid extends StatelessWidget {
  const FigureGrid(this.figures, {super.key});
  final List<Widget> figures;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final per = box.maxWidth >= 900 ? 4 : (box.maxWidth >= 520 ? 3 : 2);
      const gap = 10.0;
      final w = (box.maxWidth - gap * (per - 1)) / per;
      return Wrap(spacing: gap, runSpacing: gap, children: [for (final f in figures) SizedBox(width: w, child: f)]);
    },
  );
}

/// A titled block: a name, a line saying what it shows, then the content.
class Block extends StatelessWidget {
  const Block({super.key, required this.title, required this.child, this.about, this.trailing, this.top = 26});
  final String title;
  final String? about;
  final Widget child;
  final Widget? trailing;
  final double top;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: Text(title, style: Ex.heading(size: 17, color: v.ink))),
              ?trailing,
            ],
          ),
          if (about != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(about!, style: Ex.text(size: 13, color: v.muted, height: 1.4))),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: v.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: v.grid)),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// A sentence that matters: large, with the reason to read it, opening its proof when tapped.
class SentenceCard extends StatelessWidget {
  const SentenceCard(this.insight, {super.key, this.big = false, this.onOpen});
  final Insight insight;
  final bool big;
  final void Function(Insight)? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = tintOf(insight.mood);
    final v = Viz.of(context);
    return Semantics(
      button: true,
      hint: 'Shows the numbers behind this',
      child: Material(
        color: v.dark ? v.surface : t.bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => showProof(context, title: 'What this is made of', sentence: insight.text, figs: insight.proof, open: onOpen == null ? null : 'Open this part', onOpen: onOpen == null ? null : () => onOpen!(insight)),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, big ? 16 : 12, 14, big ? 16 : 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(iconOf(insight.mood), size: big ? 24 : 20, color: v.dark ? v.ink : t.fg),
                const SizedBox(width: 12),
                Expanded(child: Text(insight.text, style: Ex.text(size: big ? 18 : 15, weight: big ? FontWeight.w600 : FontWeight.w500, height: 1.4, color: v.dark ? v.ink : t.fg))),
                const SizedBox(width: 6),
                Icon(LucideIcons.chevronRight, size: 18, color: v.dark ? v.muted : t.fg.withValues(alpha: 0.7)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The key to the grades: colour, name and the marks it covers.
class BandKey extends StatelessWidget {
  const BandKey(this.scale, {super.key, this.subject});
  final Scale scale;
  final String? subject;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final bands = scale.ordered(subject);
    return StackKey([for (var i = 0; i < bands.length; i++) ('${bands[i].label} ${bandRange(scale, bands[i])}', v.band(i, bands.length))]);
  }
}

/// "75–100%" for a band, whichever way the school wrote it.
String bandRange(Scale s, Band b) {
  final lo = s.unit == 100 ? b.min : (b.min / 100).round();
  final hi = s.unit == 100 ? b.max : (b.max / 100).round();
  return '$lo–$hi%';
}

/// The parts of a stacked bar for the grades of a set of students.
List<StackPart> bandParts(Viz v, Scale scale, Map<String, int> counts) {
  final bands = scale.ordered();
  return [for (var i = 0; i < bands.length; i++) StackPart(bands[i].label, counts[bands[i].id] ?? 0, v.band(i, bands.length))];
}

/// A line of small words under a chart.
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 8), child: Text(text, style: Ex.text(size: 12.5, color: Viz.of(context).muted, height: 1.4)));
}

/// A tap target of at least 44 pixels with a label, for choices inside a part.
class Chip44 extends StatelessWidget {
  const Chip44(this.label, {super.key, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? v.ink : v.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? v.ink : v.grid),
            ),
            child: Text(label, style: Ex.text(size: 14, weight: FontWeight.w600, color: selected ? v.surface : v.ink)),
          ),
        ),
      ),
    );
  }
}

/// The words for how many students.
String students(int n) => '$n ${n == 1 ? 'student' : 'students'}';

/// Mean as text with one decimal under 10 points of detail, else whole.
String meanText(double h) => pc(h, digits: 1);

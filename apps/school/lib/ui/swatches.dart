// The grid of 48 solid swatches that teachers, subjects, classes and joint subjects choose their colour from: 12 hues in 4 tones, no
// wheel and no sliders. A colour is kept as its number (0 to 47, hue * 4 + tone), so the school's server and every app agree.
// A teacher, class or subject that has none yet gets one by itself: [effectiveColours] hands the free swatches out in the order the
// server uses, so what an app shows is what the next app shows. A name always stays readable: text on a swatch is white or near
// black, whichever reads better, and cells that use a colour as a tint keep dark ink.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import 'kit.dart';

const swatchCount = 48;

Color _hsl(double h, double s, double l) => HSLColor.fromAHSL(1, h, s, l).toColor();

const _hues = [4.0, 24.0, 44.0, 78.0, 130.0, 166.0, 190.0, 213.0, 236.0, 266.0, 300.0, 334.0];
const _tones = [(0.62, 0.30), (0.66, 0.43), (0.72, 0.57), (0.80, 0.75)];

/// The 48 swatches, in the order the picker shows them: a row of hues for each tone.
final List<Color> swatches = [for (var i = 0; i < swatchCount; i++) _hsl(_hues[i ~/ 4], _tones[i % 4].$1, _tones[i % 4].$2)];

Color swatch(int? i) => swatches[(i ?? 0).clamp(0, swatchCount - 1)];

/// Text or an icon on a swatch: white on the dark ones, near black on the light ones.
Color onSwatch(Color c) => c.computeLuminance() > 0.34 ? const Color(0xFF14172B) : Colors.white;

/// The same swatch as a soft tint (a lesson cell, a chip): the colour at [amount] over white, so dark ink stays readable on it.
Color swatchTint(int? i, [double amount = 0.22]) => Color.lerp(Colors.white, swatch(i), amount)!;

/// The swatch handed out [k]th: twelve different hues first, then the next tone of each.
int swatchOrder(int k) {
  final n = ((k % swatchCount) + swatchCount) % swatchCount;
  return ((n * 5) % 12) * 4 + (n ~/ 12) % 4;
}

/// The first swatch in that order nobody in [used] has; when all are taken, the least used.
int freeSwatch(Iterable<int?> used) {
  final count = <int, int>{};
  for (final u in used) {
    if (u != null && u >= 0 && u < swatchCount) count[u] = (count[u] ?? 0) + 1;
  }
  var best = swatchOrder(0), fewest = 1 << 30;
  for (var k = 0; k < swatchCount; k++) {
    final c = swatchOrder(k), n = count[c] ?? 0;
    if (n == 0) return c;
    if (n < fewest) {
      fewest = n;
      best = c;
    }
  }
  return best;
}

/// The colours of a list of rows (in the order every app and the school agree on: classes and teachers by creation, subjects by
/// position): the ones that chose keep theirs, the others get a free swatch in turn.
List<int> effectiveColours(List<int?> chosen) {
  final out = [for (final c in chosen) c != null && c >= 0 && c < swatchCount ? c : -1];
  final used = [
    for (final c in out)
      if (c >= 0) c,
  ];
  for (var i = 0; i < out.length; i++) {
    if (out[i] >= 0) continue;
    out[i] = freeSwatch(used);
    used.add(out[i]);
  }
  return out;
}

/// Colours by id for the school's classes, teachers, subjects and joint subjects, with a good different one for each that has none.
class Colours {
  Colours._(this.stream, this.teacher, this.subject, this.joint);
  final Map<String, int> stream;
  final Map<String, int> teacher;
  final Map<String, int> subject;
  final Map<String, int> joint;

  static Colours of(Db db) {
    Map<String, int> by(String sql, String idCol) {
      final rows = db.select(sql);
      final eff = effectiveColours([for (final r in rows) r['colour'] as int?]);
      return {for (var i = 0; i < rows.length; i++) hexOf(rows[i][idCol]): eff[i]};
    }

    // subjects: those of one grade share a spread of swatches, in their order there
    final subjects = <String, int>{};
    final byGrade = <String, List<Map<String, Object?>>>{};
    for (final r in db.select('SELECT id, grade, colour FROM subjects ORDER BY grade, position, id')) {
      (byGrade[hexOf(r['grade'])] ??= []).add(r);
    }
    for (final g in byGrade.values) {
      final eff = effectiveColours([for (final r in g) r['colour'] as int?]);
      for (var i = 0; i < g.length; i++) {
        subjects[hexOf(g[i]['id'])] = eff[i];
      }
    }
    return Colours._(
      by('SELECT id, colour FROM streams ORDER BY created, id', 'id'),
      by('SELECT user, colour FROM teachers ORDER BY created, user', 'user'),
      subjects,
      db.hasTable('joints') ? by('SELECT id, colour FROM joints ORDER BY created, id', 'id') : <String, int>{},
    );
  }
}

/// A round colour dot, with the first letter inside when [letter] is given.
class SwatchDot extends StatelessWidget {
  const SwatchDot(this.index, {super.key, this.size = 22, this.letter});
  final int? index;
  final double size;
  final String? letter;
  @override
  Widget build(BuildContext context) {
    final c = swatch(index);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      child: letter == null
          ? null
          : Text(
              letter!,
              style: Ex.text(size: size * 0.46, weight: FontWeight.w800, color: onSwatch(c)),
            ),
    );
  }
}

/// The grid itself: six swatches to a row on a phone, twelve on a wide screen, each a target of at least 44 px.
class SwatchGrid extends StatelessWidget {
  const SwatchGrid({super.key, required this.value, required this.onPicked, this.taken = const {}});
  final int? value;
  final ValueChanged<int> onPicked;

  /// Swatches already given to others in the same list: they show a small mark, and can still be chosen.
  final Set<int> taken;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 560 ? 12 : 6;
        const gap = 8.0;
        final size = math.max(44.0, (box.maxWidth - gap * (cols - 1)) / cols);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            // a hue to a column, light to dark going down: the order of the numbers is hue * 4 + tone
            for (var tone = 0; tone < 4; tone++)
              for (var hue = 0; hue < 12; hue++)
                () {
                  final i = hue * 4 + tone;
                  final c = swatch(i), on = onSwatch(c), picked = value == i;
                  return Semantics(
                    button: true,
                    selected: picked,
                    label: 'Colour ${i + 1}',
                    child: SizedBox(
                      width: cols == 12 ? size : null,
                      child: Material(
                        color: c,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: picked ? Ex.ink : Colors.transparent, width: 2.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => onPicked(i),
                          child: SizedBox(
                            width: size,
                            height: size,
                            child: Center(
                              child: picked
                                  ? Icon(Icons.check, size: 22, color: on)
                                  : taken.contains(i)
                                  ? Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(color: on.withValues(alpha: 0.7), shape: BoxShape.circle),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }(),
          ],
        );
      },
    );
  }
}

/// Asks for a colour in a sheet; null when closed without choosing.
Future<int?> pickColour(BuildContext context, {int? value, Set<int> taken = const {}, String title = 'Choose a colour'}) {
  return openSheet<int>(
    context,
    title: title,
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: SwatchGrid(value: value, taken: taken, onPicked: (i) => Navigator.of(c).pop(i)),
    ),
  );
}

/// A row in a form: the colour so far, and a tap to change it.
class ColourRow extends StatelessWidget {
  const ColourRow({super.key, required this.value, required this.onChanged, this.label = 'Colour', this.taken = const {}});
  final int? value;
  final ValueChanged<int> onChanged;
  final String label;
  final Set<int> taken;
  @override
  Widget build(BuildContext context) => Item(
    icon: Icons.palette_outlined,
    title: label,
    trailing: SwatchDot(value, size: 26),
    chevron: true,
    onTap: () async {
      final v = await pickColour(context, value: value, taken: taken, title: label);
      if (v != null) onChanged(v);
    },
  );
}

// The grid of 48 solid swatches that teachers, subjects, classes and joint subjects choose their colour from: 12 hues in 4 tones, no
// wheel and no sliders. A colour is kept as its number (0 to 47, hue * 4 + tone), so the school's server, the School app and the Console
// agree. A name always stays readable: text on a swatch is white or near black, whichever reads better.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Icons;

import 'icons.dart';
import 'theme.dart';

const swatchCount = 48;

Color _hsl(double h, double s, double l) => HSLColor.fromAHSL(1, h, s, l).toColor();

const _hues = [4.0, 24.0, 44.0, 78.0, 130.0, 166.0, 190.0, 213.0, 236.0, 266.0, 300.0, 334.0];
const _tones = [(0.62, 0.30), (0.66, 0.43), (0.72, 0.57), (0.80, 0.75)];

/// The 48 swatches, in the order the picker shows them: a row of hues for each tone.
final List<Color> swatches = [for (var i = 0; i < swatchCount; i++) _hsl(_hues[i ~/ 4], _tones[i % 4].$1, _tones[i % 4].$2)];

Color swatch(int? i) => swatches[(i ?? 0).clamp(0, swatchCount - 1)];

/// Text or an icon on a swatch: white on the dark ones, near black on the light ones.
Color onSwatch(Color c) {
  const dark = Color(0xFF14172B);
  final l = c.computeLuminance() + 0.05;
  // whichever of white and near black has the better contrast on this colour
  return (1.05 / l) >= (l / (dark.computeLuminance() + 0.05)) ? Colors.white : dark;
}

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


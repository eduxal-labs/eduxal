// The colour of a grade (A, A-, B+ or EE1, ME1): one place for the whole platform. A grade has the swatch (0 to 47 of the shared grid) that was chosen
// for it; when none was, a good one is worked out from its place in its scale: the best is green, then teal, blue, amber and orange, the worst is red,
// and grades of one letter (A, A-) or one band (EE1, EE2) stay in one family, a little lighter or darker. The label is always written as well, so a
// person who does not see colours well loses nothing.

import 'package:material_ui/material_ui.dart' hide Icons;

import 'swatches.dart';
import 'theme.dart';

// families of the grid (hue * 4 + tone), best first: green, teal, blue, amber, orange, red
const _families = [4, 5, 7, 2, 1, 0];
// the tones a family gives to the grades of one band, for a band of 1, 2, 3 or 4 grades (darkest is best)
const _tones = [
  [1],
  [1, 2],
  [1, 2, 3],
  [0, 1, 2, 3],
];
// when there are many grades of many letters (or numbers), one line through the grid, best to worst
const _line = [17, 18, 21, 22, 29, 30, 10, 6, 5, 2, 1, 0];

/// The part of a label that names its band: `A-` and `A` are band A, `EE1` and `EE2` band EE; a label without letters (`7`) is its own band.
String gradeBand(String label) {
  final s = label.trim().toUpperCase().replaceFirst(RegExp(r'[0-9+\-\u2212]+$'), '');
  return s.isEmpty ? label.trim().toUpperCase() : s;
}

/// The swatches a scale gets when nobody chose any, best grade first. The same labels always give the same answer.
List<int> suggestedGradeColours(List<String> labels) {
  final n = labels.length;
  if (n == 0) return const [];
  // the bands, in order: runs of grades that name the same band
  final groups = <List<int>>[];
  for (var i = 0; i < n; i++) {
    if (groups.isNotEmpty && gradeBand(labels[groups.last.last]) == gradeBand(labels[i])) {
      groups.last.add(i);
    } else {
      groups.add([i]);
    }
  }
  final out = List<int>.filled(n, _line.first);
  if (groups.length <= _families.length) {
    for (var g = 0; g < groups.length; g++) {
      final family = _families[groups.length == 1 ? 0 : (g * (_families.length - 1) / (groups.length - 1)).round()];
      final members = groups[g];
      final tones = _tones[(members.length > 4 ? 4 : members.length) - 1];
      for (var k = 0; k < members.length; k++) {
        out[members[k]] = family * 4 + tones[k < tones.length ? k : tones.length - 1];
      }
    }
  } else {
    for (var i = 0; i < n; i++) {
      out[i] = _line[n == 1 ? 0 : (i * (_line.length - 1) / (n - 1)).round()];
    }
  }
  return out;
}

bool _valid(int? c) => c != null && c >= 0 && c < swatchCount;

/// The swatch each grade of a scale shows (best first): the chosen one, or else the one worked out from its place.
List<int> gradeSwatches(List<String> labels, [List<int?>? chosen]) {
  final guess = suggestedGradeColours(labels);
  return [
    for (var i = 0; i < labels.length; i++)
      if (chosen != null && i < chosen.length && _valid(chosen[i])) chosen[i]! else guess[i],
  ];
}

/// A scale's grades with their colours, looked up by label (capitals do not matter). Build it from a scale listed best first.
class GradeColours {
  GradeColours(List<String> labels, [List<int?>? chosen]) : _by = {} {
    final s = gradeSwatches(labels, chosen);
    for (var i = labels.length - 1; i >= 0; i--) {
      _by[labels[i].trim().toLowerCase()] = s[i];
    }
  }

  /// No scale at all: every grade is [none].
  GradeColours.empty() : _by = {};

  final Map<String, int> _by;

  /// The neutral swatch-less colour for a grade the scale does not know.
  static const none = Color(0xFF6B7194);

  /// Is this a grade of the scale?
  bool knows(String? label) => label != null && _by.containsKey(label.trim().toLowerCase());

  /// The swatch of a grade, or null when the scale does not have it.
  int? swatchOf(String? label) => label == null ? null : _by[label.trim().toLowerCase()];

  /// The solid colour of a grade (for a bar or a dot).
  Color colourOf(String? label) {
    final i = swatchOf(label);
    return i == null ? none : swatch(i);
  }
}

/// A grade in its colour on a screen: solid swatch, label in white or near black, whichever reads better.
({Color fill, Color ink}) gradeScreenColours(int swatchNumber) {
  final c = swatch(swatchNumber);
  return (fill: c, ink: onSwatch(c));
}

/// A grade in its colour on paper: a light tint with a line of the colour and dark ink, which reads in print and in grey.
({Color fill, Color edge, Color ink}) gradePrintColours(int swatchNumber) => (fill: swatchTint(swatchNumber, 0.2), edge: swatch(swatchNumber), ink: Ex.ink);

/// The small chip that shows a grade: its label on its colour. [swatchNumber] null gives the neutral chip.
class GradeChip extends StatelessWidget {
  const GradeChip(this.label, {super.key, this.swatchNumber, this.small = false, this.print = false, this.fontSize});
  final String label;
  final int? swatchNumber;
  final bool small;

  /// A larger (or smaller) size of letters than the usual two.
  final double? fontSize;

  /// Paper colours (tint, line, dark ink) instead of the screen's solid ones.
  final bool print;

  @override
  Widget build(BuildContext context) {
    final i = swatchNumber;
    final Color fill, ink;
    Color? edge;
    if (i == null) {
      fill = Ex.paper2;
      ink = Ex.ink;
    } else if (print) {
      final p = gradePrintColours(i);
      (fill, ink, edge) = (p.fill, p.ink, p.edge);
    } else {
      final p = gradeScreenColours(i);
      (fill, ink) = (p.fill, p.ink);
    }
    final size = fontSize ?? (small ? 12.0 : 13.5);
    return Semantics(
      label: 'Grade $label',
      excludeSemantics: true,
      child: Container(
        constraints: BoxConstraints(minWidth: size * (small ? 2.2 : 2.5)),
        padding: EdgeInsets.symmetric(horizontal: size * 0.6, vertical: size * 0.2),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(8), border: edge == null ? null : Border.all(color: edge, width: 1.2)),
        child: Center(widthFactor: 1, heightFactor: 1, child: Text(label, maxLines: 1, softWrap: false, style: Ex.text(size: size, weight: FontWeight.w700, color: ink))),
      ),
    );
  }
}

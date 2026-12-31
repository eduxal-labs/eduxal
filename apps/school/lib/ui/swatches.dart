// The grid of 48 solid swatches that teachers, subjects, classes and joint subjects choose their colour from: 12 hues in 4 tones, no
// wheel and no sliders. A colour is kept as its number (0 to 47, hue * 4 + tone), so the school's server and every app agree.
// A teacher, class or subject that has none yet gets one by itself: [effectiveColours] hands the free swatches out in the order the
// server uses, so what an app shows is what the next app shows. A name always stays readable: text on a swatch is white or near
// black, whichever reads better, and cells that use a colour as a tint keep dark ink.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import 'kit.dart';

export 'package:eduxal_core/eduxal_core.dart' show swatchCount, swatches, swatch, onSwatch, swatchTint, swatchOrder, freeSwatch, effectiveColours, SwatchGrid;

/// Colours by id for the school's classes, teachers, subjects and joint subjects, with a good different one for each that has none.
class Colours {
  Colours._(this.stream, this.teacher, this.subject, this.joint);

  /// Colours given directly (a timetable made in memory).
  const Colours.from({this.stream = const {}, this.teacher = const {}, this.subject = const {}, this.joint = const {}});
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

// The colour of a grade of the school's own grading: a button that shows it, and the sheet to choose another from the grid of swatches, or to leave it to the scale
// (the colour then comes from the grade's place in the scale: the best green, the lowest red). The label is always written as well, so nobody depends on the colour alone.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/kit.dart';

/// What [pickGradeColour] answers when the person leaves the colour to the scale.
const kSuggestedColour = -1;

/// Asks for the colour of a grade: a swatch number, [kSuggestedColour] for the scale's own choice, or null when closed without choosing.
Future<int?> pickGradeColour(BuildContext context, {required String label, required int shown, required bool chosen}) {
  return openSheet<int>(
    context,
    title: 'Colour of ${label.isEmpty ? 'this grade' : label}',
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwatchGrid(value: chosen ? shown : null, onPicked: (i) => Navigator.of(c).pop(i)),
          const SizedBox(height: 14),
          Text('Without a colour chosen, the grade takes the colour of its place in the scale: green for the best, red for the lowest.', style: Ex.text(size: 13, color: kMuted, height: 1.4)),
          if (chosen)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: () => Navigator.of(c).pop(kSuggestedColour), child: const Text('Use the colour from its place')),
            ),
        ],
      ),
    ),
  );
}

/// The grade's colour as a round button of 44 px: a tap opens the grid.
class GradeColourButton extends StatelessWidget {
  const GradeColourButton({super.key, required this.label, required this.shown, required this.chosen, required this.onPicked});
  final String label;

  /// The swatch the grade is shown in now, chosen or worked out.
  final int shown;
  final bool chosen;

  /// Called with a swatch, or null when the grade goes back to the colour from its place.
  final ValueChanged<int?> onPicked;

  @override
  Widget build(BuildContext context) {
    final c = swatch(shown);
    return Semantics(
      button: true,
      label: 'Colour of ${label.isEmpty ? 'this grade' : label}${chosen ? '' : ', from its place in the scale'}',
      excludeSemantics: true,
      child: ExHint(
        message: chosen ? 'Change the colour' : 'Choose a colour',
        child: SizedBox(
          width: 44,
          height: 44,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () async {
              final v = await pickGradeColour(context, label: label, shown: shown, chosen: chosen);
              if (v == null) return;
              onPicked(v == kSuggestedColour ? null : v);
            },
            child: Center(
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: chosen ? Ex.ink : Ex.line3, width: chosen ? 2 : 1)),
                child: chosen ? Icon(LucideIcons.check, size: 15, color: onSwatch(c)) : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

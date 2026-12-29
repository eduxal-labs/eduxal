// Long lists load in pages: the first page, then "Show more" (big schools stay fast).

import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_core/eduxal_core.dart' show Ex;

import 'kit.dart';

/// How many rows a list loads at first and each time "Show more" is pressed.
const pageSize = 100;

/// The "Show more" button under a list that has more rows than it shows.
class ShowMore extends StatelessWidget {
  const ShowMore({super.key, required this.onPressed, this.shown, this.label = 'Show more'});
  final VoidCallback onPressed;

  /// How many are shown now, for the small line above the button.
  final int? shown;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      children: [
        if (shown != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('$shown shown', style: Ex.text(size: 12.5, color: kMuted))),
        OutlinedButton(onPressed: onPressed, child: Text(label)),
      ],
    ),
  );
}

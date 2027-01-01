// The page of one part of Settings: a calm column no wider than a line can be read, on the left of a wide screen, scrolling on its own.

import 'package:material_ui/material_ui.dart' hide Icons;

import '../ui/kit.dart';

/// [children] are groups of rows; on a wide screen they keep to a readable width instead of stretching across the page.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SectionPage(
    children: [
      Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
      ),
    ],
  );
}

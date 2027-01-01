// A page with changes that are not kept yet (the timetable while Edit is on) asks here before the app moves away from it by another way than
// Back: another section of the menu, or a jump from a link. The answer is true when it is all right to leave (saved, dropped on purpose, or nothing to keep).

import 'package:eduxal_core/eduxal_core.dart' show ExDialog, showExDialog;
import 'package:material_ui/material_ui.dart' hide Icons;

/// "Keep your changes?" with Save, Don't save and Stay: 'save', 'drop' or 'stay' (null when it is closed another way, which is Stay).
Future<String> askKeep(BuildContext context, String words) async {
  final r = await showExDialog<String>(
    context: context,
    builder: (c) => ExDialog(
      title: const Text('Keep your changes?'),
      content: Text(words),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, 'stay'), child: const Text('Stay')),
        TextButton(onPressed: () => Navigator.pop(c, 'drop'), child: const Text("Don't save")),
        FilledButton(onPressed: () => Navigator.pop(c, 'save'), child: const Text('Save')),
      ],
    ),
  );
  return r ?? 'stay';
}

class LeaveGuard {
  LeaveGuard._();
  static Future<bool> Function()? _ask;

  static bool get active => _ask != null;

  static void set(Future<bool> Function() ask) => _ask = ask;

  /// Takes the guard away, if it is this one.
  static void clear(Future<bool> Function() ask) {
    if (identical(_ask, ask)) _ask = null;
  }

  static Future<bool> ok() async => _ask == null ? true : await _ask!();
}

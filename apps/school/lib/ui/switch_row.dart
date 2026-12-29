// An on/off setting as a real switch: the row shows the state at once (it follows the device's own data, which the
// change writes before it is sent), asks only where turning it off hides things, works offline like any change,
// and if the school refuses it the data goes back by itself and a plain message says so.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../sync/school.dart';
import 'kit.dart';

/// Says so, once, if the school refuses the change that [sync] has just queued: [message] is the plain sentence
/// ("Boarding is back on."). The change's own rows were put back already by the rollback; this only tells the person.
void tellIfRefused(SchoolSync sync, String message) {
  final row = sync.db.first('SELECT id FROM changes WHERE status IN (0, 1) ORDER BY created DESC LIMIT 1');
  final id = row?['id'];
  if (id == null) return;
  void check() {
    final r = sync.db.first('SELECT status, error FROM changes WHERE id = ?', [id]);
    if (r != null && r['status'] == 3) {
      sync.removeListener(check);
      final why = (r['error'] as String?)?.trim();
      toast(why == null || why.isEmpty ? message : '$message $why');
    } else if (r == null || r['status'] == 2) {
      sync.removeListener(check);
    }
  }

  sync.addListener(check);
}

/// One on/off setting. [value] is read from the device's data by the caller (inside a watch), so it flips the moment the
/// change is written and flips back if the school refuses it. [onChanged] gets the wanted state and does the change.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.icon, required this.title, required this.value, required this.onChanged, this.meta, this.tint, this.enabled = true});
  final IconData icon;
  final String title;
  final String? meta;
  final bool value;
  final Tint? tint;
  final bool enabled;
  final void Function(bool next) onChanged;

  @override
  Widget build(BuildContext context) {
    void flip() => onChanged(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: enabled,
      label: title,
      hint: meta,
      onTap: enabled ? flip : null,
      child: ExcludeSemantics(
        child: Item(
          icon: icon,
          tint: tint ?? (value ? Tint.teal : Tint.muted),
          title: title,
          meta: meta,
          onTap: enabled ? flip : null,
          trailing: Switch(value: value, onChanged: enabled ? onChanged : null),
        ),
      ),
    );
  }
}

// Small pieces the work pages share: an icon button that is 44 px (a thumb) on phones and has its tooltip as its label, and the words of
// a question's difficulty.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

/// A round icon button of 44 px with a tooltip that is also its label. [on] shows it as switched on; [primary] is the filled ink one.
class IconBtn extends StatelessWidget {
  const IconBtn({super.key, required this.icon, required this.label, this.onPressed, this.on = false, this.primary = false, this.danger = false, this.busy = false, this.hint, this.size = 44});
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback? onPressed;
  final bool on;
  final bool primary;
  final bool danger;

  /// A small spinner instead of the icon (something is being sent or read).
  final bool busy;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = primary ? (enabled ? Ex.white : Ex.faint) : (danger ? Ex.redInk : (on ? Ex.white : Ex.ink));
    final bg = primary ? (enabled ? Ex.ink : Ex.paper3) : (on ? Ex.ink : Ex.white);
    return ExHint(
      message: label,
      child: Semantics(
        button: true,
        selected: on,
        enabled: enabled,
        label: hint ?? label,
        child: SizedBox(
          width: size,
          height: size,
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.icon), side: BorderSide(color: primary || on ? Ex.ink : Ex.line3)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: busy ? null : onPressed,
              child: Center(
                child: busy
                    ? SizedBox(width: 18, height: 18, child: ExSpinner(strokeWidth: 2, color: fg))
                    : Icon(icon, size: 19, color: enabled ? fg : fg.withValues(alpha: 0.5)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Easy", "Medium" or "Hard" for a question's difficulty (0, 1, 2 and over).
String difficultyWords(int d) => d <= 0 ? 'Easy' : (d == 1 ? 'Medium' : 'Hard');

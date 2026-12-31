// Icons for permission resources and actions, shared by the staff app, the web dashboard and (later)
// the school apps, so an action looks the same everywhere. The table itself is generated into
// icon_map.g.dart from the shared map (Material for Flutter, Lucide for the web).

import 'package:material_ui/material_ui.dart';

import 'icon_map.g.dart';
import 'widgets/controls.dart';

IconData _icon(String symbol) => lucideIcons[symbol] ?? lucideIcons[fallbackActionSymbol]!;

/// The icon for an action; resource-specific overrides first (e.g. tickets.close).
IconData actionIcon(String action, {String? resource}) =>
    _icon((resource == null ? null : overrideSymbols['$resource.$action']) ?? actionSymbols[action] ?? fallbackActionSymbol);

IconData resourceIcon(String resource) => _icon(resourceSymbols[resource] ?? fallbackResourceSymbol);

IconData get guardIcon => _icon(guardSymbol);

/// An action shown as its icon in a rounded square, the name in a tooltip (long-press on phones).
/// on: held (clear, teal); off: not held (greyed). guarded: a small shield in the corner.
class ActionBadge extends StatelessWidget {
  const ActionBadge({super.key, required this.action, this.resource, this.on = true, this.guarded = false, this.tooltip, this.onTap, this.size = 36});
  final String action;
  final String? resource;
  final bool on;
  final bool guarded;
  final String? tooltip;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final box = SizedBox(
      width: size + 4,
      height: size + 4,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFE3F7F2) : const Color(0xFFF6F4EE),
              borderRadius: BorderRadius.circular(size * 0.3),
              border: Border.all(color: on ? const Color(0x8000BFA5) : const Color(0xFFEEEBE3)),
            ),
            child: Icon(
              actionIcon(action, resource: resource),
              size: size * 0.5,
              color: on ? const Color(0xFF00695C) : const Color(0xFFA3A6BB),
            ),
          ),
          if (guarded)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Color(0xFF141A4A), shape: BoxShape.circle),
                child: Icon(guardIcon, size: 10, color: Colors.white),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      label: '$action${guarded ? ', guarded' : ''}${on ? '' : ', not granted'}',
      button: onTap != null,
      child: ExHint(
        message: tooltip ?? action,
        child: onTap == null ? box : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(size * 0.3), child: box),
      ),
    );
  }
}

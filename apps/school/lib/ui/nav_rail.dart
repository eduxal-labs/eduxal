// The sidebar of a wide screen when it is folded to icons only: one icon per menu with its name as a tooltip, a group (People, Finance ...)
// opens a small menu beside its icon, a badge (the number waiting) stays on the icon, and the open place stays marked. Also the numbers
// of the badges (shared with the open sidebar) and what is remembered about the sidebar on this device.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../screens/office.dart' show areaSummary;
import '../screens/staff_invites.dart' show invitesWaiting;
import '../session.dart';
import 'kit.dart';
import 'nav.dart';
import 'scope.dart';
import 'tab_icons.dart';

/// Width of the open sidebar and of the folded one.
const sideOpen = 252.0;
const sideFolded = 72.0;

const _key = 'sidebar';

/// What this person chose for the sidebar on this device: true folded, false open, null nothing yet.
bool? storedFolded() {
  try {
    return switch (session.user.get(_key)) {
      'folded' => true,
      'open' => false,
      _ => null,
    };
  } catch (_) {
    return null; // no signed-in user (a screen test)
  }
}

void storeFolded(bool folded) {
  try {
    session.user.put(_key, folded ? 'folded' : 'open');
  } catch (_) {}
}

/// The numbers on the menus: a menu's own (what its page would say needs a person), and the invites waiting under People > Staff.
Map<String, int> navBadges(SchoolCtx s, List<NavNode> nodes) {
  final out = <String, int>{};
  for (final n in nodes) {
    try {
      final c = areaSummary(s, n.dest).count;
      if (c > 0) out[n.key] = c;
    } catch (_) {}
    for (final c in n.children) {
      if (c.key == 'people.staff.invites' && s.access.anywhere('memberships', 'resend')) {
        final k = invitesWaiting(s.db);
        if (k > 0) out[c.key] = k;
      }
    }
  }
  return out;
}

/// Tables the numbers come from.
const navBadgeTables = {'students', 'invoices', 'payments', 'visits', 'incidents', 'notices', 'reads', 'memberships', 'roles', 'terms', 'exams', 'staff', 'guardians'};

/// The number on an icon: a small round badge at its top right.
class RailBadge extends StatelessWidget {
  const RailBadge({super.key, required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
    padding: const EdgeInsets.symmetric(horizontal: 4),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: Ex.red, borderRadius: BorderRadius.circular(9), border: Border.all(color: Ex.white, width: 1.5)),
    child: Text(count > 99 ? '99+' : '$count', style: Ex.text(size: 10.5, weight: FontWeight.w800, color: Colors.white, height: 1.1)),
  );
}

/// One icon of the folded sidebar.
class RailItem extends StatelessWidget {
  const RailItem({super.key, required this.icon, required this.label, required this.selected, required this.onTap, this.badge = 0, this.group = false});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  /// Opens a menu rather than a page.
  final bool group;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 12),
    child: ExHint(
      message: label,
      preferBelow: false,
      child: Semantics(
        button: true,
        selected: selected,
        label: badge > 0 ? '$label, $badge waiting' : label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: selected ? const Color(0xFFEEF0F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: SizedBox(
              height: 44,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(lightTab(icon), size: 21, color: selected ? Ex.ink : kMuted),
                    if (badge > 0) Positioned(left: 11, top: -9, child: RailBadge(count: badge)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The folded sidebar: Home, then each menu as an icon. [onOpen] gets a destination, [onOpenChild] a place inside one.
class NavRail extends StatelessWidget {
  const NavRail({super.key, required this.nodes, required this.section, required this.childKey, required this.holding, required this.badges, required this.onOpen, this.onOpenChild});
  final List<NavNode> nodes;
  final String section;
  final String? childKey;

  /// The key of the menu that holds the open page (it stays marked).
  final String? holding;
  final Map<String, int> badges;
  final void Function(String key) onOpen;
  final void Function(String key)? onOpenChild;

  void _open(String key) => key.contains('.') && onOpenChild != null ? onOpenChild!(key) : onOpen(key);

  Future<void> _menu(BuildContext context, NavNode n) async {
    final at = rectOf(context);
    if (at == null) return;
    // beside the icon: the menu hangs to the right of it, its top level with the icon
    final side = Rect.fromLTRB(at.right + 6, at.top - 7, at.right + 6, at.top - 7);
    final v = await showExMenu<String>(
      context,
      at: side,
      width: 232,
      label: n.label,
      items: [
        ExMenuItem.header(n.label),
        if (n.page != null) ExMenuItem(n.key, n.page!, icon: n.icon, key: ValueKey('rail-${n.key}-page')),
        for (final c in n.children) ExMenuItem(c.key, badges[c.key] == null ? c.label : '${c.label} · ${badges[c.key]}', icon: c.icon, key: ValueKey('rail-${c.key}')),
      ],
    );
    if (v != null) _open(v);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 12),
    children: [
      RailItem(key: const ValueKey('rail-today'), icon: section == 'today' ? Icons.home : Icons.home_outlined, label: 'Home', selected: section == 'today', onTap: () => onOpen('today')),
      for (final n in nodes)
        if (!n.group)
          RailItem(key: ValueKey('rail-${n.key}'), icon: n.icon, label: n.label, selected: section == n.key, badge: badges[n.key] ?? 0, onTap: () => onOpen(n.key))
        else
          Builder(
            builder: (context) => RailItem(
              key: ValueKey('rail-${n.key == 'teaching' || n.key == 'facilities' || n.key == 'stock' ? n.label : n.key}'),
              icon: n.icon,
              label: n.label,
              group: true,
              selected: holding == n.key,
              badge: badges[n.key] ?? 0,
              onTap: () => _menu(context, n),
            ),
          ),
    ],
  );
}

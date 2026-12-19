// The frame around every page. Desktop: grouped sidebar (collapsible to an icon rail) with the account
// at the bottom, and a top bar with "Search or jump to". Phones: a top bar and a bottom bar with up to
// four sections plus More (a sheet with the rest, the account and "Your access").

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'labels.dart';
import 'names.dart';
import 'nav.dart';
import 'palette.dart';
import 'session.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  bool _rail = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _rail = p.getBool('eduxal.staff.rail') ?? false);
    });
  }

  void _toggleRail() {
    setState(() => _rail = !_rail);
    SharedPreferences.getInstance().then((p) => p.setBool('eduxal.staff.rail', _rail));
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => openPalette(context),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () => openPalette(context),
      },
      child: Focus(
        autofocus: true,
        child: SessionBuilder(
          builder: (context) {
            final current = sectionOf(widget.location)?.id;
            return isWide(context) ? _desktop(context, current) : _phone(context, current);
          },
        ),
      ),
    );
  }

  Widget _desktop(BuildContext context, String? current) {
    final visible = visibleSections();
    return Scaffold(
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: _rail ? 76 : 256,
            decoration: const BoxDecoration(
              color: Ex.paper2,
              border: Border(right: BorderSide(color: Ex.line)),
            ),
            child: SafeArea(
              right: false,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(_rail ? 0 : 18, 16, _rail ? 0 : 8, 10),
                    child: _rail
                        ? Column(
                            children: [
                              const Image(image: Ex.logo, width: 32, height: 32),
                              const SizedBox(height: 6),
                              IconButton(tooltip: 'Expand sidebar', onPressed: _toggleRail, icon: const Icon(Icons.view_sidebar_outlined, size: 20)),
                            ],
                          )
                        : Row(
                            children: [
                              const Image(image: Ex.logo, width: 32, height: 32),
                              const SizedBox(width: 10),
                              const _Wordmark(),
                              const Spacer(),
                              IconButton(tooltip: 'Collapse sidebar', onPressed: _toggleRail, icon: const Icon(Icons.view_sidebar_outlined, size: 20)),
                            ],
                          ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.symmetric(horizontal: _rail ? 12 : 12, vertical: 4),
                      children: [
                        for (final g in groups)
                          if (visible.any((s) => s.group == g)) ...[
                            if (g != 'Overview')
                              _rail
                                  ? const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8), child: Divider())
                                  : Padding(
                                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
                                      child: Text(
                                        g.toUpperCase(),
                                        style: Ex.text(size: 11, weight: FontWeight.w700, color: Ex.faint).copyWith(letterSpacing: 0.8),
                                      ),
                                    ),
                            for (final s in visible.where((s) => s.group == g)) _NavItem(section: s, active: current == s.id, rail: _rail),
                          ],
                      ],
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: _AccountButton(rail: _rail),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Ex.line)),
                  ),
                  alignment: Alignment.centerLeft,
                  child: _SearchTrigger(onTap: () => openPalette(context)),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _phone(BuildContext context, String? current) {
    final visible = visibleSections();
    final bottom = visible.take(4).toList();
    final rest = visible.skip(4).toList();
    final idx = bottom.indexWhere((s) => s.id == current);
    final account = session.account;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            Image(image: Ex.logo, width: 30, height: 30),
            SizedBox(width: 8),
            _Wordmark(),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Search or jump to', onPressed: () => openPalette(context), icon: const Icon(Icons.search)),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkResponse(
              onTap: () => _moreSheet(context, rest, current),
              child: Semantics(
                label: 'Account and more',
                button: true,
                child: PersonAvatar(name: account?.str('name') ?? '?', id: account?.s('id'), photo: account?.n('photo'), size: 34),
              ),
            ),
          ),
        ],
      ),
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx >= 0 ? idx : bottom.length,
        onDestinationSelected: (i) {
          if (i < bottom.length) {
            context.go(bottom[i].path);
          } else {
            _moreSheet(context, rest, current);
          }
        },
        destinations: [
          for (final s in bottom) NavigationDestination(icon: Icon(s.icon), label: s.short),
          const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }

  void _moreSheet(BuildContext context, List<Section> rest, String? current) {
    final account = session.account;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (c, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          children: [
            for (final s in rest)
              ListTile(
                leading: Icon(s.icon, color: current == s.id ? Ex.tealInk : null),
                title: Text(s.label),
                selected: current == s.id,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () {
                  Navigator.of(c).pop();
                  context.go(s.path);
                },
              ),
            const Divider(height: 24),
            ListTile(
              leading: PersonAvatar(name: account?.str('name') ?? '?', id: account?.s('id'), photo: account?.n('photo'), size: 38),
              title: Text(account?.str('name') ?? ''),
              subtitle: Text(account?.obj('staff')?.str('title') ?? 'Staff'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(c).pop();
                      context.go('/account');
                    },
                    child: const Text('Profile'),
                  ),
                  const SizedBox(width: 6),
                  Tip(icon: Icons.logout, label: 'Sign out', onPressed: () => session.signOut()),
                ],
              ),
            ),
            const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 0), child: AccessLines()),
          ],
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('eduxal', style: Ex.heading(size: 20, weight: FontWeight.w800)),
      const SizedBox(width: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(6)),
        child: Text(
          'staff',
          style: Ex.text(size: 11.5, weight: FontWeight.w700, color: Ex.tealInk),
        ),
      ),
    ],
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.section, required this.active, required this.rail});
  final Section section;
  final bool active;
  final bool rail;
  @override
  Widget build(BuildContext context) {
    final item = Material(
      color: active ? Ex.white : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: active ? Ex.line : Colors.transparent),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go(section.path),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: rail ? 0 : 12, vertical: 10),
          child: Row(
            mainAxisAlignment: rail ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(section.icon, size: 21, color: active ? Ex.tealInk : Ex.muted),
              if (!rail) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
                    style: Ex.text(size: 14.5, weight: active ? FontWeight.w700 : FontWeight.w500, color: active ? Ex.ink : Ex.ink2),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Semantics(
        selected: active,
        child: rail ? Tooltip(message: section.label, preferBelow: false, child: item) : item,
      ),
    );
  }
}

class _SearchTrigger extends StatelessWidget {
  const _SearchTrigger({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: Container(
      width: 420,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Ex.line3),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 19, color: Ex.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Search or jump to…', style: Ex.text(size: 14, color: Ex.muted)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              border: Border.all(color: Ex.line3),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              Theme.of(context).platform == TargetPlatform.macOS ? '⌘K' : 'Ctrl K',
              style: Ex.text(size: 11.5, weight: FontWeight.w600, color: Ex.muted),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.rail});
  final bool rail;
  @override
  Widget build(BuildContext context) {
    final a = session.account;
    final name = a?.str('name') ?? 'Account';
    return MenuAnchor(
      alignmentOffset: const Offset(0, 8),
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Ex.white),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Ex.line),
          ),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(12)),
      ),
      menuChildren: [
        SizedBox(
          width: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: Ex.strong),
              Text(
                [
                  a?.str('phone'),
                  if (a?.obj('staff') != null) a!.obj('staff')!.str('title'),
                  if (a?.obj('staff') != null) label(staffStatus, a!.obj('staff')!.n('status')).$1,
                ].whereType<String>().join(' · '),
                style: Ex.mutedSmall,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        MenuItemButton(leadingIcon: const Icon(Icons.person_outline, size: 18), onPressed: () => context.go('/account'), child: const Text('Profile')),
        MenuItemButton(
          leadingIcon: const Icon(Icons.devices_outlined, size: 18),
          onPressed: () => context.go('/account?sessions=1'),
          child: const Text('My sessions'),
        ),
        const SizedBox(
          width: 300,
          child: Padding(padding: EdgeInsets.symmetric(vertical: 8), child: AccessLines(maxHeight: 180)),
        ),
        MenuItemButton(leadingIcon: const Icon(Icons.logout, size: 18), onPressed: () => session.signOut(), child: const Text('Sign out')),
      ],
      builder: (context, ctl, _) => Tooltip(
        message: rail ? name : '',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => ctl.isOpen ? ctl.close() : ctl.open(),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              mainAxisAlignment: rail ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                PersonAvatar(name: name, id: a?.s('id'), photo: a?.n('photo'), size: 36),
                if (!rail) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: Ex.text(size: 14, weight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          a?.obj('staff')?.str('title') ?? 'Staff',
                          style: Ex.text(size: 12.5, color: Ex.muted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.unfold_more, size: 18, color: Ex.muted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your access": every resource and the actions held on it.
class AccessLines extends StatelessWidget {
  const AccessLines({super.key, this.maxHeight});
  final double? maxHeight;
  @override
  Widget build(BuildContext context) {
    final lines = session.accessSummary();
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lines.isEmpty) Text('No permissions yet. Ask an Admin for a role.', style: Ex.mutedSmall),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${l.$1}  ',
                    style: Ex.text(size: 12.5, weight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: l.$2.join(', '),
                    style: Ex.text(size: 12.5, color: Ex.muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Your access',
                style: Ex.text(size: 13, weight: FontWeight.w700),
              ),
              TextSpan(
                text: ' · ${session.roleLine}',
                style: Ex.text(size: 13, color: Ex.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (maxHeight != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight!),
            child: SingleChildScrollView(child: list),
          )
        else
          list,
      ],
    );
  }
}

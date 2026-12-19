// The frame around every page. Desktop: grouped sidebar (collapsible to an icon rail) with the account
// at the bottom, and a top bar with "Search or jump to". Phones: a top bar and a bottom bar with up to
// four sections plus More (a sheet with the rest, the account and "Your access").

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'labels.dart';
import 'names.dart';
import 'nav.dart';
import 'palette.dart';
import 'pages/account.dart';
import 'permissions.dart';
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
                    padding: EdgeInsets.fromLTRB(_rail ? 0 : 16, 14, _rail ? 0 : 8, 6),
                    child: _rail
                        ? Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: const Image(image: Ex.logo, width: 32, height: 32),
                              ),
                              const SizedBox(height: 6),
                              IconButton(tooltip: 'Expand sidebar', onPressed: _toggleRail, icon: const Icon(Icons.view_sidebar_outlined, size: 20)),
                            ],
                          )
                        : Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: const Image(image: Ex.logo, width: 32, height: 32),
                              ),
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
                                      padding: const EdgeInsets.fromLTRB(10, 14, 10, 4),
                                      child: Text(
                                        g.toUpperCase(),
                                        style: Ex.text(size: 12, weight: FontWeight.w700, color: Ex.muted).copyWith(letterSpacing: 0.72),
                                      ),
                                    ),
                            for (final s in visible.where((s) => s.group == g)) _NavItem(section: s, active: current == s.id, rail: _rail),
                          ],
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    padding: const EdgeInsets.only(top: 10),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Ex.line)),
                    ),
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
                  height: 67,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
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
        title: Row(
          children: [
            const Image(image: Ex.logo, width: 30, height: 30),
            const SizedBox(width: 8),
            // Phones show the wordmark alone, as the web's top bar.
            Text('eduxal', style: Ex.heading(size: 19, weight: FontWeight.w800)),
          ],
        ),
        actions: [
          Tip(icon: Icons.search, label: 'Search or jump to', onPressed: () => openPalette(context)),
          const SizedBox(width: 8),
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
    // As the web's More sheet: compact 48px rows, muted icons, the open section on white;
    // then the account row with a sign-out button, and the account items.
    Widget item(BuildContext c, IconData icon, String text, VoidCallback run, {bool active = false}) => Material(
      color: active ? Ex.white : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(c).pop();
          run();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: Ex.muted),
              const SizedBox(width: 14),
              Expanded(child: Text(text, style: Ex.text(size: 15, weight: active ? FontWeight.w600 : FontWeight.w500))),
            ],
          ),
        ),
      ),
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Ex.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      builder: (c) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        children: [
          for (final s in rest) item(c, s.icon, s.label, () => context.go(s.path), active: current == s.id),
          Container(
            margin: const EdgeInsets.only(top: 6, bottom: 2),
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Ex.line))),
            child: Row(
              children: [
                PersonAvatar(name: account?.str('name') ?? '?', id: account?.s('id'), photo: account?.n('photo'), size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(account?.str('name') ?? '', style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                      Text(account?.obj('staff')?.str('title') ?? 'Staff', style: Ex.mutedSmall),
                    ],
                  ),
                ),
                Tip(icon: LucideIcons.logOut, label: 'Sign out', onPressed: () => session.signOut()),
              ],
            ),
          ),
          item(c, LucideIcons.user, 'Profile', () => openProfile(context)),
          item(c, LucideIcons.smartphone, 'Sessions', () => openSessions(context)),
          item(c, LucideIcons.shield, 'Permissions', () => openPermissions(context)),
          item(c, LucideIcons.download, 'Get the app', () => launchUrl(Uri.parse('https://app.eduxal.com/downloads'), mode: LaunchMode.externalApplication)),
        ],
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
      Text('eduxal', style: Ex.heading(size: 19, weight: FontWeight.w800)),
      const SizedBox(width: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(999)),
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
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: active ? Ex.line : Colors.transparent),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        hoverColor: Ex.paper3,
        onTap: () => context.go(section.path),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: EdgeInsets.symmetric(horizontal: rail ? 0 : 10),
          child: Row(
            mainAxisAlignment: rail ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(section.icon, size: 20, color: active ? Ex.tealInk : Ex.muted),
              if (!rail) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
                    style: Ex.text(size: 14.5, weight: active ? FontWeight.w600 : FontWeight.w500),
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
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Semantics(
        selected: active,
        child: rail ? Tooltip(message: section.label, child: item) : item,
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
      width: 480,
      height: 42,
      padding: const EdgeInsets.fromLTRB(16, 0, 10, 0),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Ex.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 18, color: Ex.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Search or jump to…', style: Ex.text(size: 15, color: Ex.muted)),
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
              const SizedBox(height: 12),
              const Divider(height: 1, color: Ex.line2),
              const SizedBox(height: 8),
            ],
          ),
        ),
        MenuItemButton(leadingIcon: const Icon(LucideIcons.user, size: 18), onPressed: () => openProfile(context), child: const Text('Profile')),
        MenuItemButton(leadingIcon: const Icon(LucideIcons.smartphone, size: 18), onPressed: () => openSessions(context), child: const Text('Sessions')),
        MenuItemButton(leadingIcon: const Icon(LucideIcons.shield, size: 18), onPressed: () => openPermissions(context), child: const Text('Permissions')),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.download, size: 18),
          onPressed: () => launchUrl(Uri.parse('https://app.eduxal.com/downloads'), mode: LaunchMode.externalApplication),
          child: const Text('Get the app'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: SizedBox(
            width: 300,
            child: OutlinedButton.icon(
              onPressed: () => session.signOut(),
              icon: const Icon(LucideIcons.logOut, size: 18),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(shape: const StadiumBorder(), minimumSize: const Size.fromHeight(40)),
            ),
          ),
        ),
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
                  const Icon(LucideIcons.chevronUp, size: 18, color: Ex.muted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

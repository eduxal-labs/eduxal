// The frame around every page. Desktop: grouped sidebar (collapsible to an icon rail) with the account
// at the bottom, and a top bar with "Search or jump to". Phones: a top bar and a bottom bar with up to
// four sections plus More (a sheet with the rest, the account and "Your access").

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'names.dart';
import 'nav.dart';
import 'notify.dart';
import 'palette.dart';
import 'pages/account.dart';
import 'permissions.dart';
import 'offline/offline.dart';
import 'session.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.location, required this.full, required this.child});
  final String location;

  /// The location with its query (filters), for the Back trail.
  final String full;
  final Widget child;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  bool _rail = false;

  /// Back: the page before this one, else [fallback].
  void _back(String fallback) => context.go(trailBack() ?? fallback);

  @override
  void didUpdateWidget(Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.full != widget.full) trailRecord(widget.full);
  }

  @override
  void initState() {
    super.initState();
    trailRecord(widget.full);
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _rail = p.getBool('eduxal.staff.rail') ?? false);
    });
    // Ask for notifications once, after the first frame of the signed-in app.
    WidgetsBinding.instance.addPostFrameCallback((_) => askNotifications());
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

  /// A section the person's roles don't open (a link or an old bookmark) shows one clear "No access" page
  /// instead of its tabs over an error.
  /// A section the person's roles don't open (an old link, or access changed while it was open) is never
  /// shown: they go to the overview, which everyone has (Geek, Dec 25).
  Widget get _gated {
    final path = Uri.parse(widget.location).path;
    final s = sectionOf(path);
    final more = path == '/more' && visibleSections().length <= bottomSections(visibleSections()).length;
    if ((s == null || s.visible()) && !more) return LivePage(location: widget.location, child: widget.child);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/');
    });
    return const SizedBox.shrink();
  }

  Widget _desktop(BuildContext context, String? current) {
    final visible = visibleSections();
    return Scaffold(
      floatingActionButton: const Padding(padding: EdgeInsets.all(16), child: _PageFab()),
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
            // As the web: no top bar; Ctrl/Cmd+K opens the palette.
            child: _gated,
          ),
        ],
      ),
    );
  }

  Widget _phone(BuildContext context, String? current) {
    final visible = visibleSections();
    final bottom = bottomSections(visible);
    final rest = visible.skip(bottom.length).toList();
    final account = session.account;
    final path = widget.location;
    // As the web: Profile and sections reached from More open with a back button and no bottom bar.
    final inRest = rest.where((s) => s.id == current).firstOrNull;
    final sub = path == '/profile'
        ? ('Profile', '/')
        : inRest != null
        ? (inRest.label, '/more')
        : null;
    final idx = path == '/more' && rest.isNotEmpty ? bottom.length : bottom.indexWhere((s) => s.id == current);
    // As the web's .tk.open .tk-pane: an open review covers the whole screen, with its own back button.
    if (RegExp(r'^/reviews/[^/]+/[^/]+').hasMatch(path)) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go(trailBack() ?? '/reviews');
        },
        child: Scaffold(body: _gated),
      );
    }
    // The phone's own back: the same as the Back arrow; on a tab other than Home, go Home; on Home, leave.
    return PopScope(
      canPop: sub == null && path == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (sub != null) {
          _back(sub.$2);
        } else {
          context.go('/');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: sub == null ? 0 : 4,
          automaticallyImplyLeading: false,
          // Tabs: the logo at the left edge and "Eduxal" centred in the whole bar (Geek, Dec 20).
          leading: sub == null
              ? const Padding(
                  padding: EdgeInsets.only(left: 16),
                  child: Center(child: Image(image: Ex.logo, width: 30, height: 30)),
                )
              : null,
          leadingWidth: sub == null ? 52 : null,
          centerTitle: sub == null,
          title: sub == null
              ? Text('Eduxal', style: Ex.heading(size: 19, weight: FontWeight.w800))
              : Row(
                  children: [
                    BackSquare(onPressed: () => _back(sub.$2)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(sub.$1, style: Ex.heading(size: 18), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
          actions: [
            // The page's own icon actions (PageHead on phones), before the avatar.
            ValueListenableBuilder<Widget?>(
              valueListenable: pageBar,
              builder: (context, bar, _) => bar == null ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(right: 10), child: bar),
            ),
            if (path != '/profile')
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkResponse(
                  onTap: () => context.go('/profile'),
                  child: Semantics(
                    label: 'Profile',
                    button: true,
                    child: PersonAvatar(name: account?.str('name') ?? '?', id: account?.s('id'), photo: account?.n('photo'), size: 36),
                  ),
                ),
              ),
          ],
        ),
        body: _gated,
        // The page's main action floats at the bottom right.
        floatingActionButton: const _PageFab(),
        bottomNavigationBar: sub != null
            ? null
            : CurveBar(
                selected: idx >= 0 ? idx : (rest.isNotEmpty ? bottom.length : 0),
                onSelected: (i) => context.go(i < bottom.length ? bottom[i].path : '/more'),
                items: [for (final s in bottom) (s.icon, s.short), if (rest.isNotEmpty) (Icons.more_horiz, 'More')],
              ),
      ),
    );
  }
}

/// Phones: every section not in the bottom bar, grouped as in the sidebar, each opening its page.
Future<Json?>? _counts;
const _countKeys = {'schools': 'schools', 'support': 'users', 'curriculum': 'curriculums', 'testimonials': 'testimonials', 'staff': 'staff'};

class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) {
    // Wide screens have the sidebar instead (as the web, /more goes home there).
    if (isWide(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/');
      });
      return const SizedBox.shrink();
    }
    final visible = visibleSections();
    final rest = visible.skip(bottomSections(visible).length).toList();
    // Counts beside each row, as in the customer app's More (Geek, Dec 21). Keys the caller may not
    // list are absent, so those rows show no number.
    _counts ??= api.counts().then<Json?>((v) => v, onError: (_) => null);
    return FutureBuilder<Json?>(
      future: _counts,
      builder: (context, snap) {
        String? count(Section s) {
          final key = _countKeys[s.id];
          final n = key == null ? null : snap.data?.n(key);
          return n == null ? null : NumberFormat.decimalPattern().format(n);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          children: [
            for (final g in groups)
              if (rest.any((s) => s.group == g)) ...[
                Caps(g),
                Group(
                  children: [
                    for (final s in rest.where((s) => s.group == g)) Entry(icon: s.icon, title: s.label, value: count(s), onTap: () => context.go(s.path)),
                  ],
                ),
              ],
          ],
        );
      },
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();
  @override
  Widget build(BuildContext context) => Text('Eduxal', style: Ex.heading(size: 19, weight: FontWeight.w800));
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
        padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
      ),
      // As the web: a small menu with exactly three rows, each opening its side sheet.
      menuChildren: [
        for (final (icon, text, run) in <(IconData, String, VoidCallback)>[
          (LucideIcons.user, 'Profile', () => openProfile(context)),
          (LucideIcons.smartphone, 'Sessions', () => openSessions(context)),
          (LucideIcons.shield, 'Permissions', () => openPermissions(context)),
        ])
          SizedBox(
            width: 196,
            child: MenuItemButton(leadingIcon: Icon(icon, size: 18), onPressed: run, child: Text(text)),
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

/// The current page's floating button ([pageFab]), if it has one.
class _PageFab extends StatelessWidget {
  const _PageFab();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([pageFab, emptyAdds]),
    builder: (context, _) => emptyAdds.value > 0 ? const SizedBox.shrink() : (pageFab.value ?? const SizedBox.shrink()),
  );
}

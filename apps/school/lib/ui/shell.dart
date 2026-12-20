// Inside a school: one merged home built from what the user can do (not a role switcher).
// Sections in a fixed order: Today, Children, Classes, Office, School (at most 5, so the phone
// bar never needs More). A user holding exactly one Office area gets that area's name as the tab
// (Fees, Health, Discipline). Guardians and staff with no role get a single page with no bar.
// Phone: bottom bar, school name in the header goes back to all schools.
// Desktop: sidebar with the school switcher on top and the account at the bottom, search on top.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/db.dart';
import '../session.dart';
import '../sync/school.dart';
import 'account.dart';
import 'kit.dart';
import 'section_history.dart';
import 'photo.dart' show MyPhoto;
import 'logo.dart';
import 'scope.dart';
import 'search.dart';
import 'notifications.dart';
import '../screens/routes.dart';
import '../screens/today.dart';
import '../screens/children.dart';
import '../screens/classes.dart';
import '../screens/classes_scan.dart' show ScanUploads;
import '../screens/office.dart';
import '../screens/school_tab.dart';

class Section {
  const Section(this.key, this.label, this.icon, this.selectedIcon);
  final String key;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _accessTables = {'_ready', 'memberships', 'roles', 'relations', 'permissions', 'allocations', 'guardians', 'assignments', 'students'};

const _areaIcons = {
  'people': Icons.badge_outlined,
  'roles': Icons.key_outlined,
  'students': Icons.groups_outlined,
  'terms': Icons.event_outlined,
  'exams': Icons.description_outlined,
  'fees': Icons.account_balance_wallet_outlined,
  'notices': Icons.campaign_outlined,
  'health': Icons.medical_services_outlined,
  'discipline': Icons.flag_outlined,
};
IconData areaIcon(String key) => _areaIcons[key] ?? Icons.grid_view_outlined;

List<Section> sectionsFor(Access a) {
  final areas = a.officeAreas;
  return [
    const Section('today', 'Today', Icons.home_outlined, Icons.home),
    if (a.hasChildren) const Section('children', 'Children', Icons.family_restroom_outlined, Icons.family_restroom),
    if (a.hasClasses) const Section('classes', 'Classes', Icons.menu_book_outlined, Icons.menu_book),
    if (areas.length == 1)
      Section('office', areas.first.title == 'Terms and timetable' ? 'Terms' : areas.first.title.split(' ').first, areaIcon(areas.first.key), areaIcon(areas.first.key))
    else if (areas.isNotEmpty)
      const Section('office', 'Office', Icons.grid_view_outlined, Icons.grid_view),
    const Section('school', 'School', Icons.account_balance_outlined, Icons.account_balance),
  ];
}

class SchoolShell extends StatefulWidget {
  const SchoolShell({super.key, required this.schoolId, this.initialSection, this.initialScreen});
  final String schoolId;

  /// Development (START): section or Office area to open, and a screen key from routes.dart.
  final String? initialSection;
  final String? initialScreen;
  @override
  State<SchoolShell> createState() => _SchoolShellState();
}

class _SchoolShellState extends State<SchoolShell> {
  String _section = 'today';
  String? _openArea;
  final _history = SectionHistory();
  var _content = GlobalKey<NavigatorState>();
  final _pageKey = GlobalKey();

  late SchoolSync _sync = session.school(widget.schoolId);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // scanned sheets kept on this device upload whenever this school is online
    ScanUploads.watch(_sync);
    final s = widget.initialSection;
    if (s != null) {
      if (_areaKeys.contains(s)) {
        _section = 'office';
        _openArea = s;
      } else {
        _section = s;
      }
    }
  }

  @override
  void didUpdateWidget(covariant SchoolShell old) {
    super.didUpdateWidget(old);
    if (old.schoolId != widget.schoolId) {
      _sync = session.school(widget.schoolId);
      ScanUploads.watch(_sync);
      _section = 'today';
    }
  }

  Spot get _here => (section: _section, area: _openArea);

  Spot _placeOf(String key) => _areaKeys.contains(key) ? (section: 'office', area: key) : (section: key, area: null);

  void _go(Spot p) => setState(() {
    _section = p.section;
    _openArea = p.area;
    _content = GlobalKey<NavigatorState>();
  });

  /// A tab in the bottom bar or sidebar: starts fresh; tapping the open tab goes to its top.
  void _tab(String key) {
    _history.tab();
    if (key == _section && _openArea == null) {
      _content.currentState?.popUntil((r) => r.isFirst);
      return;
    }
    _go(_placeOf(key));
  }

  /// A jump from inside a page: Back returns to where it came from.
  void _select(String key) {
    final to = _placeOf(key);
    if (to == _here) {
      _content.currentState?.popUntil((r) => r.isFirst);
      return;
    }
    _history.jump(_here, to);
    _go(to);
  }

  /// Back inside the school: true when it went to an earlier screen.
  bool _back() {
    final p = _history.back();
    if (p == null) return false;
    _go(p);
    return true;
  }

  Set<String> get _areaKeys => {for (final a in areas) a.key};

  @override
  Widget build(BuildContext context) {
    final school = session.user.school(widget.schoolId);
    final name = (school?['name'] as String?) ?? 'School';
    return Watch<Access>(
      db: _sync.db,
      tables: _accessTables,
      query: (db) => Access.compute(db, session.myId, Catalogue.current!, _sync.ready),
      builder: (context, access) {
        final sections = sectionsFor(access);
        final single = !access.hasClasses && !access.hasOffice;
        if (!sections.any((s) => s.key == _section)) {
          final was = _section;
          _section = 'today';
          _openArea = null;
          _history.tab();
          if (was != 'today') {
            WidgetsBinding.instance.addPostFrameCallback((_) => toast('Your access changed, so that section is no longer here. Work you did before is still sent.'));
          }
        }
        final ctx = SchoolCtx(
          id: widget.schoolId,
          name: name,
          sync: _sync,
          access: access,
          currency: _currency(school?['country'] as String?),
          openSection: _select,
        );
        final page = _page(single, access);
        if (!_started && widget.initialScreen != null) {
          _started = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final c = isWide(context) ? _content.currentContext : _pageKey.currentContext;
            if (c != null && mounted) devOpen(c, ctx, widget.initialScreen!);
          });
        }
        return School(
          ctx: ctx,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => openSearch(context, ctx),
              const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () => openSearch(context, ctx),
            },
            child: Focus(
              autofocus: true,
              child: isWide(context) ? _desktop(ctx, sections, single, page) : _phone(ctx, sections, single, page),
            ),
          ),
        );
      },
    );
  }

  Widget _page(bool single, Access access) {
    if (single) return const TodayScreen(single: true);
    return switch (_section) {
      'children' => const ChildrenScreen(),
      'classes' => const ClassesScreen(),
      'office' => OfficeScreen(openArea: _openArea),
      'school' => const SchoolTab(),
      _ => const TodayScreen(),
    };
  }

  /// Desktop drill-downs stack inside the content area; switching section starts fresh.
  Widget _nested(SchoolCtx ctx, Widget page) => Navigator(
    key: _content,
    onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => School(ctx: ctx, child: page)),
  );

  Widget _phone(SchoolCtx ctx, List<Section> sections, bool single, Widget page) {
    final idx = sections.indexWhere((s) => s.key == _section).clamp(0, sections.length - 1);
    // system Back and the app bar arrow both return to the screen you jumped from first
    return PopScope(
      canPop: !_history.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: _history.canGoBack
            ? IconButton(tooltip: 'Back', onPressed: _back, icon: const Icon(Icons.arrow_back))
            : IconButton(tooltip: 'All your schools', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back)),
        title: InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          child: Row(
            children: [
              SchoolLogo(name: ctx.name, id: ctx.id, size: 30),
              const SizedBox(width: 10),
              // inside an Office area the bar names the area (the page itself has no second title)
              Expanded(
                child: Text(
                  _openArea == null ? ctx.name : (areas.where((a) => a.key == _openArea).map((a) => a.title).firstOrNull ?? ctx.name),
                  style: Ex.heading(size: 16.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(tooltip: 'Search', onPressed: () => openSearch(context, ctx), icon: const Icon(Icons.search)),
          NotificationsButton(ctx: ctx),
          _SyncAvatar(sync: _sync),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          _OfflineBar(sync: _sync),
          Expanded(child: KeyedSubtree(key: _pageKey, child: page)),
        ],
      ),
      bottomNavigationBar: single || sections.length < 2
          ? null
          : CurveBar(
              items: [for (final s in sections) (s.selectedIcon, s.label)],
              selected: idx,
              onSelected: (i) => _tab(sections[i].key),
            ),
      ),
    );
  }

  Widget _desktop(SchoolCtx ctx, List<Section> sections, bool single, Widget page) {
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 252,
            decoration: const BoxDecoration(color: Ex.white, border: Border(right: BorderSide(color: kCardBorder))),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SchoolSwitcher(current: ctx),
                  const SizedBox(height: 8),
                  if (!single)
                    for (final s in sections) ...[
                      _NavItem(icon: s.key == _section ? s.selectedIcon : s.icon, label: s.label, selected: s.key == _section && _openArea == null || s.key == 'office' && _section == 'office', onTap: () => _tab(s.key)),
                      if (s.key == 'office' && _section == 'office' && ctx.access.officeAreas.length > 1)
                        for (final a in ctx.access.officeAreas) _NavItem(icon: areaIcon(a.key), label: a.title, selected: _openArea == a.key, onTap: () => _tab(a.key), indent: true),
                    ],
                  const Spacer(),
                  const Divider(height: 1, color: kLine),
                  _AccountTile(sync: _sync),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: const BoxDecoration(color: kBg, border: Border(bottom: BorderSide(color: kLine))),
                  child: Row(
                    children: [
                      if (_history.canGoBack) ...[
                        IconButton(tooltip: 'Back', onPressed: _back, icon: const Icon(Icons.arrow_back)),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 420,
                            height: 40,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                backgroundColor: Ex.white,
                                foregroundColor: kMuted,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => openSearch(context, ctx),
                              icon: const Icon(Icons.search, size: 19),
                              label: Row(
                                children: [
                                  Text('Search or jump to…', style: Ex.text(size: 14, color: kMuted)),
                                  const Spacer(),
                                  Text('Ctrl K', style: Ex.text(size: 12, weight: FontWeight.w600, color: Ex.faint)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      _SyncChip(sync: _sync),
                      const SizedBox(width: 8),
                      NotificationsButton(ctx: ctx),
                    ],
                  ),
                ),
                _OfflineBar(sync: _sync),
                Expanded(child: _nested(ctx, page)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _currency(String? country) => switch (country) {
  'KE' => 'KSh',
  'UG' => 'USh',
  'TZ' => 'TSh',
  'SO' => 'SOS',
  'ET' => 'Br',
  'NG' => '₦',
  'GH' => 'GH₵',
  'ZA' => 'R',
  _ => 'KSh',
};

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap, this.indent = false});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool indent;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(indent ? 26 : 10, 1, 10, 1),
    child: Material(
      color: selected ? const Color(0xFFEEF0F6) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: indent ? 8 : 11),
          child: Row(
            children: [
              Icon(icon, size: indent ? 18 : 21, color: selected ? Ex.ink : kMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: Ex.text(size: indent ? 13.5 : 14.5, weight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? Ex.ink : kBody)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SchoolSwitcher extends StatelessWidget {
  const _SchoolSwitcher({required this.current});
  final SchoolCtx current;
  @override
  Widget build(BuildContext context) {
    final others = session.user.schools().where((s) => s['membership'] == 1 && s['id'] != current.id).toList();
    return PopupMenuButton<String>(
      tooltip: 'Switch school',
      offset: const Offset(12, 64),
      onSelected: (id) {
        if (id == '*') {
          Navigator.of(context).maybePop();
        } else {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SchoolShell(schoolId: id)));
        }
      },
      itemBuilder: (c) => [
        for (final s in others)
          PopupMenuItem(
            value: s['id'] as String,
            child: Row(children: [SchoolLogo(name: s['name'] as String, id: s['id'] as String, size: 26), const SizedBox(width: 10), Text(s['name'] as String)]),
          ),
        const PopupMenuItem(value: '*', child: Row(children: [Icon(Icons.apps, size: 20), SizedBox(width: 12), Text('All your schools')])),
      ],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 12, 10),
        child: Row(
          children: [
            SchoolLogo(name: current.name, id: current.id, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text(current.name, style: Ex.heading(size: 15.5), maxLines: 2, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.unfold_more, size: 18, color: kMuted),
          ],
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.sync});
  final SchoolSync sync;
  @override
  Widget build(BuildContext context) {
    final name = session.account.str('name');
    return InkWell(
      onTap: () => openAccount(context, school: School.of(context)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const MyPhoto(size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: Ex.text(size: 14, weight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                  ListenableBuilder(
                    listenable: sync,
                    builder: (context, _) => Text(syncLine(sync), style: Ex.text(size: 12, color: kMuted)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String syncLine(SchoolSync s) => switch (s.link) {
  Link.live => s.waiting > 0 ? 'Sending ${s.waiting}…' : 'Up to date',
  Link.syncing => 'Syncing…',
  Link.connecting => 'Connecting…',
  Link.offline => s.waiting > 0 ? 'Offline · ${s.waiting} waiting' : 'Offline',
};

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.sync});
  final SchoolSync sync;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sync,
    builder: (context, _) {
      final off = sync.link == Link.offline;
      return TextButton.icon(
        onPressed: () => openAccount(context, school: School.of(context)),
        icon: Icon(off ? Icons.cloud_off : Icons.cloud_done_outlined, size: 18, color: off ? Tint.amber.fg : Tint.teal.fg),
        label: Text(syncLine(sync), style: Ex.text(size: 13, weight: FontWeight.w600, color: off ? Tint.amber.fg : Tint.teal.fg)),
      );
    },
  );
}

class _SyncAvatar extends StatelessWidget {
  const _SyncAvatar({required this.sync});
  final SchoolSync sync;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sync,
      builder: (context, _) => IconButton(
        tooltip: 'Your account · ${syncLine(sync)}',
        onPressed: () => openAccount(context, school: School.of(context)),
        icon: Badge(
          isLabelVisible: sync.waiting > 0 || sync.link == Link.offline,
          backgroundColor: Ex.amberInk,
          smallSize: 9,
          child: const MyPhoto(size: 30),
        ),
      ),
    );
  }
}

class _OfflineBar extends StatelessWidget {
  const _OfflineBar({required this.sync});
  final SchoolSync sync;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sync,
    builder: (context, _) => sync.link != Link.offline
        ? const SizedBox.shrink()
        : Container(
            width: double.infinity,
            color: Tint.amber.bg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Offline. Your work is saved on this device and sends later.', style: Ex.text(size: 13, weight: FontWeight.w600, color: Tint.amber.fg)),
          ),
  );
}

/// Keeps a tick going so "Now" cards and countdowns stay current.
class Ticker extends StatefulWidget {
  const Ticker({super.key, required this.builder, this.every = const Duration(minutes: 1)});
  final WidgetBuilder builder;
  final Duration every;
  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(widget.every, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}


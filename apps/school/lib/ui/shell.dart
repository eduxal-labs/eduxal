// Inside a school: one merged home built from what the user can do (not a role switcher).
// Every place the user may open is a destination (Home, Children, Classes, each Office area,
// School). Phone: Home plus the three most relevant for their roles in the bottom bar, and More
// for the rest, grouped like the Console's More page; a destination opened from More (or a link)
// is a full page with a back button and no bar. Guardians and staff with no role get a single page.
// Desktop: sidebar with every destination in its group, the school switcher on top and the account
// at the bottom, search on top.

import '../screens/academics.dart';
import '../screens/children_data.dart' show currentTerm;
import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/records_tables.dart' show recordTables;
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
import '../online/lessons_page.dart';
import '../online/manage_page.dart';
import '../online/online_data.dart' show isOnline, isTestSchool, schoolKind;
import '../online/practice.dart' show AnswerUploads;
import '../screens/routes.dart';
import '../screens/today.dart';
import '../screens/audit_page.dart' show AuditPage;
import '../screens/children.dart';
import '../screens/classes.dart';
import '../screens/classes_scan.dart' show ScanUploads;
import '../screens/finance.dart';
import '../screens/finance_data.dart' show hasFinance;
import '../screens/requests.dart';
import '../screens/staff_pay.dart';
import '../screens/file_queue.dart';
import '../screens/office.dart';
import '../screens/mpesa.dart' show ChannelsPage;
import '../screens/office_fees.dart' show FeesArea;
import '../screens/records.dart' show recordKeys, recordPage, recordsLink;
import '../screens/school_tab.dart';

class Section {
  const Section(this.key, this.label, this.icon, this.selectedIcon);
  final String key;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _accessTables = {'_ready', 'keeping', 'memberships', 'roles', 'relations', 'permissions', 'allocations', 'guardians', 'assignments', 'students', 'settings', 'teachers', 'streams', 'staff'};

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
  'charges': Icons.rule_outlined,
};
IconData areaIcon(String key) => _areaIcons[key] ?? Icons.grid_view_outlined;

/// A place inside a school: its key, short label (bar and More), icon and More group.
class Dest {
  const Dest(this.key, this.label, this.icon, this.group);
  final String key;
  final String label;
  final IconData icon;
  final String group;
}

const _destInfo = {
  'children': Dest('children', 'Children', Icons.family_restroom_outlined, 'Family'),
  'lessons': Dest('lessons', 'Lessons', LucideIcons.video, 'Teaching'),
  'online': Dest('online', 'Online', LucideIcons.monitorPlay, 'School'),
  'classes': Dest('classes', 'Classes', Icons.menu_book_outlined, 'Teaching'),
  'students': Dest('students', 'Students', Icons.groups_outlined, 'People'),
  'people': Dest('people', 'Staff', Icons.badge_outlined, 'People'),
  'roles': Dest('roles', 'Roles and access', Icons.key_outlined, 'People'),
  // terms are made and changed in Academics; this page keeps the timetables, bell times and teaching days
  'terms': Dest('terms', 'Timetable', Icons.event_outlined, 'School'),
  // exams, grades, fees, health, discipline and notices belong to a term, so they open inside one
  'academics': Dest('academics', 'Academics', Icons.school_outlined, 'School'),
  // money has a tab of its own: Overview, Fees, Expenses, Purchases, Salaries (fees used to sit inside a term)
  'finance': Dest('finance', 'Finance', Icons.account_balance_wallet_outlined, 'Money'),
  'requests': Dest('requests', 'Requests', Icons.assignment_outlined, 'Money'),
  // every staff member's and teacher's own payslips and advances, whatever else they may do in Finance
  'pay': Dest('pay', 'Pay', Icons.payments_outlined, 'Money'),
  'history': Dest('history', 'History of changes', Icons.history, 'School'),
  // what the old Records page held, one page each (see recordAreas in access.dart)
  'library': Dest('library', 'Library', LucideIcons.library, 'Facilities'),
  'labs': Dest('labs', 'Laboratories', LucideIcons.flaskConical, 'Facilities'),
  'boarding': Dest('boarding', 'Boarding', LucideIcons.bedDouble, 'Facilities'),
  'kitchen': Dest('kitchen', 'Kitchen', LucideIcons.utensils, 'Facilities'),
  'stores': Dest('stores', 'Stores', LucideIcons.package, 'Stock'),
  'equipment': Dest('equipment', 'Equipment', LucideIcons.wrench, 'Stock'),
  'school': Dest('school', 'School', Icons.account_balance_outlined, 'School'),
};

/// A student who signs in sees their own records where a guardian sees their children.
const _myWork = Dest('children', 'My work', Icons.person_outline, 'Family');

/// Short bar labels where the full name is long.
const _barLabel = { 'roles': 'Roles', 'history': 'History'};

/// Which destinations earn a bar slot first: the most personal, then the most used office work.
const _priority = ['lessons', 'online', 'children', 'classes', 'students', 'academics', 'finance', 'requests', 'pay', 'people', 'terms', 'roles', 'history', 'library', 'labs', 'boarding', 'kitchen', 'stores', 'equipment', 'school'];

/// Destinations that School shows as its own tabs, so More does not list them a second time.
const inSchoolTabs = {'people', 'roles', 'terms', 'history'};

const moreGroups = ['Family', 'Teaching', 'People', 'Money', 'Care', 'Facilities', 'Stock', 'School'];

/// Every destination this person may open, in priority order (Home not included).
List<Dest> destsFor(Access a) {
  final areaKeys = {for (final x in a.officeAreas) x.key, for (final r in a.recordsHeld) r.key};
  return [
    for (final k in _priority)
      if ((k == 'lessons' && a.online && (a.teacher || a.hasChildren)) || (k == 'online' && a.online && (a.anywhere('settings', 'online') || a.anywhere('payouts', 'pay'))) || (k == 'children' && a.hasChildren) || (k == 'classes' && a.hasClasses) || areaKeys.contains(k) || (k == 'history' && a.anywhere('audit', 'view')) || (k == 'academics' && hasAcademics(a)) || (k == 'finance' && hasFinance(a)) || (k == 'requests' && hasRequests(a)) || (k == 'pay' && hasPay(a)) || k == 'school') k == 'children' && a.studentOnly ? _myWork : _destInfo[k]!,
  ];
}

/// The phone bar: Home, up to three destinations, and More when anything is left over.
List<Section> sectionsFor(Access a) {
  final all = destsFor(a);
  var bar = all.length <= 4 ? all : all.take(3).toList();
  // Academics is a tab of its own (Geek, Dec 25): it never hides in More
  final ac = all.where((d) => d.key == 'academics').firstOrNull;
  if (ac != null && !bar.contains(ac)) bar = [...bar.take(2), ac];
  Section sec(Dest d) => Section(d.key, _barLabel[d.key] ?? d.label, d.icon, d.icon);
  return [
    const Section('today', 'Home', Icons.home_outlined, Icons.home),
    for (final d in bar) sec(d),
    if (all.length > bar.length) const Section('more', 'More', Icons.grid_view_outlined, Icons.grid_view),
  ];
}

/// Destinations reached through More on phones.
List<Dest> moreDestsFor(Access a) {
  final bar = {for (final s in sectionsFor(a)) s.key};
  // Staff, Roles, Timetable and History are tabs inside School now (they stay open to links and search)
  return [for (final d in destsFor(a)) if (!bar.contains(d.key) && !inSchoolTabs.contains(d.key)) d];
}

String destLabel(String key) => key == 'today' ? 'Home' : key == 'more' ? 'More' : (_destInfo[key]?.label ?? key);

/// The page for a destination (also used for full pages opened from More).
Widget destPage(String key) => switch (key) {
  'lessons' => const LessonsPage(),
  'online' => const ManagePage(),
  'children' => const ChildrenScreen(),
  'classes' => const ClassesScreen(),
  'school' => const SchoolTab(),
  'more' => const MorePage(),
  'today' => const TodayScreen(),
  'history' => const AuditPage(),
  'academics' => const AcademicsScreen(),
  'finance' => const FinanceScreen(),
  'fees/todo' => const FeesArea(tab: 'todo', only: true),
  'fees/structures' => const FeesArea(tab: 'structures', only: true),
  'fees/payments' => const FeesArea(tab: 'payments', only: true),
  'school/mpesa' => const ChannelsPage(),
  'requests' => const RequestsPage(),
  'pay' => const StaffPayPage(),
  _ => recordKeys.contains(key) ? recordPage(key) : areaPage(key),
};

class SchoolShell extends StatefulWidget {
  const SchoolShell({super.key, required this.schoolId, this.initialSection, this.initialScreen, this.showNeeds = false});
  final String schoolId;

  /// Opened from the red number on the schools list: Today, then what needs the person (see openNeeds).
  final bool showNeeds;

  /// Development (START): section or Office area to open, and a screen key from routes.dart.
  final String? initialSection;
  final String? initialScreen;
  @override
  State<SchoolShell> createState() => _SchoolShellState();
}

class _SchoolShellState extends State<SchoolShell> {
  String _section = 'today';
  final _history = SectionHistory();
  var _content = GlobalKey<NavigatorState>();
  final _pageKey = GlobalKey();

  late SchoolSync _sync = session.school(widget.schoolId);
  bool _started = false;
  late bool _showNeeds = widget.showNeeds;

  /// Set each build: the bar's destinations (phone), and this school's context for pushed pages.
  Set<String> _barKeys = const {};

  /// Destinations at the last Ready, to notice one that goes away.
  Set<String>? _known;
  SchoolCtx? _ctx;

  @override
  void initState() {
    super.initState();
    // scanned sheets kept on this device upload whenever this school is online
    ScanUploads.watch(_sync);
    FileUploads.watch(_sync);
    AnswerUploads.of(_sync).kick();
    final s = widget.initialSection;
    if (s != null && termAreas.contains(s)) {
      _section = 'academics';
      _termStart = s;
    } else if (s != null) {
      _section = s == 'office' ? 'more' : s;
    }
  }

  @override
  void didUpdateWidget(covariant SchoolShell old) {
    super.didUpdateWidget(old);
    if (old.schoolId != widget.schoolId) {
      _sync = session.school(widget.schoolId);
      ScanUploads.watch(_sync);
      FileUploads.watch(_sync);
      AnswerUploads.of(_sync).kick();
      _section = 'today';
    }
  }

  /// A context below this school's scope (search actions open sheets that need it).
  BuildContext get _inner => (isWide(context) ? _content.currentContext : _pageKey.currentContext) ?? context;

  /// A term section asked for at start (development START), opened once the shell is built.
  String? _termStart;

  Spot get _here => (section: _section, area: null);

  void _go(String key) => setState(() {
    _section = key;
    _content = GlobalKey<NavigatorState>();
  });

  /// A tab in the bottom bar or sidebar: starts fresh; tapping the open tab goes to its top.
  void _tab(String key) {
    _history.tab();
    if (key == _section) {
      _content.currentState?.popUntil((r) => r.isFirst);
      return;
    }
    _go(key);
  }

  /// A jump from inside a page (a Home item, a More row, a link). Phone: a bar destination
  /// switches tab (Back returns), anything else opens as a full page with a back button.
  /// Desktop: switches the content (Back returns).
  void _select(String key) {
    // an old link, notification or saved place that pointed into Records opens the page that holds it now
    if (key == 'records' || key.startsWith('records/')) key = recordsLink(key.length > 8 ? key.substring(8) : null, _ctx?.access);
    // a place inside a destination ('fees/structures': the fee structures): its page on top
    final slash = key.indexOf('/');
    if (slash > 0) {
      final base = key.substring(0, slash);
      final ac = _ctx?.access;
      final ctx = _ctx;
      final has = base == 'fees' ? ac?.officeAreas.any((x) => x.key == 'fees') == true : ac != null && destsFor(ac).any((d) => d.key == base);
      if (ac == null || ctx == null || !has) {
        if (_section != 'today') _select('today');
        return;
      }
      final route = MaterialPageRoute<void>(builder: (_) => School(ctx: ctx, child: destPage(key)));
      if (!isWide(context)) {
        Navigator.of(context).push(route);
      } else {
        if (base != 'fees' && _section != base) _select(base);
        WidgetsBinding.instance.addPostFrameCallback((_) => _content.currentState?.push(route));
      }
      return;
    }
    // an old link to Fees opens Finance
    if (key == 'fees') key = 'finance';
    final wide = isWide(context);
    // a term's section (a Home card about fees, a notification about a visit): open the current
    // term at that section; with no term yet, the Academics list
    // never open what this person can't use (Geek, Dec 25: don't show a page only to say "no access");
    // a link to such a place lands on the first page they can use
    final ac = _ctx?.access;
    if (ac != null && (termAreas.contains(key) ? !termSectionsFor(ac).any((t) => t.key == key) : !{'today', 'more', for (final d in destsFor(ac)) d.key}.contains(key))) {
      if (_section != 'today') _select('today');
      return;
    }
    if (termAreas.contains(key)) {
      final t = currentTerm(_sync.db);
      final ctx = _ctx;
      if (t == null || ctx == null) {
        if (_barKeys.contains('academics') || wide) _select('academics');
        return;
      }
      final route = MaterialPageRoute<void>(builder: (_) => School(ctx: ctx, child: TermPage(term: t, section: key)));
      if (!wide) {
        Navigator.of(context).push(route);
      } else {
        if (_section != 'academics') _select('academics');
        WidgetsBinding.instance.addPostFrameCallback((_) => _content.currentState?.push(route));
      }
      return;
    }
    final onTop = ModalRoute.of(context)?.isCurrent ?? true;
    if (!wide && (!_barKeys.contains(key) || !onTop)) {
      _push(key);
      return;
    }
    if (key == _section) {
      _content.currentState?.popUntil((r) => r.isFirst);
      return;
    }
    _history.jump(_here, (section: key, area: null));
    _go(key);
  }

  void _push(String key) {
    final ctx = _ctx;
    if (ctx == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => School(ctx: ctx, child: DestPage(dest: key))));
  }

  /// Back inside the school: true when it went to an earlier screen.
  bool _back() {
    final p = _history.back();
    if (p == null) return false;
    _go(p.section);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final school = session.user.school(widget.schoolId);
    final name = (school?['name'] as String?) ?? 'School';
    return Watch<Access>(
      db: _sync.db,
      tables: _accessTables,
      query: (db) {
        readDays(db); // the school's teaching days, for screens without a database at hand
        return Access.compute(db, session.myId, Catalogue.current!, _sync.ready, isOnline(widget.schoolId, _sync.ready), hasOffline(schoolKind(widget.schoolId, _sync.ready)), isTestSchool(widget.schoolId, _sync.ready));
      },
      builder: (context, access) {
        final sections = sectionsFor(access);
        final single = !access.online && !access.hasClasses && !access.hasOffice;
        final valid = {'today', 'more', for (final d in destsFor(access)) d.key};
        _barKeys = {for (final x in sections) x.key};
        // a role or cover that ends while the app is open: say so once, by name
        // (only between downloads: during a fresh download the rows are still arriving)
        final settled = _sync.ready != null && !_sync.downloading && !_sync.resetting;
        final lost = _known == null || !settled ? const <String>{} : _known!.difference(valid).where((k) => !(k == 'boarding' && access.mayRead('boarding'))).toSet();
        if (settled) _known = valid;
        if (lost.isNotEmpty) {
          final names = [for (final k in lost) destLabel(k)].join(', ');
          WidgetsBinding.instance.addPostFrameCallback((_) => toast('Your access to $names ended, so its data has left this device. Work you did before is still sent.'));
        }
        if (!valid.contains(_section) || (!isWide(context) && !_barKeys.contains(_section))) {
          final was = _section;
          _section = 'today';
          _history.tab();
          if (!valid.contains(was)) {
            // said above, by name
          } else if (!_started) {
            // START into a destination that lives under More: open it as its own page
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _push(was);
            });
          }
        }
        final ctx = SchoolCtx(
          id: widget.schoolId,
          name: name,
          sync: _sync,
          access: access,
          currency: (_sync.db.value('SELECT currency FROM settings WHERE currency IS NOT NULL LIMIT 1') as String?) ?? _currency(school?['country'] as String?),
          openSection: _select,
        );
        _ctx = ctx;
        final page = _page(single, access);
        if (_termStart != null) {
          final k = _termStart!;
          _termStart = null;
          WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _select(k) : null);
        }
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
              const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => openSearch(_inner, ctx),
              const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () => openSearch(_inner, ctx),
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
    if (single || _section == 'today') return TodayScreen(single: single, showNeeds: _showNeeds, onNeedsShown: () => _showNeeds = false);
    return destPage(_section);
  }

  /// Desktop drill-downs stack inside the content area; switching section starts fresh.
  Widget _nested(SchoolCtx ctx, Widget page) => Navigator(
    key: _content,
    onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => School(ctx: ctx, child: page)),
  );

  Widget _phone(SchoolCtx ctx, List<Section> sections, bool single, Widget page) {
    final idx = sections.indexWhere((s) => s.key == _section).clamp(0, sections.length - 1);
    // School has a bar of its own (its tabs): the main bar is not shown twice, and Back goes home
    final inSchool = _section == 'school' && !single;
    // system Back and the app bar arrow both return to the screen you jumped from first
    return PopScope(
      canPop: !_history.canGoBack && !inSchool,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_back()) _tab('today');
      },
      child: BarToolsScope(
      builder: (context, slot) => Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        leadingWidth: 62,
        leading: Center(
          child: BackSquare(
            size: 40,
            tooltip: _history.canGoBack ? 'Back' : inSchool ? 'Home' : 'All your schools',
            onPressed: _history.canGoBack ? _back : inSchool ? () => _tab('today') : () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Row(
          children: [
            SchoolLogo(name: ctx.name, id: ctx.id, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(ctx.name, style: Ex.heading(size: 16.5), overflow: TextOverflow.ellipsis)),
            if (isTestSchool(ctx.id, _sync.ready)) const Padding(padding: EdgeInsets.only(left: 6), child: TestBadge()),
          ],
        ),
        actions: [
          slot,
          IconButton(tooltip: 'Search', onPressed: () => openSearch(_inner, ctx), icon: const Icon(Icons.search)),
          NotificationsButton(ctx: ctx),
          _SyncAvatar(sync: _sync),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          _OfflineBar(sync: _sync),
          const StorageBar(),
          Expanded(child: KeyedSubtree(key: _pageKey, child: page)),
        ],
      ),
      bottomNavigationBar: single || inSchool || sections.length < 2
          ? null
          : CurveBar(
              items: [for (final s in sections) (s.selectedIcon, s.label)],
              selected: idx,
              onSelected: (i) => _tab(sections[i].key),
            ),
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
                  _SchoolSwitcher(current: ctx, test: isTestSchool(ctx.id, _sync.ready)),
                  const SizedBox(height: 8),
                  if (!single)
                    Expanded(
                      child: SideNav(dests: destsFor(ctx.access), section: _section, onOpen: _tab),
                    )
                  else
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
                        BackSquare(size: 38, onPressed: _back),
                        const SizedBox(width: 12),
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
                              onPressed: () => openSearch(_inner, ctx),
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
          const StorageBar(),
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

const _groupIcons = {
  'Family': Icons.family_restroom_outlined,
  'Teaching': Icons.menu_book_outlined,
  'People': Icons.groups_outlined,
  'Money': Icons.account_balance_wallet_outlined,
  'Facilities': LucideIcons.library,
  'Stock': LucideIcons.package,
  'School': Icons.account_balance_outlined,
};

/// The desktop sidebar: Home and the main sections; a section's places show when it is opened, one section at a time. The one
/// holding the open page starts open. A section with a single place is that place.
class SideNav extends StatefulWidget {
  const SideNav({super.key, required this.dests, required this.section, required this.onOpen});
  final List<Dest> dests;
  final String section;
  final void Function(String key) onOpen;
  @override
  State<SideNav> createState() => _SideNavState();
}

class _SideNavState extends State<SideNav> {
  late String? _open = _holding;
  String? get _holding => widget.dests.where((d) => d.key == widget.section).firstOrNull?.group;

  @override
  void didUpdateWidget(covariant SideNav old) {
    super.didUpdateWidget(old);
    if (old.section != widget.section) _open = _holding ?? _open;
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 12),
    children: [
      _NavItem(icon: widget.section == 'today' ? Icons.home : Icons.home_outlined, label: 'Home', selected: widget.section == 'today', onTap: () => widget.onOpen('today')),
      for (final g in moreGroups)
        if ([for (final d in widget.dests) if (d.group == g) d] case final inside when inside.isNotEmpty)
          if (inside.length == 1)
            _NavItem(icon: inside.single.icon, label: inside.single.label, selected: widget.section == inside.single.key, onTap: () => widget.onOpen(inside.single.key))
          else ...[
            _NavItem(
              key: ValueKey('nav-$g'),
              icon: _groupIcons[g] ?? Icons.grid_view_outlined,
              label: g,
              selected: false,
              open: _open == g,
              // the section of the open page stays marked when it is closed
              strong: _holding == g,
              onTap: () => setState(() => _open = _open == g ? null : g),
            ),
            if (_open == g)
              for (final d in inside)
                Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: _NavItem(icon: d.icon, label: d.label, selected: widget.section == d.key, onTap: () => widget.onOpen(d.key)),
                ),
          ],
    ],
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({super.key, required this.icon, required this.label, required this.selected, required this.onTap, this.open, this.strong = false});

  /// A section that opens and closes: whether it is open (null: a place, with no arrow).
  final bool? open;
  final bool strong;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 1, 10, 1),
    child: Material(
      color: selected ? const Color(0xFFEEF0F6) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(icon, size: 20, color: selected || strong ? Ex.ink : kMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: Ex.text(size: 14.5, weight: selected || strong ? FontWeight.w700 : FontWeight.w500, color: selected || strong ? Ex.ink : kBody)),
              ),
              if (open != null) Icon(open! ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: kMuted),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SchoolSwitcher extends StatelessWidget {
  const _SchoolSwitcher({required this.current, this.test = false});
  final SchoolCtx current;
  final bool test;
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
            if (test) const Padding(padding: EdgeInsets.only(right: 4), child: TestBadge()),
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



/// A destination opened on its own (from More or a link on a phone): back button, its name, no bar.
class DestPage extends StatelessWidget {
  const DestPage({super.key, required this.dest});
  final String dest;
  @override
  Widget build(BuildContext context) {
    final ctx = School.of(context);
    return BarToolsScope(
      builder: (context, slot) => Scaffold(
        appBar: AppBar(
          titleSpacing: 4,
          leadingWidth: 62,
          leading: const Center(child: BackSquare(size: 40)),
          title: Text(destLabel(dest), style: Ex.heading(size: 17)),
          actions: [
            slot,
            IconButton(tooltip: 'Search', onPressed: () => openSearch(context, ctx), icon: const Icon(Icons.search)),
            const SizedBox(width: 6),
          ],
        ),
        body: destPage(dest),
      ),
    );
  }
}

/// Phone More: every destination not in the bar, grouped and sectioned like the Console's More.
class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final dests = moreDestsFor(s.access);
    return SchoolWatch<Map<String, AreaSummary>>(
      tables: const {'students', 'invoices', 'payments', 'visits', 'incidents', 'notices', 'memberships', 'roles', 'terms', 'exams', ...recordTables},
      query: (db, s) => {for (final d in dests) d.key: areaSummary(s, d.key)},
      builder: (context, sums) => SectionPage(
        children: [
          for (final g in moreGroups)
            Group(
              title: g,
              top: g == moreGroups.firstWhere((x) => dests.any((d) => d.group == x), orElse: () => g) ? 6 : 22,
              children: [
                for (final d in dests.where((d) => d.group == g))
                  Item(
                    icon: d.icon,
                    title: d.label,
                    meta: (sums[d.key]?.meta.isEmpty ?? true) ? null : sums[d.key]!.meta,
                    tag: (sums[d.key]?.count ?? 0) > 0 ? '${sums[d.key]!.count}' : null,
                    tagTint: Tint.red,
                    onTap: () => s.openSection(d.key),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

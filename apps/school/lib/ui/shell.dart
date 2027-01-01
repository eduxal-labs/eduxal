// Inside a school: one merged home built from what the user can do (not a role switcher).
// Every place the user may open is a destination: Home, Children, Classes, People, Academics, Finance, Notices, Administration,
// Facilities and Stock. People and Administration hold tabs (screens/places.dart). Phone: Home plus the three most relevant for
// their roles in the bottom bar, and More for the rest; a destination opened from More (or a link) is a full page with a back
// button and no bar; People and Administration have a bar of their own (the main bar is hidden, Back goes home). Guardians and
// staff with no role get a single page. Desktop: sidebar where People, Academics, Finance, Notices and Administration are plain
// rows (only Facilities, Stock and Teaching open and close), the school switcher on top and the account at the bottom, search on top.

import 'leave_guard.dart';
import '../screens/academics.dart';
import '../screens/children_data.dart' show currentTerm;
import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../content/kept_papers.dart' show KeptPapers;
import '../data/access.dart';
import '../data/ids.dart';
import '../data/catalogue.dart';
import '../data/records_tables.dart' show recordTables;
import '../data/db.dart';
import '../session.dart';
import '../sync/school.dart';
import 'account.dart';
import 'account_menu.dart';
import 'filters.dart' show FilterState;
import 'kit.dart';
import 'tab_icons.dart';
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
import '../screens/admin_tab.dart';
import '../screens/notices_tab.dart';
import '../screens/people_tabs.dart';
import '../screens/places.dart';
import '../screens/children.dart';
import '../screens/classes.dart';
import '../screens/classes_scan.dart' show ScanUploads;
import '../screens/finance.dart';
import '../screens/file_queue.dart';
import '../settings/settings_parts.dart' show hasSettings;
import '../settings/settings_place.dart' show SettingsPlace;
import 'nav.dart';
import 'nav_rail.dart';
import '../screens/office.dart';
import '../screens/mpesa.dart' show ChannelsPage;
import '../screens/office_fees.dart' show FeesArea;
import '../screens/records.dart' show recordKeys, recordPage, recordsLink;

class Section {
  const Section(this.key, this.label, this.icon, this.selectedIcon);
  final String key;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _accessTables = {'_ready', 'terms', 'keeping', 'memberships', 'roles', 'relations', 'permissions', 'allocations', 'guardians', 'assignments', 'dept_invites', 'students', 'settings', 'teachers', 'streams', 'staff', 'timetables', 'slots'};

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
  // Students, Staff, Guardians, Departments and Roles: tabs of one menu
  'people': Dest('people', 'People', Icons.groups_outlined, 'School'),
  // the school's terms, and inside each Grades, Exams and Timetable
  'academics': Dest('academics', 'Academics', Icons.school_outlined, 'School'),
  // opens directly: the money tabs for those who run money, their own Pay and Requests for everyone else
  'finance': Dest('finance', 'Finance', Icons.account_balance_wallet_outlined, 'School'),
  'notices': Dest('notices', 'Notices', Icons.campaign_outlined, 'School'),
  // the old School section: Settings, Health, Discipline and History
  'admin': Dest('admin', 'Administration', Icons.account_balance_outlined, 'School'),
  // the school's own settings, in parts: School, Academics, Finance, Online, ID cards, Records
  'settings': Dest('settings', 'Settings', LucideIcons.settings, 'School'),
  // what the old Records page held, one page each (see recordAreas in access.dart)
  'library': Dest('library', 'Library', LucideIcons.library, 'Facilities'),
  'labs': Dest('labs', 'Laboratories', LucideIcons.flaskConical, 'Facilities'),
  'boarding': Dest('boarding', 'Boarding', LucideIcons.bedDouble, 'Facilities'),
  'kitchen': Dest('kitchen', 'Kitchen', LucideIcons.utensils, 'Facilities'),
  'stores': Dest('stores', 'Stores', LucideIcons.package, 'Stock'),
  'equipment': Dest('equipment', 'Equipment', LucideIcons.wrench, 'Stock'),
};

/// What an old key was called, for the message that access to it ended.
const _oldNames = {
  'students': 'Students',
  'staff': 'Staff',
  'roles': 'Roles',
  'health': 'Health',
  'discipline': 'Discipline',
  'history': 'History',
  'requests': 'Requests',
  'pay': 'Pay',
  'school': 'Administration',
  'terms': 'Timetable',
};

/// A student who signs in sees their own records where a guardian sees their children.
const _myWork = Dest('children', 'My work', Icons.person_outline, 'Family');

/// Which destinations earn a bar slot first: the most personal, then the most used office work.
const _priority = ['lessons', 'online', 'children', 'classes', 'people', 'academics', 'finance', 'notices', 'library', 'labs', 'boarding', 'kitchen', 'stores', 'equipment', 'admin', 'settings'];

/// The destinations that hold tabs and have a bottom bar of their own on phones.
const tabbedDests = {'people', 'admin'};

/// The groups of the phone's More page (Notices comes last, after them).
const moreGroups = ['Family', 'Teaching', 'School', 'Facilities', 'Stock'];

/// Every destination this person may open, in priority order (Home not included).
List<Dest> destsFor(Access a) {
  final records = {for (final r in a.recordsHeld) r.key};
  return [
    for (final k in _priority)
      if ((k == 'lessons' && a.online && (a.teacher || a.hasChildren)) ||
          (k == 'online' && a.online && (a.anywhere('settings', 'online') || a.anywhere('payouts', 'pay'))) ||
          (k == 'children' && a.hasChildren) ||
          (k == 'classes' && a.hasClasses) ||
          (k == 'people' && peopleTabsFor(a).isNotEmpty) ||
          (k == 'academics' && hasAcademics(a)) ||
          (k == 'finance' && hasFinanceMenu(a)) ||
          k == 'notices' ||
          (k == 'admin' && adminTabsFor(a).isNotEmpty) ||
          (k == 'settings' && hasSettings(a)) ||
          records.contains(k))
        k == 'children' && a.studentOnly ? _myWork : _destInfo[k]!,
  ];
}

/// The menu as a tree (sidebar and More), from what this person may open.
List<NavNode> navOf(Access a, {required bool hasCurrentTerm}) {
  final all = destsFor(a);
  ({String key, String label, IconData icon}) pick(Dest d) => (key: d.key, label: d.label, icon: d.icon);
  List<({String key, String label, IconData icon})> inGroup(String g) => [for (final d in all) if (d.group == g) pick(d)];
  final kids = all.where((d) => d.key == 'children').firstOrNull;
  final online = all.where((d) => d.key == 'online').firstOrNull;
  return navFor(
    a,
    hasCurrentTerm: hasCurrentTerm,
    teaching: inGroup('Teaching'),
    facilities: inGroup('Facilities'),
    stock: inGroup('Stock'),
    children: kids == null ? null : pick(kids),
    online: online == null ? null : pick(online),
  );
}

/// The menus whose tabs the sidebar shows as its own rows (so the pages inside leave their row of tabs out).
Set<String> navShown(List<NavNode> nodes) => {
  for (final n in nodes)
    if (n.group && const {'people', 'academics', 'finance', 'admin', 'settings'}.contains(n.key)) ...[n.key, if (n.key == 'people') 'people.staff'],
};

/// The phone bar: Home, up to three destinations, and More when anything is left over.
List<Section> sectionsFor(Access a) {
  final all = destsFor(a);
  var bar = all.length <= 4 ? all : all.take(3).toList();
  // Academics is a tab of its own (Geek, Dec 25): it never hides in More
  final ac = all.where((d) => d.key == 'academics').firstOrNull;
  if (ac != null && !bar.contains(ac)) bar = [...bar.take(2), ac];
  Section sec(Dest d) => Section(d.key, d.label, d.icon, d.icon);
  return [
    const Section('today', 'Home', Icons.home_outlined, Icons.home),
    for (final d in bar) sec(d),
    if (all.length > bar.length) const Section('more', 'More', Icons.grid_view_outlined, Icons.grid_view),
  ];
}

/// Destinations reached through More on phones.
List<Dest> moreDestsFor(Access a) {
  final bar = {for (final s in sectionsFor(a)) s.key};
  return [for (final d in destsFor(a)) if (!bar.contains(d.key)) d];
}

String destLabel(String key) => key == 'today' ? 'Home' : key == 'more' ? 'More' : (_destInfo[key]?.label ?? _oldNames[key] ?? key);

/// The page for a destination (also used for full pages opened from More). `at`: the tab to open, for those that have tabs.
Widget destPage(String key, {PlaceAt? at}) => switch (key) {
  'lessons' => const LessonsPage(),
  'online' => const ManagePage(),
  'children' => const ChildrenScreen(),
  'classes' => const ClassesScreen(),
  'people' => PeoplePlace(at: at),
  'admin' => AdminPlace(at: at),
  'settings' => SettingsPlace(at: at),
  'notices' => NoticesPlace(sub: at?.sub),
  'more' => const MorePage(),
  'today' => const TodayScreen(),
  'academics' => const AcademicsScreen(),
  'finance' => FinanceScreen(at: at),
  'fees/todo' => const FeesArea(tab: 'todo', only: true),
  'fees/structures' => const FeesArea(tab: 'structures', only: true),
  'fees/payments' => const FeesArea(tab: 'payments', only: true),
  'school/mpesa' => const ChannelsPage(),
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
  Access? _prunedFor;

  @override
  void initState() {
    super.initState();
    FilterState.inSchool(widget.schoolId);
    // scanned sheets kept on this device upload whenever this school is online
    ScanUploads.watch(_sync);
    FileUploads.watch(_sync);
    AnswerUploads.of(_sync).kick();
    // START: any key, old or new, opened once the shell is built
    final s = widget.initialSection;
    if (s != null) {
      if (s == 'office') {
        _section = 'more';
      } else {
        _termStart = s;
      }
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

  /// A place asked for at start (development START), opened once the shell is built.
  String? _termStart;

  /// The tab asked for in the menu now open (People, Administration, Finance, Notices); cleared by a tap on the bar or sidebar.
  PlaceAt? _at;

  /// The place marked inside the open sidebar menu (people.students ...), and the menu tree of this build.
  String? _childKey;
  List<NavNode> _nodes = const [];

  /// Set each build: this person has only Home (no bar).
  bool _single = false;

  /// The sidebar folded to icons (wide screens): what this person chose on this device, kept between visits.
  late bool _folded = storedFolded() ?? false;

  void _fold([bool? to]) {
    setState(() => _folded = to ?? !_folded);
    storeFolded(_folded);
  }

  /// Menus opened as pages of their own on a phone, and the request a link makes of one that is already open.
  final _pushed = <String, int>{};
  final _asked = ValueNotifier<(String, PlaceAt)?>(null);

  @override
  void dispose() {
    _asked.dispose();
    super.dispose();
  }

  Spot get _here => (section: _section, area: null);

  void _go(String key) => setState(() {
    _section = key;
    _content = GlobalKey<NavigatorState>();
  });

  /// A tab in the bottom bar or sidebar: starts fresh; tapping the open tab goes to its top.
  void _tab(String key) {
    if (LeaveGuard.active) {
      LeaveGuard.ok().then((ok) {
        if (ok && mounted) _tab(key);
      });
      return;
    }
    _history.tab();
    _at = null;
    _childKey = null;
    if (key == _section) {
      _content.currentState?.popUntil((r) => r.isFirst);
      setState(() {}); // the place marked in the sidebar follows
      return;
    }
    _go(key);
  }

  /// A jump from inside a page (a Home item, a More row, a link). Phone: a bar destination
  /// switches tab (Back returns), anything else opens as a full page with a back button.
  /// Desktop: switches the content (Back returns).
  /// Runs after the next frame, and asks for one (an idle screen would otherwise wait for something to move).
  void _afterFrame(VoidCallback f) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) f();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _select(String key) {
    if (LeaveGuard.active) {
      LeaveGuard.ok().then((ok) {
        if (ok && mounted) _select(key);
      });
      return;
    }
    // an old link, notification or saved place that pointed into Records opens the page that holds it now
    if (key == 'records' || key.startsWith('records/')) key = recordsLink(key.length > 8 ? key.substring(8) : null, _ctx?.access);
    final wide = isWide(context);
    final ac = _ctx?.access;
    final ctx = _ctx;
    // a place inside a destination ('fees/structures': the fee structures): its page on top
    final slash = key.indexOf('/');
    if (slash > 0) {
      final base = key.substring(0, slash);
      final has = base == 'fees' ? ac?.officeAreas.any((x) => x.key == 'fees') == true : base == 'school' ? ac != null : ac != null && destsFor(ac).any((d) => d.key == base);
      if (ac == null || ctx == null || !has) {
        if (_section != 'today') _select('today');
        return;
      }
      final route = MaterialPageRoute<void>(builder: (_) => School(ctx: ctx, child: destPage(key)));
      if (!wide) {
        Navigator.of(context).push(route);
      } else {
        final menu = base == 'school' ? 'admin' : base;
        if (base != 'fees' && _section != menu && destsFor(ac).any((d) => d.key == menu)) _select(menu);
        _afterFrame(() => _content.currentState?.push(route));
      }
      return;
    }
    // never open what this person can't use (Geek, Dec 25: don't show a page only to say "no access");
    // a link to such a place lands on the first page they can use
    final PlaceLink? link = ac == null ? (dest: key, tab: null, sub: null, arg: null, section: null) : resolveKey(key, ac, {'today', 'more', for (final d in destsFor(ac)) d.key});
    if (link == null || (ac != null && link.section != null && !termSectionsFor(ac).any((t) => t.key == link.section))) {
      if (_section != 'today') _select('today');
      return;
    }
    // a term's section (a Home card about exams, a link to the timetable): open the current term at that section; with no term
    // yet, the Academics list. Someone who only sees published timetables gets Academics, which opens on them.
    if (link.section != null && ac != null && !onlyPublishedTimetables(ac)) {
      final t = currentTerm(_sync.db);
      if (t == null || ctx == null) {
        if (_barKeys.contains('academics') || wide) _select('academics');
        return;
      }
      final route = MaterialPageRoute<void>(builder: (_) => School(ctx: ctx, child: TermPage(term: t, section: link.section)));
      if (!wide) {
        Navigator.of(context).push(route);
      } else {
        if (_section != 'academics') _select('academics');
        _childKey = 'academics.${link.section}';
        _afterFrame(() {
          _content.currentState?.popUntil((r) => r.isFirst);
          _content.currentState?.push(route);
          if (mounted) setState(() {});
        });
      }
      return;
    }
    final dest = link.section != null ? 'academics' : link.dest;
    _childKey = link.section != null ? 'academics.${link.section}' : link.tab == null ? null : link.tab == 'staff' && link.sub != null ? '${link.dest}.staff.${link.sub}' : '${link.dest}.${link.tab}';
    final at = link.tab != null || link.sub != null || link.arg != null ? PlaceAt(tab: link.tab, sub: link.sub, arg: link.arg) : null;
    final onTop = ModalRoute.of(context)?.isCurrent ?? true;
    // someone with no bar (a guardian, staff with no role) has only Home: a menu they may open comes as a page of its own
    final alone = _single && const {'people', 'academics', 'finance', 'notices', 'admin', 'settings'}.contains(dest);
    if (alone || (!wide && (!_barKeys.contains(dest) || !onTop))) {
      // a menu already open as a page of its own switches tab instead of opening a second one
      if (at != null && (_pushed[dest] ?? 0) > 0) {
        _asked.value = (dest, at);
        return;
      }
      _push(dest, at);
      return;
    }
    if (dest == _section) {
      if (at != null) {
        setState(() {
          _at = at;
          _content = GlobalKey<NavigatorState>();
        });
      } else {
        _content.currentState?.popUntil((r) => r.isFirst);
      }
      return;
    }
    _history.jump(_here, (section: dest, area: null));
    _at = at;
    _go(dest);
  }

  void _push(String key, [PlaceAt? at]) {
    final ctx = _ctx;
    if (ctx == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => School(
          ctx: ctx,
          child: DestPage(dest: key, at: at, asked: _asked, onShown: (shown) => _pushed[key] = (_pushed[key] ?? 0) + (shown ? 1 : -1)),
        ),
      ),
    );
  }

  /// Back inside the school: true when it went to an earlier screen.
  bool _back() {
    if (LeaveGuard.active) {
      LeaveGuard.ok().then((ok) {
        if (ok && mounted) _back();
      });
      return true;
    }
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
        // someone of the staff who is in a department, or is invited to a meeting, needs the menu to get there
        final meets =
            peopleTabsFor(access).any((x) => x.key == 'departments') &&
            _sync.db.count('SELECT (SELECT count(*) FROM assignments WHERE staff = ?) + (SELECT count(*) FROM dept_invites WHERE user = ?)', [bytesOf(session.myId), bytesOf(session.myId)]) > 0;
        final single = !access.online && !access.hasClasses && !access.hasOffice && !meets;
        _single = single;
        final valid = {'today', 'more', for (final d in destsFor(access)) d.key};
        _barKeys = {for (final x in sections) x.key};
        _nodes = navOf(access, hasCurrentTerm: currentTerm(_sync.db) != null);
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
        // papers and marking schemes kept on this device go when the right to see them ends
        if (settled && !identical(access, _prunedFor)) {
          _prunedFor = access;
          WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(KeptPapers.pruneSoon(ctx)));
        }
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
              if (isWide(context)) ...{
                const SingleActivator(LogicalKeyboardKey.keyB, control: true): _fold,
                const SingleActivator(LogicalKeyboardKey.keyB, meta: true): _fold,
              },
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
    return destPage(_section, at: _at);
  }

  /// Desktop drill-downs stack inside the content area; switching section starts fresh.
  Widget _nested(SchoolCtx ctx, Widget page) => NavigatorPopHandler(
    // a page opened inside the content goes first when Back is pressed
    onPopWithResult: (_) => _content.currentState?.maybePop(),
    child: Navigator(
      key: _content,
      onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => School(ctx: ctx, child: page)),
    ),
  );

  Widget _phone(SchoolCtx ctx, List<Section> sections, bool single, Widget page) {
    final idx = sections.indexWhere((s) => s.key == _section).clamp(0, sections.length - 1);
    // People and Administration have a bar of their own (their tabs): the main bar is not shown twice, and Back goes home
    final inSchool = tabbedDests.contains(_section) && !single;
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
              items: [for (final s in sections) (lightTab(s.selectedIcon), s.label)],
              selected: idx,
              onSelected: (i) => _tab(sections[i].key),
            ),
      ),
      ),
    );
  }

  Widget _desktop(SchoolCtx ctx, List<Section> sections, bool single, Widget page) {
    // the system Back button (and Esc, a mouse's back key) goes back to the screen you jumped from, as on a phone
    return PopScope(
      canPop: !_history.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_back()) _tab('today');
      },
      child: _desktopBody(ctx, sections, single, page),
    );
  }

  Widget _desktopBody(SchoolCtx ctx, List<Section> sections, bool single, Widget page) {
    return Scaffold(
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: _folded ? sideFolded : sideOpen,
            decoration: const BoxDecoration(color: Ex.white, border: Border(right: BorderSide(color: kCardBorder))),
            child: ClipRect(
              child: LayoutBuilder(
                // the icons show once the sidebar is narrow, the words while it is wide, so nothing is ever squeezed in between
                builder: (context, box) {
                  final rail = box.maxWidth < 150;
                  return SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SchoolSwitcher(current: ctx, test: isTestSchool(ctx.id, _sync.ready), compact: rail),
                        const SizedBox(height: 8),
                        if (!single)
                          Expanded(
                            child: SchoolWatch<Map<String, int>>(
                              tables: navBadgeTables,
                              query: (db, s) => navBadges(s, _nodes),
                              builder: (context, badges) => rail
                                  ? NavRail(nodes: _nodes, section: _section, childKey: _childKey, holding: _holdingOf(_nodes, _section), badges: badges, onOpen: _tab, onOpenChild: _select)
                                  : SideNav(nodes: _nodes, section: _section, childKey: _childKey, badges: badges, onOpen: _tab, onOpenChild: _select),
                            ),
                          )
                        else
                          const Spacer(),
                        const Divider(height: 1, color: kLine),
                        AccountTile(sync: _sync, compact: rail),
                      ],
                    ),
                  );
                },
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
                      if (!single) ...[
                        ExHint(
                          message: _folded ? 'Show the menu (Ctrl+B)' : 'Fold the menu to icons (Ctrl+B)',
                          child: Semantics(
                            button: true,
                            label: _folded ? 'Show the menu' : 'Fold the menu to icons',
                            excludeSemantics: true,
                            onTap: _fold,
                            child: InkWell(
                              key: const Key('fold-menu'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: _fold,
                              child: SizedBox(width: 44, height: 44, child: Icon(_folded ? LucideIcons.panelLeftOpen : LucideIcons.panelLeftClose, size: 20, color: kMuted)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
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
                      NotificationsButton(ctx: ctx),
                    ],
                  ),
                ),
                _OfflineBar(sync: _sync),
          const StorageBar(),
                Expanded(child: NavShows(dests: navShown(_nodes), child: _nested(ctx, page))),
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

/// The menu that holds the open page (a group whose destination, or one of whose places, is the section).
String? _holdingOf(List<NavNode> nodes, String section) =>
    nodes.where((n) => n.group && (n.key == section || n.dest == section || n.children.any((c) => c.key == section))).firstOrNull?.key;

/// The desktop sidebar: Home, then each menu of [navOf] as a row. A menu with several places (People, Academics, Finance, Administration,
/// Teaching, Facilities, Stock) opens and closes, one at a time, with its places as the rows inside; the one holding the open page starts open.
/// [onOpen] gets a destination (people, lessons ...), [onOpenChild] a place inside one (people.students, finance.pay, academics.timetable ...).
class SideNav extends StatefulWidget {
  const SideNav({super.key, required this.nodes, required this.section, required this.onOpen, this.onOpenChild, this.childKey, this.badges = const {}});
  final List<NavNode> nodes;

  /// The number waiting at a menu or a place (by key), shown as a small badge on its row.
  final Map<String, int> badges;
  final String section;

  /// The place shown inside the open menu (null: the first).
  final String? childKey;
  final void Function(String key) onOpen;
  final void Function(String key)? onOpenChild;
  @override
  State<SideNav> createState() => _SideNavState();
}

class _SideNavState extends State<SideNav> {
  late String? _open = _holding;

  /// The menu holding the open page: a group whose destination, or one of whose children, is the open section.
  String? get _holding => widget.nodes
      .where((n) => n.group && (n.key == widget.section || n.dest == widget.section || n.children.any((c) => c.key == widget.section)))
      .firstOrNull
      ?.key;

  @override
  void didUpdateWidget(covariant SideNav old) {
    super.didUpdateWidget(old);
    if (old.section != widget.section) _open = _holding ?? _open;
  }

  bool _selectedChild(NavNode group, NavNode c) {
    final k = widget.childKey;
    if (k != null && group.children.any((x) => x.key == k)) return c.key == k;
    if (group.page != null && widget.section == group.key) return false; // the page of the menu itself is open
    if (widget.section == c.key) return true;
    return group.children.every((x) => x.key != widget.section) && identical(group.children.first, c) && _holding == group.key;
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 12),
    children: [
      _NavItem(
        icon: widget.section == 'today' ? Icons.home : Icons.home_outlined,
        label: 'Home',
        selected: widget.section == 'today',
        onTap: () => widget.onOpen('today'),
      ),
      for (final n in widget.nodes)
        if (!n.group)
          _NavItem(key: ValueKey('nav-${n.key}'), icon: n.icon, label: n.label, selected: widget.section == n.key, badge: widget.badges[n.key] ?? 0, onTap: () => widget.onOpen(n.key))
        else ...[
          _NavItem(
            key: ValueKey('nav-${n.key == 'teaching' || n.key == 'facilities' || n.key == 'stock' ? n.label : n.key}'),
            icon: n.icon,
            label: n.label,
            selected: n.page != null && widget.section == n.key && widget.childKey == null,
            badge: _open == n.key ? 0 : (widget.badges[n.key] ?? 0),
            open: _open == n.key,
            // the section of the open page stays marked when it is closed
            strong: _holding == n.key,
            onTap: () {
              // a menu with a page of its own (Academics) opens that page whenever it is not the one shown, and opens the menu
              if (n.page != null && (widget.section != n.key || widget.childKey != null)) {
                setState(() => _open = n.key);
                widget.onOpen(n.key);
                return;
              }
              final opening = _open != n.key;
              setState(() => _open = opening ? n.key : null);
              // a menu of places opens on its first place at once (unless it holds the open page); Teaching, Facilities and Stock only open and close
              if (opening && _holding != n.key && !const {'teaching', 'facilities', 'stock'}.contains(n.key)) {
                final first = n.children.first.key;
                first.contains('.') && widget.onOpenChild != null ? widget.onOpenChild!(first) : widget.onOpen(first);
              }
            },
          ),
          if (_open == n.key)
            for (final c in n.children)
              Padding(
                padding: const EdgeInsets.only(left: 18),
                child: _NavItem(
                  key: ValueKey('nav-${c.key}'),
                  icon: c.icon,
                  label: c.label,
                  selected: _selectedChild(n, c),
                  badge: widget.badges[c.key] ?? 0,
                  onTap: () => c.key.contains('.') && widget.onOpenChild != null ? widget.onOpenChild!(c.key) : widget.onOpen(c.key),
                ),
              ),
        ],
    ],
  );
}


class _NavItem extends StatelessWidget {
  const _NavItem({super.key, required this.icon, required this.label, required this.selected, required this.onTap, this.open, this.strong = false, this.badge = 0});

  /// How many are waiting here (a number at the end of the row).
  final int badge;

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
              Icon(lightTab(icon), size: 20, color: selected || strong ? Ex.ink : kMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: Ex.text(size: 14.5, weight: selected || strong ? FontWeight.w700 : FontWeight.w500, color: selected || strong ? Ex.ink : kBody)),
              ),
              if (badge > 0) Padding(padding: EdgeInsets.only(left: 6, right: open != null ? 4 : 0), child: RailBadge(count: badge)),
              if (open != null) Icon(open! ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: kMuted),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SchoolSwitcher extends StatelessWidget {
  const _SchoolSwitcher({required this.current, this.test = false, this.compact = false});
  final SchoolCtx current;
  final bool test;

  /// The sidebar is folded: only the school's logo.
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final others = session.user.schools().where((s) => s['membership'] == 1 && s['id'] != current.id).toList();
    return ExMenu<String>(
      tooltip: 'Switch school',
      onSelected: (id) {
        if (id == '*') {
          Navigator.of(context).maybePop();
        } else {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SchoolShell(schoolId: id)));
        }
      },
      items: [
        for (final s in others) ExMenuItem(s['id'] as String, s['name'] as String, leading: SchoolLogo(name: s['name'] as String, id: s['id'] as String, size: 26)),
        const ExMenuItem('*', 'All your schools', icon: Icons.apps),
      ],
      child: compact
          ? Padding(padding: const EdgeInsets.fromLTRB(0, 18, 0, 10), child: Center(child: SchoolLogo(name: current.name, id: current.id, size: 40)))
          : Padding(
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

String syncLine(SchoolSync s) => switch (s.link) {
  Link.live => s.waiting > 0 ? 'Sending ${s.waiting}…' : 'Up to date',
  Link.syncing => 'Syncing…',
  Link.connecting => 'Connecting…',
  Link.offline => s.waiting > 0 ? 'Offline · ${s.waiting} waiting' : 'Offline',
};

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



/// A destination opened on its own (from More or a link on a phone): back button, its name, no bar. A menu with tabs (People,
/// Administration, Finance, Notices) opened this way switches tab when a link asks for another one while it is open.
class DestPage extends StatefulWidget {
  const DestPage({super.key, required this.dest, this.at, this.asked, this.onShown});
  final String dest;
  final PlaceAt? at;
  final ValueNotifier<(String, PlaceAt)?>? asked;

  /// Called with true when the page is built and false when it goes away (the shell counts the menus open).
  final void Function(bool shown)? onShown;
  @override
  State<DestPage> createState() => _DestPageState();
}

class _DestPageState extends State<DestPage> {
  late PlaceAt? _at = widget.at;

  void _listen() {
    final a = widget.asked?.value;
    if (a != null && a.$1 == widget.dest && mounted) setState(() => _at = a.$2);
  }

  @override
  void initState() {
    super.initState();
    widget.onShown?.call(true);
    widget.asked?.addListener(_listen);
  }

  @override
  void dispose() {
    widget.asked?.removeListener(_listen);
    widget.onShown?.call(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctx = School.of(context);
    return BarToolsScope(
      builder: (context, slot) => Scaffold(
        appBar: AppBar(
          titleSpacing: 4,
          leadingWidth: 62,
          leading: const Center(child: BackSquare(size: 40)),
          title: Semantics(header: true, label: destLabel(widget.dest), child: const SizedBox.shrink()),
          actions: [
            slot,
            IconButton(tooltip: 'Search', onPressed: () => openSearch(context, ctx), icon: const Icon(Icons.search)),
            const SizedBox(width: 6),
          ],
        ),
        body: destPage(widget.dest, at: _at),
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
    // the same groups in the same order as the sidebar; Notices last
    final nodes = navOf(s.access, hasCurrentTerm: currentTerm(s.db) != null);
    final order = <String>[
      for (final n in nodes)
        if (const {'teaching', 'facilities', 'stock'}.contains(n.key)) ...[for (final c in n.children) c.key] else n.dest,
    ];
    final left = moreDestsFor(s.access);
    final dests = [
      for (final k in order)
        for (final d in left)
          if (d.key == k && k != 'notices') d,
    ];
    final notices = left.where((d) => d.key == 'notices').toList();
    return SchoolWatch<Map<String, AreaSummary>>(
      tables: const {'students', 'invoices', 'payments', 'visits', 'incidents', 'notices', 'memberships', 'roles', 'terms', 'exams', ...recordTables},
      query: (db, s) => {
        for (final d in [...dests, ...notices]) d.key: areaSummary(s, d.key),
      },
      builder: (context, sums) => SectionPage(
        children: [
          for (final g in [...moreGroups, ''])
            Group(
              title: g,
              top: g == moreGroups.firstWhere((x) => dests.any((d) => d.group == x), orElse: () => g) ? 6 : 22,
              children: [
                for (final d in g.isEmpty ? notices : dests.where((d) => d.group == g))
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

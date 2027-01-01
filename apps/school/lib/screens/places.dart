// The main menus that hold tabs: People and Administration. Each is one destination; phones give it a bottom bar of its
// own (the main bar is hidden, Back goes home), wide screens a row of Segments at the top. This file says which tabs a person
// gets, keeps the last tab while the app is open, and turns the old and new keys of links into a place (resolveKey).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../ui/nav.dart' show NavShows;
import '../settings/settings_parts.dart' show maySeeAcademicsPart, settingsPages, settingsPartsFor;
import '../ui/kit.dart';
import '../ui/tab_icons.dart';
import '../ui/managed_list.dart';
import '../ui/tabs_row.dart';
import 'academics.dart' show termSectionsFor;
import 'finance.dart' show financeTabsOf;

/// What each Finance place was called before the fourteen, so that people still find it by the old name.
const _financeOld = {'dashboard': 'overview home', 'expenditure': 'expenses spending', 'payroll': 'salaries pay staff', 'procurement': 'requests purchases buying orders', 'scholarships': 'waivers bursaries sponsors', 'accounting': 'ledger journals books', 'periods': 'year end close months'};


/// One tab of a menu: its key, one-word name and icon.
class PlaceTab {
  const PlaceTab(this.key, this.label, this.icon);
  final String key;
  final String label;
  final IconData icon;
}

const _students = PlaceTab('students', 'Students', Icons.groups_outlined);
const _staff = PlaceTab('staff', 'Staff', Icons.badge_outlined);
const _guardians = PlaceTab('guardians', 'Guardians', LucideIcons.heartHandshake);
const _departments = PlaceTab('departments', 'Departments', LucideIcons.folderTree);
const _roles = PlaceTab('roles', 'Roles', Icons.key_outlined);
const _health = PlaceTab('health', 'Health', Icons.medical_services_outlined);
const _discipline = PlaceTab('discipline', 'Discipline', Icons.flag_outlined);
const _history = PlaceTab('history', 'History', Icons.history);

Set<String> _areaKeys(Access a) => {for (final x in a.officeAreas) x.key};

/// The tabs of People this person may use, in order: Students, Staff, Guardians, Departments, Roles.
List<PlaceTab> peopleTabsFor(Access a) {
  final areas = _areaKeys(a);
  final keep = areas.contains('people');
  return [
    if (areas.contains('students') || a.anywhere('students', 'list')) _students,
    if (keep || a.anywhere('staff', 'list')) _staff,
    if (a.anywhere('guardians', 'list')) _guardians,
    // whoever may be invited to a department's meetings reaches them here: members, deputies, who writes the minutes, not only the office
    if (keep || (a.anywhere('departments', 'list') && a.anywhere('dept_meetings', 'list'))) _departments,
    if (areas.contains('roles')) _roles,
  ];
}

/// The tabs of Administration: Health, Discipline, History (the school's settings have a place of their own: settings/settings_place.dart).
List<PlaceTab> adminTabsFor(Access a) {
  final areas = _areaKeys(a);
  return [
    if (areas.contains('health')) _health,
    if (areas.contains('discipline')) _discipline,
    if (a.anywhere('audit', 'view')) _history,
  ];
}

List<String> peopleTabKeys(Access a) => [for (final t in peopleTabsFor(a)) t.key];
List<String> adminTabKeys(Access a) => [for (final t in adminTabsFor(a)) t.key];

/// May write notices or manage them (then Notices has Inbox and Sent).
bool mayWriteNotices(Access a) => _areaKeys(a).contains('notices') || a.anywhere('notices', 'draft');

/// Where a link goes: the main destination, its tab and the part of the tab (Staff: subordinate or teachers; Roles: permissions
/// or assignments; Notices: inbox or sent), and `arg` for something to open on arrival ('invites'). A term section (grades, exams,
/// timetable) is a part of Academics: `section`.
typedef PlaceLink = ({String dest, String? tab, String? sub, String? arg, String? section});

PlaceLink _at(String dest, [String? tab, String? sub, String? arg, String? section]) => (dest: dest, tab: tab, sub: sub, arg: arg, section: section);

/// The sections that sit inside a term (Academics).
const termKeys = {'grades', 'exams', 'timetable'};

/// What a key points at, for this person, among the destinations they have (`dests`). Old keys keep working: students, people,
/// staff, teachers, invites, departments, guardians, roles → People; health, discipline, history, settings → Administration;
/// school → Administration (or Notices for those with none); notices → Notices; pay, requests → Finance; terms → Timetable of
/// the current term. New keys are `dest.tab` or `dest.tab.part` (people.staff.teachers, admin.health, finance.pay).
/// Null when the key points at nothing this person may use.
PlaceLink? resolveKey(String key, Access a, Set<String> dests) {
  PlaceLink? checked(PlaceLink l) {
    if (!dests.contains(l.dest)) return null;
    return l;
  }

  final dots = key.split('.');
  if (dots.length > 1 && const {'people', 'admin', 'finance', 'notices', 'academics', 'settings'}.contains(dots[0])) {
    final dest = dots[0];
    // what used to be the Subjects page of Academics, the settings of Administration and of Finance now live in Settings
    if (dest == 'academics' && dots[1] == 'subjects') return maySeeAcademicsPart(a) ? checked(_at('settings', 'academics', 'subjects')) : null;
    if (dest == 'admin' && dots[1] == 'settings') return checked(_at('settings'));
    if (dest == 'finance' && dots[1] == 'settings') return settingsPartsFor(a).any((p) => p.key == 'finance') ? checked(_at('settings', 'finance', dots.length > 2 ? dots[2] : null)) : null;
    if (dest == 'settings') return settingsPartsFor(a).any((p) => p.key == dots[1]) ? checked(_at('settings', dots[1], dots.length > 2 ? dots[2] : null)) : null;
    if (dest == 'academics') return termKeys.contains(dots[1]) ? checked(_at('academics', null, null, null, dots[1])) : null;
    if (dest == 'notices') return checked(_at('notices', null, dots[1]));
    return checked(_at(dest, dots[1], dots.length > 2 ? dots[2] : null));
  }
  final l = switch (key) {
    'students' || 'departments' || 'guardians' || 'roles' => _at('people', key),
    'people' || 'staff' => _at('people', 'staff', 'subordinate'),
    'teachers' => _at('people', 'staff', 'teachers'),
    'invites' => _at('people', 'staff', 'invites'),
    'health' || 'discipline' || 'history' => _at('admin', key),
    'settings' => _at('settings'),
    'admin' => _at('admin'),
    'school' => dests.contains('admin') ? _at('admin') : _at('notices'),
    'notices' => _at('notices'),
    'pay' || 'requests' => _at('finance', key),
    'fees' => _at('finance'),
    'terms' || 'timetable' => _at('academics', null, null, null, 'timetable'),
    'grades' || 'exams' => _at('academics', null, null, null, key),
    _ => dests.contains(key) ? _at(key) : null,
  };
  return l == null ? null : checked(l);
}

/// The tab a menu opens on: the one asked for if this person has it, else the last one used, else the first.
String tabFor(List<PlaceTab> tabs, String dest, String? asked) {
  if (tabs.any((t) => t.key == asked)) return asked!;
  final last = _lastTab[dest];
  if (tabs.any((t) => t.key == last)) return last!;
  return tabs.first.key;
}

/// The tab chosen last in each menu, kept while the app is open.
final _lastTab = <String, String>{};

/// A request to show a tab (and part of it) in a menu that is already open: each request is a new object, so asking for the
/// same tab twice still changes the page.
class PlaceAt {
  PlaceAt({this.tab, this.sub, this.arg});
  final String? tab;
  final String? sub;
  final String? arg;
}

/// A menu with tabs: phones show a bar of its own at the bottom, wide screens Segments at the top. Fewer than two tabs: no bar.
class PlaceFrame extends StatefulWidget {
  const PlaceFrame({super.key, required this.dest, required this.tabs, required this.build, this.at});
  final String dest;
  final List<PlaceTab> tabs;

  /// The page of a tab; `sub` and `arg` come from the request that opened it.
  final Widget Function(BuildContext context, String tab, String? sub, String? arg) build;
  final PlaceAt? at;

  @override
  State<PlaceFrame> createState() => _PlaceFrameState();
}

class _PlaceFrameState extends State<PlaceFrame> {
  late String _tab = tabFor(widget.tabs, widget.dest, widget.at?.tab);
  late PlaceAt? _at = widget.at;

  @override
  void didUpdateWidget(covariant PlaceFrame old) {
    super.didUpdateWidget(old);
    if (!identical(widget.at, old.at) && widget.at != null) {
      _at = widget.at;
      _tab = tabFor(widget.tabs, widget.dest, widget.at!.tab);
      _lastTab[widget.dest] = _tab;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    if (tabs.isEmpty) return const SizedBox.shrink();
    final now = tabs.firstWhere((t) => t.key == _tab, orElse: () => tabs.first);
    void pick(String k) => setState(() {
      _at = null;
      _lastTab[widget.dest] = _tab = k;
    });
    final at = _at != null && (_at!.tab == null || _at!.tab == now.key) ? _at : null;
    final body = KeyedSubtree(key: ValueKey('${widget.dest}-${now.key}'), child: widget.build(context, now.key, at?.sub, at?.arg));
    if (isWide(context)) {
      if (tabs.length < 2) return body;
      // the page inside may put its filter button, its tools and its add button in this row, and its selection bar in place of it
      return ChromeHost(
        builder: (context, chrome) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChromeRow(
              chrome: chrome,
              barPadding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
              row: (c, ch) => TabsRow(
                padding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
                tabs: NavShows.has(context, widget.dest)
                    ? null
                    : Segments<String>(items: [for (final t in tabs) (t.key, t.label)], value: now.key, expand: false, onChanged: pick),
                tools: ch.tools,
                filter: ch.filter,
                add: ch.add,
              ),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: body,
      bottomNavigationBar: tabs.length < 2
          ? null
          : CurveBar(items: [for (final t in tabs) (lightTab(t.icon), t.label)], selected: tabs.indexOf(now), onSelected: (i) => pick(tabs[i].key)),
    );
  }
}

/// Every inner page this person may open, by its name, for search: its title, words that find it, icon and the key that opens it.
List<({String title, String words, IconData icon, String key})> innerPages(Access a) => [
  for (final t in peopleTabsFor(a)) (title: t.label, words: 'people', icon: t.icon, key: 'people.${t.key}'),
  if (peopleTabKeys(a).contains('staff')) ...[
    (title: 'Subordinate staff', words: 'people staff not teachers', icon: _staff.icon, key: 'people.staff.subordinate'),
    (title: 'Teachers', words: 'people staff teachers licence', icon: LucideIcons.graduationCap, key: 'people.staff.teachers'),
  ],
  if (peopleTabKeys(a).contains('roles')) ...[
    (title: 'Permissions', words: 'people roles what a role may do switches', icon: _roles.icon, key: 'people.roles.permissions'),
    (title: 'Assignments', words: 'people roles who holds a role cover', icon: _roles.icon, key: 'people.roles.assignments'),
  ],
  for (final t in adminTabsFor(a)) (title: t.label, words: 'administration', icon: t.icon, key: 'admin.${t.key}'),
  ...settingsPages(a),
  for (final (k, label) in financeTabsOf(a)) (title: label, words: 'finance money ${_financeOld[k] ?? ''}', icon: Icons.account_balance_wallet_outlined, key: 'finance.$k'),
  for (final t in termSectionsFor(a)) (title: '${t.label} this term', words: 'academics term ${t.key}', icon: t.icon, key: t.key),
  if (_areaKeys(a).contains('people')) (title: 'Invites', words: 'people staff invited not accepted waiting send again cancel', icon: Icons.person_add_alt, key: 'people.staff.invites'),
  (title: 'Inbox', words: 'notices announcements', icon: Icons.campaign_outlined, key: 'notices.inbox'),
  if (mayWriteNotices(a)) (title: 'Sent notices', words: 'notices announcements drafts readers write', icon: Icons.campaign_outlined, key: 'notices.sent'),
];

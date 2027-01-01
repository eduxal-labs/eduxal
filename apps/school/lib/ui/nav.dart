// The menu of a school as a tree: the sidebar of a wide screen and the groups of More on a phone are both made from it, so they show the same
// groups in the same order. A section whose tabs are places of their own (People, Academics, Finance, Administration) opens as an accordion with its
// tabs as children; Facilities, Stock and Teaching do the same; a section with one child is a plain entry; Notices is last. Only what a person may
// use is in it. Every key is one `resolveKey` understands (people.students, finance.pay, academics.timetable ...), so old links keep working.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../screens/academics.dart' show hasAcademics, onlyPublishedTimetables, termSectionsFor;
import '../screens/finance.dart' show financeTabsOf, hasFinanceMenu;
import '../screens/places.dart' show adminTabsFor, peopleTabsFor;
import '../settings/settings_parts.dart' show SettingsPart, settingsPartsFor;

class NavNode {
  const NavNode(this.key, this.label, this.icon, [this.children = const [], this.page]);

  /// The key a tap opens (a destination, or a place inside one: people.students).
  final String key;
  final String label;
  final IconData icon;
  final List<NavNode> children;

  /// A group that is also a page of its own (Academics: the academic years): a tap on the group opens that page and opens the group, and it
  /// has no row of its own among its children. What the page is called in the folded sidebar's small menu.
  final String? page;
  bool get group => children.length > 1;

  /// The destination this belongs to: people for people.staff.teachers.
  String get dest => key.split('.').first;
}

/// What a person may open, in the order of the sidebar and of More. [facilities] and [stock] are the records they hold (library, labs ...).
List<NavNode> navFor(
  Access a, {
  required bool hasCurrentTerm,
  required List<({String key, String label, IconData icon})> teaching,
  required List<({String key, String label, IconData icon})> facilities,
  required List<({String key, String label, IconData icon})> stock,
  required ({String key, String label, IconData icon})? children,
  ({String key, String label, IconData icon})? online,
}) {
  NavNode leaf(({String key, String label, IconData icon}) d) => NavNode(d.key, d.label, d.icon);
  final out = <NavNode>[];
  if (children != null) out.add(leaf(children));
  if (online != null) out.add(leaf(online));
  // Teaching: Lessons, Online, Classes
  if (teaching.length == 1) {
    out.add(leaf(teaching.first));
  } else if (teaching.length > 1) {
    out.add(NavNode('teaching', 'Teaching', Icons.menu_book_outlined, [for (final t in teaching) leaf(t)]));
  }
  // People: Students, Teachers, Subordinate staff, Invites, Guardians, Departments, Roles
  final people = <NavNode>[
    for (final t in peopleTabsFor(a))
      if (t.key == 'staff') ...[
        NavNode('people.staff.teachers', 'Teachers', LucideIcons.graduationCap),
        NavNode('people.staff.subordinate', 'Subordinate staff', t.icon),
        // the invites that were not accepted: a third tab of Staff for those who keep the staff
        if (a.officeAreas.any((x) => x.key == 'people')) NavNode('people.staff.invites', 'Invites', Icons.person_add_alt),
      ] else
        NavNode('people.${t.key}', t.label, t.icon),
  ];
  if (people.isNotEmpty) {
    out.add(people.length == 1 ? NavNode('people', 'People', Icons.groups_outlined) : NavNode('people', 'People', Icons.groups_outlined, people));
  }
  // Academics: the academic years are its own page; the timetable, exams and grades of the current term are its places (the subjects are under Settings)
  if (hasAcademics(a)) {
    final sections = onlyPublishedTimetables(a) || !hasCurrentTerm ? const [] : termSectionsFor(a);
    final kids = <NavNode>[for (final t in sections.reversed) NavNode('academics.${t.key}', t.label, t.icon)];
    out.add(kids.length < 2 ? const NavNode('academics', 'Academics', Icons.school_outlined) : NavNode('academics', 'Academics', Icons.school_outlined, kids, 'Academic years'));
  }
  // Finance
  if (hasFinanceMenu(a)) {
    final tabs = financeTabsOf(a);
    out.add(
      tabs.length < 2
          ? const NavNode('finance', 'Finance', Icons.account_balance_wallet_outlined)
          : NavNode('finance', 'Finance', Icons.account_balance_wallet_outlined, [for (final t in tabs) NavNode('finance.${t.$1}', t.$2, _financeIcon(t.$1))]),
    );
  }
  // Administration: Health, Discipline, History
  final admin = adminTabsFor(a);
  if (admin.isNotEmpty) {
    out.add(
      admin.length == 1
          ? const NavNode('admin', 'Administration', Icons.account_balance_outlined)
          : NavNode('admin', 'Administration', Icons.account_balance_outlined, [for (final t in admin) NavNode('admin.${t.key}', t.label, t.icon)]),
    );
  }
  // Settings: the school's own settings, in parts (on a phone the parts are tabs on top of the page)
  final parts = settingsPartsFor(a);
  if (parts.isNotEmpty) {
    NavNode part(SettingsPart p) => NavNode(p.link, p.label, p.icon);
    out.add(parts.length == 1 ? const NavNode('settings', 'Settings', LucideIcons.settings) : NavNode('settings', 'Settings', LucideIcons.settings, [for (final p in parts) part(p)]));
  }
  if (facilities.length == 1) {
    out.add(leaf(facilities.first));
  } else if (facilities.length > 1) {
    out.add(NavNode('facilities', 'Facilities', LucideIcons.library, [for (final f in facilities) leaf(f)]));
  }
  if (stock.length == 1) {
    out.add(leaf(stock.first));
  } else if (stock.length > 1) {
    out.add(NavNode('stock', 'Stock', LucideIcons.package, [for (final f in stock) leaf(f)]));
  }
  // Notices is always the last section
  out.add(const NavNode('notices', 'Notices', Icons.campaign_outlined));
  return out;
}

IconData _financeIcon(String key) => switch (key) {
  'dashboard' || 'overview' => LucideIcons.layoutDashboard,
  'fees' => Icons.account_balance_wallet_outlined,
  'payments' => LucideIcons.handCoins,
  'receipts' => LucideIcons.receiptText,
  'expenditure' || 'expenses' => LucideIcons.receipt,
  'budgets' => LucideIcons.chartPie,
  'accounting' => LucideIcons.bookOpen,
  'bank' => LucideIcons.landmark,
  'payroll' || 'salaries' => LucideIcons.banknote,
  'scholarships' => LucideIcons.gift,
  'procurement' || 'requests' => LucideIcons.shoppingCart,
  'reports' => LucideIcons.chartColumn,
  'periods' => LucideIcons.calendarCheck,
  'settings' => LucideIcons.settings,
  _ => Icons.payments_outlined,
};

/// Tells the pages inside which menus are open in the sidebar, so that they leave out their own row of tabs: the sidebar already shows them.
class NavShows extends InheritedWidget {
  const NavShows({super.key, required this.dests, required super.child});
  final Set<String> dests;

  /// Is this menu's list of tabs in the sidebar (on a wide screen)?
  static bool has(BuildContext context, String dest) => context.dependOnInheritedWidgetOfExactType<NavShows>()?.dests.contains(dest) ?? false;
  @override
  bool updateShouldNotify(NavShows old) => old.dests.length != dests.length || !old.dests.containsAll(dests);
}

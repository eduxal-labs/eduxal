// What the old Records page held, one page each: Library, Laboratories, Boarding (while the school's boarding setting is
// on), Kitchen, Stores and Equipment. Each shows only to those who may read it, has its own numbers at the top, its own
// one-word tabs where it has more than one list, and its own + (with the right maker for Generate in a Test school).
// This file is the frame they share, the way to a page by its key, the one-line summaries for More, and what the
// records hold about one student.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart';
import '../data/records_tables.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'area_requests.dart';
import 'home_board.dart' show Mini, MiniRow;
import 'office.dart' show AreaSummary;
import 'office_b_common.dart';
import 'records_boarding.dart';
import 'records_data.dart';
import 'records_equipment.dart';
import 'records_kitchen.dart';
import 'records_labs.dart';
import 'records_library.dart';
import 'records_stores.dart';

/// The keys of the pages of records, in the order More lists them.
final recordKeys = {for (final r in recordAreas) r.key};

Widget recordPage(String key) => switch (key) {
  'library' => const LibraryPage(),
  'labs' => const LabsPage(),
  'boarding' => const BoardingPage(),
  'kitchen' => const KitchenPage(),
  'stores' => const StoresPage(),
  'equipment' => const EquipmentPage(),
  _ => const SizedBox.shrink(),
};

/// Where an old link to Records ('records', 'records/stock', 'records/library' …) goes now: the page that holds what it pointed at, or
/// failing that the first page of records this person may open; 'today' when they may open none.
String recordsLink(String? old, Access? a) {
  final want = switch (old) { 'stock' => 'stores', 'equipment' => 'equipment', 'labs' => 'labs', 'boarding' => 'boarding', 'kitchen' => 'kitchen', 'library' => 'library', _ => null };
  final held = a?.recordsHeld.map((r) => r.key).toList() ?? const <String>[];
  if (want != null && held.contains(want)) return want;
  return held.firstOrNull ?? 'today';
}

/// The one line More shows under a page of records, and the red number (things that need doing).
AreaSummary recordSummary(SchoolCtx s, String key) {
  final db = s.db, now = DateTime.now().millisecondsSinceEpoch;
  switch (key) {
    case 'library':
      final late = overdueLoans(db, now).length, out = db.count('SELECT count(*) FROM loans WHERE state = 0');
      return AreaSummary(late > 0 ? '$late overdue · $out out' : (out > 0 ? '$out books out' : 'Books and loans'), late);
    case 'labs':
      final n = db.count('SELECT count(*) FROM labs'), soon = db.count('SELECT count(*) FROM bookings WHERE status = 0 AND ends > ?', [now]);
      return AreaSummary(n == 0 ? 'No labs yet' : '${plural(n, 'lab')}${soon > 0 ? ' · $soon booked' : ''}');
    case 'boarding':
      final b = bedCount(db), out = db.count('SELECT count(*) FROM leaves WHERE back IS NULL');
      return AreaSummary(b.beds == 0 ? 'Houses, cubes and roll call' : '${b.taken} of ${b.beds} beds${out > 0 ? ' · $out out' : ''}');
    case 'kitchen':
      final low = lowIn(db, const [kindKitchen]);
      return AreaSummary(low > 0 ? '$low low on stock' : 'Menu, meals and food stock', low);
    case 'stores':
      final low = lowIn(db, [for (var k = 0; k < storeKinds.length; k++) if (s.access.can('stock', 'list', const [], k)) k]);
      return AreaSummary(low > 0 ? '$low low on stock' : 'Everything in stock', low);
    case 'equipment':
      final n = db.count('SELECT count(*) FROM assets WHERE status < 4'), bad = db.count('SELECT count(*) FROM assets WHERE status IN (1, 2)');
      return AreaSummary(n == 0 ? 'No equipment yet' : '${plural(n, 'item')}${bad > 0 ? ' · $bad need care' : ''}');
  }
  return const AreaSummary('');
}

/// One tab of a page of records: what its name is, and what + does there (nothing: no +).
class RTab {
  const RTab(this.key, this.label, {this.add, this.onAdd, this.make});
  final String key;
  final String label;

  /// The + tooltip, and what it does.
  final String? add;
  final void Function(BuildContext context)? onAdd;

  /// The maker for Generate in a Test school.
  final Make? make;
}

/// The frame of a page of records: the numbers, the tabs (when there is more than one), the list of the open tab and the + of
/// that tab. It reads again when any table of the records changes. The open tab is kept while the page is open.
class RecordsFrame extends StatefulWidget {
  const RecordsFrame({super.key, required this.title, required this.tabs, required this.numbers, required this.body, this.tools = const [], this.initial, this.area});
  final String title;

  /// The part of the school this is: it gets a Requests tab for asking finance (see area_requests.dart).
  final String? area;
  final List<RTab> Function(BuildContext context, SchoolCtx s) tabs;
  final List<Mini> Function(BuildContext context, SchoolCtx s, void Function(String tab) open) numbers;
  final List<Widget> Function(BuildContext context, SchoolCtx s, String tab) body;
  final List<Widget> tools;

  /// The tab to open on.
  final String? initial;
  @override
  State<RecordsFrame> createState() => _RecordsFrameState();
}

/// Lets what is inside a page of records open another of its tabs (a store opens the Items tab filtered to it).
class _TabOpener extends InheritedWidget {
  const _TabOpener({required this.open, required super.child});
  final void Function(String tab) open;
  @override
  bool updateShouldNotify(_TabOpener old) => false;
}

/// Opens a tab of the page of records this is inside.
void openRecordsTab(BuildContext context, String tab) => context.getInheritedWidgetOfExactType<_TabOpener>()?.open(tab);

class _RecordsFrameState extends State<RecordsFrame> {
  late String? tab = widget.initial;

  @override
  Widget build(BuildContext context) => SchoolWatch<int>(
    tables: recordTables.toSet(),
    query: (db, s) => 0,
    builder: (context, _) {
      final s = School.of(context);
      final asks = widget.area != null && canRequest(s);
      final tabs = [...widget.tabs(context, s), if (asks) const RTab('requests', 'Requests')];
      final now = tabs.firstWhere((t) => t.key == tab, orElse: () => tabs.first);
      final minis = widget.numbers(context, s, (t) => setState(() => tab = t));
      return _TabOpener(
        open: (t) => setState(() => tab = t),
        child: AreaPage(
        title: widget.title,
        action: now.onAdd == null ? null : now.add,
        onAction: now.onAdd == null ? null : () => now.onAdd!(context),
        make: now.make,
        tools: widget.tools,
        // the tabs, the tools and the + share one row (a menu's page has no title of its own: the sidebar and the tabs say where it is)
        tabs: tabs.length > 1 ? Segments<String>(items: [for (final t in tabs) (t.key, t.label)], value: now.key, expand: !isWide(context), onChanged: (v) => setState(() => tab = v)) : null,
        children: [
          if (minis.isNotEmpty) ...[const SizedBox(height: 4), MiniRow(minis: minis, strip: true), const SizedBox(height: 14)],
          if (asks && now.key == 'requests') AreaRequests(area: widget.area!) else ...widget.body(context, s, now.key),
          const SizedBox(height: 24),
        ],
      ),
      );
    },
  );
}

/// What the records hold about one student: their library books and their cube. Shown on the student's page, for staff
/// who may see them and for the student and their guardians. Nothing shows for anyone else.
Widget recordsOfStudent(BuildContext context, String student) {
  final a = School.of(context).access;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (a.anywhere('loans', 'list')) studentLoans(context, student),
      if (a.anywhere('beds', 'list')) studentCube(context, student),
    ],
  );
}

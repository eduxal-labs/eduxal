// Records: stock, equipment, library, boarding, kitchen and laboratories. One area in the main navigation for
// people who may change any of them; each tab shows only what they may read. Boarding shows only while the
// school's boarding setting is on. Phones put a + at the bottom right; every tab has an empty state with one.

import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/records_tables.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart' show AreaSummary;
import 'office_b_common.dart';
import 'records_boarding.dart';
import 'records_data.dart';
import 'records_kitchen.dart';
import 'records_kit.dart' show RIcons;
import 'records_library.dart';
import 'records_settings.dart';
import 'records_stock.dart';

/// One tab: its key, label, the table that says the user may read it, and what + does there.
class _Tab {
  const _Tab(this.key, this.label, this.table, this.add, this.addAction, this.make);
  final String key;
  final String label;
  final String table;
  final String add;
  final String addAction;
  final String make;
}

const _tabs = [
  _Tab('stock', 'Stock', 'stock', 'Item', 'add', 'stock'),
  _Tab('equipment', 'Equipment', 'assets', 'Equipment', 'add', 'assets'),
  _Tab('library', 'Library', 'books', 'Book', 'add', 'books'),
  _Tab('boarding', 'Boarding', 'houses', 'House', 'add', 'boarding'),
  _Tab('kitchen', 'Kitchen', 'meals', 'Meal', 'serve', 'meals'),
  _Tab('labs', 'Labs', 'labs', 'Lab', 'add', 'labs'),
];

AreaSummary recordsSummary(SchoolCtx s) {
  final low = lowCount(s.db), late = overdueLoans(s.db, DateTime.now().millisecondsSinceEpoch).length;
  return AreaSummary([
    if (low > 0) '$low low on stock',
    if (late > 0) '$late books overdue',
    if (low == 0 && late == 0) 'Stock, library, boarding, kitchen and labs',
  ].join(' · '), low + late);
}

class RecordsArea extends StatefulWidget {
  const RecordsArea({super.key});
  @override
  State<RecordsArea> createState() => _RecordsAreaState();
}

class _RecordsAreaState extends State<RecordsArea> {
  String? tab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<bool>(
      tables: const {'keeping', '_ready'},
      query: (db, s) => boardingOn(db),
      builder: (context, boarding) {
        final mine = [
          for (final t in _tabs)
            if (s.access.anywhere(t.table, 'list') && (t.key != 'boarding' || boarding)) t,
        ];
        if (mine.isEmpty) return const AreaPage(title: 'Records', children: [Note('Nothing here is shared with you yet.', tint: Tint.muted)]);
        final now = mine.firstWhere((t) => t.key == tab, orElse: () => mine.first);
        final canAdd = s.access.anywhere(now.table, now.addAction) || (now.key == 'stock' && s.access.anywhere('stores', 'add'));
        return AreaPage(
          title: 'Records',
          action: canAdd ? now.add : null,
          onAction: () => _add(context, now.key),
          make: Make(now.make),
          tools: [
            if (now.key == 'library') const MakeTool(make: Make('loans')),
            if (now.key == 'boarding') const MakeTool(make: Make('rolls')),
            if (s.access.anywhere('keeping', 'boarding') || s.access.anywhere('keeping', 'library')) IconButton(tooltip: 'Settings', onPressed: () => openRecordsSettings(context), icon: const Icon(RIcons.settings, size: 20))],
          tabs: mine.length > 1 ? Segments<String>(items: [for (final t in mine) (t.key, t.label)], value: now.key, expand: false, onChanged: (v) => setState(() => tab = v)) : null,
          children: [
            if (!boarding && s.access.anywhere('keeping', 'boarding')) const BoardingSwitch(top: 0),
            watched(recordTables.toSet(), (c, s) => switch (now.key) {
              'stock' => stockChildren(c, s),
              'equipment' => equipmentChildren(c, s),
              'library' => libraryChildren(c, s),
              'boarding' => boardingChildren(c, s),
              'kitchen' => kitchenChildren(c, s),
              _ => labsChildren(c, s),
            }),
          ],
        );
      },
    );
  }

  void _add(BuildContext context, String key) => switch (key) {
    'stock' => addItem(context),
    'equipment' => addAsset(context),
    'library' => addBook(context),
    'boarding' => addHouse(context),
    'kitchen' => serveMeal(context),
    _ => addLab(context),
  };
}

/// Hook for the Office area list (areaPage in office.dart).
Widget recordsPage() => const RecordsArea();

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

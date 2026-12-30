// Laboratories: the list of labs (each lab is made here), and each lab's own page with its bookings, its own stock and
// equipment, and its details. Lessons are booked by lab; apparatus and chemicals are issued and returned per practical.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'home_board.dart' show Mini;
import 'office_b_common.dart';
import 'records.dart';
import 'records_data.dart';
import 'records_equipment.dart' show addAsset, equipmentList;
import 'records_kit.dart';
import 'records_words.dart';
import 'records_stock.dart' show addItem, giveBack, makeStore, stockGroups, takeOut;

int _now() => DateTime.now().millisecondsSinceEpoch;

class LabsPage extends StatelessWidget {
  const LabsPage({super.key});
  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Laboratories',
    area: 'labs',
    tabs: (c, s) => [
      RTab('labs', 'Labs', add: s.access.anywhere('labs', 'add') && s.db.count('SELECT count(*) FROM labs') > 0 ? 'Add a lab' : null, onAdd: s.access.anywhere('labs', 'add') ? (c) => addLab(c) : null, make: const Make('labs')),
      RTab('booked', 'Booked', add: s.access.anywhere('bookings', 'book') && s.db.count('SELECT count(*) FROM labs') > 0 ? 'Book a lab' : null, onAdd: s.access.anywhere('bookings', 'book') ? (c) => bookLab(c) : null),
      if (storesOf(s.db, const [kindLab]).isNotEmpty) const RTab('stock', 'Stock'),
    ],
    numbers: (c, s, open) {
      final labs = s.db.count('SELECT count(*) FROM labs'), soon = s.db.count('SELECT count(*) FROM bookings WHERE status = 0 AND ends > ?', [_now()]);
      final low = lowIn(s.db, const [kindLab]);
      return [
        Mini(RIcons.lab, Tint.ink, '$labs', labs == 1 ? 'Lab' : 'Labs', () => open('labs')),
        Mini(RIcons.booked, Tint.ink, soon == 0 ? 'None' : '$soon', 'Lessons booked', () => open('booked')),
        Mini(RIcons.low, low > 0 ? Tint.red : Tint.muted, low == 0 ? 'None' : '$low', 'Running low', () => open('stock')),
      ];
    },
    body: (c, s, tab) => switch (tab) {
      'booked' => bookedList(c, s),
      'stock' => stockGroups(c, s, const [kindLab]),
      _ => labsList(c, s),
    },
  );
}

List<Widget> labsList(BuildContext context, SchoolCtx s) {
  final labs = s.db.select('SELECT * FROM labs ORDER BY name');
  if (labs.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.lab,
        title: 'No labs yet',
        body: 'Add a lab, book it for lessons, and keep its apparatus and chemicals in its own store.',
        addIcon: Icons.add,
        addLabel: 'Add a lab',
        make: const Make('labs'),
        onAdd: s.access.anywhere('labs', 'add') ? () => addLab(context) : null,
      ),
    ];
  }
  return [
    ManagedList<Map<String, Object?>>(
      id: 'labs-list',
      what: 'labs',
      specs: [
        FilterSpec('place', 'Place', [for (final p in {for (final l in labs) if (l['place'] != null) '${l['place']}'}.toList()..sort()) (p, p)]),
        const FilterSpec('store', 'Store', [('has', 'Has a store'), ('none', 'No store')]),
      ],
      rowsFor: (f) => [
        for (final l in labs)
          if ((f['place'] == null || '${l['place']}' == f['place']) && (f['store'] == null || (f['store'] == 'has') == (l['store'] != null))) l,
      ],
      keyOf: (l) => hexOf(l['id']),
      builder: (context, rows, sel) => Group(
        title: 'Labs',
        count: rows.length,
        children: [
          for (final l in rows)
            Item(
              icon: RIcons.lab,
              title: l['name'] as String,
              meta: [if (l['place'] != null) l['place'], if (l['store'] != null) 'Has a store', _next(s, l)].whereType<String>().join(' · '),
              onTap: () => go(context, LabPage(lab: hexOf(l['id']))),
            ),
        ],
      ),
    ),
  ];
}

String? _next(SchoolCtx s, Map<String, Object?> lab) {
  final b = s.db.first('SELECT starts FROM bookings WHERE lab = ? AND status = 0 AND ends > ? ORDER BY starts LIMIT 1', [lab['id'], _now()]);
  return b == null ? null : 'Next ${when(b['starts'] as int?)}';
}

/// Lessons booked from now on, in every lab (or in one).
List<Widget> bookedList(BuildContext context, SchoolCtx s, {Object? lab}) {
  final now = _now();
  final soon = s.db.select(
    'SELECT b.*, b.lab AS lab_id, l.name AS lab, u.name AS teacher FROM bookings b JOIN labs l ON l.id = b.lab LEFT JOIN users u ON u.id = b.teacher WHERE b.status = 0 AND b.ends > ?${lab == null ? '' : ' AND b.lab = ?'} ORDER BY b.starts LIMIT 40',
    [now, ?lab],
  );
  final past = s.db.select(
    'SELECT b.*, l.name AS lab, u.name AS teacher FROM bookings b JOIN labs l ON l.id = b.lab LEFT JOIN users u ON u.id = b.teacher WHERE (b.status != 0 OR b.ends <= ?)${lab == null ? '' : ' AND b.lab = ?'} ORDER BY b.starts DESC LIMIT 10',
    [now, ?lab],
  );
  Item row(Map<String, Object?> b, {bool old = false}) => Item(
    icon: RIcons.lab,
    tint: old ? Tint.muted : Tint.ink,
    title: lab == null ? '${b['topic']} · ${b['lab']}' : '${b['topic']}',
    meta: '${when(b['starts'] as int?)} · ${b['teacher'] ?? 'a teacher'}${old ? ' · ${const ['Booked', 'Finished', 'Cancelled'][(b['status'] as int).clamp(0, 2)]}' : ''}',
    onTap: old ? null : () => bookingActions(context, b),
  );
  final a = s.access;
  return [
    ManagedList<Map<String, Object?>>(
      id: 'bookings-${lab == null ? 'all' : hexOf(lab)}',
      what: 'lessons',
      specs: [
        if (lab == null) FilterSpec('lab', 'Lab', [for (final l in s.db.select('SELECT id, name FROM labs ORDER BY name')) (hexOf(l['id']), l['name'] as String)]),
        const FilterSpec('when', 'When', [('today', 'Today'), ('week', 'This week')]),
      ],
      rowsFor: (f) => [
        for (final b in soon)
          if ((f['lab'] == null || hexOf(b['lab_id']) == f['lab']) &&
              (f['when'] == null || (f['when'] == 'today' ? (b['starts'] as int) < dayStart(now) + day : (b['starts'] as int) < dayStart(now) + 7 * day)))
            b,
      ],
      keyOf: (b) => hexOf(b['id']),
      actions: [
        if (a.anywhere('bookings', 'finish'))
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.circleCheck,
            label: 'Finish',
            done: 'finished',
            run: (b) async {
              s.sync.act('bookings', 'finish', BookingsFinish(id: b['id'] as List<int>), what: 'Finished ${b['topic']}', local: (l) => l.put('bookings', {'id': b['id'], 'status': 1, 'updated': _now()}));
              return null;
            },
          ),
        if (a.anywhere('bookings', 'cancel'))
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.x,
            label: 'Cancel',
            danger: true,
            done: 'cancelled',
            ask: BulkAsk(title: 'Cancel these bookings?', yes: 'Cancel them', names: (b) => '${b['topic']} · ${b['lab']}'),
            run: (b) async {
              s.sync.act('bookings', 'cancel', BookingsCancel(id: b['id'] as List<int>), what: 'Cancelled ${b['topic']}', local: (l) => l.put('bookings', {'id': b['id'], 'status': 2, 'updated': _now()}));
              return null;
            },
          ),
      ],
      builder: (context, rows, sel) => Group(title: 'Booked', empty: 'No lessons booked.', children: [for (final b in rows) SelectableItem(id: hexOf(b['id']), item: row(b))]),
    ),
    if (past.isNotEmpty) Group(title: 'Before', children: [for (final b in past) row(b, old: true)]),
  ];
}

/// Makes a lab. It gets a store of its own for its apparatus and chemicals, unless one is chosen or none is wanted.
Future<void> addLab(BuildContext context) async {
  final s = School.of(context);
  final stores = s.db.select('SELECT id, name FROM stores WHERE kind = 3 ORDER BY name');
  final mayStore = s.access.anywhere('stores', 'add');
  final r = await askSheet(context, title: 'New lab', fields: [
    Ask('name', 'Name', words: labNames, used: used(s.db, 'labs', 'name')),
    Ask('place', 'Where', optional: true, words: equipmentPlaces, used: usedPlaces(s.db)),
    if (stores.isNotEmpty || mayStore)
      Ask('store', 'Its store', options: [if (mayStore) ('new', 'A new store'), ('none', 'None'), for (final x in stores) (hexOf(x['id']), x['name'] as String)], initial: mayStore ? 'new' : 'none'),
  ], action: 'Add');
  if (r == null) return;
  final id = newId();
  List<int>? store;
  final pick = r['store'] ?? '';
  if (pick == 'new') {
    store = await makeStore(s, '${r['name']} store', kindLab);
  } else if (pick.isNotEmpty && pick != 'none') {
    store = bytesOf(pick);
  }
  final place = r['place']!.isEmpty ? null : r['place'];
  s.sync.act('labs', 'add', LabsAdd(id: id, name: r['name'], store: store, place: place), what: 'Added the lab ${r['name']}', local: (l) => l.put('labs', {'id': id, 'name': r['name'], 'store': store, 'place': place, 'created': _now()}));
  done('Lab added.', offline: !s.sync.online);
}

Future<void> editLab(BuildContext context, Map<String, Object?> lab) async {
  final s = School.of(context);
  final r = await askSheet(context, title: 'Lab', fields: [Ask('name', 'Name', initial: lab['name'] as String, words: labNames, used: used(s.db, 'labs', 'name')), Ask('place', 'Where', optional: true, initial: (lab['place'] as String?) ?? '', words: equipmentPlaces, used: usedPlaces(s.db))], action: 'Save');
  if (r == null) return;
  final place = r['place']!.isEmpty ? null : r['place'];
  s.sync.act('labs', 'edit', LabsEdit(id: lab['id'] as List<int>, name: r['name'], place: place), what: 'Changed the lab ${r['name']}', local: (l) => l.put('labs', {'id': lab['id'], 'name': r['name'], 'place': place}));
  done('Saved.', offline: !s.sync.online);
}

/// One lab: bookings, its own stock and equipment, and its details.
class LabPage extends StatelessWidget {
  const LabPage({super.key, required this.lab});
  final String lab;

  @override
  Widget build(BuildContext context) => SchoolWatch<Map<String, Object?>?>(
    tables: const {'labs', 'stores'},
    query: (db, s) => db.first('SELECT l.*, st.name AS sname FROM labs l LEFT JOIN stores st ON st.id = l.store WHERE l.id = ?', [bytesOf(lab)]),
    builder: (context, l) {
      if (l == null) return const DrillPage(title: 'Lab', children: [Note('This lab is not on this device.', tint: Tint.muted)]);
      return RecordsFrame(
        title: l['name'] as String,
        tabs: (c, s) => [
          RTab('bookings', 'Bookings', add: s.access.anywhere('bookings', 'book') ? 'Book this lab' : null, onAdd: s.access.anywhere('bookings', 'book') ? (c) => bookLab(c, lab: hexOf(l['id'])) : null),
          if (l['store'] != null) RTab('stock', 'Stock', add: s.access.anywhere('stock', 'add') ? 'Add an item' : null, onAdd: s.access.anywhere('stock', 'add') ? (c) => addItem(c, store: hexOf(l['store'])) : null, make: const Make('stock')),
          RTab('equipment', 'Equipment', add: s.access.anywhere('assets', 'add') ? 'Add equipment' : null, onAdd: s.access.anywhere('assets', 'add') ? (c) => addAsset(c, place: l['name'] as String) : null, make: const Make('assets')),
          const RTab('details', 'Details'),
        ],
        numbers: (c, s, open) {
          final soon = s.db.count('SELECT count(*) FROM bookings WHERE lab = ? AND status = 0 AND ends > ?', [l['id'], _now()]);
          final items = l['store'] == null ? 0 : s.db.count('SELECT count(*) FROM stock WHERE store = ? AND archived = 0', [l['store']]);
          final low = l['store'] == null ? 0 : s.db.count('SELECT count(*) FROM stock WHERE store = ? AND archived = 0 AND low > 0 AND balance <= low', [l['store']]);
          final eq = _equipment(s, l).length;
          return [
            Mini(RIcons.booked, Tint.ink, soon == 0 ? 'None' : '$soon', 'Lessons booked', () => open('bookings')),
            Mini(RIcons.stock, low > 0 ? Tint.red : Tint.ink, l['store'] == null ? '0' : (low > 0 ? '$low low' : '$items'), l['store'] == null ? 'No store' : 'Items in stock', () => open(l['store'] == null ? 'details' : 'stock')),
            Mini(RIcons.tool, Tint.ink, '$eq', 'Equipment', () => open('equipment')),
          ];
        },
        body: (c, s, tab) => switch (tab) {
          'stock' => stockGroups(c, s, const [kindLab], store: l['store'], empty: 'No items yet. Add apparatus and chemicals.'),
          'equipment' => equipmentList(c, s, rows: _equipment(s, l), onAdd: s.access.anywhere('assets', 'add') ? () => addAsset(c, place: l['name'] as String) : null),
          'details' => [
            Group(
              title: 'Details',
              children: [
                Item(icon: RIcons.lab, title: l['name'] as String, meta: 'Name', action: s.access.anywhere('labs', 'edit') ? 'Edit' : null, onAction: () => editLab(c, l)),
                Item(icon: RIcons.pin, title: (l['place'] as String?) ?? 'No place set', meta: 'Where it is'),
                Item(icon: RIcons.stock, title: (l['sname'] as String?) ?? 'No store', meta: l['store'] == null ? 'Apparatus and chemicals have no store' : 'Its store'),
              ],
            ),
          ],
          _ => bookedList(c, s, lab: l['id']),
        },
      );
    },
  );
}

/// The equipment kept in this lab: whatever says the lab's name or place as where it is.
List<Map<String, Object?>> _equipment(SchoolCtx s, Map<String, Object?> lab) =>
    s.db.select('SELECT * FROM assets WHERE place IS NOT NULL AND lower(place) IN (lower(?), lower(?)) ORDER BY name', [lab['name'], (lab['place'] as String?) ?? lab['name']]);

/// Books a lab for a lesson ([lab] is the lab already chosen, when it is done from the lab's own page).
Future<void> bookLab(BuildContext context, {String? lab}) async {
  final s = School.of(context);
  final labs = s.db.select('SELECT id, name FROM labs ORDER BY name');
  if (labs.isEmpty) return toast('Add a lab first.');
  final chosen = lab ?? (labs.length == 1 ? hexOf(labs.first['id']) : await pickFrom(context, title: 'Which lab', items: [for (final l in labs) (hexOf(l['id']), l['name'] as String, null)]));
  if (chosen == null || !context.mounted) return;
  final r = await askSheet(context, title: 'Book', fields: [
    const Ask('topic', 'Lesson'),
    Ask('date', 'Day', date: true, initial: _isoDay(_now() + day)),
    Ask('hour', 'Starts at', options: [for (var h = 6; h <= 18; h++) ('$h', '${h.toString().padLeft(2, '0')}:00')], initial: '9'),
    const Ask('hours', 'For how many hours', options: [('1', '1'), ('2', '2'), ('3', '3'), ('4', '4')], initial: '1'),
  ], action: 'Book');
  if (r == null) return;
  final starts = DateTime.parse('${r['date']}T00:00:00Z').millisecondsSinceEpoch + int.parse(r['hour']!) * 3600000, ends = starts + int.parse(r['hours']!) * 3600000, id = newId();
  if (s.db.count('SELECT count(*) FROM bookings WHERE lab = ? AND status = 0 AND starts < ? AND ? < ends', [bytesOf(chosen), ends, starts]) > 0) return toast('The lab is booked then.');
  final now = _now();
  s.sync.act('bookings', 'book', BookingsBook(id: id, lab: bytesOf(chosen), teacher: s.meBytes, topic: r['topic'], starts: Int64(starts), ends: Int64(ends)), what: 'Booked the lab for ${r['topic']}', local: (l) => l.put('bookings', {'id': id, 'lab': bytesOf(chosen), 'teacher': s.meBytes, 'topic': r['topic'], 'starts': starts, 'ends': ends, 'status': 0, 'user': s.meBytes, 'created': now, 'updated': now}));
  done('Booked.', offline: !s.sync.online);
}

Future<void> bookingActions(BuildContext context, Map<String, Object?> b) async {
  final s = School.of(context);
  final a = await pickAction(context, title: '${b['topic']}', actions: [
    if (s.access.anywhere('movements', 'out')) ('issue', 'Issue'),
    if (s.access.anywhere('movements', 'back')) ('back', 'Return'),
    if (s.access.anywhere('movements', 'out')) ('broke', 'Broken'),
    if (s.access.anywhere('bookings', 'finish')) ('finish', 'Finish'),
    if (s.access.anywhere('bookings', 'cancel')) ('cancel', 'Cancel'),
  ]);
  if (a == null || !context.mounted) return;
  final id = b['id'] as List<int>;
  if (a == 'finish') {
    s.sync.act('bookings', 'finish', BookingsFinish(id: id), what: 'Finished ${b['topic']}', local: (l) => l.put('bookings', {'id': b['id'], 'status': 1, 'updated': _now()}));
  } else if (a == 'cancel') {
    s.sync.act('bookings', 'cancel', BookingsCancel(id: id), what: 'Cancelled ${b['topic']}', local: (l) => l.put('bookings', {'id': b['id'], 'status': 2, 'updated': _now()}));
  } else {
    final items = s.db.select('SELECT i.* FROM stock i JOIN stores st ON st.id = i.store WHERE st.kind = 3 AND i.archived = 0 ORDER BY i.name');
    final pick = await pickFrom(context, title: 'Which item', items: [for (final i in items) (hexOf(i['id']), i['name'] as String, qtyText(i['balance'] as int, i['unit'] as String))]);
    if (pick == null || !context.mounted) return;
    final item = items.firstWhere((i) => hexOf(i['id']) == pick);
    final batches = s.db.select('SELECT * FROM batches WHERE item = ? AND qty > 0 ORDER BY expiry IS NULL, expiry', [item['id']]);
    if (!context.mounted) return;
    final ref = hexOf(b['id']);
    if (a == 'back') return giveBack(context, item, ref: ref, refkind: 1);
    return takeOut(context, item, batches, ref: ref, refkind: 1, kinds: a == 'broke' ? const [5] : const [1]);
  }
  done('Saved.', offline: !s.sync.online);
}

String _isoDay(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String().substring(0, 10);

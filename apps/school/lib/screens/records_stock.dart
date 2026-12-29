// Records > Stock and Equipment. Stock changes only by adding movements; the school works out the balance. The
// device shows the new balance at once and puts it back if the school refuses.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show Local;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'records_data.dart';
import 'records_kit.dart';

/// A run of widgets that re-reads when `tables` change.
Widget watched(Set<String> tables, List<Widget> Function(BuildContext context, SchoolCtx s) build) => SchoolWatch<int>(
  tables: tables,
  query: (db, s) => 0,
  builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: build(context, School.of(context))),
);

/// Whole currency units typed by a person, as cents.
int? cents(String? v) => v == null || v.isEmpty ? null : (int.tryParse(v) ?? 0) * 100;

DateTime? parseDate(String? v) => v == null || v.isEmpty ? null : DateTime.tryParse(v);

int? expiringOf(SchoolCtx s, Object? item) => s.db.value('SELECT min(expiry) FROM batches WHERE item = ? AND qty > 0 AND expiry IS NOT NULL', [item]) as int?;

/// Adds a store. With a [kind] the store is of that kind (the Kitchen page makes kitchen stores); without, the person says.
Future<void> addStore(BuildContext context, {int? kind, String? hint}) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: kind == null ? 'New store' : 'New ${storeKinds[kind].toLowerCase()} store',
    fields: [
      Ask('name', 'Name', hint: hint ?? 'For example: Main kitchen'),
      if (kind == null) Ask('kind', 'Kind', options: [for (var i = 0; i < storeKinds.length; i++) ('$i', storeKinds[i])]),
    ],
    action: 'Add',
  );
  if (r == null) return;
  await makeStore(s, r['name']!, kind ?? int.parse(r['kind']!));
  done('Store added.', offline: !s.sync.online);
}

/// Makes a store at once on this device and sends it; returns its id.
Future<List<int>> makeStore(SchoolCtx s, String name, int kind) async {
  final id = newId();
  s.sync.act('stores', 'add', StoresAdd(id: id, name: name, kind: Int64(kind)), what: 'Added the store $name', local: (l) => l.put('stores', {'id': id, 'name': name, 'kind': kind, 'created': _now()}));
  return id;
}

int _now() => DateTime.now().millisecondsSinceEpoch;

/// Adds an item to a store. [kinds] narrows the stores to choose from (the Kitchen page offers kitchen stores only); [store] is the store
/// already chosen (a lab's own store).
Future<void> addItem(BuildContext context, {List<int>? kinds, Object? store}) async {
  final s = School.of(context);
  final stores = [for (final x in s.db.select('SELECT id, name, kind FROM stores ORDER BY name')) if (kinds == null || kinds.contains(x['kind'])) x];
  if (stores.isEmpty && store == null) {
    if (kinds != null && kinds.length == 1 && s.access.anywhere('stores', 'add')) return addStore(context, kind: kinds.first);
    return toast('Add a store first.');
  }
  final chosen = store != null
      ? (store is String ? store : hexOf(store))
      : stores.length == 1
      ? hexOf(stores.first['id'])
      : await pickFrom(context, title: 'Which store', items: [for (final x in stores) (hexOf(x['id']), x['name'] as String, storeKinds[(x['kind'] as int).clamp(0, 5)])]);
  if (chosen == null || !context.mounted) return;
  final r = await askSheet(
    context,
    title: 'New item',
    fields: const [
      Ask('name', 'Name', hint: 'For example: Rice'),
      Ask('unit', 'Unit', hint: 'kg, litres, boxes, ml'),
      Ask('low', 'Low when under', number: true, initial: '0'),
      Ask('hazard', 'Hazard note', optional: true, hint: 'For chemicals: what to wear, what to avoid'),
    ],
    action: 'Add',
  );
  if (r == null) return;
  final id = newId(), now = _now();
  s.sync.act(
    'stock',
    'add',
    StockAdd(id: id, store: bytesOf(chosen), name: r['name'], unit: r['unit'], low: Int64(int.parse(r['low']!)), hazard: r['hazard']!.isEmpty ? null : r['hazard']),
    what: 'Added ${r['name']} to the stock',
    local: (l) => l.put('stock', {
      'id': id, 'store': bytesOf(chosen), 'name': r['name'], 'unit': r['unit'], 'low': int.parse(r['low']!), 'balance': 0,
      'hazard': r['hazard']!.isEmpty ? null : r['hazard'], 'archived': 0, 'created': now, 'updated': now,
    }),
  );
  done('Item added.', offline: !s.sync.online);
}

/// The items of stores of these kinds (or of one store), each store its own group with its Count button; the same list in Stores,
/// Kitchen, Laboratories, Library and Boarding, each with only its own kinds.
List<Widget> stockGroups(BuildContext context, SchoolCtx s, List<int> kinds, {Object? store, String empty = 'No items yet.'}) {
  final stores = store == null ? storesOf(s.db, kinds) : s.db.select('SELECT * FROM stores WHERE id = ?', [store]);
  return [
    for (final st in stores)
      Group(
        title: '${st['name']} · ${storeKinds[(st['kind'] as int).clamp(0, 5)]}',
        empty: empty,
        trailing: s.access.can('counts', 'count', const [], st['kind'] as int?) && s.db.count('SELECT count(*) FROM stock WHERE store = ? AND archived = 0', [st['id']]) > 0
            ? TextButton(onPressed: () => countStore(context, st), child: const Text('Count'))
            : null,
        children: [
          for (final i in s.db.select('SELECT * FROM stock WHERE store = ? AND archived = 0 ORDER BY name', [st['id']]))
            Item(
              icon: RIcons.stock,
              title: i['name'] as String,
              meta: [if ((i['hazard'] as String?) != null) 'Hazard', if (expiringOf(s, i['id']) != null) 'Expires ${dayLabel(expiringOf(s, i['id'])!)}'].join(' · '),
              right: qtyText(i['balance'] as int, i['unit'] as String),
              rightTint: (i['low'] as int) > 0 && (i['balance'] as int) <= (i['low'] as int) ? Tint.red : Tint.muted,
              tag: (i['low'] as int) > 0 && (i['balance'] as int) <= (i['low'] as int) ? 'Low' : null,
              tagTint: Tint.red,
              onTap: () => go(context, ItemPage(item: hexOf(i['id']))),
            ),
        ],
      ),
  ];
}

/// How much went out, and what it cost, by day, week, month, term or year, for stores of these kinds.
class UseAndCost extends StatefulWidget {
  const UseAndCost(this.s, {super.key, required this.kinds, this.title = 'Use and cost', this.initial = 'month'});
  final SchoolCtx s;
  final List<int> kinds;
  final String title;
  final String initial;
  @override
  State<UseAndCost> createState() => _UseAndCostState();
}

class _UseAndCostState extends State<UseAndCost> {
  late String by = widget.initial;
  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final moves = s.db.select('SELECT m.* FROM movements m JOIN stock i ON i.id = m.item JOIN stores st ON st.id = i.store WHERE st.kind IN (${widget.kinds.join(', ')})');
    final rows = totals(moves, by, s.db.select('SELECT * FROM terms'));
    return Group(
      title: widget.title,
      empty: 'Nothing used yet.',
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Segments<String>(items: const [('day', 'Day'), ('week', 'Week'), ('month', 'Month'), ('term', 'Term'), ('year', 'Year')], value: by, onChanged: (v) => setState(() => by = v)),
        ),
        for (final t in rows.reversed.take(12)) Item(icon: RIcons.chart, title: t.key, meta: '${t.qty} used', right: s.cash(t.cost)),
      ],
    );
  }
}

Future<void> countStore(BuildContext context, Map<String, Object?> store) async {
  final s = School.of(context);
  final items = s.db.select('SELECT * FROM stock WHERE store = ? AND archived = 0 ORDER BY name', [store['id']]);
  if (items.isEmpty) return;
  final r = await askSheet(
    context,
    title: 'Count ${store['name']}',
    note: 'Type what you counted. Leave an item empty to skip it. Differences are kept.',
    fields: [for (final i in items) Ask(hexOf(i['id']), '${i['name']} (${i['balance']} ${i['unit']} on record)', number: true, optional: true)],
    action: 'Save',
  );
  if (r == null) return;
  final lines = [
    for (final i in items)
      if (r[hexOf(i['id'])]!.isNotEmpty) (i, int.parse(r[hexOf(i['id'])]!), newId()),
  ];
  if (lines.isEmpty) return;
  final now = _now();
  s.sync.act(
    'counts',
    'count',
    CountsCount(store: store['id'] as List<int>, lines: [for (final x in lines) CountsCount_LinesItem(id: x.$3, item: x.$1['id'] as List<int>, counted: Int64(x.$2))]),
    what: 'Counted ${store['name']}',
    local: (l) {
      for (final x in lines) {
        final diff = x.$2 - (x.$1['balance'] as int);
        l.put('counts', {'id': x.$3, 'store': store['id'], 'item': x.$1['id'], 'expected': x.$1['balance'], 'counted': x.$2, 'diff': diff, 'user': s.meBytes, 'time': now});
        l.put('stock', {'id': x.$1['id'], 'balance': x.$2, 'updated': now});
      }
    },
  );
  done('Count saved.', offline: !s.sync.online);
}

class ItemPage extends StatelessWidget {
  const ItemPage({super.key, required this.item});
  final String item;

  @override
  Widget build(BuildContext context) => SchoolWatch<Map<String, Object?>?>(
    tables: const {'stock', 'batches', 'movements'},
    query: (db, s) => db.first('SELECT i.*, st.name AS store_name, st.kind AS store_kind FROM stock i JOIN stores st ON st.id = i.store WHERE i.id = ?', [bytesOf(item)]),
    builder: (context, i) {
      final s = School.of(context);
      if (i == null) return const DrillPage(title: 'Item', children: [Note('This item is not on this device.', tint: Tint.muted)]);
      final batches = s.db.select('SELECT * FROM batches WHERE item = ? AND qty > 0 ORDER BY expiry IS NULL, expiry', [i['id']]);
      final moves = s.db.select('SELECT m.*, u.name AS who FROM movements m LEFT JOIN users u ON u.id = m.user WHERE m.item = ? ORDER BY m.time DESC LIMIT 60', [i['id']]);
      final unit = i['unit'] as String;
      final can = s.access;
      return DrillPage(
        title: i['name'] as String,
        subtitle: '${i['store_name']} · ${qtyText(i['balance'] as int, unit)}',
        make: Make('restocks', context: {'store': hexOf(i['store'])}),
        children: [
          if ((i['hazard'] as String?) != null) Note('Hazard: ${i['hazard']}', tint: Tint.red),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (can.can('movements', 'receive', const [], i['store_kind'] as int?)) FilledButton(onPressed: () => receiveStock(context, i), child: const Text('Receive')),
              if (can.can('movements', 'out', const [], i['store_kind'] as int?)) OutlinedButton(onPressed: () => takeOut(context, i, batches), child: const Text('Take')),
              if (can.can('movements', 'back', const [], i['store_kind'] as int?)) OutlinedButton(onPressed: () => giveBack(context, i), child: const Text('Return')),
              if (can.can('movements', 'fix', const [], i['store_kind'] as int?)) OutlinedButton(onPressed: () => fixStock(context, i), child: const Text('Fix')),
            ],
          ),
          Group(
            title: 'Batches',
            empty: 'No batches. Stock with a code or an expiry date makes one.',
            children: [
              for (final b in batches)
                Item(
                  icon: RIcons.stock,
                  title: (b['code'] as String?) ?? 'Batch',
                  meta: b['expiry'] == null ? 'No expiry' : 'Expires ${dayLabel(b['expiry'] as int)}',
                  tag: b['expiry'] != null && (b['expiry'] as int) < _now() ? 'Expired' : null,
                  tagTint: Tint.red,
                  right: qtyText(b['qty'] as int, unit),
                ),
            ],
          ),
          Group(
            title: 'Movements',
            empty: 'Nothing has moved yet.',
            children: [
              for (final m in moves)
                Item(
                  icon: (m['delta'] as int) > 0 ? Icons.add : RIcons.minus,
                  tint: (m['delta'] as int) > 0 ? Tint.teal : Tint.amber,
                  title: '${moveWords[(m['kind'] as int).clamp(0, 8)]} ${(m['delta'] as int).abs()} $unit',
                  meta: [if ((m['reason'] as String?) != null) m['reason'], (m['who'] as String?) ?? 'Someone', when(m['time'] as int?)].join(' · '),
                  right: m['cost'] == null ? null : s.cash(m['cost'] as int?),
                ),
            ],
          ),
        ],
      );
    },
  );
}

void _local(Local l, SchoolCtx s, Map<String, Object?> item, Object id, int kind, int delta, {String? reason, int? cost, Object? batch, int? refkind, Object? ref}) {
  final now = _now();
  l.put('movements', {'id': id, 'item': item['id'], 'batch': batch, 'kind': kind, 'delta': delta, 'cost': cost, 'reason': reason, 'user': s.meBytes, 'time': now, 'refkind': refkind, 'ref': ref});
  l.put('stock', {'id': item['id'], 'balance': (item['balance'] as int) + delta, 'updated': now});
}

Future<void> receiveStock(BuildContext context, Map<String, Object?> item, {Object? ref, int? refkind}) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Receive ${item['name']}',
    fields: [
      Ask('qty', 'How many (${item['unit']})', number: true),
      const Ask('cost', 'Total cost', number: true, optional: true, hint: 'Whole amount, for all of it'),
      const Ask('code', 'Batch code', optional: true),
      const Ask('expiry', 'Expires', optional: true, hint: 'YYYY-MM-DD'),
      const Ask('reason', 'Note', optional: true),
    ],
    action: 'Receive',
  );
  if (r == null) return;
  final date = parseDate(r['expiry']);
  if (r['expiry']!.isNotEmpty && date == null) return toast('Write the date as YYYY-MM-DD.');
  final id = newId(), qty = int.parse(r['qty']!), cost = cents(r['cost']);
  s.sync.act(
    'movements',
    'receive',
    MovementsReceive(
      id: id, item: item['id'] as List<int>, qty: Int64(qty), cost: cost == null ? null : Int64(cost), code: r['code']!.isEmpty ? null : r['code'],
      expiry: date == null ? null : Int64(date.toUtc().millisecondsSinceEpoch), reason: r['reason']!.isEmpty ? null : r['reason'],
      refkind: refkind == null ? null : Int64(refkind), ref: ref == null ? null : bytesOf(ref as String),
    ),
    what: 'Received $qty ${item['unit']} of ${item['name']}',
    local: (l) => _local(l, s, item, id, 0, qty, cost: cost, reason: r['reason']!.isEmpty ? null : r['reason']),
  );
  done('Received.', offline: !s.sync.online);
}

Future<void> takeOut(BuildContext context, Map<String, Object?> item, List<Map<String, Object?>> batches, {Object? ref, int? refkind, List<int> kinds = const [1, 2, 5, 6, 7]}) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Take ${item['name']}',
    fields: [
      Ask('kind', 'Why', options: [for (final k in kinds) ('$k', moveWords[k])], initial: '${kinds.first}'),
      Ask('qty', 'How many (${item['unit']})', number: true),
      if (batches.length > 1) Ask('batch', 'From', options: [('', 'Soonest to expire'), for (final b in batches) (hexOf(b['id']), '${(b['code'] as String?) ?? 'Batch'} · ${b['qty']}')], initial: ''),
      const Ask('reason', 'Note', optional: true, hint: 'Needed for damaged, lost and expired'),
    ],
    action: 'Take',
  );
  if (r == null) return;
  final id = newId(), qty = int.parse(r['qty']!), kind = int.parse(r['kind']!);
  if (qty > (item['balance'] as int)) return toast('Only ${item['balance']} ${item['unit']} in stock.');
  final batch = (r['batch'] ?? '').isEmpty ? null : bytesOf(r['batch']!);
  s.sync.act(
    'movements',
    'out',
    MovementsOut(
      id: id, item: item['id'] as List<int>, kind: Int64(kind), qty: Int64(qty), batch: batch, reason: r['reason']!.isEmpty ? null : r['reason'],
      refkind: refkind == null ? null : Int64(refkind), ref: ref == null ? null : bytesOf(ref as String),
    ),
    what: '${moveWords[kind]} $qty ${item['unit']} of ${item['name']}',
    local: (l) => _local(l, s, item, id, kind, -qty, reason: r['reason']!.isEmpty ? null : r['reason'], refkind: refkind, ref: ref == null ? null : bytesOf(ref as String)),
  );
  done('Done.', offline: !s.sync.online);
}

Future<void> giveBack(BuildContext context, Map<String, Object?> item, {Object? ref, int? refkind}) async {
  final s = School.of(context);
  final r = await askSheet(context, title: 'Return ${item['name']}', fields: [Ask('qty', 'How many (${item['unit']})', number: true)], action: 'Return');
  if (r == null) return;
  final id = newId(), qty = int.parse(r['qty']!);
  s.sync.act(
    'movements',
    'back',
    MovementsBack(id: id, item: item['id'] as List<int>, qty: Int64(qty), refkind: refkind == null ? null : Int64(refkind), ref: ref == null ? null : bytesOf(ref as String)),
    what: 'Returned $qty ${item['unit']} of ${item['name']}',
    local: (l) => _local(l, s, item, id, 3, qty, refkind: refkind, ref: ref == null ? null : bytesOf(ref as String)),
  );
  done('Returned.', offline: !s.sync.online);
}

Future<void> fixStock(BuildContext context, Map<String, Object?> item) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Fix ${item['name']}',
    note: 'A correction is a new line in the record. The old lines stay.',
    fields: const [Ask('delta', 'Change (use - to take away)', hint: '-3 or 5'), Ask('reason', 'Why', lines: 2)],
    action: 'Fix',
  );
  if (r == null) return;
  final delta = int.tryParse(r['delta']!);
  if (delta == null || delta == 0) return toast('Write a whole number that is not zero.');
  final id = newId();
  s.sync.act(
    'movements',
    'fix',
    MovementsFix(id: id, item: item['id'] as List<int>, delta: Int64(delta), reason: r['reason']),
    what: 'Corrected ${item['name']} by $delta',
    local: (l) => _local(l, s, item, id, 8, delta, reason: r['reason']),
  );
  done('Saved.', offline: !s.sync.online);
}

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

List<Widget> stockChildren(BuildContext context, SchoolCtx s) {
  final stores = s.db.select('SELECT * FROM stores ORDER BY name');
  if (stores.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.stock,
        title: 'No stores yet',
        body: 'A store is a place that holds stock: the kitchen, the lab, the library, the general store.',
        addIcon: Icons.add,
        addLabel: 'Add a store',
        onAdd: s.access.anywhere('stores', 'add') ? () => addStore(context) : null,
        make: const Make('stock'),
      ),
    ];
  }
  final low = lowCount(s.db);
  return [
    if (low > 0) Note('$low ${low == 1 ? 'item is' : 'items are'} running low.', tint: Tint.amber),
    for (final st in stores)
      Group(
        title: '${st['name']} · ${storeKinds[(st['kind'] as int).clamp(0, 5)]}',
        empty: 'No items yet.',
        trailing: s.access.can('counts', 'count', const [], st['kind'] as int?) ? TextButton(onPressed: () => countStore(context, st), child: const Text('Count')) : null,
        children: [
          for (final i in s.db.select('SELECT * FROM stock WHERE store = ? AND archived = 0 ORDER BY name', [st['id']]))
            Item(
              icon: RIcons.stock,
              title: i['name'] as String,
              meta: [if ((i['hazard'] as String?) != null) 'Hazard', if (_expiring(s, i['id']) != null) 'Expires ${dayLabel(_expiring(s, i['id'])!)}'].join(' · '),
              right: qtyText(i['balance'] as int, i['unit'] as String),
              rightTint: (i['low'] as int) > 0 && (i['balance'] as int) <= (i['low'] as int) ? Tint.red : Tint.muted,
              tag: (i['low'] as int) > 0 && (i['balance'] as int) <= (i['low'] as int) ? 'Low' : null,
              tagTint: Tint.red,
              onTap: () => go(context, ItemPage(item: hexOf(i['id']))),
            ),
        ],
      ),
    if (s.access.anywhere('stores', 'add')) Group(title: 'Stores', children: [Item(icon: Icons.add, title: 'Add a store', onTap: () => addStore(context))]),
    _Totals(s),
  ];
}

int? _expiring(SchoolCtx s, Object? item) => s.db.value('SELECT min(expiry) FROM batches WHERE item = ? AND qty > 0 AND expiry IS NOT NULL', [item]) as int?;

class _Totals extends StatefulWidget {
  const _Totals(this.s);
  final SchoolCtx s;
  @override
  State<_Totals> createState() => _TotalsState();
}

class _TotalsState extends State<_Totals> {
  String by = 'month';
  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final moves = s.db.select('SELECT m.* FROM movements m');
    final rows = totals(moves, by, s.db.select('SELECT * FROM terms'));
    return Group(
      title: 'Use and cost',
      empty: 'Nothing used yet.',
      trailing: null,
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Segments<String>(
            items: const [('day', 'Day'), ('week', 'Week'), ('month', 'Month'), ('term', 'Term'), ('year', 'Year')],
            value: by,
            onChanged: (v) => setState(() => by = v),
          ),
        ),
        for (final t in rows.reversed.take(12)) Item(icon: RIcons.chart, title: t.key, meta: '${t.qty} used', right: s.cash(t.cost)),
      ],
    );
  }
}

Future<void> addStore(BuildContext context) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'New store',
    fields: [
      const Ask('name', 'Name', hint: 'For example: Main kitchen'),
      Ask('kind', 'Kind', options: [for (var i = 0; i < storeKinds.length; i++) ('$i', storeKinds[i])]),
    ],
    action: 'Add',
  );
  if (r == null) return;
  final id = newId(), kind = int.parse(r['kind']!);
  s.sync.act('stores', 'add', StoresAdd(id: id, name: r['name'], kind: Int64(kind)), what: 'Added the store ${r['name']}', local: (l) => l.put('stores', {'id': id, 'name': r['name'], 'kind': kind, 'created': _now()}));
  done('Store added.', offline: !s.sync.online);
}

int _now() => DateTime.now().millisecondsSinceEpoch;

Future<void> addItem(BuildContext context) async {
  final s = School.of(context);
  final stores = s.db.select('SELECT id, name, kind FROM stores ORDER BY name');
  if (stores.isEmpty) return addStore(context);
  final store = stores.length == 1 ? hexOf(stores.first['id']) : await pickFrom(context, title: 'Which store', items: [for (final x in stores) (hexOf(x['id']), x['name'] as String, storeKinds[(x['kind'] as int).clamp(0, 5)])]);
  if (store == null || !context.mounted) return;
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
    StockAdd(id: id, store: bytesOf(store), name: r['name'], unit: r['unit'], low: Int64(int.parse(r['low']!)), hazard: r['hazard']!.isEmpty ? null : r['hazard']),
    what: 'Added ${r['name']} to the stock',
    local: (l) => l.put('stock', {
      'id': id, 'store': bytesOf(store), 'name': r['name'], 'unit': r['unit'], 'low': int.parse(r['low']!), 'balance': 0,
      'hazard': r['hazard']!.isEmpty ? null : r['hazard'], 'archived': 0, 'created': now, 'updated': now,
    }),
  );
  done('Item added.', offline: !s.sync.online);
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

// ---- equipment ----

List<Widget> equipmentChildren(BuildContext context, SchoolCtx s) {
  final rows = s.db.select('SELECT * FROM assets ORDER BY name');
  if (rows.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.tool,
        title: 'No equipment yet',
        body: 'Keep each single thing here: its tag, where it is, what shape it is in and when it was serviced.',
        addIcon: Icons.add,
        addLabel: 'Add equipment',
        onAdd: s.access.anywhere('assets', 'add') ? () => addAsset(context) : null,
        make: const Make('assets'),
      ),
    ];
  }
  return [
    for (var st = 0; st < assetStates.length; st++)
      if (rows.any((a) => a['status'] == st))
        Group(
          title: assetStates[st],
          children: [
            for (final a in rows.where((a) => a['status'] == st))
              Item(
                icon: RIcons.tool,
                tint: st == 0 ? Tint.ink : st == 1 ? Tint.amber : Tint.red,
                title: '${a['name']} · ${a['tag']}',
                meta: [a['category'], if (a['place'] != null) a['place'], conditions[(a['condition'] as int).clamp(0, 3)]].join(' · '),
                onTap: () => go(context, AssetPage(asset: hexOf(a['id']))),
              ),
          ],
        ),
  ];
}

Future<void> addAsset(BuildContext context) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'New equipment',
    fields: [
      const Ask('name', 'Name'),
      const Ask('tag', 'Tag', hint: 'The number on the label'),
      const Ask('category', 'Kind', hint: 'Furniture, lab, sports, computers'),
      const Ask('place', 'Where', optional: true),
      Ask('condition', 'Condition', options: [for (var i = 0; i < conditions.length; i++) ('$i', conditions[i])], initial: '1'),
      const Ask('cost', 'Cost', number: true, optional: true),
    ],
    action: 'Add',
  );
  if (r == null) return;
  final id = newId(), now = _now(), cost = cents(r['cost']);
  s.sync.act(
    'assets',
    'add',
    AssetsAdd(id: id, name: r['name'], tag: r['tag'], category: r['category'], place: r['place']!.isEmpty ? null : r['place'], condition: Int64(int.parse(r['condition']!)), cost: cost == null ? null : Int64(cost)),
    what: 'Added ${r['name']} to the equipment',
    local: (l) => l.put('assets', {
      'id': id, 'name': r['name'], 'tag': r['tag'], 'category': r['category'], 'place': r['place']!.isEmpty ? null : r['place'], 'condition': int.parse(r['condition']!), 'status': 0, 'cost': cost, 'created': now, 'updated': now,
    }),
  );
  done('Added.', offline: !s.sync.online);
}

class AssetPage extends StatelessWidget {
  const AssetPage({super.key, required this.asset});
  final String asset;
  @override
  Widget build(BuildContext context) => SchoolWatch<Map<String, Object?>?>(
    tables: const {'assets', 'services'},
    query: (db, s) => db.first('SELECT * FROM assets WHERE id = ?', [bytesOf(asset)]),
    builder: (context, a) {
      final s = School.of(context);
      if (a == null) return const DrillPage(title: 'Equipment', children: [Note('Not on this device.', tint: Tint.muted)]);
      final history = s.db.select('SELECT v.*, u.name AS who FROM services v LEFT JOIN users u ON u.id = v.user WHERE v.asset = ? ORDER BY v.time DESC', [a['id']]);
      final off = a['status'] == 4;
      return DrillPage(
        title: a['name'] as String,
        subtitle: '${a['tag']} · ${assetStates[(a['status'] as int).clamp(0, 4)]}',
        children: [
          if (off) const Note('This equipment is written off. Nothing more can be changed.', tint: Tint.muted),
          if (!off)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (s.access.anywhere('services', 'log')) FilledButton(onPressed: () => logService(context, a), child: const Text('Service')),
                if (s.access.anywhere('assets', 'status')) OutlinedButton(onPressed: () => setAssetStatus(context, a), child: const Text('Status')),
              ],
            ),
          Group(
            title: 'Details',
            children: [
              Item(icon: RIcons.pin, title: (a['place'] as String?) ?? 'No place set', meta: 'Where it is'),
              Item(icon: RIcons.tool, title: conditions[(a['condition'] as int).clamp(0, 3)], meta: 'Condition'),
              if (a['cost'] != null) Item(icon: Icons.account_balance_wallet_outlined, title: s.cash(a['cost'] as int?), meta: 'Cost'),
              if (a['purchase'] != null) const Item(icon: Icons.description_outlined, title: 'Bought through a purchase', meta: 'Linked'),
            ],
          ),
          Group(
            title: 'Servicing and repairs',
            empty: 'Nothing recorded yet.',
            children: [
              for (final v in history)
                Item(
                  icon: RIcons.tool,
                  title: '${v['kind'] == 1 ? 'Repair' : 'Service'} · ${v['note']}',
                  meta: '${(v['who'] as String?) ?? 'Someone'} · ${when(v['time'] as int?)}',
                  right: v['cost'] == null ? null : s.cash(v['cost'] as int?),
                ),
            ],
          ),
        ],
      );
    },
  );
}

Future<void> logService(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Service',
    fields: const [
      Ask('kind', 'Kind', options: [('0', 'Servicing'), ('1', 'Repair')]),
      Ask('note', 'What was done', lines: 2),
      Ask('cost', 'Cost', number: true, optional: true),
      Ask('done', 'Finished', options: [('1', 'Yes'), ('0', 'No, still in repair')]),
    ],
    action: 'Save',
  );
  if (r == null) return;
  final id = newId(), kind = int.parse(r['kind']!), fin = r['done'] == '1', cost = cents(r['cost']), now = _now();
  s.sync.act(
    'services',
    'log',
    ServicesLog(id: id, asset: a['id'] as List<int>, kind: Int64(kind), note: r['note'], cost: cost == null ? null : Int64(cost), done: fin),
    what: 'Logged a ${kind == 1 ? 'repair' : 'service'} of ${a['name']}',
    local: (l) {
      l.put('services', {'id': id, 'asset': a['id'], 'kind': kind, 'note': r['note'], 'cost': cost, 'time': now, 'user': s.meBytes});
      if (kind == 1 && a['status'] != 3) l.put('assets', {'id': a['id'], 'status': fin ? 0 : 1, 'updated': now});
    },
  );
  done('Saved.', offline: !s.sync.online);
}

Future<void> setAssetStatus(BuildContext context, Map<String, Object?> a) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Status',
    note: 'Damaged, lost and written off need a note. Written off cannot be undone.',
    fields: [Ask('status', 'Now', options: [for (var i = 0; i < assetStates.length; i++) ('$i', assetStates[i])], initial: '${a['status']}'), const Ask('note', 'Note', optional: true, lines: 2)],
    action: 'Save',
  );
  if (r == null) return;
  final st = int.parse(r['status']!);
  if (st >= 2 && r['note']!.isEmpty) return toast('Write a note first.');
  s.sync.act(
    'assets',
    'status',
    AssetsStatus(id: a['id'] as List<int>, status: Int64(st), note: r['note']!.isEmpty ? null : r['note']),
    what: '${a['name']} is now ${assetStates[st].toLowerCase()}',
    local: (l) => l.put('assets', {'id': a['id'], 'status': st, 'updated': _now()}),
  );
  done('Saved.', offline: !s.sync.online);
}

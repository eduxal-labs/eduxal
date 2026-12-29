// Equipment: each single thing, with its tag, where it is, its condition and its servicing and repairs.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'records_data.dart';
import 'records_kit.dart';
import 'home_board.dart' show Mini;
import 'records.dart';
import 'records_stock.dart' show cents;

int _now() => DateTime.now().millisecondsSinceEpoch;


class EquipmentPage extends StatelessWidget {
  const EquipmentPage({super.key});
  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Equipment',
    tabs: (c, s) => [
      RTab('items', 'Items', add: s.access.anywhere('assets', 'add') && s.db.count('SELECT count(*) FROM assets') > 0 ? 'Add equipment' : null, onAdd: s.access.anywhere('assets', 'add') ? (c) => addAsset(c) : null, make: const Make('assets')),
      const RTab('repairs', 'Repairs'),
    ],
    numbers: (c, s, open) {
      final n = s.db.count('SELECT count(*) FROM assets WHERE status < 4'), care = s.db.count('SELECT count(*) FROM assets WHERE status IN (1, 2)');
      final cost = (s.db.value('SELECT sum(cost) FROM assets WHERE status < 4 AND cost IS NOT NULL') as int?) ?? 0;
      return [
        Mini(RIcons.tool, Tint.ink, '$n', n == 1 ? 'Item' : 'Items', () => open('items')),
        Mini(RIcons.tool, care > 0 ? Tint.amber : Tint.muted, care == 0 ? 'None' : '$care', 'In repair or damaged', () => open('items')),
        Mini(Icons.account_balance_wallet_outlined, Tint.ink, cost == 0 ? 'None yet' : s.cash(cost), 'Cost of it all', null),
      ];
    },
    body: (c, s, tab) => tab == 'repairs' ? repairsList(c, s) : equipmentList(c, s),
  );
}

/// Every servicing and repair, newest first.
List<Widget> repairsList(BuildContext context, SchoolCtx s) {
  final rows = s.db.select('SELECT v.*, a.name AS aname, a.tag, u.name AS who FROM services v JOIN assets a ON a.id = v.asset LEFT JOIN users u ON u.id = v.user ORDER BY v.time DESC LIMIT 100');
  return [
    Group(
      title: 'Servicing and repairs',
      empty: 'Nothing recorded yet.',
      children: [
        for (final v in rows)
          Item(
            icon: RIcons.tool,
            title: '${v['aname']} · ${v['kind'] == 1 ? 'Repair' : 'Service'}',
            meta: '${v['note']} · ${(v['who'] as String?) ?? 'Someone'} · ${when(v['time'] as int?)}',
            right: v['cost'] == null ? null : s.cash(v['cost'] as int?),
            onTap: () => go(context, AssetPage(asset: hexOf(v['asset']))),
          ),
      ],
    ),
  ];
}

/// The equipment in groups by state, from a filtered list of assets when [rows] is given (a lab's own equipment).
List<Widget> equipmentList(BuildContext context, SchoolCtx s, {List<Map<String, Object?>>? rows, VoidCallback? onAdd}) {
  final list = rows ?? s.db.select('SELECT * FROM assets ORDER BY name');
  if (list.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.tool,
        title: 'No equipment yet',
        body: 'Keep each single thing here: its tag, where it is, what shape it is in and when it was serviced.',
        addIcon: Icons.add,
        addLabel: 'Add equipment',
        make: const Make('assets'),
        onAdd: onAdd ?? (s.access.anywhere('assets', 'add') ? () => addAsset(context) : null),
      ),
    ];
  }
  return [
    for (var st = 0; st < assetStates.length; st++)
      if (list.any((a) => a['status'] == st))
        Group(
          title: assetStates[st],
          children: [
            for (final a in list.where((a) => a['status'] == st))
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

Future<void> addAsset(BuildContext context, {String? place}) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'New equipment',
    fields: [
      const Ask('name', 'Name'),
      const Ask('tag', 'Tag', hint: 'The number on the label'),
      const Ask('category', 'Kind', hint: 'Furniture, lab, sports, computers'),
      Ask('place', 'Where', optional: true, initial: place ?? ''),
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

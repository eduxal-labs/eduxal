// Equipment: each single thing, with its tag, where it is, its condition and its servicing and repairs.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/paging.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../ui/select_field.dart';
import 'office_b_common.dart';
import 'records_data.dart';
import 'records_kit.dart';
import 'records_words.dart';
import 'home_board.dart' show Mini;
import 'records.dart';
import 'records_stock.dart' show cents;

int _now() => DateTime.now().millisecondsSinceEpoch;


class EquipmentPage extends StatelessWidget {
  const EquipmentPage({super.key});
  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Equipment',
    area: 'equipment',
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
        Mini(Icons.account_balance_wallet_outlined, Tint.ink, s.cash(cost), 'Cost of it all', null),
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
  final a = s.access;
  return [
    ManagedList<Map<String, Object?>>(
      id: 'equipment-${rows == null ? 'all' : 'lab'}',
      what: 'equipment',
      specs: [
        FilterSpec('state', 'State', [for (var i = 0; i < assetStates.length; i++) ('$i', assetStates[i])]),
        FilterSpec('category', 'Kind', [for (final w in used(s.db, 'assets', 'category')) (w, w)]),
        if (rows == null) FilterSpec('place', 'Where', [for (final w in used(s.db, 'assets', 'place')) (w, w)]),
        FilterSpec('condition', 'Condition', [for (var i = 0; i < conditions.length; i++) ('$i', conditions[i])]),
      ],
      rowsFor: (f) => [
        for (final x in list)
          if ((f['state'] == null || '${x['status']}' == f['state']) &&
              (f['category'] == null || x['category'] == f['category']) &&
              (f['place'] == null || x['place'] == f['place']) &&
              (f['condition'] == null || '${x['condition']}' == f['condition']))
            x,
      ],
      keyOf: (x) => hexOf(x['id']),
      actions: [
        if (a.anywhere('assets', 'edit')) ...[
          BulkAction<Map<String, Object?>>(
            icon: RIcons.pin,
            label: 'Set the place',
            done: 'moved',
            reason: (x) => x['status'] == 4 ? 'written off' : null,
            batch: (rows) async {
              final r = await askSheet(context, title: 'Where are these', fields: [Ask('place', 'Where', words: equipmentPlaces, used: usedPlaces(s.db))], action: 'Set');
              if (r == null) return 'cancelled';
              for (final x in rows) {
                s.sync.act('assets', 'edit', AssetsEdit(id: x['id'] as List<int>, place: r['place']), what: 'Moved ${x['name']} to ${r['place']}', local: (l) => l.put('assets', {'id': x['id'], 'place': r['place'], 'updated': _now()}));
              }
              return null;
            },
          ),
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.gauge,
            label: 'Set the condition',
            done: 'changed',
            reason: (x) => x['status'] == 4 ? 'written off' : null,
            batch: (rows) async {
              final r = await askSheet(context, title: 'Condition', fields: [Ask('condition', 'Condition', options: [for (var i = 0; i < conditions.length; i++) ('$i', conditions[i])], initial: '1')], action: 'Set');
              if (r == null) return 'cancelled';
              for (final x in rows) {
                s.sync.act('assets', 'edit', AssetsEdit(id: x['id'] as List<int>, condition: Int64(int.parse(r['condition']!))), what: 'Set the condition of ${x['name']}', local: (l) => l.put('assets', {'id': x['id'], 'condition': int.parse(r['condition']!), 'updated': _now()}));
              }
              return null;
            },
          ),
        ],
        if (a.anywhere('assets', 'status'))
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.flag,
            label: 'Status',
            done: 'changed',
            reason: (x) => x['status'] == 4 ? 'written off: nothing more can be changed' : null,
            batch: (rows) async {
              final r = await askSheet(
                context,
                title: 'Status',
                note: 'Damaged, lost and written off need a reason. Written off cannot be undone.',
                fields: [Ask('status', 'Now', options: [for (var i = 0; i < assetStates.length; i++) ('$i', assetStates[i])], initial: '0'), Ask('note', 'Why', optional: true, words: statusReasons, used: used(s.db, 'assets', 'note'))],
                action: 'Save',
              );
              if (r == null) return 'cancelled';
              final st = int.parse(r['status']!);
              if (st >= 2 && r['note']!.isEmpty) return 'a reason is needed for ${assetStates[st].toLowerCase()}';
              if (st == 4 && context.mounted) {
                final ok = await confirm(context, title: 'Write off ${plural(rows.length, 'item')}?', body: 'Written off cannot be undone.', yes: 'Write off', danger: true);
                if (!ok) return 'cancelled';
              }
              var same = 0;
              for (final x in rows) {
                if (x['status'] == st) {
                  same++;
                  continue;
                }
                s.sync.act('assets', 'status', AssetsStatus(id: x['id'] as List<int>, status: Int64(st), note: r['note']!.isEmpty ? null : r['note']), what: '${x['name']} is now ${assetStates[st].toLowerCase()}', local: (l) => l.put('assets', {'id': x['id'], 'status': st, 'updated': _now()}));
              }
              return same == 0 ? null : {'already ${assetStates[st].toLowerCase()}': same};
            },
          ),
      ],
      builder: (context, all, sel) => Paged<Map<String, Object?>>(
        rows: all,
        build: (shown) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var st = 0; st < assetStates.length; st++)
            if (shown.any((a) => a['status'] == st))
              Group(
                title: assetStates[st],
                children: [
                  for (final x in shown.where((a) => a['status'] == st))
                    SelectableItem(
                      id: hexOf(x['id']),
                      item: Item(
                        icon: RIcons.tool,
                        tint: st == 0 ? Tint.ink : st == 1 ? Tint.amber : Tint.red,
                        title: '${x['name']} · ${x['tag']}',
                        meta: [x['category'], if (x['place'] != null) x['place'], conditions[(x['condition'] as int).clamp(0, 3)]].join(' · '),
                        onTap: () => go(context, AssetPage(asset: hexOf(x['id']))),
                      ),
                    ),
                ],
              ),
        ],
      ),
      ),
    ),
  ];
}

class _NewAsset {
  const _NewAsset(this.name, this.tag, this.count, this.category, this.place, this.condition, this.cost, this.bought, this.note);
  final String name;

  /// The tag of one item, or what the tags start with when there are several (the school makes them: PREFIX-001, 002 ...).
  final String tag;
  final int count;
  final String category;
  final String? place;
  final int condition;
  final int? cost;
  final int? bought;
  final String? note;
}

/// New equipment: one thing with its tag, or several of the same kind at once (one record each, tags made by the school).
Future<void> addAsset(BuildContext context, {String? place}) async {
  final s = School.of(context);
  final r = await sheet<_NewAsset>(context, title: 'New equipment', builder: (c) => _NewAssetSheet(place: place));
  if (r == null) return;
  final now = _now();
  if (r.count == 1) {
    final id = newId();
    s.sync.act(
      'assets',
      'add',
      AssetsAdd(id: id, name: r.name, tag: r.tag, category: r.category, place: r.place, condition: Int64(r.condition), cost: r.cost == null ? null : Int64(r.cost!), bought: r.bought == null ? null : Int64(r.bought!), note: r.note),
      what: 'Added ${r.name} to the equipment',
      local: (l) => l.put('assets', {
        'id': id, 'name': r.name, 'tag': r.tag, 'category': r.category, 'place': r.place, 'condition': r.condition, 'status': 0, 'cost': r.cost, 'bought': r.bought, 'note': r.note, 'created': now, 'updated': now,
      }),
    );
    done('Added.', offline: !s.sync.online);
  } else {
    // the school makes the tags; the items appear on this device when it answers
    s.sync.act(
      'assets',
      'many',
      AssetsMany(name: r.name, prefix: r.tag.isEmpty ? null : r.tag, count: Int64(r.count), category: r.category, place: r.place, condition: Int64(r.condition), cost: r.cost == null ? null : Int64(r.cost!), bought: r.bought == null ? null : Int64(r.bought!), note: r.note),
      what: 'Added ${r.count} ${r.name}',
    );
    done('Adding ${r.count} ${r.name}, each with its own tag.', offline: !s.sync.online);
  }
}

class _NewAssetSheet extends StatefulWidget {
  const _NewAssetSheet({this.place});
  final String? place;
  @override
  State<_NewAssetSheet> createState() => _NewAssetSheetState();
}

class _NewAssetSheetState extends State<_NewAssetSheet> {
  final _name = TextEditingController();
  final _tag = TextEditingController();
  final _count = TextEditingController(text: '1');
  final _cost = TextEditingController();
  final _note = TextEditingController();
  String? _category;
  late String? _place = widget.place;
  String? _bought;
  int _condition = 1;

  @override
  void dispose() {
    _name.dispose();
    _tag.dispose();
    _count.dispose();
    _cost.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _n => int.tryParse(_count.text.trim());

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final n = _n;
    final several = n != null && n > 1;
    final cost = _cost.text.trim().isEmpty ? null : int.tryParse(_cost.text.trim());
    final okCost = _cost.text.trim().isEmpty || (cost != null && cost >= 0 && cost <= 1000000000);
    final ok = _name.text.trim().isNotEmpty && _category != null && n != null && n >= 1 && n <= 200 && (several || _tag.text.trim().isNotEmpty) && okCost;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Field(label: 'Name', child: ExTextField(controller: _name, onChanged: (_) => setState(() {}), decoration: box(hint: 'For example: Desk'))),
        Field(
          label: 'How many',
          hint: several ? 'One record for each, with its own tag' : 'From 1 to 200',
          child: ExTextField(controller: _count, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], onChanged: (_) => setState(() {}), decoration: box()),
        ),
        Field(
          label: several ? 'Tags start with' : 'Tag',
          hint: several ? 'Optional. Made from the name when empty: for example DE-001, DE-002' : 'The number on the label',
          child: ExTextField(controller: _tag, maxLength: 12, onChanged: (_) => setState(() {}), decoration: box().copyWith(counterText: '')),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 16), child: WordSelect(label: 'Kind', value: _category, options: equipmentKinds, used: used(s.db, 'assets', 'category'), onChanged: (v) => setState(() => _category = v))),
        Padding(padding: const EdgeInsets.only(bottom: 16), child: WordSelect(label: 'Where', value: _place, options: equipmentPlaces, used: usedPlaces(s.db), clearLabel: 'None', onChanged: (v) => setState(() => _place = v))),
        Field(
          label: 'Condition',
          child: Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < conditions.length; i++) Toggle(conditions[i], on: _condition == i, onTap: () => setState(() => _condition = i))]),
        ),
        Field(
          label: several ? 'Cost of each' : 'Cost',
          hint: 'Optional, whole amount',
          child: ExTextField(controller: _cost, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], onChanged: (_) => setState(() {}), decoration: box().copyWith(errorText: okCost ? null : 'Up to 1,000,000,000.')),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 16), child: DateSelect(label: 'Bought on', value: _bought, past: true, optional: true, onChanged: (v) => setState(() => _bought = v))),
        Field(label: 'Note', hint: 'Optional', child: ExTextField(controller: _note, maxLength: 300, minLines: 1, maxLines: 3, decoration: box().copyWith(counterText: ''))),
        SheetButtons(
          primary: several ? 'Add $n' : 'Add',
          onPrimary: !ok
              ? null
              : () => Navigator.of(context).pop(
                  _NewAsset(
                    _name.text.trim(),
                    _tag.text.trim(),
                    n,
                    _category!,
                    _place,
                    _condition,
                    cost == null ? null : cost * 100,
                    _bought == null ? null : DateTime.parse('${_bought}T00:00:00Z').millisecondsSinceEpoch,
                    _note.text.trim().isEmpty ? null : _note.text.trim(),
                  ),
                ),
        ),
      ],
    );
  }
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
        title: a['name'] as String, named: true,
        subtitle: '${a['tag']} · ${assetStates[(a['status'] as int).clamp(0, 4)]}',
        children: [
          if (off) const Note('This equipment is written off. Nothing more can be changed.', tint: Tint.muted),
          if (!off)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (s.access.anywhere('services', 'log')) Tip(icon: LucideIcons.wrench, label: 'Service', primary: true, onPressed: () => logService(context, a)),
                if (s.access.anywhere('assets', 'status')) Tip(icon: LucideIcons.flag, label: 'Status', onPressed: () => setAssetStatus(context, a)),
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
    fields: [
      const Ask('kind', 'Kind', options: [('0', 'Servicing'), ('1', 'Repair')]),
      Ask('note', 'What was done', words: serviceWork, used: used(s.db, 'services', 'note')),
      const Ask('cost', 'Cost', number: true, optional: true, min: 0, max: 1000000000),
      const Ask('done', 'Finished', options: [('1', 'Yes'), ('0', 'No, still in repair')]),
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
    fields: [Ask('status', 'Now', options: [for (var i = 0; i < assetStates.length; i++) ('$i', assetStates[i])], initial: '${a['status']}'), Ask('note', 'Why', optional: true, words: statusReasons, used: used(s.db, 'assets', 'note'))],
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

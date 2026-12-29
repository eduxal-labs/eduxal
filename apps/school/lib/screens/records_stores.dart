// Stores: everything the school keeps in stock, in every store of every kind (General, Kitchen, Library, Lab, Dispensary,
// Boarding), with a filter by kind. Kitchen, Library, Laboratories and Boarding show their own stores' items on their own pages.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../ui/kit.dart';
import '../ui/scope.dart';
import 'home_board.dart' show Mini;
import 'office_b_common.dart';
import 'records.dart';
import 'records_data.dart';
import 'records_kit.dart';
import 'records_stock.dart';

class StoresPage extends StatefulWidget {
  const StoresPage({super.key});
  @override
  State<StoresPage> createState() => _StoresPageState();
}

class _StoresPageState extends State<StoresPage> {
  /// The kind the Items tab is filtered to; null is all of them.
  int? kind;

  /// The kinds this person may read, in the order of [storeKinds].
  static List<int> readable(SchoolCtx s) => [for (var k = 0; k < storeKinds.length; k++) if (s.access.can('stock', 'list', const [], k)) k];

  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Stores',
    area: 'stores',
    tabs: (c, s) => [
      RTab('items', 'Items', add: s.access.anywhere('stock', 'add') && s.db.count('SELECT count(*) FROM stores') > 0 ? 'Add an item' : null, onAdd: s.access.anywhere('stock', 'add') ? (c) => addItem(c, kinds: readable(s)) : null, make: const Make('stock')),
      RTab('stores', 'Stores', add: s.access.anywhere('stores', 'add') && s.db.count('SELECT count(*) FROM stores') > 0 ? 'Add a store' : null, onAdd: s.access.anywhere('stores', 'add') ? (c) => addStore(c) : null),
      const RTab('use', 'Use'),
    ],
    numbers: (c, s, open) {
      final kinds = readable(s), now = DateTime.now().millisecondsSinceEpoch;
      final items = s.db.count('SELECT count(*) FROM stock i JOIN stores st ON st.id = i.store WHERE i.archived = 0 AND st.kind IN (${kinds.isEmpty ? 'NULL' : kinds.join(', ')})');
      final low = lowIn(s.db, kinds), soon = expiringIn(s.db, kinds, now);
      return [
        Mini(RIcons.stock, Tint.ink, '$items', items == 1 ? 'Item' : 'Items', () => open('items')),
        Mini(RIcons.low, low > 0 ? Tint.red : Tint.muted, low == 0 ? 'None' : '$low', 'Running low', () => open('items')),
        Mini(RIcons.expiry, soon > 0 ? Tint.amber : Tint.muted, soon == 0 ? 'None' : '$soon', 'Expire in 30 days', () => open('items')),
      ];
    },
    body: (c, s, tab) {
      final all = readable(s);
      final shown = kind != null && all.contains(kind) ? [kind!] : all;
      switch (tab) {
        case 'stores':
          final stores = [for (final st in storesOf(s.db, all)) st];
          if (stores.isEmpty) return [_noStores(c, s)];
          return [
            Group(
              title: 'Stores',
              count: stores.length,
              children: [
                for (final st in stores)
                  Item(
                    icon: RIcons.stock,
                    title: st['name'] as String,
                    meta: '${storeKinds[(st['kind'] as int).clamp(0, 5)]} · ${plural(s.db.count('SELECT count(*) FROM stock WHERE store = ? AND archived = 0', [st['id']]), 'item')}',
                    onTap: () => setState(() => kind = st['kind'] as int),
                  ),
              ],
            ),
          ];
        case 'use':
          return [UseAndCost(s, kinds: all)];
        default:
          if (storesOf(s.db, all).isEmpty) return [_noStores(c, s)];
          final present = [for (final k in all) if (storesOf(s.db, [k]).isNotEmpty) k];
          final low = lowIn(s.db, shown);
          return [
            if (present.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(padding: const EdgeInsets.only(right: 8), child: Toggle('All', on: kind == null || !all.contains(kind), onTap: () => setState(() => kind = null))),
                      for (final k in present) Padding(padding: const EdgeInsets.only(right: 8), child: Toggle(storeKinds[k], on: kind == k, onTap: () => setState(() => kind = k))),
                    ],
                  ),
                ),
              ),
            if (low > 0) Padding(padding: const EdgeInsets.only(top: 14), child: Note('$low ${low == 1 ? 'item is' : 'items are'} running low.', tint: Tint.amber)),
            ...stockGroups(c, s, shown),
          ];
      }
    },
  );

  Widget _noStores(BuildContext c, SchoolCtx s) => EmptyPage(
    icon: RIcons.stock,
    title: 'No stores yet',
    body: 'A store is a place that holds stock: the kitchen, the lab, the library, the general store.',
    addIcon: Icons.add,
    addLabel: 'Add a store',
    make: const Make('stock'),
    onAdd: s.access.anywhere('stores', 'add') ? () => addStore(c) : null,
  );
}

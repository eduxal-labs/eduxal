// Kitchen: menus, meals served, the kitchen's own stock, food taken from stock, wastage and what it cost.

import 'package:eduxal_core/eduxal_core.dart' show LucideIcons;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'home_board.dart' show Mini;
import 'records.dart';
import 'records_data.dart';
import 'records_kit.dart';
import 'records_words.dart';
import 'records_stock.dart' show addItem, addStore, stockGroups;

int _now() => DateTime.now().millisecondsSinceEpoch;

/// What food cost, by period: every movement that was for a meal.
List<Total> foodCost(SchoolCtx s, String by) => totals(
  s.db.select('SELECT m.* FROM movements m WHERE m.refkind = 0 OR m.item IN (SELECT i.id FROM stock i JOIN stores st ON st.id = i.store WHERE st.kind = 1)'),
  by,
  s.db.select('SELECT * FROM terms'),
);

class KitchenPage extends StatelessWidget {
  const KitchenPage({super.key});
  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Kitchen',
    area: 'kitchen',
    tabs: (c, s) => [
      RTab('menu', 'Menu', add: s.access.anywhere('menus', 'set') ? 'Set a menu' : null, onAdd: s.access.anywhere('menus', 'set') ? (c) => setMenu(c) : null),
      RTab('meals', 'Meals', add: s.access.anywhere('meals', 'serve') ? 'Record a meal' : null, onAdd: s.access.anywhere('meals', 'serve') ? (c) => serveMeal(c) : null, make: const Make('meals')),
      RTab('stock', 'Stock', add: s.access.anywhere('stock', 'add') ? 'Add an item' : null, onAdd: s.access.anywhere('stock', 'add') ? (c) => addItem(c, kinds: const [kindKitchen]) : null, make: const Make('stock')),
      const RTab('cost', 'Cost'),
    ],
    numbers: (c, s, open) {
      final today = dayStart(_now());
      final served = s.db.first('SELECT sum(served) AS n, count(*) AS c FROM meals WHERE day = ?', [today]);
      final n = (served?['c'] as int?) == 0 ? null : served?['n'] as int?;
      final week = foodCost(s, 'week').where((t) => t.key == _weekKey(today)).fold<int>(0, (a, t) => a + t.cost);
      final low = lowIn(s.db, const [kindKitchen]);
      return [
        Mini(RIcons.meal, Tint.ink, '${n ?? 0}', 'Served today', () => open('meals')),
        Mini(Icons.account_balance_wallet_outlined, Tint.ink, s.cash(week), 'Food this week', () => open('cost')),
        Mini(RIcons.low, low > 0 ? Tint.red : Tint.muted, low == 0 ? 'None' : '$low', 'Running low', () => open('stock')),
      ];
    },
    body: (c, s, tab) => switch (tab) {
      'meals' => mealsList(c, s),
      'stock' => kitchenStock(c, s),
      'cost' => [_Cost(s)],
      _ => menuList(c, s),
    },
  );
}

/// The Monday of the week of [t], as foodCost writes the week.
String _weekKey(int t) => DateTime.fromMillisecondsSinceEpoch(dayStart(t) - (DateTime.fromMillisecondsSinceEpoch(t, isUtc: true).weekday - 1) * day, isUtc: true).toIso8601String().substring(0, 10);

List<Widget> menuList(BuildContext context, SchoolCtx s) {
  final today = dayStart(_now());
  final menus = s.db.select('SELECT * FROM menus WHERE day >= ? ORDER BY day, meal LIMIT 28', [today - day]);
  return [
    ManagedList<Map<String, Object?>>(
      id: 'menu',
      what: 'meals',
      specs: [
        FilterSpec('meal', 'Meal', [for (var i = 0; i < mealNames.length; i++) ('$i', mealNames[i])]),
        const FilterSpec('when', 'Day', [('today', 'Today'), ('week', 'This week')]),
      ],
      rowsFor: (f) => [
        for (final m in menus)
          if ((f['meal'] == null || '${m['meal']}' == f['meal']) && (f['when'] == null || (f['when'] == 'today' ? m['day'] == today : (m['day'] as int) < today + 7 * day))) m,
      ],
      keyOf: (m) => hexOf(m['id']),
      actions: [
        if (s.access.anywhere('menus', 'clear'))
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.eraser,
            label: 'Clear',
            danger: true,
            done: 'cleared',
            ask: BulkAsk(title: 'Clear these meals from the menu?', yes: 'Clear', names: (m) => '${mealNames[(m['meal'] as int).clamp(0, 3)]} ${dayLabel(m['day'] as int)}'),
            run: (m) async {
              s.sync.act('menus', 'clear', MenusClear(id: m['id'] as List<int>), what: 'Cleared the ${mealNames[(m['meal'] as int).clamp(0, 3)].toLowerCase()} menu', local: (l) => l.remove('menus', {'id': m['id']}));
              return null;
            },
          ),
      ],
      builder: (context, rows, sel) => Group(
        title: 'Menu',
        empty: 'No menu set.',
        children: [
          for (final m in rows)
            SelectableItem(id: hexOf(m['id']), item: Item(icon: RIcons.meal, title: '${mealNames[(m['meal'] as int).clamp(0, 3)]} · ${m['dish']}', meta: dayLabel(m['day'] as int) + (m['day'] == today ? ' · today' : ''))),
        ],
      ),
    ),
  ];
}

List<Widget> mealsList(BuildContext context, SchoolCtx s) {
  final meals = s.db.select('SELECT * FROM meals ORDER BY day DESC, meal DESC LIMIT 14');
  return [
    ManagedList<Map<String, Object?>>(
      id: 'meals-served',
      what: 'meals',
      specs: [FilterSpec('meal', 'Meal', [for (var i = 0; i < mealNames.length; i++) ('$i', mealNames[i])])],
      rowsFor: (f) => [for (final m in meals) if (f['meal'] == null || '${(m['meal'] as int).clamp(0, 3)}' == f['meal']) m],
      keyOf: (m) => hexOf(m['id']),
      empty: const Group(title: 'Meals served', empty: 'No meals recorded yet.', children: []),
      builder: (context, rows, sel) => Group(
        title: 'Meals served',
        children: [
          for (final m in rows)
            Item(
              icon: RIcons.meal,
              title: '${mealNames[(m['meal'] as int).clamp(0, 3)]} · ${dayLabel(m['day'] as int)}',
              meta: '${m['served']} served · ${m['wasted']} wasted',
              right: s.cash(s.db.value('SELECT coalesce(sum(cost), 0) FROM movements WHERE refkind = 0 AND ref = ?', [m['id']]) as int?),
            ),
        ],
      ),
    ),
  ];
}

/// The food in the kitchen's own stores.
List<Widget> kitchenStock(BuildContext context, SchoolCtx s) {
  if (storesOf(s.db, const [kindKitchen]).isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.stock,
        title: 'No kitchen store yet',
        body: 'A kitchen store holds the food. Add one, then the food in it.',
        addIcon: Icons.add,
        addLabel: 'Add a store',
        onAdd: s.access.anywhere('stores', 'add') ? () => addStore(context, kind: kindKitchen, hint: 'For example: Main kitchen') : null,
      ),
    ];
  }
  final low = lowIn(s.db, const [kindKitchen]);
  return [
    if (low > 0) Padding(padding: const EdgeInsets.only(top: 14), child: Note('$low ${low == 1 ? 'item is' : 'items are'} running low.', tint: Tint.amber)),
    ...stockGroups(context, s, const [kindKitchen]),
    if (s.access.anywhere('stores', 'add')) Group(title: 'Stores', children: [Item(icon: Icons.add, title: 'Add a kitchen store', onTap: () => addStore(context, kind: kindKitchen, hint: 'For example: Main kitchen'))]),
  ];
}

class _Cost extends StatefulWidget {
  const _Cost(this.s);
  final SchoolCtx s;
  @override
  State<_Cost> createState() => _CostState();
}

class _CostState extends State<_Cost> {
  String by = 'week';
  @override
  Widget build(BuildContext context) {
    final rows = foodCost(widget.s, by);
    return Group(
      title: 'Food cost',
      empty: 'Nothing used yet.',
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Segments<String>(items: const [('day', 'Day'), ('week', 'Week'), ('month', 'Month'), ('term', 'Term'), ('year', 'Year')], value: by, onChanged: (v) => setState(() => by = v)),
        ),
        for (final t in rows.reversed.take(12)) Item(icon: RIcons.chart, title: t.key, meta: '${t.qty} used', right: widget.s.cash(t.cost)),
      ],
    );
  }
}

Future<void> setMenu(BuildContext context) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Menu',
    fields: [
      Ask('days', 'Day', options: [for (var i = 0; i < 7; i++) ('$i', i == 0 ? 'Today' : i == 1 ? 'Tomorrow' : dayLabel(dayStart(_now()) + i * day))], initial: '0'),
      Ask('meal', 'Meal', options: [for (var i = 0; i < mealNames.length; i++) ('$i', mealNames[i])], initial: '1'),
      Ask('dish', 'Dish', words: dishWords, used: used(s.db, 'menus', 'dish')),
    ],
    action: 'Set',
  );
  if (r == null) return;
  final id = newId(), at = dayStart(_now()) + int.parse(r['days']!) * day, meal = int.parse(r['meal']!), now = _now();
  s.sync.act('menus', 'set', MenusSet(id: id, day: Int64(at), meal: Int64(meal), dish: r['dish']), what: 'Set the ${mealNames[meal].toLowerCase()} menu', local: (l) {
    final old = s.db.first('SELECT id FROM menus WHERE day = ? AND meal = ?', [at, meal]);
    l.put('menus', {'id': old?['id'] ?? id, 'day': at, 'meal': meal, 'dish': r['dish'], 'created': now, 'updated': now});
  });
  done('Menu set.', offline: !s.sync.online);
}

Future<void> serveMeal(BuildContext context) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'Meal served',
    fields: [
      Ask('meal', 'Meal', options: [for (var i = 0; i < mealNames.length; i++) ('$i', mealNames[i])], initial: '1'),
      const Ask('served', 'How many were served', number: true, min: 0, max: 20000),
      const Ask('wasted', 'How many portions wasted', number: true, initial: '0', min: 0, max: 20000),
    ],
    action: 'Next',
  );
  if (r == null || !context.mounted) return;
  final food = s.db.select('SELECT i.*, st.name AS sname FROM stock i JOIN stores st ON st.id = i.store WHERE st.kind = 1 AND i.archived = 0 AND i.balance > 0 ORDER BY i.name');
  final lines = <(Map<String, Object?>, int)>[];
  if (food.isNotEmpty) {
    final fields = [for (final f in food) Ask(hexOf(f['id']), '${f['name']} used (${f['unit']}, ${f['balance']} in stock)', number: true, optional: true, min: 0, max: 1000000)];
    final u = await askSheet(context, title: 'Food used', note: 'Leave empty what you did not use.', fields: fields, action: 'Save');
    if (u == null) return;
    for (final f in food) {
      final q = int.tryParse(u[hexOf(f['id'])] ?? '') ?? 0;
      if (q > 0) lines.add((f, q));
    }
  }
  final id = newId(), at = dayStart(_now()), meal = int.parse(r['meal']!), served = int.parse(r['served']!), wasted = int.parse(r['wasted']!), now = _now();
  final old = s.db.first('SELECT id FROM meals WHERE day = ? AND meal = ?', [at, meal]);
  final ids = [for (final _ in lines) newId()];
  s.sync.act(
    'meals',
    'serve',
    MealsServe(id: id, day: Int64(at), meal: Int64(meal), served: Int64(served), wasted: Int64(wasted), lines: [
      for (var i = 0; i < lines.length; i++) MealsServe_LinesItem(id: ids[i], item: lines[i].$1['id'] as List<int>, qty: Int64(lines[i].$2), waste: false),
    ]),
    what: 'Recorded ${mealNames[meal].toLowerCase()}',
    local: (l) {
      final mid = old?['id'] ?? id;
      l.put('meals', {'id': mid, 'day': at, 'meal': meal, 'served': served, 'wasted': wasted, 'user': s.meBytes, 'created': now, 'updated': now});
      for (var i = 0; i < lines.length; i++) {
        final item = lines[i].$1;
        l.put('movements', {'id': ids[i], 'item': item['id'], 'kind': 2, 'delta': -lines[i].$2, 'user': s.meBytes, 'time': now, 'refkind': 0, 'ref': mid});
        l.put('stock', {'id': item['id'], 'balance': (item['balance'] as int) - lines[i].$2, 'updated': now});
      }
    },
  );
  done('Meal recorded.', offline: !s.sync.online);
}

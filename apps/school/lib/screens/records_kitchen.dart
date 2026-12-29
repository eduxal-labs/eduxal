// Records > Kitchen and Labs. The kitchen: menus, meals served, food taken from stock, wastage and what it cost.
// Laboratories: labs, bookings by lesson, apparatus and chemicals issued and returned per practical, breakages.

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
import 'records_stock.dart' show giveBack, takeOut;

int _now() => DateTime.now().millisecondsSinceEpoch;

/// What food cost, by period: every movement that was for a meal.
List<Total> foodCost(SchoolCtx s, String by) => totals(
  s.db.select('SELECT m.* FROM movements m WHERE m.refkind = 0 OR m.item IN (SELECT i.id FROM stock i JOIN stores st ON st.id = i.store WHERE st.kind = 1)'),
  by,
  s.db.select('SELECT * FROM terms'),
);

List<Widget> kitchenChildren(BuildContext context, SchoolCtx s) {
  final today = dayStart(_now());
  final menus = s.db.select('SELECT * FROM menus WHERE day >= ? ORDER BY day, meal LIMIT 28', [today - day]);
  final meals = s.db.select('SELECT * FROM meals ORDER BY day DESC, meal DESC LIMIT 14');
  return [
    Group(
      title: 'Menu',
      empty: 'No menu set.',
      children: [
        for (final m in menus) Item(icon: RIcons.meal, title: '${mealNames[(m['meal'] as int).clamp(0, 3)]} · ${m['dish']}', meta: dayLabel(m['day'] as int) + (m['day'] == today ? ' · today' : '')),
        if (s.access.anywhere('menus', 'set')) Item(icon: Icons.add, title: 'Set a menu', onTap: () => setMenu(context)),
      ],
    ),
    Group(
      title: 'Meals served',
      empty: 'No meals recorded yet.',
      children: [
        for (final m in meals)
          Item(
            icon: RIcons.meal,
            title: '${mealNames[(m['meal'] as int).clamp(0, 3)]} · ${dayLabel(m['day'] as int)}',
            meta: '${m['served']} served · ${m['wasted']} wasted',
            right: s.cash(s.db.value('SELECT coalesce(sum(cost), 0) FROM movements WHERE refkind = 0 AND ref = ?', [m['id']]) as int?),
          ),
        if (s.access.anywhere('meals', 'serve')) Item(icon: Icons.add, title: 'Record a meal', onTap: () => serveMeal(context)),
      ],
    ),
    _Cost(s),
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
      const Ask('dish', 'Dish'),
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
      const Ask('served', 'How many were served', number: true),
      const Ask('wasted', 'How many portions wasted', number: true, initial: '0'),
    ],
    action: 'Next',
  );
  if (r == null || !context.mounted) return;
  final food = s.db.select('SELECT i.*, st.name AS sname FROM stock i JOIN stores st ON st.id = i.store WHERE st.kind = 1 AND i.archived = 0 AND i.balance > 0 ORDER BY i.name');
  final lines = <(Map<String, Object?>, int)>[];
  if (food.isNotEmpty) {
    final fields = [for (final f in food) Ask(hexOf(f['id']), '${f['name']} used (${f['unit']}, ${f['balance']} in stock)', number: true, optional: true)];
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

// ---- laboratories ----

List<Widget> labsChildren(BuildContext context, SchoolCtx s) {
  final labs = s.db.select('SELECT * FROM labs ORDER BY name');
  if (labs.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.lab,
        title: 'No labs yet',
        body: 'Add a lab, book it for lessons, and keep its apparatus and chemicals in a lab store.',
        addIcon: Icons.add,
        addLabel: 'Add a lab',
        onAdd: s.access.anywhere('labs', 'add') ? () => addLab(context) : null,
        make: const Make('labs'),
      ),
    ];
  }
  final now = _now();
  final soon = s.db.select('SELECT b.*, l.name AS lab, u.name AS teacher FROM bookings b JOIN labs l ON l.id = b.lab LEFT JOIN users u ON u.id = b.teacher WHERE b.status = 0 AND b.ends > ? ORDER BY b.starts LIMIT 30', [now]);
  return [
    Group(
      title: 'Booked',
      empty: 'No lessons booked.',
      children: [
        for (final b in soon)
          Item(
            icon: RIcons.lab,
            title: '${b['topic']} · ${b['lab']}',
            meta: '${when(b['starts'] as int?)} · ${b['teacher'] ?? 'a teacher'}',
            onTap: () => bookingActions(context, b),
          ),
        if (s.access.anywhere('bookings', 'book')) Item(icon: Icons.add, title: 'Book a lab', onTap: () => bookLab(context)),
      ],
    ),
    Group(
      title: 'Labs',
      children: [
        for (final l in labs) Item(icon: RIcons.lab, title: l['name'] as String, meta: [if (l['place'] != null) l['place'], if (l['store'] != null) 'Has a store'].join(' · ')),
        if (s.access.anywhere('labs', 'add')) Item(icon: Icons.add, title: 'Add a lab', onTap: () => addLab(context)),
      ],
    ),
  ];
}

Future<void> addLab(BuildContext context) async {
  final s = School.of(context);
  final stores = s.db.select('SELECT id, name FROM stores WHERE kind = 3 ORDER BY name');
  final r = await askSheet(context, title: 'New lab', fields: [
    const Ask('name', 'Name'),
    const Ask('place', 'Where', optional: true),
    if (stores.isNotEmpty) Ask('store', 'Its store', options: [('', 'None'), for (final x in stores) (hexOf(x['id']), x['name'] as String)], initial: ''),
  ], action: 'Add');
  if (r == null) return;
  final id = newId(), store = (r['store'] ?? '').isEmpty ? null : bytesOf(r['store']!);
  s.sync.act('labs', 'add', LabsAdd(id: id, name: r['name'], store: store, place: r['place']!.isEmpty ? null : r['place']), what: 'Added the lab ${r['name']}', local: (l) => l.put('labs', {'id': id, 'name': r['name'], 'store': store, 'place': r['place']!.isEmpty ? null : r['place'], 'created': _now()}));
  done('Lab added.', offline: !s.sync.online);
}

Future<void> bookLab(BuildContext context) async {
  final s = School.of(context);
  final labs = s.db.select('SELECT id, name FROM labs ORDER BY name');
  final lab = labs.length == 1 ? hexOf(labs.first['id']) : await pickFrom(context, title: 'Which lab', items: [for (final l in labs) (hexOf(l['id']), l['name'] as String, null)]);
  if (lab == null || !context.mounted) return;
  final r = await askSheet(context, title: 'Book', fields: [
    const Ask('topic', 'Lesson'),
    Ask('days', 'Day', options: [for (var i = 0; i < 7; i++) ('$i', i == 0 ? 'Today' : i == 1 ? 'Tomorrow' : dayLabel(dayStart(_now()) + i * day))], initial: '1'),
    const Ask('hour', 'Starts at (hour, 0 to 23)', number: true, initial: '9'),
    const Ask('hours', 'For how many hours', number: true, initial: '1'),
  ], action: 'Book');
  if (r == null) return;
  final starts = dayStart(_now()) + int.parse(r['days']!) * day + int.parse(r['hour']!) * 3600000, ends = starts + int.parse(r['hours']!) * 3600000, id = newId();
  if (s.db.count('SELECT count(*) FROM bookings WHERE lab = ? AND status = 0 AND starts < ? AND ? < ends', [bytesOf(lab), ends, starts]) > 0) return toast('The lab is booked then.');
  final now = _now();
  s.sync.act('bookings', 'book', BookingsBook(id: id, lab: bytesOf(lab), teacher: s.meBytes, topic: r['topic'], starts: Int64(starts), ends: Int64(ends)), what: 'Booked the lab for ${r['topic']}', local: (l) => l.put('bookings', {'id': id, 'lab': bytesOf(lab), 'teacher': s.meBytes, 'topic': r['topic'], 'starts': starts, 'ends': ends, 'status': 0, 'user': s.meBytes, 'created': now, 'updated': now}));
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

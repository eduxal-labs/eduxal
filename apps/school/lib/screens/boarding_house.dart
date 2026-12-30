// Boarding: houses (for Boys, Girls or Both, made with their cubes in one step), a house's cubes, and a cube's own page with who sleeps there
// and a + to add students (several at once, only those who can go there). The rules are the school server's (boarding_data.dart); the screens
// say it before the server has to.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/paging.dart';
import '../ui/managed_list.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import '../ui/selection.dart';
import 'boarding_data.dart';
import 'home_board.dart' show Mini;
import 'office_b_common.dart';
import 'records.dart';
import 'records_kit.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

Tint _stateTint(CubeState c) => switch (c) { CubeState.free => Tint.teal, CubeState.partial => Tint.amber, CubeState.full => Tint.red };

/// Three small coloured counts: Free, Partial, Full.
class _Counts extends StatelessWidget {
  const _Counts({required this.free, required this.partial, required this.full});
  final int free;
  final int partial;
  final int full;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      Pill('Free $free', tint: free > 0 ? Tint.teal : Tint.muted),
      Pill('Partial $partial', tint: partial > 0 ? Tint.amber : Tint.muted),
      Pill('Full $full', tint: full > 0 ? Tint.red : Tint.muted),
    ],
  );
}

/// A small bar of beds taken, and the words "3 of 4".
class _BedBar extends StatelessWidget {
  const _BedBar({required this.taken, required this.capacity});
  final int taken;
  final int capacity;
  @override
  Widget build(BuildContext context) {
    final tint = _stateTint(cubeState(taken, capacity));
    final frac = capacity <= 0 ? 0.0 : (taken / capacity).clamp(0.0, 1.0);
    // a wrap, so nothing is cut off on a small phone with large text
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          width: 64,
          height: 6,
          decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(3)),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(widthFactor: frac, child: Container(decoration: BoxDecoration(color: tint.fg, borderRadius: BorderRadius.circular(3)))),
        ),
        Text('$taken of $capacity', style: Ex.text(size: 12.5, color: kMuted)),
        Pill(cubeStateWord(cubeState(taken, capacity)), tint: tint),
      ],
    );
  }
}

const _forFilter = FilterSpec('for', 'For', [('1', 'Boys'), ('2', 'Girls'), ('0', 'Both')]);

// ---- the list of houses ----

List<Widget> housesList(BuildContext context, SchoolCtx s) {
  final all = housesOf(s.db);
  final canAdd = s.access.anywhere('houses', 'add');
  if (all.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.house,
        title: 'No houses yet',
        body: 'Add a house with its cubes. A house can be for boys, for girls or for both.',
        addIcon: Icons.add,
        addLabel: 'Add a house',
        make: const Make('boarding'),
        onAdd: canAdd ? () => addHouse(context) : null,
      ),
    ];
  }
  return [
    ManagedList<HouseInfo>(
      id: 'houses',
      what: 'houses',
      specs: const [
        _forFilter,
        FilterSpec('space', 'Beds', [('free', 'Has a free cube'), ('room', 'Has beds left'), ('full', 'All full')]),
      ],
      rowsFor: (f) => [
        for (final h in all)
          if ((f['for'] == null || '${h.forG}' == f['for']) &&
              (f['space'] == null || (f['space'] == 'free' ? h.free > 0 : (f['space'] == 'room' ? h.taken < h.beds : h.cubes > 0 && h.taken >= h.beds))))
            h,
      ],
      keyOf: (h) => h.id,
      actions: [
        if (canAdd || s.access.anywhere('houses', 'edit'))
          BulkAction<HouseInfo>(
            icon: LucideIcons.users,
            label: 'Who it is for',
            reason: (h) => s.access.anywhere('houses', 'edit') ? null : 'you may not change houses',
            batch: (rows) => changeHousesFor(context, rows),
            done: 'changed',
          ),
      ],
      builder: (context, rows, sel) => Group(
        title: 'Houses',
        count: rows.length,
        children: [
          for (final h in rows)
            SelectableItem(
              id: h.id,
              item: Item(
                icon: RIcons.house,
                title: h.name,
                tag: forWord(h.forG),
                meta: h.cubes == 0 ? 'No cubes yet' : '${plural(h.cubes, 'cube')} · ${h.taken} of ${h.beds} beds',
                footer: h.cubes == 0 ? null : _Counts(free: h.free, partial: h.partial, full: h.full),
                onTap: () => go(context, HousePage(house: h.id)),
              ),
            ),
        ],
      ),
    ),
  ];
}

/// "Who it is for" for several houses at once: asks, then does it to each by the same action a single house uses.
Future<Object?> changeHousesFor(BuildContext context, List<HouseInfo> rows) async {
  final s = School.of(context);
  final to = await pickAction(context, title: 'Who are these houses for?', actions: [for (var i = 1; i < 3; i++) ('$i', forWords[i]), ('0', forWords[0])]);
  if (to == null) return bulkCancelled;
  final g = int.parse(to);
  final why = <String, int>{};
  for (final h in rows) {
    final p = houseChangeProblem(s.db, h.id, g);
    if (p != null) {
      why[p] = (why[p] ?? 0) + 1;
      continue;
    }
    if (h.forG != g) _editHouse(s, h, null, g);
  }
  return why.isEmpty ? null : why;
}

void _editHouse(SchoolCtx s, HouseInfo h, String? name, int? gender) {
  final nm = name ?? h.name, g = gender ?? h.forG;
  s.sync.act(
    'houses',
    'edit',
    HousesEdit(id: bytesOf(h.id), name: name == null || name == h.name ? null : name, gender: gender == null || gender == h.forG ? null : Int64(gender)),
    what: 'Changed the house $nm',
    local: (l) {
      l.put('houses', {'id': bytesOf(h.id), 'name': nm, 'gender': g});
      // a house for one kind of student: its cubes take that
      if (g != 0) {
        for (final c in s.db.select('SELECT id FROM cubes WHERE house = ? AND gender IS NOT NULL', [bytesOf(h.id)])) {
          l.put('cubes', {'id': c['id'], 'gender': null});
        }
      }
    },
  );
}

// ---- a house ----

class HousePage extends StatelessWidget {
  const HousePage({super.key, required this.house});
  final String house;

  @override
  Widget build(BuildContext context) => SchoolWatch<Map<String, Object?>?>(
    tables: const {'houses'},
    query: (db, s) => db.first('SELECT * FROM houses WHERE id = ?', [bytesOf(house)]),
    builder: (context, h) {
      if (h == null) return const DrillPage(title: 'House', children: [Note('This house is not on this device.', tint: Tint.muted)]);
      final hg = (h['gender'] as int).clamp(0, 2);
      return RecordsFrame(
        title: '${h['name']}',
        tabs: (c, s) => [RTab('cubes', 'Cubes', add: s.access.anywhere('cubes', 'add') ? 'Add a cube' : null, onAdd: s.access.anywhere('cubes', 'add') ? (c) => addCube(c, house, '${h['name']}', hg) : null)],
        tools: [
          if (School.of(context).access.anywhere('houses', 'edit')) Tip(icon: LucideIcons.pencil, label: 'Edit the house', onPressed: () => editHouse(context, house)),
        ],
        numbers: (c, s, open) {
          final info = housesOf(s.db).where((x) => x.id == house).firstOrNull;
          if (info == null) return const [];
          return [
            Mini(RIcons.bed, Tint.ink, '${info.cubes}', info.cubes == 1 ? 'Cube' : 'Cubes', null),
            Mini(RIcons.bed, Tint.ink, info.beds == 0 ? '0' : '${info.taken} of ${info.beds}', 'Beds taken', null),
            Mini(RIcons.house, Tint.muted, forWord(info.forG), 'For', null),
          ];
        },
        body: (c, s, tab) {
          final cubes = cubesOf(s.db, house: house);
          return [
            ManagedList<CubeInfo>(
              id: 'cubes-$house',
              what: 'cubes',
              specs: [
                if (hg == 0) _forFilter,
                const FilterSpec('state', 'State', [('free', 'Free'), ('partial', 'Partial'), ('full', 'Full')]),
              ],
              rowsFor: (f) => [
                for (final x in cubes)
                  if ((f['for'] == null || '${x.forG}' == f['for']) && (f['state'] == null || x.state.name == f['state'])) x,
              ],
              keyOf: (x) => x.id,
              actions: _cubeActions(c, s, cubes),
              empty: cubes.isEmpty ? const Group(title: 'Cubes', empty: 'No cubes yet.', children: []) : null,
              builder: (context, rows, sel) => Group(
                title: 'Cubes',
                count: rows.length,
                children: [for (final x in rows) SelectableItem(id: x.id, item: _cubeItem(context, x, showFor: hg == 0))],
              ),
            ),
          ];
        },
      );
    },
  );
}

Item _cubeItem(BuildContext context, CubeInfo x, {required bool showFor}) => Item(
  icon: RIcons.bed,
  title: x.name,
  tag: showFor ? forWord(x.forG) : null,
  footer: _BedBar(taken: x.taken, capacity: x.capacity),
  onTap: () => go(context, CubePage(cube: x.id)),
);

/// What can be done to several cubes: say who they are for.
List<BulkAction<CubeInfo>> _cubeActions(BuildContext context, SchoolCtx s, List<CubeInfo> all) => [
  if (s.access.anywhere('cubes', 'edit'))
    BulkAction<CubeInfo>(
      icon: LucideIcons.users,
      label: 'Who it is for',
      reason: (x) => null,
      batch: (rows) async {
        final to = await pickAction(context, title: 'Who are these cubes for?', actions: [for (var i = 1; i < 3; i++) ('$i', forWords[i]), ('0', forWords[0])]);
        if (to == null) return 'cancelled';
        final why = <String, int>{};
        for (final x in rows) {
          final p = cubeChangeProblem(s.db, x.id, to: int.parse(to));
          if (p != null) {
            why[p] = (why[p] ?? 0) + 1;
            continue;
          }
          if (x.forG != int.parse(to)) _editCube(s, x, null, null, int.parse(to));
        }
        return why.isEmpty ? null : why;
      },
    ),
];

// ---- forms: a house, a cube ----

/// What the new-house sheet asks for.
class NewHouse {
  const NewHouse(this.name, this.forG, this.cubes);
  final String name;
  final int forG;

  /// (name, beds, for) of each cube.
  final List<({String name, int beds, int forG})> cubes;
}

class _ForPick extends StatelessWidget {
  const _ForPick({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final i in const [1, 2, 0]) Toggle(forWords[i], on: value == i, onTap: () => onChanged(i))],
  );
}

class _NewHouseSheet extends StatefulWidget {
  const _NewHouseSheet();
  @override
  State<_NewHouseSheet> createState() => _NewHouseSheetState();
}

class _NewHouseSheetState extends State<_NewHouseSheet> {
  final _name = TextEditingController();
  final _count = TextEditingController(text: '0');
  final _beds = TextEditingController(text: '4');
  final _edited = <int, TextEditingController>{};
  final _cubeFor = <int, int>{};
  int _for = 1;

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _beds.dispose();
    for (final c in _edited.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get _n => (int.tryParse(_count.text.trim()) ?? 0).clamp(0, 100);
  int? get _bedsEach => int.tryParse(_beds.text.trim());
  TextEditingController _nameOf(int i) => _edited.putIfAbsent(i, () => TextEditingController(text: 'Cube ${i + 1}'));

  String? get _problem {
    if (_name.text.trim().isEmpty) return 'Give the house a name.';
    final c = int.tryParse(_count.text.trim());
    if (c == null || c < 0 || c > 100) return 'Cubes: a number from 0 to 100.';
    if (c > 0) {
      final b = _bedsEach;
      if (b == null || b < 1 || b > 200) return 'Beds in each cube: from 1 to 200.';
      final names = [for (var i = 0; i < c; i++) _nameOf(i).text.trim()];
      if (names.any((x) => x.isEmpty)) return 'Every cube needs a name.';
      if (names.toSet().length != names.length) return 'Two cubes have the same name.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Field(label: 'Name', child: TextField(controller: _name, autofocus: isWide(context), onChanged: (_) => setState(() {}), decoration: box(hint: 'Kilimanjaro'))),
        Field(label: 'For', child: _ForPick(value: _for, onChanged: (v) => setState(() => _for = v))),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Field(
                label: 'Cubes',
                hint: 'Made with the house',
                child: TextField(controller: _count, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: box()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Field(label: 'Beds in each', child: TextField(controller: _beds, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: box())),
            ),
          ],
        ),
        if (_n > 0) ...[
          const SubTitle('Names', top: 0),
          for (var i = 0; i < _n; i++)
            Padding(
              padding: EdgeInsets.only(bottom: _for == 0 ? 14 : 8),
              // the name on a line of its own and the three choices under it: beside each other the name has no room on a phone
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(controller: _nameOf(i), onChanged: (_) => setState(() {}), decoration: box()),
                  if (_for == 0) ...[
                    const SizedBox(height: 6),
                    _ForPick(value: _cubeFor[i] ?? 0, onChanged: (g) => setState(() => _cubeFor[i] = g)),
                  ],
                ],
              ),
            ),
        ],
        if (problem != null && _name.text.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(problem, style: Ex.text(size: 13, color: Ex.redInk))),
        SheetButtons(
          primary: 'Add house',
          onPrimary: problem != null
              ? null
              : () => Navigator.of(context).pop(
                  NewHouse(_name.text.trim(), _for, [
                    for (var i = 0; i < _n; i++) (name: _nameOf(i).text.trim(), beds: _bedsEach ?? 1, forG: _for == 0 ? (_cubeFor[i] ?? 0) : _for),
                  ]),
                ),
        ),
      ],
    );
  }
}

Future<void> addHouse(BuildContext context) async {
  final s = School.of(context);
  final r = await sheet<NewHouse>(context, title: 'New house', builder: (c) => const _NewHouseSheet());
  if (r == null) return;
  final id = newId(), now = _now();
  final cubes = [for (final c in r.cubes) (id: newId(), c: c)];
  s.sync.act(
    'houses',
    'add',
    HousesAdd(
      id: id,
      name: r.name,
      gender: Int64(r.forG),
      cubes: [for (final x in cubes) HousesAdd_CubesItem(id: x.id, name: x.c.name, capacity: Int64(x.c.beds), gender: r.forG == 0 ? Int64(x.c.forG) : null)],
    ),
    what: 'Added the house ${r.name}',
    local: (l) {
      l.put('houses', {'id': id, 'name': r.name, 'gender': r.forG, 'created': now});
      for (final x in cubes) {
        l.put('cubes', {'id': x.id, 'house': id, 'name': x.c.name, 'capacity': x.c.beds, 'created': now, 'gender': r.forG == 0 ? x.c.forG : null});
      }
    },
  );
  done(cubes.isEmpty ? 'House added.' : 'House added with ${plural(cubes.length, 'cube')}.', offline: !s.sync.online);
}

Future<void> editHouse(BuildContext context, String house) async {
  final s = School.of(context);
  final h = housesOf(s.db).where((x) => x.id == house).firstOrNull;
  if (h == null) return;
  final name = TextEditingController(text: h.name);
  var g = h.forG;
  final r = await sheet<(String, int)>(
    context,
    title: 'Edit ${h.name}',
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final problem = houseChangeProblem(s.db, house, g);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Field(label: 'Name', child: TextField(controller: name, onChanged: (_) => set(() {}), decoration: box())),
            Field(label: 'For', child: _ForPick(value: g, onChanged: (v) => set(() => g = v))),
            if (problem != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(problem, style: Ex.text(size: 13, color: Ex.redInk))),
            SheetButtons(primary: 'Save', onPrimary: problem != null || name.text.trim().isEmpty ? null : () => Navigator.of(c).pop((name.text.trim(), g))),
          ],
        );
      },
    ),
  );
  name.dispose();
  if (r == null) return;
  _editHouse(s, h, r.$1, r.$2);
  done('House saved.', offline: !s.sync.online);
}

Future<void> addCube(BuildContext context, String house, String houseName, int houseFor) async {
  final s = School.of(context);
  final n = s.db.count('SELECT count(*) FROM cubes WHERE house = ?', [bytesOf(house)]);
  final name = TextEditingController(text: 'Cube ${n + 1}');
  final beds = TextEditingController(text: '4');
  var g = 0;
  final r = await sheet<({String name, int beds, int forG})>(
    context,
    title: 'New cube in $houseName',
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final b = int.tryParse(beds.text.trim());
        final dup = s.db.count('SELECT count(*) FROM cubes WHERE house = ? AND name = ?', [bytesOf(house), name.text.trim()]) > 0;
        final ok = name.text.trim().isNotEmpty && b != null && b >= 1 && b <= 200 && !dup;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Field(label: 'Name', child: TextField(controller: name, onChanged: (_) => set(() {}), decoration: box())),
            Field(label: 'Beds', hint: 'From 1 to 200', child: TextField(controller: beds, keyboardType: TextInputType.number, onChanged: (_) => set(() {}), decoration: box())),
            if (houseFor == 0) Field(label: 'For', child: _ForPick(value: g, onChanged: (v) => set(() => g = v))),
            if (dup) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('This house has a cube with that name.', style: Ex.text(size: 13, color: Ex.redInk))),
            SheetButtons(primary: 'Add cube', onPrimary: ok ? () => Navigator.of(c).pop((name: name.text.trim(), beds: b, forG: houseFor == 0 ? g : houseFor)) : null),
          ],
        );
      },
    ),
  );
  name.dispose();
  beds.dispose();
  if (r == null) return;
  final id = newId();
  s.sync.act(
    'cubes',
    'add',
    CubesAdd(id: id, house: bytesOf(house), name: r.name, capacity: Int64(r.beds), gender: houseFor == 0 ? Int64(r.forG) : null),
    what: 'Added the cube ${r.name}',
    local: (l) => l.put('cubes', {'id': id, 'house': bytesOf(house), 'name': r.name, 'capacity': r.beds, 'created': _now(), 'gender': houseFor == 0 ? r.forG : null}),
  );
  done('Cube added.', offline: !s.sync.online);
}

void _editCube(SchoolCtx s, CubeInfo x, String? name, int? beds, int? forG) {
  final houseFor = s.db.value('SELECT gender FROM houses WHERE id = ?', [bytesOf(x.house)]) as int? ?? 0;
  s.sync.act(
    'cubes',
    'edit',
    CubesEdit(id: bytesOf(x.id), name: name == null || name == x.name ? null : name, capacity: beds == null || beds == x.capacity ? null : Int64(beds), gender: forG == null || houseFor != 0 || forG == x.forG ? null : Int64(forG)),
    what: 'Changed the cube ${name ?? x.name}',
    local: (l) => l.put('cubes', {'id': bytesOf(x.id), 'name': name ?? x.name, 'capacity': beds ?? x.capacity, if (forG != null && houseFor == 0) 'gender': forG}),
  );
}

Future<void> editCube(BuildContext context, String cube) async {
  final s = School.of(context);
  final x = cubesOf(s.db, cube: cube).firstOrNull;
  if (x == null) return;
  final houseFor = (s.db.value('SELECT gender FROM houses WHERE id = ?', [bytesOf(x.house)]) as int?) ?? 0;
  final name = TextEditingController(text: x.name);
  final beds = TextEditingController(text: '${x.capacity}');
  var g = x.forG;
  final r = await sheet<(String, int, int)>(
    context,
    title: 'Edit ${x.name}',
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final b = int.tryParse(beds.text.trim());
        final problem = b == null ? null : cubeChangeProblem(s.db, cube, capacity: b, to: houseFor == 0 && g != x.forG ? g : null);
        final dup = name.text.trim() != x.name && s.db.count('SELECT count(*) FROM cubes WHERE house = ? AND name = ?', [bytesOf(x.house), name.text.trim()]) > 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Field(label: 'Name', child: TextField(controller: name, onChanged: (_) => set(() {}), decoration: box())),
            Field(label: 'Beds', hint: 'From 1 to 200', child: TextField(controller: beds, keyboardType: TextInputType.number, onChanged: (_) => set(() {}), decoration: box())),
            if (houseFor == 0) Field(label: 'For', child: _ForPick(value: g, onChanged: (v) => set(() => g = v))),
            if (problem != null || dup) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(dup ? 'This house has a cube with that name.' : problem!, style: Ex.text(size: 13, color: Ex.redInk))),
            SheetButtons(primary: 'Save', onPrimary: problem != null || dup || b == null || b < 1 || b > 200 || name.text.trim().isEmpty ? null : () => Navigator.of(c).pop((name.text.trim(), b, g))),
          ],
        );
      },
    ),
  );
  name.dispose();
  beds.dispose();
  if (r == null) return;
  _editCube(s, x, r.$1, r.$2, r.$3);
  done('Cube saved.', offline: !s.sync.online);
}

// ---- a cube ----

class _Member {
  const _Member(this.id, this.name, this.number, this.klass, this.photo, this.bed, this.joined);
  final String id;
  final String name;
  final int number;
  final String klass;
  final int? photo;
  final List<int> bed;
  final int joined;
}

List<_Member> _membersOf(SchoolCtx s, String cube) => [
  for (final r in s.db.select(
    '''SELECT st.id, st.name, st.number, st.photo, b.id AS bed, b.joined,
         (SELECT s2.name FROM placements pl JOIN streams s2 ON s2.id = pl.stream WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS klass
       FROM beds b JOIN students st ON st.id = b.student WHERE b.cube = ? AND b."left" IS NULL ORDER BY st.name''',
    [bytesOf(cube)],
  ))
    _Member(hexOf(r['id']), r['name'] as String, (r['number'] as int?) ?? 0, (r['klass'] as String?) ?? '', r['photo'] as int?, r['bed'] as List<int>, (r['joined'] as int?) ?? 0),
];

/// One cube: who sleeps there (photo, name, class), and + to add students.
class CubePage extends StatelessWidget {
  const CubePage({super.key, required this.cube});
  final String cube;

  @override
  Widget build(BuildContext context) => SchoolWatch<CubeInfo?>(
    tables: const {'cubes', 'houses', 'beds', 'students'},
    query: (db, s) => cubesOf(db, cube: cube).firstOrNull,
    builder: (context, x) {
      if (x == null) return const DrillPage(title: 'Cube', children: [Note('This cube is not on this device.', tint: Tint.muted)]);
      final can = School.of(context).access;
      final canFill = can.anywhere('beds', 'fill') || can.anywhere('beds', 'place');
      return RecordsFrame(
        title: x.name,
        tabs: (c, s) => [RTab('members', 'Sleepers', add: canFill ? 'Add students' : null, onAdd: canFill ? (c) => addToCube(c, cube) : null)],
        tools: [if (can.anywhere('cubes', 'edit')) Tip(icon: LucideIcons.pencil, label: 'Edit the cube', onPressed: () => editCube(context, cube))],
        numbers: (c, s, open) => [
          Mini(RIcons.bed, Tint.ink, '${x.taken} of ${x.capacity}', 'Sleepers', null),
          Mini(RIcons.house, Tint.muted, x.forG == 0 ? 'Both' : forWord(x.forG), 'For', null),
          Mini(RIcons.bed, _stateTint(x.state), cubeStateWord(x.state), x.houseName, null),
        ],
        body: (c, s, tab) {
          final members = _membersOf(s, cube);
          return [
            ManagedList<_Member>(
              id: 'cube-$cube',
              what: 'students',
              rowsFor: (f) => members,
              keyOf: (m) => m.id,
              actions: [
                if (can.anywhere('beds', 'move'))
                  BulkAction<_Member>(
                    icon: LucideIcons.arrowRightLeft,
                    label: 'Move to another cube',
                    batch: (rows) => _moveMembers(c, rows, x),
                  ),
                if (can.anywhere('beds', 'end'))
                  BulkAction<_Member>(
                    icon: LucideIcons.logOut,
                    label: 'Take out',
                    danger: true,
                    done: 'taken out',
                    ask: BulkAsk(title: 'Take out of ${x.name}', yes: 'Take out', names: (m) => m.name),
                    run: (m) async {
                      _takeOut(s, m.id, m.bed, x.name);
                      return null;
                    },
                  ),
              ],
              empty: Group(
                title: 'Sleepers',
                empty: 'Nobody sleeps here yet.',
                children: const [],
              ),
              builder: (context, rows, sel) => Group(
                title: 'Sleepers',
                count: rows.length,
                children: [
                  for (final m in rows)
                    SelectableItem(
                      id: m.id,
                      item: personItem(kind: PersonKind.student, id: m.id, name: m.name, photo: m.photo, meta: [if (m.klass.isNotEmpty) m.klass, 'Adm ${m.number}'].join(' · ')),
                    ),
                ],
              ),
            ),
          ];
        },
      );
    },
  );
}

void _takeOut(SchoolCtx s, String student, List<int> bed, String cubeName) {
  s.sync.act('beds', 'end', BedsEnd(student: bytesOf(student)), what: 'Took a student out of $cubeName', local: (l) => l.put('beds', {'id': bed, 'left': _now()}));
}

/// Moves the chosen sleepers to a cube picked now (each by the same move a single student has).
Future<String?> _moveMembers(BuildContext context, List<_Member> rows, CubeInfo from) async {
  final s = School.of(context);
  final gendersSql = [for (final m in rows) s.db.value('SELECT gender FROM students WHERE id = ?', [bytesOf(m.id)])];
  final others = [
    for (final c in cubesOf(s.db))
      if (c.id != from.id && c.freeBeds >= rows.length && gendersSql.every((g) => fitsFor(c.forG, g as int))) c,
  ];
  final to = await pickFrom(
    context,
    title: 'Move to which cube',
    empty: 'No other cube has ${rows.length == 1 ? 'a free bed' : 'room for ${rows.length}'} for ${rows.length == 1 ? 'them' : 'all of them'}.',
    items: [for (final c in others) (c.id, '${c.houseName} · ${c.name}', '${c.freeBeds} beds free · ${forWord(c.forG)}')],
  );
  if (to == null) return 'cancelled';
  final target = others.firstWhere((c) => c.id == to);
  final term = currentTerm(s.db);
  if (term == null) return 'add a term first';
  final now = _now();
  // the bed rows shown now carry the ids the school will use, so its answer replaces them and no student is counted twice
  final ids = {for (final m in rows) m.id: newId()};
  s.sync.act(
    'beds',
    'fill',
    BedsFill(
      cube: bytesOf(target.id),
      term: bytesOf(hexOf(term.id)),
      move: true,
      students: [for (final m in rows) BedsFill_StudentsItem(id: ids[m.id]!, student: bytesOf(m.id))],
    ),
    what: 'Moved ${plural(rows.length, 'student')} to ${target.name}',
    local: (l) {
      for (final m in rows) {
        l.put('beds', {'id': m.bed, 'left': now});
        l.put('beds', {'id': ids[m.id], 'student': bytesOf(m.id), 'cube': bytesOf(target.id), 'term': s.db.value('SELECT term FROM beds WHERE id = ?', [m.bed]), 'joined': now, 'user': s.meBytes});
      }
    },
  );
  return null;
}

// ---- adding students to a cube ----

/// The sheet that adds students to a cube: only boarders of the right sex, without a place (or, under Move here, with one elsewhere), up to the
/// beds that are free, with a count "x of y beds". Search narrows the list.
Future<void> addToCube(BuildContext context, String cube) async {
  final s = School.of(context);
  final term = currentTerm(s.db);
  if (term == null) return toast('Add a term first.');
  final x = cubesOf(s.db, cube: cube).firstOrNull;
  if (x == null) return;
  if (x.freeBeds == 0) return toast('${x.name} is full.', bad: true);
  final r = await sheet<({List<Candidate> students, bool move})>(context, title: 'Add to ${x.name}', builder: (c) => _AddToCube(cube: x, canMove: s.access.anywhere('beds', 'move')));
  if (r == null || r.students.isEmpty) return;
  final now = _now();
  final olds = {
    for (final c in r.students)
      if (r.move) c.id: s.db.first('SELECT id, term FROM beds WHERE student = ? AND "left" IS NULL', [bytesOf(c.id)]),
  };
  // the bed rows shown now carry the ids the school will use, so its answer replaces them and no student is counted twice
  final ids = {for (final c in r.students) c.id: newId()};
  s.sync.act(
    'beds',
    'fill',
    BedsFill(cube: bytesOf(cube), term: bytesOf(hexOf(term.id)), move: r.move, students: [for (final c in r.students) BedsFill_StudentsItem(id: ids[c.id]!, student: bytesOf(c.id))]),
    what: '${r.move ? 'Moved' : 'Placed'} ${plural(r.students.length, 'student')} in ${x.name}',
    local: (l) {
      for (final c in r.students) {
        final old = olds[c.id];
        if (old != null) l.put('beds', {'id': old['id'], 'left': now});
        l.put('beds', {'id': ids[c.id], 'student': bytesOf(c.id), 'cube': bytesOf(cube), 'term': old?['term'] ?? (term.id is List<int> ? term.id : bytesOf(hexOf(term.id))), 'joined': now, 'user': s.meBytes});
        l.put('students', {'id': bytesOf(c.id), 'lodging': 1});
      }
    },
  );
  done(r.students.length == 1 ? '${r.students.first.name} added to ${x.name}.' : '${r.students.length} students added to ${x.name}.', offline: !s.sync.online);
}

class _AddToCube extends StatefulWidget {
  const _AddToCube({required this.cube, required this.canMove});
  final CubeInfo cube;
  final bool canMove;
  @override
  State<_AddToCube> createState() => _AddToCubeState();
}

class _AddToCubeState extends State<_AddToCube> {
  String _q = '';
  bool _moving = false;
  final _chosen = <String, Candidate>{};

  /// How many rows are shown: a page at a time, from the whole list of boarders.
  int _shown = pageSize;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final free = widget.cube.freeBeds;
    final list = candidatesFor(s.db, widget.cube, moving: _moving, q: _q, limit: _shown);
    final all = candidateCount(s.db, widget.cube, moving: _moving, q: _q);
    final full = _chosen.length >= free;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.canMove)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 8,
              children: [
                Toggle('Without a place', on: !_moving, onTap: () => setState(() {
                  _moving = false;
                  _shown = pageSize;
                  _chosen.clear();
                })),
                Toggle('Move here', on: _moving, onTap: () => setState(() {
                  _moving = true;
                  _shown = pageSize;
                  _chosen.clear();
                })),
              ],
            ),
          ),
        TextField(decoration: box(hint: 'Name or admission number').copyWith(prefixIcon: const Icon(Icons.search)), onChanged: (v) => setState(() {
          _q = v;
          _shown = pageSize;
        })),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text('${_chosen.length} of $free ${free == 1 ? 'bed' : 'beds'}', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: full ? Ex.redInk : kMuted)),
        ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              _q.isNotEmpty
                  ? 'No student matches.'
                  : _moving
                  ? 'Nobody else sleeps in a cube for ${forSentence(widget.cube.forG)}.'
                  : 'Every boarder for ${forSentence(widget.cube.forG)} has a place already.',
              style: Ex.text(size: 14, color: kMuted),
            ),
          ),
        for (final c in list)
          () {
            final on = _chosen.containsKey(c.id);
            final blocked = !on && full;
            return Opacity(
              opacity: blocked ? 0.45 : 1,
              child: Material(
                color: on ? Tint.teal.bg : Colors.transparent,
                child: InkWell(
                  onTap: blocked ? null : () => setState(() => on ? _chosen.remove(c.id) : _chosen[c.id] = c),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Row(
                      children: [
                        PersonPhoto(kind: PersonKind.student, id: c.id, name: c.name, stamp: c.photo, size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: Ex.text(size: 15, weight: FontWeight.w600)),
                              Text([if (c.klass.isNotEmpty) c.klass, if (c.from != null) 'now in ${c.from}' else 'Adm ${c.number}'].join(' · '), style: Ex.text(size: 13, color: kMuted)),
                            ],
                          ),
                        ),
                        Semantics(
                          checked: on,
                          label: on ? 'Chosen' : 'Choose',
                          child: Icon(on ? LucideIcons.circleCheck : LucideIcons.circle, size: 22, color: on ? Ex.tealInk : Ex.faint),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }(),
        if (all > list.length) ShowMore(shown: list.length, label: 'Show more · ${all - list.length} left', onPressed: () => setState(() => _shown += pageSize)),
        SheetButtons(
          primary: _chosen.isEmpty ? 'Add' : 'Add ${_chosen.length}',
          onPrimary: _chosen.isEmpty ? null : () => Navigator.of(context).pop((students: _chosen.values.toList(), move: _moving)),
        ),
      ],
    );
  }
}

/// Places one student (from their own page): the cubes they can go into, then the same action as a cube's + does.
Future<void> placeStudent(BuildContext context, String student, String name) async {
  final s = School.of(context);
  final term = currentTerm(s.db);
  if (term == null) return toast('Add a term first.');
  final g = s.db.value('SELECT gender FROM students WHERE id = ?', [bytesOf(student)]) as int?;
  final ok = [for (final c in cubesOf(s.db)) if (c.freeBeds > 0 && fitsFor(c.forG, g ?? 0)) c];
  final c = await pickFrom(
    context,
    title: 'Place $name',
    empty: 'No cube with a free bed for ${g == 1 ? 'a girl' : 'a boy'}.',
    items: [for (final x in ok) (x.id, '${x.houseName} · ${x.name}', '${x.freeBeds} beds free')],
  );
  if (c == null) return;
  final id = newId();
  s.sync.act(
    'beds',
    'place',
    BedsPlace(id: id, student: bytesOf(student), cube: bytesOf(c), term: bytesOf(hexOf(term.id))),
    what: 'Placed $name',
    local: (l) {
      l.put('beds', {'id': id, 'student': bytesOf(student), 'cube': bytesOf(c), 'term': bytesOf(hexOf(term.id)), 'joined': _now(), 'user': s.meBytes});
      l.put('students', {'id': bytesOf(student), 'lodging': 1});
    },
  );
  done('Placed $name.', offline: !s.sync.online);
}

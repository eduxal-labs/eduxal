// Records > Boarding: houses and their staff, cubes, who sleeps where this term, roll call and leave-outs.
// Only shown while the school's boarding setting is on. Turning it off hides all of this and deletes nothing.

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

int _now() => DateTime.now().millisecondsSinceEpoch;

List<Widget> boardingChildren(BuildContext context, SchoolCtx s) {
  final houses = s.db.select('SELECT * FROM houses ORDER BY name');
  if (houses.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.house,
        title: 'No houses yet',
        body: 'Add a house, then its cubes. A house can be for boys, for girls or mixed.',
        addIcon: Icons.add,
        addLabel: 'Add a house',
        onAdd: s.access.anywhere('houses', 'add') ? () => addHouse(context) : null,
        make: const Make('boarding'),
      ),
    ];
  }
  final out = s.db.select('SELECT l.*, st.name FROM leaves l JOIN students st ON st.id = l.student WHERE l.back IS NULL ORDER BY l.out');
  return [
    Group(
      title: 'Out of school',
      empty: 'Everyone is in.',
      children: [
        for (final l in out)
          Item(
            icon: RIcons.out,
            title: l['name'] as String,
            meta: '${l['reason']} · left ${when(l['out'] as int?)}${l['expected'] == null ? '' : ' · back by ${dayLabel(l['expected'] as int)}'} · allowed by ${userName(s.db, l['allowed'])}',
            action: s.access.anywhere('leaves', 'back') ? 'Back' : null,
            onAction: () => cameBack(context, l),
          ),
      ],
    ),
    for (final h in houses)
      Group(
        title: '${h['name']} · ${houseGenders[(h['gender'] as int).clamp(0, 2)]}',
        empty: 'No cubes yet.',
        trailing: s.access.anywhere('cubes', 'add') ? TextButton(onPressed: () => addCube(context, h), child: const Text('Cube')) : null,
        children: [
          for (final c in s.db.select('SELECT * FROM cubes WHERE house = ? ORDER BY name', [h['id']]))
            Item(
              icon: RIcons.bed,
              title: c['name'] as String,
              meta: _sleepers(s, c),
              right: '${occupants(s.db, c['id'])} of ${c['capacity']}',
              rightTint: occupants(s.db, c['id']) >= (c['capacity'] as int) ? Tint.red : Tint.muted,
              onTap: () => cubeActions(context, c, h),
            ),
        ],
      ),
    Group(
      title: 'Roll call',
      children: [
        if (s.access.anywhere('rolls', 'mark')) Item(icon: RIcons.list, title: 'Call the roll', meta: 'Evening, morning or night', onTap: () => rollCall(context)),
        if (s.access.anywhere('leaves', 'out')) Item(icon: RIcons.out, title: 'Send a student out', meta: 'Who allowed it, and when they come back', onTap: () => sendOut(context)),
        if (s.access.anywhere('beds', 'place')) Item(icon: RIcons.bed, title: 'Place a student', meta: 'In a cube for this term', onTap: () => place(context)),
        if (s.access.anywhere('houses', 'add')) Item(icon: Icons.add, title: 'Add a house', onTap: () => addHouse(context)),
      ],
    ),
  ];
}

String _sleepers(SchoolCtx s, Map<String, Object?> cube) =>
    s.db.select('SELECT st.name FROM beds b JOIN students st ON st.id = b.student WHERE b.cube = ? AND b."left" IS NULL ORDER BY st.name', [cube['id']]).map((r) => r['name']).join(', ');

Future<void> addHouse(BuildContext context) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'New house',
    fields: [const Ask('name', 'Name'), Ask('gender', 'For', options: [for (var i = 0; i < houseGenders.length; i++) ('$i', houseGenders[i])])],
    action: 'Add',
  );
  if (r == null) return;
  final id = newId(), g = int.parse(r['gender']!);
  s.sync.act('houses', 'add', HousesAdd(id: id, name: r['name'], gender: Int64(g)), what: 'Added the house ${r['name']}', local: (l) => l.put('houses', {'id': id, 'name': r['name'], 'gender': g, 'created': _now()}));
  done('House added.', offline: !s.sync.online);
}

Future<void> addCube(BuildContext context, Map<String, Object?> house) async {
  final s = School.of(context);
  final r = await askSheet(context, title: 'New cube in ${house['name']}', fields: const [Ask('name', 'Name'), Ask('capacity', 'Beds', number: true, initial: '4')], action: 'Add');
  if (r == null) return;
  final id = newId(), cap = int.parse(r['capacity']!);
  s.sync.act('cubes', 'add', CubesAdd(id: id, house: house['id'] as List<int>, name: r['name'], capacity: Int64(cap)), what: 'Added the cube ${r['name']}', local: (l) => l.put('cubes', {'id': id, 'house': house['id'], 'name': r['name'], 'capacity': cap, 'created': _now()}));
  done('Cube added.', offline: !s.sync.online);
}

Future<void> cubeActions(BuildContext context, Map<String, Object?> cube, Map<String, Object?> house) async {
  final s = School.of(context);
  final a = await pickAction(context, title: '${house['name']} · ${cube['name']}', note: _sleepers(s, cube).isEmpty ? 'Empty.' : _sleepers(s, cube), actions: [
    if (s.access.anywhere('beds', 'place')) ('place', 'Place'),
    if (s.access.anywhere('beds', 'move')) ('move', 'Move here'),
    if (s.access.anywhere('beds', 'end')) ('end', 'Take out'),
  ]);
  if (a == null || !context.mounted) return;
  if (a == 'place') return place(context, cube: cube);
  if (a == 'move') return moveHere(context, cube);
  final here = s.db.select('SELECT st.id, st.name FROM beds b JOIN students st ON st.id = b.student WHERE b.cube = ? AND b."left" IS NULL ORDER BY st.name', [cube['id']]);
  final who = await pickFrom(context, title: 'Take out of ${cube['name']}', items: [for (final x in here) (hexOf(x['id']), x['name'] as String, null)]);
  if (who == null) return;
  final bed = s.db.first('SELECT id FROM beds WHERE student = ? AND "left" IS NULL', [bytesOf(who)]);
  s.sync.act('beds', 'end', BedsEnd(student: bytesOf(who)), what: 'Took a student out of ${cube['name']}', local: (l) {
    if (bed != null) l.put('beds', {'id': bed['id'], 'left': _now()});
  });
  done('Done.', offline: !s.sync.online);
}

Future<void> place(BuildContext context, {Map<String, Object?>? cube}) async {
  final s = School.of(context);
  final term = currentTerm(s.db);
  if (term == null) return toast('Add a term first.');
  final hit = await pickStudent(context);
  if (hit == null || !context.mounted) return;
  if (s.db.count('SELECT count(*) FROM beds WHERE student = ? AND "left" IS NULL', [bytesOf(hit.id)]) > 0) return toast('${hit.name} already has a place. Use Move.');
  final c = cube == null ? await _pickCube(context, s, hit.id) : hexOf(cube['id']);
  if (c == null) return;
  final id = newId();
  s.sync.act('beds', 'place', BedsPlace(id: id, student: bytesOf(hit.id), cube: bytesOf(c), term: term.id is List<int> ? term.id as List<int> : bytesOf(hexOf(term.id))), what: 'Placed ${hit.name}', local: (l) => l.put('beds', {'id': id, 'student': bytesOf(hit.id), 'cube': bytesOf(c), 'term': term.id, 'joined': _now(), 'user': s.meBytes}));
  done('Placed ${hit.name}.', offline: !s.sync.online);
}

/// A cube this student can go into: the house's rule and the beds left decide.
Future<String?> _pickCube(BuildContext context, SchoolCtx s, String student) {
  final gender = s.db.value('SELECT gender FROM students WHERE id = ?', [bytesOf(student)]) as int?;
  final rows = s.db.select('SELECT c.*, h.name AS hname, h.gender AS hgender FROM cubes c JOIN houses h ON h.id = c.house ORDER BY h.name, c.name');
  final ok = [
    for (final c in rows)
      if (((c['hgender'] as int) == 0 || (c['hgender'] as int) - 1 == gender) && occupants(s.db, c['id']) < (c['capacity'] as int)) c,
  ];
  return pickFrom(context, title: 'Which cube', empty: 'No cube with a free bed for this student.', items: [for (final c in ok) (hexOf(c['id']), '${c['hname']} · ${c['name']}', '${(c['capacity'] as int) - occupants(s.db, c['id'])} beds free')]);
}

Future<void> moveHere(BuildContext context, Map<String, Object?> cube) async {
  final s = School.of(context);
  final hit = await pickStudent(context, title: 'Who moves here');
  if (hit == null) return;
  final old = s.db.first('SELECT * FROM beds WHERE student = ? AND "left" IS NULL', [bytesOf(hit.id)]);
  if (old == null) return toast('${hit.name} has no place yet. Use Place.');
  final id = newId(), now = _now();
  s.sync.act('beds', 'move', BedsMove(id: id, student: bytesOf(hit.id), cube: cube['id'] as List<int>), what: 'Moved ${hit.name} to ${cube['name']}', local: (l) {
    l.put('beds', {'id': old['id'], 'left': now});
    l.put('beds', {'id': id, 'student': bytesOf(hit.id), 'cube': cube['id'], 'term': old['term'], 'joined': now, 'user': s.meBytes});
  });
  done('Moved.', offline: !s.sync.online);
}

Future<void> rollCall(BuildContext context) async {
  final s = School.of(context);
  final round = await pickAction(context, title: 'Roll call', actions: const [('0', 'Evening'), ('1', 'Morning'), ('2', 'Night')]);
  if (round == null || !context.mounted) return;
  final kids = s.db.select('SELECT st.id, st.name FROM beds b JOIN students st ON st.id = b.student WHERE b."left" IS NULL ORDER BY st.name');
  if (kids.isEmpty) return toast('Nobody is placed in a cube yet.');
  final absent = await sheet<Set<String>>(context, title: 'Who is missing', builder: (c) => _AbsentPicker(kids: kids));
  if (absent == null) return;
  final today = dayStart(_now());
  s.sync.act(
    'rolls',
    'mark',
    RollsMark(day: Int64(today), round: Int64(int.parse(round)), marks: [for (final k in kids) RollsMark_MarksItem(student: k['id'] as List<int>, present: !absent.contains(hexOf(k['id'])))]),
    what: 'Called the roll',
    local: (l) {
      for (final k in kids) {
        l.put('rolls', {'student': k['id'], 'day': today, 'round': int.parse(round), 'present': absent.contains(hexOf(k['id'])) ? 0 : 1, 'user': s.meBytes, 'updated': _now()});
      }
    },
  );
  done('Roll saved. ${absent.length} missing.', offline: !s.sync.online);
}

class _AbsentPicker extends StatefulWidget {
  const _AbsentPicker({required this.kids});
  final List<Map<String, Object?>> kids;
  @override
  State<_AbsentPicker> createState() => _AbsentPickerState();
}

class _AbsentPickerState extends State<_AbsentPicker> {
  final gone = <String>{};
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final k in widget.kids)
        Choice(title: k['name'] as String, meta: gone.contains(hexOf(k['id'])) ? 'Missing' : 'Here', check: true, selected: gone.contains(hexOf(k['id'])), onTap: () => setState(() => gone.contains(hexOf(k['id'])) ? gone.remove(hexOf(k['id'])) : gone.add(hexOf(k['id'])))),
      SheetButtons(primary: 'Save', onPrimary: () => Navigator.of(context).pop(gone)),
    ],
  );
}

Future<void> sendOut(BuildContext context) async {
  final s = School.of(context);
  final hit = await pickStudent(context, title: 'Who is going out');
  if (hit == null || !context.mounted) return;
  final r = await askSheet(context, title: 'Leave-out for ${hit.name}', fields: const [Ask('reason', 'Why', lines: 2), Ask('days', 'Back in (days)', number: true, optional: true)], action: 'Send');
  if (r == null) return;
  final id = newId(), now = _now(), back = r['days']!.isEmpty ? null : now + int.parse(r['days']!) * day;
  s.sync.act('leaves', 'out', LeavesOut(id: id, student: bytesOf(hit.id), reason: r['reason'], expected: back == null ? null : Int64(back)), what: '${hit.name} went out', local: (l) => l.put('leaves', {'id': id, 'student': bytesOf(hit.id), 'out': now, 'expected': back, 'reason': r['reason'], 'allowed': s.meBytes, 'user': s.meBytes}));
  done('Recorded. You allowed it.', offline: !s.sync.online);
}

Future<void> cameBack(BuildContext context, Map<String, Object?> leave) async {
  final s = School.of(context);
  s.sync.act('leaves', 'back', LeavesBack(id: leave['id'] as List<int>), what: '${leave['name']} came back', local: (l) => l.put('leaves', {'id': leave['id'], 'back': _now()}));
  done('Back in.', offline: !s.sync.online);
}

/// A student's cube this term and their past places (their own page, and their guardian's).
Widget studentCube(BuildContext context, String student) => SchoolWatch<List<Map<String, Object?>>>(
  tables: const {'beds', 'cubes', 'houses', 'keeping'},
  query: (db, s) => boardingOn(db)
      ? db.select('SELECT b.*, c.name AS cname, h.name AS hname FROM beds b JOIN cubes c ON c.id = b.cube JOIN houses h ON h.id = c.house WHERE b.student = ? ORDER BY b.joined DESC', [bytesOf(student)])
      : const [],
  builder: (context, rows) => rows.isEmpty
      ? const SizedBox.shrink()
      : Group(
          title: 'Boarding',
          children: [
            for (final b in rows)
              Item(
                icon: RIcons.bed,
                title: '${b['hname']} · ${b['cname']}',
                meta: b['left'] == null ? 'Since ${dayLabel(b['joined'] as int)}' : '${dayLabel(b['joined'] as int)} to ${dayLabel(b['left'] as int)}',
                tag: b['left'] == null ? 'Now' : null,
              ),
          ],
        ),
);

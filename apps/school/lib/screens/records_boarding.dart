// Boarding: houses, each with its cubes and who sleeps where this term; roll call and leave-outs.
// Only shown while the school's boarding setting is on. Turning it off hides all of this and deletes nothing.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'home_board.dart' show Mini;
import 'records.dart';
import 'records_data.dart';
import 'records_stock.dart' show addItem, stockGroups;
import 'records_kit.dart';
import 'records_words.dart';
import 'boarding_house.dart';
import 'boarding_data.dart';
import '../ui/filters.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

class BoardingPage extends StatelessWidget {
  const BoardingPage({super.key});
  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Boarding',
    area: 'boarding',
    tabs: (c, s) => [
      RTab('houses', 'Houses', add: s.access.anywhere('houses', 'add') && s.db.count('SELECT count(*) FROM houses') > 0 ? 'Add a house' : null, onAdd: s.access.anywhere('houses', 'add') ? (c) => addHouse(c) : null, make: const Make('boarding')),
      RTab('roll', 'Roll', add: s.access.anywhere('rolls', 'mark') ? 'Call the roll' : null, onAdd: s.access.anywhere('rolls', 'mark') ? (c) => rollCall(c) : null, make: const Make('rolls')),
      RTab('leave', 'Leave', add: s.access.anywhere('leaves', 'out') ? 'Send a student out' : null, onAdd: s.access.anywhere('leaves', 'out') ? (c) => sendOut(c) : null),
      if (storesOf(s.db, const [kindBoarding]).isNotEmpty) RTab('stock', 'Stock', add: s.access.anywhere('stock', 'add') ? 'Add an item' : null, onAdd: s.access.anywhere('stock', 'add') ? (c) => addItem(c, kinds: const [kindBoarding]) : null, make: const Make('stock')),
    ],
    numbers: (c, s, open) {
      final noBed = boardersWithoutBed(s.db), beds = bedCount(s.db), out = s.db.count('SELECT count(*) FROM leaves WHERE back IS NULL'), roll = rollToday(s.db, DateTime.now().millisecondsSinceEpoch);
      return [
        Mini(RIcons.bed, Tint.ink, beds.beds == 0 ? '0' : '${beds.taken} of ${beds.beds}', 'Beds taken', () => open('houses')),
        Mini(RIcons.out, out > 0 ? Tint.amber : Tint.muted, out == 0 ? 'None' : '$out', 'Out of school', () => open('leave')),
        if (noBed > 0) Mini(RIcons.bed, Tint.amber, '$noBed', 'Boarders with no bed', () => noBedList(c, s)),
        Mini(RIcons.list, roll != null && roll.missing > 0 ? Tint.red : Tint.ink, roll == null ? 'Not called' : (roll.missing == 0 ? 'All here' : '${roll.missing} missing'), 'Roll today', () => open('roll')),
      ];
    },
    body: (c, s, tab) => switch (tab) {
      'roll' => rollList(c, s),
      'leave' => leaveList(c, s),
      'stock' => stockGroups(c, s, const [kindBoarding]),
      _ => housesList(c, s),
    },
  );
}

/// The roll calls: today's rounds, and the days before.
List<Widget> rollList(BuildContext context, SchoolCtx s) {
  final rows = s.db.select('SELECT day, round, sum(present) AS here, count(*) AS total FROM rolls GROUP BY day, round ORDER BY day DESC, round DESC LIMIT 21');
  const rounds = ['Evening', 'Morning', 'Night'];
  final today = dayStart(DateTime.now().millisecondsSinceEpoch);
  return [
    Group(
      title: 'Roll call',
      empty: 'No roll has been called yet.',
      children: [
        for (final r in rows)
          Item(
            icon: RIcons.list,
            tint: (r['here'] as int) < (r['total'] as int) ? Tint.amber : Tint.teal,
            title: '${rounds[(r['round'] as int).clamp(0, 2)]} · ${r['day'] == today ? 'today' : dayLabel(r['day'] as int)}',
            meta: (r['here'] as int) == (r['total'] as int) ? 'Everyone was here' : '${(r['total'] as int) - (r['here'] as int)} missing of ${r['total']}',
          ),
      ],
    ),
  ];
}

/// Students out of school now, and who came back lately.
List<Widget> leaveList(BuildContext context, SchoolCtx s) {
  final out = s.db.select('SELECT l.*, st.name FROM leaves l JOIN students st ON st.id = l.student WHERE l.back IS NULL ORDER BY l.out');
  final back = s.db.select('SELECT l.*, st.name FROM leaves l JOIN students st ON st.id = l.student WHERE l.back IS NOT NULL ORDER BY l.back DESC LIMIT 10');
  final now = _now();
  return [
    ManagedList<Map<String, Object?>>(
      id: 'leaves',
      what: 'leave-outs',
      specs: [
        const FilterSpec('late', 'Back by', [('late', 'Past the day they should be back'), ('ontime', 'Not yet due')]),
        FilterSpec('reason', 'Why', [for (final w in used(s.db, 'leaves', 'reason')) (w, w)]),
      ],
      rowsFor: (f) => [
        for (final l in out)
          if ((f['late'] == null || (f['late'] == 'late') == (l['expected'] != null && (l['expected'] as int) < now)) && (f['reason'] == null || l['reason'] == f['reason'])) l,
      ],
      keyOf: (l) => hexOf(l['id']),
      actions: [
        if (s.access.anywhere('leaves', 'back'))
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.logIn,
            label: 'Back in',
            done: 'back in',
            run: (l) async {
              cameBackNow(s, l);
              return null;
            },
          ),
      ],
      builder: (context, rows, sel) => Group(
        title: 'Out of school',
        empty: 'Everyone is in.',
        children: [
          for (final l in rows)
            SelectableItem(
              id: hexOf(l['id']),
              item: Item(
                icon: RIcons.out,
                leading: studentFace(l['student'], l['name']),
                title: l['name'] as String,
                meta: '${l['reason']} · left ${when(l['out'] as int?)}${l['expected'] == null ? '' : ' · back by ${dayLabel(l['expected'] as int)}'} · allowed by ${userName(s.db, l['allowed'])}',
                action: s.access.anywhere('leaves', 'back') ? 'Back' : null,
                onAction: () => cameBack(context, l),
              ),
            ),
        ],
      ),
    ),
    if (back.isNotEmpty)
      Group(
        title: 'Back lately',
        children: [for (final l in back) Item(icon: RIcons.out, leading: studentFace(l['student'], l['name']), tint: Tint.muted, title: l['name'] as String, meta: '${l['reason']} · back ${when(l['back'] as int?)}')],
      ),
  ];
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
  final hit = await pickStudent(context, title: 'Who is going out', only: 'EXISTS (SELECT 1 FROM beds bd WHERE bd.student = st.id AND bd."left" IS NULL)');
  if (hit == null || !context.mounted) return;
  final r = await askSheet(context, title: 'Leave-out for ${hit.name}', fields: [Ask('reason', 'Why', words: leaveReasons, used: used(s.db, 'leaves', 'reason')), Ask('back', 'Back by', date: true, optional: true)], action: 'Send');
  if (r == null) return;
  final id = newId(), now = _now(), back = r['back']!.isEmpty ? null : DateTime.parse('${r['back']}T00:00:00Z').millisecondsSinceEpoch;
  s.sync.act('leaves', 'out', LeavesOut(id: id, student: bytesOf(hit.id), reason: r['reason'], expected: back == null ? null : Int64(back)), what: '${hit.name} went out', local: (l) => l.put('leaves', {'id': id, 'student': bytesOf(hit.id), 'out': now, 'expected': back, 'reason': r['reason'], 'allowed': s.meBytes, 'user': s.meBytes}));
  done('Recorded. You allowed it.', offline: !s.sync.online);
}

/// leaves.back with its local change.
void cameBackNow(SchoolCtx s, Map<String, Object?> leave) => s.sync.act('leaves', 'back', LeavesBack(id: leave['id'] as List<int>), what: '${leave['name']} came back', local: (l) => l.put('leaves', {'id': leave['id'], 'back': _now()}));

Future<void> cameBack(BuildContext context, Map<String, Object?> leave) async {
  final s = School.of(context);
  cameBackNow(s, leave);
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

/// The students' list with its filters on "Boarders with no bed": who still needs a place.
void noBedList(BuildContext context, SchoolCtx s) {
  final f = FilterState.of('students');
  f.set('lodging', 'boarder');
  f.set('bed', 'none');
  s.openSection('people.students');
}

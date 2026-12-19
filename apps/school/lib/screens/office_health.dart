// Office > Health: who is in the sick bay now (each gets an outcome: back to class, keep resting,
// send home), visits this week, and standing conditions (critical ones first). Logging a visit is a
// form page. Guardians see visits for their own child.
//
// visits.outcome: 0 back to class · 1 sent home · 2 hospital · 3 resting in the sick bay (still
// open). Never null.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_b_common.dart';

abstract final class Outcome {
  static const back = 0;
  static const home = 1;
  static const hospital = 2;
  static const resting = 3;
}

String outcomeWord(Object? o) => switch (o) {
  Outcome.back => 'back to class',
  Outcome.home => 'sent home',
  Outcome.hospital => 'taken to hospital',
  _ => 'resting in the sick bay',
};

const _conditionKinds = ['Allergy', 'Condition', 'Medication', 'Disability'];
const _severity = ['Mild', 'Moderate', 'Critical'];

const _visitSql = '''SELECT v.*, st.name AS sname FROM visits v JOIN students st ON st.id = v.student''';

class HealthArea extends StatelessWidget {
  const HealthArea({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final week = DateTime.now().millisecondsSinceEpoch - 7 * 86400000;
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, int)>(
      tables: const {'visits', 'conditions', 'students', 'placements'},
      query: (db, s) => (
        db.select('$_visitSql WHERE v.outcome = ? ORDER BY v.time', [Outcome.resting]),
        db.select('$_visitSql WHERE v.outcome != ? AND v.time > ? ORDER BY v.time DESC', [Outcome.resting, week]),
        db.select('SELECT c.*, st.name AS sname FROM conditions c JOIN students st ON st.id = c.student ORDER BY c.severity DESC, st.name'),
        db.count('SELECT count(*) FROM visits WHERE time > ?', [week]),
      ),
      builder: (context, v) {
        final (inBay, recent, conditions, weekCount) = v;
        final wide = isWide(context);
        final critical = conditions.where((c) => c['severity'] == 2).toList();
        final canLog = s.access.anywhere('visits', 'log');
        final criticalGroup = Narrow(
          child: Group(title: 'Critical conditions', top: wide ? 0 : 22, empty: 'None recorded.', children: [for (final c in critical) _condition(context, c)]),
        );
        return AreaPage(
          title: 'Health',
          subtitle: 'Sick bay and conditions',
          action: canLog ? 'Log a visit' : null,
          onAction: () => go(context, const VisitPage()),
          rail: [criticalGroup],
          children: [
            const SizedBox(height: 10),
            Tiles([
              TileData('In the sick bay', '${inBay.length}', note: 'Right now', tint: inBay.isEmpty ? Tint.teal : Tint.red),
              TileData('Visits this week', '$weekCount'),
              TileData('Critical conditions', '${critical.length}', note: 'Across the school'),
            ]),
            Group(
              title: 'In the sick bay now',
              empty: 'Nobody is in the sick bay.',
              children: [
                for (var i = 0; i < inBay.length; i++)
                  Item(
                    icon: Icons.local_hospital_outlined,
                    tint: i == 0 ? Tint.red : Tint.amber,
                    title: (inBay[i]['sname'] as String?) ?? '',
                    meta: [
                      studentClass(s.db, inBay[i]['student']),
                      inBay[i]['complaint'],
                      'since ${time(inBay[i]['time'] as int?)}',
                    ].where((x) => x != null && '$x'.isNotEmpty).join(' · '),
                    action: 'Outcome',
                    primary: i == 0,
                    onTap: () => openOutcome(context, hexOf(inBay[i]['id'])),
                  ),
              ],
            ),
            Group(
              title: 'Visits this week',
              children: [
                for (final x in recent)
                  Item(
                    icon: Icons.medical_services_outlined,
                    tint: x['outcome'] == Outcome.back ? Tint.muted : Tint.amber,
                    title: (x['sname'] as String?) ?? '',
                    meta: '${x['complaint']} · ${outcomeWord(x['outcome'])}${x['notified'] != null ? ' · guardians told' : ''}',
                    right: shortDate(x['time'] as int?),
                  ),
              ],
            ),
            Group(title: 'All conditions', children: [for (final c in conditions.where((c) => c['severity'] != 2)) _condition(context, c)]),
          ],
        );
      },
    );
  }

  Widget _condition(BuildContext context, Map<String, Object?> c) {
    final s = School.of(context);
    final sev = ((c['severity'] as int?) ?? 0).clamp(0, 2);
    return Item(
      icon: sev == 2 ? Icons.warning_amber_rounded : Icons.healing_outlined,
      tint: sev == 2
          ? Tint.red
          : sev == 1
          ? Tint.amber
          : Tint.muted,
      title: (c['sname'] as String?) ?? '',
      meta: [studentClass(s.db, c['student']), '${c['name']}'.toLowerCase(), if ((c['notes'] as String?)?.isNotEmpty == true) c['notes']].join(' · '),
      tag: isWide(context) ? null : _severity[sev],
      tagTint: sev == 2 ? Tint.red : Tint.muted,
      right: isWide(context) ? '${_conditionKinds[((c['kind'] as int?) ?? 0).clamp(0, 3)]} · ${_severity[sev].toLowerCase()}' : null,
    );
  }
}

/// Sick-bay outcome: back to class (closes the visit), keep resting, or send home (guardians are
/// told now, so it asks first). What was given can be noted at the same time.
Future<void> openOutcome(BuildContext context, String visit) {
  final s = School.of(context);
  final v = s.db.first('$_visitSql WHERE v.id = ?', [bytesOf(visit)]);
  if (v == null) return Future.value();
  return sheet<void>(
    context,
    title: '${v['sname']} · sick bay',
    builder: (c) => _OutcomeSheet(visit: v),
  );
}

class _OutcomeSheet extends StatefulWidget {
  const _OutcomeSheet({required this.visit});
  final Map<String, Object?> visit;
  @override
  State<_OutcomeSheet> createState() => _OutcomeSheetState();
}

class _OutcomeSheetState extends State<_OutcomeSheet> {
  int pick = Outcome.back;
  late final given = TextEditingController(text: (widget.visit['treatment'] as String?) ?? '');

  @override
  void dispose() {
    given.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = School.of(context);
    final v = widget.visit;
    final name = (v['sname'] as String?) ?? 'the student';
    final nav = Navigator.of(context);
    final treatment = given.text.trim();
    final changed = treatment != ((v['treatment'] as String?) ?? '');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (pick == Outcome.home) {
      final ok = await confirm(context, title: 'Send $name home?', body: 'Guardians are told now and the register shows sick for today.', yes: 'Send home');
      if (!ok) return;
      if (changed) {
        s.sync.act(
          'visits',
          'edit',
          VisitsEdit(id: v['id'] as List<int>, treatment: treatment),
          what: 'Noted what $name was given',
          local: (l) => upd(l, s.db, 'visits', {'id': v['id'], 'treatment': treatment, 'updated': now}),
        );
      }
      s.sync.act(
        'visits',
        'home',
        VisitsHome(id: v['id'] as List<int>),
        what: 'Sent $name home',
        local: (l) => upd(l, s.db, 'visits', {'id': v['id'], 'outcome': Outcome.home, 'notified': now, 'updated': now}),
      );
      nav.pop();
      done('$name is going home. Guardians are being told.', offline: !s.sync.online);
      return;
    }
    if (pick == Outcome.back || changed) {
      s.sync.act(
        'visits',
        'edit',
        VisitsEdit(id: v['id'] as List<int>, treatment: changed ? treatment : null, outcome: pick == Outcome.back ? Int64(Outcome.back) : null),
        what: pick == Outcome.back ? 'Sent $name back to class' : 'Noted what $name was given',
        local: (l) => upd(l, s.db, 'visits', {'id': v['id'], if (changed) 'treatment': treatment, 'outcome': pick, 'updated': now}),
      );
    }
    nav.pop();
    done(pick == Outcome.back ? '$name is back in class.' : '$name stays on your sick-bay list.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.visit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Complaint', '${v['complaint']} · since ${time(v['time'] as int?)}'),
        Field(
          label: 'Given',
          child: TextField(
            controller: given,
            decoration: box(hint: 'For example: paracetamol 250 mg at 10:10'),
          ),
        ),
        const SubTitle('Outcome', top: 0),
        Choice(title: 'Back to class', meta: 'Closes the visit', selected: pick == Outcome.back, onTap: () => setState(() => pick = Outcome.back)),
        Choice(title: 'Keep resting', meta: 'Stays on your list', selected: pick == Outcome.resting, onTap: () => setState(() => pick = Outcome.resting)),
        Choice(title: 'Send home', meta: 'Guardians are told now and the register shows sick', selected: pick == Outcome.home, onTap: () => setState(() => pick = Outcome.home)),
        SheetButtons(primary: 'Save outcome', onPrimary: _save),
      ],
    );
  }
}

/// Log a sick-bay visit.
class VisitPage extends StatefulWidget {
  const VisitPage({super.key});
  @override
  State<VisitPage> createState() => _VisitPageState();
}

class _VisitPageState extends State<VisitPage> {
  StudentHit? student;
  final complaint = TextEditingController();
  final treatment = TextEditingController();
  DateTime at = DateTime.now();
  bool resting = true;
  bool saved = false;

  @override
  void dispose() {
    complaint.dispose();
    treatment.dispose();
    super.dispose();
  }

  bool get dirty => !saved && (student != null || complaint.text.isNotEmpty || treatment.text.isNotEmpty);
  bool get ok => student != null && complaint.text.trim().isNotEmpty;

  void _save() {
    final s = School.of(context);
    final st = student!;
    final id = newId();
    final t = at.millisecondsSinceEpoch;
    final outcome = resting ? Outcome.resting : Outcome.back;
    final tr = treatment.text.trim();
    s.sync.act(
      'visits',
      'log',
      VisitsLog(id: id, student: bytesOf(st.id), complaint: complaint.text.trim(), treatment: tr.isEmpty ? null : tr, outcome: Int64(outcome), time: Int64(t)),
      what: 'Logged a sick-bay visit for ${st.name}',
      local: (l) => l.put('visits', {
        'id': id,
        'student': bytesOf(st.id),
        'complaint': complaint.text.trim(),
        'treatment': tr.isEmpty ? null : tr,
        'outcome': outcome,
        'staff': s.meBytes,
        'time': t,
        'updated': DateTime.now().millisecondsSinceEpoch,
      }),
    );
    setState(() => saved = true);
    final first = st.name.split(' ').first;
    done(resting ? 'Visit saved. $first is on your sick-bay list.' : 'Visit saved. $first went back to class.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  Future<void> _time() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(at));
    if (t != null) setState(() => at = DateTime(at.year, at.month, at.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final known = student == null ? const <Map<String, Object?>>[] : s.db.select('SELECT * FROM conditions WHERE student = ? ORDER BY severity DESC', [bytesOf(student!.id)]);
    final visits = student == null
        ? 0
        : s.db.count('SELECT count(*) FROM visits WHERE student = ? AND time > ?', [bytesOf(student!.id), DateTime.now().millisecondsSinceEpoch - 30 * 86400000]);
    return LeaveGuard(
      dirty: dirty,
      child: DrillPage(
        title: 'Log a sick-bay visit',
        subtitle: 'Guardians see visits for their own child',
        action: 'Save visit',
        onAction: ok ? _save : null,
        rail: [
          if (student != null)
            Narrow(
              child: Group(
                title: 'Known about ${student!.name.split(' ').first}',
                top: isWide(context) ? 0 : 22,
                children: [
                  if (known.isEmpty) const Item(icon: Icons.check, tint: Tint.teal, title: 'No conditions recorded', meta: 'Nothing critical'),
                  for (final c in known)
                    Item(
                      icon: c['severity'] == 2 ? Icons.warning_amber_rounded : Icons.healing_outlined,
                      tint: c['severity'] == 2 ? Tint.red : Tint.amber,
                      title: (c['name'] as String?) ?? '',
                      meta: [_severity[((c['severity'] as int?) ?? 0).clamp(0, 2)], if ((c['notes'] as String?)?.isNotEmpty == true) c['notes']].join(' · '),
                    ),
                  Item(icon: Icons.history, tint: Tint.muted, title: plural(visits, 'visit'), meta: 'In the last 30 days'),
                ],
              ),
            ),
        ],
        children: [
          const SizedBox(height: 14),
          FormWidth(
            children: [
              Field(
                label: 'Student',
                child: PickField(
                  value: student == null ? null : '${student!.name} · ${student!.line}',
                  placeholder: 'Choose a student',
                  icon: Icons.search,
                  onTap: () async {
                    final h = await pickStudent(context);
                    if (h != null) setState(() => student = h);
                  },
                ),
              ),
              Field(
                label: 'Complaint',
                child: TextField(
                  controller: complaint,
                  decoration: box(hint: 'For example: twisted ankle at games'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Field(
                label: 'Treatment',
                child: TextField(
                  controller: treatment,
                  minLines: 2,
                  maxLines: 5,
                  decoration: box(hint: 'What was given or done'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Field(
                label: 'Time',
                child: PickField(value: 'Today ${time(at.millisecondsSinceEpoch)}', icon: Icons.schedule, onTap: _time),
              ),
              Field(
                label: 'Now',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Toggle('Resting in the sick bay', on: resting, onTap: () => setState(() => resting = true)),
                    Toggle('Back in class', on: !resting, onTap: () => setState(() => resting = false)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

AreaSummary healthSummary(SchoolCtx s) {
  final inBay = s.db.count('SELECT count(*) FROM visits WHERE outcome = ?', [Outcome.resting]);
  final week = s.db.count('SELECT count(*) FROM visits WHERE time > ?', [DateTime.now().millisecondsSinceEpoch - 7 * 86400000]);
  return AreaSummary([inBay == 0 ? 'Nobody in the sick bay' : '${plural(inBay, 'student')} in the sick bay', '${plural(week, 'visit')} this week'].join(' · '), inBay);
}

/// START screens for this area: health (outcome sheet), visit (log a visit).
void devHealth(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'health':
      final v = s.db.first('SELECT id FROM visits WHERE outcome = ? ORDER BY time LIMIT 1', [Outcome.resting]);
      if (v != null) openOutcome(c, hexOf(v['id']));
    case 'visit':
      go(c, const VisitPage());
  }
}

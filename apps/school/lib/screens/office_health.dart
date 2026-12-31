// Administration > Health: who is in the sick bay now (each gets an outcome: back to class, keep resting,
// send home), visits this week, and standing conditions (critical ones first). Logging a visit is a
// form page. Guardians see visits for their own child.
//
// visits.outcome: 0 back to class · 1 sent home · 2 hospital · 3 resting in the sick bay (still
// open). Never null.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import 'term_label.dart';
import '../ui/paging.dart';
import '../ui/scope.dart';
import 'area_requests.dart' show RequestsRow;
import 'office.dart';
import 'office_a_common.dart' show PlusButton;
import 'office_b_common.dart';
import 'care_health.dart';
import 'care_logic.dart' show complaintOrStatus;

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

/// Health: who is in the sick bay now, every visit (newest first, in pages, each with its term and an optional filter by term),
/// and the standing conditions. A visit's date decides its term.
class HealthArea extends StatefulWidget {
  const HealthArea({super.key});
  @override
  State<HealthArea> createState() => _HealthAreaState();
}

class _HealthAreaState extends State<HealthArea> {
  int _limit = pageSize;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<TermSpan>)>(
      tables: const {'visits', 'conditions', 'students', 'placements', 'terms'},
      query: (db, s) {
        final terms = termSpans(db);
        return (
          db.select('$_visitSql WHERE v.outcome = ? ORDER BY v.time', [Outcome.resting]),
          db.select('$_visitSql WHERE v.outcome != ? ORDER BY v.time DESC', [Outcome.resting]),
          db.select('SELECT c.*, st.name AS sname FROM conditions c JOIN students st ON st.id = c.student ORDER BY c.severity DESC, st.name'),
          terms,
        );
      },
      builder: (context, v) {
        final (inBay, rows, conditions, terms) = v;
        final wide = isWide(context);
        final critical = conditions.where((c) => c['severity'] == 2).toList();
        final canLog = s.access.anywhere('visits', 'log') || s.access.anywhere('visits', 'record');
        final criticalGroup = Narrow(
          child: Group(title: 'Critical conditions', top: wide ? 0 : 22, empty: 'None recorded.', children: [for (final c in critical) _condition(context, c)]),
        );
        return AreaPage(
          title: 'Health',
          action: canLog ? 'Log' : null,
          onAction: () => go(context, s.access.anywhere('visits', 'record') ? const CareVisitPage() : const VisitPage()),
          make: const Make('visits'),
          rail: [criticalGroup],
          children: [
            NoChrome(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            const RequestsRow(area: 'health'),
            ManagedList<Map<String, Object?>>(
              id: 'sick-bay',
              what: 'students',
              rowsFor: (f) => inBay,
              keyOf: (x) => hexOf(x['id']),
              actions: [
                if (s.access.anywhere('visits', 'edit'))
                  BulkAction<Map<String, Object?>>(
                    icon: LucideIcons.school,
                    label: 'Back to class',
                    done: 'sent back',
                    ask: BulkAsk(title: 'Send back to class?', yes: 'Send back', names: (x) => (x['sname'] as String?) ?? ''),
                    run: (x) async {
                      backToClassNow(s, x);
                      return null;
                    },
                  ),
              ],
              empty: Group(title: 'In the sick bay now', empty: 'Nobody is in the sick bay.', children: const []),
              builder: (context, bay, sel) => Group(
                title: 'In the sick bay now',
                empty: 'Nobody is in the sick bay.',
                children: [
                  for (var i = 0; i < bay.length; i++)
                    SelectableItem(
                      id: hexOf(bay[i]['id']),
                      item: Item(
                        icon: Icons.local_hospital_outlined,
                        leading: studentFace(bay[i]['student'], bay[i]['sname']),
                        tint: i == 0 ? Tint.red : Tint.amber,
                        title: (bay[i]['sname'] as String?) ?? '',
                        meta: [
                          studentClass(s.db, bay[i]['student']),
                          complaintOrStatus(bay[i]),
                          'since ${time(bay[i]['time'] as int?)}',
                        ].where((x) => x.isNotEmpty).join(' · '),
                        action: s.access.anywhere('visits', 'edit') ? 'Outcome' : null,
                        primary: i == 0,
                        onTap: s.access.anywhere('visits', 'edit') ? () => openOutcome(context, hexOf(bay[i]['id'])) : null,
                      ),
                    ),
                ],
              ),
            ),
            if (canDispense(s)) Group(title: 'Dispensary', children: [Item(icon: Icons.healing_outlined, tint: Tint.teal, title: 'Medicine and restocking', meta: 'Given, stock and reports', chevron: true, onTap: () => go(context, const DispensaryPage()))]),
            ManagedList<Map<String, Object?>>(
              id: 'visits',
              what: 'visits',
              specs: [
                if (terms.isNotEmpty) FilterSpec('term', 'Term', [for (final t in terms.reversed) (t.id, t.name)]),
                const FilterSpec('outcome', 'Outcome', [('${Outcome.back}', 'Back in class'), ('${Outcome.home}', 'Sent home'), ('${Outcome.hospital}', 'Hospital')]),
                const FilterSpec('told', 'Guardians', [('told', 'Told'), ('not', 'Not told')]),
              ],
              rowsFor: (f) {
                final t = terms.where((t) => t.id == f['term']).firstOrNull;
                return [
                  for (final x in rows)
                    if ((t == null || ((x['time'] as int?) ?? 0) >= t.starts && ((x['time'] as int?) ?? 0) < t.ends + 86400000) &&
                        (f['outcome'] == null || '${x['outcome']}' == f['outcome']) &&
                        (f['told'] == null || (f['told'] == 'told') == (x['notified'] != null)))
                      x,
                ];
              },
              keyOf: (x) => hexOf(x['id']),
              actions: [
                if (s.access.anywhere('visits', 'told'))
                  BulkAction<Map<String, Object?>>(
                    icon: LucideIcons.phoneCall,
                    label: 'Guardians told',
                    done: 'noted',
                    reason: (x) => x['notified'] != null ? 'already noted' : null,
                    ask: BulkAsk(title: 'Note that guardians were told?', yes: 'Note it', names: (x) => (x['sname'] as String?) ?? ''),
                    run: (x) async {
                      s.sync.act('visits', 'told', VisitsTold(id: x['id'] as List<int>), what: 'Noted that guardians were told', local: (l) => upd(l, s.db, 'visits', {'id': x['id'], 'notified': DateTime.now().millisecondsSinceEpoch, 'updated': DateTime.now().millisecondsSinceEpoch}));
                      return null;
                    },
                  ),
              ],
              builder: (context, shown, sel) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Group(
                    title: 'Visits',
                    empty: 'No visits yet.',
                    children: [
                      for (final x in shown.take(_limit))
                        SelectableItem(
                          id: hexOf(x['id']),
                          item: Item(
                            icon: Icons.medical_services_outlined,
                            leading: studentFace(x['student'], x['sname']),
                            tint: x['outcome'] == Outcome.back ? Tint.muted : Tint.amber,
                            title: (x['sname'] as String?) ?? '',
                            tag: termNameAt(terms, x['time'] as int?),
                            tagTint: Tint.muted,
                            meta: '${complaintOrStatus(x)} · ${outcomeWord(x['outcome'])}${x['notified'] != null ? ' · guardians told' : ''}',
                            right: shortDate(x['time'] as int?),
                          ),
                        ),
                    ],
                  ),
                  if (shown.length > _limit) ShowMore(shown: _limit, onPressed: () => setState(() => _limit += pageSize)),
                ],
              ),
            ),
            ManagedList<Map<String, Object?>>(
              id: 'conditions',
              what: 'conditions',
              specs: [
                FilterSpec('kind', 'Kind', [for (var i = 0; i < _conditionKinds.length; i++) ('$i', _conditionKinds[i])]),
                FilterSpec('severity', 'How serious', [for (var i = 0; i < _severity.length; i++) ('$i', _severity[i])]),
              ],
              rowsFor: (f) => [
                for (final c in conditions)
                  if (c['severity'] != 2 && (f['kind'] == null || '${c['kind']}' == f['kind']) && (f['severity'] == null || '${c['severity']}' == f['severity'])) c,
              ],
              keyOf: (c) => hexOf(c['id']),
              actions: [
                if (s.access.anywhere('conditions', 'remove'))
                  BulkAction<Map<String, Object?>>(
                    icon: LucideIcons.trash2,
                    label: 'Remove',
                    danger: true,
                    done: 'removed',
                    ask: BulkAsk(title: 'Remove these conditions?', yes: 'Remove', names: (c) => '${c['sname']}: ${c['name']}'),
                    run: (c) async {
                      s.sync.act('conditions', 'remove', ConditionsRemove(id: c['id'] as List<int>), what: 'Removed ${c['sname']}\'s ${c['name']}', local: (l) => l.remove('conditions', {'id': c['id']}));
                      return null;
                    },
                  ),
              ],
              builder: (context, shown, sel) => Group(
                title: 'All conditions',
                empty: critical.isEmpty ? 'No conditions recorded.' : 'None besides the critical ones.',
                trailing: s.access.anywhere('conditions', 'add') ? PlusButton(tooltip: 'Add a condition', make: const Make('conditions'), onPressed: () => openCondition(context)) : null,
                children: [for (final c in shown) SelectableItem(id: hexOf(c['id']), item: _condition(context, c))],
              ),
            ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Item _condition(BuildContext context, Map<String, Object?> c) {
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
      // The nurse reviews what guardians report and decides what is critical (teachers see only those).
      onTap: s.access.anywhere('conditions', 'edit') ? () => openCondition(context, row: c) : null,
    );
  }
}

/// Add a health condition for a student, or review one (kind, severity, notes; remove). Marking it
/// critical is what lets teachers see it.
Future<void> openCondition(BuildContext context, {Map<String, Object?>? row}) async {
  final s = School.of(context);
  String? student = row == null ? null : hexOf(row['student']);
  var sname = (row?['sname'] as String?) ?? '';
  if (row == null) {
    final h = await pickStudent(context, title: 'Whose condition?');
    if (h == null || !context.mounted) return;
    student = h.id;
    sname = h.name;
  }
  if (!context.mounted) return;
  return sheet<void>(
    context,
    title: row == null ? 'Add a condition for $sname' : '$sname · condition',
    builder: (c) => _ConditionSheet(row: row, student: student!, sname: sname, school: s),
  );
}

class _ConditionSheet extends StatefulWidget {
  const _ConditionSheet({required this.row, required this.student, required this.sname, required this.school});
  final Map<String, Object?>? row;
  final String student;
  final String sname;
  final SchoolCtx school;
  @override
  State<_ConditionSheet> createState() => _ConditionSheetState();
}

class _ConditionSheetState extends State<_ConditionSheet> {
  late final name = TextEditingController(text: (widget.row?['name'] as String?) ?? '');
  late final notes = TextEditingController(text: (widget.row?['notes'] as String?) ?? '');
  late int kind = ((widget.row?['kind'] as int?) ?? 0).clamp(0, 3);
  late int severity = ((widget.row?['severity'] as int?) ?? 0).clamp(0, 2);

  @override
  void dispose() {
    name.dispose();
    notes.dispose();
    super.dispose();
  }

  void _save() {
    final s = widget.school;
    final n = name.text.trim();
    if (n.isEmpty) {
      toast('Write the condition first.');
      return;
    }
    final nav = Navigator.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final first = widget.sname.split(' ').first;
    final r = widget.row;
    if (r == null) {
      final id = newId();
      s.sync.act(
        'conditions',
        'add',
        ConditionsAdd(id: id, student: bytesOf(widget.student), kind: Int64(kind), name: n, severity: Int64(severity), notes: notes.text.trim()),
        what: 'Added $first\'s $n',
        local: (l) => l.put('conditions', {
          'id': id,
          'student': bytesOf(widget.student),
          'kind': kind,
          'name': n,
          'severity': severity,
          'notes': notes.text.trim(),
          'staff': s.meBytes,
          'created': now,
          'updated': now,
        }),
      );
      nav.pop();
      done('Condition added for $first.', offline: !s.sync.online);
      return;
    }
    s.sync.act(
      'conditions',
      'edit',
      ConditionsEdit(id: r['id'] as List<int>, kind: Int64(kind), name: n, severity: Int64(severity), notes: notes.text.trim()),
      what: 'Updated $first\'s $n',
      local: (l) => upd(l, s.db, 'conditions', {'id': r['id'], 'kind': kind, 'name': n, 'severity': severity, 'notes': notes.text.trim(), 'updated': now}),
    );
    nav.pop();
    done(severity == 2 ? 'Saved. Teachers of $first can now see it.' : 'Saved.', offline: !s.sync.online);
  }

  Future<void> _remove() async {
    final s = widget.school;
    final r = widget.row!;
    final nav = Navigator.of(context);
    final ok = await confirm(context, title: 'Remove this condition?', body: 'It is taken off ${widget.sname}\'s health record for everyone.', yes: 'Remove', danger: true);
    if (!ok) return;
    s.sync.act(
      'conditions',
      'remove',
      ConditionsRemove(id: r['id'] as List<int>),
      what: 'Removed ${widget.sname}\'s ${r['name']}',
      local: (l) => l.remove('conditions', {'id': r['id']}),
    );
    nav.pop();
    done('Condition removed.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final canRemove = widget.row != null && widget.school.access.anywhere('conditions', 'remove');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Field(
          label: 'Condition',
          child: ExTextField(
            controller: name,
            decoration: box(hint: 'For example: peanut allergy, asthma'),
          ),
        ),
        Field(
          label: 'What the school should know',
          child: ExTextField(
            controller: notes,
            minLines: 2,
            maxLines: 4,
            decoration: box(hint: 'Medicine, what to do in an emergency'),
          ),
        ),
        const SubTitle('Kind', top: 0),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (var i = 0; i < _conditionKinds.length; i++) Toggle(_conditionKinds[i], on: kind == i, onTap: () => setState(() => kind = i))],
        ),
        const SubTitle('Severity'),
        Choice(title: 'Mild', meta: 'Only the nurse and the head see it', selected: severity == 0, onTap: () => setState(() => severity = 0)),
        Choice(title: 'Moderate', meta: 'Only the nurse and the head see it', selected: severity == 1, onTap: () => setState(() => severity = 1)),
        Choice(title: 'Critical', meta: 'Teachers see it too, for emergencies', selected: severity == 2, onTap: () => setState(() => severity = 2)),
        SheetButtons(primary: widget.row == null ? 'Add' : 'Save', onPrimary: _save, secondary: canRemove ? 'Remove' : null, onSecondary: canRemove ? _remove : null),
      ],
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
      final ok = await confirm(context, title: 'Send $name home?', body: 'Guardians are told now and the register shows sick for today.', yes: 'Send');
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
          child: ExTextField(
            controller: given,
            decoration: box(hint: 'For example: paracetamol 250 mg at 10:10'),
          ),
        ),
        const SubTitle('Outcome', top: 0),
        Choice(title: 'Back to class', meta: 'Closes the visit', selected: pick == Outcome.back, onTap: () => setState(() => pick = Outcome.back)),
        Choice(title: 'Keep resting', meta: 'Stays on your list', selected: pick == Outcome.resting, onTap: () => setState(() => pick = Outcome.resting)),
        Choice(title: 'Send home', meta: 'Guardians are told now and the register shows sick', selected: pick == Outcome.home, onTap: () => setState(() => pick = Outcome.home)),
        SheetButtons(primary: 'Save', onPrimary: _save, secondary: canDispense(School.of(context)) ? 'Medicine' : null, onSecondary: () => openGive(context, widget.visit)),
      ],
    );
  }
}

/// Back to class: closes the visit (visits.edit with the outcome), on this device at once.
void backToClassNow(SchoolCtx s, Map<String, Object?> v) {
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'visits',
    'edit',
    VisitsEdit(id: v['id'] as List<int>, outcome: Int64(Outcome.back)),
    what: 'Sent ${v['sname']} back to class',
    local: (l) => upd(l, s.db, 'visits', {'id': v['id'], 'outcome': Outcome.back, 'updated': now}),
  );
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

  Future<void> _time(BuildContext box) async {
    final t = await pickTime(box, title: 'Time of the visit', initial: TimeOfDay.fromDateTime(at));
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
        action: 'Save',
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
                child: ExTextField(
                  controller: complaint,
                  decoration: box(hint: 'For example: twisted ankle at games'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Field(
                label: 'Treatment',
                child: ExTextField(
                  controller: treatment,
                  minLines: 2,
                  maxLines: 5,
                  decoration: box(hint: 'What was given or done'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Field(
                label: 'Time',
                child: PickField(value: 'Today ${time(at.millisecondsSinceEpoch)}', icon: Icons.schedule, onTapAt: _time),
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
  return AreaSummary(
    [inBay == 0 ? 'Nobody in the sick bay' : '${plural(inBay, 'student')} in the sick bay', '${plural(week, 'visit')} this week'].join(' · '),
    s.access.anywhere('visits', 'edit') ? inBay : 0,
  );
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

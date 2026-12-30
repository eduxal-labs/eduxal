// Administration > Discipline: incidents waiting for a decision (grouped by event: several students
// reported together share an event id), decisions guardians have not been told about, open ones
// to close, and this term's list. Reporting an incident takes several students at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import 'term_label.dart';
import '../ui/paging.dart';
import '../ui/scope.dart';
import 'area_requests.dart' show RequestsRow;
import 'office.dart';
import 'office_b_common.dart';
import 'care_cases.dart';

const incidentKinds = ['Misconduct', 'Bullying', 'Absenteeism', 'Damage to property', 'Other'];
const decisions = ['Warning', 'Detention', 'Guardian called in', 'Suspension', 'Expulsion'];
const _decisionMeta = [
  'Recorded, no further action',
  'After school, set by the class teacher',
  'The guardian comes to school',
  'Stays home for some school days',
  'Leaves the school. Only the head should choose this',
];

/// Incidents reported together (same event).
class Event {
  Event(this.id, this.rows);
  final Object? id;
  final List<Map<String, Object?>> rows;
  Map<String, Object?> get first => rows.first;
  String get description => (first['description'] as String?) ?? '';
  List<String> get names => [for (final r in rows) (r['sname'] as String?) ?? ''];
  int get created => (first['created'] as int?) ?? 0;
}

List<Event> events(Db db, String where, [List<Object?> args = const []]) {
  final rows = db.select(
    'SELECT i.*, st.name AS sname, u.name AS reporter FROM incidents i JOIN students st ON st.id = i.student LEFT JOIN users u ON u.id = i.staff WHERE $where ORDER BY i.created DESC, st.name',
    args,
  );
  final out = <String, Event>{};
  for (final r in rows) {
    out.putIfAbsent(hexOf(r['event']), () => Event(r['event'], [])).rows.add(r);
  }
  return out.values.toList();
}

String _classes(Db db, Event e) => {for (final r in e.rows) studentClass(db, r['student'])}.where((x) => x.isNotEmpty).join(', ');

/// Discipline: what waits for a decision, what waits to be told or closed, then every incident (newest first, in pages, each with
/// its term and an optional filter by term). An incident's date decides its term.
class DisciplineArea extends StatefulWidget {
  const DisciplineArea({super.key});
  @override
  State<DisciplineArea> createState() => _DisciplineAreaState();
}

class _DisciplineAreaState extends State<DisciplineArea> {
  int _limit = pageSize;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(List<Event>, List<Event>, List<Event>, List<Map<String, Object?>>, List<TermSpan>)>(
      tables: const {'incidents', 'students', 'placements', 'terms'},
      query: (db, s) {
        final terms = termSpans(db);
        return (
          events(db, 'i.status = 0 AND i.action IS NULL'),
          events(db, 'i.status = 0 AND i.action IS NOT NULL AND i.notified IS NULL'),
          events(db, 'i.status = 0 AND i.action IS NOT NULL AND i.notified IS NOT NULL'),
          db.select('SELECT i.*, st.name AS sname FROM incidents i JOIN students st ON st.id = i.student ORDER BY i.created DESC'),
          terms,
        );
      },
      builder: (context, v) {
        final (waiting, untold, open, all, terms) = v;
        final canDecide = s.access.anywhere('incidents', 'decide');
        final canNotify = s.access.anywhere('incidents', 'notify');
        final canClose = s.access.anywhere('incidents', 'close');
        String sub(Event e) => '${plural(e.rows.length, 'student')} · reported by ${e.first['reporter'] ?? 'a teacher'} · ${when(e.created)}';
        return AreaPage(
          title: 'Discipline',
          action: s.access.anywhere('incidents', 'report') ? 'Report' : null,
          onAction: () => go(context, const IncidentPage()),
          make: const Make('incidents'),
          rail: [
            Padding(
              padding: EdgeInsets.only(top: isWide(context) ? 0 : 22),
              child: Note(
                canNotify ? 'Guardians are not told until a decision is made and you choose to tell them.' : 'The school decides what happens and tells guardians.',
                tint: Tint.muted,
              ),
            ),
          ],
          children: [
            NoChrome(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            if (s.access.anywhere('cases', 'list') || s.access.anywhere('cases', 'view')) Group(title: 'Cases', top: 8, children: [Item(icon: Icons.gavel_outlined, tint: Tint.teal, title: 'Cases, statements and levels', meta: 'Hearing, decision, punishment, repeated offences', chevron: true, onTap: () => go(context, const CasesPage()))]),
            const RequestsRow(area: 'discipline'),
            Group(
              title: 'Waiting for a decision',
              empty: 'Nothing is waiting.',
              children: [
                for (var i = 0; i < waiting.length; i++)
                  Item(
                    icon: Icons.flag_outlined,
                    tint: Tint.red,
                    title: [waiting[i].description, _classes(s.db, waiting[i])].where((x) => x.isNotEmpty).join(' · '),
                    meta: sub(waiting[i]),
                    action: canDecide ? 'Decide' : null,
                    primary: i == 0,
                    onTap: canDecide ? () => openDecide(context, hexOf(waiting[i].id)) : null,
                    trailing: canEditIncident(s, waiting[i]) ? _EditButton(waiting[i]) : null,
                  ),
              ],
            ),
            ManagedList<Event>(
              id: 'incidents-untold',
              what: 'incidents',
              rowsFor: (f) => untold,
              keyOf: (e) => hexOf(e.id),
              actions: [
                if (canNotify)
                  BulkAction<Event>(
                    icon: Icons.campaign_outlined,
                    label: 'Tell guardians',
                    done: 'told',
                    ask: BulkAsk(title: 'Tell these guardians?', yes: 'Notify', names: (e) => '${e.description}: ${joinNames(e.names)}'),
                    run: (e) async {
                      notifyNow(s, e);
                      return null;
                    },
                  ),
              ],
              empty: const SizedBox.shrink(),
              builder: (context, rows, sel) => Group(
                title: 'Decided, guardians not told yet',
                children: [
                  for (final e in rows)
                    SelectableItem(
                      id: hexOf(e.id),
                      item: Item(
                        icon: Icons.campaign_outlined,
                        tint: Tint.amber,
                        title: '${e.description} · ${joinNames(e.names)}',
                        meta: '${decisions[((e.first['action'] as int?) ?? 0).clamp(0, 4)]} · ${when(e.created)}',
                        onTap: canNotify ? () => notifyGuardians(context, e) : null,
                        trailing: _rowButtons([
                          if (canNotify) IconButton(tooltip: 'Tell guardians', onPressed: () => notifyGuardians(context, e), icon: const Icon(Icons.campaign_outlined, size: 20)),
                          if (canEditIncident(s, e)) _EditButton(e),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
            ManagedList<Event>(
              id: 'incidents-open',
              what: 'incidents',
              rowsFor: (f) => open,
              keyOf: (e) => hexOf(e.id),
              actions: [
                if (canClose)
                  BulkAction<Event>(
                    icon: Icons.check_circle_outline,
                    label: 'Close',
                    done: 'closed',
                    ask: BulkAsk(title: 'Close these incidents?', yes: 'Close', names: (e) => '${e.description}: ${joinNames(e.names)}'),
                    run: (e) async {
                      closeNow(s, e);
                      return null;
                    },
                  ),
              ],
              empty: const SizedBox.shrink(),
              builder: (context, rows, sel) => Group(
                title: 'Open',
                children: [
                  for (final e in rows)
                    SelectableItem(
                      id: hexOf(e.id),
                      item: Item(
                        icon: Icons.flag_outlined,
                        tint: Tint.muted,
                        title: '${e.description} · ${joinNames(e.names)}',
                        meta: '${decisions[((e.first['action'] as int?) ?? 0).clamp(0, 4)]} · guardians told ${when(e.first['notified'] as int?)}',
                        onTap: canClose ? () => closeEvent(context, e) : null,
                        trailing: _rowButtons([
                          if (canClose) IconButton(tooltip: 'Close', onPressed: () => closeEvent(context, e), icon: const Icon(Icons.check_circle_outline, size: 20)),
                          if (canEditIncident(s, e)) _EditButton(e),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
            ManagedList<Map<String, Object?>>(
              id: 'incidents',
              what: 'incidents',
              specs: [
                if (terms.isNotEmpty) FilterSpec('term', 'Term', [for (final t in terms.reversed) (t.id, t.name)]),
                FilterSpec('decision', 'Decision', [('waiting', 'Waiting'), for (var i = 0; i < decisions.length; i++) ('$i', decisions[i])]),
              ],
              rowsFor: (f) {
                final t = terms.where((t) => t.id == f['term']).firstOrNull;
                return [
                  for (final r in all)
                    if ((t == null || ((r['created'] as int?) ?? 0) >= t.starts && ((r['created'] as int?) ?? 0) < t.ends + 86400000) &&
                        (f['decision'] == null || (f['decision'] == 'waiting' ? r['action'] == null : '${r['action']}' == f['decision'])))
                      r,
                ];
              },
              keyOf: (r) => hexOf(r['id']),
              builder: (context, rows, sel) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TableGroup(
                    title: 'Incidents',
                    cols: const [Col('Date', 1), Col('Term', 1), Col('What', 3), Col('Student', 3), Col('Decision', 2)],
                    empty: 'No incidents yet.',
                    rows: [
                      for (final r in rows.take(_limit))
                        Row4(
                          [
                            shortDate(r['created'] as int?),
                            termNameAt(terms, r['created'] as int?) ?? '',
                            (r['description'] as String?) ?? '',
                            '${r['sname']} · ${studentClass(s.db, r['student'])}',
                            r['action'] == null ? 'Waiting' : decisions[((r['action'] as int?) ?? 0).clamp(0, 4)],
                          ],
                          leading: studentFace(r['student'], r['sname']),
                          title: (r['sname'] as String?) ?? '',
                          meta: '${r['description']} · ${shortDate(r['created'] as int?)}${termNameAt(terms, r['created'] as int?) == null ? '' : ' · ${termNameAt(terms, r['created'] as int?)}'}',
                          right: r['action'] == null ? 'Waiting' : decisions[((r['action'] as int?) ?? 0).clamp(0, 4)],
                          rightTint: r['action'] == null ? Tint.red : Tint.muted,
                          icon: Icons.flag_outlined,
                          tint: r['status'] == 1 ? Tint.muted : Tint.ink,
                          onTap: r['action'] == null && canDecide ? () => openDecide(context, hexOf(r['event'])) : null,
                        ),
                    ],
                  ),
                  if (rows.length > _limit) ShowMore(shown: _limit, onPressed: () => setState(() => _limit += pageSize)),
                ],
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
}

Widget? _rowButtons(List<Widget> b) => b.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: b);

/// The reporter may correct the kind and what happened while the incident is open (incidents.edit
/// is "edit own"; the engine refuses once it is closed).
bool canEditIncident(SchoolCtx s, Event e) => s.access.anywhere('incidents', 'edit') && e.rows.any((r) => r['status'] == 0 && sameId(r['staff'], s.meBytes));

class _EditButton extends StatelessWidget {
  const _EditButton(this.event);
  final Event event;
  @override
  Widget build(BuildContext context) => IconButton(tooltip: 'Edit', onPressed: () => editIncident(context, event), icon: const Icon(Icons.edit_outlined, size: 20));
}

/// incidents.edit for every open row of the event that this person reported.
Future<void> editIncident(BuildContext context, Event e) async {
  final s = School.of(context);
  final rows = [
    for (final r in e.rows)
      if (r['status'] == 0 && sameId(r['staff'], s.meBytes)) r,
  ];
  if (rows.isEmpty) {
    return inform(context, title: 'This incident cannot be edited', body: 'Only the person who reported it can change it, and only while it is open.');
  }
  final ok = await openForm(
    context,
    title: 'Edit the incident',
    intro: rows.length == 1 ? null : 'The change applies to all ${rows.length} students reported together.',
    submit: 'Save',
    fields: [
      FieldSpec(
        'kind',
        'Kind',
        type: FieldType.select,
        required: true,
        options: [for (var i = 0; i < incidentKinds.length; i++) ('$i', incidentKinds[i])],
        value: '${((e.first['kind'] as int?) ?? 0).clamp(0, 4)}',
      ),
      FieldSpec('description', 'What happened', type: FieldType.textarea, required: true, value: e.description, max: 1000),
    ],
    onSubmit: (v) async {
      final kind = int.tryParse(v.text('kind') ?? '') ?? 0;
      final what = (v.text('description') ?? '').trim();
      if (what.isEmpty) throw ApiError(0, 'bad_args', 'Say what happened.');
      final ms = DateTime.now().millisecondsSinceEpoch;
      for (final r in rows) {
        s.sync.act(
          'incidents',
          'edit',
          IncidentsEdit(id: r['id'] as List<int>, kind: Int64(kind), description: what),
          what: 'Edited the incident for ${r['sname']}',
          local: (l) => upd(l, s.db, 'incidents', {'id': r['id'], 'kind': kind, 'description': what, 'updated': ms}),
        );
      }
    },
  );
  if (ok) done('Incident saved.', offline: !s.sync.online);
}

/// Decide on an event: one decision for everyone in it, and optionally tell guardians now.
Future<void> openDecide(BuildContext context, String event) {
  final s = School.of(context);
  final e = events(s.db, 'i.event = ? AND i.action IS NULL AND i.status = 0', [bytesOf(event)]).firstOrNull;
  if (e == null) return Future.value();
  return sheet<void>(
    context,
    title: [e.description, _classes(s.db, e)].where((x) => x.isNotEmpty).join(' · '),
    builder: (c) => _DecideSheet(event: e),
  );
}

class _DecideSheet extends StatefulWidget {
  const _DecideSheet({required this.event});
  final Event event;
  @override
  State<_DecideSheet> createState() => _DecideSheetState();
}

class _DecideSheetState extends State<_DecideSheet> {
  int pick = 0;
  int days = 2;
  bool tell = true;

  Future<void> _save() async {
    final s = School.of(context);
    final e = widget.event;
    final nav = Navigator.of(context);
    if (tell) {
      final ok = await confirm(
        context,
        title: 'Tell guardians of ${plural(e.rows.length, 'student')}?',
        body: 'They get the decision (${decisions[pick].toLowerCase()}) and what happened. This cannot be unsent.',
        yes: 'Decide',
      );
      if (!ok) return;
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + 1);
    final starts = pick == 3 ? start.millisecondsSinceEpoch : null;
    final ends = pick == 3 ? DateTime(start.year, start.month, start.day + days).millisecondsSinceEpoch : null;
    final ms = now.millisecondsSinceEpoch;
    for (final r in e.rows) {
      final name = (r['sname'] as String?) ?? 'a student';
      s.sync.act(
        'incidents',
        'decide',
        IncidentsDecide(id: r['id'] as List<int>, action: Int64(pick), starts: starts == null ? null : Int64(starts), ends: ends == null ? null : Int64(ends)),
        what: 'Decided ${decisions[pick].toLowerCase()} for $name',
        local: (l) => upd(l, s.db, 'incidents', {'id': r['id'], 'action': pick, 'starts': starts, 'ends': ends, 'updated': ms}),
      );
      if (tell) {
        s.sync.act(
          'incidents',
          'notify',
          IncidentsNotify(id: r['id'] as List<int>),
          what: 'Told the guardians of $name',
          local: (l) => upd(l, s.db, 'incidents', {'id': r['id'], 'notified': ms}),
        );
      }
    }
    nav.pop();
    done(tell ? 'Decision saved. Guardians are being told.' : 'Decision saved. Guardians are not told yet.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final n = e.rows.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Reported by', '${e.first['reporter'] ?? 'A teacher'} · ${when(e.created)}'),
        Line('Kind', incidentKinds[((e.first['kind'] as int?) ?? 0).clamp(0, 4)]),
        Line(n == 1 ? 'Student' : 'Students', joinNames(e.names)),
        Line('What happened', e.description),
        SubTitle(
          n == 1
              ? 'Decision'
              : n == 2
              ? 'Decision for both'
              : 'Decision for all $n',
        ),
        for (var i = 0; i < decisions.length; i++)
          Choice(
            title: decisions[i],
            meta: i == 3 ? '$days school ${days == 1 ? 'day' : 'days'} from tomorrow' : _decisionMeta[i],
            selected: pick == i,
            onTap: () => setState(() => pick = i),
          ),
        if (pick == 3)
          Row(
            children: [
              Text('Days', style: Ex.text(size: 14, weight: FontWeight.w600)),
              const Spacer(),
              IconButton(onPressed: days > 1 ? () => setState(() => days--) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('$days', style: Ex.heading(size: 17)),
              IconButton(onPressed: days < 10 ? () => setState(() => days++) : null, icon: const Icon(Icons.add_circle_outline)),
            ],
          ),
        const SizedBox(height: 4),
        Material(
          color: Ex.white,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: kCardBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SwitchListTile(
            value: tell,
            onChanged: (v) => setState(() => tell = v),
            title: Text('Tell guardians now', style: Ex.text(size: 15, weight: FontWeight.w600)),
            subtitle: Text('Or tell them later from Administration, Discipline', style: Ex.text(size: 13, color: kMuted)),
          ),
        ),
        SheetButtons(primary: tell ? 'Decide' : 'Save', onPrimary: _save),
      ],
    );
  }
}

Future<void> notifyGuardians(BuildContext context, Event e) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Tell guardians of ${joinNames(e.names)}?',
    body: 'They get the decision (${decisions[((e.first['action'] as int?) ?? 0).clamp(0, 4)].toLowerCase()}) and what happened. This cannot be unsent.',
    yes: 'Notify',
  );
  if (!ok) return;
  notifyNow(s, e);
  done('Guardians are being told.', offline: !s.sync.online);
}

/// incidents.notify for every row of the event, on this device at once (the caller asked first: it cannot be unsent).
void notifyNow(SchoolCtx s, Event e) {
  final ms = DateTime.now().millisecondsSinceEpoch;
  for (final r in e.rows) {
    s.sync.act(
      'incidents',
      'notify',
      IncidentsNotify(id: r['id'] as List<int>),
      what: 'Told the guardians of ${r['sname']}',
      local: (l) => upd(l, s.db, 'incidents', {'id': r['id'], 'notified': ms}),
    );
  }
}

void closeEvent(BuildContext context, Event e) => closeNow(School.of(context), e);

/// incidents.close for every row of the event, on this device at once.
void closeNow(SchoolCtx s, Event e) {
  final ms = DateTime.now().millisecondsSinceEpoch;
  for (final r in e.rows) {
    s.sync.act(
      'incidents',
      'close',
      IncidentsClose(id: r['id'] as List<int>),
      what: 'Closed the incident for ${r['sname']}',
      local: (l) => upd(l, s.db, 'incidents', {'id': r['id'], 'status': 1, 'updated': ms}),
    );
  }
  done('Incident closed.', offline: !s.sync.online);
}

/// Report an incident for one or more students; each gets their own row and decision.
class IncidentPage extends StatefulWidget {
  const IncidentPage({super.key});
  @override
  State<IncidentPage> createState() => _IncidentPageState();
}

class _IncidentPageState extends State<IncidentPage> {
  final students = <StudentHit>[];
  int kind = 0;
  final what = TextEditingController();
  bool saved = false;

  @override
  void dispose() {
    what.dispose();
    super.dispose();
  }

  bool get ok => students.isNotEmpty && what.text.trim().isNotEmpty;

  void _save() {
    final s = School.of(context);
    final event = newId();
    final ids = [for (final _ in students) newId()];
    final ms = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'incidents',
      'report',
      IncidentsReport(event: event, kind: Int64(kind), description: what.text.trim(), ids: ids, students: [for (final st in students) bytesOf(st.id)]),
      what: 'Reported "${what.text.trim()}" for ${joinNames([for (final st in students) st.name])}',
      local: (l) {
        for (var i = 0; i < students.length; i++) {
          l.put('incidents', {
            'id': ids[i],
            'event': event,
            'student': bytesOf(students[i].id),
            'kind': kind,
            'description': what.text.trim(),
            'status': 0,
            'staff': s.meBytes,
            'created': ms,
            'updated': ms,
          });
        }
      },
    );
    setState(() => saved = true);
    done('Report sent. It waits for a decision.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  @override
  Widget build(BuildContext context) {
    return LeaveGuard(
      dirty: !saved && (students.isNotEmpty || what.text.isNotEmpty),
      child: DrillPage(
        title: 'Report an incident',
        subtitle: 'Any teacher can report. A discipline master or the head decides.',
        action: 'Send',
        onAction: ok ? _save : null,
        rail: [
          Padding(
            padding: EdgeInsets.only(top: isWide(context) ? 0 : 6),
            child: const Note('Guardians are not told until a decision is made.', tint: Tint.muted),
          ),
        ],
        children: [
          const SizedBox(height: 14),
          Field(
            label: 'Students',
            hint: 'Add everyone involved; each gets their own decision',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final st in students) InputChip(label: Text('${st.name} · ${st.cls}'), onDeleted: () => setState(() => students.remove(st)), backgroundColor: Ex.white),
                OutlinedButton.icon(
                  onPressed: () async {
                    final h = await pickStudent(context, title: 'Add a student', exclude: {for (final st in students) st.id});
                    if (h != null) setState(() => students.add(h));
                  },
                  icon: const Icon(Icons.person_add_alt, size: 18),
                  label: Text('Add'),
                ),
              ],
            ),
          ),
          Field(
            label: 'Kind',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (var i = 0; i < incidentKinds.length; i++) Toggle(incidentKinds[i], on: kind == i, onTap: () => setState(() => kind = i))],
            ),
          ),
          Field(
            label: 'What happened',
            hint: 'Guardians read this once a decision is made, so keep it factual.',
            child: TextField(
              controller: what,
              minLines: 4,
              maxLines: 10,
              decoration: box(hint: 'For example: pushing in the lunch queue turned into a fight'),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }
}

AreaSummary disciplineSummary(SchoolCtx s) {
  // counts only what this person can act on: a teacher who only reports sees no "to decide"
  if (!s.access.anywhere('incidents', 'decide') && !s.access.anywhere('incidents', 'notify')) {
    final mine = s.db.count('SELECT count(DISTINCT event) FROM incidents WHERE staff = ?', [bytesOf(s.access.me)]);
    return AreaSummary(mine == 0 ? 'Report an incident' : '${plural(mine, 'incident')} you reported');
  }
  final waiting = s.access.anywhere('incidents', 'decide') ? s.db.count('SELECT count(DISTINCT event) FROM incidents WHERE status = 0 AND action IS NULL') : 0;
  final untold = s.access.anywhere('incidents', 'notify')
      ? s.db.count('SELECT count(DISTINCT event) FROM incidents WHERE status = 0 AND action IS NOT NULL AND notified IS NULL')
      : 0;
  final parts = [waiting == 0 ? 'Nothing waiting for a decision' : '${plural(waiting, 'incident')} to decide', if (untold > 0) '$untold to tell guardians'];
  return AreaSummary(parts.join(' · '), waiting + untold);
}

/// START screens for this area: discipline (decide sheet), incident (report form).
void devDiscipline(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'discipline':
      final e = s.db.first('SELECT event FROM incidents WHERE status = 0 AND action IS NULL LIMIT 1');
      if (e != null) openDecide(c, hexOf(e['event']));
    case 'incident':
      go(c, const IncidentPage());
  }
}

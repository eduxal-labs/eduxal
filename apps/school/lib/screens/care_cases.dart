// Stage 4b, Discipline: cases (what happened, who and in what part, statements, hearing, decision, punishment,
// appeal, follow-up, contact log), the repeated-offence view and the school's punishment levels. Every incident
// is a case. Guardians see only their own child's part and never another student's name.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'care_charges.dart' show DamageFormPage;
import 'care_logic.dart';
import 'file_queue.dart';
import 'office_a_common.dart' show PlusButton;
import 'office_b_common.dart';
import '../ui/select_field.dart';
import 'records_words.dart';
import 'office_discipline.dart' show decisions, openDecide;

const _incidentSql = 'SELECT i.*, st.name AS sname FROM incidents i JOIN students st ON st.id = i.student';

/// Closing and reopening a case, for the page and for several at once.
void closeCaseNow(SchoolCtx s, List<int> id) => s.sync.act('cases', 'close', CasesClose(id: id), what: 'Closed the case', local: (l) => upd(l, s.db, 'cases', {'id': id, 'status': 1, 'updated': DateTime.now().millisecondsSinceEpoch}));

void reopenCaseNow(SchoolCtx s, List<int> id) => s.sync.act('cases', 'reopen', CasesReopen(id: id), what: 'Reopened the case', local: (l) => upd(l, s.db, 'cases', {'id': id, 'status': 0, 'updated': DateTime.now().millisecondsSinceEpoch}));

class CasesPage extends StatefulWidget {
  const CasesPage({super.key});
  @override
  State<CasesPage> createState() => _CasesPageState();
}

class _CasesPageState extends State<CasesPage> {
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'cases', 'incidents', 'students', 'levels'},
      query: (db, s) => (
        db.select('SELECT * FROM cases ORDER BY status, happened DESC'),
        db.select('$_incidentSql WHERE i.created > ?', [DateTime.now().millisecondsSinceEpoch - 365 * 86400000]),
        db.select('SELECT * FROM levels ORDER BY rank, name'),
      ),
      builder: (context, v) {
        final (cases, incidents, levels) = v;
        final repeats = repeatOffences(incidents);
        return AreaPage(
          title: 'Cases',
          action: s.access.anywhere('cases', 'open') ? 'Open' : null,
          onAction: () => go(context, const CaseFormPage()),
          make: const Make('incidents'),
          children: [
            ManagedList<Map<String, Object?>>(
              id: 'cases',
              what: 'cases',
              specs: [
                const FilterSpec('state', 'State', [('open', 'Open'), ('closed', 'Closed')]),
                FilterSpec('category', 'Kind', [for (var i = 0; i < categories.length; i++) ('$i', categories[i])]),
                FilterSpec('severity', 'How serious', [for (var i = 0; i < severities.length; i++) ('$i', severities[i])]),
              ],
              rowsFor: (f) => [
                for (final c in cases)
                  if ((f['state'] == null || (f['state'] == 'open') == (((c['status'] as int?) ?? 0) == 0)) &&
                      (f['category'] == null || '${(c['category'] as int?) ?? 0}' == f['category']) &&
                      (f['severity'] == null || '${(c['severity'] as int?) ?? 0}' == f['severity']))
                    c,
              ],
              keyOf: (c) => hexOf(c['id']),
              actions: [
                if (s.access.anywhere('cases', 'close'))
                  BulkAction<Map<String, Object?>>(
                    icon: Icons.check_circle_outline,
                    label: 'Close',
                    done: 'closed',
                    reason: (c) => ((c['status'] as int?) ?? 0) != 0 ? 'already closed' : (c['decision'] == null ? 'no decision recorded yet' : null),
                    run: (c) async {
                      closeCaseNow(s, c['id'] as List<int>);
                      return null;
                    },
                  ),
                if (s.access.anywhere('cases', 'reopen'))
                  BulkAction<Map<String, Object?>>(
                    icon: Icons.undo,
                    label: 'Reopen',
                    done: 'reopened',
                    reason: (c) => ((c['status'] as int?) ?? 0) == 0 ? 'already open' : null,
                    run: (c) async {
                      reopenCaseNow(s, c['id'] as List<int>);
                      return null;
                    },
                  ),
              ],
              empty: Group(
                title: 'Cases',
                empty: 'No open cases. Tap + to open one.',
                trailing: s.access.anywhere('cases', 'open') ? PlusButton(tooltip: 'Open a case', make: const Make('incidents'), onPressed: () => go(context, const CaseFormPage())) : null,
                children: const [],
              ),
              builder: (context, rows, sel) => Group(
                title: 'Cases',
                trailing: s.access.anywhere('cases', 'open') ? PlusButton(tooltip: 'Open a case', make: const Make('incidents'), onPressed: () => go(context, const CaseFormPage())) : null,
                children: [
                  for (final c in rows)
                    SelectableItem(
                      id: hexOf(c['id']),
                      item: Item(
                        icon: ((c['status'] as int?) ?? 0) == 0 ? Icons.flag_outlined : Icons.check_circle_outline,
                        tint: ((c['status'] as int?) ?? 0) != 0 ? Tint.muted : (((c['severity'] as int?) ?? 0) >= 2 ? Tint.red : Tint.ink),
                        title: '${c['what']}',
                        meta: '${((c['status'] as int?) ?? 0) == 0 ? 'Open' : 'Closed'} · ${categories[((c['category'] as int?) ?? 0).clamp(0, 4)]} · ${severities[((c['severity'] as int?) ?? 0).clamp(0, 3)]} · ${shortDate(c['happened'] as int?)}${c['place'] != null ? ' · ${c['place']}' : ''}',
                        chevron: true,
                        onTap: () => go(context, CasePage(id: c['id'] as List<int>)),
                      ),
                    ),
                ],
              ),
            ),
            Group(
              title: 'Repeated offences',
              empty: 'Nobody has done more than one in the last year.',
              children: [for (final r in repeats) Item(icon: Icons.history, tint: r.$3 >= 3 ? Tint.red : Tint.amber, title: r.$2, meta: 'In the last year', right: '${r.$3} cases')],
            ),
            Group(
              title: 'Punishment levels',
              empty: 'No levels yet. Tap + to add one.',
              trailing: s.access.anywhere('levels', 'add') ? PlusButton(tooltip: 'Add a level', onPressed: () => _level(context)) : null,
              children: [for (final l in levels) Item(icon: Icons.gavel_outlined, tint: Tint.muted, title: '${l['name']}', meta: l['description'] as String?, right: 'Level ${l['rank']}', onTap: s.access.anywhere('levels', 'edit') ? () => _level(context, row: l) : null)],
            ),
          ],
        );
      },
    );
  }

  Future<void> _level(BuildContext context, {Map<String, Object?>? row}) {
    final s = School.of(context);
    final name = TextEditingController(text: '${row?['name'] ?? ''}'), rank = TextEditingController(text: '${row?['rank'] ?? ''}'), about = TextEditingController(text: '${row?['description'] ?? ''}');
    return sheet<void>(
      context,
      title: row == null ? 'Add a level' : 'Level',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Field(label: 'Name', child: TextField(controller: name, decoration: box(hint: 'For example: Warning'))),
          Field(label: 'Level', hint: '0 to 20, higher is heavier', child: TextField(controller: rank, keyboardType: TextInputType.number, decoration: box(hint: '1'))),
          Field(label: 'What it means', child: TextField(controller: about, decoration: box(hint: 'Optional'))),
          SheetButtons(
            primary: 'Save',
            onPrimary: () {
              final n = name.text.trim(), r = int.tryParse(rank.text.trim());
              if (n.isEmpty || r == null || r < 0 || r > 20) return;
              final d = about.text.trim().isEmpty ? null : about.text.trim();
              if (row == null) {
                final id = newId();
                s.sync.act('levels', 'add', LevelsAdd(id: id, name: n, rank: Int64(r), description: d), what: 'Added the level $n', local: (l) => l.put('levels', {'id': id, 'name': n, 'rank': r, 'description': d, 'position': 0}));
              } else {
                s.sync.act('levels', 'edit', LevelsEdit(id: row['id'] as List<int>, name: n, rank: Int64(r), description: d), what: 'Changed the level $n', local: (l) => upd(l, s.db, 'levels', {'id': row['id'], 'name': n, 'rank': r, 'description': d}));
              }
              Navigator.of(c).pop();
            },
            secondary: row != null && s.access.anywhere('levels', 'remove') ? 'Remove' : null,
            onSecondary: () {
              s.sync.act('levels', 'remove', LevelsRemove(id: row!['id'] as List<int>), what: 'Removed the level ${row['name']}', local: (l) => l.remove('levels', {'id': row['id']}));
              Navigator.of(c).pop();
            },
          ),
        ],
      ),
    );
  }
}

/// Open a case: what happened, when, where, category and severity, and each student with their part.
class CaseFormPage extends StatefulWidget {
  const CaseFormPage({super.key});
  @override
  State<CaseFormPage> createState() => _CaseFormPageState();
}

class _CaseFormPageState extends State<CaseFormPage> {
  final what = TextEditingController(), place = TextEditingController();
  final students = <(StudentHit, int)>[];
  int category = 0, severity = 0;
  DateTime when_ = DateTime.now();
  bool saved = false;

  @override
  void dispose() {
    what.dispose();
    place.dispose();
    super.dispose();
  }

  bool get ok => students.isNotEmpty && what.text.trim().isNotEmpty;

  void _save() {
    final s = School.of(context);
    final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
    final ids = [for (final _ in students) newId()];
    final p = place.text.trim().isEmpty ? null : place.text.trim();
    s.sync.act(
      'cases',
      'open',
      CasesOpen(id: id, what: what.text.trim(), happened: Int64(when_.millisecondsSinceEpoch), place: p, category: Int64(category), severity: Int64(severity), ids: ids, students: [for (final e in students) bytesOf(e.$1.id)], parts: [for (final e in students) Int64(e.$2)]),
      what: 'Opened a case',
      local: (l) {
        l.put('cases', {'id': id, 'what': what.text.trim(), 'happened': when_.millisecondsSinceEpoch, 'place': p, 'category': category, 'severity': severity, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
        for (var i = 0; i < students.length; i++) {
          l.put('incidents', {'id': ids[i], 'event': id, 'student': bytesOf(students[i].$1.id), 'kind': category, 'description': what.text.trim(), 'part': students[i].$2, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
        }
      },
    );
    setState(() => saved = true);
    done('Case opened.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  @override
  Widget build(BuildContext context) => LeaveGuard(
    dirty: !saved && (what.text.isNotEmpty || students.isNotEmpty),
    child: DrillPage(
      title: 'Open a case',
      action: 'Open',
      onAction: ok ? _save : null,
      children: [
        const SizedBox(height: 14),
        FormWidth(
          children: [
            Field(label: 'What happened', child: TextField(controller: what, minLines: 2, maxLines: 6, decoration: box(hint: 'Say what happened, not who is to blame'), onChanged: (_) => setState(() {}))),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: WordSelect(label: 'Where', value: place.text.isEmpty ? null : place.text, options: incidentPlaces, used: used(School.of(context).db, 'cases', 'place'), clearLabel: 'Not said', onChanged: (v) => setState(() => place.text = v ?? '')),
            ),
            Field(
              label: 'When',
              child: PickField(
                value: shortDate(when_.millisecondsSinceEpoch),
                icon: Icons.event,
                onTap: () async {
                  final d = await showDatePicker(context: context, initialDate: when_, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now());
                  if (d != null) setState(() => when_ = d);
                },
              ),
            ),
            Field(label: 'Kind', child: Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < categories.length; i++) Toggle(categories[i], on: category == i, onTap: () => setState(() => category = i))])),
            Field(label: 'How bad', child: Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < severities.length; i++) Toggle(severities[i], on: severity == i, onTap: () => setState(() => severity = i))])),
            Group(
              title: 'Students',
              top: 8,
              empty: 'Nobody yet. Tap + to add a student.',
              trailing: PlusButton(
                tooltip: 'Add a student',
                onPressed: () async {
                  final h = await pickStudent(context, exclude: {for (final e in students) e.$1.id});
                  if (h != null) setState(() => students.add((h, 0)));
                },
              ),
              children: [
                for (var i = 0; i < students.length; i++)
                  Item(
                    icon: Icons.person_outline,
                    leading: PersonPhoto(kind: PersonKind.student, id: students[i].$1.id, name: students[i].$1.name, size: 36),
                    title: students[i].$1.name,
                    meta: students[i].$1.line,
                    tag: parts[students[i].$2],
                    action: 'Part',
                    onAction: () => setState(() => students[i] = (students[i].$1, (students[i].$2 + 1) % 3)),
                    trailing: IconButton(tooltip: 'Remove', onPressed: () => setState(() => students.removeAt(i)), icon: const Icon(Icons.close, size: 18)),
                  ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}

/// One case: its students, statements, contacts, hearing, decision, damage and closing.
class CasePage extends StatelessWidget {
  const CasePage({super.key, required this.id});
  final List<int> id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, Map<String, Object?>)>(
      tables: const {'cases', 'incidents', 'statements', 'contacts', 'damages', 'levels', 'students'},
      query: (db, s) => (
        db.first('SELECT * FROM cases WHERE id = ?', [id]),
        db.select('$_incidentSql WHERE i.event = ? ORDER BY st.name', [id]),
        db.select('SELECT * FROM statements WHERE event = ? ORDER BY created', [id]),
        db.select('SELECT c.*, st.name AS sname FROM contacts c JOIN students st ON st.id = c.student WHERE c.event = ? ORDER BY c.time DESC', [id]),
        db.select('SELECT * FROM damages WHERE event = ?', [id]),
        {for (final l in db.select('SELECT id, name FROM levels')) hexOf(l['id']): l['name']},
      ),
      builder: (context, v) {
        final (c, people, statements, contacts, damages, levelNames) = v;
        if (c == null) return const DrillPage(title: 'Case', children: [Padding(padding: EdgeInsets.all(24), child: Text('This case is no longer here.'))]);
        final closed = c['status'] == 1;
        return DrillPage(
          title: 'Case',
          subtitle: '${categories[((c['category'] as int?) ?? 0).clamp(0, 4)]} · ${severities[((c['severity'] as int?) ?? 0).clamp(0, 3)]} · ${shortDate(c['happened'] as int?)}',
          action: closed ? (s.access.anywhere('cases', 'reopen') ? 'Reopen' : null) : (s.access.anywhere('cases', 'close') ? 'Close' : null),
          onAction: () => closed ? _reopen(context, c) : _close(context, c),
          children: [
            const SizedBox(height: 10),
            Item(
              icon: Icons.flag_outlined,
              title: '${c['what']}',
              meta: [if (c['place'] != null) c['place'], closed ? 'Closed' : 'Open'].join(' · '),
              action: !closed && s.access.anywhere('cases', 'edit') ? 'Edit' : null,
              onAction: () => _edit(context, c),
            ),
            Group(
              title: 'Students',
              empty: 'Nobody in this case.',
              trailing: !closed && s.access.anywhere('cases', 'add') ? PlusButton(tooltip: 'Add a student', onPressed: () => _addStudent(context, c, people)) : null,
              children: [
                for (final p in people)
                  Item(
                    icon: Icons.person_outline,
                    leading: PersonPhoto(kind: PersonKind.student, id: hexOf(p['student']), name: '${p['sname']}', size: 36),
                    tint: p['part'] == 0 ? Tint.red : Tint.ink,
                    title: '${p['sname']}',
                    meta: [
                      parts[((p['part'] as int?) ?? 0).clamp(0, 2)],
                      if (p['action'] != null) decisions[((p['action'] as int?) ?? 0).clamp(0, 4)],
                      if (p['level'] != null) '${levelNames[hexOf(p['level'])] ?? 'Level'}',
                      if (p['action'] != null) p['done'] != null ? 'served' : 'not served yet',
                      if (p['ruling'] == 0) 'appeal waiting',
                      if (p['ruling'] == 1) 'appeal turned down',
                      if (p['ruling'] == 2) 'appeal accepted',
                      if (p['notified'] != null) 'guardians told',
                    ].join(' · '),
                    chevron: true,
                    onTap: () => _student(context, p),
                  ),
              ],
            ),
            Group(
              title: 'Hearing and decision',
              children: [
                Item(
                  icon: Icons.gavel_outlined,
                  tint: Tint.muted,
                  title: c['hearing'] == null ? 'No hearing yet' : 'Hearing ${shortDate(c['hearing'] as int?)}',
                  meta: (c['heard'] as String?) ?? (closed || !s.access.anywhere('cases', 'hearing') ? null : 'Tap to set the day'),
                  onTap: !closed && s.access.anywhere('cases', 'hearing') ? () => _hearing(context, c) : null,
                ),
                Item(
                  icon: Icons.check_circle_outline,
                  tint: c['decision'] == null ? Tint.amber : Tint.teal,
                  title: (c['decision'] as String?) ?? 'No decision yet',
                  meta: c['follow'] == null ? null : 'Follow-up ${shortDate(c['follow'] as int?)}',
                  onTap: !closed && s.access.anywhere('cases', 'decide') ? () => _decide(context, c) : null,
                ),
                if (!closed && s.access.anywhere('incidents', 'decide')) Item(icon: Icons.flag_outlined, tint: Tint.muted, title: 'Decide the action', meta: 'Warning, detention, suspension', chevron: true, onTap: () => openDecide(context, hexOf(id))),
              ],
            ),
            if (s.access.anywhere('statements', 'view'))
              Group(
                title: 'Statements',
                empty: 'No statements. Tap + to add one.',
                trailing: s.access.anywhere('statements', 'add') ? PlusButton(tooltip: 'Add a statement', onPressed: () => _statement(context, c, people)) : null,
                children: [
                  for (final t in statements)
                    Item(
                      icon: Icons.format_quote_outlined,
                      tint: Tint.muted,
                      title: '${t['speaker'] ?? 'Someone'}',
                      meta: '${t['body']}',
                      onTap: !closed && s.access.anywhere('statements', 'remove') ? () => _removeStatement(context, t) : null,
                    ),
                ],
              ),
            if (s.access.anywhere('cases', 'view') || s.access.anywhere('cases', 'list')) _evidence(context, c, closed),
            if (s.access.anywhere('contacts', 'view'))
              Group(
                title: 'Guardian contact',
                empty: 'No contact yet. Tap + to log one.',
                trailing: s.access.anywhere('contacts', 'log') && people.isNotEmpty ? PlusButton(tooltip: 'Log a contact', onPressed: () => _contact(context, c, people)) : null,
                children: [for (final t in contacts) Item(icon: Icons.call_outlined, leading: studentFace(t['student'], t['sname']), tint: Tint.muted, title: '${contactKinds[((t['kind'] as int?) ?? 0).clamp(0, 3)]} · ${t['sname']}', meta: '${t['note']}', right: shortDate(t['time'] as int?))],
              ),
            Group(
              title: 'Damage and loss',
              empty: 'None reported.',
              trailing: s.access.anywhere('damages', 'report') ? PlusButton(tooltip: 'Report damage', make: const Make('damages'), onPressed: () => go(context, DamageFormPage(event: id, students: [for (final p in people) if (p['part'] == 0) StudentHit(hexOf(p['student']), '${p['sname']}', 0, '')]))) : null,
              children: [for (final d in damages) Item(icon: Icons.rule_outlined, tint: d['state'] == 1 ? Tint.red : Tint.amber, title: '${d['label']}', meta: d['state'] == 0 ? 'Waiting for approval' : d['state'] == 1 ? 'Approved' : 'Cancelled', right: s.cash((d['cost'] as int?) ?? 0))],
            ),
          ],
        );
      },
    );
  }

  /// Photos of the evidence: the ones the school holds (cases.files), the ones waiting on this device, and Add.
  Widget _evidence(BuildContext context, Map<String, Object?> c, bool closed) {
    final s = School.of(context);
    final hex = hexOf(id);
    final held = caseFiles(c['files']);
    final canAdd = !closed && s.access.anywhere('cases', 'evidence');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Group(
        title: 'Evidence',
        empty: canAdd ? 'No photos. Tap + to add one.' : 'No photos.',
        trailing: canAdd ? PlusButton(tooltip: 'Add a photo', onPressed: () => _addEvidence(context)) : null,
        children: [
          for (final f in held) Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 8), child: SchoolPhoto(path: 'cases/$hex/evidence/$f')),
        ],
      ),
      QueuedPhotos(under: 'cases/$hex/evidence/', title: 'Evidence on this device'),
    ]);
  }

  Future<void> _addEvidence(BuildContext context) async {
    final s = School.of(context);
    final bytes = await choosePhoto(context, title: 'Evidence');
    if (bytes == null) return;
    await queuePhoto(s.sync, 'cases/${hexOf(id)}/evidence/${hexOf(newId())}', bytes, name: 'Evidence.png');
    done(s.sync.online ? 'Photo is being sent.' : 'Photo saved. It is sent when you are online.', offline: !s.sync.online);
  }

  Future<void> _edit(BuildContext context, Map<String, Object?> c) async {
    final s = School.of(context);
    final ok = await openForm(context, title: 'Change case', submit: 'Save', fields: [
      FieldSpec('what', 'What happened', type: FieldType.textarea, required: true, max: 1000, value: c['what']),
      FieldSpec('happened', 'Day', type: FieldType.date, required: true, value: c['happened']),
      FieldSpec('place', 'Where', type: FieldType.select, value: c['place'], options: [for (final w in {...incidentPlaces, ...used(s.db, 'cases', 'place'), if (c['place'] != null) '${c['place']}'}) (w, w)]),
      FieldSpec('category', 'Kind', type: FieldType.select, required: true, value: '${c['category'] ?? 0}', options: [for (var i = 0; i < categories.length; i++) ('$i', categories[i])]),
      FieldSpec('severity', 'How serious', type: FieldType.select, required: true, value: '${c['severity'] ?? 0}', options: [for (var i = 0; i < severities.length; i++) ('$i', severities[i])]),
      FieldSpec('follow', 'Follow up on', type: FieldType.date, value: c['follow']),
    ], onSubmit: (v) async {
      final what = v.text('what')!, place = v.text('place'), cat = int.parse(v.text('category') ?? '0'), sev = int.parse(v.text('severity') ?? '0');
      final day = v.ms('happened')!, follow = v.ms('follow');
      s.sync.act('cases', 'edit', CasesEdit(id: id, what: what, happened: Int64(day), place: place, category: Int64(cat), severity: Int64(sev), follow: follow == null ? null : Int64(follow)), what: 'Changed the case',
          local: (l) => upd(l, s.db, 'cases', {'id': id, 'what': what, 'happened': day, 'place': place, 'category': cat, 'severity': sev, 'follow': follow, 'updated': DateTime.now().millisecondsSinceEpoch}));
    });
    if (ok) done('Case changed.', offline: !s.sync.online);
  }

  Future<void> _removeStatement(BuildContext context, Map<String, Object?> t) async {
    final s = School.of(context);
    if (!await confirm(context, title: 'Remove this statement?', body: 'It is taken off the case.', yes: 'Remove', danger: true)) return;
    s.sync.act('statements', 'remove', StatementsRemove(id: t['id'] as List<int>), what: 'Removed a statement', local: (l) => l.remove('statements', {'id': t['id']}));
    done('Removed.', offline: !s.sync.online);
  }

  void _close(BuildContext context, Map<String, Object?> c) {
    final s = School.of(context);
    if (c['decision'] == null) {
      toast('Record the decision before closing.');
      return;
    }
    s.sync.act('cases', 'close', CasesClose(id: id), what: 'Closed the case', local: (l) => upd(l, s.db, 'cases', {'id': id, 'status': 1, 'updated': DateTime.now().millisecondsSinceEpoch}));
  }

  void _reopen(BuildContext context, Map<String, Object?> c) {
    final s = School.of(context);
    s.sync.act('cases', 'reopen', CasesReopen(id: id), what: 'Reopened the case', local: (l) => upd(l, s.db, 'cases', {'id': id, 'status': 0, 'updated': DateTime.now().millisecondsSinceEpoch}));
  }

  Future<void> _hearing(BuildContext context, Map<String, Object?> c) async {
    final s = School.of(context);
    final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (d == null) return;
    s.sync.act('cases', 'hearing', CasesHearing(id: id, hearing: Int64(d.millisecondsSinceEpoch)), what: 'Set the hearing', local: (l) => upd(l, s.db, 'cases', {'id': id, 'hearing': d.millisecondsSinceEpoch}));
  }

  Future<void> _decide(BuildContext context, Map<String, Object?> c) {
    final s = School.of(context);
    final t = TextEditingController(text: '${c['decision'] ?? ''}');
    return sheet<void>(
      context,
      title: 'Decision',
      builder: (x) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Field(label: 'Decision', child: TextField(controller: t, minLines: 2, maxLines: 6, decoration: box(hint: 'What the school decided'))),
          SheetButtons(
            primary: 'Save',
            onPrimary: () {
              if (t.text.trim().isEmpty) return;
              s.sync.act('cases', 'decide', CasesDecide(id: id, decision: t.text.trim()), what: 'Recorded the decision', local: (l) => upd(l, s.db, 'cases', {'id': id, 'decision': t.text.trim(), 'updated': DateTime.now().millisecondsSinceEpoch}));
              Navigator.of(x).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _addStudent(BuildContext context, Map<String, Object?> c, List<Map<String, Object?>> people) async {
    final s = School.of(context);
    final h = await pickStudent(context, exclude: {for (final p in people) hexOf(p['student'])});
    if (h == null) return;
    final nid = newId(), now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act('cases', 'add', CasesAdd(id: nid, event: id, student: bytesOf(h.id), part: Int64(2)), what: 'Added ${h.name} to the case', local: (l) => l.put('incidents', {'id': nid, 'event': id, 'student': bytesOf(h.id), 'kind': c['category'], 'description': c['what'], 'part': 2, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now}));
  }

  Future<void> _statement(BuildContext context, Map<String, Object?> c, List<Map<String, Object?>> people) {
    final s = School.of(context);
    final who = TextEditingController(), body = TextEditingController();
    return sheet<void>(
      context,
      title: 'Add a statement',
      builder: (x) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Field(label: 'From', child: TextField(controller: who, decoration: box(hint: 'Who said it'))),
          Field(label: 'Said', child: TextField(controller: body, minLines: 2, maxLines: 6, decoration: box(hint: 'What they said'))),
          SheetButtons(
            primary: 'Add',
            onPrimary: () {
              if (body.text.trim().isEmpty) return;
              final nid = newId();
              final sp = who.text.trim().isEmpty ? null : who.text.trim();
              s.sync.act('statements', 'add', StatementsAdd(id: nid, event: id, speaker: sp, body: body.text.trim()), what: 'Added a statement', local: (l) => l.put('statements', {'id': nid, 'event': id, 'speaker': sp, 'body': body.text.trim(), 'staff': s.meBytes, 'created': DateTime.now().millisecondsSinceEpoch}));
              Navigator.of(x).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _contact(BuildContext context, Map<String, Object?> c, List<Map<String, Object?>> people) {
    final s = School.of(context);
    final note = TextEditingController();
    var who = people.first, kind = 0;
    return sheet<void>(
      context,
      title: 'Log a contact',
      builder: (x) => StatefulBuilder(
        builder: (x, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in people) Choice(title: '${p['sname']}', meta: "Student's guardian", selected: who == p, onTap: () => set(() => who = p)),
            Field(label: 'How', child: Wrap(spacing: 8, children: [for (var i = 0; i < contactKinds.length; i++) Toggle(contactKinds[i], on: kind == i, onTap: () => set(() => kind = i))])),
            Field(label: 'What was said', child: TextField(controller: note, minLines: 2, maxLines: 5, decoration: box(hint: 'What was said or agreed'))),
            SheetButtons(
              primary: 'Log',
              onPrimary: () {
                if (note.text.trim().isEmpty) return;
                final nid = newId(), now = DateTime.now().millisecondsSinceEpoch;
                s.sync.act('contacts', 'log', ContactsLog(id: nid, student: who['student'] as List<int>, event: id, kind: Int64(kind), note: note.text.trim(), time: Int64(now)), what: 'Logged a contact', local: (l) => l.put('contacts', {'id': nid, 'student': who['student'], 'event': id, 'kind': kind, 'note': note.text.trim(), 'staff': s.meBytes, 'time': now}));
                Navigator.of(x).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// One student's part: set the part and level, mark served, tell guardians, rule on an appeal.
  Future<void> _student(BuildContext context, Map<String, Object?> p) {
    final s = School.of(context);
    final iid = p['id'] as List<int>;
    final levels = s.db.select('SELECT * FROM levels ORDER BY rank, name');
    final now = DateTime.now().millisecondsSinceEpoch;
    return sheet<void>(
      context,
      title: '${p['sname']}',
      builder: (x) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.access.anywhere('incidents', 'part'))
            Field(
              label: 'Part',
              child: Wrap(spacing: 8, children: [
                for (var i = 0; i < parts.length; i++)
                  Toggle(parts[i], on: p['part'] == i, onTap: () {
                    s.sync.act('incidents', 'part', IncidentsPart(id: iid, part: Int64(i)), what: 'Set a part', local: (l) => upd(l, s.db, 'incidents', {'id': iid, 'part': i, 'updated': now}));
                    Navigator.of(x).pop();
                  }),
              ]),
            ),
          if (s.access.anywhere('incidents', 'level') && levels.isNotEmpty) ...[
            const SubTitle('Level'),
            for (final l in levels)
              Choice(title: '${l['name']}', meta: 'Level ${l['rank']}', selected: sameId(p['level'], l['id']), onTap: () {
                s.sync.act('incidents', 'level', IncidentsLevel(id: iid, level: l['id'] as List<int>), what: 'Set the level', local: (r) => upd(r, s.db, 'incidents', {'id': iid, 'level': l['id'], 'updated': now}));
                Navigator.of(x).pop();
              }),
          ],
          if (p['action'] != null && s.access.anywhere('incidents', 'served'))
            Item(icon: Icons.check_circle_outline, tint: p['done'] != null ? Tint.teal : Tint.amber, title: p['done'] != null ? 'Served' : 'Not served yet', action: p['done'] != null ? 'Undo' : 'Served', onAction: () {
              final on = p['done'] == null;
              s.sync.act('incidents', 'served', IncidentsServed(id: iid, done: on), what: on ? 'Marked as served' : 'Marked as not served', local: (l) => upd(l, s.db, 'incidents', {'id': iid, 'done': on ? now : null, 'updated': now}));
              Navigator.of(x).pop();
            }),
          if (p['action'] != null && p['notified'] == null && s.access.anywhere('incidents', 'notify'))
            Item(icon: Icons.notifications_none, tint: Tint.muted, title: 'Guardians not told yet', action: 'Tell', onAction: () {
              s.sync.act('incidents', 'notify', IncidentsNotify(id: iid), what: 'Told the guardians', local: (l) => upd(l, s.db, 'incidents', {'id': iid, 'notified': now, 'updated': now}));
              Navigator.of(x).pop();
            }),
          if (p['appeal'] != null) Item(icon: Icons.undo, tint: Tint.amber, title: 'Appeal', meta: '${p['appeal']}'),
          if (p['ruling'] == 0 && s.access.anywhere('incidents', 'rule')) ...[
            Choice(title: 'Turn the appeal down', selected: false, onTap: () {
              s.sync.act('incidents', 'rule', IncidentsRule(id: iid, ruling: Int64(1)), what: 'Ruled on the appeal', local: (l) => upd(l, s.db, 'incidents', {'id': iid, 'ruling': 1, 'updated': now}));
              Navigator.of(x).pop();
            }),
            Choice(title: 'Accept the appeal', selected: false, onTap: () {
              s.sync.act('incidents', 'rule', IncidentsRule(id: iid, ruling: Int64(2)), what: 'Ruled on the appeal', local: (l) => upd(l, s.db, 'incidents', {'id': iid, 'ruling': 2, 'updated': now}));
              Navigator.of(x).pop();
            }),
          ],
        ],
      ),
    );
  }
}

/// The file ids of a case's evidence (cases.files is a JSON list of {id, type, size, time}).
List<String> caseFiles(Object? json) {
  if (json is! String || json.isEmpty) return const [];
  try {
    return [for (final x in jsonDecode(json) as List) x is Map ? '${x['id']}' : '$x'.split('/').last];
  } catch (_) {
    return const [];
  }
}

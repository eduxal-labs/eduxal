// Office > Students: every enrolled student with class, guardians and balance; search and a class
// filter. Phone: tiles, a search field, stacked rows, "Admit a student" fixed at the bottom.
// Desktop: tiles, a real table, recent admissions and notes in the rail. The admit form and one
// student's staff page are in office_a_students.dart; transfers (in progress, receive a student)
// in transfers.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_students.dart';
import 'transfers.dart';

const studentTables = {'students', 'placements', 'guardians', 'users', 'memberships', 'invoices', 'settlements', 'streams', 'identifiers', 'changes', 'transfers'};

class StudentRow {
  const StudentRow(this.id, this.name, this.number, this.stream, this.klass, this.guardians, this.inApp, this.balance, this.created, this.waiting);
  final String id;
  final String name;
  final int number;
  final String? stream;
  final String klass;
  final String guardians;
  final int inApp;
  final int balance;
  final int created;
  final bool waiting;
}

/// What a student owes: invoices less waivers, less what was paid against them.
const balanceSql =
    '(SELECT coalesce(sum(i.total - coalesce(i.waived, 0)), 0) FROM invoices i WHERE i.student = st.id) - '
    '(SELECT coalesce(sum(se.amount), 0) FROM settlements se JOIN invoices i ON i.id = se.invoice WHERE i.student = st.id)';

List<StudentRow> studentRows(Db db) {
  final wait = waitingIds(db, 'students');
  final names = <String, String>{};
  return [
    for (final r in db.select(
      'SELECT st.id, st.name, st.number, st.created, p.stream, '
      "(SELECT group_concat(CASE WHEN instr(u.name, ' ') > 0 THEN substr(u.name, 1, instr(u.name, ' ') - 1) ELSE u.name END, ' · ') FROM guardians g JOIN users u ON u.id = g.user WHERE g.student = st.id) AS guardians, "
      '(SELECT count(*) FROM guardians g JOIN memberships m ON m.user = g.user AND m.status = 1 WHERE g.student = st.id) AS inapp, '
      '$balanceSql AS balance '
      'FROM students st LEFT JOIN placements p ON p.student = st.id AND p."left" IS NULL WHERE st.status = 0 ORDER BY st.name',
    ))
      StudentRow(
        hexOf(r['id']),
        r['name'] as String,
        (r['number'] as int?) ?? 0,
        r['stream'] == null ? null : hexOf(r['stream']),
        r['stream'] == null ? 'No class' : names.putIfAbsent(hexOf(r['stream']), () => streamName(db, hexOf(r['stream']))),
        (r['guardians'] as String?) ?? '',
        (r['inapp'] as int?) ?? 0,
        (r['balance'] as int?) ?? 0,
        (r['created'] as int?) ?? 0,
        wait.contains(hexOf(r['id'])),
      ),
  ];
}

class StudentsArea extends StatefulWidget {
  const StudentsArea({super.key});
  @override
  State<StudentsArea> createState() => _StudentsAreaState();
}

class _StudentsAreaState extends State<StudentsArea> {
  String _q = '';
  String? _class;
  bool _noGuardian = false;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canAdmit = s.access.anywhere('students', 'admit');
    return SchoolWatch<List<StudentRow>>(
      tables: studentTables,
      query: (db, s) => studentRows(db),
      builder: (context, all) {
        final wide = isWide(context);
        final week = DateTime.now().millisecondsSinceEpoch - 7 * 86400000;
        final fresh = all.where((r) => r.created > week).toList()..sort((a, b) => b.created.compareTo(a.created));
        final noApp = all.where((r) => r.inApp == 0).length;
        final classes = {for (final r in all) if (r.stream != null) r.stream!: r.klass};
        final q = _q.toLowerCase();
        final rows = [
          for (final r in all)
            if ((q.isEmpty || r.name.toLowerCase().contains(q) || '${r.number}'.contains(q)) && (_class == null || r.stream == _class) && (!_noGuardian || r.inApp == 0)) r,
        ];
        void admit() => go(context, const AdmitPage());
        final tiles = Tiles([
          TileData('Enrolled', '${all.length}', note: fresh.isEmpty ? 'None new this week' : '${fresh.length} new this week'),
          TileData(
            'No guardian in the app',
            '$noApp',
            note: _noGuardian ? 'Showing only these' : 'Tap to see them',
            tint: noApp > 0 ? Tint.amber : Tint.muted,
            onTap: () => setState(() => _noGuardian = !_noGuardian),
          ),
          TileData('Classes', '${classes.length}', note: '${(all.length / (classes.isEmpty ? 1 : classes.length)).round()} students each on average'),
        ]);
        final sortedClasses = classes.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
        final active = (_class != null ? 1 : 0) + (_noGuardian ? 1 : 0);
        Future<void> pickFilter() async {
          await openSheet<void>(
            context,
            title: 'Filter students',
            builder: (c) => StatefulBuilder(
              builder: (c, set) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(padding: EdgeInsets.only(left: 6, bottom: 10), child: GroupTitle('Class')),
                  CardList([
                    for (final e in [const MapEntry<String?, String>(null, 'All classes'), ...sortedClasses])
                      Item(
                        icon: _class == e.key ? LucideIcons.circleCheck : LucideIcons.circle,
                        tint: _class == e.key ? Tint.teal : Tint.muted,
                        title: e.value,
                        onTap: () {
                          setState(() => _class = e.key);
                          Navigator.of(c).pop();
                        },
                      ),
                  ]),
                  const SizedBox(height: 18),
                  CardList([
                    SwitchListTile(
                      value: _noGuardian,
                      title: Text('Only students with no guardian in the app', style: Ex.text(size: 15, color: Ex.ink)),
                      onChanged: (v) {
                        setState(() => _noGuardian = v);
                        set(() {});
                      },
                    ),
                  ]),
                ],
              ),
            ),
          );
        }

        // search with a filter button beside it; chosen filters show as removable chips, nothing otherwise
        final filters = Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: wide ? 360 : double.infinity,
                        child: TextField(
                          decoration: const InputDecoration(prefixIcon: Icon(Icons.search, size: 20), hintText: 'Name or admission number', isDense: true),
                          onChanged: (v) => setState(() => _q = v.trim()),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Filter',
                    onPressed: pickFilter,
                    icon: Badge(isLabelVisible: active > 0, label: Text('$active'), backgroundColor: Ex.tealInk, child: const Icon(LucideIcons.listFilter, size: 20)),
                  ),
                ],
              ),
              if (active > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_class != null) InputChip(label: Text(classes[_class] ?? 'Class'), onDeleted: () => setState(() => _class = null)),
                      if (_noGuardian) InputChip(label: const Text('No guardian in the app'), onDeleted: () => setState(() => _noGuardian = false)),
                    ],
                  ),
                ),
            ],
          ),
        );
        String guardians(StudentRow r) => r.guardians.isEmpty ? 'None in the app' : r.guardians;
        final list = wide
            ? Padding(
                padding: const EdgeInsets.only(top: 14),
                child: ATable(
                  columns: const [('Student', 15), ('Adm', 5), ('Class', 7), ('Guardians', 13), ('Balance', 9)],
                  empty: 'No student matches.',
                  rows: [
                    for (final r in rows)
                      ARow(
                        [
                          nameCell(r.name, waiting: r.waiting),
                          cell('${r.number}', muted: true),
                          cell(r.klass),
                          cell(guardians(r), tint: r.guardians.isEmpty ? Tint.amber : null, muted: r.guardians.isNotEmpty),
                          cell(s.cash(r.balance), tint: r.balance > 0 ? Tint.red : null, muted: r.balance <= 0),
                        ],
                        onTap: () => openStudentPage(context, r.id),
                      ),
                  ],
                ),
              )
            : Group(
                title: '${rows.length} of ${all.length} students',
                top: 14,
                empty: 'No student matches.',
                children: [
                  for (final r in rows.take(200))
                    Item(
                      icon: Icons.person_outline,
                      leading: Face(r.name),
                      title: r.name,
                      waiting: r.waiting,
                      meta: '${r.number} · ${r.klass} · ${guardians(r)}',
                      right: r.balance > 0 ? s.cash(r.balance) : null,
                      rightTint: Tint.red,
                      onTap: () => openStudentPage(context, r.id),
                    ),
                ],
              );
        final canClaim = s.access.anywhere('transfers', 'claim');
        final recent = Group(
          title: 'New this week',
          top: wide ? 0 : 22,
          empty: 'Nobody admitted this week.',
          children: [for (final r in fresh.take(5)) Item(icon: Icons.person_add_alt, title: r.name, meta: '${r.klass} · ${ago(r.created)}', onTap: () => openStudentPage(context, r.id))],
        );
        const note = Note('Students do not sign in; their guardians do. Admitting a student invites the first guardian in the same step.', tint: Tint.muted);
        return SectionPage(
          fab: canAdmit ? areaFab(context, 'Admit a student', admit) : null,
          rail: wide ? narrow([const TransfersGroup(top: 0), const SizedBox(height: 8), recent, const SizedBox(height: 14), note]) : const [],
          children: [
            AreaHead(
              'Students',
              subtitle: '${plural(all.length, 'student')} · ${plural(classes.length, 'class', 'classes')}',
              action: canAdmit ? 'Admit a student' : null,
              onAction: admit,
              more: [if (wide && canClaim) OutlinedButton.icon(onPressed: () => openReceive(context), icon: const Icon(Icons.login, size: 18), label: const Text('Receive a student'))],
            ),
            const SizedBox(height: 18),
            tiles,
            if (!wide) const TransfersGroup(),
            filters,
            list,
            if (!wide) ...[recent, const SizedBox(height: 14), note],
          ],
        );
      },
    );
  }
}

AreaSummary studentsSummary(SchoolCtx s) {
  final n = s.db.count('SELECT count(*) FROM students WHERE status = 0');
  final fresh = s.db.count('SELECT count(*) FROM students WHERE status = 0 AND created > ?', [DateTime.now().millisecondsSinceEpoch - 7 * 86400000]);
  return AreaSummary('$n${fresh > 0 ? ' · $fresh new this week' : ''}');
}

/// START screens for this area.
void devStudents(BuildContext c, SchoolCtx s, String key) {
  switch (key) {
    case 'admit':
      devGo(c, s, const AdmitPage());
    case 'student':
      final r = s.db.first("SELECT id FROM students WHERE name = 'Amina Achieng'") ?? s.db.first('SELECT id FROM students LIMIT 1');
      if (r != null) devGo(c, s, StudentPage(student: hexOf(r['id'])));
    case 'receive':
      devGo(c, s, const ReceivePage());
    case 'transfer-out':
      final r = s.db.first('SELECT id FROM transfers WHERE way = 0 ORDER BY status = 1 DESC, created DESC LIMIT 1');
      if (r != null) devGo(c, s, TransferOfficePage(transfer: hexOf(r['id'])));
    case 'release':
      final r = s.db.first("SELECT id, name FROM students WHERE status = 0 AND NOT EXISTS (SELECT 1 FROM transfers t WHERE t.student = students.id AND t.status <= 3) ORDER BY name LIMIT 1");
      if (r != null) devGo(c, s, StudentPage(student: hexOf(r['id']), release: true));
    case 'guardian':
      final r = s.db.first("SELECT id, name FROM students WHERE name = 'Amina Achieng'") ?? s.db.first('SELECT id, name FROM students LIMIT 1');
      if (r != null) devGo(c, s, GuardianInvitePage(student: hexOf(r['id']), studentName: r['name'] as String));
  }
}

/// One student (staff view).
void openStudentPage(BuildContext context, String student) => go(context, StudentPage(student: student));

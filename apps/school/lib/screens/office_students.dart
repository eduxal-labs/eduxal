// Office > Students: every enrolled student with class, guardians and balance; search and a class
// filter. Content and actions only (the numbers are on Home): search, a filter button and a
// transfers button at its edge, then the list (phone rows, desktop table); admit is the + button. The admit form and one
// student's staff page are in office_a_students.dart; transfers (in progress, receive a student)
// in transfers.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/paging.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import '../ui/selection.dart';
import '../ui/summary.dart';
import '../ui/tabs_row.dart';
import 'boarding_data.dart';
import 'invoices_send.dart';
import 'records_data.dart' show boardingOn;
import 'records_kit.dart' show RIcons, pickAction, pickFrom;
import 'students_actions.dart';
import 'student_edit.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_students.dart';
import 'transfers.dart';

const studentTables = {'students', 'placements', 'guardians', 'users', 'memberships', 'invoices', 'settlements', 'streams', 'identifiers', 'changes', 'transfers'};

class StudentRow {
  const StudentRow(this.id, this.name, this.number, this.stream, this.klass, this.guardians, this.inApp, this.balance, this.created, this.waiting,
      {this.photo, this.gender = 0, this.boarder = false, this.bed = false, this.status = 0});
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
  final int? photo;
  final int gender;

  /// A boarder (said so, or has a bed), and has a bed now.
  final bool boarder;
  final bool bed;
  final int status;
}

/// What a student owes: invoices less waivers, less what was paid against them.
const balanceSql =
    '(SELECT coalesce(sum(i.total - coalesce(i.waived, 0)), 0) FROM invoices i WHERE i.student = st.id) - '
    '(SELECT coalesce(sum(se.amount), 0) FROM settlements se JOIN invoices i ON i.id = se.invoice WHERE i.student = st.id)';

/// The students on this device with their class, guardians and balance: the active ones, or all of them with [all].
List<StudentRow> studentRows(Db db, {bool all = false}) {
  final wait = waitingIds(db, 'students');
  final names = <String, String>{};
  return [
    for (final r in db.select(
      'SELECT st.id, st.name, st.number, st.created, st.photo, st.gender, st.status, p.stream, '
      "(SELECT group_concat(CASE WHEN instr(u.name, ' ') > 0 THEN substr(u.name, 1, instr(u.name, ' ') - 1) ELSE u.name END, ' · ') FROM guardians g JOIN users u ON u.id = g.user WHERE g.student = st.id) AS guardians, "
      '(SELECT count(*) FROM guardians g JOIN memberships m ON m.user = g.user AND m.status = 1 WHERE g.student = st.id) AS inapp, '
      '$balanceSql AS balance, $boarderSql AS boarder, $hasBedSql AS bed '
      'FROM students st LEFT JOIN placements p ON p.student = st.id AND p."left" IS NULL ${all ? '' : 'WHERE st.status = 0'} ORDER BY st.name',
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
        photo: r['photo'] as int?,
        gender: (r['gender'] as int?) ?? 0,
        boarder: r['boarder'] == 1,
        bed: r['bed'] == 1,
        status: (r['status'] as int?) ?? 0,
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

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final canAdmit = a.anywhere('students', 'admit');
    final boarding = boardingOn(s.db);
    final money = a.anywhere('invoices', 'list');
    return SchoolWatch<List<StudentRow>>(
      tables: {...studentTables, 'beds', 'keeping'},
      query: (db, s) => studentRows(db, all: true),
      builder: (context, everyone) {
        final wide = isWide(context);
        final all = [for (final r in everyone) if (r.status == 0) r];
        final classes = {
          for (final r in all)
            if (r.stream != null) r.stream!: r.klass,
        };
        final sortedClasses = classes.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
        final q = _q.toLowerCase();
        // a typed curriculum number (e.g. an assessment number) finds its student too
        final byNumber = q.length < 2
            ? const <String>{}
            : {
                for (final r in s.db.select('SELECT student FROM identifiers WHERE lower(value) LIKE ?', ['%$q%'])) hexOf(r['student']),
              };
        bool searched(StudentRow r) => q.isEmpty || r.name.toLowerCase().contains(q) || '${r.number}'.contains(q) || byNumber.contains(r.id);
        List<StudentRow> rowsFor(FilterState f) => [
          for (final r in everyone)
            if (searched(r) &&
                (f['status'] == null ? r.status == 0 : '${r.status}' == f['status']) &&
                (f['class'] == null || r.stream == f['class']) &&
                (f['gender'] == null || '${r.gender}' == f['gender']) &&
                (f['lodging'] == null || (f['lodging'] == 'boarder') == r.boarder) &&
                (f['bed'] != 'none' || (r.boarder && !r.bed)) &&
                (f['app'] != 'none' || r.inApp == 0) &&
                (f['fees'] != 'owing' || r.balance > 0))
              r,
        ];
        void admit() => go(context, const AdmitPage());
        if (all.isEmpty && everyone.isEmpty) {
          return SectionPage(
            children: [
              EmptyPage(
                icon: Icons.groups_outlined,
                title: 'No students yet',
                body: canAdmit ? 'Admit students one by one, or claim a student moving from another school with Transfers.' : 'Students show here once the school admits them.',
                addIcon: LucideIcons.userPlus,
                addLabel: 'Admit a student',
                onAdd: canAdmit ? admit : null,
                make: const Make('students'),
              ),
            ],
          );
        }
        final search = TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search, size: 20), hintText: 'Name or number', isDense: true),
          onChanged: (v) => setState(() => _q = v.trim()),
        );
        final specs = [
          FilterSpec('class', 'Class', [for (final e in sortedClasses) (e.key, e.value)]),
          const FilterSpec('gender', 'Gender', [('0', 'Boys'), ('1', 'Girls')]),
          if (boarding) const FilterSpec('lodging', 'Day or boarding', [('day', 'Day scholars'), ('boarder', 'Boarders')]),
          if (boarding) const FilterSpec('bed', 'Bed', [('none', 'Boarders with no bed')]),
          const FilterSpec('app', 'Guardians', [('none', 'None in the app')]),
          if (money) const FilterSpec('fees', 'Fees', [('owing', 'Owe fees')]),
          const FilterSpec('status', 'Status', [('1', 'Transferred'), ('2', 'Graduated'), ('3', 'Left')]),
        ];
        String guardians(StudentRow r) => r.guardians.isEmpty ? 'None in the app' : r.guardians;
        return SectionPage(
          fab: canAdmit ? areaFab(context, 'Admit a student', admit, make: const Make('students')) : null,
          children: [
            ListPage(
              tools: [if (wide) const TransfersButton()],
              add: canAdmit ? AddAction('Admit a student', admit, make: const Make('students'), icon: LucideIcons.userPlus) : null,
              child: ManagedList<StudentRow>(
                id: 'students',
                what: 'students',
                specs: specs,
                rowsFor: rowsFor,
                keyOf: (r) => r.id,
                actions: studentBulk(context, s, boarding: boarding),
                search: Row(
                  children: [
                    Expanded(child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: wide ? 360 : double.infinity, child: search))),
                    if (!wide) ...[const SizedBox(width: 8), const TransfersButton()],
                  ],
                ),
                builder: (context, rows, sel) => Group(
                  title: '${rows.length} of ${all.length} students',
                  top: 14,
                  empty: 'No student matches.',
                  children: [
                    for (final r in rows.take(_shown))
                      SelectableItem(
                        id: r.id,
                        item: personItem(
                          kind: PersonKind.student,
                          id: r.id,
                          name: r.name,
                          photo: r.photo,
                          waiting: r.waiting,
                          tag: r.status != 0 ? studentStatus[r.status] : (boarding ? (r.boarder ? (r.bed ? 'Boarder' : 'Boarder · no bed') : 'Day') : null),
                          tagTint: r.status != 0 ? Tint.muted : (r.boarder && !r.bed ? Tint.amber : (r.boarder ? Tint.teal : Tint.muted)),
                          meta: '${r.number} · ${r.klass} · ${guardians(r)}',
                          right: money && r.balance > 0 ? s.cash(r.balance) : null,
                          rightTint: Tint.red,
                          onTap: () => openStudentPage(context, r.id),
                        ),
                      ),
                    if (rows.length > _shown) ShowMore(shown: _shown, onPressed: () => setState(() => _shown += pageSize)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  int _shown = pageSize;
}

/// What can be done to several students at once: each is the same action the student's own page has, for the rows this person may do it to.
List<BulkAction<StudentRow>> studentBulk(BuildContext context, SchoolCtx s, {required bool boarding}) {
  final a = s.access;
  bool may(StudentRow r, String table, String action) => a.can(table, action, studentChain(r.id, r.stream));
  return [
    BulkAction<StudentRow>(
      icon: Icons.edit_outlined,
      label: 'Edit',
      reason: (r) => may(r, 'students', 'edit') || may(r, 'placements', 'move') || may(r, 'guardians', 'flags') || may(r, 'students', 'lodging') || may(r, 'identifiers', 'edit') ? null : 'you may not edit ${r.name.split(' ').first}',
      batch: (rows) async {
        if (rows.length != 1) return 'Edit one student at a time';
        await openStudentEdit(context, rows.single.id);
        return bulkTold;
      },
    ),
    BulkAction<StudentRow>(
      icon: LucideIcons.arrowRightLeft,
      label: 'Move to a class',
      reason: (r) => may(r, 'placements', r.stream == null ? 'place' : 'move') ? null : 'you may not move ${r.name.split(' ').first}',
      done: 'moved',
      batch: (rows) async {
        final to = await pickFrom(
          context,
          title: 'Move to which class',
          items: [for (final c in classChoices(s.db)) (c.$1, c.$2.split(' · ').first, c.$2.split(' · ').last)],
        );
        if (to == null) return 'cancelled';
        var same = 0;
        for (final r in rows) {
          if (r.stream == to) {
            same++;
          } else {
            placeInClass(s, r.id, r.name, r.stream, to);
          }
        }
        return same == 0 ? null : {'already in that class': same};
      },
    ),
    if (boarding)
      BulkAction<StudentRow>(
        icon: RIcons.bed,
        label: 'Day or boarding',
        reason: (r) => may(r, 'students', 'lodging') ? null : 'you may not change ${r.name.split(' ').first}',
        done: 'changed',
        batch: (rows) async {
          final to = await pickAction(context, title: 'Day scholar or boarder?', actions: const [('0', 'Day scholars'), ('1', 'Boarders')]);
          if (to == null || !context.mounted) return 'cancelled';
          final l = int.parse(to);
          final change = [for (final r in rows) if (r.boarder != (l == 1)) r];
          if (change.isEmpty) return l == 1 ? 'already boarders' : 'already day scholars';
          final beds = [for (final r in change) if (l == 0 && r.bed) r];
          // a boarder with a bed gives it up: asks first, and only for those whose bed this person may free
          final freeable = [for (final r in beds) if (may(r, 'beds', 'end')) r];
          final stay = {for (final r in beds) if (!freeable.contains(r)) r.id};
          if (freeable.isNotEmpty) {
            final ok = await confirm(
              context,
              title: 'Free ${plural(freeable.length, 'bed')}?',
              body: '${freeable.map((r) => r.name).take(4).join(', ')}${freeable.length > 4 ? ' and ${freeable.length - 4} more' : ''} will no longer sleep in their cube.${stay.isEmpty ? '' : '\n${stay.length} with a bed you may not free stay boarders.'}',
              yes: 'Free the beds',
              danger: true,
            );
            if (!ok) return 'cancelled';
          }
          final go = [for (final r in change) if (!stay.contains(r.id)) r.id];
          if (go.isEmpty) return 'you may not free their beds';
          // sent in groups of at most 500 (the school takes no more at once); a group it refuses is put back and counted, once, below
          final rep = await setLodgingMany(s, go, l, free: true);
          final same = rows.length - change.length;
          final out = {
            if (same > 0) (l == 1 ? 'already boarders' : 'already day scholars'): same,
            if (stay.isNotEmpty) 'you may not free their beds': stay.length,
            if (rep.refused > 0) 'the school did not take them: ${rep.why}': rep.refused,
          };
          return out.isEmpty ? null : out;
        },
      ),
    BulkAction<StudentRow>(
      icon: Icons.flag_outlined,
      label: 'Change status',
      danger: true,
      reason: (r) => may(r, 'students', 'status') ? null : 'you may not change ${r.name.split(' ').first}',
      done: 'changed',
      batch: (rows) async {
        final to = await pickAction(context, title: 'Change status', actions: [for (final e in studentStatus.entries) if (e.key == 0 || e.key == 2 || e.key == 3) ('${e.key}', e.key == 0 ? 'Active' : 'Mark as ${e.value.toLowerCase()}')]);
        if (to == null) return 'cancelled';
        final t = int.parse(to);
        final change = [for (final r in rows) if (r.status != t) r];
        if (change.isEmpty) return 'already ${studentStatus[t]!.toLowerCase()}';
        if (t != 0) {
          if (!context.mounted) return 'cancelled';
          final ok = await confirm(
            context,
            title: 'Mark ${plural(change.length, 'student')} as ${studentStatus[t]!.toLowerCase()}?',
            body: '${change.map((r) => r.name).take(4).join(', ')}${change.length > 4 ? ' and ${change.length - 4} more' : ''}.\nTheir records stay. They leave class lists and new invoices.',
            yes: 'Confirm',
            danger: true,
          );
          if (!ok) return 'cancelled';
        }
        for (final r in change) {
          setStatus(s, r.id, r.name, t);
        }
        return change.length == rows.length ? null : {'already ${studentStatus[t]!.toLowerCase()}': rows.length - change.length};
      },
    ),
    BulkAction<StudentRow>(
      icon: LucideIcons.send,
      label: 'Send invoice',
      reason: (r) => !a.can('invoices', 'send', studentChain(r.id, r.stream))
          ? 'you may not send invoices'
          : (r.balance <= 0 ? 'owes nothing' : (owing(s.db, student: r.id).any((o) => o.sendable.isNotEmpty) ? null : 'sent in the last 6 hours')),
      ask: BulkAsk(title: 'Send invoices', yes: 'Send', names: (r) => r.name),
      total: (rows) => s.cash(rows.fold<int>(0, (t, r) => t + r.balance)),
      done: 'sent',
      run: (r) async {
        sendInvoices(s, owing(s.db, student: r.id));
        return null;
      },
    ),
    BulkAction<StudentRow>(
      icon: LucideIcons.trash2,
      label: 'Delete',
      danger: true,
      reason: (r) {
        if (!may(r, 'students', 'delete')) return 'you may not delete ${r.name.split(' ').first}';
        final rec = studentRecords(s.db, r.id);
        return rec.isEmpty ? null : 'has ${rec.join(', ')}';
      },
      ask: BulkAsk(title: 'Delete these students?', yes: 'Delete', names: (r) => r.name),
      done: 'deleted',
      run: (r) async {
        deleteStudent(s, r.id, r.name);
        return null;
      },
    ),
  ];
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
      final r = s.db.first(
        "SELECT id, name FROM students WHERE status = 0 AND NOT EXISTS (SELECT 1 FROM transfers t WHERE t.student = students.id AND t.status <= 3) ORDER BY name LIMIT 1",
      );
      if (r != null) devGo(c, s, StudentPage(student: hexOf(r['id']), release: true));
    case 'guardian':
      final r = s.db.first("SELECT id, name FROM students WHERE name = 'Amina Achieng'") ?? s.db.first('SELECT id, name FROM students LIMIT 1');
      if (r != null) devGo(c, s, GuardianInvitePage(student: hexOf(r['id']), studentName: r['name'] as String));
  }
}

/// One student (staff view).
void openStudentPage(BuildContext context, String student) => go(context, StudentPage(student: student));

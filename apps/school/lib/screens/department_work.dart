// What a department does besides having members: Meetings (plan, invite, attendance, minutes: written as a draft by the head or the person named,
// published to those invited, a change is a new version with the old ones kept, tasks with a person and a date that are ticked off, a PDF to print),
// Records (notes and files of the department, for its members or open to staff) and Requests (what the department has asked finance for: the
// school's purchases, with the department filled in). Written on this device first and sent to the school, like everything else.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart' as rich;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_common.dart' show PlusButton;
import 'finance_data.dart' show purchaseSteps;
import 'purchases.dart' show PurchasePage;

const _states = ['Invited', 'Present', 'Absent', 'Apology'];
final _when = DateFormat('EEE d MMM, HH:mm');
String whenOf(int ms) => _when.format(DateTime.fromMillisecondsSinceEpoch(ms));

Place _at(String dept) => (scope: Scope.department, object: dept);

/// Who of a department's people a person may deal with: used by the forms.
List<({String id, String name})> membersOf(Db db, String dept) => [
  for (final r in db.select('SELECT a.staff, u.name FROM assignments a JOIN users u ON u.id = a.staff WHERE a.department = ? ORDER BY u.name', [bytesOf(dept)]))
    (id: hexOf(r['staff']), name: (r['name'] as String?) ?? ''),
];

class Mtg {
  Mtg(this.id, this.title, this.starts, this.ends, this.place, this.agenda, this.status, this.scribe, this.invited, this.present, this.mine);
  final String id;
  final String title;
  final int starts;
  final int? ends;
  final String? place;
  final String? agenda;

  /// 0 planned · 1 held · 2 called off
  final int status;
  final String? scribe;
  final int invited;
  final int present;

  /// My attendance (0 invited, 1 present, 2 absent, 3 apology), null when I am not invited.
  final int? mine;
}

List<Mtg> meetingsOf(Db db, String dept, String me) => [
  for (final r in db.select(
    '''SELECT m.id, m.title, m.starts, m.ends, m.place, m.agenda, m.status, m.scribe,
       (SELECT count(*) FROM dept_invites i WHERE i.meeting = m.id) AS invited,
       (SELECT count(*) FROM dept_invites i WHERE i.meeting = m.id AND i.attendance = 1) AS present,
       (SELECT attendance FROM dept_invites i WHERE i.meeting = m.id AND i.user = ?) AS mine
       FROM dept_meetings m WHERE m.department = ? ORDER BY m.starts DESC''',
    [bytesOf(me), bytesOf(dept)],
  ))
    Mtg(
      hexOf(r['id']),
      (r['title'] as String?) ?? '',
      (r['starts'] as int?) ?? 0,
      r['ends'] as int?,
      r['place'] as String?,
      r['agenda'] as String?,
      (r['status'] as int?) ?? 0,
      r['scribe'] == null ? null : hexOf(r['scribe']),
      (r['invited'] as int?) ?? 0,
      (r['present'] as int?) ?? 0,
      r['mine'] as int?,
    ),
];

// ---------- the tab: meetings ----------

class DepartmentMeetings extends StatelessWidget {
  const DepartmentMeetings({super.key, required this.dept, required this.name});
  final String dept;
  final String name;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.canFully('dept_meetings', 'plan', [_at(dept)]);
    return SchoolWatch<List<Mtg>>(
      tables: const {'dept_meetings', 'dept_invites'},
      query: (db, s) => meetingsOf(db, dept, s.me),
      builder: (context, all) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final coming = [
          for (final m in all)
            if (m.status == 0 && (m.ends ?? m.starts + 3600000) >= now) m,
        ]..sort((a, b) => a.starts.compareTo(b.starts));
        final past = [
          for (final m in all)
            if (!coming.contains(m)) m,
        ];
        Item row(Mtg m) => Item(
          icon: Icons.event_outlined,
          title: m.title,
          meta: [whenOf(m.starts), if (m.place != null) m.place!, '${m.invited} invited'].join(' · '),
          tag: m.status == 2 ? 'Called off' : (m.mine == 3 ? 'Apology sent' : null),
          tagTint: m.status == 2 ? Tint.red : Tint.amber,
          chevron: true,
          onTap: () => go(context, MeetingPage(id: m.id)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: 'Coming',
              top: 18,
              empty: may ? 'Nothing planned.' : 'No meeting is planned.',
              trailing: may ? PlusButton(tooltip: 'Plan a meeting', onPressed: () => planMeeting(context, dept, name)) : null,
              children: [for (final m in coming) row(m)],
            ),
            if (past.isNotEmpty) Group(title: 'Before', top: 22, children: [for (final m in past) row(m)]),
          ],
        );
      },
    );
  }
}

Future<void> planMeeting(BuildContext context, String dept, String name) async {
  final s = School.of(context);
  final members = membersOf(s.db, dept);
  final others = [
    for (final r in s.db.select(
      'SELECT st.user, u.name FROM staff st JOIN users u ON u.id = st.user WHERE st.status <> 2 AND st.user NOT IN (SELECT staff FROM assignments WHERE department = ?) ORDER BY u.name',
      [bytesOf(dept)],
    ))
      (hexOf(r['user']), (r['name'] as String?) ?? ''),
  ];
  final ok = await openForm(
    context,
    title: 'Plan a meeting · $name',
    intro: 'The members of $name are invited and told. You can add others.',
    submit: 'Plan',
    fields: [
      const FieldSpec('title', 'Title', required: true, max: 120),
      const FieldSpec('starts', 'Starts', type: FieldType.dateTime, required: true),
      const FieldSpec('ends', 'Ends', type: FieldType.dateTime),
      const FieldSpec('place', 'Place', max: 120),
      const FieldSpec('agenda', 'Agenda', type: FieldType.textarea),
      if (members.isNotEmpty)
        FieldSpec('scribe', 'Writes the minutes', type: FieldType.select, value: '', options: [('', 'Decide later'), for (final m in members) (m.id, m.name)]),
      if (others.isNotEmpty) FieldSpec('extra', 'Also invite', type: FieldType.multi, options: others),
    ],
    onSubmit: (v) async {
      final title = v.text('title') ?? '', starts = v.ms('starts');
      if (title.isEmpty) throw 'Give the meeting a title.';
      if (starts == null) throw 'Say when it starts.';
      final ends = v.ms('ends');
      if (ends != null && ends <= starts) throw 'It must end after it starts.';
      final scribe = (v['scribe'] as String?)?.isNotEmpty == true ? v['scribe'] as String : null;
      final extra = v.many('extra');
      final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
      s.sync.act(
        'dept_meetings',
        'plan',
        DeptMeetingsPlan(
          id: id,
          department: bytesOf(dept),
          title: title,
          starts: Int64(starts),
          ends: ends == null ? null : Int64(ends),
          place: v.text('place'),
          agenda: v.text('agenda'),
          scribe: scribe == null ? null : bytesOf(scribe),
          extra: [for (final e in extra) bytesOf(e)],
        ),
        what: 'Plan the meeting $title',
        local: (l) {
          l.put('dept_meetings', {
            'id': id,
            'department': bytesOf(dept),
            'title': title,
            'starts': starts,
            'ends': ends,
            'place': v.text('place'),
            'agenda': v.text('agenda'),
            'status': 0,
            'scribe': scribe == null ? null : bytesOf(scribe),
            'staff': bytesOf(s.me),
            'created': now,
            'updated': now,
          });
          for (final u in {...members.map((m) => m.id), ...extra}) {
            l.put('dept_invites', {'meeting': id, 'user': bytesOf(u), 'attendance': 0, 'created': now, 'updated': now});
          }
        },
      );
    },
  );
  if (ok) done('Meeting planned. The people invited are told.', offline: !s.sync.online);
}

// ---------- one meeting ----------

class MinutesVersion {
  MinutesVersion(this.id, this.version, this.body, this.decisions, this.status, this.author, this.published, this.files);
  final String id;
  final int version;
  final String body;
  final String? decisions;
  final int status;
  final String author;
  final int? published;
  final List<DeptFile> files;
}

class TaskRow {
  TaskRow(this.id, this.what, this.who, this.whoName, this.due, this.done);
  final String id;
  final String what;
  final String who;
  final String whoName;
  final int? due;
  final int? done;
}

class MeetingPage extends StatelessWidget {
  const MeetingPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? m, List<Map<String, Object?>> invites, List<MinutesVersion> versions, List<TaskRow> tasks, String deptName})>(
      tables: const {'dept_meetings', 'dept_invites', 'dept_minutes', 'dept_tasks', 'users', 'departments'},
      query: (db, s) {
        final m = db.first('SELECT m.*, d.name AS dname FROM dept_meetings m LEFT JOIN departments d ON d.id = m.department WHERE m.id = ?', [bytesOf(id)]);
        final versions = [
          for (final r in db.select(
            'SELECT id, version, body, decisions, status, author, published, files FROM dept_minutes WHERE meeting = ? ORDER BY version DESC',
            [bytesOf(id)],
          ))
            MinutesVersion(
              hexOf(r['id']),
              (r['version'] as int?) ?? 1,
              (r['body'] as String?) ?? '',
              r['decisions'] as String?,
              (r['status'] as int?) ?? 0,
              hexOf(r['author']),
              r['published'] as int?,
              deptFilesOf(r['files']),
            ),
        ];
        final latest = versions.where((v) => v.status == 1).firstOrNull;
        final tasks = latest == null
            ? <TaskRow>[]
            : [
                for (final t in db.select(
                  'SELECT t.id, t.what, t.who, t.due, t.done, u.name FROM dept_tasks t LEFT JOIN users u ON u.id = t.who WHERE t.minutes = ? ORDER BY t.due IS NULL, t.due, t.what',
                  [bytesOf(latest.id)],
                ))
                  TaskRow(hexOf(t['id']), (t['what'] as String?) ?? '', hexOf(t['who']), (t['name'] as String?) ?? '', t['due'] as int?, t['done'] as int?),
              ];
        return (
          m: m,
          invites: db.select(
            'SELECT i.user, i.attendance, i.note, u.name FROM dept_invites i LEFT JOIN users u ON u.id = i.user WHERE i.meeting = ? ORDER BY u.name',
            [bytesOf(id)],
          ),
          versions: versions,
          tasks: tasks,
          deptName: (m?['dname'] as String?) ?? 'Department',
        );
      },
      builder: (context, d) {
        final m = d.m;
        if (m == null) {
          return const DrillPage(
            title: 'Meeting',
            children: [
              SizedBox(height: 14),
              Note('This meeting is no longer on this device.', tint: Tint.muted),
            ],
          );
        }
        final dept = hexOf(m['department']);
        final scribe = m['scribe'] == null ? null : hexOf(m['scribe']);
        final status = (m['status'] as int?) ?? 0;
        final head = s.access.canFully('dept_meetings', 'edit', [_at(dept)]);
        final writes =
            status != 2 && (s.access.canFully('dept_minutes', 'save', [_at(dept)]) || (scribe == s.me && s.access.can('dept_minutes', 'save', [_at(dept)])));
        final marks =
            status != 2 && (s.access.canFully('dept_invites', 'mark', [_at(dept)]) || (scribe == s.me && s.access.can('dept_invites', 'mark', [_at(dept)])));
        final published = d.versions.where((v) => v.status == 1).toList();
        final draft = d.versions.where((v) => v.status == 0).firstOrNull;
        final latest = published.firstOrNull;
        final mine = d.invites.where((i) => hexOf(i['user']) == s.me).firstOrNull;
        final title = (m['title'] as String?) ?? '';
        final starts = (m['starts'] as int?) ?? 0;
        final scribeName = scribe == null ? null : (s.db.value('SELECT name FROM users WHERE id = ?', [bytesOf(scribe)]) as String?);
        return DrillPage(
          title: title,
          subtitle: '${d.deptName} · ${whenOf(starts)}',
          actions: [
            if (latest != null || draft != null && writes)
              Tip(
                icon: Icons.print_outlined,
                label: 'Print',
                hint: 'Print the minutes as a PDF',
                onPressed: () => printMinutes(context, s, m, d.deptName, latest ?? draft!, d.invites, d.tasks),
              ),
            if (head && status != 2) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(context, s, m)),
            if (head && status == 0) Tip(icon: Icons.cancel_outlined, label: 'Call off', danger: true, onPressed: () => _status(context, s, m, 'cancel')),
          ],
          children: [
            const SizedBox(height: 12),
            if (status == 2) const Note('This meeting was called off.', tint: Tint.red),
            Group(
              title: 'The meeting',
              top: status == 2 ? 14 : 6,
              children: [
                Item(
                  icon: Icons.schedule,
                  title: whenOf(starts),
                  meta: [
                    if (m['ends'] != null) 'until ${DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(m['ends'] as int))}',
                    if (m['place'] != null) '${m['place']}',
                  ].join(' · '),
                ),
                if (scribeName != null) Item(icon: LucideIcons.notebookPen, title: scribeName, meta: 'Writes the minutes'),
              ],
            ),
            if ((m['agenda'] as String?)?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: _card('Agenda', rich.RichView(m['agenda'] as String, style: Ex.text(size: 14.5, color: kBody, height: 1.5))),
              ),
            if (mine != null && status == 0 && starts > DateTime.now().millisecondsSinceEpoch && mine['attendance'] != 3)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: OutlinedButton.icon(
                  onPressed: () => _apology(context, s),
                  icon: const Icon(Icons.event_busy_outlined, size: 18),
                  label: const Text('Send my apology'),
                ),
              ),
            Group(
              title: 'Invited',
              count: d.invites.length,
              top: 22,
              trailing: status != 2 && s.access.canFully('dept_meetings', 'invite', [_at(dept)])
                  ? PlusButton(tooltip: 'Change who is invited', onPressed: () => _invited(context, s, d.invites))
                  : null,
              children: [
                for (final i in d.invites)
                  Item(
                    icon: Icons.person_outline,
                    title: (i['name'] as String?) ?? 'Someone',
                    meta: [_states[(i['attendance'] as int?) ?? 0], if ((i['note'] as String?)?.isNotEmpty == true) '${i['note']}'].join(' · '),
                    tag: i['attendance'] == 1 ? 'Present' : null,
                    tagTint: Tint.teal,
                    chevron: marks,
                    onTap: marks ? () => _mark(context, s, i) : null,
                  ),
              ],
            ),
            Group(
              title: 'Minutes',
              top: 22,
              empty: writes ? 'Not written yet.' : 'The minutes are not published yet.',
              trailing: writes && draft == null && latest == null
                  ? PlusButton(
                      tooltip: 'Write the minutes',
                      onPressed: () => go(context, MinutesPage(meeting: id, from: null)),
                    )
                  : null,
              children: [
                if (draft != null && writes)
                  Item(
                    icon: LucideIcons.notebookPen,
                    title: 'Draft, version ${draft.version}',
                    meta: 'Not published yet. Only you and the head see it.',
                    tint: Tint.amber,
                    chevron: true,
                    onTap: () => go(context, MinutesPage(meeting: id, from: draft)),
                  ),
                if (latest != null) ...[
                  Item(
                    icon: Icons.description_outlined,
                    title: 'Version ${latest.version}',
                    meta: latest.published == null ? null : 'Published ${whenOf(latest.published!)}',
                  ),
                ],
              ],
            ),
            if (latest != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _card(null, rich.RichView(latest.body, style: Ex.text(size: 14.5, color: kBody, height: 1.5))),
              ),
              if ((latest.decisions ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _card('Decisions', rich.RichView(latest.decisions!, style: Ex.text(size: 14.5, color: kBody, height: 1.5))),
                ),
              if (latest.files.isNotEmpty) DeptFiles(kind: 'minutes', of: latest.id, files: latest.files, may: false, top: 14),
              if (writes && draft == null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: OutlinedButton.icon(
                    onPressed: () => go(context, MinutesPage(meeting: id, from: latest)),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Change as a new version'),
                  ),
                ),
              if (published.length > 1)
                Group(
                  title: 'History',
                  top: 22,
                  children: [
                    for (final v in published)
                      Item(
                        icon: Icons.history,
                        title: 'Version ${v.version}',
                        meta: v.published == null ? null : whenOf(v.published!),
                        chevron: true,
                        onTap: () => _version(context, v),
                      ),
                  ],
                ),
            ],
            if (d.tasks.isNotEmpty)
              Group(
                title: 'Tasks',
                top: 22,
                children: [
                  for (final t in d.tasks)
                    Item(
                      icon: t.done == null ? Icons.radio_button_unchecked : Icons.check_circle,
                      tint: t.done == null ? Tint.ink : Tint.teal,
                      title: t.what,
                      meta: [t.whoName, if (t.due != null) 'by ${DateFormat('d MMM').format(DateTime.fromMillisecondsSinceEpoch(t.due!))}'].join(' · '),
                      onTap: (t.who == s.me && s.access.can('dept_tasks', 'done', [_at(dept)])) || s.access.canFully('dept_tasks', 'done', [_at(dept)])
                          ? () => _tick(s, t)
                          : null,
                    ),
                ],
              ),
            if (head && status != 1 && d.versions.isEmpty)
              Group(
                title: 'Change',
                top: 22,
                children: [Item(icon: Icons.delete_outline, title: 'Delete this meeting', tint: Tint.red, onTap: () => _delete(context, s, m))],
              ),
          ],
        );
      },
    );
  }

  Widget _card(String? title, Widget child) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Ex.white,
      border: Border.all(color: kCardBorder),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title,
            style: Ex.text(size: 12.5, weight: FontWeight.w800, color: kMuted),
          ),
          const SizedBox(height: 6),
        ],
        child,
      ],
    ),
  );

  void _version(BuildContext context, MinutesVersion v) => openSheet<void>(
    context,
    title: 'Version ${v.version}',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (v.published != null) Text('Published ${whenOf(v.published!)}', style: Ex.text(size: 13, color: kMuted)),
        const SizedBox(height: 10),
        rich.RichView(v.body, style: Ex.text(size: 14.5, color: kBody, height: 1.5)),
        if ((v.decisions ?? '').isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Decisions',
            style: Ex.text(size: 12.5, weight: FontWeight.w800, color: kMuted),
          ),
          rich.RichView(v.decisions!, style: Ex.text(size: 14.5, color: kBody, height: 1.5)),
        ],
        if (v.files.isNotEmpty) DeptFiles(kind: 'minutes', of: v.id, files: v.files, may: false, top: 14),
      ],
    ),
  );

  Future<void> _mark(BuildContext context, SchoolCtx s, Map<String, Object?> i) async {
    final v = await openSheet<int>(
      context,
      title: (i['name'] as String?) ?? 'Attendance',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var k = 1; k <= 3; k++)
            Item(
              icon: [Icons.check_circle_outline, Icons.cancel_outlined, Icons.event_busy_outlined][k - 1],
              title: _states[k],
              onTap: () => Navigator.of(c).pop(k),
            ),
          Item(icon: Icons.history, title: 'Not written down', onTap: () => Navigator.of(c).pop(0)),
        ],
      ),
    );
    if (v == null) return;
    final user = i['user'], now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'dept_invites',
      'mark',
      DeptInvitesMark(
        meeting: bytesOf(id),
        rows: [DeptInvitesMark_RowsItem(user: user as List<int>, attendance: Int64(v))],
      ),
      what: 'Write down attendance: ${_states[v]}',
      local: (l) => l.put('dept_invites', {'meeting': bytesOf(id), 'user': user, 'attendance': v, 'updated': now}),
    );
  }

  /// Who else is invited, and who is taken off the list (not those whose attendance is written down).
  Future<void> _invited(BuildContext context, SchoolCtx s, List<Map<String, Object?>> invites) async {
    final now = {for (final i in invites) hexOf(i['user'])};
    final fixed = {
      for (final i in invites)
        if ((i['attendance'] as int?) != 0) hexOf(i['user']),
    };
    final staff = {
      for (final i in invites)
        if (!fixed.contains(hexOf(i['user']))) hexOf(i['user']): (i['name'] as String?) ?? 'Someone',
      for (final r in s.db.select('SELECT st.user, u.name FROM staff st JOIN users u ON u.id = st.user WHERE st.status <> 2 ORDER BY u.name'))
        if (!fixed.contains(hexOf(r['user']))) hexOf(r['user']): (r['name'] as String?) ?? '',
    };
    if (staff.isEmpty) return toast('Everyone on the staff is invited, and their attendance is written down.');
    final ok = await openForm(
      context,
      title: 'Who is invited',
      intro: 'People you add are told. Somebody whose attendance is written down stays on the list.',
      submit: 'Save',
      fields: [
        FieldSpec('who', 'Invited', type: FieldType.multi, options: [for (final e in staff.entries) (e.key, e.value)], value: now.difference(fixed).join(',')),
      ],
      onSubmit: (v) async {
        final want = v.many('who').toSet();
        final add = want.difference(now), remove = now.difference(fixed).difference(want);
        if (add.isEmpty && remove.isEmpty) return;
        s.sync.act(
          'dept_meetings',
          'invite',
          DeptMeetingsInvite(id: bytesOf(id), add: [for (final u in add) bytesOf(u)], remove: [for (final u in remove) bytesOf(u)]),
          what: 'Change who is invited',
          local: (l) {
            final t = DateTime.now().millisecondsSinceEpoch;
            for (final u in add) {
              l.put('dept_invites', {'meeting': bytesOf(id), 'user': bytesOf(u), 'attendance': 0, 'created': t, 'updated': t});
            }
            for (final u in remove) {
              l.remove('dept_invites', {'meeting': bytesOf(id), 'user': bytesOf(u)});
            }
          },
        );
      },
    );
    if (ok) done('Saved.', offline: !s.sync.online);
  }

  Future<void> _apology(BuildContext context, SchoolCtx s) async {
    var note = '';
    final ok = await openForm(
      context,
      title: 'Send my apology',
      submit: 'Send',
      fields: const [FieldSpec('note', 'A word, if you like', max: 200)],
      onSubmit: (v) async => note = v.text('note') ?? '',
    );
    if (!ok) return;
    s.sync.act(
      'dept_invites',
      'apology',
      DeptInvitesApology(meeting: bytesOf(id), note: note.isEmpty ? null : note),
      what: 'Send an apology',
      local: (l) => l.put('dept_invites', {
        'meeting': bytesOf(id),
        'user': bytesOf(s.me),
        'attendance': 3,
        'note': note.isEmpty ? null : note,
        'updated': DateTime.now().millisecondsSinceEpoch,
      }),
    );
    done('Apology sent.', offline: !s.sync.online);
  }

  void _tick(SchoolCtx s, TaskRow t) {
    final on = t.done == null;
    s.sync.act(
      'dept_tasks',
      'done',
      DeptTasksDone(id: bytesOf(t.id), done: on),
      what: on ? 'Tick off ${t.what}' : 'Take the tick off ${t.what}',
      local: (l) => l.put('dept_tasks', {'id': bytesOf(t.id), 'done': on ? DateTime.now().millisecondsSinceEpoch : null}),
    );
  }

  Future<void> _edit(BuildContext context, SchoolCtx s, Map<String, Object?> m) async {
    final dept = hexOf(m['department']);
    final members = membersOf(s.db, dept);
    final ok = await openForm(
      context,
      title: 'Change the meeting',
      submit: 'Save',
      fields: [
        FieldSpec('title', 'Title', value: m['title'], required: true, max: 120),
        FieldSpec('starts', 'Starts', type: FieldType.dateTime, value: m['starts']),
        FieldSpec('ends', 'Ends', type: FieldType.dateTime, value: m['ends']),
        FieldSpec('place', 'Place', value: m['place'] ?? '', max: 120),
        FieldSpec('agenda', 'Agenda', type: FieldType.textarea, value: m['agenda'] ?? ''),
        if (members.isNotEmpty)
          FieldSpec(
            'scribe',
            'Writes the minutes',
            type: FieldType.select,
            value: m['scribe'] == null ? '' : hexOf(m['scribe']),
            options: [('', 'Decide later'), for (final x in members) (x.id, x.name)],
          ),
      ],
      onSubmit: (v) async {
        final title = v.text('title') ?? '', starts = v.ms('starts');
        if (title.isEmpty || starts == null) throw 'A meeting needs a title and a time.';
        final scribe = (v['scribe'] as String?)?.isNotEmpty == true ? v['scribe'] as String : null;
        final now = DateTime.now().millisecondsSinceEpoch;
        s.sync.act(
          'dept_meetings',
          'edit',
          DeptMeetingsEdit(
            id: bytesOf(id),
            title: title,
            starts: Int64(starts),
            ends: v.ms('ends') == null ? null : Int64(v.ms('ends')!),
            place: v.text('place') ?? '',
            agenda: v.text('agenda') ?? '',
            scribe: scribe == null ? null : bytesOf(scribe),
            clear_8: [
              if (v.ms('ends') == null) Int64(4),
              if (v.text('place') == null) Int64(5),
              if (v.text('agenda') == null) Int64(6),
              if (scribe == null) Int64(7),
            ],
          ),
          what: 'Change the meeting $title',
          local: (l) => l.put('dept_meetings', {
            'id': bytesOf(id),
            'title': title,
            'starts': starts,
            'ends': v.ms('ends'),
            'place': v.text('place'),
            'agenda': v.text('agenda'),
            'scribe': scribe == null ? null : bytesOf(scribe),
            'updated': now,
          }),
        );
      },
    );
    if (ok) done('Saved. The people invited are told of a new time.', offline: !s.sync.online);
  }

  Future<void> _status(BuildContext context, SchoolCtx s, Map<String, Object?> m, String what) async {
    final yes = await confirm(context, title: 'Call off ${m['title']}?', body: 'Everyone invited is told.', yes: 'Call off', danger: true);
    if (!yes) return;
    s.sync.act(
      'dept_meetings',
      'cancel',
      DeptMeetingsCancel(id: bytesOf(id)),
      what: 'Call off the meeting',
      local: (l) => l.put('dept_meetings', {'id': bytesOf(id), 'status': 2}),
    );
  }

  Future<void> _delete(BuildContext context, SchoolCtx s, Map<String, Object?> m) async {
    final yes = await confirm(
      context,
      title: 'Delete ${m['title']}?',
      body: 'A meeting that was held, or has minutes, stays on record, so this works only for a meeting that never happened.',
      yes: 'Delete',
      danger: true,
    );
    if (!yes || !context.mounted) return;
    s.sync.act(
      'dept_meetings',
      'delete',
      DeptMeetingsDelete(id: bytesOf(id)),
      what: 'Delete the meeting',
      local: (l) {
        l.remove('dept_meetings', {'id': bytesOf(id)});
        for (final i in s.db.select('SELECT user FROM dept_invites WHERE meeting = ?', [bytesOf(id)])) {
          l.remove('dept_invites', {'meeting': bytesOf(id), 'user': i['user']});
        }
      },
    );
    Navigator.of(context).maybePop();
  }
}

/// A file of the minutes or of a record, as the school lists it.
typedef DeptFile = ({String id, String name, bool picture});

List<DeptFile> deptFilesOf(Object? json) {
  if (json is! String || json.isEmpty) return const [];
  try {
    return [
      for (final (i, x) in (jsonDecode(json) as List).indexed)
        if (x is Map && x['id'] is String)
          (
            id: x['id'] as String,
            name: (x['name'] as String?)?.trim().isNotEmpty == true ? x['name'] as String : 'File ${i + 1}',
            picture: '${x['type']}'.startsWith('image/'),
          ),
    ];
  } catch (_) {
    return const [];
  }
}

/// The files of the minutes ([kind] minutes) or of a record (records): tap one to see or save it; whoever may write adds and removes them.
class DeptFiles extends StatelessWidget {
  const DeptFiles({super.key, required this.kind, required this.of, required this.files, required this.may, this.top = 22});
  final String kind;
  final String of;
  final List<DeptFile> files;
  final bool may;
  final double top;

  /// Where the school keeps them: a quotation's files (kind quotes) are beside the department's.
  String get _base => kind == 'quotes' ? 'quotes/$of' : 'departments/$kind/$of';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Group(
      title: 'Files',
      top: top,
      empty: 'No file.',
      trailing: may ? PlusButton(tooltip: 'Add a file', icon: Icons.attach_file, onPressed: () => _add(s)) : null,
      children: [
        for (final f in files)
          Item(
            icon: f.picture ? Icons.image_outlined : Icons.attach_file,
            title: f.name,
            onTap: () => _open(context, s, f),
            trailing: may ? Tip(icon: Icons.delete_outline, label: 'Remove', size: 16, danger: true, onPressed: () => _remove(context, s, f)) : null,
          ),
      ],
    );
  }

  Future<void> _open(BuildContext context, SchoolCtx s, DeptFile f) async {
    if (!s.sync.online) return toast('Opening a file needs a connection.', bad: true);
    try {
      final bytes = await api.getFile(s.id, '$_base/${f.id}');
      if (!context.mounted) return;
      if (f.picture) {
        return await openSheet<void>(
          context,
          title: f.name,
          builder: (c) => ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 520),
            child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
          ),
        );
      }
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Save ${f.name}', fileName: f.name, bytes: bytes);
      if (path == null) return;
      final out = File(path);
      if (!await out.exists() || await out.length() == 0) await out.writeAsBytes(bytes);
      done('Saved ${f.name}.');
    } catch (e) {
      toast('The file could not be fetched: ${errorText(e)}', bad: true);
    }
  }

  Future<void> _add(SchoolCtx s) async {
    if (!s.sync.online) return toast('Files are sent over a connection. Try again when you are online.', bad: true);
    final r = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom, allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp']);
    final f = r?.files.firstOrNull;
    if (f == null || f.bytes == null) return;
    final mime = switch ((f.extension ?? '').toLowerCase()) { 'pdf' => 'application/pdf', 'png' => 'image/png', 'webp' => 'image/webp', _ => 'image/jpeg' };
    try {
      await api.putFile(s.id, '$_base/${hexOf(newId())}?name=${Uri.encodeComponent(f.name)}', f.bytes!, mime);
      done('File added.');
    } catch (e) {
      toast('The file was not sent: ${errorText(e)}', bad: true);
    }
  }

  Future<void> _remove(BuildContext context, SchoolCtx s, DeptFile f) async {
    if (!s.sync.online) return toast('Removing a file needs a connection.', bad: true);
    if (!await confirm(context, title: 'Remove ${f.name}?', body: 'The file goes for everyone.', yes: 'Remove', danger: true)) return;
    try {
      await api.deleteFile(s.id, '$_base/${f.id}');
      done('File removed.');
    } catch (e) {
      toast('The file was not removed: ${errorText(e)}', bad: true);
    }
  }
}

// ---------- writing the minutes ----------

class _Task {
  _Task(this.id, this.what, this.who, this.due);
  String id;
  String what;
  String? who;
  int? due;
}

class MinutesPage extends StatefulWidget {
  const MinutesPage({super.key, required this.meeting, required this.from});
  final String meeting;

  /// A draft to go on with, or a published version to change as a new version; null to start.
  final MinutesVersion? from;
  @override
  State<MinutesPage> createState() => _MinutesPageState();
}

class _MinutesPageState extends State<MinutesPage> {
  late final body = TextEditingController(text: widget.from?.body ?? '');
  late final decisions = TextEditingController(text: widget.from?.decisions ?? '');
  late final String id = widget.from != null && widget.from!.status == 0 ? widget.from!.id : hexOf(newId());
  late final List<_Task> tasks = [];
  String? error;
  bool loaded = false, touched = false;

  /// The tasks changed, or the words did: leaving asks first.
  bool get _dirty => touched || body.text != (widget.from?.body ?? '') || decisions.text != (widget.from?.decisions ?? '');

  @override
  void initState() {
    super.initState();
    body.addListener(_typed);
    decisions.addListener(_typed);
  }

  void _typed() => setState(() {});

  @override
  void dispose() {
    body.dispose();
    decisions.dispose();
    super.dispose();
  }

  void _wrap(String left, [String? right]) {
    final t = body.value, sel = t.selection;
    final r = right ?? left;
    if (!sel.isValid) return;
    final text = t.text, a = sel.start, b = sel.end;
    body.value = TextEditingValue(
      text: '${text.substring(0, a)}$left${text.substring(a, b)}$r${text.substring(b)}',
      selection: TextSelection(baseOffset: a + left.length, extentOffset: b + left.length),
    );
  }

  void _line(String prefix) {
    final t = body.value, sel = t.selection;
    final at = sel.isValid ? sel.start : t.text.length;
    final start = t.text.lastIndexOf('\n', at > 0 ? at - 1 : 0) + 1;
    body.value = TextEditingValue(
      text: '${t.text.substring(0, start)}$prefix${t.text.substring(start)}',
      selection: TextSelection.collapsed(offset: at + prefix.length),
    );
  }

  Future<void> _task(SchoolCtx s, List<({String id, String name})> people, [_Task? t]) async {
    var what = t?.what ?? '', who = t?.who, due = t?.due;
    final ok = await openForm(
      context,
      title: t == null ? 'A task' : 'Change the task',
      submit: 'Done',
      fields: [
        FieldSpec('what', 'What', value: what, required: true, max: 300),
        FieldSpec('who', 'Who', type: FieldType.select, value: who ?? '', options: [for (final p in people) (p.id, p.name)]),
        FieldSpec('due', 'By when', type: FieldType.date, value: due),
      ],
      onSubmit: (v) async {
        what = v.text('what') ?? '';
        who = (v['who'] as String?)?.isNotEmpty == true ? v['who'] as String : null;
        due = v.ms('due');
        if (what.isEmpty) throw 'Say what is to be done.';
        if (who == null) throw 'Choose who does it.';
      },
    );
    if (!ok) return;
    setState(() {
      touched = true;
      if (t == null) {
        tasks.add(_Task(hexOf(newId()), what, who, due));
      } else {
        t
          ..what = what
          ..who = who
          ..due = due;
      }
    });
  }

  Future<void> _save(SchoolCtx s, {required bool publish}) async {
    final text = body.text.trim();
    if (text.isEmpty) return setState(() => error = 'Write the minutes first.');
    if (tasks.any((t) => t.who == null)) return setState(() => error = 'Every task needs a person.');
    // the head and whoever writes the minutes may both have the draft open: never write over the other's words unasked
    final from = widget.from;
    if (from != null && from.status == 0) {
      final held = s.db.first('SELECT body, decisions, status FROM dept_minutes WHERE id = ?', [bytesOf(from.id)]);
      if (held == null || held['status'] != 0) return setState(() => error = 'This draft was published or discarded by somebody else. Copy your words and start from the meeting again.');
      if (held['body'] != from.body || held['decisions'] != from.decisions) {
        final yes = await confirm(
          context,
          title: 'Somebody else changed this draft',
          body: 'It was changed since you opened it. Yours would take the place of theirs.',
          yes: 'Use mine',
          danger: true,
        );
        if (!yes || !mounted) return;
      }
    }
    if (publish) {
      final yes = await confirm(
        context,
        title: 'Publish the minutes?',
        body: 'Everyone invited is told and can read them. Published minutes are changed only as a new version.',
        yes: 'Publish',
      );
      if (!yes || !mounted) return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final version = widget.from != null && widget.from!.status == 0
        ? widget.from!.version
        : ((s.db.value('SELECT max(version) FROM dept_minutes WHERE meeting = ?', [bytesOf(widget.meeting)]) as int?) ?? 0) + 1;
    final dec = decisions.text.trim().isEmpty ? null : decisions.text.trim();
    s.sync.act(
      'dept_minutes',
      'save',
      DeptMinutesSave(
        id: bytesOf(id),
        meeting: bytesOf(widget.meeting),
        body: text,
        decisions: dec,
        tasks: [
          for (final t in tasks) DeptMinutesSave_TasksItem(id: bytesOf(t.id), what: t.what, who: bytesOf(t.who!), due: t.due == null ? null : Int64(t.due!)),
        ],
      ),
      what: 'Save the minutes (version $version)',
      local: (l) {
        l.put('dept_minutes', {
          'id': bytesOf(id),
          'meeting': bytesOf(widget.meeting),
          'version': version,
          'body': text,
          'decisions': dec,
          'status': 0,
          'author': bytesOf(s.me),
          'created': now,
          'updated': now,
        });
        final keep = {for (final t in tasks) t.id};
        for (final old in s.db.select('SELECT id FROM dept_tasks WHERE minutes = ?', [bytesOf(id)])) {
          if (!keep.contains(hexOf(old['id']))) l.remove('dept_tasks', {'id': old['id']});
        }
        for (final t in tasks) {
          l.put('dept_tasks', {
            'id': bytesOf(t.id),
            'meeting': bytesOf(widget.meeting),
            'minutes': bytesOf(id),
            'what': t.what,
            'who': bytesOf(t.who!),
            'due': t.due,
            'created': now,
            'updated': now,
          });
        }
      },
    );
    if (publish) {
      s.sync.act(
        'dept_minutes',
        'publish',
        DeptMinutesPublish(id: bytesOf(id)),
        what: 'Publish the minutes (version $version)',
        local: (l) => l.put('dept_minutes', {'id': bytesOf(id), 'status': 1, 'published': now}),
      );
    }
    done(publish ? 'Published. Everyone invited is told.' : 'Draft saved. Only you and the head see it.', offline: !s.sync.online);
    // what was typed is kept now: leave without asking
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final people = [
      for (final r in s.db.select('SELECT i.user, u.name FROM dept_invites i JOIN users u ON u.id = i.user WHERE i.meeting = ? ORDER BY u.name', [
        bytesOf(widget.meeting),
      ]))
        (id: hexOf(r['user']), name: (r['name'] as String?) ?? ''),
    ];
    if (!loaded) {
      loaded = true;
      // the tasks of the version this goes on from
      final from = widget.from;
      if (from != null) {
        for (final t in s.db.select('SELECT id, what, who, due FROM dept_tasks WHERE minutes = ? ORDER BY what', [bytesOf(from.id)])) {
          tasks.add(_Task(from.status == 0 ? hexOf(t['id']) : hexOf(newId()), (t['what'] as String?) ?? '', hexOf(t['who']), t['due'] as int?));
        }
      }
    }
    final draft = widget.from?.status == 0 ? widget.from : null;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final leave = await confirm(context, title: 'Leave without saving?', body: 'What you wrote here will be lost.', yes: 'Leave', no: 'Keep', danger: true);
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: DrillPage(
      title: widget.from?.status == 1 ? 'A new version' : 'Minutes',
      subtitle: widget.from?.status == 1 ? 'Version ${widget.from!.version + 1}, from version ${widget.from!.version}' : 'A draft, until you publish it',
      children: [
        const SizedBox(height: 12),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Note(error!, tint: Tint.red),
          ),
        Row(
          children: [
            Tip(icon: LucideIcons.bold, label: 'Bold', size: 18, onPressed: () => _wrap('**')),
            const SizedBox(width: 8),
            Tip(icon: LucideIcons.italic, label: 'Italic', size: 18, onPressed: () => _wrap('*')),
            const SizedBox(width: 8),
            Tip(icon: LucideIcons.list, label: 'List', size: 18, onPressed: () => _line('- ')),
            const SizedBox(width: 8),
            Tip(icon: LucideIcons.listOrdered, label: 'Numbers', size: 18, onPressed: () => _line('1. ')),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: body,
          minLines: 10,
          maxLines: 30,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(hintText: 'What was discussed and agreed'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: decisions,
          minLines: 3,
          maxLines: 10,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(labelText: 'Decisions', hintText: 'One decision to a line'),
        ),
        Group(
          title: 'Tasks',
          top: 22,
          empty: 'No task.',
          trailing: PlusButton(tooltip: 'Add a task', onPressed: () => _task(s, people)),
          children: [
            for (final t in tasks)
              Item(
                icon: Icons.task_outlined,
                title: t.what,
                meta: [
                  people.where((p) => p.id == t.who).firstOrNull?.name ?? 'Choose a person',
                  if (t.due != null) 'by ${DateFormat('d MMM').format(DateTime.fromMillisecondsSinceEpoch(t.due!))}',
                ].join(' · '),
                trailing: Tip(icon: Icons.delete_outline, label: 'Remove', size: 16, danger: true, onPressed: () => setState(() {
                    touched = true;
                    tasks.remove(t);
                  })),
                onTap: () => _task(s, people, t),
              ),
          ],
        ),
        if (draft == null)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Note('To add files, save the draft and open it again.', tint: Tint.muted),
          )
        else
          SchoolWatch<List<DeptFile>>(
            tables: const {'dept_minutes'},
            query: (db, s) => deptFilesOf(db.value('SELECT files FROM dept_minutes WHERE id = ?', [bytesOf(draft.id)])),
            builder: (context, files) => DeptFiles(kind: 'minutes', of: draft.id, files: files, may: true),
          ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton(onPressed: () => _save(s, publish: true), child: const Text('Publish to those invited')),
            OutlinedButton(onPressed: () => _save(s, publish: false), child: const Text('Save the draft')),
          ],
        ),
      ],
    ),
    );
  }
}

// ---------- printing the minutes ----------

bool _unicode = false;
String _latin(String s) => _unicode
    ? s
    : s
          .replaceAll('—', '-')
          .replaceAll('–', '-')
          .replaceAll('’', "'")
          .replaceAll('‘', "'")
          .replaceAll('“', '"')
          .replaceAll('”', '"')
          .replaceAll('…', '...')
          .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

/// The minutes of a meeting as a PDF: who was invited and how they answered, the minutes, the decisions and the tasks.
Future<Uint8List> minutesPdf({
  required String school,
  required String department,
  required String title,
  required int starts,
  String? place,
  required int version,
  int? published,
  required String body,
  String? decisions,
  required List<({String name, int state})> people,
  required List<({String what, String who, int? due, bool done})> tasks,
  bool useFonts = true,
}) async {
  pw.ThemeData? theme;
  _unicode = false;
  if (useFonts) {
    try {
      theme = pw.ThemeData.withFont(
        base: pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf')),
        bold: pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf')),
      );
      _unicode = true;
    } catch (_) {
      _unicode = false;
    }
  }
  final ink = PdfColors.black, muted = PdfColor.fromInt(0xFF4A4F63);
  pw.Widget para(rich.Para p) => switch (p) {
    rich.TextPara t => pw.Padding(padding: const pw.EdgeInsets.only(bottom: 6), child: _runs(t.inlines, 10.5)),
    rich.ListPara l => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6, left: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < l.items.length; i++)
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(width: 16, child: pw.Text(l.ordered ? '${l.start + i}.' : '-', style: const pw.TextStyle(fontSize: 10.5))),
                pw.Expanded(child: _runs(l.items[i], 10.5)),
              ],
            ),
        ],
      ),
    ),
    rich.TablePara t => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.TableHelper.fromTextArray(
        data: [
          [for (final h in t.head) _latin(rich.plainOf(h))],
          for (final r in t.rows) [for (final c in r) _latin(rich.plainOf(c))],
        ],
        cellStyle: const pw.TextStyle(fontSize: 9.5),
        headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
      ),
    ),
    rich.MathPara m => pw.Text(_latin(m.tex), style: const pw.TextStyle(fontSize: 10.5)),
  };
  final doc = pw.Document(theme: theme, title: _latin('$title - minutes'), author: _latin(school), creator: 'Eduxal');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(44, 40, 44, 40),
      footer: (c) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _latin(
              'Version $version${published == null ? ' (draft)' : ', published ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(published))}'}',
            ),
            style: pw.TextStyle(fontSize: 8, color: muted),
          ),
          pw.Text('${c.pageNumber}/${c.pagesCount}', style: pw.TextStyle(fontSize: 8, color: muted)),
        ],
      ),
      build: (c) => [
        pw.Text(
          _latin(school),
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: muted),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          _latin(title),
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: ink),
        ),
        pw.Text(
          _latin(
            'Minutes · $department · ${DateFormat('EEEE d MMMM y, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(starts))}${place == null ? '' : ' · $place'}',
          ),
          style: pw.TextStyle(fontSize: 10.5, color: muted),
        ),
        pw.SizedBox(height: 14),
        pw.Text('Attendance', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Wrap(
          spacing: 14,
          runSpacing: 2,
          children: [for (final p in people) pw.Text(_latin('${p.name}: ${_states[p.state].toLowerCase()}'), style: const pw.TextStyle(fontSize: 9.5))],
        ),
        pw.SizedBox(height: 14),
        for (final p in rich.parseRich(body)) para(p),
        if ((decisions ?? '').trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text('Decisions', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          for (final p in rich.parseRich(decisions!)) para(p),
        ],
        if (tasks.isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text('Tasks', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          for (final t in tasks)
            pw.Text(
              _latin(
                '${t.done ? '[x]' : '[ ]'} ${t.what} - ${t.who}${t.due == null ? '' : ', by ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(t.due!))}'}',
              ),
              style: const pw.TextStyle(fontSize: 10),
            ),
        ],
      ],
    ),
  );
  return doc.save();
}

pw.Widget _runs(List<rich.Inline> xs, double size) => pw.RichText(
  text: pw.TextSpan(
    children: [
      for (final x in xs)
        switch (x) {
          rich.Words w => pw.TextSpan(
            text: _latin(w.text),
            style: pw.TextStyle(
              fontSize: size,
              fontWeight: w.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontStyle: w.italic ? pw.FontStyle.italic : pw.FontStyle.normal,
            ),
          ),
          rich.Maths m => pw.TextSpan(
            text: _latin(m.tex),
            style: pw.TextStyle(fontSize: size),
          ),
        },
    ],
  ),
);

Future<void> printMinutes(
  BuildContext context,
  SchoolCtx s,
  Map<String, Object?> m,
  String department,
  MinutesVersion v,
  List<Map<String, Object?>> invites,
  List<TaskRow> tasks,
) async {
  try {
    final bytes = await minutesPdf(
      school: s.name,
      department: department,
      title: (m['title'] as String?) ?? '',
      starts: (m['starts'] as int?) ?? 0,
      place: m['place'] as String?,
      version: v.version,
      published: v.published,
      body: v.body,
      decisions: v.decisions,
      people: [for (final i in invites) (name: (i['name'] as String?) ?? '', state: (i['attendance'] as int?) ?? 0)],
      tasks: [for (final t in tasks) (what: t.what, who: t.whoName, due: t.due, done: t.done != null)],
    );
    final name = '${m['title']}-minutes'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save the minutes',
      fileName: '$name.pdf',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      bytes: bytes,
    );
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('Minutes saved as a PDF.');
  } catch (e) {
    toast('Could not save the PDF: $e', bad: true);
  }
}

// ---------- the tab: records ----------

class DepartmentRecords extends StatelessWidget {
  const DepartmentRecords({super.key, required this.dept, required this.name});
  final String dept;
  final String name;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.canFully('dept_records', 'add', [_at(dept)]);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'dept_records'},
      query: (db, s) => db.select('SELECT id, title, body, day, open, files FROM dept_records WHERE department = ? ORDER BY day DESC, title', [bytesOf(dept)]),
      builder: (context, rows) {
        var q = '';
        return StatefulBuilder(
          builder: (context, set) {
            final shown = [
              for (final r in rows)
                if (q.isEmpty || '${r['title']} ${r['body'] ?? ''}'.toLowerCase().contains(q.toLowerCase())) r,
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => set(() => q = v),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search the records'),
                ),
                Group(
                  title: 'Records',
                  top: 14,
                  count: shown.length,
                  empty: rows.isEmpty ? 'No records yet.' : 'Nothing matches.',
                  trailing: may ? PlusButton(tooltip: 'Add a record', onPressed: () => editRecord(context, dept, null)) : null,
                  children: [
                    for (final r in shown)
                      Item(
                        icon: Icons.description_outlined,
                        title: (r['title'] as String?) ?? '',
                        meta: [
                          DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch((r['day'] as int?) ?? 0)),
                          r['open'] == 1 ? 'Open to staff' : 'Members only',
                        ].join(' · '),
                        chevron: true,
                        onTap: () => go(context, RecordPage(id: hexOf(r['id']))),
                      ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

Future<void> editRecord(BuildContext context, String dept, Map<String, Object?>? r) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: r == null ? 'A record' : 'Change the record',
    submit: 'Save',
    fields: [
      FieldSpec('title', 'Title', value: r?['title'] ?? '', required: true, max: 160),
      FieldSpec('day', 'Date', type: FieldType.date, value: r?['day'] ?? DateTime.now().millisecondsSinceEpoch),
      FieldSpec('body', 'Notes', type: FieldType.textarea, value: r?['body'] ?? ''),
      FieldSpec(
        'open',
        'Open to all staff',
        type: FieldType.checkbox,
        value: r?['open'] == 1,
        hint: 'Off: only the members of the department and those who may read its records.',
      ),
    ],
    onSubmit: (v) async {
      final title = v.text('title') ?? '';
      if (title.isEmpty) throw 'Give the record a title.';
      final day = v.ms('day') ?? DateTime.now().millisecondsSinceEpoch, now = DateTime.now().millisecondsSinceEpoch;
      final body = v.text('body');
      if (r == null) {
        final id = newId();
        s.sync.act(
          'dept_records',
          'add',
          DeptRecordsAdd(id: id, department: bytesOf(dept), title: title, body: body, day: Int64(day), open: v.flag('open')),
          what: 'Add the record $title',
          local: (l) => l.put('dept_records', {
            'id': id,
            'department': bytesOf(dept),
            'title': title,
            'body': body,
            'day': day,
            'open': v.flag('open') ? 1 : 0,
            'staff': bytesOf(s.me),
            'created': now,
            'updated': now,
          }),
        );
      } else {
        s.sync.act(
          'dept_records',
          'edit',
          DeptRecordsEdit(
            id: r['id'] as List<int>,
            title: title,
            body: body ?? '',
            day: Int64(day),
            open: v.flag('open'),
            clear_6: [if (body == null) Int64(3)],
          ),
          what: 'Change the record $title',
          local: (l) => l.put('dept_records', {'id': r['id'], 'title': title, 'body': body, 'day': day, 'open': v.flag('open') ? 1 : 0, 'updated': now}),
        );
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

class RecordPage extends StatelessWidget {
  const RecordPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'dept_records'},
      query: (db, s) => db.first('SELECT * FROM dept_records WHERE id = ?', [bytesOf(id)]),
      builder: (context, r) {
        if (r == null) {
          return const DrillPage(
            title: 'Record',
            children: [
              SizedBox(height: 14),
              Note('This record is no longer on this device.', tint: Tint.muted),
            ],
          );
        }
        final dept = hexOf(r['department']);
        final may = s.access.canFully('dept_records', 'edit', [_at(dept)]);
        final files = deptFilesOf(r['files']);
        return DrillPage(
          title: (r['title'] as String?) ?? '',
          subtitle:
              '${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch((r['day'] as int?) ?? 0))} · ${r['open'] == 1 ? 'Open to staff' : 'Members only'}',
          actions: [
            if (may) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => editRecord(context, dept, r)),
            if (may) Tip(icon: Icons.delete_outline, label: 'Remove', danger: true, onPressed: () => _remove(context, s, r)),
          ],
          children: [
            const SizedBox(height: 12),
            if ((r['body'] as String?)?.isNotEmpty == true) rich.RichView(r['body'] as String, style: Ex.text(size: 15, color: kBody, height: 1.5)),
            DeptFiles(kind: 'records', of: id, files: files, may: may),
          ],
        );
      },
    );
  }

  Future<void> _remove(BuildContext context, SchoolCtx s, Map<String, Object?> r) async {
    final yes = await confirm(context, title: 'Remove ${r['title']}?', body: 'The record and its files go.', yes: 'Remove', danger: true);
    if (!yes || !context.mounted) return;
    s.sync.act(
      'dept_records',
      'remove',
      DeptRecordsRemove(id: r['id'] as List<int>),
      what: 'Remove the record',
      local: (l) => l.remove('dept_records', {'id': r['id']}),
    );
    Navigator.of(context).maybePop();
  }
}

// ---------- the tab: requests ----------

/// What this department has asked finance for: the school's purchases that name it. A new one starts here with the department filled in.
class DepartmentRequests extends StatelessWidget {
  const DepartmentRequests({super.key, required this.dept, required this.name});
  final String dept;
  final String name;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final may = s.access.anywhere('purchases', 'create');
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'purchases', 'needs', 'users'},
      query: (db, s) => db.select(
        'SELECT p.id, p.number, p.title, p.status, p.total, u.name AS who FROM purchases p LEFT JOIN users u ON u.id = p.requester WHERE p.department = ? ORDER BY p.number DESC',
        [bytesOf(dept)],
      ),
      builder: (context, rows) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: 'Requests to finance',
              top: 18,
              empty: 'Nothing asked for yet. Ask finance for items or services for $name here.',
              trailing: may ? PlusButton(tooltip: 'Ask for something', onPressed: () => _ask(context, s)) : null,
              children: [
                for (final r in rows)
                  Item(
                    icon: Icons.request_quote_outlined,
                    title: '#${r['number']} ${r['title']}',
                    meta: [
                      purchaseSteps[(r['status'] as int?) ?? 0],
                      (r['who'] as String?) ?? '',
                      if ((r['total'] as int?) != 0) s.cash(r['total'] as int?),
                    ].where((x) => x.isNotEmpty).join(' · '),
                    chevron: true,
                    onTap: () => go(context, PurchasePage(id: hexOf(r['id']))),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Note(
                'Items and services only: people are not asked for here. A request goes through the school\'s purchases: it is asked, approved, paid and received there.',
                tint: Tint.muted,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _ask(BuildContext context, SchoolCtx s) async {
    final ok = await openForm(
      context,
      title: 'Ask finance · $name',
      intro: 'Name what the department needs. You add the items on the next page.',
      submit: 'Start',
      fields: const [FieldSpec('title', 'What for', required: true, max: 120)],
      onSubmit: (v) async {
        final title = v.text('title') ?? '';
        if (title.isEmpty) throw 'Say what it is for.';
        final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
        final number = ((s.db.value('SELECT max(number) FROM purchases') as int?) ?? 0) + 1;
        s.sync.act(
          'purchases',
          'create',
          PurchasesCreate(id: id, title: title, department: bytesOf(dept)),
          what: 'Start a request: $title',
          local: (l) => l.put('purchases', {
            'id': id,
            'number': number,
            'title': title,
            'department': bytesOf(dept),
            'status': 0,
            'requester': bytesOf(s.me),
            'total': 0,
            'created': now,
            'updated': now,
          }),
        );
        if (context.mounted) go(context, PurchasePage(id: hexOf(id)));
      },
    );
    if (ok) toast('Started. Add what you need and send it.');
  }
}

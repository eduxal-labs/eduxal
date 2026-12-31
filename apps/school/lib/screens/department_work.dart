// What a department does besides having members: Meetings (plan, invite, attendance, the minutes taken as entries and published to those invited, a new
// version for a change with the old ones kept, decisions and tasks that are ticked off, a PDF to print) and Requests (what the department has asked finance
// for: the school's purchases, with the department filled in). What is written down belongs to a meeting. Records a department wrote before are only read
// (a quiet line at the end of its Members). Written on this device first and sent to the school, like everything else.

import 'package:eduxal_core/content.dart' as rich;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'dept_files.dart';
import 'dept_kit.dart';
import 'finance_data.dart' show purchaseSteps;
import 'meeting_people.dart';
import 'minutes_model.dart';
import 'minutes_page.dart';
import 'minutes_pdf.dart';
import 'minutes_view.dart';
import 'purchases.dart' show PurchasePage;

export 'dept_files.dart';
export 'minutes_model.dart' show MinutesVersion, TaskRow;
export 'minutes_pdf.dart' show minutesPdf, printMinutes;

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

/// The day of a meeting as a small tile: the month over the day of the month.
class DateTile extends StatelessWidget {
  const DateTile(this.ms, {super.key, this.dim = false});
  final int ms;
  final bool dim;
  @override
  Widget build(BuildContext context) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return Container(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(color: dim ? Ex.paper3 : Ex.tealSoft, borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(DateFormat('MMM').format(d).toUpperCase(), style: Ex.text(size: 10.5, weight: FontWeight.w700, color: dim ? kMuted : Ex.tealInk).copyWith(letterSpacing: 0.6)),
          Text('${d.day}', style: Ex.heading(size: 18, color: dim ? kBody : Ex.ink)),
        ],
      ),
    );
  }
}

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
          leading: DateTile(m.starts, dim: m.status != 0 || !coming.contains(m)),
          title: m.title,
          meta: [DateFormat('EEE, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(m.starts)), if (m.place != null) m.place!, '${plural(m.invited, 'person', 'people')} invited'].join(' · '),
          tag: m.status == 2 ? 'Called off' : (m.mine == 3 ? 'Apology sent' : (m.status == 1 && m.present > 0 ? '${m.present} came' : null)),
          tagTint: m.status == 2 ? Tint.red : (m.status == 1 ? Tint.teal : Tint.amber),
          chevron: true,
          onTap: () => go(context, MeetingPage(id: m.id)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(title: 'Coming', top: 18, count: coming.length, empty: may ? 'Nothing planned. Plan a meeting with the + at the top.' : 'No meeting is planned.', children: [for (final m in coming) row(m)]),
            if (past.isNotEmpty) Group(title: 'Before', top: 24, count: past.length, children: [for (final m in past) row(m)]),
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
    intro: 'The ${plural(members.length, 'member')} of $name are invited and told. You can add others, and choose who writes the minutes.',
    submit: 'Plan',
    fields: [
      const FieldSpec('title', 'Title', required: true, max: 120, placeholder: 'Term planning'),
      const FieldSpec('starts', 'Starts', type: FieldType.dateTime, required: true),
      const FieldSpec('ends', 'Ends', type: FieldType.dateTime),
      const FieldSpec('place', 'Place', max: 120, placeholder: 'Staff room'),
      const FieldSpec('agenda', 'Agenda', type: FieldType.textarea, hint: 'What the meeting is to cover'),
      if (members.isNotEmpty) FieldSpec('scribe', 'Writes the minutes', type: FieldType.select, value: '', options: [('', 'Decide later'), for (final m in members) (m.id, m.name)]),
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

class MeetingPage extends StatefulWidget {
  const MeetingPage({super.key, required this.id});
  final String id;
  @override
  State<MeetingPage> createState() => _MeetingPageState();
}

typedef _MeetingData = ({Map<String, Object?>? m, List<Invitee> invites, List<MinutesVersion> versions, List<TaskRow> tasks, String deptName, String Function(String) names});

class _MeetingPageState extends State<MeetingPage> {
  String get id => widget.id;

  /// The person whose entries are shown (null everyone; '' the whole meeting).
  String? only;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<_MeetingData>(
      tables: const {'dept_meetings', 'dept_invites', 'dept_minutes', 'dept_entries', 'dept_tasks', 'users', 'departments'},
      query: (db, s) {
        final m = db.first('SELECT m.*, d.name AS dname FROM dept_meetings m LEFT JOIN departments d ON d.id = m.department WHERE m.id = ?', [bytesOf(id)]);
        final versions = versionsOf(db, id);
        final latest = versions.where((v) => v.status == 1).firstOrNull;
        return (m: m, invites: inviteesOf(db, id), versions: versions, tasks: latest == null ? <TaskRow>[] : tasksOf(db, latest.id), deptName: (m?['dname'] as String?) ?? 'Department', names: namesOf(db));
      },
      builder: (context, d) {
        final m = d.m;
        if (m == null) {
          return const DrillPage(title: 'Meeting', children: [SizedBox(height: 14), Note('This meeting is no longer on this device.', tint: Tint.muted)]);
        }
        final dept = hexOf(m['department']);
        final scribe = m['scribe'] == null ? null : hexOf(m['scribe']);
        final status = (m['status'] as int?) ?? 0;
        final head = s.access.canFully('dept_meetings', 'edit', [_at(dept)]);
        final writes = status != 2 && (s.access.canFully('dept_minutes', 'save', [_at(dept)]) || (scribe == s.me && s.access.can('dept_minutes', 'save', [_at(dept)])));
        final marks = status != 2 && mayMark(s, dept: dept, scribe: scribe);
        final published = d.versions.where((v) => v.status == 1).toList();
        final draft = d.versions.where((v) => v.status == 0).firstOrNull;
        final latest = published.firstOrNull;
        final mine = d.invites.where((i) => i.id == s.me).firstOrNull;
        final title = (m['title'] as String?) ?? '';
        final starts = (m['starts'] as int?) ?? 0;
        final scribeName = scribe == null ? null : d.names(scribe);
        final canPrint = latest != null || (draft != null && writes);

        // the main action, in words
        final String? action = !writes
            ? null
            : draft != null
            ? 'Go on with the draft'
            : latest != null
            ? 'Change as a new version'
            : 'Take the minutes';
        VoidCallback? onAction() => switch ((draft, latest)) {
          (final MinutesVersion dr, _) => () => go(context, MinutesPage(meeting: id, draft: dr.id)),
          (_, final MinutesVersion l) => () => _newVersion(context, s, l),
          _ => () => go(context, MinutesPage(meeting: id)),
        };

        final infoFirst = latest == null && draft == null;
        final info = <Widget>[
          if (status == 2) const Padding(padding: EdgeInsets.only(top: 12), child: Note('This meeting was called off.', tint: Tint.red)),
          Group(
            title: 'The meeting',
            top: status == 2 ? 14 : (infoFirst ? 6 : 24),
            children: [
              Item(
                icon: Icons.schedule,
                title: whenOf(starts),
                meta: [if (m['ends'] != null) 'until ${DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(m['ends'] as int))}', if (m['place'] != null) '${m['place']}'].join(' · '),
              ),
              if (scribeName != null) Item(icon: LucideIcons.notebookPen, leading: PersonPhoto(kind: PersonKind.user, id: scribe!, name: scribeName, size: 36), title: scribeName, meta: 'Writes the minutes'),
            ],
          ),
          if ((m['agenda'] as String?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 14), child: _card('Agenda', rich.RichView(m['agenda'] as String, style: Ex.text(size: 14.5, color: kBody, height: 1.5)))),
          if (mine != null && status == 0 && starts > DateTime.now().millisecondsSinceEpoch && mine.attendance != 3)
            Padding(padding: const EdgeInsets.only(top: 14), child: DeptButton('Send my apology', primary: false, icon: Icons.event_busy_outlined, onPressed: () => _apology(context, s), expand: true)),
          Group(
            title: 'Invited',
            count: d.invites.length,
            top: 22,
            trailing: status != 2 && mayInvite(s, dept) ? DeptIcon(icon: Icons.person_add_alt, tooltip: 'Change who is invited', onPressed: () => changeInvited(context, meeting: id)) : null,
            children: [
              for (final i in d.invites)
                Item(
                  icon: Icons.person_outline,
                  leading: PersonPhoto(kind: PersonKind.user, id: i.id, name: i.name, size: 36),
                  title: i.name,
                  meta: [if (i.attendance != 1) attendanceWords[i.attendance], if ((i.note ?? '').isNotEmpty) i.note!].join(' · '),
                  tag: i.attendance == 1 ? 'Present' : null,
                  tagTint: Tint.teal,
                  chevron: marks,
                  onTap: marks ? () => markOne(context, meeting: id, who: i) : null,
                ),
            ],
          ),
        ];

        final entries = latest?.entries ?? const <MinuteEntry>[];
        final shownEntries = [
          for (final e in entries)
            if (only == null || (only == '' ? e.person == null : e.person == only)) e,
        ];
        final speakers = [
          for (final p in {for (final e in entries) if (e.person != null) e.person!}) (id: p, name: d.names(p)),
        ]..sort((a, b) => a.name.compareTo(b.name));
        final taskOf = {for (final t in d.tasks) t.id: t};
        final minutes = <Widget>[
          if (draft != null && writes)
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Group(
                title: 'Draft',
                top: 0,
                children: [
                  Item(
                    icon: LucideIcons.notebookPen,
                    title: 'Version ${draft.version}: ${plural(draft.entries.length, 'entry', 'entries')}',
                    meta: 'Not published yet. Only you and the head see it.',
                    tint: Tint.amber,
                    chevron: true,
                    onTap: () => go(context, MinutesPage(meeting: id, draft: draft.id)),
                  ),
                ],
              ),
            ),
          if (latest == null)
            Group(title: 'Minutes', top: 22, empty: writes ? 'Not written yet.' : 'The minutes are not published yet.', children: const [])
          else ...[
            Block(
              title: 'Minutes',
              top: 24,
              trailing: Text('Version ${latest.version}${latest.published == null ? '' : ' · ${whenOf(latest.published!)}'}', style: Ex.text(size: 12.5, color: kMuted)),
              children: [
                if (entries.isEmpty)
                  _card(null, rich.RichView(latest.body, style: Ex.text(size: 14.5, color: kBody, height: 1.5)))
                else ...[
                  if (speakers.length > 1) PersonFilter(people: speakers, value: only, onChanged: (v) => setState(() => only = v)),
                  if (shownEntries.isEmpty) const Note('Nothing from them in these minutes.', tint: Tint.muted),
                  for (final e in shownEntries) EntryTile(entry: e, names: d.names, done: e.kind == 2 ? taskOf[e.id]?.done : null),
                ],
              ],
            ),
            if (entries.isEmpty && (latest.decisions ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: _card('Decisions', rich.RichView(latest.decisions!, style: Ex.text(size: 14.5, color: kBody, height: 1.5)))),
            if (entries.any((e) => e.kind == 1))
              Group(
                title: 'Decisions',
                top: 24,
                count: entries.where((e) => e.kind == 1).length,
                children: [
                  for (final e in entries.where((e) => e.kind == 1))
                    Item(icon: LucideIcons.gavel, tint: Tint.teal, title: e.said, meta: e.person == null ? null : d.names(e.person!)),
                ],
              ),
            if (latest.files.isNotEmpty) DeptFiles(kind: 'minutes', of: latest.id, files: latest.files, may: false, top: 24),
            if (published.length > 1)
              Group(
                title: 'History',
                top: 24,
                children: [
                  for (final v in published)
                    Item(
                      icon: Icons.history,
                      title: 'Version ${v.version}${v.id == latest.id ? ' (this one)' : ''}',
                      meta: v.published == null ? null : whenOf(v.published!),
                      chevron: true,
                      onTap: () => _version(context, d, v),
                    ),
                ],
              ),
          ],
          if (d.tasks.isNotEmpty)
            Group(
              title: 'Tasks',
              top: 24,
              count: d.tasks.length,
              children: [
                for (final t in d.tasks)
                  Item(
                    icon: t.done == null ? Icons.radio_button_unchecked : Icons.check_circle,
                    tint: t.done == null ? Tint.ink : Tint.teal,
                    leading: _Tick(on: t.done != null, enabled: _mayTick(s, t, dept), label: t.done == null ? 'Tick off ${t.what}' : 'Take the tick off ${t.what}', onTap: () => _tick(s, t)),
                    title: t.what,
                    meta: [t.whoName, if (t.due != null) 'by ${DateFormat('d MMM').format(DateTime.fromMillisecondsSinceEpoch(t.due!))}'].join(' · '),
                    onTap: _mayTick(s, t, dept) ? () => _tick(s, t) : null,
                  ),
              ],
            ),
          if (head && status != 1 && d.versions.isEmpty)
            Group(title: 'Change', top: 24, children: [Item(icon: Icons.delete_outline, title: 'Delete this meeting', tint: Tint.red, onTap: () => _delete(context, s, m))]),
        ];

        final wide = isWide(context);
        return DrillPage(
          title: title,
          subtitle: '${d.deptName} · ${whenOf(starts)}',
          actions: [
            if (canPrint)
              DeptIcon(
                icon: Icons.print_outlined,
                tooltip: 'Print the minutes',
                onPressed: () {
                  final v = latest ?? draft!;
                  printMinutes(
                    context,
                    s,
                    m,
                    d.deptName,
                    v,
                    [for (final i in d.invites) {'name': i.name, 'attendance': i.attendance}],
                    d.tasks,
                    entries: [for (final e in v.entries) (person: e.person == null ? '' : d.names(e.person!), kind: e.kind, said: e.said, who: e.who == null ? null : d.names(e.who!), due: e.due, done: taskOf[e.id]?.done != null, at: e.at)],
                  );
                },
              ),
            if (head && status != 2) DeptIcon(icon: Icons.edit_outlined, tooltip: 'Change the meeting', onPressed: () => _edit(context, s, m)),
            if (head && status == 0) DeptIcon(icon: Icons.cancel_outlined, tooltip: 'Call off', danger: true, onPressed: () => _status(context, s, m)),
          ],
          action: action,
          onAction: action == null ? null : onAction(),
          rail: wide ? info : const [],
          // a meeting with minutes opens on them; one still to come opens on when and who
          children: [const SizedBox(height: 8), if (!wide && infoFirst) ...info, ...minutes, if (!wide && !infoFirst) ...info],
        );
      },
    );
  }

  bool _mayTick(SchoolCtx s, TaskRow t, String dept) => (t.who == s.me && s.access.can('dept_tasks', 'done', [_at(dept)])) || s.access.canFully('dept_tasks', 'done', [_at(dept)]);

  Widget _card(String? title, Widget child) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[Text(title, style: Ex.text(size: 12.5, weight: FontWeight.w800, color: kMuted)), const SizedBox(height: 6)],
        child,
      ],
    ),
  );

  /// A new version starts from the last one: its entries (a text written before becomes the first entry, its decisions and tasks follow) are copied
  /// into a draft, which is made here at once, and the minutes page opens on it.
  void _newVersion(BuildContext context, SchoolCtx s, MinutesVersion from) {
    final minutes = freshId(), w = MinutesWriter(s, meeting: id, minutes: minutes), now = DateTime.now().millisecondsSinceEpoch;
    final copy = <MinuteEntry>[];
    if (from.entries.isNotEmpty) {
      for (final (i, e) in from.entries.indexed) {
        copy.add(e.copy(id: freshId(), pos: i));
      }
    } else {
      var n = 0;
      if (from.body.trim().isNotEmpty && from.body.trim() != '-') {
        copy.add(MinuteEntry(id: freshId(), pos: n++, said: from.body.trim().length > maxEntryText ? from.body.trim().substring(0, maxEntryText) : from.body.trim(), at: now));
      }
      for (final line in (from.decisions ?? '').split('\n')) {
        if (line.trim().isNotEmpty) copy.add(MinuteEntry(id: freshId(), pos: n++, said: line.trim().length > maxEntryText ? line.trim().substring(0, maxEntryText) : line.trim(), kind: 1, at: now));
      }
      for (final t in tasksOf(s.db, from.id)) {
        copy.add(MinuteEntry(id: freshId(), pos: n++, said: t.what, kind: 2, who: t.who, due: t.due, at: now));
      }
    }
    if (copy.isEmpty) {
      go(context, MinutesPage(meeting: id));
      return;
    }
    w.write(put: copy, what: 'Start version ${from.version + 1} of the minutes');
    go(context, MinutesPage(meeting: id, draft: minutes));
  }

  void _version(BuildContext context, _MeetingData d, MinutesVersion v) => openSheet<void>(
    context,
    title: 'Version ${v.version}',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (v.published != null) Text('Published ${whenOf(v.published!)}', style: Ex.text(size: 13, color: kMuted)),
        const SizedBox(height: 10),
        if (v.entries.isEmpty) ...[
          rich.RichView(v.body, style: Ex.text(size: 14.5, color: kBody, height: 1.5)),
          if ((v.decisions ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Decisions', style: Ex.text(size: 12.5, weight: FontWeight.w800, color: kMuted)),
            rich.RichView(v.decisions!, style: Ex.text(size: 14.5, color: kBody, height: 1.5)),
          ],
        ] else
          for (final e in v.entries) Padding(padding: const EdgeInsets.only(bottom: 8), child: EntryTile(entry: e, names: d.names)),
        if (v.files.isNotEmpty) DeptFiles(kind: 'minutes', of: v.id, files: v.files, may: false, top: 14),
      ],
    ),
  );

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
      local: (l) => l.put('dept_invites', {'meeting': bytesOf(id), 'user': bytesOf(s.me), 'attendance': 3, 'note': note.isEmpty ? null : note, 'updated': DateTime.now().millisecondsSinceEpoch}),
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
          FieldSpec('scribe', 'Writes the minutes', type: FieldType.select, value: m['scribe'] == null ? '' : hexOf(m['scribe']), options: [('', 'Decide later'), for (final x in members) (x.id, x.name)]),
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
            clear_8: [if (v.ms('ends') == null) Int64(4), if (v.text('place') == null) Int64(5), if (v.text('agenda') == null) Int64(6), if (scribe == null) Int64(7)],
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

  Future<void> _status(BuildContext context, SchoolCtx s, Map<String, Object?> m) async {
    final yes = await confirm(context, title: 'Call off ${m['title']}?', body: 'Everyone invited is told.', yes: 'Call off', danger: true);
    if (!yes) return;
    s.sync.act('dept_meetings', 'cancel', DeptMeetingsCancel(id: bytesOf(id)), what: 'Call off the meeting', local: (l) => l.put('dept_meetings', {'id': bytesOf(id), 'status': 2}));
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

/// A round tick box for a task, 44 px to touch.
class _Tick extends StatelessWidget {
  const _Tick({required this.on, required this.enabled, required this.label, required this.onTap});
  final bool on;
  final bool enabled;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => DeptIcon(icon: on ? Icons.check_circle : Icons.radio_button_unchecked, tooltip: label, selected: on, onPressed: enabled ? onTap : null, size: 22);
}

// ---------- records written before: only read ----------

/// Whether a department has records written before (they are read from its Members tab, nothing more is written there).
bool hasRecords(Db db, String dept) => db.count('SELECT count(*) FROM dept_records WHERE department = ?', [bytesOf(dept)]) > 0;

/// The records a department wrote before, to read.
class DepartmentRecordsPage extends StatelessWidget {
  const DepartmentRecordsPage({super.key, required this.dept, required this.name});
  final String dept;
  final String name;
  @override
  Widget build(BuildContext context) => SchoolWatch<List<Map<String, Object?>>>(
    tables: const {'dept_records'},
    query: (db, s) => db.select('SELECT id, title, day, open FROM dept_records WHERE department = ? ORDER BY day DESC, title', [bytesOf(dept)]),
    builder: (context, rows) => DrillPage(
      title: 'Records written before',
      subtitle: name,
      children: [
        const SizedBox(height: 12),
        const Note('What a department writes down now belongs to a meeting. These were written before, and stay here to read.', tint: Tint.muted),
        Group(
          title: 'Records',
          count: rows.length,
          top: 18,
          empty: 'No records.',
          children: [
            for (final r in rows)
              Item(
                icon: Icons.description_outlined,
                title: (r['title'] as String?) ?? '',
                meta: [DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch((r['day'] as int?) ?? 0)), r['open'] == 1 ? 'Open to staff' : 'Members only'].join(' · '),
                chevron: true,
                onTap: () => go(context, RecordPage(id: hexOf(r['id']))),
              ),
          ],
        ),
      ],
    ),
  );
}

/// One record written before, to read.
class RecordPage extends StatelessWidget {
  const RecordPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => SchoolWatch<Map<String, Object?>?>(
    tables: const {'dept_records'},
    query: (db, s) => db.first('SELECT * FROM dept_records WHERE id = ?', [bytesOf(id)]),
    builder: (context, r) {
      if (r == null) {
        return const DrillPage(title: 'Record', children: [SizedBox(height: 14), Note('This record is no longer on this device.', tint: Tint.muted)]);
      }
      return DrillPage(
        title: (r['title'] as String?) ?? '',
        subtitle: '${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch((r['day'] as int?) ?? 0))} · ${r['open'] == 1 ? 'Open to staff' : 'Members only'}',
        children: [
          const SizedBox(height: 12),
          if ((r['body'] as String?)?.isNotEmpty == true) rich.RichView(r['body'] as String, style: Ex.text(size: 15, color: kBody, height: 1.5)),
          DeptFiles(kind: 'records', of: id, files: deptFilesOf(r['files']), may: false),
        ],
      );
    },
  );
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
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'purchases', 'needs', 'users'},
      query: (db, s) => db.select(
        'SELECT p.id, p.number, p.title, p.status, p.total, u.name AS who FROM purchases p LEFT JOIN users u ON u.id = p.requester WHERE p.department = ? ORDER BY p.number DESC',
        [bytesOf(dept)],
      ),
      builder: (context, rows) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Group(
            title: 'Requests to finance',
            top: 18,
            count: rows.length,
            empty: 'Nothing asked for yet. Ask finance for items or services for $name with the + at the top.',
            children: [
              for (final r in rows)
                Item(
                  icon: Icons.request_quote_outlined,
                  title: '#${r['number']} ${r['title']}',
                  meta: [purchaseSteps[(r['status'] as int?) ?? 0], (r['who'] as String?) ?? '', if ((r['total'] as int?) != 0) s.cash(r['total'] as int?)].where((x) => x.isNotEmpty).join(' · '),
                  chevron: true,
                  onTap: () => go(context, PurchasePage(id: hexOf(r['id']))),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Note('Items and services only: people are not asked for here. A request goes through the school\'s purchases: it is asked, approved, paid and received there.', tint: Tint.muted),
          ),
        ],
      ),
    );
  }
}

/// May this person ask finance for something for a department.
bool mayAsk(SchoolCtx s) => s.access.anywhere('purchases', 'create');

Future<void> askFinance(BuildContext context, String dept, String name) async {
  final s = School.of(context);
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
        local: (l) => l.put('purchases', {'id': id, 'number': number, 'title': title, 'department': bytesOf(dept), 'status': 0, 'requester': bytesOf(s.me), 'total': 0, 'created': now, 'updated': now}),
      );
      if (context.mounted) go(context, PurchasePage(id: hexOf(id)));
    },
  );
  if (ok) toast('Started. Add what you need and send it.');
}

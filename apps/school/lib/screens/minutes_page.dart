// Taking the minutes of a meeting, while it happens. The people invited are shown to pick from with one tap, then a comfortable place to write, then Add;
// the entries stand one under another with photo, name, time and words. Tap one to change it, move it up or down or delete it (with undo). Each entry is
// kept on this device the moment it is added and sent to the school after it, so nothing is lost when the app closes or there is no connection. The one
// who spoke is not chosen again by accident: after an entry nobody is chosen. Someone who speaks is marked present. On a phone the writing place stays
// above the keyboard; on a wide screen the people are at one side and the entries in the middle.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../data/access.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'dept_files.dart';
import 'dept_kit.dart';
import 'meeting_people.dart';
import 'minutes_model.dart';
import 'minutes_pdf.dart';
import 'minutes_view.dart';

/// What the page reads from the device in one go.
Place _at(String dept) => (scope: Scope.department, object: dept);

class _Data {
  _Data(this.meeting, this.dept, this.deptName, this.people, this.entries, this.draft, this.published, this.names, this.over);
  final Map<String, Object?>? meeting;
  final String dept;
  final String deptName;
  final List<Invitee> people;
  final List<MinuteEntry> entries;

  /// The draft this page writes (null until the first entry is written).
  final MinutesVersion? draft;
  final MinutesVersion? published;
  final String Function(String) names;

  /// This draft was published (on another device) while the page was open, and there is no newer one.
  final bool over;
}

class MinutesPage extends StatefulWidget {
  const MinutesPage({super.key, required this.meeting, this.draft});
  final String meeting;

  /// The id of the draft to go on with; null to start one (it comes to be with the first entry).
  final String? draft;
  @override
  State<MinutesPage> createState() => _MinutesPageState();
}

class _MinutesPageState extends State<MinutesPage> {
  /// The draft that is written: the one it was opened on, or the one these minutes have by now (another device started it, or this one was published and
  /// what was still to be sent went into the next version).
  late String minutes = widget.draft ?? freshId();
  final text = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  String? who;
  int kind = 0;
  String? taskWho;
  int? taskDue;
  String? error;
  bool _has = false;

  @override
  void initState() {
    super.initState();
    text.addListener(() {
      // only when there are words or none changes: not at every letter (the page reads the whole version again each time it is built)
      final has = text.text.trim().isNotEmpty;
      if (has != _has) setState(() => _has = has);
    });
  }

  @override
  void dispose() {
    text.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  _Data _read(SchoolCtx s) {
    final m = s.db.first('SELECT m.*, d.name AS dname FROM dept_meetings m LEFT JOIN departments d ON d.id = m.department WHERE m.id = ?', [bytesOf(widget.meeting)]);
    final versions = versionsOf(s.db, widget.meeting);
    var draft = versions.where((v) => v.id == minutes).firstOrNull;
    final over = draft?.status == 1;
    if (draft == null || over) {
      draft = versions.where((v) => v.status == 0).firstOrNull;
      if (draft != null) minutes = draft.id;
    }
    return _Data(
      m,
      m == null ? '' : hexOf(m['department']),
      (m?['dname'] as String?) ?? 'Department',
      inviteesOf(s.db, widget.meeting),
      draft?.entries ?? const [],
      draft,
      versions.where((v) => v.status == 1).firstOrNull,
      namesOf(s.db),
      over && draft == null,
    );
  }

  MinutesWriter _writer(SchoolCtx s) => MinutesWriter(s, meeting: widget.meeting, minutes: minutes);

  bool get _ready => who != null && _has;

  Future<void> _task(SchoolCtx s, _Data d) async {
    final ok = await openForm(
      context,
      title: 'The task',
      submit: 'Done',
      fields: [
        FieldSpec('who', 'Who does it', type: FieldType.select, value: taskWho ?? (who != null && who!.isNotEmpty ? who : ''), options: [for (final p in d.people) (p.id, p.name)]),
        FieldSpec('due', 'By when', type: FieldType.date, value: taskDue),
      ],
      onSubmit: (v) async {
        final w = v.text('who');
        if (w == null) throw 'Choose who does it.';
        taskWho = w;
        taskDue = v.ms('due');
      },
    );
    if (ok && mounted) setState(() {});
  }

  void _add(SchoolCtx s, _Data d) {
    final said = text.text.trim();
    if (who == null) return setState(() => error = 'Choose who spoke first.');
    if (said.isEmpty) return setState(() => error = 'Write what was said.');
    if (said.length > maxEntryText) return setState(() => error = 'That is too long for one entry. Split it in two.');
    if (kind == 2 && said.length > 300) return setState(() => error = 'A task is short: at most 300 letters. Put the rest in an entry of its own.');
    if (d.entries.length >= maxEntries) return setState(() => error = 'This version has as many entries as it can hold. Publish it and go on in a new version.');
    final person = who!.isEmpty ? null : who;
    final doer = kind == 2 ? (taskWho ?? person) : null;
    if (kind == 2 && doer == null) {
      setState(() => error = 'Say who does the task.');
      _task(s, d);
      return;
    }
    final next = d.entries.isEmpty ? 0 : d.entries.map((e) => e.pos).reduce((a, b) => a > b ? a : b) + 1;
    final e = MinuteEntry(id: freshId(), pos: next, person: person, said: said, kind: kind, who: doer, due: kind == 2 ? taskDue : null, at: DateTime.now().millisecondsSinceEpoch);
    _writer(s).write(put: [e], what: 'Write the minutes');
    // someone who speaks is there: write it down for them (once, and not over what was written already)
    if (person != null && d.meeting != null && mayMark(s, dept: d.dept, scribe: d.meeting!['scribe'] == null ? null : hexOf(d.meeting!['scribe']))) {
      final p = d.people.where((x) => x.id == person).firstOrNull;
      if (p != null && p.attendance == 0) markAttendance(s, widget.meeting, {person: 1}, what: 'Write down that ${p.name} is present');
    }
    setState(() {
      text.clear();
      who = null;
      kind = 0;
      taskWho = null;
      taskDue = null;
      error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _open(SchoolCtx s, _Data d, MinuteEntry e) async {
    final sorted = d.entries;
    final i = sorted.indexWhere((x) => x.id == e.id);
    final pick = await pickOne<String>(
      context,
      title: e.person == null ? 'Whole meeting' : d.names(e.person!),
      options: [
        ('change', 'Change', e.said.length > 60 ? '${e.said.substring(0, 60)}…' : e.said),
        if (i > 0) ('up', 'Move up', null),
        if (i >= 0 && i < sorted.length - 1) ('down', 'Move down', null),
        ('delete', 'Delete', 'You can take it back'),
      ],
    );
    if (pick == null || !mounted) return;
    switch (pick) {
      case 'change':
        return _change(s, d, e);
      case 'up' || 'down':
        return _move(s, sorted, i, pick == 'up' ? -1 : 1);
      case 'delete':
        return _delete(s, e);
    }
  }

  /// Those invited, and [also]: someone the entry names already who is not on the list any more, so that changing the words never takes their name off.
  List<(String, String)> _choices(_Data d, String? also) => [
    for (final p in d.people) (p.id, p.name),
    if (also != null && !d.people.any((p) => p.id == also)) (also, d.names(also)),
  ];

  Future<void> _change(SchoolCtx s, _Data d, MinuteEntry e) async {
    var person = e.person, said = e.said, k = e.kind, doer = e.who, due = e.due;
    final ok = await openForm(
      context,
      title: 'Change the entry',
      submit: 'Save',
      fields: [
        FieldSpec('person', 'Who spoke', type: FieldType.select, value: person ?? '', options: [('', 'The whole meeting'), ..._choices(d, e.person)]),
        FieldSpec('kind', 'It is', type: FieldType.select, value: '$k', options: [for (final x in Kind.values) ('${x.index}', x.long)]),
        FieldSpec('said', 'What was said', type: FieldType.textarea, value: said, required: true, max: maxEntryText),
        FieldSpec('who', 'Who does the task', type: FieldType.select, value: doer ?? '', options: [('', 'Nobody: not a task'), ..._choices(d, e.who)]),
        FieldSpec('due', 'Task by when', type: FieldType.date, value: due),
      ],
      onSubmit: (v) async {
        person = v.text('person');
        said = v.text('said') ?? '';
        k = int.tryParse(v.text('kind') ?? '0') ?? 0;
        doer = v.text('who');
        due = v.ms('due');
        if (said.isEmpty) throw 'Write what was said.';
        if (k == 2 && doer == null) throw 'Choose who does the task.';
        if (k == 2 && said.length > 300) throw 'A task is short: at most 300 letters.';
      },
    );
    if (!ok || !mounted) return;
    final changed = e.copy()
      ..person = person
      ..said = said
      ..kind = k
      ..who = k == 2 ? doer : null
      ..due = k == 2 ? due : null;
    _writer(s).write(put: [changed], what: 'Change an entry of the minutes');
  }

  void _move(SchoolCtx s, List<MinuteEntry> sorted, int i, int by) {
    // positions are made whole again (0, 1, 2 ...) with the two swapped; only those that changed are sent
    final order = [...sorted];
    final other = i + by;
    if (other < 0 || other >= order.length) return;
    final t = order[i];
    order[i] = order[other];
    order[other] = t;
    final put = <MinuteEntry>[];
    for (final (n, e) in order.indexed) {
      if (e.pos != n) put.add(e.copy(pos: n));
    }
    _writer(s).write(put: put, what: 'Move an entry of the minutes');
  }

  void _delete(SchoolCtx s, MinuteEntry e) {
    _writer(s).write(remove: [e.id], what: 'Delete an entry of the minutes');
    toast('Entry deleted.', action: 'Undo', onAction: () => _writer(s).write(put: [e], what: 'Put an entry of the minutes back'));
  }

  Future<void> _publish(SchoolCtx s, _Data d) async {
    if (d.entries.isEmpty) return setState(() => error = 'Write at least one entry first.');
    if (_has) {
      return setState(() => error = 'What you wrote is not added yet. Add it, or clear it.');
    }
    final yes = await confirm(context, title: 'Publish the minutes?', body: 'Everyone invited is told and can read them. Published minutes are changed only as a new version.', yes: 'Publish');
    if (!yes || !mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'dept_minutes',
      'publish',
      DeptMinutesPublish(id: bytesOf(minutes)),
      what: 'Publish the minutes (version ${d.draft?.version ?? 1})',
      local: (l) => l.put('dept_minutes', {'id': bytesOf(minutes), 'status': 1, 'published': now}),
    );
    done('Published. Everyone invited is told.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  Future<void> _discard(SchoolCtx s) async {
    final yes = await confirm(context, title: 'Throw this draft away?', body: 'Its entries go. Published minutes stay as they are.', yes: 'Throw away', danger: true);
    if (!yes || !mounted) return;
    final mine = entriesOf(s.db, minutes);
    s.sync.act(
      'dept_minutes',
      'discard',
      DeptMinutesDiscard(id: bytesOf(minutes)),
      what: 'Throw away the draft of the minutes',
      local: (l) {
        for (final e in mine) {
          l.remove('dept_entries', {'id': bytesOf(e.id)});
          l.remove('dept_tasks', {'id': bytesOf(e.id)});
        }
        l.remove('dept_minutes', {'id': bytesOf(minutes)});
      },
    );
    Navigator.of(context).pop();
  }

  void _print(SchoolCtx s, _Data d) {
    final v = d.draft;
    if (v == null || d.meeting == null) return;
    final people = inviteesOf(s.db, widget.meeting);
    printMinutes(
      context,
      s,
      d.meeting!,
      d.deptName,
      v,
      [for (final p in people) {'user': bytesOf(p.id), 'attendance': p.attendance, 'name': p.name}],
      tasksOf(s.db, minutes),
      entries: [for (final e in v.entries) (person: e.person == null ? '' : d.names(e.person!), kind: e.kind, said: e.said, who: e.who == null ? null : d.names(e.who!), due: e.due, done: false, at: e.at)],
    );
  }

  Future<void> _files(SchoolCtx s, _Data d) async {
    final v = d.draft;
    if (v == null) return toast('Write an entry first. Files are added to a draft that has been saved.');
    await openSheet<void>(
      context,
      title: 'Files',
      builder: (c) => SchoolWatch<List<DeptFile>>(
        tables: const {'dept_minutes'},
        query: (db, s) => deptFilesOf(db.value('SELECT files FROM dept_minutes WHERE id = ?', [bytesOf(v.id)])),
        builder: (c, files) => DeptFiles(kind: 'minutes', of: v.id, files: files, may: true, top: 0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<_Data>(
      tables: const {'dept_meetings', 'dept_invites', 'dept_minutes', 'dept_entries', 'dept_tasks', 'users', 'departments'},
      query: (db, s) => _read(s),
      builder: (context, d) {
        final m = d.meeting;
        if (m == null) {
          return const DrillPage(title: 'Minutes', children: [SizedBox(height: 14), Note('This meeting is no longer on this device.', tint: Tint.muted)]);
        }
        final wide = isWide(context);
        final title = (m['title'] as String?) ?? 'Minutes';
        final scribe = m['scribe'] == null ? null : hexOf(m['scribe']);
        final canInvite = mayInvite(s, d.dept);
        final canMark = mayMark(s, dept: d.dept, scribe: scribe);
        final locked = (m['status'] as int?) == 2 || d.over;
        // only what this person may do is shown: the one who writes may publish and throw away their draft as the school's roles say
        bool may(String action) => s.access.canFully('dept_minutes', action, [_at(d.dept)]) || ((scribe == s.me || d.draft?.author == s.me) && s.access.can('dept_minutes', action, [_at(d.dept)]));
        final starts = (m['starts'] as int?) ?? 0;
        final sub = d.draft == null
            ? (d.published == null ? 'Minutes · ${d.deptName}' : 'A new version · ${d.deptName}')
            : 'Draft, version ${d.draft!.version} · ${d.deptName}';
        final attendTool = canMark ? DeptIcon(icon: LucideIcons.userCheck, tooltip: 'Who came', onPressed: () => attendanceSheet(context, meeting: widget.meeting)) : null;
        final acts = <(IconData, String, VoidCallback?, bool)>[
          (Icons.attach_file, 'Files', () => _files(s, d), false),
          (Icons.print_outlined, 'Print', d.draft == null ? null : () => _print(s, d), false),
          if (d.draft != null && may('discard')) (Icons.delete_outline, 'Throw this draft away', () => _discard(s), true),
        ];
        final more = [for (final (i, l, f, danger) in acts) DeptIcon(icon: i, tooltip: l, onPressed: f, danger: danger)];
        final tools = [?attendTool, ...more];
        final publish = may('publish') ? DeptButton('Publish', onPressed: locked ? null : () => _publish(s, d)) : const SizedBox.shrink();
        // (on a phone the button is as small as it can be: the name of the meeting needs the room)
        final people = _People(
          people: d.people,
          chosen: who,
          wide: wide,
          onChoose: (id) => setState(() {
            who = who == id ? null : id;
            error = null;
            if (who != null && who!.isNotEmpty && kind == 2) taskWho = null;
          }),
          onInvite: canInvite && !locked ? () => changeInvited(context, meeting: widget.meeting) : null,
          onMark: canMark ? (p) => markOne(context, meeting: widget.meeting, who: p) : null,
        );
        final list = d.entries.isEmpty
            ? _Empty(published: d.published != null)
            : ListView.separated(
                controller: scroll,
                padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 12),
                itemCount: d.entries.length + 1,
                separatorBuilder: (c, i) => const SizedBox(height: 8),
                itemBuilder: (c, n) {
                  if (n == 0) return Text(wide ? plural(d.entries.length, 'entry', 'entries') : '$sub · ${plural(d.entries.length, 'entry', 'entries')}', style: Ex.text(size: 13, color: kMuted));
                  final i = n - 1;
                  return EntryTile(key: ValueKey(d.entries[i].id), entry: d.entries[i], names: d.names, onTap: locked ? null : () => _open(s, d, d.entries[i]));
                },
              );
        final composer = locked
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: d.over
                    ? const Note('These minutes were published meanwhile. To add something, go back and change them as a new version.', tint: Tint.amber)
                    : const Note('This meeting was called off.', tint: Tint.red),
              )
            : _Composer(
                text: text,
                focus: focus,
                kind: kind,
                onKind: (k) => setState(() {
                  kind = k;
                  error = null;
                }),
                chosen: who == null ? null : (who!.isEmpty ? 'The whole meeting' : d.names(who!)),
                chosenId: who,
                onClear: () => setState(() => who = null),
                taskText: kind == 2 ? _taskLine(d) : null,
                onTask: () => _task(s, d),
                error: error,
                ready: _ready,
                onAdd: () => _add(s, d),
                wide: wide,
              );
        final body = wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 300,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Ex.white,
                        border: Border(right: BorderSide(color: kCardBorder)),
                      ),
                      child: people,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: list),
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Ex.white,
                            border: Border(top: BorderSide(color: kCardBorder)),
                          ),
                          child: composer,
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : LayoutBuilder(
                // with large text, or the keyboard up, the writing place takes at most half of what there is and scrolls inside that
                builder: (context, box) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Ex.white,
                        border: Border(bottom: BorderSide(color: kCardBorder)),
                      ),
                      child: people,
                    ),
                    Expanded(child: list),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: box.maxHeight * 0.5),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Ex.white,
                          border: Border(top: BorderSide(color: kCardBorder)),
                        ),
                        child: SafeArea(top: false, child: SingleChildScrollView(child: composer)),
                      ),
                    ),
                  ],
                ),
              );
        return PopScope(
          canPop: !_has,
          onPopInvokedWithResult: (did, _) async {
            if (did) return;
            final leave = await confirm(context, title: 'Leave with words not added?', body: 'What is in the writing place is not an entry yet. The entries above are kept.', yes: 'Leave', no: 'Stay', danger: true);
            if (leave && context.mounted) {
              text.clear();
              Navigator.of(context).pop();
            }
          },
          child: Scaffold(
            backgroundColor: kBg,
            appBar: wide
                ? null
                : AppBar(
                    leadingWidth: 68,
                    leading: const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())),
                    // the name of the meeting gets the room (two lines); what the page is (a draft of which version) is the empty page's first words
                    title: ExHint(message: sub, child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.heading(size: 16))),
                    actions: [?attendTool, MoreTipsRow(acts: acts), const SizedBox(width: 4), Center(child: publish), const SizedBox(width: 12)],
                  ),
            body: wide
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                        child: Row(
                          children: [
                            const BackSquare(),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.heading(size: 22)),
                                  Text('$sub · ${whenOf2(starts)}', style: Ex.text(size: 14, color: kMuted)),
                                ],
                              ),
                            ),
                            ...tools,
                            const SizedBox(width: 8),
                            publish,
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(child: body),
                    ],
                  )
                : body,
          ),
        );
      },
    );
  }

  String _taskLine(_Data d) {
    final doer = taskWho ?? (who != null && who!.isNotEmpty ? who : null);
    final name = doer == null ? 'Choose who does it' : d.names(doer);
    return [name, if (taskDue != null) 'by ${dayOf(taskDue!)}'].join(' · ');
  }
}

String whenOf2(int ms) => '${dayOf(ms)}, ${clockOf(ms)}';

/// The tools that do not fit on a phone's bar, behind one ⋯ button: a list with the words of each.
class MoreTipsRow extends StatelessWidget {
  const MoreTipsRow({super.key, required this.acts});
  final List<(IconData, String, VoidCallback?, bool)> acts;
  @override
  Widget build(BuildContext context) => DeptIcon(
    icon: LucideIcons.ellipsis,
    tooltip: 'More',
    onPressed: () async {
      final pick = await pickOne<int>(context, title: 'More', options: [for (final (i, a) in acts.indexed) if (a.$3 != null) (i, a.$2, null)]);
      if (pick != null) acts[pick].$3!();
    },
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.published});
  final bool published;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.notebookPen, size: 36, color: Ex.faint),
          const SizedBox(height: 12),
          Text('Nothing written yet', style: Ex.heading(size: 17)),
          const SizedBox(height: 6),
          Text(
            published
                ? 'Choose who spoke, write what was said, and add it. This is a new version: the one that is published stays as it is until you publish this.'
                : 'Choose who spoke, write what was said, and add it. Each entry is kept as you add it, even without a connection.',
            textAlign: TextAlign.center,
            style: Ex.text(size: 14, color: kMuted, height: 1.45),
          ),
        ],
      ),
    ),
  );
}

/// Those invited, to pick from with one tap: a strip along the top of a phone, a list at the side of a wide screen.
class _People extends StatelessWidget {
  const _People({required this.people, required this.chosen, required this.onChoose, required this.wide, this.onInvite, this.onMark});
  final List<Invitee> people;
  final String? chosen;
  final ValueChanged<String> onChoose;
  final bool wide;
  final VoidCallback? onInvite;
  final ValueChanged<Invitee>? onMark;

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Chip(key: const ValueKey('who-whole'), id: '', name: 'Whole meeting', chosen: chosen == '', onTap: () => onChoose('')),
            for (final p in people) _Chip(key: ValueKey('who-${p.id}'), id: p.id, name: p.name, present: p.attendance == 1, chosen: chosen == p.id, onTap: () => onChoose(p.id), onHold: onMark == null ? null : () => onMark!(p)),
            if (onInvite != null) _InviteChip(onTap: onInvite!),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
          child: Row(
            children: [
              Expanded(child: Text('Who spoke', style: Ex.heading(size: 16))),
              if (onInvite != null) DeptIcon(icon: Icons.person_add_alt, tooltip: 'Invite someone', onPressed: onInvite),
            ],
          ),
        ),
        _Row(key: const ValueKey('who-whole'), id: '', name: 'The whole meeting', chosen: chosen == '', onTap: () => onChoose('')),
        for (final p in people) _Row(key: ValueKey('who-${p.id}'), id: p.id, name: p.name, state: attendanceWords[p.attendance], present: p.attendance == 1, chosen: chosen == p.id, onTap: () => onChoose(p.id), onMark: onMark == null ? null : () => onMark!(p)),
      ],
    );
  }
}

/// A person's chip in the strip: wide enough for a name in large text too.
double _chipWidth(BuildContext context) => 76 * MediaQuery.textScalerOf(context).scale(10).clamp(10, 18) / 10;

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.id, required this.name, required this.chosen, required this.onTap, this.present = false, this.onHold});
  final String id;
  final String name;
  final bool chosen;
  final bool present;
  final VoidCallback onTap;
  final VoidCallback? onHold;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Semantics(
      button: true,
      selected: chosen,
      label: name,
      child: Material(
        color: chosen ? Ex.tealSoft : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rad.button),
          side: BorderSide(color: chosen ? Ex.tealInk : Colors.transparent, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onHold,
          child: SizedBox(
            width: _chipWidth(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      id.isEmpty
                          ? Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(22)),
                              child: const Icon(LucideIcons.users, size: 20, color: kBody),
                            )
                          : PersonPhoto(kind: PersonKind.user, id: id, name: name, size: 44),
                      if (present)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(color: Ex.tealInk, shape: BoxShape.circle, border: Border.all(color: Ex.white, width: 2)),
                            child: const Icon(Icons.check, size: 11, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: Ex.text(size: 12.5, weight: chosen ? FontWeight.w700 : FontWeight.w500, height: 1.2)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _InviteChip extends StatelessWidget {
  const _InviteChip({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ExHint(
    message: 'Invite someone',
    child: Semantics(
      button: true,
      label: 'Invite someone',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Rad.button),
        child: SizedBox(
          width: _chipWidth(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: Ex.line3)),
                  child: const Icon(Icons.person_add_alt, size: 20, color: kBody),
                ),
                const SizedBox(height: 6),
                Text('Invite', style: Ex.text(size: 12.5, color: kMuted)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.id, required this.name, required this.chosen, required this.onTap, this.state, this.present = false, this.onMark});
  final String id;
  final String name;
  final bool chosen;
  final bool present;
  final String? state;
  final VoidCallback onTap;
  final VoidCallback? onMark;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Material(
      color: chosen ? Ex.tealSoft : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Rad.button),
        side: BorderSide(color: chosen ? Ex.tealInk : Colors.transparent, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
            child: Row(
              children: [
                id.isEmpty
                    ? Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(20)),
                        child: const Icon(LucideIcons.users, size: 18, color: kBody),
                      )
                    : PersonPhoto(kind: PersonKind.user, id: id, name: name, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14.5, weight: chosen ? FontWeight.w700 : FontWeight.w500)),
                      if (state != null && state != 'Invited') Text(state!, style: Ex.text(size: 12.5, color: present ? Ex.tealInk : kMuted, weight: present ? FontWeight.w600 : FontWeight.w400)),
                    ],
                  ),
                ),
                if (onMark != null) DeptIcon(icon: Icons.more_horiz, tooltip: 'Attendance of $name', onPressed: onMark),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The writing place: who spoke (shown, so it is never a surprise), what kind it is, the words, and Add.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.text,
    required this.focus,
    required this.kind,
    required this.onKind,
    required this.chosen,
    required this.chosenId,
    required this.onClear,
    required this.taskText,
    required this.onTask,
    required this.error,
    required this.ready,
    required this.onAdd,
    required this.wide,
  });
  final TextEditingController text;
  final FocusNode focus;
  final int kind;
  final ValueChanged<int> onKind;
  final String? chosen;
  final String? chosenId;
  final VoidCallback onClear;
  final String? taskText;
  final VoidCallback onTask;
  final String? error;
  final bool ready;
  final VoidCallback onAdd;
  final bool wide;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(wide ? 24 : 12, 10, wide ? 24 : 12, 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(error!, style: Ex.text(size: 13.5, color: Ex.redInk, weight: FontWeight.w600)),
          ),
        Row(
          children: [
            Expanded(
              child: chosen == null
                  ? Text('Choose who spoke', style: Ex.text(size: 13.5, color: kMuted))
                  : Row(
                      children: [
                        if (chosenId != null && chosenId!.isNotEmpty) ...[PersonPhoto(kind: PersonKind.user, id: chosenId!, name: chosen!, size: 24), const SizedBox(width: 8)],
                        Flexible(child: Text(chosen!, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.text(size: 14, weight: FontWeight.w700))),
                        DeptIcon(icon: Icons.close, tooltip: 'Choose someone else', size: 16, onPressed: onClear),
                      ],
                    ),
            ),
          ],
        ),
        Segments<int>(
          items: [for (final k in Kind.values) (k.index, k.label)],
          value: kind,
          onChanged: onKind,
        ),
        if (taskText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: InkWell(
              onTap: onTask,
              borderRadius: BorderRadius.circular(Rad.button),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    const Icon(LucideIcons.listTodo, size: 18, color: kBody),
                    const SizedBox(width: 8),
                    Expanded(child: Text(taskText!, style: Ex.text(size: 14, weight: FontWeight.w600))),
                    Text('Change', style: Ex.text(size: 13.5, color: Ex.tealInk, weight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ExTextField(
                controller: text,
                focusNode: focus,
                minLines: 2,
                maxLines: 6,
                maxLength: kind == 2 ? 300 : maxEntryText,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(counterText: '', hintText: kind == 1 ? 'What was decided' : (kind == 2 ? 'What is to be done' : 'What was said')),
              ),
            ),
            const SizedBox(width: 8),
            ExHint(
              message: 'Add',
              child: Semantics(
                button: true,
                label: 'Add',
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Material(
                    color: ready ? Ex.ink : Ex.paper3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.icon)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(onTap: onAdd, child: Icon(Icons.send, size: 22, color: ready ? Colors.white : Ex.faint)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

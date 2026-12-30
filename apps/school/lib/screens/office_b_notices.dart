// Notices: who a notice reaches (targets plus audience), writing one (title, plain-text body,
// guardians and/or staff, whole school, grades or classes, pin, remove after), and who has read it.

import 'dart:typed_data';

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../api.dart';
import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import '../ui/switch_row.dart';
import 'office_b_common.dart';

/// Audience bits (notices.audience).
abstract final class Aud {
  static const staff = 1;
  static const guardians = 2;
  static const students = 4;
}

typedef Target = ({int scope, String object});

List<Target> targetsOf(Db db, Object? notice) => [
  for (final r in db.select('SELECT resource, object FROM targets WHERE notice = ?', [notice])) (scope: (r['resource'] as int?) ?? 0, object: hexOf(r['object'])),
];

String targetName(Db db, Target t) => switch (t.scope) {
  Scope.grade => (db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(t.object)]) as String?) ?? 'A grade',
  Scope.stream => streamLabel(db, t.object),
  Scope.student => (db.value('SELECT name FROM students WHERE id = ?', [bytesOf(t.object)]) as String?) ?? 'A student',
  _ => 'Whole school',
};

/// "Whole school · guardians", "Grade 8, 7 Blue · guardians and staff".
String audienceLine(Db db, List<Target> targets, int audience) {
  final where = targets.isEmpty || targets.any((t) => t.scope == Scope.school) ? 'Whole school' : targets.map((t) => targetName(db, t)).join(', ');
  final who = [if (audience & Aud.guardians != 0) 'guardians', if (audience & Aud.staff != 0) 'staff', if (audience & Aud.students != 0) 'students'];
  return who.isEmpty ? where : '$where · ${who.join(' and ')}';
}

/// The people a notice reaches: guardians of the targeted students, and staff (school-wide: all
/// staff; a grade or class: those who teach there).
({Set<String> guardians, Set<String> staff}) recipients(Db db, List<Target> targets, int audience) {
  final g = <String>{}, st = <String>{};
  final all = targets.isEmpty ? [(scope: Scope.school, object: '')] : targets;
  for (final t in all) {
    final o = t.object.isEmpty ? null : bytesOf(t.object);
    if (audience & Aud.guardians != 0) {
      final sql = switch (t.scope) {
        Scope.grade =>
          'SELECT DISTINCT g.user FROM guardians g JOIN placements p ON p.student = g.student AND p."left" IS NULL JOIN streams s ON s.id = p.stream WHERE s.grade = ?',
        Scope.stream => 'SELECT DISTINCT g.user FROM guardians g JOIN placements p ON p.student = g.student AND p."left" IS NULL WHERE p.stream = ?',
        Scope.student => 'SELECT DISTINCT g.user FROM guardians g WHERE g.student = ?',
        _ => 'SELECT DISTINCT g.user FROM guardians g JOIN students st ON st.id = g.student WHERE st.status = 0',
      };
      g.addAll(hexes(db, sql, t.scope == Scope.school ? const [] : [o]));
    }
    if (audience & Aud.staff != 0) {
      final sql = switch (t.scope) {
        Scope.grade => 'SELECT DISTINCT a.teacher FROM allocations a JOIN streams s ON s.id = a.stream WHERE s.grade = ?',
        Scope.stream => 'SELECT DISTINCT teacher FROM allocations WHERE stream = ?',
        Scope.student => 'SELECT DISTINCT a.teacher FROM allocations a JOIN placements p ON p.stream = a.stream AND p."left" IS NULL WHERE p.student = ?',
        _ => 'SELECT user FROM staff WHERE status = 0',
      };
      st.addAll(hexes(db, sql, t.scope == Scope.school ? const [] : [o]));
    }
  }
  return (guardians: g, staff: st);
}

String recipientsLine(({Set<String> guardians, Set<String> staff}) r) {
  final parts = [if (r.guardians.isNotEmpty) plural(r.guardians.length, 'guardian'), if (r.staff.isNotEmpty) '${r.staff.length} staff'];
  return parts.isEmpty ? 'nobody yet' : parts.join(' and ');
}

// ---------- write a notice ----------

class WriteNoticePage extends StatefulWidget {
  const WriteNoticePage({super.key, this.draft});

  /// An existing draft to edit (hex), or null for a new notice.
  final String? draft;
  @override
  State<WriteNoticePage> createState() => _WriteNoticePageState();
}

class _WriteNoticePageState extends State<WriteNoticePage> {
  final title = TextEditingController();
  final body = TextEditingController();
  int audience = Aud.guardians;
  List<Target> targets = [];
  bool pinned = false;
  int? expires;
  bool dirty = false;
  bool loaded = false;

  /// Files chosen here, uploaded once the draft is with the school; and the ones it already has.
  final files = <({String id, String name, Uint8List bytes, String mime})>[];
  List<String> kept = [];
  bool busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loaded) return;
    loaded = true;
    final s = School.of(context);
    targets = [(scope: Scope.school, object: s.id)];
    if (widget.draft != null) {
      final n = s.db.first('SELECT * FROM notices WHERE id = ?', [bytesOf(widget.draft!)]);
      if (n != null) {
        title.text = (n['title'] as String?) ?? '';
        body.text = (n['body'] as String?) ?? '';
        audience = (n['audience'] as int?) ?? Aud.guardians;
        pinned = n['pinned'] == 1;
        expires = n['expires'] as int?;
        final t = targetsOf(s.db, n['id']);
        if (t.isNotEmpty) targets = t;
        kept = noticeFiles(n['files']);
      }
    }
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  void _touch() => setState(() => dirty = true);
  bool get ok => title.text.trim().isNotEmpty && body.text.trim().isNotEmpty && audience != 0 && targets.isNotEmpty;

  /// Writes the draft (new or edited); returns its id.
  Uint8List _saveDraft(SchoolCtx s) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final isNew = widget.draft == null;
    final id = isNew ? newId() : bytesOf(widget.draft!);
    final school = targets.any((t) => t.scope == Scope.school);
    final ts = school ? [(scope: Scope.school, object: s.id)] : targets;
    void local(Local l) {
      if (!isNew) {
        for (final t in targetsOf(s.db, id)) {
          l.remove('targets', {'notice': id, 'resource': t.scope, 'object': bytesOf(t.object)});
        }
      }
      (isNew ? l.put : (String t, Map<String, Object?> r) => upd(l, s.db, t, r))('notices', {
        'id': id,
        'title': title.text.trim(),
        'body': body.text.trim(),
        'audience': audience,
        'pinned': 0,
        'expires': expires,
        'staff': s.meBytes,
        if (isNew) 'created': now,
        'updated': now,
      });
      for (final t in ts) {
        l.put('targets', {'notice': id, 'resource': t.scope, 'object': bytesOf(t.object)});
      }
    }

    if (isNew) {
      s.sync.act(
        'notices',
        'draft',
        NoticesDraft(
          id: id,
          title: title.text.trim(),
          body: body.text.trim(),
          audience: Int64(audience),
          expires: expires == null ? null : Int64(expires!),
          targets: [for (final t in ts) NoticesDraft_TargetsItem(scope: Int64(t.scope), object: t.scope == Scope.school ? null : bytesOf(t.object))],
        ),
        what: 'Saved the notice "${title.text.trim()}"',
        local: local,
      );
    } else {
      s.sync.act(
        'notices',
        'edit',
        NoticesEdit(
          id: id,
          title: title.text.trim(),
          body: body.text.trim(),
          audience: Int64(audience),
          expires: expires == null ? null : Int64(expires!),
          retarget: true,
          targets: [for (final t in ts) NoticesEdit_TargetsItem(scope: Int64(t.scope), object: t.scope == Scope.school ? null : bytesOf(t.object))],
        ),
        what: 'Edited the notice "${title.text.trim()}"',
        local: local,
      );
    }
    return id;
  }

  Future<void> _draft() async {
    final s = School.of(context);
    if (files.isNotEmpty && !s.sync.online) return toast('Attaching files needs a connection. Remove the files or try again when online.', bad: true);
    final id = _saveDraft(s);
    if (files.isNotEmpty && !await _upload(s, id)) return;
    if (!mounted) return;
    setState(() => dirty = false);
    done('Saved as a draft. Nobody is told until you publish.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  Future<void> _publish() async {
    final s = School.of(context);
    final r = recipients(s.db, targets, audience);
    final count = r.guardians.length + r.staff.length;
    final ok = await confirm(
      context,
      title: 'Publish to ${recipientsLine(r)}?',
      body: 'They are told straight away. You can withdraw a notice later, but not unsend the alert.',
      yes: 'Publish',
    );
    if (!ok || !mounted) return;
    if (files.isNotEmpty && !s.sync.online) return toast('Attaching files needs a connection. Remove the files or try again when online.', bad: true);
    final id = _saveDraft(s);
    if (files.isNotEmpty && !await _upload(s, id)) return;
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'notices',
      'publish',
      NoticesPublish(id: id),
      what: 'Published the notice "${title.text.trim()}"',
      local: (l) => upd(l, s.db, 'notices', {'id': id, 'published': now, 'updated': now}),
    );
    if (pinned) {
      s.sync.act(
        'notices',
        'pin',
        NoticesPin(id: id, pinned: true),
        what: 'Pinned the notice "${title.text.trim()}"',
        local: (l) => upd(l, s.db, 'notices', {'id': id, 'pinned': 1}),
      );
    }
    setState(() => dirty = false);
    done('Notice published to ${plural(count, 'person', 'people')}.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  /// Waits for the school to have the draft, then sends the chosen files. False when it failed
  /// (the draft is kept; the files stay chosen so the user can try again).
  Future<bool> _upload(SchoolCtx s, Uint8List id) async {
    setState(() => busy = true);
    try {
      final end = DateTime.now().add(const Duration(seconds: 20));
      while (s.sync.waiting > 0 && DateTime.now().isBefore(end)) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      if (s.sync.waiting > 0 || s.db.count('SELECT count(*) FROM notices WHERE id = ?', [id]) == 0) {
        toast('The school has not taken the draft yet, so the files were not sent. Open the draft and try again.', bad: true);
        return false;
      }
      for (final f in [...files]) {
        await api.putNoticeFile(s.id, hexOf(id), f.id, f.bytes, f.mime);
        files.remove(f);
      }
      return true;
    } catch (e) {
      toast('A file could not be sent: ${errorText(e)}', bad: true);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _attach() async {
    final r = await FilePicker.platform.pickFiles(
      dialogTitle: 'Attach to the notice',
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic'],
      withData: true,
    );
    if (r == null || !mounted) return;
    var skipped = 0;
    setState(() {
      for (final f in r.files) {
        final b = f.bytes;
        final mime = fileMime(f.name);
        if (b == null || mime == null || b.length > 15 * 1024 * 1024) {
          skipped++;
          continue;
        }
        files.add((id: hexOf(newId()), name: f.name, bytes: b, mime: mime));
      }
      dirty = true;
    });
    if (skipped > 0) toast('${plural(skipped, 'file')} not attached: only PDF or photos up to 15 MB.', bad: true);
  }

  Future<void> _delete() async {
    final s = School.of(context);
    final ok = await confirm(context, title: 'Delete this draft?', body: 'It was never published, so nobody has seen it.', yes: 'Delete', danger: true);
    if (!ok || !mounted) return;
    deleteDraftNow(s, bytesOf(widget.draft!), title.text.trim());
    setState(() => dirty = false);
    done('Draft deleted.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  Future<void> _pickTargets() async {
    final s = School.of(context);
    final grades = s.db.select('SELECT id, name FROM grades ORDER BY position');
    final streams = s.db.select('SELECT s.id FROM streams s JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name');
    final picked = await sheet<List<Target>>(
      context,
      title: 'Send to',
      builder: (c) => _TargetPicker(
        initial: targets,
        school: s.id,
        options: [
          (scope: Scope.school, object: s.id, name: 'Whole school'),
          for (final g in grades) (scope: Scope.grade, object: hexOf(g['id']), name: (g['name'] as String?) ?? ''),
          for (final st in streams) (scope: Scope.stream, object: hexOf(st['id']), name: streamLabel(s.db, st['id'])),
        ],
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      setState(() {
        targets = picked;
        dirty = true;
      });
    }
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: expires == null ? now.add(const Duration(days: 14)) : DateTime.fromMillisecondsSinceEpoch(expires!),
    );
    if (d != null) {
      setState(() {
        expires = DateTime(d.year, d.month, d.day, 23, 59).millisecondsSinceEpoch;
        dirty = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    final r = recipients(s.db, targets, audience);
    final where = targets.any((t) => t.scope == Scope.school) ? 'Whole school' : targets.map((t) => targetName(s.db, t)).join(', ');
    return LeaveGuard(
      dirty: dirty,
      what: 'The notice you are writing will be lost. Save it as a draft to keep it.',
      child: DrillPage(
        title: widget.draft == null ? 'Write a notice' : 'Edit draft',
        subtitle: 'Plain text. People are told as soon as you publish.',
        action: busy ? 'Sending…' : 'Publish',
        onAction: ok && !busy ? _publish : null,
        actions: [
          if (widget.draft != null) IconButton(tooltip: 'Delete draft', onPressed: _delete, icon: Icon(actionIcon('delete'))),
          TextButton(onPressed: ok && !busy && (dirty || widget.draft == null) ? _draft : null, child: const Text('Draft')),
        ],
        rail: [
          Padding(
            padding: EdgeInsets.only(top: wide ? 0 : 6),
            child: Note(
              '${recipientsLine(r)[0].toUpperCase()}${recipientsLine(r).substring(1)} will get this. Those without the app see it the next time they open Eduxal.',
              tint: Tint.muted,
            ),
          ),
        ],
        children: [
          const SizedBox(height: 14),
          Field(
            label: 'Title',
            child: TextField(
              controller: title,
              decoration: box(hint: 'For example: Closing day moved'),
              onChanged: (_) => _touch(),
            ),
          ),
          Field(
            label: 'Message',
            hint: 'Plain text, no formatting.',
            child: TextField(
              controller: body,
              minLines: 5,
              maxLines: 12,
              decoration: box(hint: 'What do people need to know?'),
              onChanged: (_) => _touch(),
            ),
          ),
          Field(
            label: 'Who gets it',
            child: Wrap(
              spacing: 8,
              children: [
                Toggle(
                  'Guardians',
                  on: audience & Aud.guardians != 0,
                  onTap: () => setState(() {
                    audience ^= Aud.guardians;
                    dirty = true;
                  }),
                ),
                Toggle(
                  'Staff',
                  on: audience & Aud.staff != 0,
                  onTap: () => setState(() {
                    audience ^= Aud.staff;
                    dirty = true;
                  }),
                ),
              ],
            ),
          ),
          Field(
            label: 'Send to',
            hint: 'Whole school, grades or classes',
            child: PickField(value: where, onTap: _pickTargets),
          ),
          Field(
            label: 'Remove after',
            hint: expires == null ? 'Stays until you withdraw it' : null,
            child: Row(
              children: [
                Expanded(
                  child: PickField(value: expires == null ? null : longDate(expires), placeholder: 'Never', icon: Icons.event, onTap: _pickExpiry),
                ),
                if (expires != null) IconButton(tooltip: 'No end date', onPressed: () => setState(() => expires = null), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          Field(
            label: 'Files',
            hint: 'PDF or photos, up to 15 MB each. Sent when you save or publish.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, _) in kept.indexed) Item(icon: Icons.attach_file, tint: Tint.muted, title: 'Attachment ${i + 1}', meta: 'Already with the school'),
                for (final f in files)
                  Item(
                    icon: Icons.attach_file,
                    tint: Tint.teal,
                    title: f.name,
                    meta: '${(f.bytes.length / 1024).ceil()} KB',
                    action: 'Remove',
                    onAction: () => setState(() => files.remove(f)),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(onPressed: busy ? null : _attach, icon: const Icon(Icons.attach_file, size: 18), label: const Text('Attach')),
                ),
              ],
            ),
          ),
          Material(
            color: Ex.white,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: kCardBorder),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SwitchListTile(
              value: pinned,
              onChanged: (v) => setState(() {
                pinned = v;
                dirty = true;
              }),
              title: Text('Pin to the top', style: Ex.text(size: 15, weight: FontWeight.w600)),
              subtitle: Text('Stays first on everyone\'s Today until they read it', style: Ex.text(size: 13, color: kMuted)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetPicker extends StatefulWidget {
  const _TargetPicker({required this.initial, required this.options, required this.school});
  final List<Target> initial;
  final List<({int scope, String object, String name})> options;
  final String school;
  @override
  State<_TargetPicker> createState() => _TargetPickerState();
}

class _TargetPickerState extends State<_TargetPicker> {
  late final Set<String> on = {for (final t in widget.initial) '${t.scope}:${t.object}'};

  void _toggle(({int scope, String object, String name}) o) {
    final k = '${o.scope}:${o.object}';
    setState(() {
      if (o.scope == Scope.school) {
        on
          ..clear()
          ..add(k);
      } else {
        on.removeWhere((x) => x.startsWith('${Scope.school}:'));
        on.contains(k) ? on.remove(k) : on.add(k);
        if (on.isEmpty) on.add('${Scope.school}:${widget.school}');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final picked = [
      for (final o in widget.options)
        if (on.contains('${o.scope}:${o.object}')) (scope: o.scope, object: o.object),
    ];
    Widget opt(({int scope, String object, String name}) o) => Choice(check: true, title: o.name, selected: on.contains('${o.scope}:${o.object}'), onTap: () => _toggle(o));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final o in widget.options.where((o) => o.scope == Scope.school)) opt(o),
        const SubTitle('Grades'),
        for (final o in widget.options.where((o) => o.scope == Scope.grade)) opt(o),
        const SubTitle('Classes'),
        for (final o in widget.options.where((o) => o.scope == Scope.stream)) opt(o),
        SheetButtons(primary: 'Done', onPrimary: () => Navigator.of(context).pop(picked)),
      ],
    );
  }
}

// ---------- who has read it ----------

class ReadsPage extends StatelessWidget {
  const ReadsPage({super.key, required this.notice});
  final String notice;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'notices', 'targets', 'reads', 'guardians', 'staff', 'users'},
      query: (db, s) {
        final n = db.first('SELECT * FROM notices WHERE id = ?', [bytesOf(notice)]);
        if (n == null) return null;
        final ts = targetsOf(db, n['id']);
        final r = recipients(db, ts, (n['audience'] as int?) ?? 0);
        final reads = {
          for (final x in db.select('SELECT user, read FROM reads WHERE notice = ?', [n['id']])) hexOf(x['user']): (x['read'] as int?) ?? 0,
        };
        final everyone = {...r.guardians, ...r.staff};
        final readers = [for (final u in everyone.where(reads.containsKey)) (id: u, name: userName(db, bytesOf(u)), at: reads[u]!)]..sort((a, b) => b.at.compareTo(a.at));
        final notRead = <List<String>>[];
        for (final u in r.guardians.where((u) => !reads.containsKey(u))) {
          final kid = db.first('SELECT st.id, st.name FROM guardians g JOIN students st ON st.id = g.student WHERE g.user = ? LIMIT 1', [bytesOf(u)]);
          notRead.add([userName(db, bytesOf(u)), (kid?['name'] as String?) ?? '', studentClass(db, kid?['id'])]);
        }
        for (final u in r.staff.where((u) => !reads.containsKey(u) && !r.guardians.contains(u))) {
          notRead.add([
            userName(db, bytesOf(u)),
            'Staff',
            (db.value('SELECT title FROM staff WHERE user = ?', [bytesOf(u)]) as String?) ?? '',
          ]);
        }
        var noGuardian = 0;
        if ((n['audience'] as int? ?? 0) & Aud.guardians != 0) {
          final school = ts.isEmpty || ts.any((t) => t.scope == Scope.school);
          for (final st in db.select('''SELECT st.id, st.name FROM students st WHERE st.status = 0 AND NOT EXISTS (SELECT 1 FROM guardians g WHERE g.student = st.id)
               ${school ? '' : 'AND EXISTS (SELECT 1 FROM placements p JOIN streams s ON s.id = p.stream WHERE p.student = st.id AND p."left" IS NULL AND (p.stream IN (${ts.map((_) => '?').join(',')}) OR s.grade IN (${ts.map((_) => '?').join(',')})))'}
               ORDER BY st.name''', school ? const [] : [...ts.map((t) => bytesOf(t.object)), ...ts.map((t) => bytesOf(t.object))])) {
            if (noGuardian++ < 8) notRead.add(['No guardian in the app', (st['name'] as String?) ?? '', studentClass(db, st['id'])]);
          }
        }
        return {...n, 'line': audienceLine(db, ts, (n['audience'] as int?) ?? 0), 'total': everyone.length, 'readers': readers, 'notRead': notRead, 'noGuardian': noGuardian};
      },
      builder: (context, n) {
        if (n == null) return const DrillPage(title: 'Who has read it', children: [Note('This notice is no longer on this device.')]);
        final readers = n['readers'] as List<({String id, String name, int at})>;
        final notRead = n['notRead'] as List<List<String>>;
        final total = n['total'] as int;
        final pinned = n['pinned'] == 1;
        final ended = n['expires'] != null && (n['expires'] as int) < DateTime.now().millisecondsSinceEpoch;
        final waiting = total - readers.length;
        final canRemind = waiting > 0 && !ended && n['published'] != null && s.access.anywhere('notices', 'remind');
        return DetailPage(
          kind: 'Notice',
          hero: DetailHero(
            leading: const HeroIcon(Icons.campaign_outlined),
            title: '${n['title']}',
            subtitle: 'To ${n['line']}',
            chips: [
              if (pinned) const ToneChip('Pinned', tone: Tone.ok),
              if (ended) const ToneChip('Ended', tone: Tone.off),
            ],
            closeRoom: false,
          ),
          attention: [
            if (waiting > 0 && !ended) (text: '${plural(waiting, 'person', 'people')} have not opened it', tone: Tone.wait),
            if ((n['noGuardian'] as int) > 0) (text: '${plural(n['noGuardian'] as int, 'student')} in it have no guardian in the app yet', tone: Tone.wait),
          ],
          actions: [
            if (canRemind) Tip(icon: Icons.notifications_active_outlined, label: 'Remind', primary: true, onPressed: () => _remind(context, n, waiting)),
            if (!ended && s.access.anywhere('notices', 'withdraw'))
              Tip(
                icon: actionIcon('withdraw', resource: 'notices'),
                label: 'Withdraw',
                danger: true,
                onPressed: () => _withdraw(context, n),
              ),
          ],
          facts: [
            KeyFact('Read', total == 0 ? '0' : '${readers.length} · ${(readers.length * 100 / total).round()}%', tone: Tone.ok),
            KeyFact('Not read yet', '$waiting', tone: waiting > 0 ? Tone.wait : null),
          ],
          details: [
            ('Published', when(n['published'] as int?)),
            if (n['expires'] != null) (ended ? 'Ended' : 'Removed after', longDate(n['expires'] as int)),
            if (n['reminded'] != null) ('Last reminder', ago(n['reminded'] as int?)),
            ('Sent to', '$total'),
          ],
          children: [
            if (!ended && s.access.anywhere('notices', 'pin'))
              Group(
                title: 'Pinned',
                top: 0,
                children: [
                  SwitchRow(icon: pinned ? Icons.push_pin : Icons.push_pin_outlined, title: 'Pinned to the top', meta: pinned ? 'It stays first until people read it.' : 'Off. It is listed by date.', value: pinned, onChanged: (v) => pin(context, n, v)),
                ],
              ),
            Group(
              title: 'The notice',
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('${n['body']}', style: Ex.text(size: 14, color: kBody, height: 1.5)),
                ),
              ],
            ),
            const SizedBox(height: 22),
            TableGroup(
              title: 'Not read yet',
              cols: const [Col('Guardian', 3), Col('Student', 3), Col('Class', 2)],
              empty: 'Everyone has read it.',
              rows: [
                for (final r in notRead)
                  Row4(
                    r,
                    title: r[0],
                    meta: [r[1], r[2]].where((x) => x.isNotEmpty).join(' · '),
                    icon: Icons.mark_email_unread_outlined,
                    tint: r[0] == 'No guardian in the app' ? Tint.muted : Tint.amber,
                  ),
              ],
            ),
            Group(
              title: 'Read',
              count: readers.isEmpty ? null : readers.length,
              children: [for (final r in readers) Item(icon: Icons.done_all, leading: userFace(r.id, r.name), tint: Tint.teal, title: r.name, meta: when(r.at))],
            ),
          ],
        );
      },
    );
  }

  Future<void> _remind(BuildContext context, Map<String, Object?> n, int waiting) async {
    final s = School.of(context);
    final last = n['reminded'] as int?;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (last != null && now - last < 6 * 3600000) {
      final at = DateTime.fromMillisecondsSinceEpoch(last + 6 * 3600000);
      await inform(
        context,
        title: 'Reminded ${ago(last)}',
        body: 'You can remind again from ${TimeOfDay.fromDateTime(at).format(context)}, so people are not sent the same notice too often.',
      );
      return;
    }
    final ok = await confirm(
      context,
      title: 'Remind ${plural(waiting, 'person', 'people')}?',
      body: 'Those who have not read "${n['title']}" get a notification about it again. You can remind once every 6 hours.',
      yes: 'Remind',
    );
    if (!ok || !context.mounted) return;
    remindNow(s, n, waiting);
    done('Reminder sent to ${plural(waiting, 'person', 'people')}.', offline: !s.sync.online);
  }

  Future<void> _withdraw(BuildContext context, Map<String, Object?> n) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Withdraw "${n['title']}"?',
      body: 'It disappears from everyone\'s app. The alert they already got cannot be unsent.',
      yes: 'Withdraw',
      danger: true,
    );
    if (!ok) return;
    withdrawNow(s, n);
    done('Notice withdrawn.', offline: !s.sync.online);
  }
}

/// notices.pin with its local change.
void pinNow(SchoolCtx s, Map<String, Object?> n, bool on) => s.sync.act(
    'notices',
    'pin',
    NoticesPin(id: n['id'] as List<int>, pinned: on),
    what: '${on ? 'Pinned' : 'Unpinned'} the notice "${n['title']}"',
    local: (l) => upd(l, s.db, 'notices', {'id': n['id'], 'pinned': on ? 1 : 0}),
  );

void pin(BuildContext context, Map<String, Object?> n, bool on) {
  final s = School.of(context);
  pinNow(s, n, on);
  tellIfRefused(s.sync, 'The school did not allow that. The notice is ${on ? 'unpinned' : 'pinned'} again.');
  done(on ? 'Pinned. It stays first until people read it.' : 'Unpinned.', offline: !s.sync.online);
}

/// The file ids of a notice (notices.files is a JSON list).
List<String> noticeFiles(Object? json) {
  if (json is! String || json.isEmpty) return const [];
  try {
    return [for (final x in jsonDecode(json) as List) '$x'.split('/').last];
  } catch (_) {
    return const [];
  }
}

/// The upload type the school accepts for a file name, or null.
String? fileMime(String name) => switch (name.split('.').last.toLowerCase()) {
  'pdf' => 'application/pdf',
  'jpg' || 'jpeg' => 'image/jpeg',
  'png' => 'image/png',
  'webp' => 'image/webp',
  'heic' => 'image/heic',
  _ => null,
};

/// A file extension from the first bytes (what the school sent back).
String fileExtension(Uint8List b) {
  bool at(int i, List<int> m) => b.length >= i + m.length && [for (var k = 0; k < m.length; k++) b[i + k] == m[k]].every((x) => x);
  if (at(0, [0x25, 0x50, 0x44, 0x46])) return 'pdf';
  if (at(0, [0x89, 0x50, 0x4E, 0x47])) return 'png';
  if (at(0, [0xFF, 0xD8, 0xFF])) return 'jpg';
  if (at(0, [0x52, 0x49, 0x46, 0x46]) && at(8, [0x57, 0x45, 0x42, 0x50])) return 'webp';
  if (at(4, [0x66, 0x74, 0x79, 0x70])) return 'heic';
  return 'bin';
}

/// Fetches one of a notice's files and lets the user save it on the device.
Future<void> saveNoticeFile(SchoolCtx s, Object? notice, String file, String title, int n) async {
  if (!s.sync.online) return toast('Opening a file needs a connection.', bad: true);
  try {
    final b = await api.noticeFile(s.id, hexOf(notice), file);
    final safe = title.replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '').trim();
    final name = '${safe.isEmpty ? 'Notice' : safe} $n.${fileExtension(b)}';
    final path = await FilePicker.platform.saveFile(dialogTitle: 'Save $name', fileName: name, bytes: b);
    if (path != null) done('Saved $name.');
  } catch (e) {
    toast('The file could not be fetched: ${errorText(e)}', bad: true);
  }
}

/// notices.delete of a draft, with its targets, on this device at once (the caller asked first).
void deleteDraftNow(SchoolCtx s, List<int> id, String title) => s.sync.act(
  'notices',
  'delete',
  NoticesDelete(id: id),
  what: 'Deleted the draft "$title"',
  local: (l) {
    for (final t in targetsOf(s.db, id)) {
      l.remove('targets', {'notice': id, 'resource': t.scope, 'object': bytesOf(t.object)});
    }
    l.remove('notices', {'id': id});
  },
);

/// notices.remind with its local change (the caller asked first and checked the 6 hours).
void remindNow(SchoolCtx s, Map<String, Object?> n, int waiting) => s.sync.act(
  'notices',
  'remind',
  NoticesRemind(notice: n['id'] as List<int>),
  what: 'Reminded ${plural(waiting, 'person', 'people')} about "${n['title']}"',
  local: (l) => upd(l, s.db, 'notices', {'id': n['id'], 'reminded': DateTime.now().millisecondsSinceEpoch}),
);

/// notices.withdraw with its local change (the caller asked first).
void withdrawNow(SchoolCtx s, Map<String, Object?> n) {
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'notices',
    'withdraw',
    NoticesWithdraw(id: n['id'] as List<int>),
    what: 'Withdrew the notice "${n['title']}"',
    local: (l) => upd(l, s.db, 'notices', {'id': n['id'], 'expires': now, 'pinned': 0, 'updated': now}),
  );
}

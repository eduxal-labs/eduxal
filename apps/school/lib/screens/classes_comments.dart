// Report comments for a stream (missing first, each with the facts needed to write one) and
// entering scores by hand. A class teacher writes the report comment (reports.comment); a subject
// teacher writes their subject's line (lines.comment); someone who is both switches between them.
// Scores by hand are results.score, one action per changed student. Leaving either form with
// unsaved changes asks first.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../testing/answer_tools.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'classes_data.dart';
import 'work_edit.dart' show WorkMenu;

class _Entry {
  _Entry(this.report, this.student, this.name, this.facts, this.hint, this.text) : ctrl = TextEditingController(text: text);
  final String report;
  final String student;
  final String name;
  final String facts;
  final String hint;
  final String text;
  final TextEditingController ctrl;
  bool get changed => ctrl.text.trim() != text.trim();
}

Future<bool> _askLeave(BuildContext context, String what) =>
    confirm(context, title: 'Leave without saving?', body: 'The $what you changed will be lost.', yes: 'Leave', no: 'Keep', danger: true);

class CommentsPage extends StatefulWidget {
  const CommentsPage({super.key, required this.stream});
  final String stream;
  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  bool _loaded = false;
  String _name = '';
  ReportSet? _set;
  bool _classTeacher = false;

  /// true: the class teacher comment on each report; false: the user's subject line.
  bool _class = true;
  List<_Entry> _entries = [];
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = School.of(context);
    _name = streamName(s.db, widget.stream);
    _set = reportSet(s.db, s.access, widget.stream);
    _classTeacher = isClassTeacher(s.access, widget.stream);
    _class = _classTeacher || _set?.subject == null;
    _load();
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e.ctrl.dispose();
    }
    super.dispose();
  }

  void _load() {
    for (final e in _entries) {
      e.ctrl.dispose();
    }
    final s = School.of(context);
    final db = s.db;
    final st = bytesOf(widget.stream);
    final latest = db.first('SELECT term, exam FROM reports WHERE stream = ? ORDER BY updated DESC LIMIT 1', [st]);
    final sub = _set?.subject;
    final out = <_Entry>[];
    if (latest != null) {
      for (final r in db.select(
        '''SELECT r.id, r.student, r.mean, r.rank, r.cohort, r.comment, st.name FROM reports r JOIN students st ON st.id = r.student
           WHERE r.stream = ? AND r.term = ? AND r.exam IS ? ORDER BY st.name''',
        [st, latest['term'], latest['exam']],
      )) {
        final student = hexOf(r['student']);
        final mean = r['mean'] == null ? null : (r['mean'] as int) / 100;
        final rank = r['rank'] == null ? null : '${ordinal(r['rank'] as int)} of ${r['cohort']}';
        final att = attendanceRate(db, widget.stream, student);
        if (_class) {
          final lines = db.select('SELECT l.score, sb.name FROM lines l JOIN subjects sb ON sb.id = l.subject WHERE l.report = ? AND l.score IS NOT NULL ORDER BY l.score', [
            r['id'],
          ]);
          final facts = [if (mean != null) 'mean ${mean.round()}%', if (bandFor(db, mean) != null) bandFor(db, mean)!, ?rank].join(' · ');
          final hint = ['Attendance ${pct(att)}', if (lines.length > 1) 'weakest: ${lines.first['name']}', if (lines.length > 1) 'strongest: ${lines.last['name']}'].join(' · ');
          out.add(_Entry(hexOf(r['id']), student, (r['name'] as String?) ?? '', facts, hint, (r['comment'] as String?) ?? ''));
        } else if (sub != null) {
          final l = db.first('SELECT score, comment FROM lines WHERE report = ? AND subject = ?', [r['id'], bytesOf(sub.id)]);
          final score = l?['score'] == null ? null : (l!['score'] as int) / 100;
          final weak = weakestTopic(db, sub.id, student);
          final facts = [
            if (score != null) '${shortSubject(sub.name)} ${score.round()}%',
            if (bandFor(db, score) != null) bandFor(db, score)!,
            if (mean != null) 'mean ${mean.round()}%',
          ].join(' · ');
          final hint = ['Attendance ${pct(att)}', if (weak != null) 'weakest topic: $weak'].join(' · ');
          out.add(_Entry(hexOf(r['id']), student, (r['name'] as String?) ?? '', facts, hint, (l?['comment'] as String?) ?? ''));
        }
      }
    }
    _entries = out;
  }

  bool get _dirty => !_saved && _entries.any((e) => e.changed);

  Future<void> _leave() async {
    final nav = Navigator.of(context);
    if (!_dirty || await _askLeave(context, 'comments')) {
      _saved = true;
      if (mounted) nav.pop();
    }
  }

  void _save() {
    final s = School.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final changed = _entries.where((e) => e.changed).toList();
    if (changed.isEmpty) {
      toast('Nothing changed.');
      return;
    }
    final sub = _set?.subject;
    for (final e in changed) {
      final text = e.ctrl.text.trim();
      final id = bytesOf(e.report);
      if (_class) {
        s.sync.act(
          'reports',
          'comment',
          ReportsComment(id: id, comment: text),
          what: 'Wrote the report comment for ${e.name}',
          local: (l) {
            patch(l, s.db, 'reports', {'id': id}, {'comment': text, 'updated': now});
          },
        );
      } else if (sub != null) {
        s.sync.act(
          'lines',
          'comment',
          LinesComment(report: id, subject: bytesOf(sub.id), comment: text),
          what: 'Wrote the ${sub.name} comment for ${e.name}',
          local: (l) {
            patch(l, s.db, 'lines', {'report': id, 'subject': bytesOf(sub.id)}, {'comment': text, 'teacher': s.meBytes});
          },
        );
      }
    }
    _saved = true;
    done(changed.length == 1 ? 'Comment saved.' : '${changed.length} comments saved.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  Widget _entry(_Entry e) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: e.name,
                style: Ex.text(size: 15, weight: FontWeight.w600),
              ),
              if (e.facts.isNotEmpty)
                TextSpan(
                  text: ' · ${e.facts}',
                  style: Ex.text(size: 14, color: kBody),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(e.hint, style: Ex.text(size: 13, color: kMuted)),
        const SizedBox(height: 8),
        ExTextField(
          controller: e.ctrl,
          minLines: 2,
          maxLines: 5,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Write a comment for ${e.name.split(' ').first}',
            filled: true,
            fillColor: Ex.white,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFD5D2C8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFD5D2C8)),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final set = _set;
    final missing = _entries.where((e) => e.text.trim().isEmpty).toList();
    final written = _entries.where((e) => e.text.trim().isNotEmpty).toList();
    final who = _class ? 'class teacher comments' : '${set?.subject?.name ?? 'subject'} comments';
    final sub = set == null ? _name : '$_name · ${set.title} · ${written.length} of ${_entries.length} written';
    final toggle = _classTeacher && set?.subject != null
        ? Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Segments<bool>(
              items: [(true, 'Class teacher'), (false, set!.subject!.name)],
              value: _class,
              onChanged: (v) async {
                if (_dirty && !await _askLeave(context, 'comments')) return;
                setState(() {
                  _class = v;
                  _load();
                });
              },
            ),
          )
        : const SizedBox.shrink();
    final rail = [
      Note(
        _class ? 'Reports can be published by the head once every comment is in.' : 'Your comment shows on each report next to the ${set?.subject?.name ?? 'subject'} mark.',
        tint: Tint.muted,
      ),
    ];
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: DrillPage(
        title: 'Report comments',
        subtitle: sub,
        action: 'Save',
        onAction: _save,
        rail: wide ? rail : const [],
        children: [
          toggle,
          if (set == null)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Note('There are no reports for this class yet. Comments open once the school makes them.', tint: Tint.muted),
            )
          else ...[
            Group(title: 'Missing · ${missing.length}', children: [for (final e in missing) _entry(e)]),
            Group(title: 'Written · ${written.length}', children: [for (final e in written) _entry(e)]),
            if (_entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Note('No $who to write here.', tint: Tint.muted),
              ),
          ],
          if (!wide) ...[const SizedBox(height: 16), ...rail],
        ],
      ),
    );
  }
}

// ---------- scores by hand ----------

class ScoresPage extends StatefulWidget {
  const ScoresPage({super.key, required this.item});
  final String item;
  @override
  State<ScoresPage> createState() => _ScoresPageState();
}

class _ScoresPageState extends State<ScoresPage> {
  bool _loaded = false;
  Work? _w;
  List<Pupil> _kids = [];
  final Map<String, int> _before = {};
  final Map<String, TextEditingController> _ctrl = {};
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = School.of(context);
    _w = workById(s.db, s.access, widget.item);
    if (_w == null) return;
    _kids = pupils(s.db, s.access, _w!.stream, allocation: _w!.allocation, item: widget.item);
    for (final r in s.db.select('SELECT student, score FROM results WHERE item = ?', [bytesOf(widget.item)])) {
      _before[hexOf(r['student'])] = (r['score'] as int?) ?? 0;
    }
    for (final k in _kids) {
      _ctrl[k.id] = TextEditingController(text: _before[k.id]?.toString() ?? '');
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _value(String id) => int.tryParse(_ctrl[id]!.text.trim());
  List<String> get _changed => [
    for (final k in _kids)
      if (_value(k.id) != null && _value(k.id) != _before[k.id]) k.id,
  ];
  bool get _dirty => !_saved && _changed.isNotEmpty;

  Future<void> _leave() async {
    final nav = Navigator.of(context);
    if (!_dirty || await _askLeave(context, 'scores')) {
      _saved = true;
      if (mounted) nav.pop();
    }
  }

  void _save() {
    final w = _w!;
    final bad = [
      for (final k in _kids)
        if (_value(k.id) != null && (_value(k.id)! < 0 || _value(k.id)! > w.marks)) k.name,
    ];
    if (bad.isNotEmpty) {
      toast('Scores are out of ${w.marks}. Check ${bad.first}.', bad: true);
      return;
    }
    final ids = _changed;
    if (ids.isEmpty) {
      toast('Nothing changed.');
      return;
    }
    final s = School.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = bytesOf(widget.item);
    for (final id in ids) {
      final k = _kids.firstWhere((k) => k.id == id);
      final score = _value(id)!;
      final st = bytesOf(id);
      s.sync.act(
        'results',
        'score',
        ResultsScore(student: st, item: item, score: Int64(score)),
        what: 'Entered ${k.name}\'s score for ${w.title}',
        local: (l) {
          patch(l, s.db, 'results', {'student': st, 'item': item}, {'kind': w.kind, 'score': score, 'marker': 1, 'status': 1, 'updated': now});
        },
      );
    }
    _saved = true;
    final none = _kids.where((k) => _value(k.id) == null).length;
    done('${plural(ids.length, 'score')} saved.${none == 0 ? '' : ' ${plural(none, 'student')} ${none == 1 ? 'has' : 'have'} no score yet.'}', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final w = _w;
    if (w == null) {
      return const DrillPage(
        title: 'Enter scores by hand',
        children: [
          SizedBox(height: 16),
          Note('This work is not on this device, or you may not open it.', tint: Tint.muted),
        ],
      );
    }
    final wide = isWide(context);
    final note = const Note('Use this when papers were marked by hand. Leave a box empty if the student did not sit the paper.', tint: Tint.muted);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: DrillPage(
        title: 'Enter scores by hand',
        subtitle: '${w.title} · ${w.streamName} · out of ${w.marks}',
        action: 'Save',
        onAction: _save,
        actions: [
          WorkMenu(
            id: widget.item,
            onEdited: () => setState(() => _w = workById(School.of(context).db, School.of(context).access, widget.item)),
            onDeleted: () {
              _saved = true;
              Navigator.of(context).maybePop();
            },
          ),
        ],
        rail: wide ? [note] : const [],
        children: [
          if (!wide) ...[const SizedBox(height: 4), note],
          AnswerTools(items: {widget.item}),
          Group(
            title: 'Students · ${_kids.length}',
            top: 16,
            empty: 'No students are placed here yet.',
            children: [
              for (final k in _kids)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      PersonPhoto(kind: PersonKind.student, id: k.id, name: k.name, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(k.name, style: Ex.text(size: 15, weight: FontWeight.w600)),
                                if (k.mine) const Pill('Your child', tint: Tint.teal),
                              ],
                            ),
                            Text('Adm ${k.number}', style: Ex.text(size: 12.5, color: kMuted)),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 84,
                        child: ExTextField(
                          controller: _ctrl[k.id],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: '—',
                            suffixText: '/${w.marks}',
                            filled: true,
                            fillColor: Ex.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFD5D2C8)),
                            ),
                          ),
                        ),
                      ),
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

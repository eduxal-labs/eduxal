// Filling in results: a class (students down, the subjects of its own grade across), one subject of a class (students down, one column: quick on a phone and with the
// keyboard), or one student with all subjects. What is typed is kept on this device and sent in one action; two people filling in at once lose nothing; who changed a mark
// and when is kept. The same page serves every exam, whoever made it and however it is kept.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../screens/office_b_common.dart' show sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'entry_grid.dart';
import 'exam_data.dart';
import 'fill_marks.dart';
import 'kept_import.dart';
import 'types_data.dart';

/// Fill in results: a class (students down, subjects across), one subject of a class, or one student with all subjects.
class FillResultsPage extends StatefulWidget {
  const FillResultsPage({super.key, required this.exam, this.stream, this.paper, this.student, this.view = 0});
  final String exam;
  final String? stream;
  final String? paper;
  final String? student;

  /// 0 a class, 1 a subject of a class, 2 a student.
  final int view;
  @override
  State<FillResultsPage> createState() => _FillResultsPageState();
}

class _FillResultsPageState extends State<FillResultsPage> {
  late int _view = widget.view;
  String? _stream, _paper, _student;
  final _edits = <String, CellEdit>{};
  final _base = <String, Saved?>{};
  final _grid = GlobalKey<EntryGridState>();

  /// The person has been told once on this page what depends on the exam.
  var _told = false;

  @override
  void initState() {
    super.initState();
    _stream = widget.stream;
    _paper = widget.paper;
    _student = widget.student;
  }

  /// What this device had for a cell when it was first typed in, so that a change by someone else meanwhile is noticed.
  void _edit(String key, CellEdit? e, Map<String, Saved> saved) {
    setState(() {
      _base.putIfAbsent(key, () => saved[key]);
      final now = saved[key];
      final same = e == null || (e.score == now?.score && e.absent == (now?.absent ?? false)) || (e.empty && (now?.empty ?? true));
      if (same) {
        _edits.remove(key);
      } else {
        _edits[key] = e;
      }
    });
  }

  /// Send what was typed. Marks someone else changed meanwhile are asked about first.
  Future<bool> _save({bool quiet = false}) async {
    _grid.currentState?.leave();
    final s = School.of(context);
    if (_edits.isEmpty) return true;
    // Changing a result of an exam others are built on: what depends on it is said first (the published ones stay as they are).
    final words = _told ? null : dependentsWords(s.db, widget.exam);
    if (words != null) {
      final ok = await confirm(context, title: 'Other exams use this one', body: '$words Save the change?', yes: 'Save', no: 'Do not save yet');
      if (!ok || !mounted) return false;
      _told = true;
    }
    final now = savedCells(s.db, widget.exam);
    final clash = [
      for (final k in _edits.keys)
        if (_base.containsKey(k) && (_base[k]?.score != now[k]?.score || (_base[k]?.absent ?? false) != (now[k]?.absent ?? false))) k,
    ];
    var drop = <String>[];
    if (clash.isNotEmpty && !quiet) {
      final mine = await confirm(
        context,
        title: 'Someone changed ${clash.length == 1 ? 'a mark' : '${clash.length} marks'}',
        body: 'While you were typing, ${clash.length == 1 ? 'a mark you changed was' : 'marks you changed were'} changed by another person. Use yours, or keep theirs? Both stay in the history.',
        yes: 'Use mine',
        no: 'Keep theirs',
      );
      if (!mine) drop = clash;
    }
    final send = {for (final e in _edits.entries) if (!drop.contains(e.key)) e.key: e.value};
    final n = saveCells(s, widget.exam, send, what: 'Entered ${send.length == 1 ? 'a result' : '${send.length} results'}');
    setState(() {
      _edits.clear();
      _base.clear();
    });
    if (n > 0) done(n == 1 ? 'One result saved.' : '$n results saved.', offline: !s.sync.online);
    return true;
  }

  Future<void> _info(BuildContext context, String key, GridRow row, GridCol col, Map<String, Saved> saved, Map<String, String> staff) async {
    final s = School.of(context);
    final (st, paper) = (key.split('|')[0], key.split('|')[1]);
    final log = s.db.select('SELECT before, after, absent, staff, at FROM exam_log WHERE student = ? AND paper = ? ORDER BY at DESC', [bytesOf(st), bytesOf(paper)]);
    final now = saved[key];
    String when(int? ms) => ms == null ? '' : dayTimeWords(DateTime.fromMillisecondsSinceEpoch(ms));
    String who(Object? u) => staff[hexOf(u)] ?? 'Someone';
    String val(Object? score, Object? absent) => absent == 1 || absent == true ? 'absent' : (score == null ? 'no result' : '$score');
    await sheet<void>(
      context,
      title: row.name,
      builder: (c) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(col.head, style: Ex.text(size: 14, color: kMuted)),
          const SizedBox(height: 10),
          Text(now == null || now.empty ? 'No result yet' : (now.absent ? 'Absent' : '${now.score} of ${row.max ?? col.marks}'), style: Ex.heading(size: 20)),
          if (now?.at != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Last changed by ${who(now!.staff)} on ${when(now.at)}', style: Ex.text(size: 13.5, color: kMuted))),
          const SizedBox(height: 14),
          if (log.isEmpty) Text('Nobody has typed a result for this yet.', style: Ex.text(size: 14, color: kMuted)),
          for (final l in log)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text('${val(l['before'], 0)} → ${val(l['after'], l['absent'])} · ${who(l['staff'])} · ${when(l['at'] as int?)}', style: Ex.text(size: 13.5)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<_Data>(
      tables: const {'exams', 'papers', 'results', 'exam_entries', 'placements', 'students', 'takes', 'users', 'exam_takers', 'exam_rules'},
      query: (db, s) => _Data.read(db, s, widget.exam),
      builder: (context, d) {
        if (d.exam == null) return const DrillPage(title: 'Results', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        final classes = d.classes;
        final stream = classes.any((c) => c.id == _stream) ? _stream! : (classes.where((c) => d.papers.any((p) => p.grade == c.grade && mayEnter(s, p, c.id))).firstOrNull ?? classes.firstOrNull)?.id;
        final cls = classes.where((c) => c.id == stream).firstOrNull;
        final here = cls == null ? <XmPaper>[] : [for (final p in d.papers) if (p.grade == cls.grade) p];
        final paper = here.any((p) => p.id == _paper) ? _paper! : here.firstOrNull?.id;
        final kids = stream == null ? <XmStudent>[] : classStudents(s.db, stream);
        final takes = Takes.of(s.db);
        final student = kids.any((k) => k.id == _student) ? _student! : kids.firstOrNull?.id;
        final wide = isWide(context);

        ({CellEdit value, bool changed, bool saved}) look(String key) {
          final e = _edits[key], sv = d.saved[key];
          final value = e ?? CellEdit(score: sv?.score, absent: sv?.absent ?? false);
          return (value: value, changed: e != null, saved: sv != null && !sv.empty);
        }

        bool takesIt(String st, XmPaper p) => (takes.takes(st, p.subject) && onList(d.list, st, p.subject)) || !(d.saved[cellKey(st, p.id)]?.empty ?? true);
        bool may(XmPaper p) => stream != null && d.open && mayEnter(s, p, stream);

        Widget grid;
        if (cls == null || here.isEmpty) {
          grid = const Note('There is nothing to type here: no class has papers in this exam.', tint: Tint.muted);
        } else if (_view == 0) {
          final cols = [for (final p in here) GridCol(p.id, p.head, p.marks)];
          grid = EntryGrid(
            key: _grid,
            rows: [for (final k in kids) GridRow(k.id, k.name, 'Adm ${k.number}')],
            cols: cols,
            keyOf: (r, c) => cellKey(r.id, c.id),
            cell: (r, c) => look(cellKey(r.id, c.id)),
            editable: (r, c) {
              final p = here.firstWhere((x) => x.id == c.id);
              return may(p) && takesIt(r.id, p);
            },
            onEdit: (k, e) => _edit(k, e, d.saved),
            onInfo: (k, r, c) => _info(context, k, r, c, d.saved, d.staff),
          );
        } else if (_view == 1) {
          final p = here.firstWhere((x) => x.id == paper, orElse: () => here.first);
          final rows = [for (final k in kids) if (takesIt(k.id, p)) GridRow(k.id, k.name, 'Adm ${k.number}')];
          grid = EntryGrid(
            key: _grid,
            rows: rows,
            cols: [GridCol(p.id, p.title, p.marks)],
            keyOf: (r, c) => cellKey(r.id, c.id),
            cell: (r, c) => look(cellKey(r.id, c.id)),
            editable: (r, c) => may(p),
            onEdit: (k, e) => _edit(k, e, d.saved),
            onInfo: (k, r, c) => _info(context, k, r, c, d.saved, d.staff),
          );
        } else {
          final who = kids.where((k) => k.id == student).firstOrNull;
          if (who == null) {
            grid = const Note('This class has no students.', tint: Tint.muted);
          } else {
            final mine = [for (final p in here) if (takesIt(who.id, p)) p];
            grid = EntryGrid(
              key: _grid,
              corner: 'Subject',
              rows: [for (final p in mine) GridRow(p.id, p.title, 'out of ${p.marks}', max: p.marks)],
              cols: [GridCol(who.id, who.name, 0)],
              keyOf: (r, c) => cellKey(c.id, r.id),
              cell: (r, c) => look(cellKey(c.id, r.id)),
              editable: (r, c) => may(mine.firstWhere((p) => p.id == r.id)),
              onEdit: (k, e) => _edit(k, e, d.saved),
              onInfo: (k, r, c) => _info(context, k, r, c, d.saved, d.staff),
            );
          }
        }

        final classPick = ExSelect<String>(
          label: 'Class',
          choices: [for (final c in classes) ExChoice(c.id, c.name)],
          value: stream,
          onChanged: (v) => _go(() => _stream = v),
        );
        final otherPick = _view == 1 && here.isNotEmpty
            ? ExSelect<String>(label: 'Subject', choices: [for (final p in here) ExChoice(p.id, p.title)], value: paper, onChanged: (v) => _go(() => _paper = v))
            : (_view == 2 && kids.isNotEmpty ? ExSelect<String>(label: 'Student', choices: [for (final k in kids) ExChoice(k.id, k.name, hint: 'Adm ${k.number}')], value: student, onChanged: (v) => _go(() => _student = v)) : null);
        // how many of these are in: for a subject of a class, the students; for a student, the subjects
        var got = 0, want = 0;
        if (cls != null && _view == 1 && here.isNotEmpty) {
          final p = here.firstWhere((x) => x.id == paper, orElse: () => here.first);
          for (final k in kids) {
            if (!takesIt(k.id, p)) continue;
            want++;
            if (!(d.saved[cellKey(k.id, p.id)]?.empty ?? true)) got++;
          }
        }
        final pickers = <Widget>[
          Segments<int>(items: const [(0, 'Class'), (1, 'Subject'), (2, 'Student')], value: _view, onChanged: (v) => _go(() => _view = v)),
          const SizedBox(height: 14),
          // the two choices side by side when there is room, one above the other when there is not
          if (otherPick == null)
            classPick
          else
            LayoutBuilder(
              builder: (c, box) => box.maxWidth >= 340 && MediaQuery.textScalerOf(c).scale(15) <= 19
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: classPick), const SizedBox(width: 12), Expanded(child: otherPick)])
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [classPick, const SizedBox(height: 14), otherPick]),
            ),
          if (want > 0) Padding(padding: const EdgeInsets.only(top: 12), child: Text(got >= want ? 'All $want are in.' : '$got of $want in.', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: got >= want ? Ex.tealInk : Ex.amberInk))),
        ];
        final pending = _edits.length;
        return PopScope(
          canPop: pending == 0,
          onPopInvokedWithResult: (popped, _) async {
            if (popped) return;
            if (await _save(quiet: true) && context.mounted) Navigator.of(context).pop();
          },
          child: DrillPage(
            title: d.exam!['name'] as String? ?? 'Results', named: true,
            subtitle: switch (_view) {
              0 => '${cls?.name ?? ''} · every subject',
              1 => '${cls?.name ?? ''} · ${here.where((p) => p.id == paper).firstOrNull?.title ?? ''}',
              _ => cls?.name ?? '',
            },
            action: pending == 0 ? null : (pending == 1 ? 'Save 1 change' : 'Save $pending changes'),
            onAction: () => _save(),
            actions: [
              if (s.access.anywhere('exam_work', 'enter')) Tip(icon: LucideIcons.clipboardPaste, label: 'Paste', hint: 'Paste or import results', onPressed: () => _importing(context)),
              if (mayFillMarks(s) && cls != null && here.isNotEmpty)
                Tip(
                  icon: LucideIcons.wandSparkles,
                  label: 'Test results',
                  hint: 'Fill in test results for this ${_view == 1 ? 'subject and class' : 'class'}',
                  onPressed: () => fillMarks(context, exam: widget.exam, stream: cls.id, subject: _view == 1 ? here.where((p) => p.id == paper).firstOrNull?.subject : null),
                ),
            ],
            children: [
              ...pickers,
              const SizedBox(height: 14),
              if (!d.open) const Padding(padding: EdgeInsets.only(bottom: 12), child: Note('This exam is not open for results.', tint: Tint.amber)),
              if (cls != null && here.isNotEmpty && !here.any(may)) Padding(padding: const EdgeInsets.only(bottom: 12), child: Note('You can look at these results. You type results only for the subjects and classes you teach.', tint: Tint.muted)),
              grid,
              const SizedBox(height: 12),
              Text('Type a mark and press Enter. A means absent. An empty box is no result. Hold a mark to see who entered it and when.', style: Ex.text(size: 12.5, color: kMuted)),
              if (wide && pending > 0) Padding(padding: const EdgeInsets.only(top: 14), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _save, child: Text(pending == 1 ? 'Save 1 change' : 'Save $pending changes'))),
            ],
          ),
        );
      },
    );
  }

  /// Changing what is shown keeps what was typed (it is saved first).
  Future<void> _go(void Function() change) async {
    await _save(quiet: true);
    if (mounted) setState(change);
  }

  Future<void> _importing(BuildContext context) async {
    await _save(quiet: true);
    if (context.mounted) go(context, KeptImportPage(exam: widget.exam, stream: _stream));
  }
}

class _Data {
  _Data(this.exam, this.papers, this.classes, this.saved, this.staff, this.open, this.list);
  final Map<String, Object?>? exam;
  final List<XmPaper> papers;
  final List<XmClass> classes;
  final Map<String, Saved> saved;
  final Map<String, String> staff;
  final bool open;

  /// The list of a supplementary exam (none for any other).
  final Map<String, Set<String>>? list;

  static _Data read(Db db, SchoolCtx s, String exam) {
    final e = db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(exam)]);
    final papers = examPapers(db, exam);
    final grades = {for (final p in papers) p.grade};
    final classes = [for (final c in classesWithStudents(db)) if (grades.contains(c.grade)) c];
    final staff = {for (final u in db.select('SELECT id, name FROM users')) hexOf(u['id']): (u['name'] as String?) ?? ''};
    return _Data(e, papers, classes, savedCells(db, exam), staff, e != null && ((e['status'] as int?) ?? 0) >= 2, suppListOf(db, exam));
  }
}

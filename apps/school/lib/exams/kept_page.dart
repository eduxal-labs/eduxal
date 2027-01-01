// A kept exam (the school sets and marks it itself, the app keeps the results): its page with how much is filled in by class and subject, and the pages
// to type results into: a class (students down, subjects across), one subject of a class, or one student with all subjects. What is typed is kept
// on this device and sent; two people filling in at once lose nothing; who changed a mark and when is kept.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../analytics/ui/analysis_page.dart' show openAnalysis;
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../screens/exam_marks.dart' show examStates;
import '../screens/office_b_common.dart' show dateRange, longDate, sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'entry_grid.dart';
import 'exam_data.dart';
import 'kept_import.dart';
import 'kept_setup.dart';
import 'supp_section.dart';
import 'switch_kind.dart';
import 'types_data.dart';
import 'types_ui.dart';

/// How much of a paper a class has filled in: students who sit it, and how many of them have a result or an absence.
class Fill {
  const Fill(this.done, this.total);
  final int done;
  final int total;
  bool get complete => total > 0 && done >= total;
}

/// Fill of every class and paper of an exam, by `stream|paper`.
Map<String, Fill> fillOf(Db db, String exam, List<XmPaper> papers, List<XmClass> classes) {
  final takes = Takes.of(db);
  final saved = savedCells(db, exam);
  final list = suppListOf(db, exam);
  final out = <String, Fill>{};
  for (final c in classes) {
    final kids = classStudents(db, c.id);
    for (final p in papers) {
      if (p.grade != c.grade) continue;
      var total = 0, got = 0;
      for (final k in kids) {
        final s = saved[cellKey(k.id, p.id)];
        final takesIt = takes.takes(k.id, p.subject) && onList(list, k.id, p.subject);
        if (!takesIt && (s?.empty ?? true)) continue;
        total++;
        if (s != null && !s.empty) got++;
      }
      if (total > 0) out['${c.id}|${p.id}'] = Fill(got, total);
    }
  }
  return out;
}

class KeptExamPage extends StatelessWidget {
  const KeptExamPage({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, List<XmPaper>, List<XmClass>, Map<String, Fill>)>(
      tables: const {'exams', 'papers', 'results', 'exam_entries', 'placements', 'streams', 'takes', 'subjects', 'exam_rules', 'exam_takers', 'exam_marks', 'exam_sources'},
      query: (db, s) {
        final e = db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(exam)]);
        final papers = examPapers(db, exam);
        final grades = {for (final p in papers) p.grade};
        final classes = [for (final c in classesWithStudents(db)) if (grades.contains(c.grade)) c];
        return (e, papers, classes, fillOf(db, exam, papers, classes));
      },
      builder: (context, v) {
        final (e, papers, classes, fill) = v;
        if (e == null) {
          return const DrillPage(title: 'Exam', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        }
        final a = s.access;
        final status = ((e['status'] as int?) ?? 3).clamp(0, 4);
        final finished = status >= 4;
        final type = examTypeOf(e);
        final name = (e['name'] as String?) ?? 'Exam';
        final total = fill.values.fold<int>(0, (n, f) => n + f.total), got = fill.values.fold<int>(0, (n, f) => n + f.done);
        final canSet = a.anywhere('exam_work', 'papers');
        final canEnter = a.anywhere('exam_work', 'enter');
        final mine = [for (final c in classes) for (final p in papers) if (p.grade == c.grade && mayEnter(s, p, c.id)) '${c.id}|${p.id}'];
        return DetailPage(
          kind: 'Exam',
          hero: DetailHero(
            leading: HeroIcon(type == typeSupplementary ? Icons.replay_outlined : Icons.fact_check_outlined),
            title: name,
            subtitle: [if (type != typeWritten) typeName(type), dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0)].join(' · '),
            lines: [Text(keepingShort(type, kindKept), style: Ex.text(size: 13, color: kMuted))],
            chips: [ToneChip(keptStates[status], tone: finished ? Tone.ok : Tone.wait), if (type != typeWritten) ToneChip(typeName(type), tone: Tone.info)],
            closeRoom: false,
          ),
          attention: [
            if (papers.isEmpty && canSet) (text: 'No papers yet: set up the grades and subjects', tone: Tone.wait),
            if (!finished && total > got && got > 0) (text: '${total - got} results still to come', tone: Tone.wait),
          ],
          actions: [
            if (canEnter && papers.isNotEmpty)
              Tip(icon: Icons.edit_outlined, label: 'Enter results', primary: true, onPressed: () => go(context, KeptResultsPage(exam: exam))),
            if (got > 0) Tip(icon: LucideIcons.chartLine, label: 'Analysis', onPressed: () => openAnalysis(context, exam: exam)),
            if (canEnter && papers.isNotEmpty) Tip(icon: LucideIcons.clipboardPaste, label: 'Paste or import', onPressed: () => go(context, KeptImportPage(exam: exam))),
            if (canSet) Tip(icon: Icons.tune, label: 'Set up', onPressed: () => go(context, KeptSetupPage(exam: exam))),
            if (a.anywhere('exams', 'publish') && !finished) Tip(icon: Icons.check_circle_outline, label: 'Finish', onPressed: () => _finish(context, name)),
          ],
          facts: [
            KeyFact('Results in', total == 0 ? '—' : '$got of $total', tone: total > 0 && got >= total ? Tone.ok : (got > 0 ? Tone.wait : null)),
            KeyFact('Papers', '${papers.length}'),
            KeyFact('Classes', '${classes.length}'),
          ],
          details: [('Starts', longDate((e['starts'] as int?) ?? 0)), ('Ends', longDate((e['ends'] as int?) ?? 0)), ('State', keptStates[status])],
          children: [
            if (type == typeSupplementary) SuppSection(exam: exam),
            if (type == typeSupplementary) Padding(padding: const EdgeInsets.only(top: 14), child: Note(keepingWords(type, kindKept), tint: Tint.muted)),
            if (papers.isNotEmpty) FillTable(papers: papers, classes: classes, fill: fill, mine: mine.toSet(), onOpen: (c, p) => go(context, KeptResultsPage(exam: exam, stream: c, paper: p, view: 1))),
            const SizedBox(height: 14),
            Note(
              finished
                  ? 'Finished. Marks can still be corrected: means, grades and positions follow. Report cards are published from Exams and reports.'
                  : 'Means, grades and positions are made as results come in. Report cards are published from Exams and reports when the results are in.',
              tint: Tint.muted,
            ),
            DependentsCard(exam: exam),
            if (a.anywhere('exam_work', 'switch') && !finished) Padding(padding: const EdgeInsets.only(top: 14), child: SwitchKindRow(exam: exam)),
            if (a.anywhere('exams', 'delete') && papers.isEmpty) const SizedBox.shrink(),
          ],
        );
      },
    );
  }

  Future<void> _finish(BuildContext context, String name) async {
    final s = School.of(context);
    if (!await confirm(context, title: 'Finish $name?', body: 'Marks can still be corrected afterwards. Report cards are published separately.', yes: 'Finish')) return;
    s.sync.act('exams', 'publish', ExamsPublish(id: bytesOf(exam)), what: 'Finish $name', local: (l) => l.put('exams', {'id': bytesOf(exam), 'status': 4, 'updated': DateTime.now().millisecondsSinceEpoch}));
    done('$name is finished.', offline: !s.sync.online);
  }
}

String stateWords(int status) => examStates[status.clamp(0, 4)];

/// Classes down, papers across: "12/40" of what is in. A cell is a place to start typing.
class FillTable extends StatelessWidget {
  const FillTable({super.key, required this.papers, required this.classes, required this.fill, required this.mine, required this.onOpen});
  final List<XmPaper> papers;
  final List<XmClass> classes;
  final Map<String, Fill> fill;

  /// `class|paper` this person may type results for.
  final Set<String> mine;
  final void Function(String stream, String paper) onOpen;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final nameW = 104.0 * scale.clamp(1.0, 1.6), cellW = 96.0 * scale.clamp(1.0, 1.6), rowH = 48.0 * (scale > 1.3 ? 1.4 : 1.0);
    final cols = [for (final p in papers) p];
    return Group(
      title: 'How much is in',
      top: 22,
      empty: 'No classes have students yet.',
      children: classes.isEmpty
          ? const []
          : [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: nameW, height: rowH + 8),
                        for (final p in cols)
                          Container(
                            width: cellW,
                            height: rowH + 8,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text('${p.head}\n${p.gradeName}', maxLines: 3, overflow: TextOverflow.ellipsis, style: Ex.text(size: 11.5, weight: FontWeight.w600, color: kBody)),
                          ),
                      ],
                    ),
                    for (final c in classes)
                      Row(
                        children: [
                          Container(
                            width: nameW,
                            height: rowH,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
                            child: Text(c.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                          ),
                          for (final p in cols)
                            () {
                              final f = fill['${c.id}|${p.id}'];
                              final can = mine.contains('${c.id}|${p.id}');
                              return InkWell(
                                onTap: f == null ? null : () => onOpen(c.id, p.id),
                                child: Container(
                                  width: cellW,
                                  height: rowH,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: f == null ? Ex.paper2 : (f.complete ? Ex.tealSoft : (f.done > 0 ? Ex.amberSoft : null)),
                                    border: const Border(top: BorderSide(color: kLine), left: BorderSide(color: kLine)),
                                  ),
                                  child: Text(f == null ? '·' : '${f.done}/${f.total}', style: Ex.text(size: 13, weight: can ? FontWeight.w700 : FontWeight.w500, color: f == null ? Ex.faint : (f.complete ? Ex.tealInk : (f.done > 0 ? Ex.amberInk : Ex.ink)))),
                                ),
                              );
                            }(),
                        ],
                      ),
                  ],
                ),
              ),
            ],
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------

/// Type results: a class (students down, subjects across), one subject of a class, or one student with all subjects.
class KeptResultsPage extends StatefulWidget {
  const KeptResultsPage({super.key, required this.exam, this.stream, this.paper, this.student, this.view = 0});
  final String exam;
  final String? stream;
  final String? paper;
  final String? student;

  /// 0 a class, 1 a subject of a class, 2 a student.
  final int view;
  @override
  State<KeptResultsPage> createState() => _KeptResultsPageState();
}

class _KeptResultsPageState extends State<KeptResultsPage> {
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

        final pickers = <Widget>[
          Segments<int>(items: const [(0, 'Class'), (1, 'Subject'), (2, 'Student')], value: _view, onChanged: (v) => _go(() => _view = v)),
          const SizedBox(height: 14),
          ExSelect<String>(
            label: 'Class',
            choices: [for (final c in classes) ExChoice(c.id, c.name)],
            value: stream,
            onChanged: (v) => _go(() => _stream = v),
          ),
          if (_view == 1 && here.isNotEmpty) ...[
            const SizedBox(height: 14),
            ExSelect<String>(label: 'Subject', choices: [for (final p in here) ExChoice(p.id, p.title)], value: paper, onChanged: (v) => _go(() => _paper = v)),
          ],
          if (_view == 2 && kids.isNotEmpty) ...[
            const SizedBox(height: 14),
            ExSelect<String>(label: 'Student', choices: [for (final k in kids) ExChoice(k.id, k.name, hint: 'Adm ${k.number}')], value: student, onChanged: (v) => _go(() => _student = v)),
          ],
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

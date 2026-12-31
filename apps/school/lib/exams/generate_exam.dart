// Make the exam timetable: the solver runs on this device (off the screen's thread, a few seconds), then a review says how many papers found a place, which
// did not and why and what would help, the warnings, and each day. Retry makes it with a new seed. Saving sends the papers and the whole exam timetable to the
// school in two actions, and it is a draft until it is published. The same page makes it again afterwards, asking only for what was asked: all of it, all
// but what was fixed in place, only what has no place yet, or only the invigilators.

import 'dart:math';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show dateRange;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'auto_exam.dart';
import 'exam_data.dart';
import 'exam_tt.dart';
import 'plan.dart';
import 'solver.dart';

/// What is made again.
enum Regen { all, fixed, missing, invigilators }

const _words = {
  Regen.all: 'Everything again',
  Regen.fixed: 'Everything except what is fixed in place',
  Regen.missing: 'Only the papers with no place yet',
  Regen.invigilators: 'Only the invigilators',
};

String regenWords(Regen r) => _words[r]!;

class ExamGeneratePage extends StatefulWidget {
  const ExamGeneratePage({super.key, required this.exam, this.mode = Regen.all});
  final String exam;
  final Regen mode;
  @override
  State<ExamGeneratePage> createState() => _ExamGeneratePageState();
}

class _ExamGeneratePageState extends State<ExamGeneratePage> {
  XInput? _input;
  XResult? _result;
  Object? _error;
  var _running = false;
  var _saving = false;
  var _seed = 1;
  late ExamPlan _plan;
  late Map<String, Object?> _exam;
  late ExamTt _before;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_input != null) return;
    final s = School.of(context);
    final e = s.db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam)]);
    if (e == null) {
      _error = 'This exam is no longer on this device.';
      _input = XInput(days: const [], papers: const []);
      return;
    }
    _exam = e;
    _plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(widget.exam)]) as String?);
    _before = loadExamTt(s.db, widget.exam);
    _input = _read(s);
    _run();
  }

  XInput _read(SchoolCtx s) {
    final keep = <String, XTime>{};
    for (final x in _before.sittings) {
      if (widget.mode == Regen.missing || widget.mode == Regen.invigilators || (widget.mode == Regen.fixed && x.fixed)) keep[x.paper.id] = XTime(x.date, x.starts);
    }
    return buildInput(s.db, _plan, starts: _exam['starts'] as int, ends: _exam['ends'] as int, exam: widget.exam, seed: _seed, keep: keep);
  }

  Future<void> _run() async {
    final s = School.of(context);
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      final input = _read(s);
      _input = input;
      final r = widget.mode == Regen.invigilators
          ? await solveAgainInBackground(input, keepSittings: _kept(input), onlyInvigilators: true)
          : await solveExamInBackground(input);
      if (!mounted) return;
      setState(() {
        _result = r;
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _running = false;
      });
    }
  }

  List<XSitting> _kept(XInput input) => [
    for (final x in _before.sittings)
      if (input.papers.any((p) => p.id == x.paper.id)) XSitting(paper: x.paper.id, date: x.date, starts: x.starts, ends: x.ends, kept: true),
  ];

  void _again() {
    _seed = _seed * 31 + 7 + Random().nextInt(1000);
    _run();
  }

  Future<void> _save() async {
    final r = _result, input = _input;
    if (r == null || input == null || _saving) return;
    if (r.sittings.isEmpty) return toast('Nothing was placed, so there is nothing to save.', bad: true);
    final s = School.of(context);
    setState(() => _saving = true);
    saveExamTimetable(s, widget.exam, _plan, input, r, before: _before);
    done('The exam timetable is saved as a draft. Look at it, then publish it.', offline: !s.sync.online);
    if (!mounted) return;
    goReplace<void, void>(context, AutoExamPage(exam: widget.exam));
  }

  @override
  Widget build(BuildContext context) {
    final name = (_input == null ? null : _exam['name'] as String?) ?? 'Exam';
    if (_error is String) return DrillPage(title: 'Exam timetable', children: [const SizedBox(height: 40), Note('$_error', tint: Tint.muted)]);
    final r = _result;
    if (_running || r == null) {
      final n = _input?.papers.length ?? 0;
      return DrillPage(
        title: 'Making the exam timetable',
        subtitle: name,
        children: [
          const SizedBox(height: 40),
          if (_error != null)
            Note('Something went wrong while making it: $_error. Nothing was saved.', tint: Tint.red, icon: Icons.error_outline)
          else
            Column(
              children: [
                const SizedBox(width: 44, height: 44, child: ExSpinner(strokeWidth: 3.5)),
                const SizedBox(height: 22),
                Text('Placing ${plural(n, 'paper')}…', style: Ex.heading(size: 17), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('No student has two papers at once and nobody invigilates in two places. This takes a few seconds.', style: Ex.text(size: 14, color: kMuted), textAlign: TextAlign.center),
              ],
            ),
        ],
      );
    }
    return _review(context, r);
  }

  Widget _review(BuildContext context, XResult r) {
    final input = _input!;
    final all = r.unplaced.isEmpty;
    final gaps = r.duties.where((d) => d.staff == null).length;
    final problems = r.notes.where((n) => n.problem).toList(), warnings = r.notes.where((n) => !n.problem).toList();
    final again = IconButton(tooltip: 'Try again', onPressed: _running ? null : _again, icon: const Icon(Icons.replay_outlined, size: 22));
    return DrillPage(
      title: 'The exam timetable',
      subtitle: '${_exam['name']} · ${dateRange(_exam['starts'] as int, _exam['ends'] as int)} · not saved yet',
      nav: StepNav(first: false, last: true, onPrevious: () => Navigator.of(context).maybePop(), onSave: _save, saving: _saving, save: 'Save as a draft'),
      actions: [again],
      children: [
        const SizedBox(height: 14),
        Tiles([
          TileData('Papers placed', '${r.placed} of ${input.papers.length}', tint: all ? Tint.teal : Tint.amber),
          TileData('Invigilators', input.staff.isEmpty ? 'None named' : (gaps == 0 ? 'Every class' : '$gaps missing'), tint: input.staff.isEmpty || gaps == 0 ? Tint.muted : Tint.amber, note: '${r.duties.length} duties'),
          TileData('Rules let go', r.relaxed == 0 ? 'None' : '${r.relaxed}', tint: r.relaxed == 0 ? Tint.muted : Tint.amber, note: r.relaxed == 0 ? 'Every rule kept' : 'See below'),
        ]),
        const SizedBox(height: 14),
        Note(
          all ? 'Every paper has a place. No student has two papers at once, and nobody invigilates in two places. Nothing is saved until you save it as a draft.' : '${plural(r.unplaced.length, 'paper')} found no place. You can still save the rest and place those by hand, or try again. Nothing is saved yet.',
          tint: all ? Tint.teal : Tint.amber,
          icon: all ? Icons.check_circle_outline : Icons.warning_amber_rounded,
        ),
        if (r.unplaced.isNotEmpty)
          Group(
            title: 'Papers with no place',
            top: 22,
            children: [for (final u in r.unplaced) Item(icon: Icons.warning_amber_rounded, tint: Tint.red, title: u.words, meta: u.help)],
          ),
        if (problems.isNotEmpty || warnings.isNotEmpty)
          Group(
            title: 'To look at',
            top: 22,
            children: [
              for (final n in [...problems, ...warnings].take(60)) Item(icon: Icons.warning_amber_rounded, tint: n.problem ? Tint.red : Tint.amber, title: n.words, meta: n.help),
              if (problems.length + warnings.length > 60) Item(icon: Icons.more_horiz, tint: Tint.muted, title: 'And ${problems.length + warnings.length - 60} more'),
            ],
          ),
        for (final d in ({for (final x in r.sittings) x.date}.toList()..sort()))
          Group(
            title: dateWords(d),
            top: 22,
            children: [
              for (final x in r.sittings.where((x) => x.date == d).toList()..sort((a, b) => a.starts.compareTo(b.starts)))
                Item(
                  icon: Icons.article_outlined,
                  title: input.papers.firstWhere((p) => p.id == x.paper).name,
                  meta: '${clock(x.starts)}–${clock(x.ends)} · ${input.papers.firstWhere((p) => p.id == x.paper).classes.length} classes',
                ),
            ],
          ),
      ],
    );
  }
}

/// Send the papers and the whole exam timetable of a result to the school, and write them on this device now.
void saveExamTimetable(SchoolCtx s, String exam, ExamPlan plan, XInput input, XResult r, {required ExamTt before}) {
  final db = s.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final examId = bytesOf(exam);
  // the papers: each of the plan that has students
  final inPlan = <String, ({String grade, PlanSubject sub, PlanPaper paper, int pos})>{};
  var pos = 0;
  for (final g in plan.grades) {
    for (final sub in plan.subjects[g] ?? const <PlanSubject>[]) {
      if (!sub.on) continue;
      for (final p in sub.papers) {
        if (input.papers.any((x) => x.id == p.id)) inPlan[p.id] = (grade: g, sub: sub, paper: p, pos: pos++);
      }
    }
  }
  final have = {for (final p in examPapers(db, exam)) p.id};
  final gone = [
    for (final id in have)
      if (!inPlan.containsKey(id) && db.count('SELECT count(*) FROM results WHERE item = ?', [bytesOf(id)]) == 0) id,
  ];
  s.sync.act(
    'exam_work',
    'papers',
    ExamWorkPapers(
      exam: examId,
      papers: [
        for (final e in inPlan.entries)
          ExamWorkPapers_PapersItem(id: bytesOf(e.key), grade: bytesOf(e.value.grade), subject: bytesOf(e.value.sub.subject), format: e.value.paper.format == null ? null : bytesOf(e.value.paper.format!), name: e.value.paper.name.isEmpty ? null : e.value.paper.name, marks: Int64(e.value.paper.marks), minutes: Int64(e.value.paper.minutes), position: Int64(e.value.pos)),
      ],
      remove: [for (final id in gone) bytesOf(id)],
    ),
    what: 'Set the papers of the exam',
    local: (l) {
      for (final e in inPlan.entries) {
        l.put('papers', {'id': bytesOf(e.key), 'exam': examId, 'grade': bytesOf(e.value.grade), 'subject': bytesOf(e.value.sub.subject), 'format': e.value.paper.format == null ? null : bytesOf(e.value.paper.format!), 'marks': e.value.paper.marks, 'name': e.value.paper.name.isEmpty ? null : e.value.paper.name, 'minutes': e.value.paper.minutes, 'position': e.value.pos});
      }
      for (final id in gone) {
        l.remove('papers', {'id': bytesOf(id)});
      }
    },
  );
  bool fixedOf(String paper) => before.sittings.any((b) => b.paper.id == paper && b.fixed);
  final idOfPaper = {for (final x in before.sittings) x.paper.id: x.id};
  final sittings = [for (final x in r.sittings) (id: idOfPaper[x.paper] ?? hexOf(newId()), s: x)];
  final sid = {for (final x in sittings) x.s.paper: x.id};
  final duties = [for (final d in r.duties) if (sid.containsKey(d.paper)) d];
  s.sync.act(
    'exam_work',
    'timetable',
    ExamWorkTimetable(
      exam: examId,
      sittings: [for (final x in sittings) ExamWorkTimetable_SittingsItem(id: bytesOf(x.id), paper: bytesOf(x.s.paper), day: Int64(x.s.date), starts: Int64(x.s.starts), ends: Int64(x.s.ends), fixed: fixedOf(x.s.paper) ? true : null)],
      duties: [for (final d in duties) ExamWorkTimetable_DutiesItem(sitting: bytesOf(sid[d.paper]!), stream: bytesOf(d.stream), invigilator: d.staff == null ? null : bytesOf(d.staff!), room: d.room)],
    ),
    what: 'Save the exam timetable',
    local: (l) {
      final keep = {for (final x in sittings) x.id};
      for (final x in before.sittings) {
        if (!keep.contains(x.id)) {
          for (final d in before.dutiesOf(x.id)) {
            l.remove('exam_duties', {'sitting': bytesOf(x.id), 'stream': bytesOf(d.stream)});
          }
          l.remove('exam_sittings', {'id': bytesOf(x.id)});
        }
      }
      final want = {for (final d in duties) '${sid[d.paper]}|${d.stream}'};
      for (final d in before.duties) {
        if (!want.contains('${d.sitting}|${d.stream}')) l.remove('exam_duties', {'sitting': bytesOf(d.sitting), 'stream': bytesOf(d.stream)});
      }
      for (final x in sittings) {
        l.put('exam_sittings', {'id': bytesOf(x.id), 'exam': examId, 'paper': bytesOf(x.s.paper), 'day': x.s.date, 'starts': x.s.starts, 'ends': x.s.ends, 'fixed': fixedOf(x.s.paper) ? 1 : 0, 'created': now, 'updated': now});
        l.put('papers', {'id': bytesOf(x.s.paper), 'date': x.s.date});
      }
      for (final d in duties) {
        l.put('exam_duties', {'sitting': bytesOf(sid[d.paper]!), 'stream': bytesOf(d.stream), 'invigilator': d.staff == null ? null : bytesOf(d.staff!), 'room': d.room, 'updated': now});
      }
      l.put('exam_setups', {'exam': examId, 'built': now, 'updated': now});
    },
  );
}

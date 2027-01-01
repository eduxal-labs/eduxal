// One page for every exam, of whatever kind (made by the app, or kept by the school) and whatever type (written test, consolidated exam, supplementary exam, year average):
// a small calm head (its name, type, dates, state, how many students and how far the results are), the actions that fit the person and the state of the exam (edit, publish,
// print, analysis, delete, and the rest under More), for a teacher first their own subjects with how many results are done and the most marks of their own paper, and
// then the grades that take part, each opening the results of that grade. There is no separate set-up page: Edit changes everything that can still be changed.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../analytics/ui/analysis_page.dart' show openAnalysis;
import '../data/ids.dart';
import '../screens/exam_marks.dart' show examStates;
import '../screens/office_b_common.dart' show Field, dateRange, longDate, sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'blend_page.dart' show BlendMarksPage;
import 'blend_import.dart';
import 'blend_setup.dart';
import 'exam_actions.dart';
import 'exam_data.dart';
import 'exam_papers.dart';
import 'exam_setup.dart';
import 'exam_tt.dart';
import 'exam_view.dart';
import 'fill_marks.dart';
import 'fill_results.dart';
import 'generate_exam.dart';
import 'kept_import.dart';
import 'new_exam.dart' show openExam;
import 'plan.dart';
import 'results/grade_page.dart';
import 'steps_ctl.dart' show stepWords;
import 'steps_page.dart';
import 'supp_section.dart';
import 'supp_setup.dart';
import 'switch_kind.dart';
import 'tt_views.dart';
import 'types_data.dart';
import 'types_ui.dart';

class ExamPage extends StatelessWidget {
  const ExamPage({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<ExamView>(
      tables: const {
        'exams', 'papers', 'results', 'exam_entries', 'placements', 'streams', 'subjects', 'grades', 'takes', 'reports', 'terms', 'users', 'formats', 'paper_log', //
        'exam_setups', 'exam_sittings', 'exam_duties', 'exam_rules', 'exam_sources', 'exam_takers', 'exam_marks',
      },
      query: (db, s) => ExamView.read(db, s, exam),
      builder: (context, v) {
        final e = v.e;
        if (e == null) return const DrillPage(title: 'Exam', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        return _Body(exam: exam, v: v, e: e, s: s);
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.exam, required this.v, required this.e, required this.s});
  final String exam;
  final ExamView v;
  final Map<String, Object?> e;
  final SchoolCtx s;

  @override
  Widget build(BuildContext context) {
    final a = s.access, db = s.db;
    final name = (e['name'] as String?) ?? 'Exam';
    final type = v.type, kind = v.kind, status = v.status, finished = v.finished;
    final auto = kind == kindAutomatic, kept = kind == kindKept, blend = v.blend, supp = type == typeSupplementary;
    final wide = isWide(context);
    final setup = auto ? db.first('SELECT * FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) : null;
    final tt = auto ? loadExamTt(db, exam) : null;
    final built = auto && ((tt != null && !tt.isEmpty) || setup?['built'] != null);
    final draft = auto && !built && !blend;
    final published = e['timetable'] != null;
    final plan = draft ? ExamPlan.decode(setup?['plan'] as String?) : null;
    final hasPapers = v.papers.isNotEmpty;
    final office = a.anywhere('exam_work', 'papers');
    final canEnter = a.anywhere('exam_work', 'enter') && hasPapers && status >= 2 && !blend;
    final canDelete = a.anywhere('exams', 'delete');
    final canFinish = a.anywhere('exams', 'publish') && !finished && (kind != null ? status >= 3 || blend : false);
    final step = stepOf(s, e, hasPapers: hasPapers);
    final counted = blend ? marksOf(db, exam).values.where((m) => m.mark != null).length : 0;
    final typed = blend ? marksOf(db, exam).values.where((m) => m.changed).length : 0;
    final differs = blend ? marksOf(db, exam).values.where((m) => m.differs).length : 0;
    final sources = blend ? sourcesOf(db, exam) : const <Source>[];
    final rule = blend ? ruleOf(db, exam) : null;

    // what Edit opens: the page that changes what this kind of exam is made of
    final (bool canEdit, Widget Function() editPage) = blend
        ? (a.anywhere('exam_work', 'sources') && !finished, () => BlendSetupPage(exam: exam))
        : supp
        ? (a.anywhere('exam_work', 'extra') && !finished, () => SuppSetupPage(exam: exam))
        : auto
        ? (a.anywhere('exam_work', 'save') && !finished, () => ExamStepsPage(exam: exam))
        : (office && !finished, () => ExamSetupPage(exam: exam));
    final readySets = a.anywhere('reports', 'publish_all') ? readyFor(db, e) : 0;
    final markSheets = hasPapers && !blend && (office || v.mine.isNotEmpty);

    // the one thing to do next comes first and is the filled button
    final Tip? lead = draft && a.anywhere('exam_work', 'save')
        ? Tip(icon: Icons.play_arrow_outlined, label: 'Go on', primary: true, onPressed: () => go(context, ExamStepsPage(exam: exam)))
        : step != null
        ? Tip(icon: Icons.check_circle_outline, label: step.label, primary: true, onPressed: () => stepExam(context, e, step.key))
        : blend && (counted > 0 || (kept && a.anywhere('exam_work', 'mark')))
        ? Tip(icon: Icons.fact_check_outlined, label: kept && a.anywhere('exam_work', 'mark') ? 'Marks' : 'See marks', primary: true, onPressed: () => go(context, BlendMarksPage(exam: exam)))
        : null;
    // the office fills in a whole class; a teacher has their own subjects below
    final enterAll = canEnter && office;
    final actions = <Tip>[
      ?lead,
      if (enterAll) Tip(icon: Icons.edit_outlined, label: 'Enter results', primary: lead == null, onPressed: () => go(context, FillResultsPage(exam: exam))),
      if (canEdit && !draft) Tip(icon: Icons.tune, label: 'Edit', onPressed: () => go(context, editPage())),
      if (v.marksIn > 0 || counted > 0) Tip(icon: LucideIcons.chartLine, label: 'Analysis', onPressed: () => openAnalysis(context, exam: exam)),
      if (readySets > 0) Tip(icon: Icons.campaign_outlined, label: 'Publish', onPressed: () => publishExamReports(context, e)),
      if (markSheets) Tip(icon: LucideIcons.printer, label: 'Print', onPressed: () => printMarkSheets(context, exam, only: office ? null : {for (final m in v.mine) for (final c in m.classes) for (final p in m.papers) '${c.stream}|${p.id}'})),
      if (canFinish && step == null) Tip(icon: Icons.check_circle_outline, label: 'Finish', onPressed: () => finishExam(context, exam, name, blend: blend)),
      if (built) Tip(icon: Icons.calendar_month_outlined, label: 'Exam timetable', onPressed: () => go(context, ExamTimetablePage(exam: exam))),
      if (built && a.anywhere('exam_work', 'publish') && !published) Tip(icon: Icons.campaign_outlined, label: 'Publish timetable', onPressed: () => publishTimetable(context, exam, name, true)),
      if (built && a.anywhere('exam_work', 'publish') && published) Tip(icon: Icons.visibility_off_outlined, label: 'Take timetable back', onPressed: () => publishTimetable(context, exam, name, false)),
      if (built && a.anywhere('exam_work', 'timetable')) Tip(icon: Icons.replay_outlined, label: 'Make timetable again', onPressed: () => _again(context)),
      if (enterAll && kept) Tip(icon: LucideIcons.clipboardPaste, label: 'Paste or import', onPressed: () => go(context, KeptImportPage(exam: exam))),
      if (blend && kept && a.anywhere('exam_work', 'mark') && counted > 0) Tip(icon: LucideIcons.clipboardPaste, label: 'Paste or import', onPressed: () => go(context, BlendImportPage(exam: exam))),
      if (blend && a.anywhere('exam_work', 'rework') && sources.isNotEmpty && (differs > 0 || finished)) Tip(icon: Icons.replay_outlined, label: 'Work out again', onPressed: () => reworkExam(context, exam, name, typed)),
      if (mayFillMarks(s) && hasPapers && status >= 2) Tip(icon: LucideIcons.wandSparkles, label: 'Test results', onPressed: () => fillMarks(context, exam: exam)),
      if (canDelete)
        Tip(
          icon: Icons.delete_outline,
          label: 'Delete',
          danger: true,
          onPressed: () async {
            if (await deleteExams(context, [e]) > 0 && context.mounted) Navigator.of(context).maybePop();
          },
        ),
    ];

    final chips = <Widget>[
      if (draft) ToneChip('Draft · step ${(((setup?['step'] as int?) ?? 0) + 1).clamp(1, stepWords.length)} of ${stepWords.length - (plan != null && (plan.suppExam != null || supp) ? 1 : 0)}', tone: Tone.wait)
      else if (blend) ToneChip(finished ? 'Finished' : (kept ? 'You keep the marks' : 'Follows its exams'), tone: finished ? Tone.ok : Tone.info)
      else ToneChip(kept ? keptStates[status] : examStates[status], tone: finished ? Tone.ok : (status >= 2 ? Tone.wait : Tone.info)),
      if (built) ToneChip(published ? 'Timetable published' : 'Timetable is a draft', tone: published ? Tone.ok : Tone.wait),
    ];
    final lines = <Widget>[
      if (!draft && (v.students > 0 || blend))
        Text(
          blend
              ? '${plural(v.students, 'student')} · ${plural(counted, 'mark')} worked out'
              : '${plural(v.students, 'student')}${v.marksTotal == 0 ? '' : ' · ${v.marksIn} of ${v.marksTotal} results in'}',
          style: Ex.text(size: 13, color: kMuted),
        ),
      if (!blend && v.marksTotal > 0) Padding(padding: const EdgeInsets.only(top: 6), child: _Bar(done: v.marksIn, total: v.marksTotal)),
    ];

    final attention = <Attention>[
      if (draft) (text: 'The steps are kept. Go on from step ${(((setup?['step'] as int?) ?? 0) + 1).clamp(1, stepWords.length)}: ${stepWords[(((setup?['step'] as int?) ?? 0)).clamp(0, stepWords.length - 1)].toLowerCase()}.', tone: Tone.wait)
      else if (!blend && !hasPapers && canEdit) (text: 'No grades or subjects yet: choose them with Edit', tone: Tone.wait),
      if (built && tt != null && [for (final p in v.papers) if (!tt.sittings.any((x) => x.paper.id == p.id)) p].isNotEmpty)
        (text: '${plural([for (final p in v.papers) if (!tt.sittings.any((x) => x.paper.id == p.id)) p].length, 'paper')} ${[for (final p in v.papers) if (!tt.sittings.any((x) => x.paper.id == p.id)) p].length == 1 ? 'has' : 'have'} no place in the exam timetable', tone: Tone.wait),
      if (built && tt != null && tt.duties.where((d) => d.staff == null).isNotEmpty) (text: '${plural(tt.duties.where((d) => d.staff == null).length, 'class', 'classes')} without an invigilator', tone: Tone.wait),
      if (blend && sources.isEmpty && kept) (text: 'No exams chosen: you type the marks yourselves. Choose exams to start with worked out marks.', tone: Tone.wait),
      if (blend && differs > 0 && !finished && kept) (text: '${plural(differs, 'mark')} ${differs == 1 ? 'differs' : 'differ'} from what the exams give now', tone: Tone.wait),
      if (blend && differs > 0 && finished) (text: '${plural(differs, 'mark')} in the exams ${differs == 1 ? 'has' : 'have'} changed since this was finished. ${differs == 1 ? 'It stays' : 'They stay'} as ${differs == 1 ? 'it is' : 'they are'} until you work ${differs == 1 ? 'it' : 'them'} out again.', tone: Tone.wait),
    ];

    final canChangeMax = a.anywhere('exam_work', 'maxmark') && !finished && v.published == 0;
    return DetailPage(
      kind: 'Exam',
      keepActions: wide ? 8 : 4,
      hero: DetailHero(
        leading: HeroIcon(blend ? (type == typeYear ? Icons.calendar_month_outlined : Icons.layers_outlined) : (supp ? Icons.replay_outlined : (auto ? Icons.auto_awesome_outlined : Icons.fact_check_outlined))),
        title: name,
        subtitle: [if (type != typeWritten) typeName(type), v.term, dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0)].where((x) => x.isNotEmpty).join(' · '),
        lines: lines,
        chips: chips,
        closeRoom: false,
      ),
      attention: attention,
      actions: actions,
      details: [('Term', v.term), if (kind != null) ('Kept by', kept ? 'The school' : 'The app'), ('Starts', longDate((e['starts'] as int?) ?? 0)), ('Ends', longDate((e['ends'] as int?) ?? 0))],
      children: [
        if (v.mine.isNotEmpty) _YourSubjects(exam: exam, v: v, open: status >= 2, canChangeMax: canChangeMax),
        if (supp) SuppSection(exam: exam),
        if (blend)
          Group(
            title: type == typeYear ? 'The exam of each term' : 'Made of',
            top: 18,
            count: sources.length,
            empty: 'No exams chosen.',
            children: [
              for (final src in sources)
                Item(icon: Icons.description_outlined, title: examNameOf(db, src.exam), meta: _sourceMeta(db, src.exam), right: '${weightText(src.weight)}%', rightTint: Tint.ink, onTap: () => openExam(context, src.exam)),
            ],
          ),
        if (blend && rule != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(rule.missing == missingAll ? 'Every mark is needed.' : 'A missing mark is scaled up; at least ${rule.least}% must be there.', style: Ex.text(size: 12.5, color: kMuted))),
        if (v.grades.isNotEmpty)
          Group(
            title: 'Grades',
            top: 22,
            count: v.grades.length,
            children: [
              for (final g in v.grades)
                Item(
                  icon: Icons.school_outlined,
                  tint: g.complete ? Tint.teal : Tint.ink,
                  title: g.name,
                  meta: [plural(g.classes.length, 'class', 'classes'), plural(g.students, 'student'), if (g.mean != null) '${(g.mean! / 100).round()}% mean'].join(' · '),
                  right: g.total == 0 ? null : (g.complete ? 'All in' : '${g.done} of ${g.total}'),
                  rightTint: g.complete ? Tint.teal : (g.done > 0 ? Tint.amber : Tint.muted),
                  chevron: true,
                  onTap: () => go(context, ExamGradePage(exam: exam, grade: g.id)),
                ),
            ],
          ),
        if (built)
          Group(
            title: 'The exam',
            top: 22,
            children: [
              Item(icon: Icons.calendar_month_outlined, title: 'Exam timetable', meta: published ? 'Published to teachers and families' : 'Only the office sees it until it is published', chevron: true, onTap: () => go(context, ExamTimetablePage(exam: exam))),
              Item(icon: Icons.quiz_outlined, title: 'Question papers', meta: 'Make them from what each paper covers, check them, print them', chevron: true, onTap: () => go(context, ExamPapersPage(exam: exam))),
            ],
          ),
        DependentsCard(exam: exam),
        if (type != typeWritten) Padding(padding: const EdgeInsets.only(top: 14), child: Note(keepingWords(type, kind ?? kindKept), tint: Tint.muted)),
        if (kind != null && a.anywhere('exam_work', 'switch') && !finished) Padding(padding: const EdgeInsets.only(top: 14), child: SwitchKindRow(exam: exam)),
      ],
    );
  }

  static String _sourceMeta(dynamic db, String id) {
    final e = db.first('SELECT t.name AS term, e.type, e.status FROM exams e LEFT JOIN terms t ON t.id = e.term WHERE e.id = ?', [bytesOf(id)]) as Map<String, Object?>?;
    if (e == null) return 'No longer here';
    final t = examTypeOf(e);
    return [(e['term'] as String?) ?? '', if (t != typeWritten) typeName(t).toLowerCase(), if (((e['status'] as int?) ?? 0) >= 4) 'finished'].where((x) => x.isNotEmpty).join(' · ');
  }

  int readyFor(dynamic db, Map<String, Object?> e) => readySets(db, [e]).length;

  Future<void> _again(BuildContext context) async {
    final tt = loadExamTt(School.of(context).db, exam);
    final pick = await pickOne<Regen>(
      context,
      title: 'Make the exam timetable again',
      options: [for (final r in Regen.values) (r, regenWords(r), r == Regen.fixed ? '${plural(tt.sittings.where((x) => x.fixed).length, 'sitting')} fixed' : null)],
    );
    if (pick == null || !context.mounted) return;
    await go<void>(context, ExamGeneratePage(exam: exam, mode: pick));
  }
}

/// A thin bar: how far the results are.
class _Bar extends StatelessWidget {
  const _Bar({required this.done, required this.total});
  final int done;
  final int total;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$done of $total results in',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 6,
        child: LayoutBuilder(
          builder: (c, box) => Stack(
            children: [
              Container(color: Ex.line3),
              Container(width: box.maxWidth * (total == 0 ? 0 : (done / total).clamp(0.0, 1.0)), color: done >= total ? Ex.tealInk : Ex.ink),
            ],
          ),
        ),
      ),
    ),
  );
}

/// For a teacher: each of their subjects in the exam with what it is out of (which they may change), who last changed it, and their classes with how many results are in and
/// the way to fill them in.
class _YourSubjects extends StatelessWidget {
  const _YourSubjects({required this.exam, required this.v, required this.open, required this.canChangeMax});
  final String exam;
  final ExamView v;
  final bool open;
  final bool canChangeMax;

  String _changeWords(MySubject m) {
    final c = m.change;
    if (c == null) return '';
    return '${c.mine ? 'You' : c.who} changed it from ${c.before} to ${c.after}, ${longDate(c.at)}';
  }

  @override
  Widget build(BuildContext context) {
    return Group(
      title: 'Your subjects',
      top: 6,
      count: v.mine.length,
      children: [
        for (final m in v.mine) ...[
          Item(
            icon: Icons.menu_book_outlined,
            tint: Tint.ink,
            title: '${m.subjectName} · ${m.gradeName}',
            meta: ['Out of ${m.outOf}', if (m.change != null) _changeWords(m)].join('\n'),
            trailing: canChangeMax ? Tip(icon: Icons.edit_outlined, label: 'Change', hint: '${m.subjectName}: change what it is out of', onPressed: () => _change(context, m)) : null,
          ),
          for (final c in m.classes)
            Item(
              icon: Icons.groups_outlined,
              tint: c.total > 0 && c.done >= c.total ? Tint.teal : Tint.muted,
              title: c.name,
              meta: c.total == 0 ? 'Nobody sits it' : (c.done >= c.total ? 'All ${plural(c.total, 'result')} are in' : '${c.done} of ${c.total} results in'),
              action: open && c.total > 0 ? 'Fill in' : null,
              primary: open && c.total > 0 && c.done < c.total,
              onAction: () => go(context, FillResultsPage(exam: exam, stream: c.stream, paper: m.papers.first.id, view: 1)),
            ),
        ],
      ],
    );
  }

  Future<void> _change(BuildContext context, MySubject m) async {
    final next = await sheet<Map<String, int>>(context, title: '${m.subjectName} · ${m.gradeName}', builder: (c) => _MostMarks(sub: m));
    if (next == null || !context.mounted) return;
    await changeMostMarks(context, m, next);
  }
}

class _MostMarks extends StatefulWidget {
  const _MostMarks({required this.sub});
  final MySubject sub;
  @override
  State<_MostMarks> createState() => _MostMarksState();
}

class _MostMarksState extends State<_MostMarks> {
  late final _c = {for (final p in widget.sub.papers) p.id: TextEditingController(text: '${p.marks}')};
  String? _error;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = School.of(context).db;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('What the paper is out of. Results already in stay as they are, and the means follow. The others who teach it see that you changed it.', style: Ex.text(size: 13.5, color: kMuted)),
        const SizedBox(height: 14),
        for (final p in widget.sub.papers)
          Field(
            label: widget.sub.papers.length > 1 ? 'Out of · ${p.name.isEmpty ? 'Paper' : p.name}' : 'Out of',
            child: ExTextField(controller: _c[p.id], keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)], decoration: const InputDecoration(hintText: '100'), onChanged: (_) => setState(() => _error = null)),
          ),
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
        const SizedBox(height: 6),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () {
            final out = <String, int>{};
            for (final p in widget.sub.papers) {
              final n = int.tryParse(_c[p.id]!.text.trim());
              if (n == null || n < 1 || n > 10000) return setState(() => _error = 'Type a number from 1 to 10000.');
              final top = (db.value('SELECT max(score) FROM results WHERE item = ?', [bytesOf(p.id)]) as int?) ?? 0;
              if (n < top) {
                final above = db.count('SELECT count(*) FROM results WHERE item = ? AND score > ?', [bytesOf(p.id), n]);
                return setState(() => _error = '${plural(above, 'mark')} ${above == 1 ? 'is' : 'are'} above $n already: change ${above == 1 ? 'it' : 'them'} first.');
              }
              out[p.id] = n;
            }
            Navigator.of(context).pop(out);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

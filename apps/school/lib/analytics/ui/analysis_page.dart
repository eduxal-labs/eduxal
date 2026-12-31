// The page "Analysis" of an exam: on top the few things that matter, then the parts to go through. Opened from an exam, a grade, a class, a
// subject or a child. What shows follows what the person may see; nothing here asks the network.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../exams/types_data.dart' show typeName;
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import '../load.dart';
import '../rights.dart';
import 'env.dart';
import 'part_attention.dart';
import 'part_class.dart';
import 'part_compare.dart';
import 'part_grade.dart';
import 'part_overview.dart';
import 'part_student.dart';
import 'part_subject.dart';
import 'part_topics.dart';
import 'print.dart';

/// Opens the analysis for [exam] (the latest the person can see when null), at a grade, class, subject or student.
Future<void> openAnalysis(BuildContext context, {String? exam, String? grade, String? cls, String? subject, String? student, PageTab tab = PageTab.overview}) =>
    go<void>(context, AnalysisPage(exam: exam, grade: grade, cls: cls, subject: subject, student: student, tab: tab));

class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key, this.exam, this.grade, this.cls, this.subject, this.student, this.tab = PageTab.overview});
  final String? exam, grade, cls, subject, student;
  final PageTab tab;
  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  Ctx? _ctx;
  Sel _sel = const Sel();
  late PageTab _tab = widget.tab;
  StreamSubscription<Set<String>>? _sub;
  Analytics? _an;
  bool _started = false;
  Object? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final s = School.of(context);
    _an = Analytics.of(s.db);
    _sub = s.db.changes.listen((t) {
      if (t.any(analysisTables.contains) && mounted) _load();
    });
    _load(first: true);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    final s = School.of(context);
    final an = _an!;
    try {
      await an.datasetLater();
      if (!mounted) return;
      final ds = an.dataset;
      final reach = an.keep('reach|${s.me}|${identityHashCode(s.access)}', () => reachOf(s.access, ds));
      final ctx = Ctx(s, an, reach);
      setState(() {
        _ctx = ctx;
        _error = null;
        if (first) {
          _sel = ctx.start(exam: widget.exam, grade: widget.grade, cls: widget.cls, subject: widget.subject, student: widget.student);
          if (widget.student != null && widget.tab == PageTab.overview) _tab = PageTab.student;
        } else {
          // keep the choice while it is still there
          final ex = ctx.exams;
          if (_sel.exam == null || ex.every((e) => e.id != _sel.exam)) _sel = ctx.start();
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
      rethrow;
    }
  }

  void _update(Sel Function(Sel) f, {PageTab? tab}) => setState(() {
    _sel = f(_sel);
    if (tab != null) _tab = tab;
  });

  @override
  Widget build(BuildContext context) {
    final c = _ctx;
    if (c == null) {
      return DrillPage(title: 'Analysis', children: [_error == null ? const _Loading() : Note('The analysis could not be made: $_error', tint: Tint.red)]);
    }
    if (!c.reach.any) {
      return const DrillPage(title: 'Analysis', children: [Note('You may not see the marks of any exam.', tint: Tint.muted)]);
    }
    final exam = _sel.exam == null ? null : c.ds.exam(_sel.exam!);
    final env = Env(c, _sel, _update, _tab);
    final tabs = availableTabs(c, _sel);
    final tab = tabs.contains(_tab) ? _tab : tabs.first;
    final subtitle = [
      if (exam != null) exam.name,
      if (_sel.grade != null) c.name(_sel.grade),
      if (_sel.cls != null) c.name(_sel.cls),
    ].join(' · ');
    return DrillPage(
      title: 'Analysis',
      subtitle: subtitle.isEmpty ? null : subtitle,
      actions: [if (exam != null && tab != PageTab.overview) PrintButton(env: env, tab: tab)],
      children: [
        if (exam == null) _Empty(c) else ...[
          _Pickers(env: env),
          if (c.about(exam.id) case final words?) Padding(padding: const EdgeInsets.only(top: 12), child: Note(words, tint: Tint.muted)),
          const SizedBox(height: 14),
          Segments<PageTab>(items: [for (final t in tabs) (t, t.title)], value: tab, expand: false, onChanged: (t) => setState(() => _tab = t)),
          const SizedBox(height: 4),
          switch (tab) {
            PageTab.overview => OverviewPart(env),
            PageTab.grade => GradePart(env),
            PageTab.klass => ClassPart(env),
            PageTab.subject => SubjectPart(env),
            PageTab.topics => TopicsPart(env),
            PageTab.student => StudentPart(env),
            PageTab.attention => AttentionPart(env),
            PageTab.compare => ComparePart(env),
          },
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: v.track, borderRadius: BorderRadius.circular(10)));
    return Semantics(
      label: 'Making the analysis',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(double.infinity, 48),
          const SizedBox(height: 14),
          bar(double.infinity, 92),
          const SizedBox(height: 10),
          bar(double.infinity, 92),
          const SizedBox(height: 10),
          bar(220, 24),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.c);
  final Ctx c;
  @override
  Widget build(BuildContext context) => EmptyPage(
    icon: LucideIcons.chartLine,
    title: 'No exam to look at yet',
    body: c.ds.exams.isEmpty
        ? 'The analysis starts when an exam has papers and the first marks are in.'
        : 'Marks of an exam you may see show here once they are entered.',
  );
}

class _Pickers extends StatelessWidget {
  const _Pickers({required this.env});
  final Env env;
  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final exams = c.exams;
    final wide = isWide(context);
    final grades = c.grades;
    final classes = sel.grade == null ? const [] : c.classes(sel.grade!);
    final whole = sel.grade != null && (c.reach.everything || c.reach.seesGrade(sel.grade!));
    final examPick = ExSelect<String>(
      label: 'Exam',
      value: sel.exam,
      choices: [for (final e in exams) ExChoice(e.id, c.ds.examTitle(e), hint: [?c.ds.term(e.term)?.name, if (!e.written) typeName(e.type)].join(' · '))],
      onChanged: (v) => env.to((s) {
        final g = v == null ? s.grade : c.gradeFor(v, s.grade);
        return g == s.grade ? s.copy(exam: v) : s.copy(exam: v, grade: g, cls: null, subject: null, student: null);
      }),
    );
    final gradePick = ExSelect<String>(
      label: 'Grade',
      value: sel.grade,
      choices: [for (final g in grades) ExChoice(g.id, g.name)],
      onChanged: (v) => env.to((s) => s.copy(grade: v, cls: null, subject: null, student: null)),
    );
    final classPick = ExSelect<String>(
      label: 'Class',
      value: sel.cls ?? (whole ? '' : null),
      choices: [if (whole) const ExChoice('', 'All classes'), for (final k in classes) ExChoice(k.id, k.name)],
      onChanged: (v) => env.to((s) => s.copy(cls: v == null || v.isEmpty ? null : v, student: null)),
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: examPick),
          const SizedBox(width: 12),
          if (grades.length > 1) ...[Expanded(child: gradePick), const SizedBox(width: 12)],
          Expanded(child: classPick),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        examPick,
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (grades.length > 1) ...[Expanded(child: gradePick), const SizedBox(width: 10)],
            Expanded(child: classPick),
          ],
        ),
      ],
    );
  }
}

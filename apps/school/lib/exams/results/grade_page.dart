// The results of one exam for one grade: tabs All and one for each class; on each a few figures, how the grades are spread, and the merit list.
// What a person sees follows their rights (analytics/rights.dart): the head and the office see all; a class teacher their class; a subject teacher their
// subjects in their classes only, with no totals of others; students and families never see this page (they have their own).
// Every sum comes from the analysis engine (lib/analytics); this file only chooses what to show.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../analytics/cohort.dart';
import '../../analytics/dataset.dart';
import '../../analytics/engine.dart';
import '../../analytics/load.dart';
import '../../analytics/merit.dart';
import '../../analytics/rights.dart';
import '../../analytics/ui/analysis_page.dart' show openAnalysis;
import '../../analytics/ui/env.dart' show Ctx, PageTab;
import '../../ui/charts.dart' show Viz;
import '../../ui/kit.dart';
import '../../ui/logo.dart' show schoolLogoBytes;
import '../../ui/pdf_preview.dart';
import '../../ui/scope.dart';
import '../../ui/tabs_row.dart';
import '../../screens/fin_pdf.dart' as fin show saveFile;
import 'fill_link.dart';
import 'figures.dart';
import 'merit_pdf.dart';
import 'merit_table.dart';

/// The results of [exam] for [grade]. [stream] opens that class's tab; [only] shows just that class, without the other tabs (a class's own page).
/// All ids are the 24-letter hex text.
class ExamGradePage extends StatelessWidget {
  const ExamGradePage({super.key, required this.exam, required this.grade, this.stream, this.only = false});
  final String exam, grade;
  final String? stream;
  final bool only;

  @override
  Widget build(BuildContext context) => _Loader(exam: exam, grade: grade, stream: stream, only: only);
}

class _Loader extends StatefulWidget {
  const _Loader({required this.exam, required this.grade, this.stream, this.only = false});
  final String exam, grade;
  final String? stream;
  final bool only;
  @override
  State<_Loader> createState() => _LoaderState();
}

/// What is chosen on one tab of the merit list.
class _Choice {
  MeritOrder? order;
  String query = '';
  bool absent = false;
  String? band;
  bool grades = false;
  bool mean = false;
}

class _LoaderState extends State<_Loader> {
  Ctx? _c;
  Object? _error;
  StreamSubscription<Set<String>>? _sub;
  String? _tab;
  final _choices = <String, _Choice>{};
  final _search = TextEditingController();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final s = School.of(context);
    _sub = s.db.changes.listen((t) {
      if (t.any(analysisTables.contains) && mounted) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = School.of(context);
    final an = Analytics.of(s.db);
    try {
      await an.datasetLater();
      if (!mounted) return;
      final ds = an.dataset;
      final reach = an.keep('reach|${s.me}|${identityHashCode(s.access)}', () => reachOf(s.access, ds));
      setState(() {
        _c = Ctx(s, an, reach);
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// The tabs this person has: All when they see the whole grade, and a tab for each class they see something of.
  List<(String id, String name)> _tabs(Ctx c) {
    final g = c.lens.grade(widget.exam, widget.grade);
    final mine = [for (final k in c.classes(widget.grade)) if (g == null || g.classes.containsKey(k.id) || c.reach.everything || c.reach.seesClass(k.id)) k];
    if (widget.only && widget.stream != null) {
      final k = c.ds.cls(widget.stream!);
      return [(widget.stream!, k?.name ?? '')];
    }
    final all = c.reach.everything || c.reach.seesGrade(widget.grade);
    return [if (all && mine.length != 1) ('all', 'All'), for (final k in mine) (k.id, k.name)];
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) {
      return DrillPage(title: 'Results', children: [_error == null ? const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: ExSpinner())) : Note('The results could not be made: $_error', tint: Tint.red)]);
    }
    final exam = c.ds.exam(widget.exam);
    final grade = c.ds.grade(widget.grade);
    final title = exam == null ? 'Results' : c.ds.examTitle(exam);
    final klass = widget.only && widget.stream != null ? c.ds.cls(widget.stream!) : null;
    final subtitle = grade == null ? null : (klass == null ? grade.name : '${grade.name} · ${klass.name}');
    if (exam == null || grade == null) {
      return DrillPage(title: title, named: true, subtitle: subtitle, children: const [Note('This exam or grade is no longer here.', tint: Tint.muted)]);
    }
    if (!c.reach.staff) {
      return DrillPage(title: title, named: true, subtitle: subtitle, children: const [Note('The results of a whole class are for the staff who teach it. Families see the report card of their child.', tint: Tint.muted)]);
    }
    final g = c.lens.grade(widget.exam, widget.grade);
    final tabs = _tabs(c);
    if (g == null || tabs.isEmpty) {
      return DrillPage(
        title: title,
        named: true,
        subtitle: subtitle,
        children: [Note(tabs.isEmpty && g != null ? 'You may not see the results of this grade.' : 'This grade does not take part in this exam.', tint: Tint.muted)],
      );
    }
    final want = _tab ?? (widget.stream != null && tabs.any((t) => t.$1 == widget.stream) ? widget.stream! : tabs.first.$1);
    final at = tabs.any((t) => t.$1 == want) ? want : tabs.first.$1;
    final body = _Tab(key: ValueKey('tab-$at'), c: c, g: g, exam: exam, tab: at, choice: _choices.putIfAbsent(at, _Choice.new), onChanged: () => setState(() {}), search: _search);
    // the print and file buttons belong to the page: they make what the open tab shows
    final job = _Job(c, g, exam, at, _choices.putIfAbsent(at, _Choice.new));
    return DrillPage(
      title: title,
      named: true,
      subtitle: subtitle,
      actions: [
        if (job.ready) Tip(icon: LucideIcons.printer, label: 'Print or save as PDF', onPressed: () => job.print(context)),
        if (job.ready) ...[const SizedBox(width: 6), Tip(icon: LucideIcons.fileSpreadsheet, label: 'Save as a spreadsheet file', onPressed: () => job.file(context))],
      ],
      children: [
        if (tabs.length > 1) ...[
          TabsRow(
            tabs: Segments<String>(
              items: [for (final t in tabs) (t.$1, t.$2)],
              value: at,
              height: isWide(context) ? 36 : 44,
              expand: false,
              onChanged: (t) => setState(() {
                _tab = t;
                _search.clear();
              }),
            ),
          ),
          const SizedBox(height: 14),
        ],
        body,
        const SizedBox(height: 24),
      ],
    );
  }
}

/// What the open tab makes for print and for a file.
class _Job {
  _Job(this.c, this.g, this.exam, this.tab, this.choice)
    : cls = tab == 'all' ? null : tab,
      list = _listOf(c, g, tab == 'all' ? null : tab);
  final Ctx c;
  final GradeResult g;
  final AExam exam;
  final String tab;
  final _Choice choice;
  final String? cls;
  final MeritList? list;
  bool get ready => list != null && list!.hasMarks;

  MeritView get view => list!.view(choice.order ?? list!.start);

  Future<void> print(BuildContext context) async {
    final l = list!;
    final logo = await schoolLogoBytes(c.s.id).catchError((_) => null);
    if (!context.mounted) return;
    final co = cohortOf(g, cls: cls);
    final name = cls == null ? g.grade.name : '${g.grade.name} ${c.ds.cls(cls!)?.name ?? ''}';
    String safe(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final p = MeritPrint(school: c.s.name, logo: logo, exam: c.ds.examTitle(exam), grade: g.grade.name, cls: cls == null ? null : c.ds.cls(cls!)?.name, list: l, view: view, cohort: co, grades: choice.grades, mean: choice.mean);
    await openPdfPreview(context, title: 'Merit list', file: '${safe('$name ${c.ds.examTitle(exam)} merit list')}.pdf', make: () => meritPdf(p));
  }

  Future<void> file(BuildContext context) {
    final name = cls == null ? g.grade.name : '${g.grade.name} ${c.ds.cls(cls!)?.name ?? ''}';
    return fin.saveFile(
      context,
      title: 'Save the merit list',
      name: '$name ${c.ds.examTitle(exam)} merit list.xlsx',
      bytes: meritFile(list!, view, classes: cls == null),
      extensions: const ['xlsx'],
      said: 'Merit list saved.',
    );
  }
}

/// The merit list of a tab: the whole grade, or one class, with what the person may see of it.
MeritList? _listOf(Ctx c, GradeResult g, String? cls) {
  final r = c.reach;
  if (cls == null) {
    if (!(r.everything || r.seesGrade(g.grade.id))) return null;
    return meritList(c.ds, g);
  }
  if (r.everything || r.seesClass(cls)) return meritList(c.ds, g, cls: cls);
  final subs = r.subjectsIn[cls];
  if (subs == null || subs.isEmpty) return null;
  return meritList(c.ds, g, cls: cls, subjects: subs, whole: false);
}

class _Tab extends StatelessWidget {
  const _Tab({super.key, required this.c, required this.g, required this.exam, required this.tab, required this.choice, required this.onChanged, required this.search});
  final Ctx c;
  final GradeResult g;
  final AExam exam;
  final String tab;
  final _Choice choice;
  final VoidCallback onChanged;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final cls = tab == 'all' ? null : tab;
    final list = _listOf(c, g, cls);
    final v = Viz.of(context);
    final co = cohortOf(g, cls: cls);
    final whole = list?.whole ?? false;
    if (list == null) return const Note('You may not see these results.', tint: Tint.muted);
    final prog = progressOf(c.ds, g, cls: cls);
    if (!list.hasMarks && co.sat == 0) return _Empty(c: c, exam: exam, g: g, cls: cls, entered: prog.entered, expected: prog.expected);
    final view = list.view(choice.order ?? list.start, query: choice.query, absentOnly: choice.absent, band: choice.band);
    final mean = choice.mean || (whole && !list.comparable);
    final name = cls == null ? g.grade.name : (c.ds.cls(cls)?.name ?? '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (whole) ...[
          FigureStrip(ds: c.ds, cohort: co, best: bestOf(list), list: list),
          SpreadBlock(ds: c.ds, cohort: co),
          if (cls == null) ClassesBlock(ds: c.ds, lines: classLines(c.ds, g), ranks: g.scale.ranks),
        ] else
          SubjectLinesBlock(lines: subjectLines(c.ds, co, c.reach.subjectsIn[cls] ?? const {}), whole: false),
        if (prog.entered < prog.expected)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Note('${prog.expected - prog.entered} of ${prog.expected} marks are not entered yet. Those students are shown with a dash.', tint: Tint.amber),
          ),
        if (whole)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => openAnalysis(context, exam: exam.id, grade: g.grade.id, cls: cls, tab: cls == null ? PageTab.grade : PageTab.klass),
                icon: const Icon(LucideIcons.chartLine, size: 18),
                label: const Text('More analysis'),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 26, bottom: 10),
          child: Text('Merit list', style: Ex.heading(size: 17, color: v.ink)),
        ),
        _Controls(list: list, view: view, choice: choice, search: search, onChanged: onChanged),
        const SizedBox(height: 10),
        MeritTable(
          list: list,
          view: view,
          grades: choice.grades,
          mean: mean,
          classes: cls == null,
          onOrder: (o) {
            choice.order = o;
            onChanged();
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            '${view.said}${view.filtered ? ' Showing ${view.lines.length} of ${view.all} students; positions are those of the whole list.' : ''}',
            style: Ex.text(size: 13, color: v.muted, height: 1.4),
          ),
        ),
        if (list.totalNote != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(list.totalNote!, style: Ex.text(size: 13, color: v.muted, height: 1.4))),
        _Legend(list: list, name: name),
      ],
    );
  }
}

/// The search, the order, and what to show and filter.
class _Controls extends StatelessWidget {
  const _Controls({required this.list, required this.view, required this.choice, required this.search, required this.onChanged});
  final MeritList list;
  final MeritView view;
  final _Choice choice;
  final TextEditingController search;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final grades = list.grades;
    final order = ExSelect<MeritOrder>(
      label: 'Order by',
      choices: [for (final o in list.orders) ExChoice(o.$1, o.$2)],
      value: view.order,
      onChanged: (o) {
        if (o == null) return;
        choice.order = o;
        onChanged();
      },
    );
    final searchBox = ExSearchField(
      controller: search,
      hint: 'Search name or number',
      onChanged: (t) {
        choice.query = t;
        onChanged();
      },
    );
    final chips = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        _Pick('Grades', selected: choice.grades, onTap: () {
          choice.grades = !choice.grades;
          onChanged();
        }),
        if (list.whole)
          _Pick('Mean', selected: choice.mean || !list.comparable, onTap: list.comparable
              ? () {
                  choice.mean = !choice.mean;
                  onChanged();
                }
              : () {}),
        _Pick('Absent', selected: choice.absent, onTap: () {
          choice.absent = !choice.absent;
          onChanged();
        }),
      ],
    );
    final band = grades.isEmpty
        ? null
        : ExSelect<String>(
            label: 'Grade',
            choices: [for (final g in grades) ExChoice(g, g)],
            value: choice.band,
            clearLabel: 'All grades',
            onChanged: (b) {
              choice.band = b;
              onChanged();
            },
          );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(flex: 3, child: searchBox),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: order),
                  if (band != null) ...[const SizedBox(width: 12), Expanded(flex: 2, child: band)],
                ],
              ),
              const SizedBox(height: 8),
              chips,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            searchBox,
            const SizedBox(height: 8),
            order,
            if (band != null) ...[const SizedBox(height: 8), band],
            const SizedBox(height: 8),
            chips,
          ],
        );
      },
    );
  }
}

/// The subject codes, and what the marks in the list mean.
class _Legend extends StatefulWidget {
  const _Legend({required this.list, required this.name});
  final MeritList list;
  final String name;
  @override
  State<_Legend> createState() => _LegendState();
}

class _LegendState extends State<_Legend> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final l = widget.list;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: v.muted),
                    const SizedBox(width: 6),
                    Flexible(child: Text('What the codes and marks mean', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: v.muted))),
                  ],
                ),
              ),
            ),
          ),
          if (_open) ...[
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (final c in l.cols) Text.rich(TextSpan(style: Ex.text(size: 13, color: v.muted), children: [TextSpan(text: c.code, style: Ex.text(size: 13, weight: FontWeight.w700, color: v.ink)), TextSpan(text: '  ${c.name}${c.percent ? '' : ', out of ${c.outOf}'}')])),
              ],
            ),
            const SizedBox(height: 8),
            Text('AB is absent. A dash is a mark that is not entered yet, never 0. A star means one paper of the subject has no mark yet. An empty place means the student does not take the subject.', style: Ex.text(size: 13, color: v.muted, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

/// No marks yet: says what is missing and leads to filling in.
class _Empty extends StatelessWidget {
  const _Empty({required this.c, required this.exam, required this.g, required this.cls, required this.entered, required this.expected});
  final Ctx c;
  final AExam exam;
  final GradeResult g;
  final String? cls;
  final int entered, expected;

  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    final who = cls == null ? g.grade.name : (c.ds.cls(cls!)?.name ?? '');
    final may = mayFillResults(c.s);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: v.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: v.grid)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.clipboardList, size: 26, color: v.muted),
            const SizedBox(height: 10),
            Text('No marks yet for $who', style: Ex.heading(size: 17, color: v.ink)),
            const SizedBox(height: 4),
            Text(
              expected == 0 ? 'No paper is set for $who in this exam, so there is nothing to fill in.' : '$entered of $expected marks are entered. The merit list appears as soon as the first marks are in.',
              style: Ex.text(size: 14, color: v.muted, height: 1.45),
            ),
            if (expected > 0) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: () => openFilling(context, exam: exam.id, grade: g.grade.id, stream: cls),
                    child: const Text('Fill in the results'),
                  ),
                  if (may)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                      onPressed: () => fillResults(context, exam: exam.id, grade: g.grade.id, stream: cls),
                      child: const Text('Fill with test marks'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A choice that is on or off, at least 44 tall, as wide as its word.
class _Pick extends StatelessWidget {
  const _Pick(this.label, {required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: selected ? v.ink : v.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: selected ? v.ink : v.grid)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Text(label, style: Ex.text(size: 14, weight: FontWeight.w600, color: selected ? v.surface : v.ink))]),
        ),
      ),
    );
  }
}

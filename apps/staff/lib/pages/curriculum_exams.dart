// Exam papers and grading scales (Geek, Dec 26 2026; layout agreed with the web in design/exam-settings.md,
// API design/exams-api.md). Papers belong to a subject (so to one grade), are optional (none = one undivided
// exam) and may apply only from a term. Grading scales belong to a curriculum; a subject may have its own.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../session.dart';
import 'staff_shared.dart' show FieldLabel, FormFrame, Hint, SheetForm, showSheet;

/// Hundredths of a percent as people write it: 8000 -> "80", 7999 -> "79.99".
String pct(int h) {
  if (h % 100 == 0) return '${h ~/ 100}';
  return (h / 100).toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
}

/// "79.99" -> 7999; null when it is not a number.
int? hundredths(String? t) {
  final v = double.tryParse((t ?? '').replaceAll('%', '').replaceAll(',', '.').trim());
  return v == null ? null : (v * 100).round();
}

String paperLine(Json f) => ['${n(f.i('marks'))} marks', '${f.i('weight')}%', if (f.n('term') != null) 'from term ${f.i('term')}'].join(' · ');

/// The "From term" choices (web: All year, Term 1, Term 2, Term 3).
const termOptions = [('', 'All year'), ('1', 'Term 1'), ('2', 'Term 2'), ('3', 'Term 3')];

/// Each starting term is checked on its own (papers from term 3 replace the all-year ones then): the lines that
/// don't make 100%, or null when every term does.
List<String>? weightProblems(List<Json> active) {
  final by = <int?, int>{};
  for (final f in active) {
    by[f.n('term')?.toInt()] = (by[f.n('term')?.toInt()] ?? 0) + f.i('weight');
  }
  final bad = [
    for (final e in by.entries.toList()..sort((a, b) => (a.key ?? 0).compareTo(b.key ?? 0)))
      if (e.value != 100) 'Weights add up to ${e.value}%${e.key == null ? '' : ' from term ${e.key}'}; they should make 100%',
  ];
  return bad.isEmpty ? null : bad;
}

String bandLine(Json b) => '${pct(b.i('min'))}–${pct(b.i('max'))} · ${b.i('points')} point${b.i('points') == 1 ? '' : 's'}';

// ---------------------------------------------------------------- papers

/// The subject's Papers tab: one row per paper, + adds (from the page's FAB through [SubjectPapersState.add]).
class SubjectPapers extends StatefulWidget {
  const SubjectPapers({super.key, required this.subject, required this.chain, this.onCount, this.shown = true});
  final String subject;
  final List<Place> chain;
  final ValueChanged<int>? onCount;

  /// False while its tab is hidden: an empty state's add button would otherwise hide the page's FAB.
  final bool shown;
  @override
  State<SubjectPapers> createState() => SubjectPapersState();
}

class SubjectPapersState extends State<SubjectPapers> {
  List<Json>? _rows;
  Object? _error;

  bool _may(String a) => session.can('formats', a, widget.chain);
  bool get canAdd => _may('add');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SubjectPapers oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(oldWidget);
    if (old.subject != widget.subject) {
      setState(() => (_rows = null, _error = null));
      _load();
    }
  }

  void reload() => _load();

  Future<void> _load() async {
    final subject = widget.subject;
    try {
      final r = await api.formats(subject);
      if (!mounted || subject != widget.subject) return;
      final rows = listOf(r['items'])..sort((a, b) => a.i('position').compareTo(b.i('position')));
      setState(() {
        _rows = rows;
        _error = null;
      });
      widget.onCount?.call(rows.where((f) => f.i('status') == 0).length);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<FieldSpec> _fields([Json? f]) => [
    FieldSpec('code', 'Code', required: true, max: 10, placeholder: 'P1', value: f?.str('code') ?? ''),
    FieldSpec('name', 'Name', required: true, max: 80, placeholder: 'Insha', value: f?.str('name') ?? ''),
    FieldSpec(
      'marks',
      'Marks',
      type: FieldType.number,
      required: true,
      placeholder: '100',
      value: f == null ? '' : '${f.i('marks')}',
      hint: 'What the paper is marked out of.',
    ),
    FieldSpec(
      'weight',
      'Weight %',
      type: FieldType.number,
      required: true,
      placeholder: '50',
      value: f == null ? '' : '${f.i('weight')}',
      hint: 'Its share of the subject total.',
    ),
    FieldSpec(
      'term',
      'From term',
      type: FieldType.select,
      options: termOptions,
      value: f?.n('term') == null ? '' : '${f!.i('term')}',
      hint: 'Form 2 papers might start only in term 3.',
    ),
  ];

  Json _body(Values v, {bool edit = false}) {
    final term = int.tryParse(v.text('term') ?? '');
    return {
      'code': v.text('code'),
      'name': v.text('name'),
      'marks': int.tryParse(v.text('marks') ?? '') ?? v.text('marks'),
      'weight': int.tryParse(v.text('weight') ?? '') ?? v.text('weight'),
      if (term != null) 'term': term else if (edit) 'term': null,
    };
  }

  Future<void> add() => openForm(
    context,
    title: 'Add a paper',
    submit: 'Add',
    fields: _fields(),
    onSubmit: (v) async {
      await api.addFormat(widget.subject, _body(v));
      toast('Paper added');
      _load();
    },
  );

  Future<void> _edit(Json f) => openForm(
    context,
    title: 'Edit ${f.str('code')}',
    submit: 'Save',
    fields: _fields(f),
    onSubmit: (v) async {
      await api.updateFormat(f.str('id'), _body(v, edit: true));
      toast('Saved');
      _load();
    },
  );

  Future<void> _patch(Json f, Json b, String done) async {
    try {
      await api.updateFormat(f.str('id'), b);
      toast(done);
      _load();
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _delete(Json f) => confirmAction(
    context,
    title: 'Delete ${f.str('code')} · ${f.str('name')}?',
    body: 'If schools already use it, it is retired instead so their marks stay.',
    action: 'Delete',
    run: () async {
      try {
        await api.deleteFormat(f.str('id'));
        toast('Paper deleted');
      } on ApiError catch (e) {
        if (e.code != 'in_use' || !_may('retire')) rethrow;
        await api.updateFormat(f.str('id'), {'status': 1});
        toast('Schools use it, so it was retired');
      }
      _load();
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorState(error: _error, retry: _load);
    final rows = _rows;
    if (rows == null) return const Skeleton(rows: 3, height: 56);
    final active = rows.where((f) => f.i('status') == 0).toList();
    final retired = rows.where((f) => f.i('status') != 0).toList();
    if (rows.isEmpty) {
      return EmptyState(
        icon: LucideIcons.fileText,
        title: 'One exam, not split into papers',
        body: 'Add papers when this subject is examined in parts, such as P1 and P2.',
        action: canAdd && widget.shown ? Tip(icon: LucideIcons.filePlus, label: 'Add', hint: 'Add a paper', primary: true, onPressed: add) : null,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (active.isNotEmpty) ...[
          Caps('Papers · ${active.length}'),
          Group(children: [for (final (i, f) in active.indexed) _row(f, i, active)]),
          for (final line in weightProblems(active) ?? const ['Weights add up to 100%'])
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              child: Text(line, style: Ex.text(size: 13, color: weightProblems(active) == null ? Ex.muted : Ex.amberInk)),
            ),
        ] else
          const Hint('Every paper is retired, so the subject is one undivided exam.'),
        if (retired.isNotEmpty) ...[
          const SizedBox(height: 18),
          Caps('Retired · ${retired.length}'),
          Group(children: [for (final f in retired) _row(f, -1, retired)]),
        ],
      ],
    );
  }

  Widget _row(Json f, int i, List<Json> list) {
    final live = f.i('status') == 0;
    final tips = [
      if (_may('edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(f)),
      if (live && _may('edit') && i > 0)
        Tip(icon: LucideIcons.arrowUp, label: 'Up', onPressed: () => _patch(f, {'position': list[i - 1].i('position')}, 'Moved up')),
      if (live && _may('edit') && i >= 0 && i < list.length - 1)
        Tip(icon: LucideIcons.arrowDown, label: 'Down', onPressed: () => _patch(f, {'position': list[i + 1].i('position')}, 'Moved down')),
      if (live && _may('retire')) Tip(icon: LucideIcons.archive, label: 'Retire', onPressed: () => _patch(f, {'status': 1}, '${f.str('code')} retired')),
      if (!live && _may('retire')) Tip(icon: Icons.refresh, label: 'Restore', onPressed: () => _patch(f, {'status': 0}, '${f.str('code')} restored')),
      if (_may('delete')) Tip(icon: LucideIcons.trash2, label: 'Delete', danger: true, onPressed: () => _delete(f)),
    ];
    return LineTile(
      title: Text('${f.str('code')} · ${f.str('name')}', style: live ? null : Ex.text(color: Ex.muted)),
      subtitle: Text(paperLine(f)),
      trailing: tips.isEmpty ? null : MoreTips(tips: tips, small: true),
      onTap: _may('edit') ? () => _edit(f) : null,
    );
  }
}

// ---------------------------------------------------------------- grading

/// A Grading tab: the curriculum's scale, or the scale a subject uses (the curriculum's, or its own).
class GradingScale extends StatefulWidget {
  const GradingScale({super.key, required this.level, required this.id, required this.chain, this.onCount, this.shown = true});

  /// 'curriculums' or 'subjects'.
  final String level;
  final String id;
  final List<Place> chain;
  final ValueChanged<int>? onCount;

  /// False while its tab is hidden: an empty state's add button would otherwise hide the page's FAB.
  final bool shown;
  @override
  State<GradingScale> createState() => GradingScaleState();
}

class GradingScaleState extends State<GradingScale> {
  Json? _data;
  Object? _error;

  bool get _subject => widget.level == 'subjects';
  bool get _own => !_subject || _data?['own'] == true;
  bool _may(String a) => session.can('bands', a, widget.chain);

  /// The FAB adds a grade only where the scale shown is editable here.
  bool get canAdd => _data != null && _own && _may('add');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant GradingScale oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(oldWidget);
    if (old.id != widget.id || old.level != widget.level) {
      setState(() => (_data = null, _error = null));
      _load();
    }
  }

  void reload() => _load();

  Future<void> _load() async {
    final id = widget.id;
    try {
      final r = await api.bands(widget.level, id);
      if (!mounted || id != widget.id) return;
      setState(() => (_data = r, _error = null));
      widget.onCount?.call(listOf(r['items']).length);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// The grades of the scale shown, best first, with the swatch each one is shown in (the chosen one, or the one its place suggests).
  List<int> get _swatches {
    final rows = listOf(_data?['items']);
    return gradeSwatches([for (final r in rows) r.str('label')], [for (final r in rows) r.n('colour')]);
  }

  List<FieldSpec> _fields([Json? b]) => [
    FieldSpec('label', 'Label', required: true, max: 20, placeholder: 'A-', value: b?.str('label') ?? ''),
    FieldSpec('min', 'From %', required: true, placeholder: '75', value: b == null ? '' : pct(b.i('min'))),
    FieldSpec('max', 'To %', required: true, placeholder: '79.99', value: b == null ? '' : pct(b.i('max'))),
    FieldSpec(
      'points',
      'Points',
      type: FieldType.number,
      required: true,
      placeholder: '11',
      value: b == null ? '' : '${b.i('points')}',
      hint: 'Used for mean grades.',
    ),
    FieldSpec(
      'colour',
      'Colour',
      value: b?.n('colour')?.toString(),
      custom: (context, value, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Colour'),
          SwatchGrid(value: int.tryParse(value ?? ''), onPicked: (i) => onChanged('$i')),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Hint(value == null ? 'Not chosen: the colour comes from the grade\'s place in the scale.' : 'Schools and reports show this grade in this colour.')),
              if (value != null) TextButton(onPressed: () => onChanged(null), child: const Text('No colour')),
            ],
          ),
        ],
      ),
    ),
  ];

  Json _body(Values v) {
    final lo = hundredths(v.text('min')), hi = hundredths(v.text('max')), pts = int.tryParse(v.text('points') ?? '');
    if (lo == null || hi == null) throw 'From and To are percentages, such as 75 and 79.99.';
    if (pts == null) throw 'Points is a whole number.';
    // Left empty the colour is cleared (null); a grade never asked to have one is not given one.
    return {'label': v.text('label'), 'min': lo, 'max': hi, 'points': pts, 'colour': int.tryParse(v.text('colour') ?? '')};
  }

  Future<void> add() => openForm(
    context,
    title: 'Add a grade',
    submit: 'Add',
    fields: _fields(),
    onSubmit: (v) async {
      final rows = listOf(_data?['items']);
      final b = _body(v);
      if (b['colour'] == null) b.remove('colour');
      // Best first: it goes above the first grade with a lower top score.
      final at = rows.indexWhere((r) => r.i('max') < (b['max'] as int));
      await api.addBand(widget.level, widget.id, {...b, if (at >= 0) 'position': rows[at].i('position')});
      toast('Grade added');
      _load();
    },
  );

  Future<void> _edit(Json b) => openForm(
    context,
    title: 'Edit ${b.str('label')}',
    submit: 'Save',
    fields: _fields(b),
    onSubmit: (v) async {
      await api.updateBand(b.str('id'), _body(v));
      toast('Saved');
      _load();
    },
  );

  Future<void> _remove(Json b) => confirmAction(
    context,
    title: 'Remove ${b.str('label')}?',
    body: 'Scores in ${bandLine(b).split(' · ').first}% get no grade until another grade covers them.',
    action: 'Remove',
    run: () async {
      await api.deleteBand(b.str('id'));
      toast('Grade removed');
      _load();
    },
  );

  /// Every grade of the scale gets the colour its place suggests (best green, worst red); colours that were chosen are replaced.
  Future<void> _suggest() {
    final rows = listOf(_data?['items']);
    final colours = suggestedGradeColours([for (final r in rows) r.str('label')]);
    return confirmAction(
      context,
      title: 'Suggested colours?',
      body: 'Every grade gets the colour its place in the scale suggests, from green for the best to red for the lowest. Colours chosen before are replaced.',
      action: 'Use them',
      danger: false,
      run: () async {
        await api.putBands(widget.level, widget.id, [
          for (final (i, r) in rows.indexed) {'label': r.str('label'), 'min': r.i('min'), 'max': r.i('max'), 'points': r.i('points'), 'colour': colours[i]},
        ]);
        toast('Colours set');
        _load();
      },
    );
  }

  /// Own scale <-> the curriculum's (Geek's subjects that grade differently).
  Future<void> _change() {
    final cur = _data?.s('curriculum_name') ?? 'the curriculum';
    return _own
        ? confirmAction(
            context,
            title: 'Use the $cur scale?',
            body: 'This subject\'s own grades are deleted and it grades like the rest of $cur.',
            action: 'Change',
            run: () async {
              await api.curriculumScale(widget.id);
              toast('Uses the $cur scale');
              _load();
            },
          )
        : confirmAction(
            context,
            title: 'Give this subject its own scale?',
            body: 'It starts as a copy of the $cur scale, which you can then edit for this subject only.',
            action: 'Change',
            danger: false,
            run: () async {
              await api.ownScale(widget.id);
              toast('Own scale ready to edit');
              _load();
            },
          );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorState(error: _error, retry: _load);
    final d = _data;
    if (d == null) return const Skeleton(rows: 4, height: 48);
    final rows = listOf(d['items']);
    final cur = d.s('curriculum_name');
    final canChange = _subject && (_own ? _may('delete') : _may('add'));
    final editable = _own;
    final swatches = _swatches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_subject)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(_own ? 'Uses its own scale' : 'Uses the ${cur ?? 'curriculum'} scale', style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                ),
                if (canChange)
                  Tip(icon: LucideIcons.arrowLeftRight, label: 'Change', hint: _own ? 'Use the curriculum scale' : 'Give it its own scale', onPressed: _change),
              ],
            ),
          ),
        if (rows.isEmpty)
          EmptyState(
            icon: LucideIcons.chartColumn,
            title: _subject && !_own ? '${cur ?? 'The curriculum'} has no grading scale yet' : 'No grading scale yet',
            body: _subject && !_own
                ? 'Set it on the curriculum\'s Grading tab, or give this subject its own scale.'
                : 'Add grades best first, such as A from 80 to 100.',
            action: editable && _may('add') && widget.shown
                ? Tip(icon: LucideIcons.plus, label: 'Add', hint: 'Add a grade', primary: true, onPressed: add)
                : null,
          )
        else ...[
          Row(
            children: [
              Expanded(child: Caps('Grades · ${rows.length}')),
              if (editable && _may('edit')) Tip(icon: LucideIcons.palette, label: 'Colours', hint: 'Suggested colours', onPressed: _suggest),
            ],
          ),
          Group(children: [for (final (i, b) in rows.indexed) _row(b, editable, swatches[i])]),
        ],
      ],
    );
  }

  Widget _row(Json b, bool editable, int swatch) {
    final tips = [
      if (editable && _may('edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(b)),
      if (editable && _may('delete')) Tip(icon: LucideIcons.trash2, label: 'Remove', danger: true, onPressed: () => _remove(b)),
    ];
    return LineTile(
      leading: ConstrainedBox(constraints: const BoxConstraints(minWidth: 56), child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: GradeChip(b.str('label'), swatchNumber: swatch))),
      title: Text(bandLine(b)),
      subtitle: b.n('colour') == null ? const Text('Colour from its place in the scale') : null,
      trailing: tips.isEmpty ? null : MoreTips(tips: tips, small: true),
      onTap: editable && _may('edit') ? () => _edit(b) : null,
    );
  }
}

// ---------------------------------------------------------------- subject form

class _PaperDraft {
  _PaperDraft([Json? f])
    : id = f?.s('id'),
      code = TextEditingController(text: f?.str('code') ?? ''),
      name = TextEditingController(text: f?.str('name') ?? ''),
      marks = TextEditingController(text: f == null ? '' : '${f.i('marks')}'),
      weight = TextEditingController(text: f == null ? '' : '${f.i('weight')}'),
      term = f?.n('term')?.toInt(),
      was = f;
  final String? id;
  final Json? was;
  final TextEditingController code, name, marks, weight;
  int? term;
  final key = UniqueKey();

  bool get empty => [code, name, marks, weight].every((c) => c.text.trim().isEmpty);

  Json body() {
    final m = int.tryParse(marks.text.trim()), w = int.tryParse(weight.text.trim());
    if (code.text.trim().isEmpty || name.text.trim().isEmpty) throw 'Each paper needs a code and a name.';
    if (m == null || w == null) throw 'Marks and weight are whole numbers.';
    return {'code': code.text.trim(), 'name': name.text.trim(), 'marks': m, 'weight': w, 'term': term};
  }

  bool changed(Json b) => was == null || b.entries.any((e) => e.value != was![e.key] && !(e.key == 'code' && '${e.value}'.toUpperCase() == was![e.key]));

  void dispose() {
    for (final c in [code, name, marks, weight]) {
      c.dispose();
    }
  }
}

/// Add or edit a subject with its papers and which grading scale it uses (agreed with the web: paper rows added in
/// place, then "Curriculum scale | Own scale"). Returns true when saved.
Future<bool?> openSubjectForm(BuildContext context, {required String grade, required String inside, Json? subject, required List<Place> chain}) =>
    showSheet<bool>(context, (c) => _SubjectSheet(grade: grade, inside: inside, subject: subject, chain: chain), maxWidth: 640);

class _SubjectSheet extends StatefulWidget {
  const _SubjectSheet({required this.grade, required this.inside, this.subject, required this.chain});
  final String grade;
  final String inside;
  final Json? subject;
  final List<Place> chain;
  @override
  State<_SubjectSheet> createState() => _SubjectSheetState();
}

class _SubjectSheetState extends State<_SubjectSheet> with SheetForm {
  late final _name = TextEditingController(text: widget.subject?.str('name') ?? '');
  final _papers = <_PaperDraft>[];
  final _gone = <_PaperDraft>[];
  bool _own = false;
  bool _wasOwn = false;

  /// The colour of the subject (a swatch, 0 to 47) that schools show it in; null: each school gives it one.
  late int? _colour = widget.subject?.n('colour');
  bool _loading = false;
  bool _dirty = false;

  bool get _edit => widget.subject != null;
  bool _may(String r, String a) => session.can(r, a, widget.chain);

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() => _dirty = true));
    if (_edit) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final id = widget.subject!.str('id');
      final r = await Future.wait([api.formats(id), api.bands('subjects', id)]);
      if (!mounted) return;
      setState(() {
        for (final f in listOf(r[0]['items']).where((f) => f.i('status') == 0).toList()..sort((a, b) => a.i('position').compareTo(b.i('position')))) {
          _papers.add(_watch(_PaperDraft(f)));
        }
        _own = _wasOwn = r[1]['own'] == true;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => (_loading = false, error = errorText(e)));
    }
  }

  _PaperDraft _watch(_PaperDraft p) {
    for (final c in [p.code, p.name, p.marks, p.weight]) {
      c.addListener(() {
        if (!_dirty) setState(() => _dirty = true);
      });
    }
    return p;
  }

  @override
  void dispose() {
    _name.dispose();
    for (final p in [..._papers, ..._gone]) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final papers = _papers.where((p) => !p.empty).toList();
    final bodies = [for (final p in papers) p.body()];
    final name = _name.text.trim();
    if (!_edit) {
      final r = await api.createNode(
        'subjects',
        (level: 'grades', id: widget.grade),
        {
          'name': name,
          if (bodies.isNotEmpty) 'formats': [for (final b in bodies) b..removeWhere((k, v) => v == null)],
          'bands': _own ? 'own' : 'curriculum',
          if (_colour != null) 'colour': _colour,
        },
      );
      toast('${r.str('name')} added');
      return;
    }
    final id = widget.subject!.str('id');
    final changes = {if (name != widget.subject!.str('name')) 'name': name, if (_colour != null && _colour != widget.subject!.n('colour')) 'colour': _colour};
    if (changes.isNotEmpty) await api.updateNode('subjects', id, changes);
    for (final p in _gone.where((p) => p.id != null)) {
      try {
        await api.deleteFormat(p.id!);
      } on ApiError catch (e) {
        if (e.code != 'in_use') rethrow;
        await api.updateFormat(p.id!, {'status': 1});
      }
    }
    // Lowered weights before raised ones, then new papers, so no step passes 100% (weights_over).
    final changed = [
      for (final (i, p) in papers.indexed)
        if (p.id != null && p.changed(bodies[i])) (p, bodies[i]),
    ]..sort((a, b) => ((a.$2['weight'] as int) - a.$1.was!.i('weight')).compareTo((b.$2['weight'] as int) - b.$1.was!.i('weight')));
    for (final (p, b) in changed) {
      await api.updateFormat(p.id!, b);
    }
    for (final (i, p) in papers.indexed) {
      if (p.id == null) await api.addFormat(id, bodies[i]..removeWhere((k, v) => v == null));
    }
    if (_own != _wasOwn) _own ? await api.ownScale(id) : await api.curriculumScale(id);
    toast('Saved');
  }

  @override
  Widget build(BuildContext context) {
    final canPapers = _edit ? _may('formats', 'edit') || _may('formats', 'add') : true;
    final canScale = _edit ? (_own ? _may('bands', 'delete') : _may('bands', 'add')) : true;
    return FormFrame(
      title: _edit ? 'Edit subject' : 'Add a subject',
      intro: _edit ? null : 'Inside ${widget.inside}.',
      busy: busy,
      error: error,
      submit: _edit ? 'Save' : 'Add',
      busyText: 'Saving…',
      dirty: _dirty,
      onSubmit: _name.text.trim().isEmpty || _loading
          ? null
          : () => run(() async {
              await _save();
              if (mounted) Navigator.of(this.context).pop(true);
            }),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Name'),
            TextField(
              controller: _name,
              maxLength: 80,
              decoration: const InputDecoration(hintText: 'Mathematics', counterText: ''),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('Colour'),
            SwatchGrid(value: _colour, onPicked: (i) => setState(() => (_colour = i, _dirty = true))),
            const Hint('Schools show the subject in this colour on timetables and lists. Without one, each school picks its own.'),
          ],
        ),
        if (_loading)
          const Skeleton(rows: 2, height: 48)
        else ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(child: FieldLabel('Papers')),
                  if (canPapers)
                    Tip(
                      icon: LucideIcons.filePlus,
                      label: 'Add',
                      hint: 'Add a paper',
                      size: 16,
                      onPressed: () => setState(() {
                        // A new row starts from the previous row's term (as the web).
                        _papers.add(_watch(_PaperDraft()..term = _papers.lastOrNull?.term));
                        _dirty = true;
                      }),
                    ),
                ],
              ),
              if (_papers.isEmpty) const Hint('None: one undivided exam. Add papers when it is examined in parts, such as P1 and P2.'),
              for (final p in _papers) _paper(p, canPapers),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Grading'),
              IgnorePointer(
                ignoring: !canScale,
                child: FilterTabs<bool>(
                  value: _own,
                  options: const [(false, 'Curriculum scale', null), (true, 'Own scale', null)],
                  onChanged: (v) => setState(() => (_own = v, _dirty = true)),
                ),
              ),
              Hint(_own ? 'Starts as a copy of the curriculum\'s grades; edit it on the subject\'s Grading tab.' : 'Grades like the rest of the curriculum.'),
            ],
          ),
        ],
      ],
    );
  }

  Widget _paper(_PaperDraft p, bool editable) {
    Widget box(TextEditingController c, String label, {String? hint, bool number = false, double? width}) {
      final f = TextField(
        controller: c,
        enabled: editable,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label, hintText: hint, isDense: true),
      );
      return width == null ? Expanded(child: f) : SizedBox(width: width, child: f);
    }

    return Container(
      key: p.key,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Ex.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    box(p.code, 'Code', hint: 'P1', width: 84),
                    const SizedBox(width: 10),
                    box(p.name, 'Name', hint: 'Insha'),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    box(p.marks, 'Marks', hint: '100', number: true),
                    const SizedBox(width: 10),
                    box(p.weight, 'Weight %', hint: '50', number: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        initialValue: p.term,
                        isDense: true,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'From term', isDense: true),
                        items: [for (final (v, l) in termOptions) DropdownMenuItem(value: v.isEmpty ? null : int.parse(v), child: Text(l))],
                        onChanged: editable ? (v) => setState(() => (p.term = v, _dirty = true)) : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (editable)
            Tip(
              icon: LucideIcons.x,
              label: 'Remove',
              hint: 'Remove this paper',
              size: 16,
              onPressed: () => setState(() {
                _papers.remove(p);
                _gone.add(p);
                _dirty = true;
              }),
            ),
        ],
      ),
    );
  }
}

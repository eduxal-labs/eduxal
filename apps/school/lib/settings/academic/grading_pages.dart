// Settings > Academics > Grading. A school may grade in its own way: a list of the grades the school has, then the subjects of one grade (each says whether the curriculum's
// grading or the school's own is used), then one subject's scale: rows of a grade and the mark it starts at, with the points each is worth. Rows are written by where each starts,
// so the scale always covers 0 to 100 with no gap and no overlap. A scale can be copied to the other subjects of the grade, and a subject can go back to the curriculum's.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../../data/db.dart';
import '../../data/grading.dart';
import '../../data/ids.dart';
import '../../proto/actions.pb.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'fields.dart';
import 'grade_colour.dart';

/// "A to E, 12 grades": what a scale is in a few words.
String scaleWords(List<ScaleBand> scale) {
  if (scale.isEmpty) return 'No grades yet';
  final n = scale.length == 1 ? '1 grade' : '${scale.length} grades';
  return scale.length == 1 ? scale.first.label : '${scale.first.label} to ${scale.last.label}, $n';
}

// ---------------------------------------------------------------------------------------------------------------------------------
// The grades the school has

class GradingPage extends StatelessWidget {
  const GradingPage({super.key});

  @override
  Widget build(BuildContext context) => SchoolWatch<({List<Map<String, Object?>> grades, int curricula})>(
    tables: const {'grades', 'subjects', 'school_bands', 'curriculums'},
    query: (db, _) => (
      grades: db.select(
        '''SELECT g.id, g.name, c.name AS curriculum,
                  (SELECT count(*) FROM subjects s WHERE s.grade = g.id) AS subjects,
                  (SELECT count(DISTINCT coalesce(hex(b.subject), '-')) FROM school_bands b WHERE b.grade = g.id AND b.retired IS NULL) AS own
           FROM grades g LEFT JOIN curriculums c ON c.id = g.curriculum ORDER BY c.name, g.position''',
      ),
      curricula: db.count('SELECT count(*) FROM curriculums'),
    ),
    builder: (context, d) => DrillPage(
      title: 'Grading',
      subtitle: 'The grade a mark gets',
      children: [
        const Hint('Each grade uses its curriculum\'s grading until the school makes its own, for a subject or for the whole grade. Reports already published keep the grades they were given.'),
        Group(
          title: 'Grades',
          count: d.grades.length,
          empty: 'The school has no grades yet.',
          children: [
            for (final g in d.grades)
              Item(
                icon: Icons.school_outlined,
                title: (g['name'] as String?) ?? '',
                tag: d.curricula > 1 ? g['curriculum'] as String? : null,
                meta: '${plural((g['subjects'] as int?) ?? 0, 'subject')}${((g['own'] as int?) ?? 0) > 0 ? ' · ${plural((g['own'] as int?) ?? 0, 'grading', 'gradings')} of the school\'s own' : ' · the curriculum\'s grading'}',
                chevron: true,
                onTap: () => go(context, GradeGradingPage(grade: hexOf(g['id']))),
              ),
          ],
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------------------------------------------------------------
// The subjects of a grade

class GradeGradingPage extends StatelessWidget {
  const GradeGradingPage({super.key, required this.grade});
  final String grade;

  @override
  Widget build(BuildContext context) => SchoolWatch<({String name, List<Map<String, Object?>> subjects, int own})>(
    tables: const {'grades', 'subjects', 'school_bands', 'bands'},
    query: (db, _) => (
      name: (db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(grade)]) as String?) ?? 'Grade',
      subjects: db.select('SELECT id, name, own FROM subjects WHERE grade = ? AND coalesce(exams, 1) = 1 ORDER BY position, name', [bytesOf(grade)]),
      own: db.count('SELECT count(*) FROM school_bands WHERE grade = ? AND retired IS NULL', [bytesOf(grade)]),
    ),
    builder: (context, d) {
      final s = School.of(context);
      List<ScaleBand> own(String? subject) => ownBands(s.db, grade, subject);
      List<ScaleBand> scale(String? subject) => scaleOf(s.db, grade, subject);
      Item row(String title, String? subject, IconData icon) {
        final mine = own(subject);
        return Item(
          icon: icon,
          title: title,
          tag: mine.isNotEmpty ? 'Own' : null,
          tagTint: Tint.teal,
          meta: '${mine.isNotEmpty ? 'The school\'s own' : 'The curriculum\'s grading'} · ${scaleWords(scale(subject))}',
          chevron: true,
          onTap: () => go(context, ScalePage(grade: grade, subject: subject)),
        );
      }

      return DrillPage(
        title: d.name,
        named: true,
        subtitle: 'Grading of its subjects',
        children: [
          Group(title: 'The whole grade', children: [row('Overall grade', null, Icons.leaderboard_outlined)]),
          Group(
            title: 'Subjects',
            count: d.subjects.length,
            empty: 'This grade has no subjects with exams.',
            children: [for (final x in d.subjects) row((x['name'] as String?) ?? '', hexOf(x['id']), Icons.menu_book_outlined)],
          ),
          if (d.own > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(style: TextButton.styleFrom(foregroundColor: Ex.redInk), onPressed: () => _resetAll(context, grade, d.name), icon: const Icon(LucideIcons.rotateCcw, size: 16), label: const Text('Use the curriculum\'s grading for all')),
              ),
            ),
        ],
      );
    },
  );
}

Future<void> _resetAll(BuildContext context, String grade, String name) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Use the curriculum\'s grading in $name?', body: 'Every grading the school made for $name is put away. Reports already published keep their grades; the others are graded again.', yes: 'Use the curriculum\'s', danger: true);
  if (!ok) return;
  s.sync.act(
    'settings',
    'grading_reset',
    SettingsGradingReset(grade: bytesOf(grade), all: true),
    what: 'Use the curriculum\'s grading for all of $name',
    local: (l) => _retire(s.db, l, grade, null, all: true),
  );
  done('$name uses the curriculum\'s grading.', offline: !s.sync.online);
}

/// The local side of retiring scales: the rows stay (reports point at them), marked as put away.
void _retire(Db db, dynamic l, String grade, String? subject, {bool all = false}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final rows = db.select(
    'SELECT id FROM school_bands WHERE grade = ? AND retired IS NULL ${all ? '' : (subject == null ? 'AND subject IS NULL' : 'AND subject = ?')}',
    [bytesOf(grade), if (!all && subject != null) bytesOf(subject)],
  );
  for (final r in rows) {
    l.put('school_bands', {'id': r['id'], 'retired': now});
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// One scale

class _Row {
  _Row(this.label, this.low, this.points, [this.colour]) : key = UniqueKey();
  final Key key;
  String label;
  int? low;
  int? points;

  /// The swatch chosen for the grade; null: it takes the colour of its place in the scale.
  int? colour;
}

class ScalePage extends StatefulWidget {
  const ScalePage({super.key, required this.grade, this.subject});
  final String grade;

  /// Null: the overall grade of the grade.
  final String? subject;
  @override
  State<ScalePage> createState() => _ScalePageState();
}

class _ScalePageState extends State<ScalePage> {
  late List<_Row> _rows;
  late String _start;
  late bool _own;
  late List<(String, int)> _labels;
  bool _ready = false;

  /// A scale to work on: its grades with the colours they have (the curriculum's colours come along when the school starts from its scale).
  List<_Row> _from(List<ScaleBand> scale) => [for (final b in scale) _Row(b.label, b.min, b.points, b.colour)];
  String _sig(List<_Row> r) => [for (final x in r) '${x.label}|${x.low}|${x.points}|${x.colour ?? ''}'].join(';');

  /// The swatch each row is shown in: the one chosen, or the one its place in the scale gives.
  List<int> get _shown => gradeSwatches([for (final r in _rows) r.label], [for (final r in _rows) r.colour]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final db = School.of(context).db;
    final scale = scaleOf(db, widget.grade, widget.subject);
    _own = scale.isNotEmpty && scale.first.own;
    _rows = _from(scale);
    _start = _sig(_rows);
    final c = db.value('SELECT curriculum FROM grades WHERE id = ?', [bytesOf(widget.grade)]);
    final have = [
      for (final r in db.select('SELECT label, max(points) AS points FROM bands WHERE curriculum = ? GROUP BY label ORDER BY max(points) DESC', [c])) ((r['label'] as String?) ?? '', (r['points'] as int?) ?? 0),
    ];
    _labels = have.isNotEmpty ? have : [for (final set in readySets) ...[for (final r in set.rows) (r.$1, r.$3)]];
  }

  String get _title {
    final db = School.of(context).db;
    return widget.subject == null ? 'Overall grade' : ((db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(widget.subject!)]) as String?) ?? 'Subject');
  }

  String get _gradeName => (School.of(context).db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(widget.grade)]) as String?) ?? '';

  /// What the rows say, for the checks and for saving; null lows (nothing typed) are what is wrong first.
  String? get _problem {
    if (_rows.any((r) => r.low == null)) return 'Write the mark each grade starts at.';
    if (_rows.any((r) => r.points == null)) return 'Give every grade its points.';
    return scaleProblem([for (final r in _rows) (label: r.label, low: r.low!, points: r.points!)]);
  }

  bool get _changed => _sig(_rows) != _start;

  /// Every grade gets the colour its place in the scale suggests, and keeps it when the scale changes later.
  void _suggestColours() => setState(() {
    final g = suggestedGradeColours([for (final r in _rows) r.label]);
    for (var i = 0; i < _rows.length; i++) {
      _rows[i].colour = g[i];
    }
  });

  void _useSet(ReadySet set) => setState(() => _rows = [for (final r in set.rows) _Row(r.$1, r.$2, r.$3)]);

  void _add() => setState(() {
    if (_rows.isEmpty) {
      _rows.add(_Row('', 0, 1));
      return;
    }
    // a new grade goes above the last one, half way between the marks around it
    final last = _rows.last, above = _rows.length > 1 ? (_rows[_rows.length - 2].low ?? 10000) : 10000;
    final low = ((above + 0) / 2 / 100).round() * 100;
    _rows.insert(_rows.length - 1, _Row('', low > 0 && low < above ? low : above ~/ 2, (last.points ?? 1) + 1));
  });

  Future<void> _save() async {
    final s = School.of(context);
    final rows = [for (final r in _rows) (label: r.label.trim(), low: r.low!, points: r.points!)];
    final items = <SettingsGrading_RowsItem>[];
    for (var i = 0; i < rows.length; i++) {
      items.add(SettingsGrading_RowsItem(label: rows[i].label, min: Int64(rows[i].low), max: Int64(i == 0 ? 10000 : rows[i - 1].low - 1), points: Int64(rows[i].points), colour: _rows[i].colour == null ? null : Int64(_rows[i].colour!)));
    }
    s.sync.act(
      'settings',
      'grading',
      SettingsGrading(grade: bytesOf(widget.grade), subject: widget.subject == null ? null : bytesOf(widget.subject!), rows: items),
      what: 'Set the grading of $_title in $_gradeName',
      local: (l) {
        _retire(s.db, l, widget.grade, widget.subject);
        final now = DateTime.now().millisecondsSinceEpoch;
        for (var i = 0; i < items.length; i++) {
          l.put('school_bands', {
            'id': newId(),
            'grade': bytesOf(widget.grade),
            'subject': widget.subject == null ? null : bytesOf(widget.subject!),
            'label': items[i].label,
            'min': items[i].min.toInt(),
            'max': items[i].max.toInt(),
            'points': items[i].points.toInt(),
            'position': i,
            'created': now,
            'retired': null,
            'colour': _rows[i].colour,
          });
        }
      },
    );
    done('Grading of $_title saved. Reports not yet published are graded again.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  Future<void> _reset() async {
    final s = School.of(context);
    final ok = await confirm(context, title: 'Use the curriculum\'s grading for $_title?', body: 'The school\'s own grading is put away. Reports already published keep their grades; the others are graded again.', yes: 'Use the curriculum\'s', danger: true);
    if (!ok || !mounted) return;
    s.sync.act(
      'settings',
      'grading_reset',
      SettingsGradingReset(grade: bytesOf(widget.grade), subject: widget.subject == null ? null : bytesOf(widget.subject!)),
      what: 'Use the curriculum\'s grading for $_title',
      local: (l) => _retire(s.db, l, widget.grade, widget.subject),
    );
    done('$_title uses the curriculum\'s grading.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  Future<void> _copy() async {
    final s = School.of(context);
    final subjects = [
      for (final r in s.db.select('SELECT id, name FROM subjects WHERE grade = ? AND coalesce(exams, 1) = 1 ORDER BY position, name', [bytesOf(widget.grade)]))
        if (hexOf(r['id']) != widget.subject) (hexOf(r['id']), (r['name'] as String?) ?? ''),
    ];
    if (subjects.isEmpty) return toast('This grade has no other subject.', bad: true);
    final chosen = <String>{};
    var all = false;
    await openSheet<bool>(
      context,
      title: 'Copy this grading to',
      action: 'Copy',
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$_title\'s grading replaces the grading of the subjects you choose.', style: Ex.text(size: 14, color: kMuted)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ExChip(label: 'All subjects of $_gradeName', selected: all, onTap: () => set(() => all = !all)),
                for (final (id, name) in subjects) ExChip(label: name, selected: all || chosen.contains(id), onTap: all ? null : () => set(() => chosen.contains(id) ? chosen.remove(id) : chosen.add(id))),
              ],
            ),
          ],
        ),
      ),
      onAction: (c) async {
        final targets = all ? [for (final x in subjects) x.$1] : chosen.toList();
        if (targets.isEmpty) return null;
        final now = DateTime.now().millisecondsSinceEpoch;
        final mine = scaleOf(s.db, widget.grade, widget.subject);
        s.sync.act(
          'settings',
          'grading_copy',
          SettingsGradingCopy(grade: bytesOf(widget.grade), subject: widget.subject == null ? null : bytesOf(widget.subject!), to: [for (final t in targets) bytesOf(t)], all: all),
          what: 'Copy the grading of $_title to ${plural(targets.length, 'subject')}',
          local: (l) {
            for (final t in targets) {
              _retire(s.db, l, widget.grade, t);
              for (var i = 0; i < mine.length; i++) {
                l.put('school_bands', {'id': newId(), 'grade': bytesOf(widget.grade), 'subject': bytesOf(t), 'label': mine[i].label, 'min': mine[i].min, 'max': mine[i].max, 'points': mine[i].points, 'position': i, 'created': now, 'retired': null, 'colour': mine[i].colour});
              }
            }
          },
        );
        done('Copied to ${plural(targets.length, 'subject')}.', offline: !s.sync.online);
        return true;
      },
    );
  }

  Future<void> _pickSet() async {
    final i = await pickOne<int>(context, title: 'Start from', options: [for (final (i, set) in readySets.indexed) (i, set.name, set.about)]);
    if (i != null) _useSet(readySets[i]);
  }

  Future<String?> _otherLabel(BuildContext context) async {
    String? out;
    await openForm(
      context,
      title: 'A grade of the school\'s own',
      submit: 'Use it',
      fields: const [FieldSpec('label', 'Grade', required: true, max: 12, placeholder: 'Distinction')],
      onSubmit: (v) async => out = v.text('label'),
    );
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    // the lowest grade always starts at 0
    if (_rows.isNotEmpty) _rows.last.low = 0;
    final problem = _problem;
    final shown = _shown;
    final bandsBar = problem == null ? [for (var i = 0; i < _rows.length; i++) (_rows[i].label, (i == 0 ? 10000 : _rows[i - 1].low! - 1) - _rows[i].low! + 1, shown[i])] : const <(String, int, int)>[];
    final saved = _own && !_changed;
    return DrillPage(
      title: _title,
      named: true,
      subtitle: 'Grading in $_gradeName',
      action: 'Save grading',
      onAction: _changed && problem == null ? _save : null,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Hint(_own
                    ? 'The school\'s own grading. Marks from 0 to 100 each get one grade; every grade starts where you say, and ends just below the one above it.'
                    : _rows.isEmpty
                        ? 'The curriculum has no grading yet. Start from a ready set, or add your own grades.'
                        : 'The curriculum\'s grading. Change a row to make the school\'s own for $_title.'),
                if (_rows.isEmpty) ...[
                  const SizedBox(height: 12),
                  for (final set in readySets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CardList([Item(icon: Icons.leaderboard_outlined, title: set.name, meta: set.about, action: 'Start', onAction: () => _useSet(set), onTap: () => _useSet(set))]),
                    ),
                ],
                if (bandsBar.isNotEmpty) ...[const SizedBox(height: 14), _ScaleBar(bandsBar)],
                const SizedBox(height: 14),
                for (var i = 0; i < _rows.length; i++)
                  _RowCard(
                    key: _rows[i].key,
                    row: _rows[i],
                    shown: shown[i],
                    above: i == 0 ? null : _rows[i - 1].low,
                    locked: i == _rows.length - 1,
                    labels: _labels,
                    more: _rows.length > 1,
                    onChanged: () => setState(() {}),
                    onRemove: () => setState(() => _rows.removeAt(i)),
                    otherLabel: _otherLabel,
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(onPressed: _add, icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Add a grade')),
                ),
                if (problem != null && _rows.isNotEmpty) Hint(problem, bad: true),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    if (_rows.isNotEmpty) TextButton.icon(onPressed: _pickSet, icon: const Icon(LucideIcons.listOrdered, size: 16), label: const Text('Start from a ready set')),
                    if (_rows.isNotEmpty) TextButton.icon(onPressed: _suggestColours, icon: const Icon(LucideIcons.palette, size: 16), label: const Text('Suggested colours')),
                    if (saved) TextButton.icon(onPressed: _copy, icon: const Icon(LucideIcons.copy, size: 16), label: const Text('Copy to other subjects')),
                    if (_own) TextButton.icon(style: TextButton.styleFrom(foregroundColor: Ex.redInk), onPressed: _reset, icon: const Icon(LucideIcons.rotateCcw, size: 16), label: const Text('Use the curriculum\'s grading')),
                  ],
                ),
                if (!s.sync.online) const Hint('You are offline. The change is saved on this device and sent when you are online.'),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ScaleBar extends StatelessWidget {
  const _ScaleBar(this.parts);

  /// label, how many marks it covers, the swatch it is shown in
  final List<(String, int, int)> parts;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'The scale: ${[for (final (l, _, _) in parts) l].join(', ')}',
    excludeSemantics: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 30,
        child: Row(
          children: [
            for (final (label, size, at) in parts)
              Expanded(
                flex: size < 1 ? 1 : size,
                child: Container(
                  margin: const EdgeInsets.only(right: 1.5),
                  alignment: Alignment.center,
                  color: swatch(at),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, style: Ex.text(size: 11.5, weight: FontWeight.w700, color: onSwatch(swatch(at)))),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _RowCard extends StatelessWidget {
  const _RowCard({super.key, required this.row, required this.shown, required this.above, required this.locked, required this.labels, required this.more, required this.onChanged, required this.onRemove, required this.otherLabel});
  final _Row row;

  /// The swatch the grade is shown in, chosen or worked out from its place.
  final int shown;

  /// Where the row above starts (this one ends just under it); null for the top row.
  final int? above;

  /// The lowest row: it starts at 0.
  final bool locked;
  final List<(String, int)> labels;
  final bool more;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final Future<String?> Function(BuildContext) otherLabel;

  @override
  Widget build(BuildContext context) {
    final lowText = locked ? '0' : (row.low == null ? '' : percentText(row.low!));
    final to = above == null ? '100' : (above! > 0 ? percentText(above! - 1) : '0');
    Widget grade() => ExSelect<String>(
      label: 'Grade',
      choices: [
        for (final (l, _) in labels) ExChoice(l, l),
        if (row.label.isNotEmpty && !labels.any((x) => x.$1 == row.label)) ExChoice(row.label, row.label),
      ],
      value: row.label.isEmpty ? null : row.label,
      hint: 'Choose',
      other: (c) async {
        final t = await otherLabel(c);
        return t == null ? null : ExChoice(t, t);
      },
      otherLabel: 'Another grade',
      onChanged: (v) {
        if (v == null) return;
        row.label = v;
        final p = labels.where((x) => x.$1 == v).firstOrNull;
        if (p != null && row.points == null) row.points = p.$2;
        onChanged();
      },
    );
    Widget from() => PercentBox(
      label: 'From',
      value: locked ? 0 : row.low,
      enabled: !locked,
      onChanged: (v) {
        row.low = v;
        onChanged();
      },
    );
    Widget points() => NumberBox(
      label: 'Points',
      value: row.points,
      max: 100,
      onChanged: (v) {
        row.points = v;
        onChanged();
      },
    );
    final says = row.low == null && !locked ? '' : 'Marks $lowText to $to get ${row.label.isEmpty ? 'this grade' : row.label}.';
    final colour = GradeColourButton(
      label: row.label,
      shown: shown,
      chosen: row.colour != null,
      onPicked: (v) {
        row.colour = v;
        onChanged();
      },
    );
    final remove = more
        ? IconButton(
            tooltip: 'Remove ${row.label.isEmpty ? 'this grade' : row.label}',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onRemove,
            icon: const Icon(LucideIcons.trash2, size: 18, color: Ex.muted),
          )
        : const SizedBox(width: 44);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
      child: LayoutBuilder(
        builder: (context, box) {
          // wide enough for the grade, its start and its points in one line; otherwise the grade above, its start and points under it
          final one = box.maxWidth >= 540;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (one)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 200, child: grade()),
                    const SizedBox(width: 10),
                    SizedBox(width: 140, child: from()),
                    const SizedBox(width: 10),
                    SizedBox(width: 110, child: points()),
                    const Spacer(),
                    colour,
                    remove,
                  ],
                )
              else ...[
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: grade()), const SizedBox(width: 2), colour, remove]),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: from()), const SizedBox(width: 10), Expanded(flex: 2, child: points())]),
                ),
              ],
              if (says.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8, right: 8), child: Text(says, style: Ex.text(size: 12.5, color: kMuted))),
            ],
          );
        },
      ),
    );
  }
}

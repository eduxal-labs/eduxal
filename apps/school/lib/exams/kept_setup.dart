// Set up an exam the school keeps the results of: its name, term and dates (they may be in the past), the grades the school has classes in, and for each
// grade its subjects with the most marks each paper can have. Sensible values are filled in; one value for all in a tap; a subject may have several papers.
// Nothing about questions, scanning or marking: this exam only holds results.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart' show withExams;
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show Field, sheet;
import '../sync/school.dart' show Local;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'kept_page.dart';

const _day = 86400000;

class _Paper {
  _Paper(this.id, this.name, this.marks, {this.old = false, this.minutes});
  String id;
  String name;
  int marks;
  int? minutes;

  /// It is in the school already (it may have results).
  bool old;
}

class _Subject {
  _Subject(this.id, this.name, this.papers);
  final String id;
  final String name;
  final List<_Paper> papers;
  bool on = true;
}

/// What a school's grade with classes offers: its subjects with the papers the curriculum has for them in this term, else one of 100 marks.
List<_Subject> _subjectsOf(Db db, String grade, int termNumber) {
  final out = <_Subject>[];
  for (final s in db.select('SELECT s.id, s.name FROM subjects s WHERE s.grade = ? AND ${withExams('s')} ORDER BY s.position, s.name', [bytesOf(grade)])) {
    final formats = db.select('SELECT id, name, marks FROM formats WHERE subject = ? AND (term IS NULL OR term <= ?) ORDER BY code, name', [s['id'], termNumber]);
    out.add(
      _Subject(
        hexOf(s['id']),
        (s['name'] as String?) ?? 'Subject',
        formats.length > 1 ? [for (final f in formats) _Paper(hexOf(newId()), (f['name'] as String?) ?? '', ((f['marks'] as int?) ?? 100).clamp(1, 10000))] : [_Paper(hexOf(newId()), '', formats.isEmpty ? 100 : ((formats.first['marks'] as int?) ?? 100).clamp(1, 10000))],
      ),
    );
  }
  return out;
}

class KeptSetupPage extends StatefulWidget {
  const KeptSetupPage({super.key, this.exam});

  /// The exam being changed; none = a new one.
  final String? exam;
  @override
  State<KeptSetupPage> createState() => _KeptSetupPageState();
}

class _KeptSetupPageState extends State<KeptSetupPage> {
  final _name = TextEditingController();
  String? _term;
  DateTime? _from;
  DateTime? _to;
  final _grades = <String>[];
  final _subjects = <String, List<_Subject>>{};
  final _removed = <String>[];
  var _ready = false;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    final db = s.db;
    final now = DateTime.now();
    final terms = db.select('SELECT id, number, starts, ends FROM terms ORDER BY starts');
    final ex = widget.exam == null ? null : db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam!)]);
    if (ex != null) {
      _name.text = (ex['name'] as String?) ?? '';
      _term = hexOf(ex['term']);
      _from = DateTime.fromMillisecondsSinceEpoch(ex['starts'] as int, isUtc: true);
      _to = DateTime.fromMillisecondsSinceEpoch(ex['ends'] as int, isUtc: true);
      final papers = examPapers(db, widget.exam!);
      for (final p in papers) {
        if (!_grades.contains(p.grade)) _grades.add(p.grade);
      }
      final termNo = _termNumber(db, _term);
      for (final g in _grades) {
        final list = _subjectsOf(db, g, termNo);
        for (final sub in list) {
          final mine = papers.where((p) => p.grade == g && p.subject == sub.id).toList();
          sub.on = mine.isNotEmpty;
          if (mine.isNotEmpty) {
            sub.papers
              ..clear()
              ..addAll([for (final p in mine) _Paper(p.id, p.name, p.marks, old: true, minutes: p.minutes)]);
          }
        }
        _subjects[g] = list;
      }
    } else {
      final today = DateTime.utc(now.year, now.month, now.day);
      _from = today;
      _to = today.add(const Duration(days: 4));
      final inTerm = terms.where((t) => (t['starts'] as int) <= now.millisecondsSinceEpoch && now.millisecondsSinceEpoch <= (t['ends'] as int)).toList();
      final pick = inTerm.isNotEmpty ? inTerm.first : (terms.isEmpty ? null : terms.last);
      _term = pick == null ? null : hexOf(pick['id']);
      for (final c in _gradesWithClasses(db)) {
        _grades.add(c.$1);
      }
      for (final g in _grades) {
        _subjects[g] = _subjectsOf(db, g, _termNumber(db, _term));
      }
    }
  }

  int _termNumber(Db db, String? term) => term == null ? 0 : ((db.value('SELECT number FROM terms WHERE id = ?', [bytesOf(term)]) as int?) ?? 0);

  List<(String, String)> _gradesWithClasses(Db db) {
    final seen = <String>{};
    final out = <(String, String)>[];
    for (final c in classesWithStudents(db)) {
      if (seen.add(c.grade)) out.add((c.grade, c.gradeName));
    }
    return out;
  }

  void _setGrades(Db db, List<String> chosen) {
    setState(() {
      for (final g in chosen) {
        _subjects.putIfAbsent(g, () => _subjectsOf(db, g, _termNumber(db, _term)));
      }
      _grades
        ..clear()
        ..addAll(chosen);
    });
  }

  Future<void> _same(String grade) async {
    final v = await _askNumber(context, title: 'The same marks for every paper of this grade', value: 100);
    if (v == null) return;
    setState(() {
      for (final sub in _subjects[grade]!) {
        for (final p in sub.papers) {
          p.marks = v;
        }
      }
    });
  }

  Future<void> _edit(String grade, _Subject sub) async {
    final done = await sheet<bool>(
      context,
      title: sub.name,
      builder: (c) => _PaperEditor(subject: sub, locked: widget.exam == null ? const {} : {for (final p in sub.papers) if (p.old && School.of(c).db.count('SELECT count(*) FROM results WHERE item = ?', [bytesOf(p.id)]) > 0) p.id}, onRemoved: _removed.add),
    );
    if (done == true) setState(() {});
  }

  Future<void> _save() async {
    final s = School.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Give the exam a name.');
    if (_term == null) return setState(() => _error = 'Choose the term. Add it in Academics if it is not there.');
    if (_from == null || _to == null || _to!.isBefore(_from!)) return setState(() => _error = 'The last day cannot come before the first day.');
    final rows = <(String, _Subject, _Paper, int)>[];
    var n = 0;
    for (final g in _grades) {
      for (final sub in _subjects[g] ?? const <_Subject>[]) {
        if (!sub.on) continue;
        for (final p in sub.papers) {
          if (p.marks < 1 || p.marks > 10000) return setState(() => _error = '${sub.name}: marks must be between 1 and 10000.');
          rows.add((g, sub, p, n++));
        }
      }
    }
    if (rows.isEmpty) return setState(() => _error = 'Choose at least one subject.');
    setState(() {
      _error = null;
      _saving = true;
    });
    final id = widget.exam == null ? newId() : bytesOf(widget.exam!);
    final starts = DateTime.utc(_from!.year, _from!.month, _from!.day).millisecondsSinceEpoch;
    final ends = DateTime.utc(_to!.year, _to!.month, _to!.day).millisecondsSinceEpoch + _day - 1;
    final now = DateTime.now().millisecondsSinceEpoch;
    final papers = [
      for (final (g, sub, p, i) in rows)
        ExamWorkPapers_PapersItem(id: bytesOf(p.id), grade: bytesOf(g), subject: bytesOf(sub.id), name: p.name.isEmpty ? null : p.name, marks: Int64(p.marks), minutes: p.minutes == null ? null : Int64(p.minutes!), position: Int64(i)),
    ];
    final gone = [for (final p in _removed) bytesOf(p)];
    void localPapers(Local l) {
      for (final (g, sub, p, i) in rows) {
        l.put('papers', {'id': bytesOf(p.id), 'exam': id, 'grade': bytesOf(g), 'subject': bytesOf(sub.id), 'marks': p.marks, 'name': p.name.isEmpty ? null : p.name, 'minutes': p.minutes, 'position': i});
      }
      for (final p in gone) {
        l.remove('papers', {'id': p});
      }
    }

    if (widget.exam == null) {
      s.sync.act(
        'exam_work',
        'start',
        ExamWorkStart(id: id, name: name, term: bytesOf(_term!), starts: Int64(starts), ends: Int64(ends), kind: Int64(kindKept)),
        what: 'Start the exam $name',
        local: (l) {
          l.put('exams', {'id': id, 'name': name, 'term': bytesOf(_term!), 'starts': starts, 'ends': ends, 'status': 3, 'staff': s.meBytes, 'created': now, 'updated': now, 'kind': kindKept});
          l.put('exam_setups', {'exam': id, 'kind': kindKept, 'step': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
        },
      );
    } else {
      s.sync.act(
        'exams',
        'edit',
        ExamsEdit(id: id, name: name, starts: Int64(starts), ends: Int64(ends)),
        what: 'Change the exam $name',
        local: (l) => l.put('exams', {'id': id, 'name': name, 'starts': starts, 'ends': ends, 'updated': now}),
      );
    }
    s.sync.act('exam_work', 'papers', ExamWorkPapers(exam: id, papers: papers, remove: gone), what: 'Set the papers of $name', local: localPapers);
    done(widget.exam == null ? '$name is ready for results.' : 'Saved.', offline: !s.sync.online);
    if (!mounted) return;
    if (widget.exam == null) {
      goReplace<void, void>(context, KeptExamPage(exam: hexOf(id)));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final db = s.db;
    final terms = db.select('SELECT id, name FROM terms ORDER BY starts');
    final grades = _gradesWithClasses(db);
    final wide = isWide(context);
    final form = <Widget>[
      const SizedBox(height: 6),
      Field(
        label: 'Name',
        child: ExTextField(controller: _name, decoration: const InputDecoration(hintText: 'For example: Mid term'), maxLength: 60, onChanged: (_) => setState(() => _error = null)),
      ),
      ExSelect<String>(
        label: 'Term',
        choices: [for (final t in terms) ExChoice(hexOf(t['id']), (t['name'] as String?) ?? 'Term')],
        value: _term,
        hint: 'Choose the term',
        onChanged: (v) => setState(() => _term = v),
      ),
      const SizedBox(height: 14),
      LayoutBuilder(
        builder: (c, box) {
          final two = box.maxWidth >= 520;
          final a = ExDateField(label: 'First day', value: _from, first: DateTime(2000), last: DateTime(2100), onChanged: (d) => setState(() => _from = DateTime.utc(d.year, d.month, d.day)));
          final b = ExDateField(label: 'Last day', value: _to, first: DateTime(2000), last: DateTime(2100), onChanged: (d) => setState(() => _to = DateTime.utc(d.year, d.month, d.day)));
          return two
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 14), Expanded(child: b)])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 14), b]);
        },
      ),
      const SizedBox(height: 4),
      Text('The days may be in the past: results of an exam already sat are kept the same way.', style: Ex.text(size: 12.5, color: kMuted)),
      const SizedBox(height: 18),
      if (grades.isEmpty)
        const Note('The school has no classes with students yet. Add classes and students first.', tint: Tint.amber, icon: Icons.warning_amber_rounded)
      else
        ExSelectMany<String>(
          label: 'Grades',
          choices: [for (final g in grades) ExChoice(g.$1, g.$2)],
          values: _grades,
          hint: 'Choose the grades',
          onChanged: (v) => _setGrades(db, [for (final g in grades) if (v.contains(g.$1)) g.$1]),
        ),
      for (final g in _grades)
        Group(
          title: grades.where((x) => x.$1 == g).map((x) => x.$2).firstOrNull ?? 'Grade',
          top: 22,
          trailing: Tip(icon: Icons.tune, label: 'Same marks', hint: 'Give every paper of this grade the same marks', onPressed: () => _same(g)),
          empty: 'This grade has no subjects.',
          children: [
            for (final sub in _subjects[g] ?? const <_Subject>[])
              Item(
                icon: sub.on ? Icons.check_box : Icons.check_box_outline_blank,
                tint: sub.on ? Tint.teal : Tint.muted,
                title: sub.name,
                meta: !sub.on ? 'Not in this exam' : (sub.papers.length == 1 && sub.papers.first.name.isEmpty ? 'Out of ${sub.papers.first.marks}' : sub.papers.map((p) => '${p.name.isEmpty ? 'Paper' : p.name} ${p.marks}').join(' · ')),
                trailing: sub.on ? Tip(icon: Icons.edit_outlined, label: 'Edit', hint: 'Marks and papers', onPressed: () => _edit(g, sub)) : null,
                onTap: () => setState(() => sub.on = !sub.on),
              ),
          ],
        ),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      if (wide) Padding(padding: const EdgeInsets.only(top: 22), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _saving ? null : _save, child: Text(widget.exam == null ? 'Create' : 'Save'))),
    ];
    return DrillPage(
      title: widget.exam == null ? 'Keep the results of an exam' : 'Set up the exam',
      subtitle: 'You set and mark it yourselves; the app keeps the results',
      action: wide ? null : (widget.exam == null ? 'Create' : 'Save'),
      onAction: _saving ? null : _save,
      children: form,
    );
  }
}

/// A number asked for in a small sheet.
Future<int?> _askNumber(BuildContext context, {required String title, int value = 100}) async {
  int? out;
  final ok = await openForm(
    context,
    title: title,
    submit: 'Use it',
    fields: [FieldSpec('n', 'Marks', type: FieldType.number, required: true, value: '$value')],
    onSubmit: (v) async {
      out = int.tryParse(v.text('n') ?? '');
      if (out == null || out! < 1 || out! > 10000) throw ApiError(0, 'bad_args', 'Marks must be between 1 and 10000.');
    },
  );
  return ok ? out : null;
}

class _PaperEditor extends StatefulWidget {
  const _PaperEditor({required this.subject, required this.locked, required this.onRemoved});
  final _Subject subject;
  final Set<String> locked;
  final void Function(String id) onRemoved;
  @override
  State<_PaperEditor> createState() => _PaperEditorState();
}

class _PaperEditorState extends State<_PaperEditor> {
  late final Map<String, TextEditingController> _marks = {for (final p in widget.subject.papers) p.id: TextEditingController(text: '${p.marks}')};
  late final Map<String, TextEditingController> _names = {for (final p in widget.subject.papers) p.id: TextEditingController(text: p.name)};

  @override
  void dispose() {
    for (final c in [..._marks.values, ..._names.values]) {
      c.dispose();
    }
    super.dispose();
  }

  void _add() {
    final n = widget.subject.papers.length + 1;
    final p = _Paper(hexOf(newId()), 'Paper $n', widget.subject.papers.isEmpty ? 100 : widget.subject.papers.last.marks);
    if (widget.subject.papers.length == 1 && widget.subject.papers.first.name.isEmpty) {
      widget.subject.papers.first.name = 'Paper 1';
      _names[widget.subject.papers.first.id]!.text = 'Paper 1';
    }
    setState(() {
      widget.subject.papers.add(p);
      _marks[p.id] = TextEditingController(text: '${p.marks}');
      _names[p.id] = TextEditingController(text: p.name);
    });
  }

  void _remove(_Paper p) {
    setState(() {
      widget.subject.papers.remove(p);
      if (p.old) widget.onRemoved(p.id);
      if (widget.subject.papers.length == 1 && widget.subject.papers.first.name.startsWith('Paper ')) {
        widget.subject.papers.first.name = '';
        _names[widget.subject.papers.first.id]!.text = '';
      }
    });
  }

  void _done() {
    for (final p in widget.subject.papers) {
      p.marks = int.tryParse(_marks[p.id]!.text.trim()) ?? p.marks;
      p.name = _names[p.id]!.text.trim();
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final papers = widget.subject.papers;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in papers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (papers.length > 1 || p.name.isNotEmpty)
                  Expanded(
                    flex: 3,
                    child: Field(label: 'Paper', child: ExTextField(controller: _names[p.id], decoration: const InputDecoration(hintText: 'Paper 1'), maxLength: 30)),
                  ),
                if (papers.length > 1 || p.name.isNotEmpty) const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Field(label: 'Out of', child: ExTextField(controller: _marks[p.id], keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: '100'), maxLength: 5)),
                ),
                if (papers.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16, left: 4),
                    child: widget.locked.contains(p.id)
                        ? const Tip(icon: Icons.lock_outline, label: 'Has marks', hint: 'It has results, so it stays', onPressed: null)
                        : Tip(icon: Icons.delete_outline, label: 'Remove', danger: true, onPressed: () => _remove(p)),
                  ),
              ],
            ),
          ),
        Align(alignment: Alignment.centerLeft, child: Tip(icon: Icons.add, label: 'Another paper', onPressed: _add)),
        const SizedBox(height: 14),
        FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _done, child: const Text('Done')),
      ],
    );
  }
}

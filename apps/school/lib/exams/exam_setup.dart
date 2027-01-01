// Setting up an exam the school sets and marks itself (and changing it later: there is no separate "Setup" page any more). Its name, term and dates (they may be in the past),
// the grades the school has classes in, and for each grade its subjects with what each paper is out of. The grades are listed closed, each with one line that says what is
// set in it; a tap opens one (and closes the one that was open) to give single subjects another mark. "All subjects out of ..." gives everything the same mark, and the same
// in each grade gives that grade's. Nothing about questions, scanning or marking: this exam only holds results.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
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
import 'exam_page.dart' show ExamPage;
import 'grade_fold.dart';

const _day = 86400000;

class SetupPaper {
  SetupPaper(this.id, this.name, this.marks, {this.old = false, this.minutes, this.format, this.top = 0, this.results = 0});
  String id;
  String name;
  int marks;
  int? minutes;
  String? format;

  /// It is in the school already (it may have results).
  bool old;

  /// The most a result of it has now: it cannot be out of fewer.
  int top;

  /// How many results it has: it stays in the exam while there are any.
  int results;
}

class SetupSubject {
  SetupSubject(this.id, this.name, this.papers);
  final String id;
  final String name;
  final List<SetupPaper> papers;
  bool on = true;

  /// More than one paper, or a paper with a name: what it is out of is edited in a sheet, not in the row.
  bool get split => papers.length > 1 || papers.first.name.isNotEmpty;
  String get outOf => papers.map((p) => p.marks).join(' + ');
}

/// What a school's grade with classes offers: its subjects, each with the papers the curriculum has for them in this term, else one of 100 marks.
List<SetupSubject> subjectsForGrade(Db db, String grade, int termNumber) {
  final out = <SetupSubject>[];
  for (final s in db.select('SELECT s.id, s.name FROM subjects s WHERE s.grade = ? AND ${withExams('s')} ORDER BY s.position, s.name', [bytesOf(grade)])) {
    final formats = db.select('SELECT id, name, marks FROM formats WHERE subject = ? AND (term IS NULL OR term <= ?) ORDER BY code, name', [s['id'], termNumber]);
    out.add(
      SetupSubject(
        hexOf(s['id']),
        (s['name'] as String?) ?? 'Subject',
        formats.length > 1 ? [for (final f in formats) SetupPaper(hexOf(newId()), (f['name'] as String?) ?? '', ((f['marks'] as int?) ?? 100).clamp(1, 10000))] : [SetupPaper(hexOf(newId()), '', formats.isEmpty ? 100 : ((formats.first['marks'] as int?) ?? 100).clamp(1, 10000))],
      ),
    );
  }
  return out;
}

/// The line a closed grade shows: how many subjects, what they are out of, and how many differ from that.
String gradeSummary(List<SetupSubject> all) {
  final on = [for (final s in all) if (s.on) s];
  if (all.isEmpty) return 'No subjects';
  if (on.isEmpty) return 'No subject chosen';
  // what most papers are out of (when two are equally many, the one that comes first in the list)
  final count = <int, int>{};
  for (final s in on) {
    for (final p in s.papers) {
      count[p.marks] = (count[p.marks] ?? 0) + 1;
    }
  }
  final common = count.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  final differ = on.where((s) => s.papers.any((p) => p.marks != common) || s.split).length;
  final left = all.length - on.length;
  return [plural(on.length, 'subject'), 'out of $common${differ > 0 ? '; $differ differ' : ''}', if (left > 0) '$left left out'].join(', ');
}

class ExamSetupPage extends StatefulWidget {
  const ExamSetupPage({super.key, this.exam});

  /// The exam being changed; none = a new one.
  final String? exam;
  @override
  State<ExamSetupPage> createState() => _ExamSetupPageState();
}

class _ExamSetupPageState extends State<ExamSetupPage> {
  final _name = TextEditingController();
  final _all = TextEditingController(text: '100');
  final _gradeAll = <String, TextEditingController>{};
  final _marks = <String, TextEditingController>{};
  String? _term;
  DateTime? _from;
  DateTime? _to;
  final _grades = <String>[];
  final _subjects = <String, List<SetupSubject>>{};
  final _removed = <String>[];
  var _ready = false;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _all.dispose();
    for (final c in [..._gradeAll.values, ..._marks.values]) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _forPaper(SetupPaper p) => _marks.putIfAbsent(p.id, () => TextEditingController(text: '${p.marks}'));
  TextEditingController _forGrade(String g) => _gradeAll.putIfAbsent(g, () => TextEditingController(text: '100'));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final db = School.of(context).db;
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
        final list = subjectsForGrade(db, g, termNo);
        for (final sub in list) {
          final mine = papers.where((p) => p.grade == g && p.subject == sub.id).toList();
          sub.on = mine.isNotEmpty;
          if (mine.isNotEmpty) {
            sub.papers
              ..clear()
              ..addAll([
                for (final p in mine) SetupPaper(p.id, p.name, p.marks, old: true, minutes: p.minutes, format: p.format, top: (db.value('SELECT max(score) FROM results WHERE item = ?', [bytesOf(p.id)]) as int?) ?? 0, results: db.count('SELECT count(*) FROM results WHERE item = ?', [bytesOf(p.id)])),
              ]);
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
      for (final c in gradesWithClasses(db)) {
        _grades.add(c.$1);
      }
      for (final g in _grades) {
        _subjects[g] = subjectsForGrade(db, g, _termNumber(db, _term));
      }
    }
  }

  int _termNumber(Db db, String? term) => term == null ? 0 : ((db.value('SELECT number FROM terms WHERE id = ?', [bytesOf(term)]) as int?) ?? 0);

  /// The grades the school has classes with students in, in school order: (id, name).
  List<(String, String)> gradesWithClasses(Db db) {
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
        _subjects.putIfAbsent(g, () => subjectsForGrade(db, g, _termNumber(db, _term)));
      }
      _grades
        ..clear()
        ..addAll(chosen);
    });
  }

  /// Every paper of the grades given takes this mark; a paper that already has a result above it keeps its own mark, and the person is told.
  void _apply(Iterable<String> grades, TextEditingController from) {
    final v = int.tryParse(from.text.trim());
    if (v == null || v < 1 || v > 10000) return toast('Type a number from 1 to 10000.', bad: true);
    var kept = 0;
    setState(() {
      for (final g in grades) {
        for (final sub in _subjects[g] ?? const <SetupSubject>[]) {
          for (final p in sub.papers) {
            if (p.top > v) {
              kept++;
              continue;
            }
            p.marks = v;
            _forPaper(p).text = '$v';
          }
        }
      }
      _error = null;
    });
    if (kept > 0) toast('${plural(kept, 'paper')} keep${kept == 1 ? 's' : ''} ${kept == 1 ? 'its' : 'their'} mark: a result is above $v.');
  }

  Future<void> _edit(String grade, SetupSubject sub) async {
    final ok = await sheet<bool>(
      context,
      title: sub.name,
      builder: (c) => _PaperEditor(subject: sub, onRemoved: _removed.add),
    );
    if (ok == true) {
      setState(() {
        for (final p in sub.papers) {
          _forPaper(p).text = '${p.marks}';
        }
      });
    }
  }

  Future<void> _save() async {
    final s = School.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Give the exam a name.');
    if (_term == null) return setState(() => _error = 'Choose the term. Add it in Academics if it is not there.');
    if (_from == null || _to == null || _to!.isBefore(_from!)) return setState(() => _error = 'The last day cannot come before the first day.');
    final rows = <(String, SetupSubject, SetupPaper, int)>[];
    var n = 0;
    for (final g in _grades) {
      for (final sub in _subjects[g] ?? const <SetupSubject>[]) {
        if (!sub.on) {
          final held = sub.papers.where((p) => p.old && p.results > 0);
          if (held.isNotEmpty) return setState(() => _error = '${sub.name} has results, so it stays in the exam.');
          for (final p in sub.papers) {
            if (p.old && !_removed.contains(p.id)) _removed.add(p.id);
          }
          continue;
        }
        for (final p in sub.papers) {
          if (p.marks < 1 || p.marks > 10000) return setState(() => _error = '${sub.name}: marks must be between 1 and 10000.');
          if (p.marks < p.top) return setState(() => _error = '${sub.name} has a result of ${p.top}: it cannot be out of fewer.');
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
        ExamWorkPapers_PapersItem(
          id: bytesOf(p.id),
          grade: bytesOf(g),
          subject: bytesOf(sub.id),
          format: p.format == null ? null : bytesOf(p.format!),
          name: p.name.isEmpty ? null : p.name,
          marks: Int64(p.marks),
          minutes: p.minutes == null ? null : Int64(p.minutes!),
          position: Int64(i),
        ),
    ];
    final gone = [for (final p in _removed) bytesOf(p)];
    void localPapers(Local l) {
      for (final (g, sub, p, i) in rows) {
        l.put('papers', {'id': bytesOf(p.id), 'exam': id, 'grade': bytesOf(g), 'subject': bytesOf(sub.id), 'format': p.format == null ? null : bytesOf(p.format!), 'marks': p.marks, 'name': p.name.isEmpty ? null : p.name, 'minutes': p.minutes, 'position': i});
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
      final was = s.db.first('SELECT name, starts, ends FROM exams WHERE id = ?', [id]);
      // only a change of name or of a day is sent (the times of day of an exam are not kept)
      if (was == null || was['name'] != name || (was['starts'] as int) ~/ _day != starts ~/ _day || (was['ends'] as int) ~/ _day != ends ~/ _day) {
        s.sync.act(
          'exams',
          'edit',
          ExamsEdit(id: id, name: name, starts: Int64(starts), ends: Int64(ends)),
          what: 'Change the exam $name',
          local: (l) => l.put('exams', {'id': id, 'name': name, 'starts': starts, 'ends': ends, 'updated': now}),
        );
      }
    }
    s.sync.act('exam_work', 'papers', ExamWorkPapers(exam: id, papers: papers, remove: gone), what: 'Set the papers of $name', local: localPapers);
    done(widget.exam == null ? '$name is ready for results.' : 'Saved.', offline: !s.sync.online);
    if (!mounted) return;
    if (widget.exam == null) {
      goReplace<void, void>(context, ExamPage(exam: hexOf(id)));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Widget _marksField(SetupPaper p, {required String label}) => SizedBox(
    width: 88,
    child: Semantics(
      label: label,
      textField: true,
      child: ExTextField(
        controller: _forPaper(p),
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
        onChanged: (v) {
          p.marks = int.tryParse(v) ?? p.marks;
          setState(() => _error = null);
        },
        decoration: InputDecoration(
          isDense: true,
          hintText: '100',
          filled: true,
          fillColor: Ex.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    ),
  );

  /// "All subjects out of ..." with the way to apply it: to everything, or to one grade.
  Widget _allRow(String label, TextEditingController c, VoidCallback apply, {EdgeInsets padding = EdgeInsets.zero}) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(child: Text(label, style: Ex.text(size: 14.5, weight: FontWeight.w500))),
        const SizedBox(width: 8),
        SizedBox(
          width: 84,
          child: Semantics(
            label: label,
            textField: true,
            child: ExTextField(
              controller: c,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
              decoration: InputDecoration(isDense: true, filled: true, fillColor: Ex.white, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Tip(icon: Icons.check, label: 'Apply', hint: '$label: apply', onPressed: apply),
      ],
    ),
  );

  Widget _subjectRow(String g, SetupSubject sub) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => setState(() => sub.on = !sub.on),
                child: Semantics(
                  button: true,
                  checked: sub.on,
                  label: sub.name,
                  excludeSemantics: true,
                  onTap: () => setState(() => sub.on = !sub.on),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Row(
                      children: [
                        SizedBox(width: 48, child: Icon(sub.on ? Icons.check_box : Icons.check_box_outline_blank, size: 22, color: sub.on ? Ex.tealInk : Ex.faint)),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sub.name, style: Ex.text(size: 15, color: sub.on ? Ex.ink : kMuted)),
                                if (!sub.on) Text('Not in this exam', style: Ex.text(size: 12.5, color: kMuted)) else if (sub.split) Text(sub.papers.map((p) => '${p.name.isEmpty ? 'Paper' : p.name} ${p.marks}').join(' · '), style: Ex.text(size: 12.5, color: kMuted)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (sub.on && !sub.split) _marksField(sub.papers.first, label: '${sub.name} out of'),
            if (sub.on && sub.split) Tip(icon: Icons.edit_outlined, label: 'Edit', hint: '${sub.name}: papers and marks', onPressed: () => _edit(g, sub)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final db = s.db;
    final editing = widget.exam != null;
    final terms = db.select('SELECT id, name FROM terms ORDER BY starts');
    final grades = gradesWithClasses(db);
    final names = {for (final g in grades) g.$1: g.$2, for (final r in db.select('SELECT id, name FROM grades')) hexOf(r['id']): (r['name'] as String?) ?? 'Grade'};
    final wide = isWide(context);
    final form = <Widget>[
      const SizedBox(height: 6),
      Field(
        label: 'Name',
        child: ExTextField(controller: _name, decoration: const InputDecoration(hintText: 'For example: Mid term'), maxLength: 60, onChanged: (_) => setState(() => _error = null)),
      ),
      if (editing)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text('${terms.where((t) => hexOf(t['id']) == _term).map((t) => t['name']).firstOrNull ?? 'Term'}. An exam stays in the term it was made for.', style: Ex.text(size: 13, color: kMuted)),
        )
      else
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
      if (_grades.isNotEmpty) ...[
        const SizedBox(height: 18),
        CardList([
          _allRow('All subjects out of', _all, () => _apply(_grades, _all), padding: const EdgeInsets.fromLTRB(16, 6, 8, 6)),
        ]),
        GradeFolds(
          top: 14,
          items: [
            for (final g in _grades)
              GradeFoldItem(
                id: g,
                title: names[g] ?? 'Grade',
                summary: gradeSummary(_subjects[g] ?? const []),
                body: (c) => foldRows([
                  _allRow('All ${names[g] ?? 'Grade'} subjects out of', _forGrade(g), () => _apply([g], _forGrade(g)), padding: const EdgeInsets.fromLTRB(16, 6, 8, 6)),
                  if ((_subjects[g] ?? const []).isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text('This grade has no subjects.', style: Ex.text(size: 14, color: kMuted))),
                  for (final sub in _subjects[g] ?? const <SetupSubject>[]) _subjectRow(g, sub),
                ]),
              ),
          ],
        ),
      ],
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      if (wide) Padding(padding: const EdgeInsets.only(top: 22), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _saving ? null : _save, child: Text(editing ? 'Save' : 'Create'))),
    ];
    return DrillPage(
      title: editing ? 'Edit the exam' : 'Keep the results of an exam',
      subtitle: editing ? _name.text : 'You set and mark it yourselves; the app keeps the results',
      action: wide ? null : (editing ? 'Save' : 'Create'),
      onAction: _saving ? null : _save,
      children: form,
    );
  }
}

/// The papers of one subject: name and marks of each; add one, take one away.
class _PaperEditor extends StatefulWidget {
  const _PaperEditor({required this.subject, required this.onRemoved});
  final SetupSubject subject;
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
    final p = SetupPaper(hexOf(newId()), 'Paper $n', widget.subject.papers.isEmpty ? 100 : widget.subject.papers.last.marks);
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

  void _remove(SetupPaper p) {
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
                    child: p.old && p.results > 0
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

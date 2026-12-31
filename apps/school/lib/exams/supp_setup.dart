// Making a supplementary exam, or changing what it is: the earlier exam it is a second chance for, how its mark counts (replaces the first, the better of both, or replaces up to
// a pass mark at most), and the students and subjects: the app proposes those who were absent or did badly, and the school changes the list. Only those students have papers, a place
// in the exam timetable, or cells to fill in. The first mark stays kept and visible.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show Field, sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'kept_page.dart';
import 'steps_page.dart';
import 'types_data.dart';

const _day = 86400000;

class SuppSetupPage extends StatefulWidget {
  const SuppSetupPage({super.key, this.term, this.termName, this.kind = kindKept, this.exam, this.base});

  /// A new exam for this term, kept by the app or by the school; or the exam whose list and rule are being changed.
  final String? term;
  final String? termName;
  final int kind;
  final String? exam;

  /// The exam to give a second chance, when it is known (the list is proposed at once).
  final String? base;

  @override
  State<SuppSetupPage> createState() => _SuppSetupPageState();
}

class _SuppSetupPageState extends State<SuppSetupPage> {
  final _name = TextEditingController();
  final _below = TextEditingController(text: '50');
  final _cap = TextEditingController(text: '50');
  final _marks = <String, TextEditingController>{};
  String? _term;
  String? _base;
  DateTime? _from;
  DateTime? _to;
  var _count = countBetter;
  var _list = <Taker>[];
  var _ready = false;
  var _saving = false;
  var _finished = false;
  late int _kind = widget.kind;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _below.dispose();
    _cap.dispose();
    for (final c in _marks.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final db = School.of(context).db;
    if (widget.exam != null) {
      final e = db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam!)]);
      _name.text = (e?['name'] as String?) ?? '';
      _term = e == null ? null : hexOf(e['term']);
      _kind = (e?['kind'] as int?) ?? kindKept;
      _finished = ((e?['status'] as int?) ?? 0) >= 4;
      final r = ruleOf(db, widget.exam!);
      _base = r?.base;
      _count = r?.count ?? countBetter;
      _below.text = '${((r?.below ?? 5000) / 100).round()}';
      _cap.text = '${((r?.cap ?? 5000) / 100).round()}';
      _list = examTakers(db, widget.exam!);
    } else {
      _term = widget.term;
      if (widget.base != null) {
        _base = widget.base;
        _list = proposeTakers(db, widget.base!, below: _belowValue);
      }
      final now = DateTime.now();
      final today = DateTime.utc(now.year, now.month, now.day);
      _from = today;
      _to = today.add(const Duration(days: 4));
    }
  }

  int get _belowValue => (int.tryParse(_below.text.trim()) ?? 50).clamp(0, 100) * 100;
  int get _capValue => (int.tryParse(_cap.text.trim()) ?? 50).clamp(0, 100) * 100;

  void _propose() {
    final db = School.of(context).db;
    if (_base == null) return;
    setState(() => _list = proposeTakers(db, _base!, below: _belowValue));
  }

  Future<void> _add() async {
    final s = School.of(context);
    final db = s.db;
    final base = _base;
    if (base == null) return toast('Choose the first exam first.', bad: true);
    final grades = gradesOfExam(db, base);
    final students = [
      for (final c in classesWithStudents(db))
        if (grades.isEmpty || grades.contains(c.grade))
          for (final k in classStudents(db, c.id)) (k.id, '${k.name} · ${c.name}', c.grade),
    ];
    final takes = Takes.of(db);
    final subjects = [for (final r in db.select('SELECT id, name, grade FROM subjects ORDER BY position, name')) if (grades.isEmpty || grades.contains(hexOf(r['grade']))) (hexOf(r['id']), (r['name'] as String?) ?? 'Subject', hexOf(r['grade']))];
    String? student, subject;
    final ok = await sheet<bool>(
      context,
      title: 'Add a student and subject',
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final mine = students.where((x) => x.$1 == student).firstOrNull;
          final can = [for (final x in subjects) if (mine != null && x.$3 == mine.$3 && takes.takes(student!, x.$1)) x];
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExSelect<String>(label: 'Student', choices: [for (final x in students) ExChoice(x.$1, x.$2)], value: student, hint: 'Choose the student', onChanged: (v) => set(() {
                student = v;
                subject = null;
              })),
              const SizedBox(height: 14),
              ExSelect<String>(label: 'Subject', choices: [for (final x in can) ExChoice(x.$1, x.$2)], value: subject, hint: student == null ? 'Choose the student first' : 'Choose the subject', enabled: student != null, onChanged: (v) => set(() => subject = v)),
              const SizedBox(height: 16),
              FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: student == null || subject == null ? null : () => Navigator.of(c).pop(true), child: const Text('Add')),
            ],
          );
        },
      ),
    );
    if (ok != true || student == null || subject == null) return;
    setState(() {
      if (!_list.any((t) => t.student == student && t.subject == subject)) _list = [..._list, Taker(student!, subject!, whyAdded)];
    });
  }

  Future<void> _save() async {
    final s = School.of(context);
    final db = s.db;
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Give the exam a name.');
    if (_term == null) return setState(() => _error = 'Choose the term. Add it in Academics if it is not there.');
    if (widget.exam == null && (_from == null || _to == null || _to!.isBefore(_from!))) return setState(() => _error = 'The last day cannot come before the first day.');
    if (_base == null) return setState(() => _error = 'Choose the exam this is a second chance for.');
    if (_list.isEmpty) return setState(() => _error = 'Nobody is on the list. Add the students who sit it.');
    final subjects = {for (final t in _list) t.subject};
    if (_kind == kindKept && widget.exam == null) {
      for (final sub in subjects) {
        final v = int.tryParse(_marks[sub]?.text.trim() ?? '100');
        if (v == null || v < 1 || v > 10000) return setState(() => _error = '${(db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(sub)]) as String?) ?? 'A subject'}: marks must be between 1 and 10000.');
      }
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final id = widget.exam == null ? newId() : bytesOf(widget.exam!);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (widget.exam == null) {
      final starts = DateTime.utc(_from!.year, _from!.month, _from!.day).millisecondsSinceEpoch, ends = DateTime.utc(_to!.year, _to!.month, _to!.day).millisecondsSinceEpoch + _day - 1;
      s.sync.act(
        'exam_work',
        'start',
        ExamWorkStart(id: id, name: name, term: bytesOf(_term!), starts: Int64(starts), ends: Int64(ends), kind: Int64(_kind), type: Int64(typeSupplementary)),
        what: 'Start the exam $name',
        local: (l) {
          l.put('exams', {'id': id, 'name': name, 'term': bytesOf(_term!), 'starts': starts, 'ends': ends, 'status': _kind == kindKept ? 3 : 0, 'staff': s.meBytes, 'created': now, 'updated': now, 'kind': _kind, 'type': typeSupplementary});
          l.put('exam_setups', {'exam': id, 'kind': _kind, 'step': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
        },
      );
    }
    s.sync.act(
      'exam_work',
      'extra',
      ExamWorkExtra(
        exam: id,
        base: bytesOf(_base!),
        count: Int64(_count),
        below: Int64(_belowValue),
        cap: Int64(_capValue),
        students: [for (final t in _list) ExamWorkExtra_StudentsItem(student: bytesOf(t.student), subject: bytesOf(t.subject), why: Int64(t.why))],
      ),
      what: 'Set who sits $name',
      local: (l) {
        final keep = {for (final t in _list) t.key};
        for (final old in examTakers(db, hexOf(id))) {
          if (!keep.contains(old.key)) l.remove('exam_takers', {'exam': id, 'student': bytesOf(old.student), 'subject': bytesOf(old.subject)});
        }
        l.put('exam_rules', {'exam': id, 'type': typeSupplementary, 'base': bytesOf(_base!), 'count': _count, 'below': _belowValue, 'cap': _capValue, 'staff': s.meBytes, 'created': now, 'updated': now});
        for (final t in _list) {
          l.put('exam_takers', {'exam': id, 'student': bytesOf(t.student), 'subject': bytesOf(t.subject), 'why': t.why, 'staff': s.meBytes, 'created': now});
        }
      },
    );
    if (widget.exam == null && _kind == kindKept) {
      // one id for each paper, the same on this device and in the school
      final papers = [for (final (i, sub) in subjects.indexed) (sub, int.parse(_marks[sub]?.text.trim() ?? '100'), i, newId(), db.value('SELECT grade FROM subjects WHERE id = ?', [bytesOf(sub)]))];
      s.sync.act(
        'exam_work',
        'papers',
        ExamWorkPapers(exam: id, remove: const [], papers: [for (final (sub, marks, i, pid, grade) in papers) ExamWorkPapers_PapersItem(id: pid, grade: grade as List<int>, subject: bytesOf(sub), marks: Int64(marks), position: Int64(i))]),
        what: 'Set the papers of $name',
        local: (l) {
          for (final (sub, marks, i, pid, grade) in papers) {
            l.put('papers', {'id': pid, 'exam': id, 'grade': grade, 'subject': bytesOf(sub), 'marks': marks, 'position': i});
          }
        },
      );
    }
    done(widget.exam == null ? '$name is ready.' : 'Saved.', offline: !s.sync.online);
    if (!mounted) return;
    if (widget.exam == null) {
      goReplace<void, void>(context, _kind == kindKept ? KeptExamPage(exam: hexOf(id)) : ExamStepsPage(exam: hexOf(id)));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final db = s.db;
    final wide = isWide(context);
    final terms = db.select('SELECT id, name FROM terms ORDER BY starts');
    final found = _term == null ? const <({String id, String name, String term, int type})>[] : supplementBases(db, term: _term!, exam: widget.exam);
    // the exam it is a second chance for is always among the choices, whatever else is offered
    final bases = [...found, if (_base != null && !found.any((b) => b.id == _base)) (id: _base!, name: examNameOf(db, _base!), term: '', type: examTypeOf(db.first('SELECT type FROM exams WHERE id = ?', [bytesOf(_base!)])))];
    final names = {for (final r in db.select('SELECT id, name FROM students')) hexOf(r['id']): (r['name'] as String?) ?? ''};
    final subjectNames = {for (final r in db.select('SELECT id, name FROM subjects')) hexOf(r['id']): (r['name'] as String?) ?? ''};
    final sorted = [..._list]..sort((a, b) => '${names[a.student]}${subjectNames[a.subject]}'.compareTo('${names[b.student]}${subjectNames[b.subject]}'));
    final subjects = {for (final t in _list) t.subject};
    final form = <Widget>[
      const SizedBox(height: 6),
      if (_finished) const Padding(padding: EdgeInsets.only(bottom: 14), child: Note('This exam is finished, so its list cannot change.', tint: Tint.amber, icon: Icons.warning_amber_rounded)),
      Field(label: 'Name', child: ExTextField(controller: _name, decoration: const InputDecoration(hintText: 'For example: Mid term retake'), maxLength: 60, onChanged: (_) => setState(() => _error = null))),
      ExSelect<String>(
        label: 'Term',
        choices: [for (final t in terms) ExChoice(hexOf(t['id']), (t['name'] as String?) ?? 'Term')],
        value: _term,
        hint: 'Choose the term',
        enabled: widget.exam == null,
        onChanged: (v) => setState(() {
          _term = v;
          _base = null;
          _list = [];
        }),
      ),
      if (widget.exam == null) ...[
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (c, box) {
            final a = ExDateField(label: 'First day', value: _from, first: DateTime(2000), last: DateTime(2100), onChanged: (d) => setState(() => _from = DateTime.utc(d.year, d.month, d.day)));
            final b = ExDateField(label: 'Last day', value: _to, first: DateTime(2000), last: DateTime(2100), onChanged: (d) => setState(() => _to = DateTime.utc(d.year, d.month, d.day)));
            return box.maxWidth >= 520
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 14), Expanded(child: b)])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 14), b]);
          },
        ),
      ],
      const SizedBox(height: 18),
      ExSelect<String>(
        label: 'A second chance for',
        choices: [for (final b in bases) ExChoice(b.id, b.name, hint: '${b.term}${b.type == typeWritten ? '' : ' · ${typeName(b.type).toLowerCase()}'}')],
        value: _base,
        hint: bases.isEmpty ? 'No exam with marks to give a second chance' : 'Choose the exam',
        enabled: widget.exam == null && !_finished,
        onChanged: (v) => setState(() {
          _base = v;
          if (v != null) _list = proposeTakers(db, v, below: _belowValue);
        }),
      ),
      const SizedBox(height: 18),
      Text('How the second mark counts', style: Ex.heading(size: 16)),
      const SizedBox(height: 10),
      Segments<int>(items: const [(countReplace, 'Replaces'), (countBetter, 'The better'), (countCapped, 'Up to a pass mark')], value: _count, onChanged: _finished ? (_) {} : (v) => setState(() => _count = v), height: 44),
      const SizedBox(height: 8),
      Text('${countWords(_count, cap: _capValue)}. The first mark stays kept and shown.', style: Ex.text(size: 13.5, color: kBody, height: 1.35)),
      if (_count == countCapped) ...[
        const SizedBox(height: 12),
        Field(label: 'Pass mark, in percent', child: ExTextField(controller: _cap, keyboardType: TextInputType.number, decoration: const InputDecoration(counterText: ''), maxLength: 3, enabled: !_finished, onChanged: (_) => setState(() {}))),
      ],
      const SizedBox(height: 14),
      Field(label: 'Propose students under, in percent', child: ExTextField(controller: _below, keyboardType: TextInputType.number, decoration: const InputDecoration(counterText: ''), maxLength: 3, enabled: !_finished, onChanged: (_) => setState(() {}))),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [Expanded(child: Text('Students who were absent, or got less than this, are proposed. You change the list.', style: Ex.text(size: 12.5, color: kMuted))), if (_base != null && !_finished) Tip(icon: Icons.replay_outlined, label: 'Propose again', hint: 'Make the list again from these marks', onPressed: _propose)]),
      ),
      Group(
        title: 'Students and subjects',
        count: _list.length,
        top: 22,
        trailing: _finished ? null : Tip(icon: Icons.add, label: 'Add', hint: 'Add a student and subject', onPressed: _add),
        empty: _base == null ? 'Choose the first exam and the app proposes who sits this one.' : 'Nobody was absent or under the mark. You can add students yourself.',
        children: [
          for (final t in sorted.take(300))
            Item(
              icon: Icons.person_outline,
              title: names[t.student] ?? 'Student',
              meta: '${subjectNames[t.subject] ?? ''} · ${takerWhy(t.why, below: _belowValue)}',
              trailing: _finished ? null : Tip(icon: Icons.close, label: 'Take off', hint: 'Take ${names[t.student] ?? 'the student'} off the list', onPressed: () => setState(() => _list = [for (final x in _list) if (x.key != t.key) x])),
            ),
          if (sorted.length > 300) Item(icon: Icons.more_horiz, tint: Tint.muted, title: 'And ${sorted.length - 300} more'),
        ],
      ),
      if (_kind == kindKept && widget.exam == null && subjects.isNotEmpty)
        Group(
          title: 'Marks of each paper',
          top: 22,
          children: [
            for (final sub in subjects)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(subjectNames[sub] ?? 'Subject', style: Ex.text(size: 15, weight: FontWeight.w600))),
                    const SizedBox(width: 10),
                    SizedBox(width: 112, child: ExTextField(key: ValueKey('marks-$sub'), controller: _marks.putIfAbsent(sub, () => TextEditingController(text: '100')), keyboardType: TextInputType.number, decoration: const InputDecoration(prefixText: 'Out of ', counterText: ''), maxLength: 5)),
                  ],
                ),
              ),
          ],
        ),
      const SizedBox(height: 18),
      Note(keepingWords(typeSupplementary, _kind), tint: Tint.muted),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      if (wide) Padding(padding: const EdgeInsets.only(top: 22), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _saving || _finished ? null : _save, child: Text(widget.exam == null ? 'Create' : 'Save'))),
    ];
    return DrillPage(
      title: widget.exam == null ? 'New supplementary exam' : 'Who sits it, and how it counts',
      subtitle: widget.exam == null ? (_kind == kindAutomatic ? 'The app makes the papers' : 'You keep the results') : null,
      action: wide ? null : (widget.exam == null ? 'Create' : 'Save'),
      onAction: _saving || _finished ? null : _save,
      children: form,
    );
  }
}

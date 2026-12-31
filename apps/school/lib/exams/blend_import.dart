// Marks of a consolidated exam or a year average that the school keeps itself, pasted from a spreadsheet or read from a file: a name or admission number, then a column for each
// subject with the mark in percent (decimals are fine). The rows are matched to students and the columns to subjects by their names; a check page says what would change and what
// is left out, and nothing is sent before it is accepted.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../data/table_file.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show Field;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'import_logic.dart';
import 'types_data.dart';

/// One mark the file would set.
class BlendCell {
  const BlendCell(this.student, this.subject, this.subjectName, this.mark, this.was, {this.problem});
  final ImpStudent student;
  final String subject;
  final String subjectName;
  final int mark;
  final int? was;
  final String? problem;
  bool get changes => problem == null && mark != was;
}

class BlendImportResult {
  const BlendImportResult({required this.cells, required this.rows, required this.leftOut, required this.found});
  final List<BlendCell> cells;
  final List<ImpRowProblem> rows;
  final List<String> leftOut;
  final int found;
  List<BlendCell> get good => [for (final c in cells) if (c.changes) c];
  List<BlendCell> get problems => [for (final c in cells) if (c.problem != null) c];
  int get same => cells.where((c) => c.problem == null && !c.changes).length;
}

/// A mark in percent as written in a file ("72.5", "72,5", "72.5%") to hundredths; null for an empty cell or a dash; the text of the problem when it is not a mark.
({int? mark, String? problem}) readPercent(String text) {
  final t = text.trim().toLowerCase().replaceAll('%', '').replaceAll(',', '.');
  if (t.isEmpty || t == '-' || t == '—' || t == 'x' || t == 'n/a' || t == 'na') return (mark: null, problem: null);
  final n = double.tryParse(t);
  if (n == null) return (mark: null, problem: '"$text" is not a mark');
  if (n < 0 || n > 100) return (mark: null, problem: '"$text" is not between 0 and 100');
  return (mark: (n * 100).round(), problem: null);
}

String _squash(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Match a file to the students and subjects of an exam, and say what would change. [subjects] is subject id to name; [saved] the marks that count now.
BlendImportResult buildBlendImport({
  required List<String> columns,
  required List<List<String>> rows,
  required List<ImpStudent> students,
  required Map<String, String> subjects,
  required Map<String, int?> saved,
  required bool Function(ImpStudent, String subject) takes,
}) {
  final guess = guessId(columns, rows, students);
  final bySubject = <int, String>{};
  final left = <String>[];
  for (var i = 0; i < columns.length; i++) {
    if (i == guess.idCol) continue;
    final h = _squash(columns[i]);
    String? hit;
    for (final e in subjects.entries) {
      final n = _squash(e.value);
      if (h.isNotEmpty && (h == n || h.contains(n) || (n.contains(h) && h.length >= 3))) hit = e.key;
    }
    hit == null ? left.add(columns[i]) : bySubject[i] = hit;
  }
  final byNumber = <int, List<ImpStudent>>{}, byName = <String, List<ImpStudent>>{};
  for (final s in students) {
    (byNumber[s.number] ??= []).add(s);
    (byName[_squash(s.name)] ??= []).add(s);
  }
  final cells = <BlendCell>[], bad = <ImpRowProblem>[];
  final seen = <String>{};
  var found = 0;
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    final label = guess.idCol < row.length ? row[guess.idCol] : '';
    final hits = guess.by == IdBy.number ? byNumber[admissionOf(label) ?? -1] : byName[_squash(label)];
    if (hits == null || hits.isEmpty) {
      bad.add(ImpRowProblem(r, label.isEmpty ? 'Row ${r + 1}' : label, label.isEmpty ? 'No student named.' : 'No student matches $label.'));
      continue;
    }
    if (hits.length > 1) {
      bad.add(ImpRowProblem(r, label, '${hits.length} students match $label: use the admission number.'));
      continue;
    }
    final who = hits.first;
    found++;
    for (final e in bySubject.entries) {
      final v = readPercent(e.key < row.length ? row[e.key] : '');
      if (v.mark == null && v.problem == null) continue;
      final key = '${who.id}|${e.value}';
      String? problem = v.problem;
      if (problem == null && !takes(who, e.value)) problem = '${who.name} is not in a class of ${subjects[e.value]}';
      if (problem == null && !seen.add(key)) problem = '${who.name} is in the file twice';
      cells.add(BlendCell(who, e.value, subjects[e.value] ?? '', v.mark ?? 0, saved[key], problem: problem));
    }
  }
  return BlendImportResult(cells: cells, rows: bad, leftOut: left, found: found);
}

class BlendImportPage extends StatefulWidget {
  const BlendImportPage({super.key, required this.exam, this.file});
  final String exam;

  /// A table already read (tests).
  final TableFile? file;

  @override
  State<BlendImportPage> createState() => _BlendImportPageState();
}

class _BlendImportPageState extends State<BlendImportPage> {
  final _paste = TextEditingController();
  BlendImportResult? _result;
  String? _error;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.file != null) WidgetsBinding.instance.addPostFrameCallback((_) => _use(widget.file!));
  }

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  void _use(TableFile t) {
    final s = School.of(context);
    final db = s.db;
    final marks = marksOf(db, widget.exam);
    final subjects = <String, String>{};
    for (final sub in db.select('SELECT s.id, s.name, s.grade FROM subjects s ORDER BY s.position, s.name')) {
      final grades = gradesOfExam(db, widget.exam);
      if (grades.isEmpty || grades.contains(hexOf(sub['grade']))) subjects[hexOf(sub['id'])] = (sub['name'] as String?) ?? '';
    }
    final students = [
      for (final c in classesWithStudents(db))
        for (final k in classStudents(db, c.id)) ImpStudent(k.id, k.name, k.number, c.id, c.name),
    ];
    final gradeOf = {for (final r in db.select('SELECT id, grade FROM subjects')) hexOf(r['id']): hexOf(r['grade'])};
    final classGrade = {for (final c in classesWithStudents(db)) c.id: c.grade};
    final result = buildBlendImport(
      columns: t.columns,
      rows: t.rows,
      students: students,
      subjects: subjects,
      saved: {for (final e in marks.entries) e.key: e.value.mark},
      takes: (st, subject) => classGrade[st.stream] == gradeOf[subject],
    );
    setState(() {
      _result = result;
      _error = null;
    });
  }

  Future<void> _fromText(String text) async {
    if (text.trim().isEmpty) return setState(() => _error = 'Nothing to paste. Copy the cells in your spreadsheet first, then paste them here.');
    try {
      _use(TableFile.read(Uint8List.fromList(utf8.encode(text)), 'pasted.tsv'));
    } on TableFileError catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _pasteNow() async => _fromText((await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '');

  Future<void> _open() async {
    final FilePickerResult? r;
    try {
      r = Platform.isAndroid || Platform.isIOS
          ? await FilePicker.platform.pickFiles(dialogTitle: 'Marks', withData: true)
          : await FilePicker.platform.pickFiles(dialogTitle: 'Marks', type: FileType.custom, allowedExtensions: tableFileTypes, withData: true);
    } catch (_) {
      return toast('The file picker could not open on this device.', bad: true);
    }
    final f = r?.files.firstOrNull;
    if (f == null) return;
    try {
      final Uint8List bytes = f.bytes ?? await File(f.path!).readAsBytes();
      if (!mounted) return;
      _use(TableFile.read(bytes, f.name));
    } on TableFileError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The file could not be opened on this device.');
    }
  }

  void _save() {
    final r = _result;
    if (r == null || _saving || r.good.isEmpty) return;
    final s = School.of(context);
    setState(() => _saving = true);
    final now = DateTime.now().millisecondsSinceEpoch;
    final old = marksOf(s.db, widget.exam);
    s.sync.act(
      'exam_work',
      'mark',
      ExamWorkMark(exam: bytesOf(widget.exam), why: Int64(2), marks: [for (final c in r.good) ExamWorkMark_MarksItem(student: bytesOf(c.student.id), subject: bytesOf(c.subject), mark: Int64(c.mark))]),
      what: 'Typed ${r.good.length} marks from a file',
      local: (l) {
        for (final c in r.good) {
          final was = old['${c.student.id}|${c.subject}'];
          l.put('exam_marks', {
            'exam': bytesOf(widget.exam),
            'student': bytesOf(c.student.id),
            'subject': bytesOf(c.subject),
            'mark': c.mark,
            'changed': c.mark == was?.worked ? 0 : 1,
            'staff': s.meBytes,
            'at': now,
            'changes': (was?.changes ?? 0) + 1,
            'updated': now,
            if (was == null) 'flags': 0,
          });
        }
      },
    );
    done('${plural(r.good.length, 'mark')} saved.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final r = _result;
    return DrillPage(
      title: 'Paste or import marks',
      subtitle: r == null ? 'Where from' : 'Check',
      action: r == null || wide || r.good.isEmpty ? null : 'Save ${plural(r.good.length, 'mark')}',
      onAction: r != null && r.good.isNotEmpty ? _save : null,
      children: [
        const SizedBox(height: 6),
        if (r == null) ..._source() else ..._check(r),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
        if (wide && r != null && r.good.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 18), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _saving ? null : _save, child: Text('Save ${plural(r.good.length, 'mark')}'))),
      ],
    );
  }

  List<Widget> _source() => [
    const Note('Copy the cells from your spreadsheet: a name or admission number, then a column for each subject, named as the subject, with the mark in percent. Nothing is saved until you have checked it.', tint: Tint.muted),
    Group(
      title: 'Where from',
      top: 18,
      children: [
        Item(icon: LucideIcons.clipboardPaste, title: 'Paste what I copied', meta: 'From Excel, Google Sheets or any table', onTap: _pasteNow),
        Item(icon: Icons.upload_file_outlined, title: 'Open a file', meta: 'CSV or Excel (.xlsx)', onTap: _open),
      ],
    ),
    const SizedBox(height: 18),
    Field(label: 'Or paste it here', child: ExTextField(controller: _paste, maxLines: 6, minLines: 4, decoration: const InputDecoration(hintText: 'Name\tMathematics\tEnglish'))),
    FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _fromText(_paste.text), child: const Text('Use this')),
  ];

  List<Widget> _check(BlendImportResult r) {
    final bad = r.rows.length + r.problems.length;
    return [
      Tiles([
        TileData('Students found', '${r.found}', note: r.rows.isEmpty ? 'Every row matched' : '${r.rows.length} rows did not match', tint: r.rows.isEmpty ? Tint.teal : Tint.amber),
        TileData('Will be saved', '${r.good.length}', note: r.same == 0 ? null : '${r.same} already the same', tint: Tint.ink),
        TileData('Cannot be saved', '${r.problems.length}', note: r.problems.isEmpty ? 'None' : 'Listed below', tint: r.problems.isEmpty ? Tint.muted : Tint.amber),
      ]),
      const SizedBox(height: 14),
      Note(
        r.good.isEmpty ? 'Nothing here would change a mark.' : (bad == 0 ? 'Everything is understood. Saving changes ${plural(r.good.length, 'mark')}; the marks they were stay in the history.' : 'The ${plural(r.good.length, 'mark')} that are fine can be saved now. The others are left out; fix the file and bring it again.'),
        tint: bad == 0 && r.good.isNotEmpty ? Tint.teal : Tint.amber,
        icon: bad == 0 && r.good.isNotEmpty ? Icons.check_circle_outline : Icons.warning_amber_rounded,
      ),
      if (r.leftOut.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Columns that are not a subject of this exam were left out: ${r.leftOut.join(', ')}.', style: Ex.text(size: 13, color: kMuted))),
      if (r.rows.isNotEmpty || r.problems.isNotEmpty)
        Group(
          title: 'Left out',
          top: 22,
          children: [
            for (final p in r.rows.take(40)) Item(icon: Icons.person_off_outlined, tint: Tint.amber, title: p.label, meta: p.words),
            for (final c in r.problems.take(40)) Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: '${c.student.name} · ${c.subjectName}', meta: c.problem),
          ],
        ),
      Group(
        title: 'Will change',
        top: 22,
        empty: 'Nothing.',
        children: [
          for (final c in r.good.take(100)) Item(icon: Icons.edit_outlined, title: c.student.name, meta: '${c.subjectName} · ${c.student.streamName}', right: '${markText(c.was)} → ${markText(c.mark)}'),
          if (r.good.length > 100) Item(icon: Icons.more_horiz, title: 'And ${r.good.length - 100} more', tint: Tint.muted),
        ],
      ),
    ];
  }
}

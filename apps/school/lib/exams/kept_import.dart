// Results from a spreadsheet: pasted, or opened from a CSV or Excel file. The rows are matched to students by admission number or name (or by their order in
// a class) and the columns to papers; a check page says what would change and what is wrong, and nothing is saved before it is accepted.

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/table_file.dart';
import '../data/takes.dart';
import '../screens/office_b_common.dart' show Field;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'import_logic.dart';

class KeptImportPage extends StatefulWidget {
  const KeptImportPage({super.key, required this.exam, this.stream, this.file});
  final String exam;
  final String? stream;

  /// A table already read (tests).
  final TableFile? file;
  @override
  State<KeptImportPage> createState() => _KeptImportPageState();
}

class _KeptImportPageState extends State<KeptImportPage> {
  late TableFile? _file = widget.file;
  var _step = 0;
  var _by = IdBy.number;
  var _idCol = 0;
  final _map = <int, String?>{};
  String? _class;
  String? _error;
  final _paste = TextEditingController();
  ImpResult? _result;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _class = widget.stream;
    if (_file != null) _step = 1;
  }

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  /// Everything the matching needs, read from this device.
  _Ctx _ctx(SchoolCtx s) {
    final papers = examPapers(s.db, widget.exam);
    final classes = [for (final c in classesWithStudents(s.db)) if (papers.any((p) => p.grade == c.grade)) c];
    final students = [
      for (final c in classes)
        for (final k in classStudents(s.db, c.id)) ImpStudent(k.id, k.name, k.number, c.id, c.name),
    ];
    return _Ctx(papers, classes, students, Takes.of(s.db), savedCells(s.db, widget.exam));
  }

  void _use(TableFile t) {
    final s = School.of(context);
    final c = _ctx(s);
    final guess = guessId(t.columns, t.rows, c.students);
    final subjects = {for (final p in c.papers) p.subject: p.subjectName};
    final ip = [for (final p in c.papers) ImpPaper(p.id, p.title, p.marks, p.grade, p.subject)];
    setState(() {
      _file = t;
      _by = guess.by;
      _idCol = guess.idCol;
      _map.clear();
      for (var i = 0; i < t.width; i++) {
        if (i == _idCol) continue;
        _map[i] = guessPaper(t.columns[i], ip, subjects)?.id;
      }
      _step = 1;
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

  Future<void> _pasteNow() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    await _fromText(data?.text ?? '');
  }

  Future<void> _open() async {
    final FilePickerResult? r;
    try {
      r = Platform.isAndroid || Platform.isIOS
          ? await FilePicker.platform.pickFiles(dialogTitle: 'Results', withData: true)
          : await FilePicker.platform.pickFiles(dialogTitle: 'Results', type: FileType.custom, allowedExtensions: tableFileTypes, withData: true);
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

  void _check() {
    final s = School.of(context);
    final c = _ctx(s);
    final t = _file!;
    final byId = {for (final p in c.papers) p.id: p};
    final papers = <int, ImpPaper>{
      for (final e in _map.entries)
        if (e.value != null && byId[e.value] != null) e.key: ImpPaper(e.value!, byId[e.value]!.title, byId[e.value]!.marks, byId[e.value]!.grade, byId[e.value]!.subject),
    };
    if (papers.isEmpty) return setState(() => _error = 'Say which column is which subject: choose a paper for at least one column.');
    if (_by == IdBy.order && _class == null) return setState(() => _error = 'Choose the class the rows are for.');
    final order = _by == IdBy.order ? [for (final k in c.students) if (k.stream == _class) k] : const <ImpStudent>[];
    final result = buildImport(
      rows: t.rows,
      idCol: _by == IdBy.order ? -1 : _idCol,
      by: _by,
      papers: papers,
      students: c.students,
      saved: c.saved,
      takes: (st, p) => c.takes.takes(st.id, p.subject) || !(c.saved[cellKey(st.id, p.id)]?.empty ?? true),
      may: (st, p) => mayEnter(s, byId[p.id]!, st.stream),
      orderStudents: order,
    );
    setState(() {
      _result = result;
      _step = 2;
      _error = null;
    });
  }

  void _save() {
    final r = _result;
    if (r == null || _saving) return;
    final s = School.of(context);
    setState(() => _saving = true);
    final n = saveCells(s, widget.exam, {for (final c in r.good) cellKey(c.student.id, c.paper.id): c.edit}, what: 'Entered ${r.good.length} results from a file');
    done(n == 1 ? 'One result saved.' : '$n results saved.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final c = _ctx(s);
    final wide = isWide(context);
    final body = switch (_step) {
      0 => _source(context),
      1 => _match(context, c),
      _ => _checkPage(context),
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _step = widget.file != null && _step == 1 ? 0 : _step - 1);
      },
      child: DrillPage(
        title: 'Paste or import results',
        subtitle: ['Where from', 'Match the columns', 'Check'][_step],
        action: _step == 0 || wide ? null : (_step == 1 ? 'Check' : (_result!.good.isEmpty ? null : 'Save ${plural(_result!.good.length, 'result')}')),
        onAction: _step == 1 ? _check : (_step == 2 && _result!.good.isNotEmpty ? _save : null),
        children: [
          const SizedBox(height: 6),
          ...body,
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
          if (wide && _step == 1) Padding(padding: const EdgeInsets.only(top: 18), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _check, child: const Text('Check'))),
          if (wide && _step == 2 && _result!.good.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 18), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: _saving ? null : _save, child: Text('Save ${plural(_result!.good.length, 'result')}'))),
        ],
      ),
    );
  }

  List<Widget> _source(BuildContext context) => [
    const Note('Copy the cells from your spreadsheet: a name or admission number, then a column for each subject. Nothing is saved until you have checked it.', tint: Tint.muted),
    Group(
      title: 'Where from',
      top: 18,
      children: [
        Item(icon: LucideIcons.clipboardPaste, title: 'Paste what I copied', meta: 'From Excel, Google Sheets or any table', onTap: _pasteNow),
        Item(icon: Icons.upload_file_outlined, title: 'Open a file', meta: 'CSV or Excel (.xlsx)', onTap: _open),
      ],
    ),
    const SizedBox(height: 18),
    Field(label: 'Or paste it here', child: ExTextField(controller: _paste, maxLines: 6, minLines: 4, decoration: const InputDecoration(hintText: 'Name\tMaths\tEnglish'))),
    FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _fromText(_paste.text), child: const Text('Use this')),
  ];

  List<Widget> _match(BuildContext context, _Ctx c) {
    final t = _file!;
    final sample = t.rows.take(2).toList();
    return [
      Note('${plural(t.rows.length, 'row')} found. Say how the rows and columns match.', tint: Tint.muted),
      const SizedBox(height: 14),
      ExSwitchTile(
        title: Text('The first row is headings', style: Ex.text(size: 15)),
        value: t.headed,
        onChanged: (v) => setState(() {
          t.headed = v;
          _use(t);
        }),
      ),
      const SizedBox(height: 10),
      Segments<IdBy>(items: const [(IdBy.number, 'Admission'), (IdBy.name, 'Name'), (IdBy.order, 'Order')], value: _by, onChanged: (v) => setState(() => _by = v)),
      const SizedBox(height: 14),
      if (_by == IdBy.order)
        ExSelect<String>(label: 'The rows are the students of', choices: [for (final k in c.classes) ExChoice(k.id, k.name)], value: _class, onChanged: (v) => setState(() => _class = v), hint: 'Choose the class')
      else
        ExSelect<int>(label: _by == IdBy.number ? 'Column with the admission number' : 'Column with the name', choices: [for (var i = 0; i < t.width; i++) ExChoice(i, t.columns[i], hint: t.sample(i))], value: _idCol, onChanged: (v) => setState(() => _idCol = v ?? 0)),
      Group(
        title: 'Columns',
        top: 22,
        children: [
          for (var i = 0; i < t.width; i++)
            if (!(_by != IdBy.order && i == _idCol))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: ExSelect<String>(
                  label: t.columns[i],
                  choices: [for (final p in c.papers) ExChoice(p.id, '${p.gradeName} · ${p.title}')],
                  value: _map[i],
                  clearLabel: 'Not a result: leave it out',
                  hint: 'Not a result: leave it out',
                  searchAbove: 6,
                  onChanged: (v) => setState(() => _map[i] = v),
                ),
              ),
        ],
      ),
      if (sample.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text('First row: ${sample.first.where((x) => x.isNotEmpty).take(6).join(' · ')}', style: Ex.text(size: 12.5, color: kMuted))),
    ];
  }

  List<Widget> _checkPage(BuildContext context) {
    final r = _result!;
    final bad = r.rows.length + r.problems.length;
    return [
      Tiles([
        TileData('Students found', '${r.found}', note: r.rows.isEmpty ? 'Every row matched' : '${r.rows.length} rows did not match', tint: r.rows.isEmpty ? Tint.teal : Tint.amber),
        TileData('Will be saved', '${r.good.length}', note: r.same == 0 ? null : '${r.same} already the same', tint: Tint.ink),
        TileData('Cannot be saved', '${r.problems.length}', note: r.problems.isEmpty ? 'None' : 'Listed below', tint: r.problems.isEmpty ? Tint.muted : Tint.amber),
      ]),
      const SizedBox(height: 14),
      Note(
        r.good.isEmpty
            ? 'Nothing here would change a result.'
            : bad == 0
            ? 'Everything is understood. Saving changes ${plural(r.good.length, 'result')}; the old marks stay in the history.'
            : 'The ${plural(r.good.length, 'result')} that are fine can be saved now. The others are left out; fix the file and bring it again.',
        tint: bad == 0 && r.good.isNotEmpty ? Tint.teal : Tint.amber,
        icon: bad == 0 && r.good.isNotEmpty ? Icons.check_circle_outline : Icons.warning_amber_rounded,
      ),
      if (r.rows.isNotEmpty || r.problems.isNotEmpty)
        Group(
          title: 'Left out',
          top: 22,
          children: [
            for (final p in r.rows.take(40)) Item(icon: Icons.person_off_outlined, tint: Tint.amber, title: p.label, meta: p.words),
            for (final c in r.problems.take(40)) Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: '${c.student.name} · ${c.paper.title}', meta: c.problem),
            if (r.rows.length + r.problems.length > 80) Item(icon: Icons.more_horiz, title: 'And ${r.rows.length + r.problems.length - 80} more', tint: Tint.muted),
          ],
        ),
      Group(
        title: 'Will change',
        top: 22,
        empty: 'Nothing.',
        children: [
          for (final c in r.good.take(100))
            Item(
              icon: Icons.edit_outlined,
              title: c.student.name,
              meta: '${c.paper.title} · ${c.student.streamName}',
              right: '${_val(c.was)} → ${c.edit.absent ? 'absent' : c.edit.score}',
            ),
          if (r.good.length > 100) Item(icon: Icons.more_horiz, title: 'And ${r.good.length - 100} more', tint: Tint.muted),
        ],
      ),
    ];
  }

  String _val(Saved? s) => s == null || s.empty ? 'none' : (s.absent ? 'absent' : '${s.score}');
}

class _Ctx {
  _Ctx(this.papers, this.classes, this.students, this.takes, this.saved);
  final List<XmPaper> papers;
  final List<XmClass> classes;
  final List<ImpStudent> students;
  final Takes takes;
  final Map<String, Saved> saved;
}

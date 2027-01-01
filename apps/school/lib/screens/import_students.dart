// Adding a whole class from a file (CSV, Excel, Word or JSON): choose the file, say which column holds each field, look at the
// students as they were read, add them. Every student is an ordinary admission (admitStudent), so it works offline, asks for
// the same permission. Each guardian in the file is made (or linked, when the school has the person already) and linked to the
// student, and invited as when one is added by hand, except in a Test school.

import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/identifiers.dart';
import '../data/ids.dart';
import '../data/student_import.dart';
import '../data/table_file.dart';
import '../ui/kit.dart';
import 'boarding_data.dart';
import 'records_data.dart' show boardingOn;
import '../ui/scope.dart';
import 'classes_data.dart' show streamName;
import 'office_a_common.dart' show FormCard;
import 'office_a_students.dart' show admitStudent, genders, linkGuardian;
import 'subjects.dart' show chooseSubjects;

/// How many students one file may add.
const importMost = 1000;

class ImportStudentsPage extends StatefulWidget {
  const ImportStudentsPage({super.key, required this.stream, this.file});
  final String stream;

  /// Tests: a file already read.
  final TableFile? file;
  @override
  State<ImportStudentsPage> createState() => _ImportStudentsPageState();
}

class _ImportStudentsPageState extends State<ImportStudentsPage> {
  late TableFile? _file = widget.file;
  String _name = '';
  late Map<StudentField, Source> _from = _file == null ? {} : guess(_file!);
  bool _busy = false;
  String? _error;

  Future<void> _choose() async {
    final FilePickerResult? r;
    try {
      // Phones know some of these types by other names, so there any file can be chosen and its content decides.
      r = Platform.isAndroid || Platform.isIOS
          ? await FilePicker.platform.pickFiles(dialogTitle: 'List of students', withData: true)
          : await FilePicker.platform.pickFiles(dialogTitle: 'List of students', type: FileType.custom, allowedExtensions: tableFileTypes, withData: true);
    } catch (_) {
      return toast('The file picker could not open on this device.', bad: true);
    }
    final f = r?.files.firstOrNull;
    if (f == null) return;
    try {
      final Uint8List bytes = f.bytes ?? await File(f.path!).readAsBytes();
      final t = TableFile.read(bytes, f.name);
      if (t.rows.length > importMost) throw TableFileError('This file has ${t.rows.length} rows. Add at most $importMost at a time.');
      if (!mounted) return;
      setState(() {
        _file = t;
        _name = f.name;
        _from = guess(t);
        _error = null;
      });
    } on TableFileError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The file could not be opened on this device.');
    }
  }

  /// The fields this class has: the official number only when its curriculum asks for one, guardians only for who may add them.
  List<StudentField> _fields(SchoolCtx s, CurriculumNumber? cn) => [
    for (final f in StudentField.values)
      if (f == StudentField.subjects
          ? s.access.can('takes', 'choose', [(scope: Scope.stream, object: widget.stream)]) && _optionalOf(s).isNotEmpty
          : f == StudentField.learner
          ? cn != null
          : (f == StudentField.lodging ? boardingOn(s.db) : (!_guardians.contains(f) || s.access.anywhere('guardians', 'link'))))
        f,
  ];

  /// The optional subjects of this class's grade: id and name.
  List<(String, String)> _optionalOf(SchoolCtx s) => [
    for (final r in s.db.select('SELECT id, name FROM subjects WHERE optional = 1 AND grade = (SELECT grade FROM streams WHERE id = ?) ORDER BY position, name', [bytesOf(widget.stream)]))
      (hexOf(r['id']), (r['name'] as String?) ?? ''),
  ];

  static const _guardians = {
    StudentField.guardian,
    StudentField.guardianPhone,
    StudentField.guardianPhone2,
    StudentField.kind,
    StudentField.motherName,
    StudentField.motherPhone,
    StudentField.fatherName,
    StudentField.fatherPhone,
  };

  /// The students the school has: their numbers, names, whether they are in this class, and the phones of their guardians.
  List<KnownStudent> _known(SchoolCtx s) {
    final here = {for (final r in s.db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(widget.stream)])) hexOf(r['student'])};
    final phones = <String, Set<String>>{};
    for (final r in s.db.select('SELECT g.student AS student, u.phone AS phone FROM guardians g JOIN users u ON u.id = g.user WHERE u.phone IS NOT NULL')) {
      (phones[hexOf(r['student'])] ??= {}).add('${r['phone']}');
    }
    return [
      for (final r in s.db.select('SELECT id, name, number FROM students'))
        KnownStudent(
          id: hexOf(r['id']),
          name: '${r['name']}',
          number: r['number'] as int?,
          inClass: here.contains(hexOf(r['id'])),
          guardianPhones: phones[hexOf(r['id'])] ?? const {},
        ),
    ];
  }

  List<ImportRow> _read(SchoolCtx s, CurriculumNumber? cn, List<StudentField> fields) => readStudents(
    _file!,
    {
      for (final e in _from.entries)
        if (fields.contains(e.key)) e.key: e.value,
    },
    taken: {for (final r in s.db.select('SELECT number, name FROM students WHERE number IS NOT NULL')) r['number'] as int: '${r['name']}'},
    here: {
      for (final r in s.db.select('SELECT t.name FROM placements p JOIN students t ON t.id = p.student WHERE p.stream = ? AND p."left" IS NULL', [bytesOf(widget.stream)]))
        '${r['name']}',
    },
    learners: cn == null ? const {} : {for (final r in s.db.select('SELECT value FROM identifiers WHERE scheme = ?', [cn.scheme])) '${r['value']}'},
    checkLearner: cn?.check,
    known: _known(s),
    people: {for (final r in s.db.select('SELECT phone, name FROM users WHERE phone IS NOT NULL')) '${r['phone']}': '${r['name']}'},
  );

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final klass = streamName(s.db, widget.stream);
    final file = _file;
    if (file == null) {
      return DrillPage(
        title: 'Students from a file',
        subtitle: klass,
        children: [
          FormCard(
            title: 'Choose the file',
            children: [
              Text('An Excel (.xlsx), Word (.docx), CSV or JSON file with one student on each row. You then say which column holds what.', style: Ex.text(size: 14, color: Ex.muted, height: 1.45)),
              FilledButton(onPressed: _choose, child: const Text('Choose')),
              if (_error != null) Note(_error!, tint: Tint.red, icon: Icons.error_outline),
            ],
          ),
          FormCard(
            title: 'What it can hold',
            top: 22,
            children: [
              for (final f in _fields(s, numberForStream(s.db, widget.stream)))
                Text('${_label(f, numberForStream(s.db, widget.stream))} · ${f.required ? 'needed' : 'optional'}', style: Ex.text(size: 14)),
            ],
          ),
        ],
      );
    }

    final cn = numberForStream(s.db, widget.stream);
    final fields = _fields(s, cn);
    final missing = [for (final f in fields) if (f.required && !_from.containsKey(f)) f];
    final rows = missing.isEmpty ? _read(s, cn, fields) : const <ImportRow>[];
    final ready = [for (final r in rows) if (r.ready) r];
    final newOnes = [for (final r in ready) if (!r.addsOnly) r];
    final onlyGuardians = [for (final r in ready) if (r.addsOnly) r];
    final left = [for (final r in rows) if (!r.ready) r];
    final unread = [for (final r in rows) for (final u in r.unread) (r, u)];
    final wide = isWide(context);
    final add = missing.isNotEmpty || ready.isEmpty || _busy ? null : () => _add(s, ready, klass, cn);

    // Each guardian once, however many students of the file share the number.
    final guardians = <String, GuardianOf>{};
    for (final r in ready) {
      for (final g in r.guardians) {
        guardians.putIfAbsent(g.phone, () => g);
      }
    }
    final known = guardians.values.where((g) => g.known).length;

    final mapping = FormCard(
      title: 'Which column is which',
      top: wide ? 18 : 0,
      children: [
        Text('${_name.isEmpty ? 'The file' : _name} · ${plural(file.rows.length, 'row')}, ${plural(file.width, 'column')}', style: Ex.mutedSmall),
        FieldInput(
          spec: const FieldSpec('headed', 'The first row has the names of the columns', type: FieldType.checkbox),
          value: file.headed,
          onChanged: (v) => setState(() {
            file.headed = v == true;
            _from = guess(file);
          }),
        ),
        for (final f in fields)
          FieldInput(
            // A new file or a changed heading row starts its choices again.
            key: ValueKey((f, file, file.headed)),
            spec: FieldSpec(f.name, _label(f, cn), type: FieldType.select, required: f.required, hint: f.hint, placeholder: 'Choose', options: _options(f, file)),
            value: switch (_from[f]) {
              FromColumn(:final column) => '$column',
              AllSame(:final value) => 'all:$value',
              null => f.required ? '' : 'none',
            },
            onChanged: (v) => setState(() {
              final x = '$v';
              if (x == 'none' || x.isEmpty) {
                _from.remove(f);
              } else {
                _from[f] = x.startsWith('all:') ? AllSame(x.substring(4)) : FromColumn(int.parse(x));
              }
            }),
          ),
        // What was taken as a guardian's number, and why, so that the person can change it.
        for (final n in guessing(file).notes) Padding(padding: const EdgeInsets.only(top: 10), child: Note(n, tint: Tint.amber)),
        Align(alignment: Alignment.centerLeft, child: OutlinedButton(onPressed: _busy ? null : _choose, child: const Text('Another file'))),
        if (_error != null) Note(_error!, tint: Tint.red, icon: Icons.error_outline),
      ],
    );

    final preview = [
      if (missing.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Note('Choose the column for ${missing.map((f) => f.label.toLowerCase()).join(' and ')} to see the students.', tint: Tint.amber),
        )
      else ...[
        if (guardians.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Note(
              '${plural(guardians.length, 'guardian')}: ${guardians.length - known} new${known > 0 ? ', $known already here' : ''}. '
              '${s.access.test ? 'A Test school invites nobody.' : 'Each of them gets an invitation to Eduxal when you add these students.'}',
              tint: Tint.amber,
            ),
          ),
        if (newOnes.isNotEmpty || onlyGuardians.isEmpty)
          Group(
            title: 'To add to $klass',
            count: newOnes.length,
            top: 18,
            empty: 'No student can be added yet. Check the columns above.',
            children: [
              for (final r in newOnes.take(_shown)) Item(icon: Icons.person_outline, leading: Face(r.name), title: r.name, meta: _about(r)),
              if (newOnes.length > _shown) Item(icon: Icons.more_horiz, tint: Tint.muted, title: '${newOnes.length - _shown} more'),
            ],
          ),
        if (onlyGuardians.isNotEmpty)
          Group(
            title: 'Guardians to add to students already here',
            count: onlyGuardians.length,
            top: 18,
            children: [
              for (final r in onlyGuardians.take(_shown)) Item(icon: Icons.family_restroom_outlined, title: r.name, meta: _about(r)),
              if (onlyGuardians.length > _shown) Item(icon: Icons.more_horiz, tint: Tint.muted, title: '${onlyGuardians.length - _shown} more'),
            ],
          ),
        if (unread.isNotEmpty)
          Group(
            title: 'Numbers that could not be read',
            count: unread.length,
            top: 18,
            children: [
              for (final (r, u) in unread.take(_shown)) Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: r.name.isEmpty ? 'Line ${r.line}' : r.name, meta: 'Line ${r.line} · $u'),
              if (unread.length > _shown) Item(icon: Icons.more_horiz, tint: Tint.muted, title: '${unread.length - _shown} more'),
            ],
          ),
        if (left.isNotEmpty)
          Group(
            title: 'Left out',
            count: left.length,
            top: 18,
            children: [
              for (final r in left.take(_shown)) Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: r.name.isEmpty ? 'Line ${r.line}' : r.name, meta: 'Line ${r.line} · ${r.problems.join(' · ')}'),
              if (left.length > _shown) Item(icon: Icons.more_horiz, tint: Tint.muted, title: '${left.length - _shown} more'),
            ],
          ),
      ],
    ];

    final adds = newOnes.length;
    return DrillPage(
      title: 'Students from a file',
      subtitle: klass,
      action: ready.isEmpty ? 'Add' : adds > 0 ? 'Add ${plural(adds, 'student')}' : 'Add guardians',
      onAction: add,
      children: [mapping, ...preview],
    );
  }

  static const _shown = 50;

  String _label(StudentField f, CurriculumNumber? cn) => f == StudentField.learner ? cn?.label ?? f.label : f.label;

  List<(String, String)> _options(StudentField f, TableFile t) => [
    if (!f.required) ('none', 'Not in the file'),
    if (f == StudentField.gender) ...[('all:boy', 'All are boys'), ('all:girl', 'All are girls')],
    for (final (i, c) in t.columns.indexed) ('$i', t.sample(i).isEmpty ? '$c · empty' : '$c · ${t.sample(i)}'),
  ];

  String _about(ImportRow r) => [
    if (!r.addsOnly) 'Admission ${r.number}',
    if (!r.addsOnly) genders[r.gender]!,
    if (r.born != null) date(r.born!),
    if (r.lodging != null) lodgingWords[r.lodging!],
    if (r.learner.isNotEmpty) r.learner,
    if (r.phone != null) r.phone!,
    if (r.subjects.isNotEmpty) r.subjects.join(', '),
    for (final g in r.guardians) _guardian(g),
    ...r.notes,
  ].join(' · ');

  /// One guardian as the check page shows it: who, the number, and whether they are new, already here or of other students too.
  String _guardian(GuardianOf g) {
    final tags = [
      if (g.known) 'already here' else 'new',
      if (g.madeUp) 'no name in the file',
      if (g.also.isNotEmpty) 'also of ${g.also.join(', ')}',
    ];
    return 'Guardian ${g.name} ${g.phone} (${tags.join(', ')})';
  }

  Future<void> _add(SchoolCtx s, List<ImportRow> rows, String klass, CurriculumNumber? cn) async {
    final adds = rows.where((r) => !r.addsOnly).length;
    final links = rows.fold<int>(0, (n, r) => n + r.guardians.length);
    final ok = await confirm(
      context,
      title: adds > 0 ? 'Add ${plural(adds, 'student')} to $klass?' : 'Add the guardians?',
      body: [
        if (adds > 0) 'They are admitted into this class.',
        if (links > 0) (s.access.test ? 'No invitation is sent in a Test school.' : 'The guardians are linked, and each is invited to Eduxal.'),
      ].join(' '),
      yes: 'Add',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final optional = _optionalOf(s);
    final missed = <String>{};
    for (final (i, r) in rows.indexed) {
      final String id;
      if (r.existing != null) {
        id = r.existing!;
      } else {
        id = hexOf(admitStudent(s, name: r.name, number: r.number, gender: r.gender, born: r.born, stream: widget.stream, phone: r.phone, learner: r.learner, cn: cn, lodging: boardingOn(s.db) ? r.lodging : null));
        if (r.subjects.isNotEmpty) {
          final ids = <String>{};
          for (final n in r.subjects) {
            final hit = optional.where((o) => o.$2.toLowerCase() == n.toLowerCase()).firstOrNull;
            hit == null ? missed.add(n) : ids.add(hit.$1);
          }
          if (ids.isNotEmpty) chooseSubjects(s.sync, [id], add: ids.toList());
        }
      }
      // The first guardian of a row is the main contact and pays; every guardian may collect the child.
      for (final (k, g) in r.guardians.indexed) {
        linkGuardian(s, student: id, studentName: r.name, phone: g.phone, name: g.name, kind: g.kind, primary: k == 0, fees: k == 0, pickup: true);
      }
      // A long list leaves the screen room to draw.
      if (i % 20 == 19) await Future<void>.delayed(Duration.zero);
    }
    final parts = [
      if (adds > 0) '${plural(adds, 'student')} added to $klass.',
      if (links > 0) '${plural(links, 'guardian link')} sent.',
      if (missed.isNotEmpty) 'No optional subject is called ${missed.join(', ')}, so they were left out.',
    ];
    done(parts.join(' '), offline: !s.sync.online);
    if (mounted) Navigator.of(context).pop(true);
  }
}

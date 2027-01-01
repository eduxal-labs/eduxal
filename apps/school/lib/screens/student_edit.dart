// ONE page to edit everything about a student: name, gender, date of birth, admission number, class, day or boarding, the curriculum's
// number and other official numbers, the sign-in phone and the guardians. Everything is filled in from this device. A field shows only
// when this person may change it. Save sends only what changed, each part through its own action (students.edit, placements.place or
// move, students.lodging, identifiers, students.account or release, guardians.flags, unlink and link), all from the one Save, so it
// works offline like the rest. A refusal names the part that was refused, and only that part is put back.

import 'dart:async' show unawaited;
import 'dart:typed_data' show Uint8List;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/identifiers.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/find_person.dart';
import '../ui/photo.dart' show StudentPhoto, studentPhotoAtSchool;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart' show streamName;
import 'boarding_data.dart';
import 'file_queue.dart' show choosePhoto, pendingFor, queuePhoto, queueRemoval;
import 'office_a_common.dart';
import 'office_a_students.dart' show classChoices, genders, guardianKinds, linkGuardian, pendingLinks;
import 'records_data.dart' show boardingOn;
import 'students_actions.dart';

/// A guardian as the page shows and edits them.
class _Guardian {
  _Guardian(this.user, this.name, this.phone, this.kind, this.primary, this.fees, this.pickup)
    : kind2 = kind,
      primary2 = primary,
      fees2 = fees,
      pickup2 = pickup;
  final List<int> user;
  final String name;
  final String phone;
  final int kind;
  final bool primary, fees, pickup;
  int kind2;
  bool primary2, fees2, pickup2;
  bool removed = false;
  bool get changed => kind2 != kind || primary2 != primary || fees2 != fees || pickup2 != pickup;
}

class _NewGuardian {
  _NewGuardian(this.found, this.name, this.kind, this.primary, this.fees, this.pickup);
  final Found found;
  final String name;
  final int kind;
  final bool primary, fees, pickup;
}

/// One part of the Save: what it says if refused, and what it does.
class _Part {
  _Part(this.what, this.run);
  final String what;
  final void Function() run;
}

/// Whether this person may change anything about the student (the edit icon shows only then).
bool mayEditStudent(SchoolCtx s, String student, String? stream) {
  final st = stream ?? streamOf(s, student);
  final chain = studentChain(student, st);
  final a = s.access;
  return a.can('students', 'edit', chain) ||
      a.can('placements', st == null ? 'place' : 'move', chain) ||
      a.can('students', 'lodging', chain) ||
      a.can('students', 'photo', chain) ||
      a.can('identifiers', 'edit', chain) ||
      a.can('identifiers', 'add', chain) ||
      a.can('students', 'account', chain) ||
      a.can('guardians', 'flags', chain) ||
      a.can('guardians', 'link', chain);
}

/// Opens the edit page for a student.
Future<void> openStudentEdit(BuildContext context, String student) => go<void>(context, StudentEditPage(student: student));

class StudentEditPage extends StatefulWidget {
  const StudentEditPage({super.key, required this.student});
  final String student;
  @override
  State<StudentEditPage> createState() => _StudentEditPageState();
}

class _StudentEditPageState extends State<StudentEditPage> {
  final _form = GlobalKey<FormState>();
  bool _ready = false;
  bool _dirty = false;
  bool _gone = false;

  // what the student was when the page opened
  late Map<String, Object?> _st;
  String? _stream0;
  bool _boarder0 = false;
  bool _bed = false;
  String? _phone0;
  late Map<String, String> _ids0;
  final _guardians = <_Guardian>[];
  final _added = <_NewGuardian>[];
  int _findKey = 0;

  // what is typed
  final _v = <String, Object?>{};
  Found? _newPhone;
  bool _phoneChange = false;
  bool _phoneRemove = false;
  Uint8List? _newPhoto; // a picture chosen here, kept when saved
  bool _dropPhoto = false;
  Found? _g; // a guardian being added
  final _gv = <String, Object?>{'kind': '0', 'fees': true, 'pickup': true};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    final id = bytesOf(widget.student);
    final st = s.db.first('SELECT * FROM students WHERE id = ?', [id]);
    if (st == null) {
      _gone = true;
      _st = const {};
      _ids0 = const {};
      return;
    }
    _st = st;
    final cur = s.db.value('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL LIMIT 1', [id]);
    _stream0 = cur == null ? null : hexOf(cur);
    _bed = s.db.count('SELECT count(*) FROM beds WHERE student = ? AND "left" IS NULL', [id]) > 0;
    _boarder0 = st['lodging'] == 1 || (st['lodging'] == null && _bed);
    final acc = st['user'] == null ? null : s.db.first('SELECT phone FROM users WHERE id = ?', [st['user']]);
    _phone0 = acc == null ? null : (acc['phone'] as String?) ?? '';
    _ids0 = {for (final r in s.db.select('SELECT scheme, value FROM identifiers WHERE student = ? ORDER BY scheme', [id])) r['scheme'] as String: r['value'] as String};
    for (final g in s.db.select(
      'SELECT g.user, g.kind, g."primary", g.fees, g.pickup, u.name, u.phone FROM guardians g JOIN users u ON u.id = g.user WHERE g.student = ? ORDER BY g."primary" DESC, u.name',
      [id],
    )) {
      _guardians.add(_Guardian(g['user'] as List<int>, (g['name'] as String?) ?? '', (g['phone'] as String?) ?? '', (g['kind'] as int?) ?? 0, g['primary'] == 1, g['fees'] == 1, g['pickup'] == 1));
    }
    _v['name'] = st['name'];
    _v['number'] = '${st['number']}';
    _v['gender'] = '${st['gender']}';
    _v['born'] = st['born'];
    _v['stream'] = _stream0;
    _v['lodging'] = _boarder0 ? '1' : '0';
    for (final e in _ids0.entries) {
      _v['id:${e.key}'] = e.value;
    }
  }

  Future<void> _pickPhoto() async {
    final p = await choosePhoto(context, title: 'Photo of ${_st['name']}', max: 720);
    if (p == null || !mounted) return;
    setState(() {
      _newPhoto = p;
      _dropPhoto = false;
      _dirty = true;
    });
  }

  void _set(String k, Object? v) => setState(() {
    _v[k] = v;
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) {
    if (_gone) return const DrillPage(title: 'Edit student', children: [Note('This student is no longer on this device.', tint: Tint.muted)]);
    final s = School.of(context);
    final a = s.access;
    final wide = isWide(context);
    final status = (_st['status'] as int?) ?? 0;
    final stream = _stream0;
    final chain = studentChain(widget.student, stream);
    final canEdit = a.can('students', 'edit', chain);
    final canClass = status == 0 && a.can('placements', stream == null ? 'place' : 'move', chain);
    final boarding = boardingOn(s.db);
    final canLodge = boarding && status == 0 && a.can('students', 'lodging', chain);
    final canIdEdit = a.can('identifiers', 'edit', chain), canIdAdd = a.can('identifiers', 'add', chain), canIdRemove = a.can('identifiers', 'remove', chain);
    final canAccount = a.can('students', 'account', chain), canRelease = a.can('students', 'release', chain);
    final canFlags = a.can('guardians', 'flags', chain), canUnlink = a.can('guardians', 'unlink', chain), canLink = a.can('guardians', 'link', chain);
    final name0 = _st['name'] as String;
    Widget f(FieldSpec spec) => FieldInput(spec: spec, value: _v[spec.name], onChanged: (v) => _set(spec.name, v));

    final canPhoto = a.can('students', 'photo', chain);
    final waiting = pendingFor(s.sync, 'students/${widget.student}/photo');
    final hasPhoto = !_dropPhoto && (_newPhoto != null || (waiting != null ? !waiting.remove : studentPhotoAtSchool(s, widget.student)));
    final details = <Widget>[
      if (canPhoto)
        Row(
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: _newPhoto != null
                  ? ClipOval(child: Image.memory(_newPhoto!, width: 72, height: 72, fit: BoxFit.cover))
                  : _dropPhoto
                  ? Face(name0, size: 72)
                  : StudentPhoto(student: widget.student, name: name0, size: 72),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickPhoto,
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(hasPhoto ? 'Change photo' : 'Add a photo'),
                  ),
                  if (hasPhoto) TextButton(onPressed: () => setState(() {
                    _newPhoto = null;
                    _dropPhoto = true;
                    _dirty = true;
                  }), child: const Text('Remove')),
                ],
              ),
            ),
          ],
        ),
      if (canEdit) ...[
        f(const FieldSpec('name', 'Full name', required: true, max: 80)),
        f(FieldSpec('gender', 'Gender', type: FieldType.select, required: true, options: [for (final e in genders.entries) ('${e.key}', e.value)])),
        f(const FieldSpec('born', 'Date of birth', type: FieldType.date)),
        f(const FieldSpec('number', 'Admission number', type: FieldType.number, required: true)),
      ],
    ];
    final newStream = (_v['stream'] as String?) ?? stream;
    final place = <Widget>[
      if (canClass) f(FieldSpec('stream', 'Class', type: FieldType.select, required: true, options: classChoices(s.db))),
      if (canLodge) f(FieldSpec('lodging', 'Day or boarding', type: FieldType.select, required: true, options: [for (var i = 0; i < lodgingWords.length; i++) ('$i', lodgingWords[i])])),
      if (canLodge && _bed && _v['lodging'] == '0' && _boarder0)
        const Note(_freeNote, tint: Tint.amber),
    ];
    // numbers: each the student has, and the one their (new) class's curriculum asks for when they have none
    final cn = numberForStream(s.db, newStream);
    final numbers = <Widget>[
      for (final e in _ids0.entries)
        if (canIdEdit || canIdRemove)
          f(
            FieldSpec(
              'id:${e.key}',
              schemeLabel(s.db, e.key),
              type: curriculumNumbers(s.db).where((c) => c.scheme == e.key && c.numeric).isNotEmpty ? FieldType.number : FieldType.text,
              max: 40,
              hint: canIdRemove ? 'Empty it to take the number off the record' : null,
            ),
          ),
      if (cn != null && !_ids0.containsKey(cn.scheme) && canIdAdd)
        f(FieldSpec('id:${cn.scheme}', cn.label, type: cn.numeric ? FieldType.number : FieldType.text, max: 40, hint: 'Asked for by the curriculum · optional')),
    ];
    // a number nobody may change is still shown, so the page says what it has
    final phone = <Widget>[
      if (_phone0 != null) Text('Signs in with $_phone0', style: Ex.text(size: 14, weight: FontWeight.w600)),
      if (_phone0 == null && (canAccount)) Text('No sign-in yet. With a phone of their own, the student sees their work and results.', style: Ex.mutedSmall),
      if (_phone0 != null && _phoneRemove) const Note('The sign-in is taken off when you save.', tint: Tint.amber),
      if (canAccount && !_phoneRemove)
        _phoneChange || _phone0 == null
            ? FindPerson(
                key: ValueKey('phone$_findKey'),
                label: _phone0 == null ? 'The student\'s own phone number' : 'New phone number',
                autofocus: false,
                onChanged: (g) => setState(() {
                  _newPhone = g;
                  _dirty = true;
                }),
              )
            : Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(onPressed: () => setState(() => _phoneChange = true), child: const Text('Change the number')),
              ),
      if (_phone0 != null && canRelease)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() {
              _phoneRemove = !_phoneRemove;
              if (_phoneRemove) {
                _phoneChange = false;
                _newPhone = null;
                _findKey++;
              }
              _dirty = true;
            }),
            child: Text(_phoneRemove ? 'Keep the sign-in' : 'Remove the sign-in'),
          ),
        ),
    ];

    final pending = pendingLinks(s.db, widget.student);
    final guardianWidgets = <Widget>[
      for (final g in _guardians) _guardianCard(g, canFlags: canFlags, canUnlink: canUnlink),
      for (final p in pending)
        Item(icon: Icons.person_add_alt, tint: Tint.amber, title: p.name.isEmpty ? phoneShort(p.phone) : p.name, waiting: true, meta: 'Invite waiting to be sent'),
      for (var i = 0; i < _added.length; i++) _addedCard(i),
      if (_guardians.isEmpty && _added.isEmpty && pending.isEmpty) Text('No guardian yet.', style: Ex.mutedSmall),
      if (canLink) ..._addGuardian(),
    ];

    Widget card(String title, List<Widget> kids, {double top = 18}) => kids.isEmpty ? const SizedBox.shrink() : FormCard(title: title, top: top, children: kids);
    final left = [card('Student', details, top: wide ? 18 : 0), card('Class', place), card('Numbers', numbers), card('Sign-in', phone)];
    final right = [card('Guardians', guardianWidgets, top: wide ? 18 : 22)];
    final none = !(mayEditStudent(s, widget.student, stream) || canUnlink || canRelease || canIdRemove);
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Edit $name0', named: true,
        actions: [
          Padding(
            padding: EdgeInsets.only(right: wide ? 0 : 12),
            child: Tip(icon: LucideIcons.check, label: 'Save', primary: true, onPressed: none ? null : () => _save(s)),
          ),
        ],
        rail: wide && !none ? narrow(right) : const [],
        children: none ? const [Note('You may not change anything about this student.', tint: Tint.amber)] : [...left, if (!wide) ...right],
      ),
    );
  }

  Widget _guardianCard(_Guardian g, {required bool canFlags, required bool canUnlink}) {
    if (g.removed) {
      return Item(
        icon: Icons.family_restroom_outlined,
        tint: Tint.red,
        title: g.name,
        meta: 'Removed when you save',
        trailing: Tip(icon: LucideIcons.undo2, label: 'Keep ${g.name}', onPressed: () => setState(() => g.removed = false)),
      );
    }
    Widget box(String key, String label, bool v, void Function(bool) on) => FieldInput(
      key: ValueKey('${hexOf(g.user)}-$key'),
      spec: FieldSpec(key, label, type: FieldType.checkbox),
      value: v,
      onChanged: (x) => setState(() {
        on(x == true);
        _dirty = true;
      }),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name, style: Ex.text(size: 15, weight: FontWeight.w600)),
                    Text(phoneShort(g.phone), style: Ex.mutedSmall),
                  ],
                ),
              ),
              if (canUnlink) Tip(icon: LucideIcons.trash2, label: 'Remove ${g.name}', danger: true, onPressed: () => setState(() {
                g.removed = true;
                _dirty = true;
              })),
            ],
          ),
          if (canFlags) ...[
            const SizedBox(height: 10),
            FieldInput(
              key: ValueKey('${hexOf(g.user)}-kind'),
              spec: FieldSpec('kind', 'Relationship', type: FieldType.select, options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)]),
              value: '${g.kind2}',
              onChanged: (v) => setState(() {
                g.kind2 = int.tryParse('$v') ?? 0;
                _dirty = true;
              }),
            ),
            box('primary', 'Main contact', g.primary2, (v) {
              g.primary2 = v;
              if (v) {
                for (final o in _guardians) {
                  if (o != g) o.primary2 = false;
                }
              }
            }),
            box('fees', 'Pays fees', g.fees2, (v) => g.fees2 = v),
            box('pickup', 'May collect the student', g.pickup2, (v) => g.pickup2 = v),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${guardianKinds[g.kind] ?? 'Guardian'}${g.primary ? ' · main contact' : ''}${g.fees ? ' · pays fees' : ''}${g.pickup ? ' · may collect' : ''}', style: Ex.mutedSmall),
            ),
        ],
      ),
    );
  }

  Widget _addedCard(int i) {
    final g = _added[i];
    final who = g.found.name ?? (g.name.isEmpty ? phoneShort(g.found.phone) : g.name);
    return Item(
      icon: Icons.person_add_alt,
      tint: Tint.teal,
      title: who,
      meta: '${guardianKinds[g.kind]} · ${phoneShort(g.found.phone)} · added when you save',
      trailing: Tip(icon: LucideIcons.x, label: 'Do not add $who', onPressed: () => setState(() => _added.removeAt(i))),
    );
  }

  List<Widget> _addGuardian() {
    final g = _g;
    Widget f(FieldSpec spec) => FieldInput(spec: spec, value: _gv[spec.name], onChanged: (v) => setState(() => _gv[spec.name] = v));
    return [
      FindPerson(
        key: ValueKey('guardian$_findKey'),
        label: 'Add a guardian: their phone number',
        autofocus: false,
        onChanged: (v) => setState(() => _g = v),
      ),
      if (g != null) ...[
        if (g.needsName) f(const FieldSpec('gname', 'Their name', required: true)),
        f(FieldSpec('kind', 'Relationship', type: FieldType.select, options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)])),
        f(const FieldSpec('primary', 'Main contact', type: FieldType.checkbox)),
        f(const FieldSpec('fees', 'Pays fees', type: FieldType.checkbox)),
        f(const FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox)),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(onPressed: _keepGuardian, child: Text(g.exists ? 'Add as a guardian' : 'Invite')),
        ),
      ],
    ];
  }

  void _keepGuardian() {
    final g = _g!;
    final name = g.exists ? '' : ((_gv['gname'] as String?) ?? '').trim();
    if (g.needsName && name.isEmpty) return toast('Type their name.', bad: true);
    final s = School.of(context);
    if (g.id != null && _guardians.any((x) => hexOf(x.user) == g.id) || _added.any((x) => x.found.phone == g.phone)) {
      return toast('${g.name ?? 'They'} is already a guardian of ${_st['name']}.', bad: true);
    }
    if (pendingLinks(s.db, widget.student).any((p) => p.phone == g.phone)) return toast('An invite for this number is already waiting.', bad: true);
    final primary = _gv['primary'] == true;
    setState(() {
      if (primary) {
        for (final o in _guardians) {
          o.primary2 = false;
        }
      }
      _added.add(_NewGuardian(g, name, int.tryParse('${_gv['kind']}') ?? 0, primary, _gv['fees'] == true, _gv['pickup'] == true));
      _g = null;
      _findKey++;
      _gv
        ..clear()
        ..addAll({'kind': '0', 'fees': true, 'pickup': true});
      _dirty = true;
    });
  }

  /// What differs from the student as the page opened, as the parts to send, or null when something is wrong (already told).
  List<_Part>? _parts(SchoolCtx s) {
    final student = widget.student;
    final id = bytesOf(student);
    final name0 = _st['name'] as String;
    final a = s.access;
    final chain = studentChain(student, _stream0);
    final out = <_Part>[];
    void bad(String m) => toast(m, bad: true);

    // photo: kept on this device, shown at once, sent when the school is online
    if (a.can('students', 'photo', chain)) {
      final path = 'students/$student/photo';
      if (_newPhoto != null) {
        final bytes = _newPhoto!;
        out.add(_Part('Photo of $name0', () => unawaited(queuePhoto(s.sync, path, bytes))));
      } else if (_dropPhoto) {
        final onServer = studentPhotoAtSchool(s, student);
        out.add(_Part('Remove the photo of $name0', () => unawaited(queueRemoval(s.sync, path, onServer: onServer))));
      }
    }

    // details
    if (a.can('students', 'edit', chain)) {
      final name = ((_v['name'] as String?) ?? '').trim();
      if (name.isEmpty) {
        bad('Type the student\'s name.');
        return null;
      }
      final number = int.tryParse('${_v['number']}'.trim());
      if (number == null || number < 1 || number > 99999) {
        bad('The admission number is a whole number from 1 to 99999.');
        return null;
      }
      if (number != _st['number'] && s.db.count('SELECT count(*) FROM students WHERE number = ?', [number]) > 0) {
        bad('Admission number $number is taken.');
        return null;
      }
      final gender = int.parse('${_v['gender']}');
      final born = _v['born'] as int?;
      final dName = name != name0, dNumber = number != _st['number'], dGender = gender != _st['gender'], dBorn = born != _st['born'];
      if (dName || dNumber || dGender || dBorn) {
        out.add(
          _Part('Edit $name0\'s details', () {
            s.sync.act(
              'students',
              'edit',
              StudentsEdit(
                id: id,
                name: dName ? name : null,
                number: dNumber ? Int64(number) : null,
                gender: dGender ? Int64(gender) : null,
                born: dBorn && born != null ? Int64(born) : null,
                clear_6: [if (dBorn && born == null) Int64(5)],
              ),
              what: 'Edit $name0\'s details',
              local: (l) => l.put('students', {'id': id, 'name': name, 'number': number, 'gender': gender, 'born': born, 'updated': DateTime.now().millisecondsSinceEpoch}),
            );
          }),
        );
      }
    }
    final shown = ((_v['name'] as String?) ?? name0).trim().isEmpty ? name0 : ((_v['name'] as String).trim());

    // class
    final to = _v['stream'] as String?;
    if (a.can('placements', _stream0 == null ? 'place' : 'move', chain) && (_st['status'] ?? 0) == 0 && to != null && to != _stream0) {
      out.add(_Part('Move $shown to ${streamName(s.db, to)}', () => placeInClass(s, student, shown, _stream0, to)));
    }

    // day or boarding
    final boarderNow = _v['lodging'] == '1';
    if (boardingOn(s.db) && a.can('students', 'lodging', chain) && boarderNow != _boarder0) {
      if (!boarderNow && _bed && !a.anywhere('beds', 'end')) {
        bad('You may not free $shown\'s bed, so $shown stays a boarder.');
        return null;
      }
      out.add(_Part('Make $shown a ${lodgingWords[boarderNow ? 1 : 0].toLowerCase()}', () => setLodging(s, [student], boarderNow ? 1 : 0, free: !boarderNow && _bed)));
    }

    // numbers
    final cnNow = numberForStream(s.db, to ?? _stream0);
    final schemes = {..._ids0.keys, if (cnNow != null) cnNow.scheme};
    for (final scheme in schemes) {
      if (!_v.containsKey('id:$scheme')) continue;
      final old = _ids0[scheme];
      final now = ('${_v['id:$scheme'] ?? ''}').trim();
      if (now == (old ?? '')) continue;
      final label = schemeLabel(s.db, scheme);
      final cnS = curriculumNumbers(s.db).where((c) => c.scheme == scheme).firstOrNull;
      if (now.isEmpty) {
        if (old != null && a.can('identifiers', 'remove', chain)) {
          out.add(_Part('Remove $shown\'s ${label.toLowerCase()}', () => s.sync.act(
            'identifiers',
            'remove',
            IdentifiersRemove(student: id, scheme: scheme),
            what: 'Remove $shown\'s ${label.toLowerCase()}',
            local: (l) => l.remove('identifiers', {'student': id, 'scheme': scheme}),
          )));
        }
        continue;
      }
      if (cnS?.check(now) case final m?) {
        bad(m);
        return null;
      }
      if (s.db.count('SELECT count(*) FROM identifiers WHERE scheme = ? AND value = ? AND student <> ?', [scheme, now, id]) > 0) {
        bad('Another student already has ${label.toLowerCase()} $now.');
        return null;
      }
      final edit = old != null;
      if (edit ? !a.can('identifiers', 'edit', chain) : !a.can('identifiers', 'add', chain)) continue;
      out.add(_Part('${edit ? 'Change' : 'Add'} $shown\'s ${label.toLowerCase()}', () => s.sync.act(
        'identifiers',
        edit ? 'edit' : 'add',
        edit ? IdentifiersEdit(student: id, scheme: scheme, value: now) : IdentifiersAdd(student: id, scheme: scheme, value: now),
        what: '${edit ? 'Change' : 'Add'} $shown\'s ${label.toLowerCase()}',
        local: (l) => l.put('identifiers', {'student': id, 'scheme': scheme, 'value': now, 'created': DateTime.now().millisecondsSinceEpoch}),
      )));
    }

    // sign-in
    if (_phoneRemove && a.can('students', 'release', chain)) {
      out.add(_Part('Remove $shown\'s sign-in', () => s.sync.act('students', 'release', StudentsRelease(id: id), what: 'Remove $shown\'s sign-in', local: (l) => l.put('students', {'id': id, 'user': null}))));
    } else if (_newPhone != null && a.can('students', 'account', chain)) {
      final p = _newPhone!;
      out.add(_Part('Set $shown\'s sign-in', () => s.sync.act('students', 'account', StudentsAccount(id: id, phone: p.phone, name: p.exists ? '' : shown), what: 'Set $shown\'s sign-in')));
    }

    // guardians
    for (final g in _guardians) {
      final key = {'student': id, 'user': g.user};
      if (g.removed) {
        if (!a.can('guardians', 'unlink', chain)) continue;
        out.add(_Part('Remove ${g.name} as a guardian of $shown', () => s.sync.act(
          'guardians',
          'unlink',
          GuardiansUnlink(student: id, user: g.user),
          what: 'Remove ${g.name} as a guardian of $shown',
          local: (l) => l.remove('guardians', key),
        )));
      } else if (g.changed && a.can('guardians', 'flags', chain)) {
        out.add(_Part('Edit ${g.name} as a guardian of $shown', () {
          final now = DateTime.now().millisecondsSinceEpoch;
          s.sync.act(
            'guardians',
            'flags',
            GuardiansFlags(
              student: id,
              user: g.user,
              kind: g.kind2 != g.kind ? Int64(g.kind2) : null,
              primary: g.primary2 != g.primary ? g.primary2 : null,
              fees: g.fees2 != g.fees ? g.fees2 : null,
              pickup: g.pickup2 != g.pickup ? g.pickup2 : null,
            ),
            what: 'Edit ${g.name} as a guardian of $shown',
            local: (l) {
              if (g.primary2 && !g.primary) {
                for (final o in s.db.select('SELECT user FROM guardians WHERE student = ? AND "primary" = 1 AND user <> ?', [id, g.user])) {
                  l.put('guardians', {'student': id, 'user': o['user'], 'primary': 0, 'updated': now});
                }
              }
              l.put('guardians', {...key, 'kind': g.kind2, 'primary': g.primary2 ? 1 : 0, 'fees': g.fees2 ? 1 : 0, 'pickup': g.pickup2 ? 1 : 0, 'updated': now});
            },
          );
        }));
      }
    }
    if (a.can('guardians', 'link', chain)) {
      for (final g in _added) {
        out.add(_Part('Add ${g.found.name ?? (g.name.isEmpty ? phoneShort(g.found.phone) : g.name)} as guardian of $shown', () => linkGuardian(
          s,
          student: student,
          studentName: shown,
          phone: g.found.phone,
          name: g.found.exists ? '' : g.name,
          kind: g.kind,
          primary: g.primary,
          fees: g.fees,
          pickup: g.pickup,
        )));
      }
    }
    return out;
  }

  Future<void> _save(SchoolCtx s) async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_g != null) return toast('Press Add as a guardian first, or clear the number.', bad: true);
    final parts = _parts(s);
    if (parts == null) return;
    if (parts.isEmpty) {
      toast('Nothing was changed.');
      _dirty = false;
      if (mounted) Navigator.of(context).pop(false);
      return;
    }
    // A boarder with a bed who becomes a day scholar gives the bed up: asks first.
    if (boardingOn(s.db) && _boarder0 && _bed && _v['lodging'] == '0') {
      final nm = ((_v['name'] as String?) ?? '').trim();
      final ok = await confirm(context, title: 'Make $nm a day scholar?', body: '$nm gives up the bed and no longer sleeps in a cube.', yes: 'Free the bed', danger: true);
      if (!ok || !mounted) return;
    }
    for (final p in parts) {
      p.run();
    }
    _dirty = false;
    done('Saved.', offline: !s.sync.online);
    if (mounted) Navigator.of(context).pop(true);
  }
}

const _freeNote = 'This boarder has a bed. As a day scholar the bed is freed, and you are asked before saving.';

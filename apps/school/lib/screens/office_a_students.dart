// Students: the admit form, the guardian invite, and what the student's page (student_page.dart) shares.
//
// Admitting: the student has no sign-in. One step sends students.admit (with the class), the
// curriculum's own number if it asks for one (identifiers.add, scheme = curriculum id; data/identifiers.dart) and the first guardian's invite
// (guardians.link by phone). The school gives the guardian their id, so until it answers the
// guardian shows from the outbox as "invite waiting to sync".

import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:typed_data' show Uint8List;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/find_person.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'fees_optional.dart';
import 'file_queue.dart' show choosePhoto, queuePhoto;
import 'office_a_common.dart';
import '../data/identifiers.dart';
import 'boarding_data.dart';
import 'records_data.dart' show boardingOn;

const genders = {1: 'Girl', 0: 'Boy'};
const studentStatus = {0: 'Active', 1: 'Transferred', 2: 'Graduated', 3: 'Left'};
const guardianKinds = {0: 'Mother', 1: 'Father', 2: 'Guardian', 3: 'Other relative'};

/// Classes with how many students each: (id, "7 Blue · 24 students").
List<(String, String)> classChoices(Db db) => [
  for (final r in db.select(
    'SELECT s.id, (SELECT count(*) FROM placements p WHERE p.stream = s.id AND p."left" IS NULL) AS n FROM streams s '
    'LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name',
  ))
    (hexOf(r['id']), '${streamName(db, hexOf(r['id']))} · ${plural(r['n'] as int, 'student')}'),
];

/// Guardian invites still in the outbox for a student (sent with guardians.link).
List<GuardiansLink> pendingLinks(Db db, String student) {
  final out = <GuardiansLink>[];
  for (final c in db.select('SELECT "values" FROM changes WHERE status IN (0, 1)')) {
    try {
      final v = jsonDecode((c['values'] as String?) ?? '{}') as Map;
      if (v['resource'] != 'guardians' || v['name'] != 'link') continue;
      final g = GuardiansLink.fromBuffer(base64.decode(v['args'] as String));
      if (hexOf(g.student) == student) out.add(g);
    } catch (_) {}
  }
  return out;
}

/// guardians.link: invites a guardian by phone for a student.
void linkGuardian(
  SchoolCtx s, {
  required String student,
  required String studentName,
  required String phone,
  required String name,
  required int kind,
  required bool primary,
  required bool fees,
  required bool pickup,
}) {
  s.sync.act(
    'guardians',
    'link',
    GuardiansLink(student: bytesOf(student), phone: phone, name: name, kind: Int64(kind), primary: primary, fees: fees, pickup: pickup),
    what: 'Add ${name.isEmpty ? phoneShort(phone) : name} as guardian of $studentName',
  );
}

/// students.admit into a class, shown on this device at once. Returns the new student's id.
Uint8List admitStudent(
  SchoolCtx s, {
  required String name,
  required int number,
  required int gender,
  required String stream,
  int? born,
  String? phone,
  String learner = '',
  CurriculumNumber? cn,
  int? lodging,
}) {
  final id = newId();
  final now = DateTime.now().millisecondsSinceEpoch;
  final own = cn == null ? '' : learner;
  s.sync.act(
    'students',
    'admit',
    StudentsAdmit(
      id: id,
      name: name,
      number: Int64(number),
      gender: Int64(gender),
      born: born == null ? null : Int64(born),
      stream: bytesOf(stream),
      phone: phone,
      identifier: own.isEmpty ? null : own,
      lodging: lodging == null ? null : Int64(lodging),
    ),
    what: 'Admit $name',
    local: (l) {
      l.put('students', {'id': id, 'name': name, 'number': number, 'gender': gender, 'born': born, 'status': 0, 'created': now, 'updated': now, 'lodging': lodging});
      l.put('placements', {'stream': bytesOf(stream), 'student': id, 'joined': now});
      if (own.isNotEmpty) l.put('identifiers', {'student': id, 'scheme': cn!.scheme, 'value': own, 'created': now});
    },
  );
  return id;
}

/// The new student's photo on the admit form: a round preview, Choose, then Change or Remove.
class PhotoChoice extends StatelessWidget {
  const PhotoChoice({super.key, required this.photo, required this.onPick, required this.onRemove});
  final Uint8List? photo;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Row(
      children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: onPick,
          child: photo == null
              ? Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: Tint.teal.bg, shape: BoxShape.circle),
                  child: Icon(LucideIcons.userPlus, size: 26, color: Tint.teal.fg),
                )
              : ClipOval(child: Image.memory(photo!, width: 72, height: 72, fit: BoxFit.cover)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(text: 'Photo', children: [TextSpan(text: ' (optional)', style: Ex.text(size: 14, color: Ex.muted))]),
                style: Ex.text(size: 14, weight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(onPressed: onPick, child: Text(photo == null ? 'Choose' : 'Change')),
                  if (photo != null) TextButton(onPressed: onRemove, child: const Text('Remove')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
}

/// The fees a new student may take: a switch for each, and a discount for the ones that are on.
class OptionalFeesCard extends StatelessWidget {
  const OptionalFeesCard({super.key, required this.fees, required this.on, required this.off, required this.discounts, required this.onSwitch, required this.onDiscount});
  final List<OptionalFee> fees;
  final Set<String> on;
  final Map<String, String> off;
  final bool discounts;
  final void Function(String fee, bool on) onSwitch;
  final void Function(String fee, String percent) onDiscount;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return FormCard(
      title: 'Fees that are not required',
      top: 22,
      children: [
        for (final f in fees) ...[
          FieldInput(
            key: ValueKey('take-${f.id}'),
            spec: FieldSpec('take', f.name, type: FieldType.checkbox, hint: '${s.cash(f.amount)} · ${f.termName}'),
            value: on.contains(f.id),
            onChanged: (v) => onSwitch(f.id, v == true),
          ),
          if (discounts && on.contains(f.id))
            FieldInput(
              key: ValueKey('off-${f.id}'),
              spec: const FieldSpec('off', 'Discount in percent', type: FieldType.number, placeholder: 'None', hint: 'For this term or year. It counts once approved.'),
              value: off[f.id] ?? '',
              onChanged: (v) => onDiscount(f.id, '${v ?? ''}'),
            ),
        ],
      ],
    );
  }
}

class AdmitPage extends StatefulWidget {
  const AdmitPage({super.key, this.stream});

  /// The class to admit into, already chosen (adding students from a class page).
  final String? stream;
  @override
  State<AdmitPage> createState() => _AdmitPageState();
}

class _AdmitPageState extends State<AdmitPage> {
  final _form = GlobalKey<FormState>();
  late final _v = <String, Object?>{'gender': '1', 'lodging': '0', 'kind': '0', 'primary': true, 'fees': true, 'pickup': true, 'stream': ?widget.stream};
  bool _dirty = false;
  Found? _g;
  Found? _own; // the student's own phone, to sign in (optional)
  Uint8List? _photo;

  /// The fees that are not required and were switched on, and the discount typed for each.
  final _takes = <String>{};
  final _off = <String, String>{};

  Future<void> _pickPhoto() async {
    final p = await choosePhoto(context, title: 'Photo of the student', max: 720);
    if (p == null || !mounted) return;
    setState(() {
      _photo = p;
      _dirty = true;
    });
  }

  void _set(String k, Object? v) => setState(() {
    _v[k] = v;
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    final next = ((s.db.value('SELECT max(number) FROM students') as int?) ?? 0) + 1;
    _v['number'] ??= '$next';
    final classes = classChoices(s.db);
    final canLink = s.access.anywhere('guardians', 'link');
    Widget f(FieldSpec spec) => FieldInput(spec: spec, value: _v[spec.name], onChanged: (v) => _set(spec.name, v));
    final student = FormCard(
      title: 'Student',
      top: wide ? 18 : 0,
      children: [
        if (s.access.anywhere('students', 'photo'))
          PhotoChoice(photo: _photo, onPick: _pickPhoto, onRemove: () => setState(() => _photo = null)),
        f(const FieldSpec('name', 'Full name', required: true)),
        f(FieldSpec('gender', 'Gender', type: FieldType.select, required: true, options: [for (final e in genders.entries) ('${e.key}', e.value)])),
        f(const FieldSpec('born', 'Date of birth', type: FieldType.date)),
        if (boardingOn(s.db)) f(FieldSpec('lodging', 'Day or boarding', type: FieldType.select, required: true, options: [for (var i = 0; i < lodgingWords.length; i++) ('$i', lodgingWords[i])])),
        f(const FieldSpec('number', 'Admission number', type: FieldType.number, required: true, hint: 'The next free number; you can change it')),
        f(FieldSpec('stream', 'Class', type: FieldType.select, required: true, options: classes)),
        if (numberForStream(s.db, _v['stream'] as String?) case final cn?)
          f(FieldSpec('learner', cn.label, type: cn.numeric ? FieldType.number : FieldType.text, hint: 'You can add it later from the student\'s page')),
        FindPerson(label: 'Student\'s own phone number', autofocus: false, onChanged: (g) => setState(() => _own = g)),
        Text(
          _own == null
              ? 'Optional: with a phone of their own, the student signs in to see their work, results and timetable.'
              : 'They get an invitation and sign in like anyone else.',
          style: Ex.mutedSmall,
        ),
      ],
    );
    final guardian = FormCard(
      title: 'First guardian',
      top: wide ? 0 : 22,
      children: [
        if (!canLink) const Note('You cannot invite guardians. Someone who can will add them from the student\'s page.', tint: Tint.amber),
        if (canLink) ...[
          FindPerson(label: 'Guardian\'s phone number', autofocus: false, onChanged: (g) => setState(() => _g = g)),
          if (_g == null) Text('Optional now: you can add guardians later from the student\'s page.', style: Ex.mutedSmall),
          if (_g != null) ...[
            if (_g!.needsName) f(const FieldSpec('gname', 'Their name', required: true)),
            f(FieldSpec('kind', 'Relationship', type: FieldType.select, required: true, options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)])),
            f(const FieldSpec('primary', 'Main contact', type: FieldType.checkbox)),
            f(const FieldSpec('fees', 'Pays fees', type: FieldType.checkbox)),
            f(const FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox)),
          ],
        ],
      ],
    );
    final fees = !s.access.anywhere('choices', 'in') ? const <OptionalFee>[] : optionalFees(s.db, _v['stream'] as String?);
    final optional = fees.isEmpty
        ? null
        : OptionalFeesCard(
            fees: fees,
            on: _takes,
            off: _off,
            discounts: s.access.anywhere('waivers', 'create'),
            onSwitch: (id, v) => setState(() {
              v ? _takes.add(id) : _takes.remove(id);
              _dirty = true;
            }),
            onDiscount: (id, v) => _off[id] = v,
          );
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Admit a student',
        actions: [
          Padding(
            padding: EdgeInsets.only(right: isWide(context) ? 0 : 12),
            child: Tip(icon: LucideIcons.userPlus, label: 'Admit', primary: true, onPressed: () => _submit(s, canLink && _g != null)),
          ),
        ],
        rail: wide ? narrow([guardian]) : const [],
        children: [student, ?optional, if (!wide) guardian],
      ),
    );
  }

  void _submit(SchoolCtx s, bool canLink) {
    if (!(_form.currentState?.validate() ?? false)) return;
    final name = (_v['name'] as String).trim();
    final number = int.tryParse('${_v['number']}'.trim());
    if (number == null || number < 1 || number > 99999) return toast('The admission number is a whole number from 1 to 99999.', bad: true);
    if (s.db.count('SELECT count(*) FROM students WHERE number = ?', [number]) > 0) return toast('Admission number $number is taken.', bad: true);
    final stream = _v['stream'] as String;
    final gender = int.parse(_v['gender'] as String);
    final born = _v['born'] as int?;
    final cn = numberForStream(s.db, _v['stream'] as String?);
    final learner = cn == null ? '' : ('${_v['learner'] ?? ''}').trim();
    if (cn?.check(learner) case final bad?) return toast(bad, bad: true);
    if (cn != null && learner.isNotEmpty && s.db.count('SELECT count(*) FROM identifiers WHERE scheme = ? AND value = ?', [cn.scheme, learner]) > 0) {
      return toast('Another student already has ${cn.label.toLowerCase()} $learner.', bad: true);
    }
    // Only what this class may take: the class can change after a fee was switched on.
    final takes = [
      if (s.access.anywhere('choices', 'in'))
        for (final f in optionalFees(s.db, stream)) if (_takes.contains(f.id)) f,
    ];
    final off = <String, int>{};
    for (final f in takes) {
      final typed = (_off[f.id] ?? '').trim();
      if (typed.isEmpty || !s.access.anywhere('waivers', 'create')) continue;
      final p = int.tryParse(typed);
      if (p == null || p < 1 || p > 100) return toast('The discount on ${f.name} is a whole number from 1 to 100.', bad: true);
      off[f.id] = p;
    }
    final id = admitStudent(s, name: name, number: number, gender: gender, born: born, stream: stream, phone: _own?.phone, learner: learner, cn: cn, lodging: boardingOn(s.db) ? int.tryParse('${_v['lodging']}') : null);
    for (final f in takes) {
      takeFee(s, student: id, fee: f.fee, on: true, what: 'Added ${f.name} for $name');
      if (off[f.id] case final p?) discountFee(s, student: id, fee: f, percent: p, who: name);
    }
    // Kept on this device and sent after the admission, also when that is later.
    if (_photo case final photo?) unawaited(queuePhoto(s.sync, 'students/${hexOf(id)}/photo', photo));
    if (canLink) {
      linkGuardian(
        s,
        student: hexOf(id),
        studentName: name,
        phone: _g!.phone,
        name: _g!.exists ? '' : (_v['gname'] as String).trim(),
        kind: int.parse(_v['kind'] as String),
        primary: _v['primary'] == true,
        fees: _v['fees'] == true,
        pickup: _v['pickup'] == true,
      );
    }
    _dirty = false;
    final her = gender == 1 ? 'Her' : 'His';
    done('$name admitted.${canLink ? ' $her guardian has been ${_g!.exists ? 'added' : 'invited'}.' : ''}', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
}

/// Adds a guardian to a student: phone first (looked up, limited), then only what is missing.
class GuardianInvitePage extends StatefulWidget {
  const GuardianInvitePage({super.key, required this.student, required this.studentName});
  final String student;
  final String studentName;
  @override
  State<GuardianInvitePage> createState() => _GuardianInvitePageState();
}

class _GuardianInvitePageState extends State<GuardianInvitePage> {
  final _form = GlobalKey<FormState>();
  final _v = <String, Object?>{'kind': '0', 'fees': true, 'pickup': true};
  Found? _g;
  bool _dirty = false;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final g = _g;
    final already = g?.id != null && s.db.count('SELECT count(*) FROM guardians WHERE student = ? AND user = ?', [bytesOf(widget.student), bytesOf(g!.id!)]) > 0;
    final ready = g != null && !already;
    if (s.db.count('SELECT count(*) FROM guardians WHERE student = ? AND "primary" = 1', [bytesOf(widget.student)]) == 0) _v['primary'] ??= true;
    Widget f(FieldSpec spec) => FieldInput(
      spec: spec,
      value: _v[spec.name],
      onChanged: (v) => setState(() {
        _v[spec.name] = v;
        _dirty = true;
      }),
    );
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Add a guardian',
        subtitle: 'Of ${widget.studentName}',
        actions: [
          Padding(
            padding: EdgeInsets.only(right: isWide(context) ? 0 : 12),
            child: Tip(
              icon: g?.exists == true ? LucideIcons.userCheck : LucideIcons.send,
              label: g?.exists == true ? 'Add as a guardian' : 'Send the invite',
              primary: true,
              onPressed: ready ? () => _submit(s) : null,
            ),
          ),
        ],
        children: formWidth([
          FormCard(
            top: isWide(context) ? 18 : 0,
            children: [
              FindPerson(onChanged: (v) => setState(() => _g = v)),
              if (already) Note('${g.name ?? 'They'} is already a guardian of ${widget.studentName}.', tint: Tint.amber),
            ],
          ),
          if (ready)
            FormCard(
              title: 'Guardian of ${widget.studentName}',
              children: [
                if (g.needsName) f(const FieldSpec('name', 'Their name', required: true)),
                f(FieldSpec('kind', 'Relationship', type: FieldType.select, required: true, options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)])),
                f(const FieldSpec('primary', 'Main contact', type: FieldType.checkbox)),
                f(const FieldSpec('fees', 'Pays fees', type: FieldType.checkbox)),
                f(const FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox)),
              ],
            ),
        ]),
      ),
    );
  }

  void _submit(SchoolCtx s) {
    if (!(_form.currentState?.validate() ?? false)) return;
    final g = _g!;
    final name = g.exists ? '' : ((_v['name'] as String?) ?? '').trim();
    linkGuardian(
      s,
      student: widget.student,
      studentName: widget.studentName,
      phone: g.phone,
      name: name,
      kind: int.tryParse('${_v['kind']}') ?? 0,
      primary: _v['primary'] == true,
      fees: _v['fees'] == true,
      pickup: _v['pickup'] == true,
    );
    _dirty = false;
    final who = g.name ?? (name.isEmpty ? phoneShort(g.phone) : name);
    done(g.exists ? '$who added as a guardian.' : 'Invite sent to $who.', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
}

/// The name this device has for a phone number, if any.
String? nameFor(BuildContext context, String phone) => School.of(context).db.value('SELECT name FROM users WHERE phone = ?', [phone]) as String?;

/// What keeps a student from being deleted (the engine's student_has_records), as plain words.
List<String> studentRecords(Db db, String student) {
  final id = bytesOf(student);
  const kinds = {'results': 'marks', 'invoices': 'invoices', 'payments': 'payments', 'reports': 'report cards', 'incidents': 'incidents'};
  return [
    for (final e in kinds.entries)
      if (_countSafe(db, 'SELECT count(*) FROM ${e.key} WHERE student = ?', [id]) > 0) e.value,
  ];
}

int _countSafe(Db db, String sql, List<Object?> args) {
  try {
    return db.count(sql, args);
  } catch (_) {
    return 0; // a table this device does not keep
  }
}

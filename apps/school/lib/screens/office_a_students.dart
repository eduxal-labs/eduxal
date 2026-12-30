// Students: the admit form and one student's page for staff.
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
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/find_person.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/photo.dart';
import '../idcard/idcard_view.dart' show StudentIdPage, mayShowIdCard;
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'fees_optional.dart';
import 'file_queue.dart' show queuePhoto;
import 'office_a_common.dart';
import 'invoices_send.dart' show owing, sendOne;
import 'student_signin.dart';
import '../data/identifiers.dart';
import 'children_screens.dart' show After;
import 'office_students.dart';
import 'records.dart' show recordsOfStudent;
import 'transfers.dart';
import 'boarding_data.dart';
import 'boarding_house.dart' show placeStudent;
import 'records_data.dart' show boardingOn;
import 'records_kit.dart' show RIcons, pickAction;
import 'students_actions.dart';
import 'grades_class.dart' show confirmDelete;
import 'office_b_common.dart' show inform;
import 'subjects.dart' show StudentSubjects;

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
    final p = await pickPortrait();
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

/// One student for staff: class now and before, guardians (with who is the main contact, pays and
/// may collect), official numbers, balance. Move class, add a guardian, add a number.
class StudentPage extends StatelessWidget {
  const StudentPage({super.key, required this.student, this.release = false});
  final String student;

  /// Development: open "Transfer to another school" once the page is up.
  final bool release;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(student);
    return SchoolWatch(
      tables: {...studentTables, 'beds', 'cubes', 'houses', 'keeping'},
      query: (db, s) => (
        st: db.first('SELECT st.*, $balanceSql AS balance FROM students st WHERE st.id = ?', [id]),
        places: db.select('SELECT stream, joined, "left" FROM placements WHERE student = ? ORDER BY joined DESC', [id]),
        guardians: db.select(
          'SELECT g.*, u.name, u.phone, m.status AS member FROM guardians g JOIN users u ON u.id = g.user LEFT JOIN memberships m ON m.user = g.user WHERE g.student = ? ORDER BY g."primary" DESC, u.name',
          [id],
        ),
        ids: db.select('SELECT scheme, value FROM identifiers WHERE student = ? ORDER BY scheme', [id]),
        pending: pendingLinks(db, student),
        waitPlaces: waitingIds(db, 'placements'),
        transfer: transferFor(db, student),
        bed: db.first('SELECT b.id, h.name AS hname, c.name AS cname FROM beds b JOIN cubes c ON c.id = b.cube JOIN houses h ON h.id = c.house WHERE b.student = ? AND b."left" IS NULL', [id]),
      ),
      builder: (context, d) {
        final st = d.st;
        if (st == null) {
          return const DrillPage(
            title: 'Student',
            children: [Note('This student is no longer on this device.', tint: Tint.muted)],
          );
        }
        final name = st['name'] as String;
        final wide = isWide(context);
        final current = d.places.where((p) => p['left'] == null).firstOrNull;
        final klass = current == null ? 'No class' : streamName(s.db, hexOf(current['stream']));
        final balance = (st['balance'] as int?) ?? 0;
        final a = s.access;
        final chain = <Place>[(scope: Scope.student, object: student), if (current != null) (scope: Scope.stream, object: hexOf(current['stream']))];
        final canMove = a.can('placements', current == null ? 'place' : 'move', chain);
        final canLink = a.can('guardians', 'link', chain);
        final canFlags = a.can('guardians', 'flags', chain);
        final canUnlink = a.can('guardians', 'unlink', chain);
        final canEnd = current != null && a.can('placements', 'end', chain) && s.db.value('SELECT subject FROM streams WHERE id = ?', [current['stream']]) == null;
        final canRemoveId = a.can('identifiers', 'remove', chain);
        final canDelete = a.can('students', 'delete', chain);
        final inApp = d.guardians.where((g) => g['member'] == 1).length;
        final canPhoto = a.can('students', 'photo', chain);
        final canEdit = a.can('students', 'edit', chain);
        final canStatus = a.can('students', 'status', chain);
        final status = (st['status'] as int?) ?? 0;
        final canRelease = status == 0 && d.transfer?.open != true && a.can('transfers', 'release', chain);
        // day scholar or boarder: shown only where the school has boarding
        final boarding = boardingOn(s.db);
        final boarder = st['lodging'] == 1 || (st['lodging'] == null && d.bed != null);
        final canLodge = boarding && status == 0 && a.can('students', 'lodging', chain);
        final canPlaceBed = boarding && status == 0 && boarder && d.bed == null && (a.can('beds', 'place', chain) || a.can('beds', 'fill', chain));
        String flags(Map<String, Object?> g) => [if (g['primary'] == 1) 'main contact', if (g['fees'] == 1) 'pays fees', if (g['pickup'] == 1) 'may collect'].join(', ');
        final guardians = Group(
          title: 'Guardians',
          count: d.guardians.length + d.pending.length,
          empty: 'No guardian yet. Invite one so the family gets the app.',
          trailing: canLink ? PlusButton(tooltip: 'Invite a guardian', onPressed: () => _addGuardian(context, name), make: Make('guardians', context: {'student': student})) : null,
          children: [
            for (final g in d.guardians)
              Item(
                icon: Icons.family_restroom_outlined,
                leading: PersonPhoto(kind: PersonKind.user, id: hexOf(g['user']), name: g['name'] as String, size: 36),
                title: g['name'] as String,
                tag: g['member'] == 1 ? null : 'Not in the app yet',
                tagTint: Tint.amber,
                meta: '${guardianKinds[g['kind']] ?? 'Guardian'} · ${phoneShort(g['phone'] as String?)}${flags(g).isEmpty ? '' : ' · ${flags(g)}'}',
                onTap: canFlags || canUnlink ? () => _guardian(context, name, g, canFlags: canFlags, canUnlink: canUnlink) : null,
              ),
            for (final p in d.pending)
              Item(
                icon: Icons.person_add_alt,
                tint: Tint.amber,
                title: p.name.isEmpty ? (nameFor(context, p.phone) ?? phoneShort(p.phone)) : p.name,
                waiting: true,
                meta: '${guardianKinds[p.kind.toInt()] ?? 'Guardian'} · ${phoneShort(p.phone)} · invite goes out when the school confirms',
              ),
          ],
        );
        final history = Group(
          title: 'Classes',
          count: d.places.length,
          empty: 'Not placed in a class.',
          children: [
            for (final p in d.places)
              Item(
                icon: Icons.groups_outlined,
                tint: p['left'] == null ? Tint.teal : Tint.muted,
                title: streamName(s.db, hexOf(p['stream'])),
                waiting: p['left'] == null && d.waitPlaces.contains(hexOf(p['stream'])),
                meta: p['left'] == null ? 'Since ${date(p['joined'] as int?)} · now' : '${date(p['joined'] as int?)} to ${date(p['left'] as int?)}',
                trailing: canEnd && p['left'] == null
                    ? Tip(icon: LucideIcons.logOut, label: 'Take $name out of this class', size: 16, onPressed: () => _endPlace(context, name, hexOf(p['stream'])))
                    : null,
              ),
          ],
        );
        final detailRows = <Widget>[
          ?signInItem(context, student: student, name: name.split(' ').first, user: st['user'], chain: chain),
          for (final i in d.ids)
            if (curriculumNumbers(s.db).where((c) => c.scheme == i['scheme']).firstOrNull case final cn? when cn.check(i['value'] as String) != null)
              // saved before the curriculum turned to whole numbers: kept, but flagged
              Item(
                icon: Icons.badge_outlined,
                tint: Tint.amber,
                title: i['value'] as String,
                meta: '${cn.label} · not a whole number, needs a fix',
                onTap: a.can('identifiers', 'edit', chain) || canRemoveId
                    ? () => _number(context, name, i, a.can('identifiers', 'edit', chain) ? cn : null, canRemove: canRemoveId)
                    : null,
              )
            else
              Item(
                icon: Icons.badge_outlined,
                title: i['value'] as String,
                meta: schemeLabel(s.db, i['scheme'] as String),
                onTap: (a.can('identifiers', 'edit', chain) && curriculumNumbers(s.db).any((c) => c.scheme == i['scheme'])) || canRemoveId
                    ? () => _number(
                        context,
                        name,
                        i,
                        a.can('identifiers', 'edit', chain) ? curriculumNumbers(s.db).where((c) => c.scheme == i['scheme']).firstOrNull : null,
                        canRemove: canRemoveId,
                      )
                    : null,
              ),
          if (numberForStream(s.db, current == null ? null : hexOf(current['stream'])) case final cn?
              when a.can('identifiers', 'add', chain) && !d.ids.any((i) => i['scheme'] == cn.scheme))
            Item(
              icon: Icons.badge_outlined,
              tint: Tint.muted,
              title: 'No ${cn.label.toLowerCase()} yet',
              meta: 'Asked for by the curriculum · optional',
              trailing: PlusButton(tooltip: 'Add ${cn.label.toLowerCase()}', onPressed: () => _addNumber(context, name, cn)),
            ),
        ];
        final flagged = d.ids.where((i) => curriculumNumbers(s.db).any((c) => c.scheme == i['scheme'] && c.check(i['value'] as String) != null)).length;
        final notInApp = d.guardians.length - inApp;
        final canSend = balance > 0 && a.anywhere('invoices', 'send');
        final page = DetailPage(
          kind: 'Student',
          hero: DetailHero(
            leading: StudentPhoto(student: student, name: name, size: wide ? 56 : 72, stamp: st['photo'] as int?),
            title: name,
            subtitle: status == 0 ? '$klass · admission ${st['number']}' : '${studentStatus[status] ?? 'Not active'} · admission ${st['number']}',
            closeRoom: false,
          ),
          attention: [
            if (balance > 0) (text: '${s.cash(balance)} owed to the school', tone: Tone.bad),
            if (current == null && status == 0) (text: 'Not placed in a class', tone: Tone.wait),
            if (boarding && status == 0 && boarder && d.bed == null) (text: 'Boarder with no bed yet', tone: Tone.wait),
            if (d.guardians.isEmpty && d.pending.isEmpty) (text: 'No guardian yet', tone: Tone.wait),
            if (notInApp > 0) (text: notInApp == 1 ? '1 guardian is not in the app yet' : '$notInApp guardians are not in the app yet', tone: Tone.wait),
            if (flagged > 0) (text: 'A curriculum number is not a whole number', tone: Tone.wait),
          ],
          actions: [
            if (canMove)
              Tip(
                icon: Icons.swap_horiz,
                label: current == null ? 'Place in class' : 'Move class',
                primary: true,
                onPressed: () => _move(context, name, current == null ? null : hexOf(current['stream'])),
              ),
            if (canSend)
              Tip(
                icon: LucideIcons.send,
                label: 'Invoice',
                onPressed: () {
                  final o = owing(s.db, student: student);
                  if (o.isNotEmpty) sendOne(context, o.first);
                },
              ),
            if (canLodge) Tip(icon: RIcons.bed, label: 'Day or boarding', onPressed: () => _lodging(context, name, boarder, d.bed != null)),
            if (canPlaceBed) Tip(icon: LucideIcons.bedDouble, label: 'Place in a cube', onPressed: () => placeStudent(context, student, name)),
            if (mayShowIdCard(s, student, chain)) Tip(icon: LucideIcons.idCard, label: 'ID', onPressed: () => go(context, StudentIdPage(student: student))),
            if (canEdit) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(context, st)),
            if (canPhoto)
              Tip(
                icon: Icons.photo_camera_outlined,
                label: st['photo'] == null ? 'Add a photo' : 'Change photo',
                onPressed: () => changeStudentPhoto(context, student: student, name: name),
              ),
            if (canPhoto && st['photo'] != null)
              Tip(
                icon: LucideIcons.imageOff,
                label: 'Remove',
                onPressed: () => removeStudentPhoto(context, student: student, name: name),
              ),
            if (canRelease)
              Tip(
                icon: LucideIcons.arrowRightLeft,
                label: 'Transfer',
                onPressed: () => openRelease(context, student: student, name: name),
              ),
            if (canStatus) Tip(icon: Icons.flag_outlined, label: 'Status', danger: true, onPressed: () => _status(context, name, status)),
            if (canDelete) Tip(icon: LucideIcons.trash2, label: 'Delete', danger: true, onPressed: () => _delete(context, name, d.places, d.guardians, d.ids)),
          ],
          facts: [
            KeyFact('Balance', s.cash(balance), tone: balance > 0 ? Tone.bad : Tone.ok),
            KeyFact('Guardians in the app', '$inApp of ${d.guardians.length}', tone: d.guardians.isNotEmpty && inApp == 0 ? Tone.wait : null),
          ],
          details: [
            ('Admission number', '${st['number']}'),
            ('Admitted', date(st['created'] as int?)),
            ('Gender', genders[st['gender']] ?? 'Not given'),
            if (boarding) ('Day or boarding', lodgingWords[boarder ? 1 : 0]),
            ('Date of birth', st['born'] == null ? 'Not given' : date(st['born'] as int)),
          ],
          detailRows: detailRows,
          children: [?transferGroup(context, d.transfer, chain), guardians, history, StudentSubjects(student: student), recordsOfStudent(context, student)],
        );
        return release
            ? After(
                when: canRelease,
                run: (c) => openRelease(c, student: student, name: name),
                child: page,
              )
            : page;
      },
    );
  }

  Future<void> _edit(BuildContext context, Map<String, Object?> st) async {
    final s = School.of(context);
    final name0 = st['name'] as String;
    await openForm(
      context,
      title: 'Edit $name0',
      submit: 'Save',
      fields: [
        FieldSpec('name', 'Full name', required: true, value: name0, max: 80),
        FieldSpec('number', 'Admission number', type: FieldType.number, required: true, value: '${st['number']}'),
        FieldSpec('gender', 'Gender', type: FieldType.select, required: true, value: '${st['gender']}', options: [for (final e in genders.entries) ('${e.key}', e.value)]),
        FieldSpec('born', 'Date of birth', type: FieldType.date, value: st['born']),
      ],
      onSubmit: (v) async {
        final name = v.text('name')!.trim();
        final number = int.tryParse('${v.text('number')}'.trim());
        if (number == null || number < 1 || number > 99999) throw ApiError(400, 'number', 'The admission number is a whole number from 1 to 99999.');
        if (number != st['number'] && s.db.count('SELECT count(*) FROM students WHERE number = ?', [number]) > 0) {
          throw ApiError(409, 'number_taken', 'Admission number $number is taken.');
        }
        final gender = int.parse(v.text('gender')!);
        final born = v.ms('born');
        s.sync.act(
          'students',
          'edit',
          StudentsEdit(
            id: bytesOf(student),
            name: name == name0 ? null : name,
            number: number == st['number'] ? null : Int64(number),
            gender: gender == st['gender'] ? null : Int64(gender),
            born: born == null || born == st['born'] ? null : Int64(born),
            clear_6: [if (born == null && st['born'] != null) Int64(5)],
          ),
          what: 'Edit $name0\'s details',
          local: (l) =>
              l.put('students', {'id': bytesOf(student), 'name': name, 'number': number, 'gender': gender, 'born': born, 'updated': DateTime.now().millisecondsSinceEpoch}),
        );
        done('Details saved.', offline: !s.sync.online);
      },
    );
  }

  /// Day scholar or boarder. A boarder with a bed who becomes a day scholar gives the bed up, after a question.
  Future<void> _lodging(BuildContext context, String name, bool boarder, bool hasBed) async {
    final s = School.of(context);
    final to = await pickAction(context, title: 'Day or boarding', note: '$name is a ${lodgingWords[boarder ? 1 : 0].toLowerCase()} now.', actions: [if (boarder) ('0', 'Make a day scholar') else ('1', 'Make a boarder')]);
    if (to == null || !context.mounted) return;
    final l = int.parse(to);
    var free = false;
    if (l == 0 && hasBed) {
      if (!s.access.anywhere('beds', 'end')) return toast('You may not free $name\'s bed.', bad: true);
      final ok = await confirm(context, title: 'Make $name a day scholar?', body: '$name gives up the bed and no longer sleeps in a cube.', yes: 'Free the bed', danger: true);
      if (!ok) return;
      free = true;
    }
    setLodging(s, [student], l, free: free);
    done('$name is now a ${lodgingWords[l].toLowerCase()}.', offline: !s.sync.online);
  }

  Future<void> _status(BuildContext context, String name, int now) async {
    final s = School.of(context);
    final to = await pickOne<int>(
      context,
      title: 'Status of $name',
      options: [
        if (now != 0) (0, 'Active', 'Back at the school'),
        if (now != 2) (2, 'Graduated', 'Finished their last grade here'),
        if (now != 3) (3, 'Left', 'No longer at the school'),
      ],
    );
    if (to == null || !context.mounted) return;
    if (to != 0) {
      final ok = await confirm(
        context,
        title: 'Mark $name as ${studentStatus[to]!.toLowerCase()}?',
        body: 'Their records stay. They leave class lists and new invoices. To move them to another school, use a transfer instead.',
        yes: 'Confirm',
      );
      if (!ok) return;
    }
    s.sync.act(
      'students',
      'status',
      StudentsStatus(id: bytesOf(student), status: Int64(to)),
      what: 'Mark $name as ${studentStatus[to]!.toLowerCase()}',
      local: (l) => l.put('students', {'id': bytesOf(student), 'status': to, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('$name is now ${studentStatus[to]!.toLowerCase()}.', offline: !s.sync.online);
  }

  Future<void> _move(BuildContext context, String name, String? from) async {
    final s = School.of(context);
    final choices = [
      for (final c in classChoices(s.db))
        if (c.$1 != from) c,
    ];
    final to = await openSheet<String>(
      context,
      title: from == null ? 'Place $name in' : 'Move $name to',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (from != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Now in ${streamName(s.db, from)}. Their marks and attendance stay with them.', style: Ex.text(size: 14, color: kMuted)),
            ),
          for (final ch in choices) Item(icon: Icons.groups_outlined, title: ch.$2.split(' · ').first, meta: ch.$2.split(' · ').last, onTap: () => Navigator.of(c).pop(ch.$1)),
        ],
      ),
    );
    if (to == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final where = streamName(s.db, to);
    if (from == null) {
      s.sync.act(
        'placements',
        'place',
        PlacementsPlace(stream: bytesOf(to), student: bytesOf(student)),
        what: 'Place $name in $where',
        local: (l) => l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now}),
      );
    } else {
      s.sync.act(
        'placements',
        'move',
        PlacementsMove(student: bytesOf(student), from: bytesOf(from), to: bytesOf(to)),
        what: 'Move $name from ${streamName(s.db, from)} to $where',
        local: (l) {
          l.put('placements', {'stream': bytesOf(from), 'student': bytesOf(student), 'left': now});
          l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now, 'left': null});
        },
      );
    }
    done('$name is now in $where.', offline: !s.sync.online);
  }

  /// A guardian row: edit the relationship and what they may do, or unlink them from this student.
  Future<void> _guardian(BuildContext context, String name, Map<String, Object?> g, {required bool canFlags, required bool canUnlink}) async {
    final who = g['name'] as String;
    final pick = canFlags && canUnlink
        ? await pickOne<int>(
            context,
            title: who,
            options: [(0, 'Edit relationship and permissions', 'Main contact, pays fees, may collect'), (1, 'Remove as guardian', 'They no longer see $name in their app')],
          )
        : (canFlags ? 0 : 1);
    if (pick == null || !context.mounted) return;
    final s = School.of(context);
    final key = {'student': bytesOf(student), 'user': g['user']};
    if (pick == 1) {
      final ok = await confirm(
        context,
        title: 'Remove $who as a guardian of $name?',
        body: 'They stop seeing $name in their app. Payments they made stay on record.',
        yes: 'Remove',
        danger: true,
      );
      if (!ok || !context.mounted) return;
      s.sync.act(
        'guardians',
        'unlink',
        GuardiansUnlink(student: bytesOf(student), user: g['user'] as List<int>),
        what: 'Remove $who as a guardian of $name',
        local: (l) => l.remove('guardians', key),
      );
      done('$who is no longer a guardian of $name.', offline: !s.sync.online);
      return;
    }
    await openForm(
      context,
      title: '$who for $name',
      submit: 'Save',
      fields: [
        FieldSpec(
          'kind',
          'Relationship',
          type: FieldType.select,
          required: true,
          value: '${g['kind'] ?? 0}',
          options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)],
        ),
        FieldSpec('primary', 'Main contact', type: FieldType.checkbox, value: g['primary'] == 1),
        FieldSpec('fees', 'Pays fees', type: FieldType.checkbox, value: g['fees'] == 1),
        FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox, value: g['pickup'] == 1),
      ],
      onSubmit: (v) async {
        final kind = int.tryParse(v.text('kind') ?? '') ?? 0;
        final primary = v.flag('primary'), fees = v.flag('fees'), pickup = v.flag('pickup');
        final now = DateTime.now().millisecondsSinceEpoch;
        s.sync.act(
          'guardians',
          'flags',
          GuardiansFlags(student: bytesOf(student), user: g['user'] as List<int>, kind: Int64(kind), primary: primary, fees: fees, pickup: pickup),
          what: 'Edit $who as a guardian of $name',
          local: (l) {
            // one main contact: the engine clears the others too
            if (primary) {
              for (final o in s.db.select('SELECT user FROM guardians WHERE student = ? AND "primary" = 1 AND user <> ?', [bytesOf(student), g['user']])) {
                l.put('guardians', {'student': bytesOf(student), 'user': o['user'], 'primary': 0, 'updated': now});
              }
            }
            l.put('guardians', {...key, 'kind': kind, 'primary': primary ? 1 : 0, 'fees': fees ? 1 : 0, 'pickup': pickup ? 1 : 0, 'updated': now});
          },
        );
        done('Saved.', offline: !s.sync.online);
      },
    );
  }

  /// An official number: change it (curriculum numbers only) or remove it.
  Future<void> _number(BuildContext context, String name, Map<String, Object?> i, CurriculumNumber? cn, {required bool canRemove}) async {
    final s = School.of(context);
    final label = cn?.label ?? schemeLabel(s.db, i['scheme'] as String);
    final pick = cn != null && canRemove
        ? await pickOne<int>(context, title: label, options: [(0, 'Change the number', null), (1, 'Remove the number', null)])
        : (cn != null ? 0 : 1);
    if (pick == null || !context.mounted) return;
    if (pick == 0) return _addNumber(context, name, cn!, edit: true, value: i['value'] as String);
    final ok = await confirm(
      context,
      title: 'Remove $name\'s ${label.toLowerCase()}?',
      body: '${i['value']} is taken off their record. You can add it again later.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'identifiers',
      'remove',
      IdentifiersRemove(student: bytesOf(student), scheme: i['scheme'] as String),
      what: 'Remove $name\'s ${label.toLowerCase()}',
      local: (l) => l.remove('identifiers', {'student': bytesOf(student), 'scheme': i['scheme']}),
    );
    done('${label[0].toUpperCase()}${label.substring(1)} removed.', offline: !s.sync.online);
  }

  /// Takes the student out of a class without placing them in another.
  Future<void> _endPlace(BuildContext context, String name, String stream) async {
    final s = School.of(context);
    final where = streamName(s.db, stream);
    final ok = await confirm(
      context,
      title: 'Take $name out of $where?',
      body: 'They leave the class list. Their marks and attendance stay with them.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'placements',
      'end',
      PlacementsEnd(stream: bytesOf(stream), student: bytesOf(student)),
      what: 'Take $name out of $where',
      local: (l) => l.put('placements', {'stream': bytesOf(stream), 'student': bytesOf(student), 'left': DateTime.now().millisecondsSinceEpoch}),
    );
    done('$name is no longer in $where.', offline: !s.sync.online);
  }

  /// Deletes a wrong admission. The engine refuses once the student has results, invoices, payments,
  /// reports or incidents, so the same check runs here first and explains instead.
  Future<void> _delete(BuildContext context, String name, List<Map<String, Object?>> places, List<Map<String, Object?>> guardians, List<Map<String, Object?>> ids) async {
    final s = School.of(context);
    final records = studentRecords(s.db, student);
    if (records.isNotEmpty) {
      await inform(
        context,
        title: '$name can\'t be deleted',
        body: 'Only a wrong admission with no records can be deleted, and $name has ${records.join(', ')}. To take them off the lists, change their status to Left instead.',
      );
      return;
    }
    final ok = await confirmDelete(
      context,
      name: name,
      title: 'Delete $name?',
      body: 'This removes the admission with their classes, guardians, numbers and attendance. It can\'t be undone.',
      yes: 'Delete',
      typed: guardians.isNotEmpty || places.isNotEmpty,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'students',
      'delete',
      StudentsDelete(id: bytesOf(student)),
      what: 'Delete $name',
      local: (l) {
        for (final p in places) {
          l.remove('placements', {'stream': p['stream'], 'student': bytesOf(student)});
        }
        for (final g in guardians) {
          l.remove('guardians', {'student': bytesOf(student), 'user': g['user']});
        }
        for (final i in ids) {
          l.remove('identifiers', {'student': bytesOf(student), 'scheme': i['scheme']});
        }
        l.remove('students', {'id': bytesOf(student)});
      },
    );
    done('$name deleted.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }

  Future<void> _addGuardian(BuildContext context, String name) => go(context, GuardianInvitePage(student: student, studentName: name));

  Future<void> _addNumber(BuildContext context, String name, CurriculumNumber cn, {bool edit = false, String? value}) async {
    final s = School.of(context);
    final scheme = cn.scheme;
    await openForm(
      context,
      title: '${cn.label} for $name',
      submit: 'Save',
      fields: [FieldSpec('value', cn.label, type: cn.numeric ? FieldType.number : FieldType.text, required: true, max: 40, value: value)],
      onSubmit: (v) async {
        if (cn.check(v.text('value') ?? '') case final bad?) throw ApiError(0, 'bad_args', bad);
        if (s.db.count('SELECT count(*) FROM identifiers WHERE scheme = ? AND value = ? AND student <> ?', [scheme, v.text('value'), bytesOf(student)]) > 0) {
          throw ApiError(0, 'identifier_taken', 'Another student already has ${cn.label.toLowerCase()} ${v.text('value')}.');
        }
        s.sync.act(
          'identifiers',
          edit ? 'edit' : 'add',
          edit
              ? IdentifiersEdit(student: bytesOf(student), scheme: scheme, value: v.text('value'))
              : IdentifiersAdd(student: bytesOf(student), scheme: scheme, value: v.text('value')),
          what: '${edit ? 'Change' : 'Add'} $name\'s ${cn.label.toLowerCase()}',
          local: (l) => l.put('identifiers', {'student': bytesOf(student), 'scheme': scheme, 'value': v.text('value'), 'created': DateTime.now().millisecondsSinceEpoch}),
        );
        done('${cn.label} saved.', offline: !s.sync.online);
      },
    );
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

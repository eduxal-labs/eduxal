// Students: the admit form and one student's page for staff.
//
// Admitting: the student has no sign-in. One step sends students.admit (with the class), the
// official learner number if given (identifiers.add) and the first guardian's invite
// (guardians.link by phone). The school gives the guardian their id, so until it answers the
// guardian shows from the outbox as "invite waiting to sync".

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'office_a_common.dart';
import 'office_a_people.dart' show normalPhone;
import 'office_students.dart';

const genders = {1: 'Girl', 0: 'Boy'};
const guardianKinds = {0: 'Mother', 1: 'Father', 2: 'Guardian', 3: 'Other relative'};

/// The official learner number's scheme for the school's country.
String learnerScheme(SchoolCtx s) => s.currency == 'KSh' ? 'UPI' : 'Learner number';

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
void linkGuardian(SchoolCtx s, {required String student, required String studentName, required String phone, required String name, required int kind, required bool primary, required bool fees, required bool pickup}) {
  s.sync.act(
    'guardians',
    'link',
    GuardiansLink(student: bytesOf(student), phone: phone, name: name, kind: Int64(kind), primary: primary, fees: fees, pickup: pickup),
    what: 'Invite $name as guardian of $studentName',
  );
}

class AdmitPage extends StatefulWidget {
  const AdmitPage({super.key});
  @override
  State<AdmitPage> createState() => _AdmitPageState();
}

class _AdmitPageState extends State<AdmitPage> {
  final _form = GlobalKey<FormState>();
  final _v = <String, Object?>{'gender': '1', 'kind': '0', 'primary': true, 'fees': true, 'pickup': true};
  bool _dirty = false;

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
        f(const FieldSpec('name', 'Full name', required: true)),
        f(FieldSpec('gender', 'Gender', type: FieldType.select, required: true, options: [for (final e in genders.entries) ('${e.key}', e.value)])),
        f(const FieldSpec('born', 'Date of birth', type: FieldType.date)),
        f(const FieldSpec('number', 'Admission number', type: FieldType.number, required: true, hint: 'The next free number; you can change it')),
        f(FieldSpec('stream', 'Class', type: FieldType.select, required: true, options: classes)),
        f(FieldSpec('learner', 'Official learner number', hint: 'Optional · for example UPI in Kenya')),
      ],
    );
    final guardian = FormCard(
      title: 'First guardian',
      top: wide ? 0 : 22,
      children: [
        if (!canLink) const Note('You cannot invite guardians. Someone who can will add them from the student\'s page.', tint: Tint.amber),
        if (canLink) ...[
          f(const FieldSpec('phone', 'Phone number', type: FieldType.tel, required: true, hint: 'They sign in with it and get an SMS now', placeholder: '+254 7')),
          f(const FieldSpec('gname', 'Their name', required: true)),
          f(FieldSpec('kind', 'Relationship', type: FieldType.select, required: true, options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)])),
          f(const FieldSpec('primary', 'Main contact', type: FieldType.checkbox)),
          f(const FieldSpec('fees', 'Pays fees', type: FieldType.checkbox)),
          f(const FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox)),
        ],
      ],
    );
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Admit a student',
        subtitle: 'Students do not sign in. Their guardians do.',
        action: canLink ? 'Admit and invite guardian' : 'Admit',
        onAction: () => _submit(s, canLink),
        rail: wide ? narrow([guardian]) : const [],
        children: [student, if (!wide) guardian],
      ),
    );
  }

  void _submit(SchoolCtx s, bool canLink) {
    if (!(_form.currentState?.validate() ?? false)) return;
    final name = (_v['name'] as String).trim();
    final number = int.tryParse('${_v['number']}'.trim());
    if (number == null) return toast('The admission number must be a number.', bad: true);
    if (s.db.count('SELECT count(*) FROM students WHERE number = ?', [number]) > 0) return toast('Admission number $number is taken.', bad: true);
    final stream = _v['stream'] as String;
    final gender = int.parse(_v['gender'] as String);
    final born = _v['born'] as int?;
    final learner = ((_v['learner'] as String?) ?? '').trim();
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'students',
      'admit',
      StudentsAdmit(id: id, name: name, number: Int64(number), gender: Int64(gender), born: born == null ? null : Int64(born), stream: bytesOf(stream)),
      what: 'Admit $name',
      local: (l) {
        l.put('students', {'id': id, 'name': name, 'number': number, 'gender': gender, 'born': born, 'status': 0, 'created': now, 'updated': now});
        l.put('placements', {'stream': bytesOf(stream), 'student': id, 'joined': now});
      },
    );
    if (learner.isNotEmpty) {
      s.sync.act(
        'identifiers',
        'add',
        IdentifiersAdd(student: id, scheme: learnerScheme(s), value: learner),
        what: 'Add $name\'s official learner number',
        local: (l) => l.put('identifiers', {'student': id, 'scheme': learnerScheme(s), 'value': learner, 'created': now}),
      );
    }
    if (canLink) {
      linkGuardian(
        s,
        student: hexOf(id),
        studentName: name,
        phone: normalPhone(_v['phone'] as String),
        name: (_v['gname'] as String).trim(),
        kind: int.parse(_v['kind'] as String),
        primary: _v['primary'] == true,
        fees: _v['fees'] == true,
        pickup: _v['pickup'] == true,
      );
    }
    _dirty = false;
    final her = gender == 1 ? 'Her' : 'His';
    done('$name admitted.${canLink ? ' $her guardian has been invited.' : ''}', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
}

/// One student for staff: class now and before, guardians (with who is the main contact, pays and
/// may collect), official numbers, balance. Move class, add a guardian, add a number.
class StudentPage extends StatelessWidget {
  const StudentPage({super.key, required this.student});
  final String student;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(student);
    return SchoolWatch(
      tables: studentTables,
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
      ),
      builder: (context, d) {
        final st = d.st;
        if (st == null) return const DrillPage(title: 'Student', children: [Note('This student is no longer on this device.', tint: Tint.muted)]);
        final name = st['name'] as String;
        final wide = isWide(context);
        final current = d.places.where((p) => p['left'] == null).firstOrNull;
        final klass = current == null ? 'No class' : streamName(s.db, hexOf(current['stream']));
        final balance = (st['balance'] as int?) ?? 0;
        final a = s.access;
        final chain = <Place>[(scope: Scope.student, object: student), if (current != null) (scope: Scope.stream, object: hexOf(current['stream']))];
        final canMove = a.can('placements', current == null ? 'place' : 'move', chain);
        final canLink = a.can('guardians', 'link', chain);
        final inApp = d.guardians.where((g) => g['member'] == 1).length;

        String flags(Map<String, Object?> g) => [if (g['primary'] == 1) 'main contact', if (g['fees'] == 1) 'pays fees', if (g['pickup'] == 1) 'may collect'].join(', ');
        final guardians = Group(
          title: 'Guardians',
          empty: 'No guardian yet. Invite one so the family gets the app.',
          trailing: canLink ? PlusButton(tooltip: 'Invite a guardian', onPressed: () => _addGuardian(context, name)) : null,
          children: [
            for (final g in d.guardians)
              Item(
                icon: Icons.family_restroom_outlined,
                leading: Face(g['name'] as String),
                title: g['name'] as String,
                tag: g['member'] == 1 ? null : 'Not in the app yet',
                tagTint: Tint.amber,
                meta: '${guardianKinds[g['kind']] ?? 'Guardian'} · ${phoneShort(g['phone'] as String?)}${flags(g).isEmpty ? '' : ' · ${flags(g)}'}',
              ),
            for (final p in d.pending)
              Item(
                icon: Icons.person_add_alt,
                tint: Tint.amber,
                title: p.name,
                waiting: true,
                meta: '${guardianKinds[p.kind.toInt()] ?? 'Guardian'} · ${phoneShort(p.phone)} · invite goes out when the school confirms',
              ),
          ],
        );
        final history = Group(
          title: 'Classes',
          empty: 'Not placed in a class.',
          children: [
            for (final p in d.places)
              Item(
                icon: Icons.groups_outlined,
                tint: p['left'] == null ? Tint.teal : Tint.muted,
                title: streamName(s.db, hexOf(p['stream'])),
                waiting: p['left'] == null && d.waitPlaces.contains(hexOf(p['stream'])),
                meta: p['left'] == null ? 'Since ${date(p['joined'] as int?)} · now' : '${date(p['joined'] as int?)} to ${date(p['left'] as int?)}',
              ),
          ],
        );
        final details = Group(
          title: 'Details',
          top: wide ? 0 : 22,
          children: [
            Item(icon: Icons.tag, title: 'Admission number ${st['number']}', meta: 'Admitted ${date(st['created'] as int?)}'),
            Item(icon: Icons.cake_outlined, title: genders[st['gender']] ?? 'Not given', meta: st['born'] == null ? 'Date of birth not given' : 'Born ${date(st['born'] as int)}'),
            for (final i in d.ids) Item(icon: Icons.badge_outlined, title: i['value'] as String, meta: 'Official number · ${i['scheme']}'),
            if (a.can('identifiers', 'add', chain) && !d.ids.any((i) => i['scheme'] == learnerScheme(s)))
              Item(icon: Icons.badge_outlined, tint: Tint.muted, title: 'No ${learnerScheme(s)} yet', meta: 'Official learner number, optional', action: 'Add', onAction: () => _addNumber(context, name)),
          ],
        );
        return DrillPage(
          title: name,
          subtitle: '${st['number']} · $klass',
          action: canMove ? (current == null ? 'Place in a class' : 'Move class') : null,
          onAction: () => _move(context, name, current == null ? null : hexOf(current['stream'])),
          rail: wide ? narrow([details]) : const [],
          children: [
            Tiles([
              TileData('Class', klass, note: current == null ? null : 'Since ${date(current['joined'] as int?)}'),
              TileData('Balance', s.cash(balance), note: balance > 0 ? 'Owed to the school' : 'Nothing owed', tint: balance > 0 ? Tint.red : Tint.teal),
              TileData('Guardians in the app', '$inApp of ${d.guardians.length}', tint: inApp == 0 ? Tint.amber : Tint.muted),
            ]),
            guardians,
            history,
            if (!wide) details,
          ],
        );
      },
    );
  }

  Future<void> _move(BuildContext context, String name, String? from) async {
    final s = School.of(context);
    final choices = [for (final c in classChoices(s.db)) if (c.$1 != from) c];
    final to = await openSheet<String>(
      context,
      title: from == null ? 'Place $name in' : 'Move $name to',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (from != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Now in ${streamName(s.db, from)}. Their marks and attendance stay with them.', style: Ex.text(size: 14, color: kMuted))),
          for (final ch in choices) Item(icon: Icons.groups_outlined, title: ch.$2.split(' · ').first, meta: ch.$2.split(' · ').last, onTap: () => Navigator.of(c).pop(ch.$1)),
        ],
      ),
    );
    if (to == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final where = streamName(s.db, to);
    if (from == null) {
      s.sync.act('placements', 'place', PlacementsPlace(stream: bytesOf(to), student: bytesOf(student)), what: 'Place $name in $where', local: (l) => l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now}));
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

  Future<void> _addGuardian(BuildContext context, String name) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Invite a guardian of $name',
      intro: 'They get an SMS and the school appears in their app.',
      submit: 'Send invite',
      fields: [
        const FieldSpec('phone', 'Phone number', type: FieldType.tel, required: true),
        const FieldSpec('name', 'Their name', required: true),
        FieldSpec('kind', 'Relationship', type: FieldType.select, required: true, value: '0', options: [for (final e in guardianKinds.entries) ('${e.key}', e.value)]),
        const FieldSpec('primary', 'Main contact', type: FieldType.checkbox),
        const FieldSpec('fees', 'Pays fees', type: FieldType.checkbox, value: true),
        const FieldSpec('pickup', 'May collect the student', type: FieldType.checkbox, value: true),
      ],
      onSubmit: (v) async {
        linkGuardian(
          s,
          student: student,
          studentName: name,
          phone: normalPhone(v.text('phone')!),
          name: v.text('name')!,
          kind: int.tryParse(v.text('kind') ?? '0') ?? 0,
          primary: v.flag('primary'),
          fees: v.flag('fees'),
          pickup: v.flag('pickup'),
        );
        done('Invite sent to ${v.text('name')}.', offline: !s.sync.online);
      },
    );
  }

  Future<void> _addNumber(BuildContext context, String name) async {
    final s = School.of(context);
    final scheme = learnerScheme(s);
    await openForm(
      context,
      title: '$scheme for $name',
      submit: 'Save',
      fields: [FieldSpec('value', scheme, required: true, max: 40)],
      onSubmit: (v) async {
        s.sync.act(
          'identifiers',
          'add',
          IdentifiersAdd(student: bytesOf(student), scheme: scheme, value: v.text('value')),
          what: 'Add $name\'s $scheme',
          local: (l) => l.put('identifiers', {'student': bytesOf(student), 'scheme': scheme, 'value': v.text('value'), 'created': DateTime.now().millisecondsSinceEpoch}),
        );
        done('$scheme saved.', offline: !s.sync.online);
      },
    );
  }
}

// Students: the admit form and one student's page for staff.
//
// Admitting: the student has no sign-in. One step sends students.admit (with the class), the
// curriculum's own number if it asks for one (identifiers.add, scheme = curriculum id; data/identifiers.dart) and the first guardian's invite
// (guardians.link by phone). The school gives the guardian their id, so until it answers the
// guardian shows from the outbox as "invite waiting to sync".

import 'dart:convert';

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
import '../ui/photo.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'office_a_common.dart';
import 'invoices_send.dart' show owing, sendOne;
import 'student_signin.dart';
import '../data/identifiers.dart';
import 'children_screens.dart' show After;
import 'office_students.dart';
import 'transfers.dart';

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
void linkGuardian(SchoolCtx s, {required String student, required String studentName, required String phone, required String name, required int kind, required bool primary, required bool fees, required bool pickup}) {
  s.sync.act(
    'guardians',
    'link',
    GuardiansLink(student: bytesOf(student), phone: phone, name: name, kind: Int64(kind), primary: primary, fees: fees, pickup: pickup),
    what: 'Add ${name.isEmpty ? phoneShort(phone) : name} as guardian of $studentName',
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
  Found? _g;
  Found? _own; // the student's own phone, to sign in (optional)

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
        if (numberForStream(s.db, _v['stream'] as String?) case final cn?)
          f(FieldSpec('learner', cn.label, type: cn.numeric ? FieldType.number : FieldType.text, hint: 'You can add it later from the student\'s page')),
        FindPerson(label: 'Student\'s own phone number', autofocus: false, onChanged: (g) => setState(() => _own = g)),
        Text(_own == null ? 'Optional: with a phone of their own, the student signs in to see their work, results and timetable.' : 'They get an invitation and sign in like anyone else.', style: Ex.mutedSmall),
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
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Admit a student',
        action: canLink && _g != null ? 'Admit and add guardian' : 'Admit',
        onAction: () => _submit(s, canLink && _g != null),
        rail: wide ? narrow([guardian]) : const [],
        children: [student, if (!wide) guardian],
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
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'students',
      'admit',
      StudentsAdmit(id: id, name: name, number: Int64(number), gender: Int64(gender), born: born == null ? null : Int64(born), stream: bytesOf(stream), phone: _own?.phone, identifier: learner.isEmpty ? null : learner),
      what: 'Admit $name',
      local: (l) {
        l.put('students', {'id': id, 'name': name, 'number': number, 'gender': gender, 'born': born, 'status': 0, 'created': now, 'updated': now});
        l.put('placements', {'stream': bytesOf(stream), 'student': id, 'joined': now});
        if (cn != null && learner.isNotEmpty) l.put('identifiers', {'student': id, 'scheme': cn.scheme, 'value': learner, 'created': now});
      },
    );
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
        transfer: transferFor(db, student),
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
        final canPhoto = a.can('students', 'photo', chain);
        final canEdit = a.can('students', 'edit', chain);
        final canStatus = a.can('students', 'status', chain);
        final status = (st['status'] as int?) ?? 0;
        final canRelease = status == 0 && d.transfer?.open != true && a.can('transfers', 'release', chain);
        final profile = Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              StudentPhoto(student: student, name: name, size: 64, stamp: st['photo'] as int?),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Ex.text(size: 17, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(status == 0 ? 'Admission ${st['number']} · $klass' : '${studentStatus[status] ?? 'Not active'} · admission ${st['number']}', style: Ex.mutedSmall),
                  ],
                ),
              ),
              if (canPhoto || canEdit || canStatus || canRelease)
                PopupMenuButton<String>(
                  tooltip: 'Change',
                  icon: const Icon(Icons.more_vert),
                  onSelected: (k) => switch (k) {
                    'photo' => changeStudentPhoto(context, student: student, name: name),
                    'nophoto' => removeStudentPhoto(context, student: student, name: name),
                    'edit' => _edit(context, st),
                    'transfer' => openRelease(context, student: student, name: name),
                    _ => _status(context, name, status),
                  },
                  itemBuilder: (c) => [
                    if (canPhoto) PopupMenuItem(value: 'photo', child: Text(st['photo'] == null ? 'Add a photo' : 'Change photo')),
                    if (canPhoto && st['photo'] != null) const PopupMenuItem(value: 'nophoto', child: Text('Remove photo')),
                    if (canEdit) const PopupMenuItem(value: 'edit', child: Text('Edit details')),
                    if (canStatus) const PopupMenuItem(value: 'status', child: Text('Change status')),
                    if (canRelease) const PopupMenuItem(value: 'transfer', child: Text('Transfer to another school')),
                  ],
                ),
            ],
          ),
        );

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
                title: p.name.isEmpty ? (nameFor(context, p.phone) ?? phoneShort(p.phone)) : p.name,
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
            ?signInItem(context, student: student, name: name.split(' ').first, user: st['user'], chain: chain),
            for (final i in d.ids)
              if (curriculumNumbers(s.db).where((c) => c.scheme == i['scheme']).firstOrNull case final cn? when cn.check(i['value'] as String) != null)
                // saved before the curriculum turned to whole numbers: kept, but flagged
                Item(
                  icon: Icons.badge_outlined,
                  tint: Tint.amber,
                  title: i['value'] as String,
                  meta: '${cn.label} · not a whole number, needs a fix',
                  onTap: a.can('identifiers', 'edit', chain) ? () => _addNumber(context, name, cn, edit: true, value: i['value'] as String) : null,
                )
              else
                Item(
                  icon: Icons.badge_outlined,
                  title: i['value'] as String,
                  meta: schemeLabel(s.db, i['scheme'] as String),
                  onTap: a.can('identifiers', 'edit', chain) && curriculumNumbers(s.db).any((c) => c.scheme == i['scheme'])
                      ? () => _addNumber(context, name, curriculumNumbers(s.db).firstWhere((c) => c.scheme == i['scheme']), edit: true, value: i['value'] as String)
                      : null,
                ),
            if (numberForStream(s.db, current == null ? null : hexOf(current['stream'])) case final cn? when a.can('identifiers', 'add', chain) && !d.ids.any((i) => i['scheme'] == cn.scheme))
              Item(icon: Icons.badge_outlined, tint: Tint.muted, title: 'No ${cn.label.toLowerCase()} yet', meta: 'Asked for by the curriculum · optional', action: 'Add', onAction: () => _addNumber(context, name, cn)),
          ],
        );
        final page = DrillPage(
          title: name,
          subtitle: '${st['number']} · $klass',
          action: canMove ? (current == null ? 'Place in a class' : 'Move class') : null,
          onAction: () => _move(context, name, current == null ? null : hexOf(current['stream'])),
          actions: [
            if (balance > 0 && a.anywhere('invoices', 'send'))
              IconButton(
                tooltip: 'Send the invoice to guardians',
                onPressed: () {
                  final o = owing(s.db, student: student);
                  if (o.isNotEmpty) sendOne(context, o.first);
                },
                icon: const Icon(LucideIcons.send, size: 21),
              ),
          ],
          rail: wide ? narrow([details]) : const [],
          children: [
            profile,
            Tiles([
              TileData('Class', klass, note: current == null ? null : 'Since ${date(current['joined'] as int?)}'),
              TileData('Balance', s.cash(balance), note: balance > 0 ? 'Owed to the school' : 'Nothing owed', tint: balance > 0 ? Tint.red : Tint.teal),
              TileData('Guardians in the app', '$inApp of ${d.guardians.length}', tint: inApp == 0 ? Tint.amber : Tint.muted),
            ]),
            ?transferGroup(context, d.transfer, chain),
            guardians,
            history,
            if (!wide) details,
          ],
        );
        return release ? After(when: canRelease, run: (c) => openRelease(c, student: student, name: name), child: page) : page;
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
          local: (l) => l.put('students', {'id': bytesOf(student), 'name': name, 'number': number, 'gender': gender, 'born': born, 'updated': DateTime.now().millisecondsSinceEpoch}),
        );
        done('Details saved.', offline: !s.sync.online);
      },
    );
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
      final ok = await confirm(context, title: 'Mark $name as ${studentStatus[to]!.toLowerCase()}?', body: 'Their records stay. They leave class lists and new invoices. To move them to another school, use a transfer instead.', yes: 'Mark ${studentStatus[to]!.toLowerCase()}');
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
          edit ? IdentifiersEdit(student: bytesOf(student), scheme: scheme, value: v.text('value')) : IdentifiersAdd(student: bytesOf(student), scheme: scheme, value: v.text('value')),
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
        action: g?.exists == true ? 'Add guardian' : 'Send invite',
        onAction: ready ? () => _submit(s) : null,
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

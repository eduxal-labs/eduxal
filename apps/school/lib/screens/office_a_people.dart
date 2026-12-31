// People: the invite form and one person's page.
//
// Adding: pick teacher / staff / not staff first, then only a phone number (FindPerson looks it
// up, limited). Someone who already uses Eduxal is shown and added without retyping (name sent
// empty); a new number asks for the name. Teachers also give a licence number (sent with staff.add). Staff go through
// staff.add, an existing staff member who will now teach through teachers.register, anyone else
// (an owner-to-be, a board member) through memberships.invite. The school gives the new
// person their id, so the device shows a placeholder row until the school's row arrives. A role
// chosen in the form is kept on this device and given (relations.assign) as soon as the school's
// row for that phone is here; if the phone already belongs to someone the school knows, at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/photo.dart' show UserPhoto;
import '../ui/scope.dart';
import '../ui/select_field.dart';
import 'records_words.dart' show used, jobTitles;
import '../sync/school.dart';
import '../ui/find_person.dart';
import 'office_a_common.dart';
import '../ui/person_row.dart';
import 'specialties.dart';
import '../ui/swatches.dart';
import 'office_a_existing.dart';
import 'office_a_grant.dart';
import 'office_people.dart';
import 'office_departments.dart';
import 'dept_kit.dart';
import 'dept_people.dart';
import 'office_b_common.dart' show inform;

String _key(SchoolCtx s) => 'officea:invites:${s.id}';

String _digits(String p) {
  var d = p.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0') && d.length == 10) d = '254${d.substring(1)}';
  return d;
}

/// "+254712000440" from what was typed ("0712 000 440").
String normalPhone(String p) => '+${_digits(p)}';

/// Matches invites made on this device to the school's rows: drops the placeholder and gives the
/// role chosen in the form.
void reconcileInvites(SchoolCtx s) {
  final list = [...((s.sync.store.getJson(_key(s))?['items'] as List?) ?? const [])];
  if (list.isEmpty) return;
  final keep = <Object?>[];
  for (final e in list) {
    final m = e as Map;
    final local = bytesOf(m['local'] as String);
    final real = s.db.first('SELECT u.id FROM users u JOIN memberships ms ON ms.user = u.id WHERE u.phone = ? AND u.id != ?', [m['phone'], local]);
    if (real == null) {
      // still waiting; or refused (the placeholder was rolled back): forget it
      if (s.db.count('SELECT count(*) FROM memberships WHERE user = ?', [local]) > 0) keep.add(m);
      continue;
    }
    s.db.tx(() {
      for (final t in ['staff', 'teachers', 'memberships']) {
        s.db.execute('DELETE FROM "$t" WHERE user = ?', [local]);
      }
      s.db.execute('DELETE FROM users WHERE id = ?', [local]);
      s.db.touch({'staff', 'teachers', 'memberships', 'users'});
    });
    if (m['specialties'] is List && (m['specialties'] as List).isNotEmpty) {
      saveSpecialties(s.sync, hexOf(real['id']), '${m['name']}', [for (final x in m['specialties'] as List) '$x']);
    }
    if (m['role'] != null) {
      giveRole(
        s,
        role: m['role'] as String,
        scope: m['scope'] as int,
        object: m['object'] as String,
        kind: 0,
        holder: hexOf(real['id']),
        expires: m['expires'] as int?,
        what: 'Give ${m['roleName']} to ${m['name']}',
      );
    }
  }
  s.sync.store.putJson(_key(s), {'items': keep});
}

/// Who is being added: picked first, so the form only asks what that kind of person needs.
enum _Kind { teacher, staff, member }

class InvitePage extends StatefulWidget {
  const InvitePage({super.key, this.teacher = false});

  /// Opened from the Teachers tab: start on "A teacher" when this person may add staff.
  final bool teacher;
  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  final _form = GlobalKey<FormState>();
  final _v = <String, Object?>{};
  _Kind? _kind;
  Found? _found;
  String? _role;
  int _scope = Scope.school;
  String? _object;
  bool _dirty = false;

  /// The colour chosen for a teacher being added (null: the school picks a free one).
  int? _colour;
  bool _started = false;

  /// The phone number steps, instead of the list of people already here.
  bool _newPerson = false;

  /// The person was picked from the people already here (no phone to type).
  Here? _here;

  void _set(String k, Object? v) => setState(() {
    _v[k] = v;
    _dirty = true;
  });

  void _pick(_Kind k) => setState(() {
    _kind = k;
    _newPerson = false;
    _here = null;
    _found = null;
    _v['title'] = k == _Kind.teacher ? 'Teacher' : null;
    _dirty = true;
  });

  /// Why this person cannot be added as the chosen kind, or null.
  String? _blocked(Found f) {
    final name = f.name ?? 'They';
    return switch (_kind!) {
      _Kind.teacher when f.teacher => '$name is already a teacher here.',
      _Kind.teacher when f.staff && !School.of(context).access.anywhere('teachers', 'register') =>
        '$name is already staff here. Someone who can register teachers can make them one.',
      _Kind.staff when f.staff => '$name is already staff here.',
      _Kind.member when f.member == 1 => '$name already belongs to this school.',
      _Kind.member when f.member == 0 => '$name is already invited. Resend the invite from People if they lost it.',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    final canStaff = s.access.anywhere('staff', 'add');
    final canMember = s.access.anywhere('memberships', 'invite');
    final kinds = [if (canStaff) _Kind.teacher, if (canStaff) _Kind.staff, if (canMember) _Kind.member];
    if (_kind == null && kinds.length == 1) _kind = kinds.single;
    if (_kind == null && widget.teacher && !_started && kinds.contains(_Kind.teacher)) {
      _kind = _Kind.teacher;
      _v['title'] = 'Teacher';
    }
    _started = true;
    final kind = _kind;
    final f = _found;
    final blocked = f == null || kind == null ? null : _blocked(f);
    final ready = f != null && blocked == null;
    // staff, or an owner picked from the people here, who will now teach: one teachers.register action
    final upgrade = kind == _Kind.teacher && f != null && !f.teacher && (f.staff || _here != null);
    final canLicense = s.access.anywhere('teachers', 'license') || s.access.anywhere('teachers', 'register');
    Widget field(FieldSpec spec) => FieldInput(spec: spec, value: _v[spec.name], onChanged: (v) => _set(spec.name, v));
    final roles = giveableRoles(s);
    _object ??= _scope == Scope.school ? s.id : null;

    final steps = <Widget>[
      if (kind == null)
        FormCard(
          title: 'Who are you adding?',
          top: wide ? 18 : 0,
          children: [for (final k in kinds) _KindChoice(kind: k, onTap: () => _pick(k))],
        )
      else ...[
        FormCard(
          top: wide ? 18 : 0,
          children: [
            Row(
              children: [
                Icon(_kindIcon(kind), color: Ex.teal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_kindTitle(kind), style: Ex.text(size: 15.5, weight: FontWeight.w700)),
                ),
                if (kinds.length > 1)
                  Tip(
                    icon: LucideIcons.repeat,
                    label: 'Add someone else instead',
                    size: 16,
                    onPressed: () => setState(() {
                      _kind = null;
                      _found = null;
                      _here = null;
                      _newPerson = false;
                    }),
                  ),
              ],
            ),
            if (kind != _Kind.member && _here == null && !_newPerson)
              ExistingPeople(
                key: ValueKey(kind),
                teacher: kind == _Kind.teacher,
                canAddStaff: canStaff,
                onPick: (p) => setState(() {
                  _here = p;
                  _found = p.found;
                  _dirty = true;
                }),
                onNew: () => setState(() => _newPerson = true),
              )
            else if (_here != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    PersonPhoto(kind: PersonKind.user, id: _here!.id, name: _here!.name, size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_here!.name, style: Ex.text(size: 15, weight: FontWeight.w600)),
                          Text(_here!.role, style: Ex.mutedSmall),
                        ],
                      ),
                    ),
                    Tip(icon: LucideIcons.x, label: 'Choose someone else', size: 16, onPressed: () => setState(() {
                      _here = null;
                      _found = null;
                    })),
                  ],
                ),
              )
            else
              FindPerson(key: ValueKey(kind), onChanged: (v) => setState(() => _found = v)),
            if (blocked != null) Note(blocked, tint: Tint.amber),
          ],
        ),
        if (ready)
          FormCard(
            title: f.exists ? 'At ${s.name}' : 'About them',
            children: [
              if (f.needsName) ...[
                field(const FieldSpec('name', 'Their name', required: true, hint: 'As it should show in the school')),
                field(const FieldSpec('email', 'Email', type: FieldType.email, hint: 'Optional')),
              ],
              if (kind != _Kind.member && !upgrade)
                field(wordField('title', 'Job title', required: true, options: jobTitles, used: used(s.db, 'staff', 'title'))),
              if (kind == _Kind.teacher && subjectNames(s.db).isNotEmpty)
                field(FieldSpec('specialties', 'Specialties', type: FieldType.multi, options: [for (final n in subjectNames(s.db)) (n, n)], hint: 'Optional: the subjects they are trained to teach. Leave empty to say nothing yet.')),
              if (kind == _Kind.teacher)
                ColourRow(
                  label: 'Colour on the timetable',
                  value: _colour ?? freeSwatch(Colours.of(s.db).teacher.values),
                  taken: Colours.of(s.db).teacher.values.toSet(),
                  onChanged: (v) => setState(() {
                    _colour = v;
                    _dirty = true;
                  }),
                ),
              if (kind == _Kind.teacher && canLicense) ...[
                field(const FieldSpec('license', 'Teaching licence number', required: true, hint: 'As on their teaching certificate')),
                field(wordField('issuer', 'Issued by', options: const ['TSC'], used: used(s.db, 'teachers', 'issuer'), hint: 'The body that registers teachers')),
              ],
              if (roles.isNotEmpty)
                FieldInput(
                  spec: FieldSpec(
                    'role',
                    'Role to give now',
                    type: FieldType.select,
                    options: [('', 'None yet'), ...roles],
                    hint: kind == _Kind.teacher ? 'Subject teacher comes by itself from who teaches what' : null,
                  ),
                  value: _role ?? '',
                  onChanged: (v) => setState(() {
                    final r = v as String?;
                    _role = r == null || r.isEmpty ? null : r;
                    _dirty = true;
                  }),
                ),
              if (_role != null) ...[
                PlacePicker(
                  scope: _scope,
                  object: _object,
                  allowed: allowedPlaces(s, _role),
                  onChanged: (sc, o) => setState(() {
                    _scope = sc;
                    _object = o;
                  }),
                ),
                field(const FieldSpec('until', 'Until', type: FieldType.date, hint: 'Leave empty for no end date')),
              ],
            ],
          ),
      ],
    ];
    final notes = [
      const Note('For a guardian, open the student instead: you pick whether they are the main contact, pay fees and may collect.', tint: Tint.muted),
      const SizedBox(height: 12),
      const Note('Only the number is needed for someone who already uses Eduxal. Their name and photo come from their own account.', tint: Tint.muted),
    ];
    // one icon button in the bar (Geek, Dec 26: no big button carrying the school's name)
    final label = upgrade ? 'Make them a teacher' : (f?.exists == true ? (kind == _Kind.teacher ? 'Add this teacher' : 'Add them') : 'Send the invite');
    final icon = upgrade ? LucideIcons.graduationCap : (f?.exists == true ? LucideIcons.userCheck : LucideIcons.send);
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Add someone',
        subtitle: 'Start with their phone number',
        actions: [
          if (kind != null)
            Padding(
              padding: EdgeInsets.only(right: wide ? 0 : 12),
              child: Tip(icon: icon, label: label, primary: true, onPressed: ready ? () => _submit(s, roles, upgrade) : null),
            ),
        ],
        rail: wide ? notes : const [],
        children: formWidth([
          ...steps,
          if (!wide) ...[const SizedBox(height: 14), ...notes],
        ]),
      ),
    );
  }

  void _submit(SchoolCtx s, List<(String, String)> roles, bool upgrade) {
    if (!(_form.currentState?.validate() ?? false)) return;
    final f = _found!;
    final kind = _kind!;
    final phone = f.phone;
    final typed = ((_v['name'] as String?) ?? '').trim();
    final name = f.exists ? (f.name ?? '') : typed;
    final shown = name.isEmpty ? phoneShort(phone) : name;
    final emailRaw = ((_v['email'] as String?) ?? '').trim();
    final email = f.exists || emailRaw.isEmpty ? null : emailRaw;
    final title = ((_v['title'] as String?) ?? '').trim();
    final license = ((_v['license'] as String?) ?? '').trim();
    final issuer = ((_v['issuer'] as String?) ?? '').trim();
    if (_role != null && _object == null) return toast('Choose where the role applies.', bad: true);
    final now = DateTime.now().millisecondsSinceEpoch;
    // the person's id: theirs when the number has an account (from the lookup, or already on this device)
    final mine = s.db.first('SELECT id FROM users WHERE phone = ?', [phone]);
    final knownHex = f.id ?? (mine == null ? null : hexOf(mine['id']));
    final local = newId();
    final holder = knownHex == null ? local : bytesOf(knownHex);
    final until = _v['until'] as int?;
    final expires = until == null ? null : until + 86400000 - 1;
    void person(Local l) {
      if (knownHex == null) {
        l.put('users', {'id': local, 'name': name, 'phone': phone, 'email': email});
      } else if (s.db.count('SELECT count(*) FROM users WHERE id = ?', [holder]) == 0) {
        l.put('users', {'id': holder, 'name': shown, 'phone': phone});
      }
      if (f.member == null && s.db.count('SELECT count(*) FROM memberships WHERE user = ?', [holder]) == 0) {
        l.put('memberships', {'user': holder, 'owner': 0, 'status': 0, 'inviter': s.meBytes, 'created': now, 'updated': now});
      }
    }

    if (upgrade) {
      s.sync.act(
        'teachers',
        'register',
        TeachersRegister(user: holder, license: license.isEmpty ? null : license, issuer: issuer.isEmpty ? null : issuer, colour: _colour == null ? null : Int64(_colour!)),
        what: 'Register $shown as a teacher',
        local: (l) {
          // an owner who is not staff yet becomes staff and a teacher together, as the school does it
          if (!f.staff) l.put('staff', {'user': holder, 'title': 'Owner', 'status': 0, 'created': now, 'updated': now});
          l.put('teachers', {'user': holder, 'license': license.isEmpty ? null : license, 'issuer': issuer.isEmpty ? null : issuer, 'created': now, 'colour': _colour});
        },
      );
    } else if (kind == _Kind.member) {
      s.sync.act(
        'memberships',
        'invite',
        MembershipsInvite(phone: phone, name: f.exists ? '' : name, email: email),
        what: 'Invite $shown',
        local: person,
      );
    } else {
      final teacher = kind == _Kind.teacher;
      s.sync.act(
        'staff',
        'add',
        StaffAdd(
          phone: phone,
          name: f.exists ? '' : name,
          email: email,
          title: title,
          teacher: teacher,
          license: teacher && license.isNotEmpty ? license : null,
          issuer: teacher && issuer.isNotEmpty ? issuer : null,
          colour: teacher && _colour != null ? Int64(_colour!) : null,
        ),
        what: 'Add $shown as $title',
        local: (l) {
          person(l);
          l.put('staff', {'user': holder, 'title': title, 'status': 0, 'created': now, 'updated': now});
          if (teacher) l.put('teachers', {'user': holder, 'license': license.isEmpty ? null : license, 'issuer': issuer.isEmpty ? null : issuer, 'created': now, 'colour': _colour});
        },
      );
    }
    final roleName = _role == null ? null : roles.firstWhere((r) => r.$1 == _role).$2;
    // optional specialties of a teacher being added (a new person gets theirs once the school has answered: see reconcileInvites)
    final specialties = kind == _Kind.teacher ? [for (final x in '${_v['specialties'] ?? ''}'.split(',')) if (x.isNotEmpty) x] : const <String>[];
    if (specialties.isNotEmpty && knownHex != null) saveSpecialties(s.sync, knownHex, shown, specialties);
    // a new person gets an id from the school: track the placeholder so it is swapped for the real row
    final later = knownHex == null;
    if (_role != null && knownHex != null) {
      giveRole(s, role: _role!, scope: _scope, object: _object!, kind: 0, holder: knownHex, expires: expires, what: 'Give $roleName to $shown');
    }
    if (later) {
      final items = [...((s.sync.store.getJson(_key(s))?['items'] as List?) ?? const [])];
      items.add({
        'local': hexOf(local),
        'phone': phone,
        'name': shown,
        if (_role != null) ...{'role': _role, 'roleName': roleName, 'scope': _scope, 'object': _object, 'expires': expires},
        if (specialties.isNotEmpty) 'specialties': specialties,
      });
      s.sync.store.putJson(_key(s), {'items': items});
    }
    _dirty = false;
    final what = upgrade ? '$shown is now a teacher' : (f.exists ? '$shown added to ${s.name}' : 'Invite sent to $shown');
    done('$what${roleName == null ? '' : ', with $roleName'}.', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
}

IconData _kindIcon(_Kind k) => switch (k) {
  _Kind.teacher => Icons.school_outlined,
  _Kind.staff => Icons.badge_outlined,
  _Kind.member => Icons.person_outline,
};

String _kindTitle(_Kind k) => switch (k) {
  _Kind.teacher => 'A teacher',
  _Kind.staff => 'Staff who do not teach',
  _Kind.member => 'Not staff (an owner or board member)',
};

String _kindNote(_Kind k) => switch (k) {
  _Kind.teacher => 'Teaches classes. Their licence number is asked.',
  _Kind.staff => 'Bursar, nurse, cook, driver … only a job title is asked.',
  _Kind.member => 'Belongs to the school without a staff record.',
};

class _KindChoice extends StatelessWidget {
  const _KindChoice({required this.kind, required this.onTap});
  final _Kind kind;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Ex.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: kCardBorder),
      borderRadius: BorderRadius.circular(12),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: Tint.teal.bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(_kindIcon(kind), color: Tint.teal.fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_kindTitle(kind), style: Ex.text(size: 15, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(_kindNote(kind), style: Ex.mutedSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One staff member: contact, title and status, roles held (where, until), what they teach,
/// departments. Give a role, edit the title, change status, remove from the school.
class PersonPage extends StatelessWidget {
  const PersonPage({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(user);
    final now = DateTime.now().millisecondsSinceEpoch;
    return SchoolWatch(
      tables: {...peopleTables, 'specialties'},
      query: (db, s) => (
        p: db.first(
          'SELECT u.name, u.phone, u.email, u.photo, st.title, st.status, st.created, m.owner, m.status AS member, m.created AS joined, t.license, t.issuer, t.user AS teacher '
          'FROM users u LEFT JOIN staff st ON st.user = u.id LEFT JOIN memberships m ON m.user = u.id LEFT JOIN teachers t ON t.user = u.id WHERE u.id = ?',
          [id],
        ),
        roles: db.select(
          'SELECT re.role, ro.name, re.resource, re.object, re.kind, re.holder, re.expires, d.name AS dept FROM relations re JOIN roles ro ON ro.id = re.role '
          'LEFT JOIN departments d ON re.kind = 1 AND d.id = re.holder '
          'WHERE (re.expires IS NULL OR re.expires > ?) AND ((re.kind = 0 AND re.holder = ?) OR (re.kind = 1 AND re.holder IN (SELECT department FROM assignments WHERE staff = ?))) ORDER BY ro.name',
          [now, id, id],
        ),
        teaches: db.select('SELECT a.stream, s.name AS subject, a.weekly FROM allocations a JOIN subjects s ON s.id = a.subject WHERE a.teacher = ? AND $openClass ORDER BY s.name', [id]),
        depts: db.select('SELECT d.id, d.name, a.head, a.deputy FROM assignments a JOIN departments d ON d.id = a.department WHERE a.staff = ? ORDER BY d.name', [id]),
        waiting: waitingIds(db, 'relations'),
        owners: db.count('SELECT count(*) FROM memberships WHERE owner = 1 AND status = 1'),
        allDepts: db.count('SELECT count(*) FROM departments'),
      ),
      builder: (context, d) {
        final p = d.p;
        if (p == null) {
          return const DrillPage(
            title: 'Person',
            children: [Note('This person is no longer on this device.', tint: Tint.muted)],
          );
        }
        final name = p['name'] as String;
        final wide = isWide(context);
        final status = (p['status'] as int?) ?? 0;
        final canGive = s.access.anywhere('relations', 'assign') && giveableRoles(s).isNotEmpty;
        final canRevoke = s.access.anywhere('relations', 'revoke');
        final title = (p['title'] as String?) ?? '';
        final isTeacher = p['license'] != null || d.teaches.isNotEmpty;
        final roleCount = d.roles.length + (p['owner'] == 1 && d.roles.isNotEmpty ? 1 : 0);
        final roles = Group(
          title: 'Roles',
          count: roleCount,
          empty: p['owner'] == 1 ? 'Owner: can do everything here.' : 'No role yet.',
          trailing: canGive
              ? PlusButton(
                  tooltip: 'Give a role',
                  onPressed: () => go(context, GrantPage(holder: user)),
                )
              : null,
          children: [
            if (p['owner'] == 1 && d.roles.isNotEmpty) const Item(icon: Icons.verified_user_outlined, tint: Tint.teal, title: 'Owner', meta: 'Can do everything here'),
            for (final r in d.roles)
              Item(
                icon: Icons.key_outlined,
                tint: r['expires'] == null ? Tint.ink : Tint.amber,
                title: r['name'] as String,
                waiting: d.waiting.contains(hexOf(r['role'])),
                meta:
                    '${placeName(s.db, r['resource'] as int, r['object'])}'
                    '${r['kind'] == 1 ? ' · through ${r['dept'] ?? 'a department'}' : ''}'
                    ' · ${r['expires'] == null ? 'no end date' : 'until ${date(r['expires'] as int)}'}',
                trailing: !(canRevoke && r['kind'] == 0)
                    ? null
                    : Tip(
                        icon: LucideIcons.x,
                        label: 'Take this role away',
                        size: 16,
                        danger: true,
                        onPressed: () => takeRole(
                          context,
                          role: hexOf(r['role']),
                          roleName: r['name'] as String,
                          scope: r['resource'] as int,
                          object: hexOf(r['object']),
                          kind: 0,
                          holder: user,
                          holderName: name,
                        ),
                      ),
              ),
          ],
        );
        final teaches = Group(
          title: 'Teaches',
          count: d.teaches.length,
          children: [
            for (final t in d.teaches)
              Item(
                icon: Icons.menu_book_outlined,
                title: '${t['subject']} · ${placeName(s.db, Scope.stream, t['stream'])}',
                meta: ((t['weekly'] as int?) ?? 0) > 0 ? '${t['weekly']} lessons a week' : 'Lessons a week set in the timetable',
              ),
          ],
        );
        final mine = specialtiesOf(s.db, bytesOf(user));
        final maySpecialise = isTeacher && maySetSpecialties(s, user);
        final specialties = Group(
          title: 'Specialties',
          count: mine.length,
          empty: 'None set: they can be chosen for any subject.',
          trailing: maySpecialise ? PlusButton(tooltip: 'Set specialties', icon: Icons.edit_outlined, onPressed: () => editSpecialties(context, user: user, name: name)) : null,
          children: [for (final n in mine) Item(icon: Icons.menu_book_outlined, title: n, meta: 'Trained to teach it, in every grade')],
        );
        final canAssign = s.access.anywhere('assignments', 'add') && d.allDepts > d.depts.length && p['created'] != null;
        final depts = Group(
          title: 'Departments',
          count: d.depts.length,
          empty: 'Not in a department.',
          trailing: canAssign
              ? DeptIcon(
                  tooltip: 'Add to departments',
                  icon: LucideIcons.building2,
                  onPressed: () {
                    final mine = {for (final dp in d.depts) hexOf(dp['id'])};
                    addToDepartments(context, user: user, name: name, choices: [for (final x in departmentsOf(s.db)) if (!mine.contains(x.id)) (id: x.id, name: x.name, path: departmentPath(s.db, x.id))]);
                  },
                )
              : null,
          children: [
            for (final dp in d.depts)
              Item(
                icon: Icons.apartment_outlined,
                title: dp['name'] as String,
                tag: rankTag(Rank.of(dp['head'], dp['deputy'])),
                tagTint: rankTint(Rank.of(dp['head'], dp['deputy'])),
                meta: switch (Rank.of(dp['head'], dp['deputy'])) {
                  Rank.head => 'Head of the department',
                  Rank.deputy => 'Deputy of the department',
                  Rank.member => 'Member of the department',
                },
                onTap: () {
                  final dept = hexOf(dp['id']), rank = Rank.of(dp['head'], dp['deputy']);
                  if (!mayRank(s, dept) && !(s.access.can('assignments', 'remove', [(scope: Scope.department, object: dept)]) && rank == Rank.member)) return;
                  departmentMember(context, user: user, name: name, dept: dept, deptName: dp['name'] as String, rank: rank);
                },
              ),
          ],
        );
        final isOwner = p['owner'] == 1;
        final iOwn = s.access.owner;
        final teacherRow = p['teacher'] != null;
        final weekly = d.teaches.fold<int>(0, (n, t) => n + ((t['weekly'] as int?) ?? 0));
        final classes = {for (final t in d.teaches) hexOf(t['stream'])}.length;
        final expiring = d.roles.where((r) => r['expires'] != null && (r['expires'] as int) < now + 7 * 86400000).length;
        return DetailPage(
          kind: isTeacher ? 'Teacher' : 'Staff member',
          hero: DetailHero(
            leading: UserPhoto(user: user, name: name, stamp: p['photo'] as int?, size: wide ? 56 : 72),
            title: name,
            subtitle: [if (p['owner'] == 1) 'Owner', title.isNotEmpty ? title : (isTeacher ? 'Teacher' : 'Staff')].join(' · '),
            chips: [if (status != 0) Pill(staffStatus[status]!, tint: status == 1 ? Tint.amber : Tint.muted)],
            closeRoom: false,
          ),
          attention: [
            if (p['member'] == 0) (text: 'Has not accepted the invitation yet', tone: Tone.wait),
            if (expiring > 0) (text: expiring == 1 ? '1 role ends within a week' : '$expiring roles end within a week', tone: Tone.wait),
          ],
          actions: [
            if (canGive)
              Tip(
                icon: Icons.key_outlined,
                label: 'Role',
                primary: true,
                onPressed: () => go(context, GrantPage(holder: user)),
              ),
            if (s.access.anywhere('staff', 'title')) Tip(icon: Icons.edit_outlined, label: 'Title', onPressed: () => _title(context, name, p['title'] as String?)),
            if (s.access.anywhere('staff', 'status')) Tip(icon: Icons.event_busy_outlined, label: 'Status', onPressed: () => _status(context, name, status)),
            if (teacherRow && s.access.anywhere('teachers', 'license'))
              Tip(icon: LucideIcons.idCard, label: 'Licence', onPressed: () => _license(context, name, p['license'] as String?, p['issuer'] as String?)),
            if (teacherRow && s.access.anywhere('teachers', 'colour'))
              Tip(icon: Icons.palette_outlined, label: 'Colour', onPressed: () => _colour(context, name, user)),
            if (iOwn && !isOwner && p['member'] == 1) Tip(icon: LucideIcons.shieldCheck, label: 'Owner', onPressed: () => _own(context, name)),
            if (iOwn && isOwner) Tip(icon: LucideIcons.shieldOff, label: 'Disown', onPressed: () => _disown(context, name, d.owners)),
            if (teacherRow && s.access.anywhere('teachers', 'remove'))
              Tip(icon: LucideIcons.bookX, label: 'Unassign', danger: true, onPressed: () => _unteach(context, name, d.teaches.length)),
            if (s.access.anywhere('memberships', 'revoke') && p['owner'] != 1 && user != s.me)
              Tip(icon: Icons.person_remove_outlined, label: 'Remove', danger: true, onPressed: () => _remove(context, name)),
          ],
          facts: [
            if (d.teaches.isNotEmpty) ...[KeyFact('Classes taught', '$classes'), KeyFact('Lessons a week', '$weekly')],
            if (d.teaches.isEmpty) ...[KeyFact('Roles', p['owner'] == 1 ? 'Owner' : '${d.roles.length}'), KeyFact('Departments', '${d.depts.length}')],
          ],
          details: [
            ('Phone', (p['phone'] as String?) ?? 'Not given'),
            ('Email', (p['email'] as String?) ?? 'Not given'),
            if (p['license'] != null) ('Teaching licence', '${p['license']}'),
            (p['member'] == 0 ? 'Invited' : 'Joined', date(p['joined'] as int?)),
          ],
          children: [if (isTeacher) specialties, roles, if (d.teaches.isNotEmpty) teaches, if (d.depts.isNotEmpty || canAssign) depts],
        );
      },
    );
  }

  Future<void> _colour(BuildContext context, String name, String user) async {
    final s = School.of(context);
    final all = Colours.of(s.db).teacher;
    final mine = all[user];
    final v = await pickColour(context, value: mine, taken: {for (final e in all.entries) if (e.key != user) e.value}, title: 'Colour of $name');
    if (v == null) return;
    s.sync.act(
      'teachers',
      'colour',
      TeachersColour(user: bytesOf(user), colour: Int64(v)),
      what: 'Change the colour of $name',
      local: (l) => l.put('teachers', {'user': bytesOf(user), 'colour': v}),
    );
    done('Colour saved.', offline: !s.sync.online);
  }

  Future<void> _license(BuildContext context, String name, String? license, String? issuer) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Teaching licence of $name',
      submit: 'Save',
      fields: [
        FieldSpec('license', 'Teaching licence number', required: true, value: license ?? '', max: 40, hint: 'As on their teaching certificate'),
        wordField('issuer', 'Issued by', value: issuer, options: const ['TSC'], used: used(s.db, 'teachers', 'issuer'), hint: 'The body that registers teachers'),
      ],
      onSubmit: (v) async {
        s.sync.act(
          'teachers',
          'license',
          TeachersLicense(user: bytesOf(user), license: v.text('license'), issuer: v.text('issuer')),
          what: 'Change $name\'s teaching licence',
          local: (l) => l.put('teachers', {'user': bytesOf(user), 'license': v.text('license'), 'issuer': v.text('issuer')}),
        );
        done('Licence saved.', offline: !s.sync.online);
      },
    );
  }

  /// Stops being a teacher (they stay staff). The engine refuses while they still teach a class.
  Future<void> _unteach(BuildContext context, String name, int classes) async {
    final s = School.of(context);
    if (classes > 0) {
      await inform(
        context,
        title: '$name still teaches',
        body: 'Give their ${classes == 1 ? 'subject' : '$classes subjects'} to another teacher first, under each class\'s Subjects. Then they can stop being a teacher.',
      );
      return;
    }
    final ok = await confirm(
      context,
      title: '$name is no longer a teacher?',
      body: 'They stay on the staff with their job title and roles. Their teaching licence is taken off.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'teachers',
      'remove',
      TeachersRemove(user: bytesOf(user)),
      what: '$name is no longer a teacher',
      local: (l) => l.remove('teachers', {'user': bytesOf(user)}),
    );
    done('$name is no longer a teacher.', offline: !s.sync.online);
  }

  Future<void> _own(BuildContext context, String name) async {
    final s = School.of(context);
    final ok = await confirm(context, title: 'Make $name an owner?', body: 'Owners can do everything at ${s.name}, including adding and removing other owners.', yes: 'Confirm');
    if (!ok || !context.mounted) return;
    s.sync.act(
      'memberships',
      'own',
      MembershipsOwn(user: bytesOf(user)),
      what: 'Make $name an owner',
      local: (l) => l.put('memberships', {'user': bytesOf(user), 'owner': 1, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('$name is now an owner.', offline: !s.sync.online);
  }

  Future<void> _disown(BuildContext context, String name, int owners) async {
    final s = School.of(context);
    if (owners <= 1) {
      await inform(context, title: '${s.name} needs an owner', body: '$name is the only owner. Make someone else an owner first.');
      return;
    }
    final me = user == s.me;
    final ok = await confirm(
      context,
      title: me ? 'Stop being an owner?' : 'Remove $name as an owner?',
      body: me ? 'You keep the roles you were given, but no longer do everything here.' : 'They stay at the school with the roles they were given.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'memberships',
      'disown',
      MembershipsDisown(user: bytesOf(user)),
      what: 'Remove $name as an owner',
      local: (l) => l.put('memberships', {'user': bytesOf(user), 'owner': 0, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done(me ? 'You are no longer an owner.' : '$name is no longer an owner.', offline: !s.sync.online);
  }

  Future<void> _title(BuildContext context, String name, String? title) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Job title for $name',
      submit: 'Save',
      fields: [wordField('title', 'Job title', required: true, value: title, options: jobTitles, used: used(s.db, 'staff', 'title'))],
      onSubmit: (v) async {
        s.sync.act(
          'staff',
          'title',
          StaffTitle(user: bytesOf(user), title: v.text('title')),
          what: 'Change $name\'s job title',
          local: (l) => l.put('staff', {'user': bytesOf(user), 'title': v.text('title'), 'updated': DateTime.now().millisecondsSinceEpoch}),
        );
        done('Job title saved.', offline: !s.sync.online);
      },
    );
  }

  Future<void> _status(BuildContext context, String name, int now) async {
    final s = School.of(context);
    final pick = await pickOne<int>(
      context,
      title: '$name is',
      options: [
        for (final e in staffStatus.entries)
          if (e.key != now) (e.key, e.value, null),
      ],
    );
    if (pick == null) return;
    s.sync.act(
      'staff',
      'status',
      StaffStatus(user: bytesOf(user), status: Int64(pick)),
      what: 'Mark $name as ${staffStatus[pick]!.toLowerCase()}',
      local: (l) => l.put('staff', {'user': bytesOf(user), 'status': pick, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('$name is now ${staffStatus[pick]!.toLowerCase()}.', offline: !s.sync.online);
  }

  Future<void> _remove(BuildContext context, String name) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Remove $name from ${s.name}?',
      body: 'They lose access at once and the school leaves their app. Work they recorded stays.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'memberships',
      'revoke',
      MembershipsRevoke(user: bytesOf(user)),
      what: 'Remove $name from the school',
      local: (l) => l.put('memberships', {'user': bytesOf(user), 'status': 3, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('$name removed.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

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
import '../people/family_tabs.dart';
import '../people/overview_tab.dart';
import '../people/person_facts.dart';
import '../people/person_head.dart';
import '../people/staff_tabs.dart';
import '../people/teacher_tabs.dart';
import '../ui/detail_tabs.dart';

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

/// The tab each person was left on while the app is open (key: the person's id).
final Map<String, String> personTabMemory = {};

/// One person: a teacher, a member of staff, a guardian, or somebody who is several of these. The picture, name, what they are, phone and state;
/// the actions as icons with a word; then the tabs that fit them (people/person_facts.dart). Shows what the viewer's rights allow. A tab loads only
/// when it is opened, and the page comes back on the tab it was left on.
class PersonPage extends StatefulWidget {
  const PersonPage({super.key, required this.user, this.tab});
  final String user;

  /// The tab to open on; else the one it was left on.
  final String? tab;

  @override
  State<PersonPage> createState() => _PersonPageState();
}

class _PersonPageState extends State<PersonPage> {
  late String _tab = widget.tab ?? personTabMemory[widget.user] ?? 'overview';

  @override
  void didUpdateWidget(PersonPage old) {
    super.didUpdateWidget(old);
    if (old.user != widget.user || (widget.tab != null && old.tab != widget.tab)) _tab = widget.tab ?? personTabMemory[widget.user] ?? 'overview';
  }

  void _pick(String v) {
    personTabMemory[widget.user] = v;
    setState(() => _tab = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final user = widget.user;
    // a picture waiting on this device changes the page too, though no row of the school did
    return SchoolWatch<PersonFacts>(
      tables: {...personTables, ...peopleTables},
      query: (db, s) => readFacts(db, user),
      builder: (context, f) {
        if (!f.here) {
          return const DrillPage(title: 'Person', children: [Note('This person is no longer on this device.', tint: Tint.muted)]);
        }
        final tabs = personTabs(s, f);
        final tab = tabs.any((t) => t.key == _tab) ? _tab : 'overview';
        final name = f.name;
        final body = switch (tab) {
          'classes' => PersonClasses(user: user, name: name),
          'timetable' => PersonTimetable(user: user),
          'work' => PersonWork(user: user),
          'departments' => PersonDepartments(user: user, name: name, facts: f),
          'duties' => PersonDuties(user: user),
          'children' => PersonChildren(user: user),
          'fees' => PersonFees(user: user),
          'notices' => PersonNotices(user: user),
          'leave' => PersonLeave(user: user, name: name, facts: f),
          'pay' => PersonPay(user: user, name: name),
          'docs' => PersonDocs(user: user, name: name, facts: f),
          'access' => PersonAccess(user: user, name: name, facts: f),
          _ => PersonOverview(facts: f),
        };
        return TabbedDetail(
          kind: f.isTeacher ? 'Teacher' : f.works ? 'Staff member' : 'Guardian',
          name: 'person',
          hero: personHero(context, f),
          actions: personActions(context, s, f),
          tabs: [for (final t in tabs) (key: t.key, label: personTabLabel(t.key, facts: f), icon: t.icon)],
          tab: tab,
          onTab: _pick,
          body: body,
        );
      },
    );
  }
}

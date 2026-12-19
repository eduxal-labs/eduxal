// People: the invite form and one person's page.
//
// Inviting: staff (teachers or not) go through staff.add (phone, name, title, teaches), anyone
// else (an owner-to-be, a board member) through memberships.invite. The school gives the new
// person their id, so the device shows a placeholder row until the school's row arrives. A role
// chosen in the form is kept on this device and given (relations.assign) as soon as the school's
// row for that phone is here; if the phone already belongs to someone the school knows, at once.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_common.dart';
import 'office_a_grant.dart';
import 'office_people.dart';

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
    if (m['role'] != null) {
      giveRole(s, role: m['role'] as String, scope: m['scope'] as int, object: m['object'] as String, kind: 0, holder: hexOf(real['id']), expires: m['expires'] as int?, what: 'Give ${m['roleName']} to ${m['name']}');
    }
  }
  s.sync.store.putJson(_key(s), {'items': keep});
}

class InvitePage extends StatefulWidget {
  const InvitePage({super.key});
  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  final _form = GlobalKey<FormState>();
  final _v = <String, Object?>{'kind': 'teacher', 'title': 'Teacher'};
  String? _role;
  int _scope = Scope.school;
  String? _object;
  bool _dirty = false;

  void _set(String k, Object? v) => setState(() {
    _v[k] = v;
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    _object ??= _scope == Scope.school ? s.id : null;
    final wide = isWide(context);
    final roles = giveableRoles(s);
    final kind = _v['kind'] as String;
    final canStaff = s.access.anywhere('staff', 'add');
    final canMember = s.access.anywhere('memberships', 'invite');
    Widget f(FieldSpec spec) => FieldInput(spec: spec, value: _v[spec.name], onChanged: (v) => _set(spec.name, v));
    final form = FormCard(
      top: wide ? 18 : 0,
      children: [
        f(const FieldSpec('phone', 'Phone number', type: FieldType.tel, required: true, hint: 'This is how they sign in', placeholder: '+254 7')),
        f(const FieldSpec('name', 'Name', required: true)),
        f(const FieldSpec('email', 'Email', type: FieldType.email)),
        f(FieldSpec('kind', 'They are', type: FieldType.select, required: true, options: [
          if (canStaff) ('teacher', 'A teacher'),
          if (canStaff) ('staff', 'Staff who do not teach'),
          if (canMember) ('member', 'Not staff (an owner or board member)'),
        ])),
        if (kind != 'member') f(const FieldSpec('title', 'Job title', required: true, placeholder: 'Teacher, Bursar, Cook …')),
        FieldInput(
          spec: FieldSpec('role', 'Role to give now', type: FieldType.select, options: [('', 'None yet'), ...roles], hint: kind == 'teacher' ? 'Subject teacher comes by itself from who teaches what' : null),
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
          f(const FieldSpec('until', 'Until', type: FieldType.date, hint: 'Leave empty for no end date')),
        ],
      ],
    );
    final notes = [
      const Note('For a guardian, open the student instead: you pick whether they are the main contact, pay fees and may collect.', tint: Tint.muted),
      const SizedBox(height: 12),
      const Note('If the number already has an Eduxal account, they just get this school added.', tint: Tint.muted),
    ];
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Invite someone',
        subtitle: 'They get an SMS and the school appears in their app',
        action: 'Send invite',
        onAction: () => _submit(s, roles),
        rail: wide ? notes : const [],
        children: [
          form,
          if (!wide) ...[const SizedBox(height: 14), ...notes],
        ],
      ),
    );
  }

  void _submit(SchoolCtx s, List<(String, String)> roles) {
    if (!(_form.currentState?.validate() ?? false)) return;
    final phone = normalPhone(_v['phone'] as String);
    if (_digits(phone).length < 9) return toast('Check the phone number.', bad: true);
    final name = (_v['name'] as String).trim();
    final email = (_v['email'] as String?)?.trim();
    final kind = _v['kind'] as String;
    final title = ((_v['title'] as String?) ?? '').trim();
    if (_role != null && _object == null) return toast('Choose where the role applies.', bad: true);
    final known = s.db.first('SELECT u.id, m.status FROM users u LEFT JOIN memberships m ON m.user = u.id WHERE u.phone = ?', [phone]);
    if (known != null && known['status'] == 1 && kind == 'member') return toast('$name already belongs to ${s.name}.', bad: true);
    final now = DateTime.now().millisecondsSinceEpoch;
    final local = newId();
    final until = _v['until'] as int?;
    final expires = until == null ? null : until + 86400000 - 1;
    final holder = known == null ? local : known['id'] as List<int>;
    if (kind == 'member') {
      s.sync.act(
        'memberships',
        'invite',
        MembershipsInvite(phone: phone, name: name, email: email == null || email.isEmpty ? null : email),
        what: 'Invite $name',
        local: (l) {
          if (known == null) l.put('users', {'id': local, 'name': name, 'phone': phone, 'email': email});
          l.put('memberships', {'user': holder, 'owner': 0, 'status': 0, 'inviter': s.meBytes, 'created': now, 'updated': now});
        },
      );
    } else {
      s.sync.act(
        'staff',
        'add',
        StaffAdd(phone: phone, name: name, email: email == null || email.isEmpty ? null : email, title: title, teacher: kind == 'teacher'),
        what: 'Invite $name as $title',
        local: (l) {
          if (known == null) l.put('users', {'id': local, 'name': name, 'phone': phone, 'email': email});
          if (known == null || known['status'] == null) l.put('memberships', {'user': holder, 'owner': 0, 'status': 0, 'inviter': s.meBytes, 'created': now, 'updated': now});
          l.put('staff', {'user': holder, 'title': title, 'status': 0, 'created': now, 'updated': now});
          if (kind == 'teacher') l.put('teachers', {'user': holder, 'created': now});
        },
      );
    }
    final roleName = _role == null ? null : roles.firstWhere((r) => r.$1 == _role).$2;
    if (_role != null) {
      if (known != null) {
        giveRole(s, role: _role!, scope: _scope, object: _object!, kind: 0, holder: hexOf(known['id']), expires: expires, what: 'Give $roleName to $name');
      } else {
        final items = [...((s.sync.store.getJson(_key(s))?['items'] as List?) ?? const [])];
        items.add({'local': hexOf(local), 'phone': phone, 'name': name, 'role': _role, 'roleName': roleName, 'scope': _scope, 'object': _object, 'expires': expires});
        s.sync.store.putJson(_key(s), {'items': items});
      }
    }
    _dirty = false;
    done('Invite sent to $name${roleName == null ? '' : ', with $roleName'}.', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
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
      tables: peopleTables,
      query: (db, s) => (
        p: db.first(
          'SELECT u.name, u.phone, u.email, st.title, st.status, st.created, m.owner, m.status AS member, m.created AS joined, t.license '
          'FROM users u LEFT JOIN staff st ON st.user = u.id LEFT JOIN memberships m ON m.user = u.id LEFT JOIN teachers t ON t.user = u.id WHERE u.id = ?',
          [id],
        ),
        roles: db.select(
          'SELECT re.role, ro.name, re.resource, re.object, re.kind, re.holder, re.expires, d.name AS dept FROM relations re JOIN roles ro ON ro.id = re.role '
          'LEFT JOIN departments d ON re.kind = 1 AND d.id = re.holder '
          'WHERE (re.expires IS NULL OR re.expires > ?) AND ((re.kind = 0 AND re.holder = ?) OR (re.kind = 1 AND re.holder IN (SELECT department FROM assignments WHERE staff = ?))) ORDER BY ro.name',
          [now, id, id],
        ),
        teaches: db.select('SELECT a.stream, s.name AS subject, a.weekly FROM allocations a JOIN subjects s ON s.id = a.subject WHERE a.teacher = ? ORDER BY s.name', [id]),
        depts: db.select('SELECT d.name, a.head FROM assignments a JOIN departments d ON d.id = a.department WHERE a.staff = ? ORDER BY d.name', [id]),
        waiting: waitingIds(db, 'relations'),
      ),
      builder: (context, d) {
        final p = d.p;
        if (p == null) return const DrillPage(title: 'Person', children: [Note('This person is no longer on this device.', tint: Tint.muted)]);
        final name = p['name'] as String;
        final wide = isWide(context);
        final status = (p['status'] as int?) ?? 0;
        final canGive = s.access.anywhere('relations', 'assign') && giveableRoles(s).isNotEmpty;
        final canRevoke = s.access.anywhere('relations', 'revoke');
        final roles = Group(
          title: 'Roles',
          empty: p['owner'] == 1 ? 'Owner: can do everything here.' : 'No role yet.',
          trailing: canGive ? PlusButton(tooltip: 'Give a role', onPressed: () => go(context, GrantPage(holder: user))) : null,
          children: [
            if (p['owner'] == 1 && d.roles.isNotEmpty) const Item(icon: Icons.verified_user_outlined, tint: Tint.teal, title: 'Owner', meta: 'Can do everything here'),
            for (final r in d.roles)
              Item(
                icon: Icons.key_outlined,
                tint: r['expires'] == null ? Tint.ink : Tint.amber,
                title: r['name'] as String,
                waiting: d.waiting.contains(hexOf(r['role'])),
                meta: '${placeName(s.db, r['resource'] as int, r['object'])}'
                    '${r['kind'] == 1 ? ' · through ${r['dept'] ?? 'a department'}' : ''}'
                    ' · ${r['expires'] == null ? 'no end date' : 'until ${date(r['expires'] as int)}'}',
                action: canRevoke && r['kind'] == 0 ? 'Remove' : null,
                onAction: () => takeRole(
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
          ],
        );
        final teaches = Group(
          title: 'Teaches',
          children: [
            for (final t in d.teaches)
              Item(icon: Icons.menu_book_outlined, title: '${t['subject']} · ${placeName(s.db, Scope.stream, t['stream'])}', meta: '${t['weekly'] ?? 0} lessons a week'),
          ],
        );
        final details = Group(
          title: 'Details',
          top: wide ? 0 : 22,
          children: [
            Item(icon: Icons.call_outlined, title: (p['phone'] as String?) ?? 'No phone', meta: (p['email'] as String?) ?? 'No email'),
            Item(icon: Icons.badge_outlined, title: (p['title'] as String?)?.isNotEmpty == true ? p['title'] as String : 'No job title', meta: '${staffStatus[status]}${p['license'] != null ? ' · licence ${p['license']}' : ''}'),
            Item(icon: Icons.event_outlined, title: p['member'] == 0 ? 'Invited, not joined yet' : 'Joined', meta: date(p['joined'] as int?)),
            for (final dp in d.depts) Item(icon: Icons.apartment_outlined, title: dp['name'] as String, meta: dp['head'] == 1 ? 'Head of department' : 'Member of the department'),
          ],
        );
        final change = Group(
          title: 'Change',
          children: [
            if (s.access.anywhere('staff', 'title')) Item(icon: Icons.edit_outlined, title: 'Edit job title', meta: 'How the school names their job', action: 'Edit', onAction: () => _title(context, name, p['title'] as String?)),
            if (s.access.anywhere('staff', 'status')) Item(icon: Icons.event_busy_outlined, title: 'Change status', meta: 'Active, on leave or left', action: 'Change', onAction: () => _status(context, name, status)),
            if (s.access.anywhere('memberships', 'revoke') && p['owner'] != 1 && user != s.me)
              Item(icon: Icons.person_remove_outlined, tint: Tint.red, title: 'Remove from ${s.name}', meta: 'They lose access at once', action: 'Remove', onAction: () => _remove(context, name)),
          ],
        );
        return DrillPage(
          title: name,
          subtitle: [(p['title'] as String?) ?? '', if (p['owner'] == 1) 'Owner', staffStatus[status]!].where((x) => x.isNotEmpty).join(' · '),
          action: canGive ? 'Give a role' : null,
          onAction: () => go(context, GrantPage(holder: user)),
          rail: wide ? narrow([details, change]) : const [],
          children: [
            if (!wide) details,
            roles,
            teaches,
            if (!wide) change,
          ],
        );
      },
    );
  }

  Future<void> _title(BuildContext context, String name, String? title) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Job title for $name',
      submit: 'Save',
      fields: [FieldSpec('title', 'Job title', required: true, value: title ?? '', max: 60)],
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
    final pick = await pickOne<int>(context, title: '$name is', options: [for (final e in staffStatus.entries) if (e.key != now) (e.key, e.value, null)]);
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
    final ok = await confirm(context, title: 'Remove $name from ${s.name}?', body: 'They lose access at once and the school leaves their app. Work they recorded stays.', yes: 'Remove', danger: true);
    if (!ok || !context.mounted) return;
    s.sync.act('memberships', 'revoke', MembershipsRevoke(user: bytesOf(user)), what: 'Remove $name from the school', local: (l) => l.put('memberships', {'user': bytesOf(user), 'status': 2, 'updated': DateTime.now().millisecondsSinceEpoch}));
    done('$name removed.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

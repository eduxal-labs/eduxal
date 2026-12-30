// Give a role: a person, a department or everyone in the school, the role, where (whole school, a
// grade, class, subject, department or student) and until when. You can only give a role whose
// every line you hold yourself over the whole school (the school's rule); owners can give any role.
// A role given to everyone reaches people through its "only where" conditions. When the date
// passes the role ends by itself on every device.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../data/people.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_common.dart';

/// Roles this user may give: (id hex, name). The school lets someone give a role only when they
/// hold every one of its lines over the whole school (unconditioned, or with the same condition
/// and guard); owners can give any role.
List<(String, String)> giveableRoles(SchoolCtx s) {
  final a = s.access;
  if (!a.owner && !a.anywhere('relations', 'assign')) return const [];
  final lines = <String, List<Map<String, Object?>>>{};
  for (final p in s.db.select('SELECT role, resource, action, guard, relation, path FROM permissions')) {
    lines.putIfAbsent(hexOf(p['role']), () => []).add(p);
  }
  return [
    for (final r in s.db.select('SELECT id, name FROM roles WHERE enabled = 1 ORDER BY name'))
      if (a.owner ||
          (lines[hexOf(r['id'])] ?? const []).every(
            (p) => a.holdsFully(p['resource'] as int, p['action'] as int, guard: p['guard'] as int?, relation: p['relation'] as int?, path: p['path'] as String?),
          ))
        (hexOf(r['id']), r['name'] as String),
  ];
}

/// Where this user may give `role`: null means anywhere. A role they may give at all, they may
/// give anywhere (they hold all of it over the whole school).
List<Place>? allowedPlaces(SchoolCtx s, String? role) => null;

/// Role management: putting lines on roles and giving roles.
bool _manages(Set<int> keys) {
  final cat = Catalogue.current!;
  int? key(String t, String a) {
    final r = cat.table(t);
    final x = r?.action(a);
    return r == null || x == null ? null : r.id * 1000 + x.id;
  }

  final need = [key('permissions', 'add'), key('relations', 'assign')];
  return need.every((k) => k == null || keys.contains(k));
}

/// Would this change take role management away from the user themselves? Owners always keep it.
/// `role` with `lose` (resource * 1000 + action) drops lines from it, `gone` turns it off or
/// deletes it, `revoke` takes one holding away (role, scope, object, kind). The only safeguard on
/// roles: nobody locks themselves out of managing them. [goneToo] and [revokedToo] are what the same bulk action took away just before.
bool losesRoleManagement(SchoolCtx s, {String? role, Set<int> lose = const {}, bool gone = false, (String, int, String, int)? revoke, Set<String> goneToo = const {}, Set<(String, int, String, int)> revokedToo = const {}}) {
  final a = s.access;
  if (a.owner) return false;
  Set<int> keys({required bool after}) {
    final out = <int>{};
    for (final h in a.held) {
      if (h.scope != Scope.school) continue;
      if (after && gone && h.role == role) continue;
      if (after && (goneToo.contains(h.role) || revokedToo.contains((h.role, h.scope, h.object, h.kind)))) continue;
      if (after && revoke != null && revoke.$1 == h.role && revoke.$2 == h.scope && revoke.$3 == h.object && revoke.$4 == h.kind) continue;
      for (final p in s.db.select('SELECT resource, action, guard, relation, path FROM permissions WHERE role = ?', [bytesOf(h.role)])) {
        final k = (p['resource'] as int) * 1000 + (p['action'] as int);
        // A line with a guard or an open "only where" condition never covers the whole school.
        if (p['guard'] != null || p['path'] != null) continue;
        final rel = p['relation'] as int?;
        if (rel != null && a.relation(rel).universal != true) continue;
        if (after && h.role == role && lose.contains(k)) continue;
        out.add(k);
      }
    }
    return out;
  }

  return _manages(keys(after: false)) && !_manages(keys(after: true));
}

/// Tells the user why a change is refused; answers true when it was refused.
bool refuseLockout(SchoolCtx s, {String? role, Set<int> lose = const {}, bool gone = false, (String, int, String, int)? revoke}) {
  if (!losesRoleManagement(s, role: role, lose: lose, gone: gone, revoke: revoke)) return false;
  toast('That would take away your own access to roles and who holds them. Ask an owner, or another role manager, to make this change.');
  return true;
}

/// Sends relations.assign with its local row.
void giveRole(SchoolCtx s, {required String role, required int scope, required String object, required int kind, required String holder, int? expires, required String what}) {
  s.sync.act(
    'relations',
    'assign',
    RelationsAssign(
      role: bytesOf(role),
      scope: Int64(scope),
      object: bytesOf(object),
      kind: Int64(kind),
      holder: bytesOf(holder),
      expires: expires == null ? null : Int64(expires),
    ),
    what: what,
    local: (l) => l.put('relations', {
      'role': bytesOf(role),
      'resource': scope,
      'object': bytesOf(object),
      'kind': kind,
      'holder': bytesOf(holder),
      'grantor': s.meBytes,
      'expires': expires,
      'created': DateTime.now().millisecondsSinceEpoch,
    }),
  );
}

/// Takes a role back (relations.revoke) after asking.
Future<void> takeRole(
  BuildContext context, {
  required String role,
  required String roleName,
  required int scope,
  required String object,
  required int kind,
  required String holder,
  required String holderName,
}) async {
  final s = School.of(context);
  if (refuseLockout(s, role: role, revoke: (role, scope, object, kind))) return;
  final ok = await confirm(
    context,
    title: 'Remove $roleName from $holderName?',
    body:
        '${kind == Holder.everyone
            ? 'Everyone in the school loses'
            : kind == Holder.department
            ? 'Everyone in $holderName loses'
            : '$holderName loses'} what it allows at once, on every device. Work already recorded stays.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok) return;
  revokeRole(s, role: role, roleName: roleName, scope: scope, object: object, kind: kind, holder: holder, holderName: holderName);
  done('$roleName removed from $holderName.', offline: !s.sync.online);
}

/// relations.revoke with its local change (the caller asked first, and checked that it does not lock anyone out).
void revokeRole(SchoolCtx s, {required String role, required String roleName, required int scope, required String object, required int kind, required String holder, required String holderName}) => s.sync.act(
  'relations',
  'revoke',
  RelationsRevoke(role: bytesOf(role), scope: Int64(scope), object: bytesOf(object), kind: Int64(kind), holder: bytesOf(holder)),
  what: 'Remove $roleName from $holderName',
  local: (l) => l.remove('relations', {'role': bytesOf(role), 'resource': scope, 'object': bytesOf(object), 'kind': kind, 'holder': bytesOf(holder)}),
);

class GrantPage extends StatefulWidget {
  const GrantPage({super.key, this.role, this.holder, this.department, this.everyone = false});
  final String? role;
  final String? holder;
  final String? department;

  /// Start with "Everyone in the school" as the holder.
  final bool everyone;
  @override
  State<GrantPage> createState() => _GrantPageState();
}

class _GrantPageState extends State<GrantPage> {
  final _form = GlobalKey<FormState>();
  late int _kind = widget.everyone
      ? Holder.everyone
      : widget.department != null
      ? Holder.department
      : Holder.user;
  late String? _holder = widget.department ?? widget.holder;
  late String? _role = widget.role;
  int _scope = Scope.school;
  String? _object;
  int? _until;
  bool _dirty = false;

  void _set(VoidCallback f) => setState(() {
    f();
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    _object ??= _scope == Scope.school ? s.id : null;
    if (_kind == Holder.everyone) _holder = s.id;
    final roles = giveableRoles(s);
    if (_role != null && !roles.any((r) => r.$1 == _role)) _role = null;
    final people = [
      for (final r in s.db.select(
        'SELECT u.id, u.name, st.title FROM staff st JOIN users u ON u.id = st.user LEFT JOIN memberships m ON m.user = st.user '
        'WHERE (m.status IS NULL OR m.status IN (0, 1)) AND st.status != 2 '
        "UNION SELECT u.id, u.name, 'Owner' AS title FROM users u WHERE u.id IN ($ownersWithoutStaff) ORDER BY 2",
      ))
        (hexOf(r['id']), '${r['name']}${(r['title'] as String?)?.isNotEmpty == true ? ' · ${r['title']}' : ''}'),
    ];
    final depts = [for (final r in s.db.select('SELECT id, name FROM departments ORDER BY name')) (hexOf(r['id']), r['name'] as String)];
    final allowed = allowedPlaces(s, _role);
    if (allowed != null && allowed.isNotEmpty && !allowed.any((p) => p.scope == _scope)) {
      _scope = allowed.first.scope;
      _object = allowed.first.object;
    }
    final wide = isWide(context);
    final form = FormCard(
      top: wide ? 18 : 0,
      children: [
        Segments<int>(
          items: [(Holder.user, 'A person'), if (depts.isNotEmpty) (Holder.department, 'Department'), (Holder.everyone, 'Everyone')],
          value: _kind,
          onChanged: (v) => _set(() {
            _kind = v;
            _holder = null;
          }),
        ),
        if (_kind == Holder.everyone)
          const Note(
            'Everyone in the school holds it. Give it "only where" conditions so it reaches the right people, for example guardians of a student or whoever teaches a class.',
            tint: Tint.muted,
            icon: Icons.groups_outlined,
          )
        else
          FieldInput(
            key: ValueKey('holder$_kind'),
            spec: FieldSpec(
              'holder',
              _kind == 0 ? 'Person' : 'Department',
              type: FieldType.select,
              required: true,
              options: _kind == 0 ? people : depts,
              hint: _kind == 1 ? 'Everyone in it holds the role' : null,
            ),
            value: _holder,
            onChanged: (v) => _set(() => _holder = v as String?),
          ),
        FieldInput(
          spec: FieldSpec('role', 'Role', type: FieldType.select, required: true, options: roles, hint: s.access.owner ? null : 'Only roles you hold yourself'),
          value: _role,
          onChanged: (v) => _set(() => _role = v as String?),
        ),
        PlacePicker(
          scope: _scope,
          object: _object,
          allowed: allowed,
          onChanged: (sc, o) => _set(() {
            _scope = sc;
            _object = o;
          }),
        ),
        FieldInput(
          spec: const FieldSpec('until', 'Until', type: FieldType.date, hint: 'Leave empty for no end date'),
          value: _until,
          onChanged: (v) => _set(() => _until = v as int?),
        ),
      ],
    );
    const note = Note('When the date passes the role ends by itself, on every device, even if it is offline.', tint: Tint.muted);
    return FormGuard(
      form: _form,
      dirty: _dirty,
      child: DrillPage(
        title: 'Give a role',
        subtitle: 'You can only give what you hold yourself',
        actions: [
          Padding(
            padding: EdgeInsets.only(right: isWide(context) ? 0 : 12),
            child: Tip(icon: Icons.key_outlined, label: 'Give the role', primary: true, onPressed: roles.isEmpty ? null : () => _submit(s, people, depts, roles)),
          ),
        ],
        rail: wide ? [note] : const [],
        children: [
          if (roles.isEmpty) const Note('You do not hold a role you could give.', tint: Tint.amber, icon: Icons.lock_outline) else form,
          if (!wide) ...[const SizedBox(height: 14), note],
        ],
      ),
    );
  }

  void _submit(SchoolCtx s, List<(String, String)> people, List<(String, String)> depts, List<(String, String)> roles) {
    if (!(_form.currentState?.validate() ?? false) || _holder == null || _role == null || _object == null) return;
    final who = _kind == Holder.everyone ? 'everyone in the school' : (_kind == Holder.user ? people : depts).firstWhere((p) => p.$1 == _holder).$2.split(' · ').first;
    final role = roles.firstWhere((r) => r.$1 == _role).$2;
    final where = placeName(s.db, _scope, _object);
    final until = _until == null ? '' : ' until ${date(_until)}';
    // end of the chosen day
    final expires = _until == null ? null : _until! + 86400000 - 1;
    giveRole(s, role: _role!, scope: _scope, object: _object!, kind: _kind, holder: _holder!, expires: expires, what: 'Give $role to $who ($where)$until');
    _dirty = false;
    done(
      _kind == Holder.everyone
          ? 'Everyone in the school holds $role${_scope == Scope.school ? '' : ' for $where'}$until.'
          : '${cap(who)} is $role${_scope == Scope.school ? '' : ' for $where'}$until.',
      offline: !s.sync.online,
    );
    Navigator.of(context).pop(true);
  }
}

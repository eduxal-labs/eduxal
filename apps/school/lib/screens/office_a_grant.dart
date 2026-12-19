// Give a role: a person or a department, the role, where (whole school, a grade, class, subject,
// department or student) and until when. You can only give what you hold yourself; owners can
// give any role. When the date passes the role ends by itself on every device.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_common.dart';

/// Roles this user may give: (id hex, name). Automatic roles (from allocations, guardians, heads)
/// are not given by hand.
List<(String, String)> giveableRoles(SchoolCtx s) {
  final held = {for (final h in s.access.held) h.role};
  return [
    for (final r in s.db.select('SELECT id, name FROM roles WHERE enabled = 1 AND source = 0 ORDER BY name'))
      if (s.access.owner || held.contains(hexOf(r['id']))) (hexOf(r['id']), r['name'] as String),
  ];
}

/// Where this user may give `role`: null means anywhere (owner, or held for the whole school).
List<Place>? allowedPlaces(SchoolCtx s, String? role) {
  if (s.access.owner || role == null) return null;
  final mine = [for (final h in s.access.held) if (h.role == role) (scope: h.scope, object: h.object)];
  if (mine.any((p) => p.scope == Scope.school)) return null;
  return mine;
}

/// Sends relations.assign with its local row.
void giveRole(SchoolCtx s, {required String role, required int scope, required String object, required int kind, required String holder, int? expires, required String what}) {
  s.sync.act(
    'relations',
    'assign',
    RelationsAssign(role: bytesOf(role), scope: Int64(scope), object: bytesOf(object), kind: Int64(kind), holder: bytesOf(holder), expires: expires == null ? null : Int64(expires)),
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
Future<void> takeRole(BuildContext context, {required String role, required String roleName, required int scope, required String object, required int kind, required String holder, required String holderName}) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Remove $roleName from $holderName?',
    body: '${kind == 1 ? 'Everyone in $holderName loses' : '$holderName loses'} what it allows at once, on every device. Work already recorded stays.',
    yes: 'Remove role',
    danger: true,
  );
  if (!ok) return;
  s.sync.act(
    'relations',
    'revoke',
    RelationsRevoke(role: bytesOf(role), scope: Int64(scope), object: bytesOf(object), kind: Int64(kind), holder: bytesOf(holder)),
    what: 'Remove $roleName from $holderName',
    local: (l) => l.remove('relations', {'role': bytesOf(role), 'resource': scope, 'object': bytesOf(object), 'kind': kind, 'holder': bytesOf(holder)}),
  );
  done('$roleName removed from $holderName.', offline: !s.sync.online);
}

class GrantPage extends StatefulWidget {
  const GrantPage({super.key, this.role, this.holder, this.department});
  final String? role;
  final String? holder;
  final String? department;
  @override
  State<GrantPage> createState() => _GrantPageState();
}

class _GrantPageState extends State<GrantPage> {
  final _form = GlobalKey<FormState>();
  late int _kind = widget.department != null ? 1 : 0;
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
    final roles = giveableRoles(s);
    if (_role != null && !roles.any((r) => r.$1 == _role)) _role = null;
    final people = [
      for (final r in s.db.select(
        'SELECT u.id, u.name, st.title FROM staff st JOIN users u ON u.id = st.user LEFT JOIN memberships m ON m.user = st.user '
        'WHERE (m.status IS NULL OR m.status IN (0, 1)) AND st.status != 2 ORDER BY u.name',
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
        if (depts.isNotEmpty)
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('A person'), icon: Icon(Icons.person_outline)),
              ButtonSegment(value: 1, label: Text('A department'), icon: Icon(Icons.apartment_outlined)),
            ],
            selected: {_kind},
            onSelectionChanged: (v) => _set(() {
              _kind = v.first;
              _holder = null;
            }),
          ),
        FieldInput(
          key: ValueKey('holder$_kind'),
          spec: FieldSpec('holder', _kind == 0 ? 'Person' : 'Department', type: FieldType.select, required: true, options: _kind == 0 ? people : depts, hint: _kind == 1 ? 'Everyone in it holds the role' : null),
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
        action: 'Give role',
        onAction: () => _submit(s, people, depts, roles),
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
    final who = (_kind == 0 ? people : depts).firstWhere((p) => p.$1 == _holder).$2.split(' · ').first;
    final role = roles.firstWhere((r) => r.$1 == _role).$2;
    final where = placeName(s.db, _scope, _object);
    final until = _until == null ? '' : ' until ${date(_until)}';
    // end of the chosen day
    final expires = _until == null ? null : _until! + 86400000 - 1;
    giveRole(s, role: _role!, scope: _scope, object: _object!, kind: _kind, holder: _holder!, expires: expires, what: 'Give $role to $who ($where)$until');
    _dirty = false;
    done('$who is $role${_scope == Scope.school ? '' : ' for $where'}$until.', offline: !s.sync.online);
    Navigator.of(context).pop(true);
  }
}

// Grant a role: picks a role, a holder (a staff member or everyone in a department) and a place where it
// applies (the platform, a department or a curriculum node), with an optional end date.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../names.dart';
import '../session.dart';
import 'staff_shared.dart';

/// Resolves true once a role was granted.
Future<bool> showGrant(BuildContext context, {required List<Json> roles, String? role, String? holder, String? department}) async =>
    await showSheet<bool>(context, (c) => _GrantForm(roles: roles, role: role, holder: holder, department: department)) ?? false;

/// The levels a role can be held on, with their relation scopes.
const _levels = [('curriculums', 0), ('grades', 1), ('subjects', 2), ('topics', 6)];

class _GrantForm extends StatefulWidget {
  const _GrantForm({required this.roles, this.role, this.holder, this.department});
  final List<Json> roles;
  final String? role;
  final String? holder;
  final String? department;
  @override
  State<_GrantForm> createState() => _GrantFormState();
}

class _GrantFormState extends State<_GrantForm> with SheetForm {
  /// Only roles granted by hand, and only enabled ones.
  late final _manual = widget.roles.where((r) => r.i('source') == 0 && r.b('enabled')).toList();
  late String _role = widget.role ?? _manual.firstOrNull?.str('id') ?? '';
  late int _kind = widget.department != null ? 1 : 0;
  late String _holder = widget.department ?? widget.holder ?? '';
  late String _where = widget.department != null ? 'department' : 'platform';
  late String _dept = widget.department ?? '';
  List<Json?> _path = const [];
  int? _expires;

  /// Where the role applies, or null when not picked yet.
  ({int scope, String? object})? get _target {
    if (_where == 'platform') return (scope: 5, object: null);
    if (_where == 'department') return _dept.isEmpty ? null : (scope: 3, object: _dept);
    final deepest = _path.lastIndexWhere((p) => p != null);
    return deepest < 0 ? null : (scope: _levels[deepest].$2, object: _path[deepest]!.str('id'));
  }

  Future<void> _submit() async {
    final t = _target;
    if (_role.isEmpty) return fail('Pick a role.');
    if (_holder.isEmpty) return fail(_kind == 1 ? 'Pick a department.' : 'Pick a staff member.');
    if (t == null) return fail('Pick where the role applies.');
    await run(() async {
      await api.grant(role: _role, scope: t.scope, object: t.object, kind: _kind, holder: _holder, expires: _expires == null ? null : _expires! + day - 1000);
      if (t.object != null && _where == 'curriculum') {
        final picked = _path.lastWhere((p) => p != null);
        rememberPlace(t.scope, t.object!, picked!.str('name'));
      }
      toast('Role granted');
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final deps = session.departmentList.value;
    final staff = session.staffList.value.where((s) => s.i('status') < 3).toList();
    return FormFrame(
      title: 'Grant a role',
      intro: 'You can only grant a role whose permissions you hold yourself on that place.',
      error: error,
      busy: busy,
      submit: 'Grant role',
      busyText: 'Granting…',
      onSubmit: _submit,
      children: [
        SelectBox<String>(
          label: 'Role',
          value: _role,
          options: [for (final r in _manual) (r.str('id'), r.str('name'))],
          onChanged: (v) => setState(() => _role = v),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GroupLabel('Give it to'),
            ChoiceRow<int>(
              value: _kind,
              options: const [(0, 'A staff member'), (1, 'Everyone in a department')],
              onChanged: (k) => setState(() {
                _kind = k;
                _holder = (k == 1 ? widget.department : widget.holder) ?? '';
              }),
            ),
            const SizedBox(height: 10),
            if (_kind == 0)
              SelectBox<String>(
                label: 'Staff member',
                value: _holder,
                options: [('', 'Pick a staff member…'), for (final s in staff) (s.str('id'), '${s.str('name')} · ${s.str('title')}')],
                onChanged: (v) => setState(() => _holder = v),
              )
            else
              SelectBox<String>(
                label: 'Department',
                value: _holder,
                options: [('', 'Pick a department…'), for (final d in deps) (d.str('id'), d.str('name'))],
                onChanged: (v) => setState(() => _holder = v),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GroupLabel('Where it applies'),
            ChoiceRow<String>(
              value: _where,
              options: [('platform', 'Platform'), ('department', 'A department'), if (session.canAny('curriculums', 'view')) ('curriculum', 'Curriculum')],
              onChanged: (w) => setState(() => _where = w),
            ),
            if (_where == 'department') ...[
              const SizedBox(height: 10),
              SelectBox<String>(
                label: 'Department',
                value: _dept,
                options: [('', 'Pick a department…'), for (final d in deps) (d.str('id'), d.str('name'))],
                onChanged: (v) => setState(() => _dept = v),
              ),
            ],
            if (_where == 'curriculum') ...[
              const SizedBox(height: 10),
              NodeCascade(
                levels: [for (final l in _levels) l.$1],
                onChanged: (p) => setState(() => _path = p),
                placeholder: (i, rows, failed) => i == 0
                    ? 'Pick a curriculum…'
                    : 'Whole ${levelLabel[_levels[i - 1].$1]!.toLowerCase()}, or pick a ${levelLabel[_levels[i].$1]!.toLowerCase()}…',
              ),
            ],
          ],
        ),
        FieldInput(
          spec: const FieldSpec('expires', 'Until', type: FieldType.date, hint: 'Leave empty to keep it until revoked.'),
          value: _expires,
          onChanged: (v) => setState(() => _expires = v as int?),
        ),
      ],
    );
  }
}

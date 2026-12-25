// Grant a role: picks a role (unless given), a holder (a staff member or everyone in a department) and a place
// where it applies (the platform, a department or a curriculum node), with an optional end date.
// "All staff" gives it to every staff member (on the platform); its permission lines' "only where" conditions
// then decide where it actually applies for each person.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../session.dart';
import 'staff_shared.dart';

/// Resolves true once a role was granted. `role` given: "Give {role}", with no role picker.
/// `place` presets "Where it applies" to a curriculum node (its ids from the curriculum down);
/// `roleName` preselects the role with that name (as "Curriculum head" from a curriculum's People here).
Future<bool> showGrant(
  BuildContext context, {
  required List<Json> roles,
  String? role,
  String? holder,
  String? department,
  List<String>? place,
  String? roleName,
  bool allStaff = false,
}) async =>
    await showSheet<bool>(
      context,
      (c) => _GrantForm(roles: roles, role: role, holder: holder, department: department, place: place, roleName: roleName, allStaff: allStaff),
    ) ??
    false;

/// The levels a role can be held on, with their relation scopes.
const _levels = [('curriculums', 0), ('grades', 1), ('subjects', 2), ('topics', 6)];

/// Where a role applies; object null for the platform.
typedef PlaceTarget = ({int scope, String? object, String? name});

/// Platform, a department or a curriculum node; answers null until one is picked.
class PlacePicker extends StatefulWidget {
  const PlacePicker({super.key, required this.legend, this.department, this.path, required this.onChanged});
  final String legend;
  final String? department;

  /// A curriculum node to start on: ids from the curriculum down.
  final List<String>? path;
  final ValueChanged<PlaceTarget?> onChanged;
  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  late String _where = (widget.path?.isNotEmpty ?? false)
      ? 'curriculum'
      : widget.department != null
      ? 'department'
      : 'platform';
  late String _dept = widget.department ?? '';
  late List<Json?> _path = [
    for (final id in (widget.path ?? const <String>[]).take(_levels.length)) <String, dynamic>{'id': id},
  ];

  @override
  void initState() {
    super.initState();
    if (_where == 'curriculum') WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _emit() : null);
  }

  void _emit() {
    PlaceTarget? t;
    if (_where == 'platform') {
      t = (scope: 5, object: null, name: null);
    } else if (_where == 'department') {
      t = _dept.isEmpty ? null : (scope: 3, object: _dept, name: null);
    } else {
      final deepest = _path.lastIndexWhere((p) => p != null);
      t = deepest < 0 ? null : (scope: _levels[deepest].$2, object: _path[deepest]!.str('id'), name: _path[deepest]!.s('name'));
    }
    widget.onChanged(t);
  }

  @override
  Widget build(BuildContext context) {
    final deps = session.departmentList.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupLabel(widget.legend),
        RadioRow<String>(
          value: _where,
          options: [('platform', 'Platform'), ('department', 'A department'), if (session.canAny('curriculums', 'view')) ('curriculum', 'Curriculum')],
          onChanged: (w) {
            setState(() => _where = w);
            _emit();
          },
        ),
        if (_where == 'department') ...[
          const SizedBox(height: 10),
          SelectBox<String>(
            value: _dept,
            options: [('', 'Pick a department…'), for (final d in deps) (d.str('id'), d.str('name'))],
            onChanged: (v) {
              setState(() => _dept = v);
              _emit();
            },
          ),
        ],
        if (_where == 'curriculum') ...[
          const SizedBox(height: 10),
          _PresetCascade(
            preset: [for (final p in _path) p?.str('id') ?? ''],
            onChanged: (p) {
              setState(() => _path = p);
              _emit();
            },
          ),
        ],
      ],
    );
  }
}

/// The curriculum > grade > subject > topic selects, starting on a preset path (NodeCascade has no preset).
class _PresetCascade extends StatefulWidget {
  const _PresetCascade({required this.preset, required this.onChanged});
  final List<String> preset;
  final ValueChanged<List<Json?>> onChanged;
  @override
  State<_PresetCascade> createState() => _PresetCascadeState();
}

class _PresetCascadeState extends State<_PresetCascade> {
  late List<String> _ids = [for (var i = 0; i < _levels.length; i++) i < widget.preset.length ? widget.preset[i] : ''];
  final _rows = <String, Future<List<Json>>>{};
  final _named = <String, Json>{};

  Future<List<Json>> _load(int i) {
    final key = i == 0 ? '' : _ids[i - 1];
    return _rows.putIfAbsent('$i:$key', () {
      final f = i == 0 ? api.curriculums() : api.children(_levels[i - 1].$1, key, _levels[i].$1);
      f.then(
        (rows) {
          for (final r in rows) {
            _named[r.str('id')] = r;
          }
        },
        onError: (Object _) {
          _rows.remove('$i:$key');
        },
      );
      return f;
    });
  }

  void _pick(int i, String id) {
    setState(() => _ids = [for (var k = 0; k < _ids.length; k++) k < i ? _ids[k] : (k == i ? id : '')]);
    widget.onChanged([
      for (final id in _ids) id.isEmpty ? null : _named[id] ?? <String, dynamic>{'id': id},
    ]);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < _levels.length; i++)
        if (i == 0 || _ids[i - 1].isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: FutureBuilder<List<Json>>(
              key: ValueKey('$i:${i == 0 ? '' : _ids[i - 1]}'),
              future: _load(i),
              builder: (c, s) {
                final rows = s.data ?? const <Json>[];
                final known = rows.any((r) => r.str('id') == _ids[i]);
                return SelectBox<String>(
                  value: known ? _ids[i] : '',
                  options: [
                    (
                      '',
                      i == 0
                          ? 'Pick a curriculum…'
                          : 'Whole ${levelLabel[_levels[i - 1].$1]!.toLowerCase()}, or pick a ${levelLabel[_levels[i].$1]!.toLowerCase()}…',
                    ),
                    for (final r in rows) (r.str('id'), r.str('name')),
                  ],
                  onChanged: (v) => _pick(i, v),
                );
              },
            ),
          ),
    ],
  );
}

/// "Until (optional)" with its hint.
Widget _until(int? value, String hint, ValueChanged<int?> onChanged) => FieldInput(
  spec: FieldSpec('expires', 'Until', type: FieldType.date, hint: hint),
  value: value,
  onChanged: (v) => onChanged(v as int?),
);

class _GrantForm extends StatefulWidget {
  const _GrantForm({required this.roles, this.role, this.holder, this.department, this.place, this.roleName, this.allStaff = false});
  final List<Json> roles;

  /// Offer "All staff" (the role is not held by everyone yet).
  final bool allStaff;
  final String? role;
  final String? holder;
  final String? department;
  final List<String>? place;
  final String? roleName;
  @override
  State<_GrantForm> createState() => _GrantFormState();
}

class _GrantFormState extends State<_GrantForm> with SheetForm {
  /// Only enabled roles.
  late final _manual = widget.roles.where((r) => r.b('enabled')).toList();
  late String _role =
      widget.role ??
      _manual.where((r) => r.str('name').toLowerCase() == widget.roleName?.toLowerCase()).firstOrNull?.str('id') ??
      _manual.firstOrNull?.str('id') ??
      '';
  late int _kind = widget.department != null ? 1 : 0;
  late String _holder = widget.department ?? widget.holder ?? '';
  late PlaceTarget? _target = widget.department != null ? (scope: 3, object: widget.department, name: null) : (scope: 5, object: null, name: null);
  int? _expires;

  String get _roleName => widget.roles.where((r) => r.str('id') == _role).map((r) => r.str('name')).firstOrNull ?? 'Role';

  Future<void> _submit() async {
    final t = _target;
    if (_role.isEmpty) return fail('Pick a role.');
    if (_kind == 2) {
      await run(() async {
        await api.grantEveryone(_role);
        toast('$_roleName given to all staff');
        if (mounted) Navigator.of(context).pop(true);
      });
      return;
    }
    if (_holder.isEmpty) return fail(_kind == 1 ? 'Pick a department.' : 'Pick a staff member.');
    if (t == null) return fail('Pick where the role applies.');
    await run(() async {
      await api.grant(role: _role, scope: t.scope, object: t.object, kind: _kind, holder: _holder, expires: _expires == null ? null : _expires! + day - 1000);
      if (t.object != null && t.name != null) rememberPlace(t.scope, t.object!, t.name!);
      final list = _kind == 1 ? session.departmentList.value : session.staffList.value;
      final holder = list.where((x) => x.str('id') == _holder).map((x) => x.str('name')).firstOrNull;
      toast(holder != null ? '$_roleName given to $holder' : '$_roleName granted');
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final deps = session.departmentList.value;
    final staff = session.staffList.value.where((s) => s.i('status') < 3).toList();
    final given = widget.role != null;
    return FormFrame(
      title: given ? 'Give $_roleName' : 'Grant a role',
      intro: 'You can only grant a role whose permissions you hold yourself on that place.',
      error: error,
      busy: busy,
      submit: given ? 'Give role' : 'Grant role',
      busyText: 'Granting…',
      onSubmit: _role.isEmpty || (_kind != 2 && (_holder.isEmpty || _target == null)) ? null : _submit,
      children: [
        if (!given)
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
            RadioRow<int>(
              value: _kind,
              options: [(0, 'A staff member'), (1, 'Everyone in a department'), if (widget.allStaff) (2, 'All staff')],
              onChanged: (k) => setState(() {
                _kind = k;
                _holder = (k == 1 ? widget.department : widget.holder) ?? '';
              }),
            ),
            const SizedBox(height: 10),
            if (_kind == 2)
              Text(
                'Every staff member holds it on the platform. Its "only where" conditions decide where it applies for each person, e.g. only in a curriculum they head.',
                style: Ex.mutedSmall,
              )
            else if (_kind == 0)
              SelectBox<String>(
                value: _holder,
                options: [('', 'Pick a staff member…'), for (final s in staff) (s.str('id'), '${s.str('name')} · ${s.str('title')}')],
                onChanged: (v) => setState(() => _holder = v),
              )
            else
              SelectBox<String>(
                value: _holder,
                options: [('', 'Pick a department…'), for (final d in deps) (d.str('id'), d.str('name'))],
                onChanged: (v) => setState(() => _holder = v),
              ),
          ],
        ),
        if (_kind != 2) ...[
          PlacePicker(legend: 'Where it applies', department: widget.department, path: widget.place, onChanged: (t) => setState(() => _target = t)),
          _until(_expires, 'Leave empty to keep it until revoked.', (v) => setState(() => _expires = v)),
        ],
      ],
    );
  }
}

List<int> idsOf(Object? v) => v is List
    ? [
        for (final x in v)
          if (x is num) x.toInt() else if (x is Map && x['id'] is num) (x['id'] as num).toInt(),
      ]
    : <int>[];

/// "author" -> "Author"; underscores read as spaces.
String readable(String s) {
  final t = s.replaceAll('_', ' ');
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

/// Scopes a relationship can be on: relation scope, name, and curriculum level index (null for departments).
const memberScopes = [(0, 'curriculum', 0), (1, 'grade', 1), (2, 'subject', 2), (6, 'topic', 3), (3, 'department', null)];
String ruleScopeName(int scope) => memberScopes.where((m) => m.$1 == scope).map((m) => m.$2).firstOrNull ?? 'place';

/// The relationships people can have to a place: a fixed list (head 1, deputy 2, author 3, reviewer 4,
/// member 0). The catalogue's relationships are now the "only where" conditions, not this list.
List<Json> relationshipsOf([Json? _]) => const [
      {'id': 1, 'name': 'head'},
      {'id': 2, 'name': 'deputy'},
      {'id': 3, 'name': 'author'},
      {'id': 4, 'name': 'reviewer'},
      {'id': 0, 'name': 'member'},
    ];

/// "head" -> "Head"; null reads as Member.
String relName(Object? r) {
  final n = r is Map ? r['name'] as String? : r as String?;
  return n == null || n.isEmpty ? 'Member' : n[0].toUpperCase() + n.substring(1);
}


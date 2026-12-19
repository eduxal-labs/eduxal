// Grant a role: picks a role (unless given), a holder (a staff member or everyone in a department) and a place
// where it applies (the platform, a department or a curriculum node), with an optional end date.
// Also the rule dialog: "anyone who is <relation> of an item gets the role's permissions on that item".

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
}) async =>
    await showSheet<bool>(context, (c) => _GrantForm(roles: roles, role: role, holder: holder, department: department, place: place, roleName: roleName)) ??
    false;

/// Resolves true once a rule was added to the role.
Future<bool> showRule(BuildContext context, {required Json role, required Json catalogue}) async =>
    await showSheet<bool>(context, (c) => _RuleForm(role: role, catalogue: catalogue)) ?? false;

/// The levels a role can be held on, with their relation scopes.
const _levels = [('curriculums', 0), ('grades', 1), ('subjects', 2), ('topics', 6)];

/// Where a role or rule applies; object null for the platform.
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
        ChoiceRow<String>(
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
  const _PresetCascade({super.key, required this.preset, required this.onChanged, this.depth});
  final List<String> preset;

  /// Show only this many levels (a rule on one grade shows curriculum and grade); all four when null.
  final int? depth;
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
      for (var i = 0; i < (widget.depth ?? _levels.length); i++)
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
                  label: levelLabel[_levels[i].$1],
                  value: known ? _ids[i] : '',
                  options: [
                    (
                      '',
                      i == 0
                          ? 'Pick a curriculum…'
                          : widget.depth != null
                          ? 'Pick a ${levelLabel[_levels[i].$1]!.toLowerCase()}…'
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
  const _GrantForm({required this.roles, this.role, this.holder, this.department, this.place, this.roleName});
  final List<Json> roles;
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
      onSubmit: _role.isEmpty || _holder.isEmpty || _target == null ? null : _submit,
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
        PlacePicker(legend: 'Where it applies', department: widget.department, path: widget.place, onChanged: (t) => setState(() => _target = t)),
        _until(_expires, 'Leave empty to keep it until revoked.', (v) => setState(() => _expires = v)),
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

/// Scopes a rule (and a relationship) can be on: relation scope, name, and curriculum level index (null for departments).
const memberScopes = [(0, 'curriculum', 0), (1, 'grade', 1), (2, 'subject', 2), (6, 'topic', 3), (3, 'department', null)];
String ruleScopeName(int scope) => memberScopes.where((m) => m.$1 == scope).map((m) => m.$2).firstOrNull ?? 'place';

/// The relationships people can have to a place (catalogue.relationships), with a fallback.
List<Json> relationshipsOf(Json catalogue) {
  final l = catalogue.list('relationships');
  return l.isNotEmpty
      ? l
      : const [
          {'id': 0, 'name': 'member'},
          {'id': 1, 'name': 'head'},
        ];
}

/// "head" -> "Head"; null reads as Member.
String relName(Object? r) {
  final n = r is Map ? r['name'] as String? : r as String?;
  return n == null || n.isEmpty ? 'Member' : n[0].toUpperCase() + n.substring(1);
}

/// "Every `relationship` of a `scope` (or of one place) holds `role` there, and on everything under it."
class _RuleForm extends StatefulWidget {
  const _RuleForm({required this.role, required this.catalogue});
  final Json role;
  final Json catalogue;
  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> with SheetForm {
  late final _rels = relationshipsOf(widget.catalogue);
  late final _scopes = [
    for (final m in memberScopes)
      if (widget.catalogue.list('memberScopes').isEmpty || idsOf(widget.catalogue['memberScopes']).contains(m.$1)) m,
  ];
  late int _rel = _rels.where((r) => r.s('name') == 'head').map((r) => r.i('id')).firstOrNull ?? _rels.first.i('id');
  int _scope = 0;
  bool _one = false;
  String _dept = '';
  Json? _node;
  int? _expires;

  int? get _depth => memberScopes.where((m) => m.$1 == _scope).first.$3;
  String? get _object => !_one ? null : (_depth == null ? (_dept.isEmpty ? null : _dept) : _node?.s('id'));
  String? get _objectName => _depth == null
      ? session.departmentList.value.where((d) => d.str('id') == _dept).map((d) => d.str('name')).firstOrNull
      : _node?.s('name');
  String get _relLabel => _rels.where((r) => r.i('id') == _rel).map((r) => r.str('name')).firstOrNull ?? 'member';
  String get _sentence => 'Every $_relLabel of ${!_one ? 'a ${ruleScopeName(_scope)}' : _objectName ?? 'this ${ruleScopeName(_scope)}'}';

  Future<void> _submit() async {
    if (_one && _object == null) return fail('Pick the ${ruleScopeName(_scope)}.');
    final role = widget.role.str('name');
    await run(() async {
      try {
        final r = await api.addRoleRule(
          widget.role.str('id'),
          relationship: _rel,
          scope: _scope,
          object: _object,
          expires: _expires == null ? null : _expires! + day - 1000,
        );
        if (_object != null && _objectName != null) rememberPlace(_scope, _object!, _objectName!);
        toast('Rule added: ${r.s('label') ?? _sentence} holds $role');
        if (mounted) Navigator.of(context).pop(true);
      } on ApiError catch (e) {
        if (e.code == 'already_held') throw ApiError(e.status, e.code, 'This role already has that rule.');
        if (e.code == 'not_held') throw ApiError(e.status, e.code, 'You can only add rules for roles whose permissions you hold there.');
        rethrow;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scopeName = ruleScopeName(_scope);
    return FormFrame(
      title: 'Add a rule',
      error: error,
      busy: busy,
      submit: 'Add rule',
      busyText: 'Adding…',
      onSubmit: _one && _object == null ? null : _submit,
      children: [
        Text.rich(
          TextSpan(
            style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
            children: [
              TextSpan(
                text: _sentence,
                style: const TextStyle(fontWeight: FontWeight.w700, color: Ex.ink),
              ),
              TextSpan(
                text:
                    ' holds ${widget.role.str('name')} there, and on everything under it. Set people\'s relationships on the curriculum or department itself.',
              ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SelectBox<int>(
                label: 'Relationship',
                value: _rel,
                options: [for (final r in _rels) (r.i('id'), '${relName(r)}${r.s('name') == 'member' ? ' (anyone related)' : ''}')],
                onChanged: (v) => setState(() => _rel = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SelectBox<int>(
                label: 'Of a',
                value: _scope,
                options: [for (final m in _scopes) (m.$1, readable(m.$2))],
                onChanged: (v) => setState(() {
                  _scope = v;
                  _node = null;
                  _dept = '';
                }),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GroupLabel('Which'),
            ChoiceRow<bool>(
              value: _one,
              options: [(false, 'Every $scopeName'), (true, 'One $scopeName')],
              onChanged: (v) => setState(() => _one = v),
            ),
            if (_one) ...[
              const SizedBox(height: 10),
              if (_depth == null)
                SelectBox<String>(
                  value: _dept,
                  options: [('', 'Pick a department…'), for (final d in session.departmentList.value) (d.str('id'), d.str('name'))],
                  onChanged: (v) => setState(() => _dept = v),
                )
              else
                _PresetCascade(
                  key: ValueKey(_scope),
                  preset: const [],
                  depth: _depth! + 1,
                  onChanged: (p) => setState(() => _node = p.length > _depth! ? p[_depth!] : null),
                ),
            ],
          ],
        ),
        _until(_expires, 'Leave empty to keep it until removed.', (v) => setState(() => _expires = v)),
      ],
    );
  }
}

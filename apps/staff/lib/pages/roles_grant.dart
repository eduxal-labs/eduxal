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
                  label: levelLabel[_levels[i].$1],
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
  spec: FieldSpec('expires', 'Until (optional)', type: FieldType.date, hint: hint),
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
  /// Only roles granted by hand, and only enabled ones.
  late final _manual = widget.roles.where((r) => r.i('source') == 0 && r.b('enabled')).toList();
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

/// The role's permissions a rule with this relation would bring (unguarded, or guarded by that relation).
List<Json> appliesFor(Json role, int relation) => [
  for (final r in role.list('resources'))
    for (final a in r.list('actions'))
      if (idsOf(a['guards']).contains(relation) && (a.n('guard') == null || a.n('guard') == relation)) {'resource': r.i('resource'), 'action': a.i('action')},
];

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

/// "Anyone assigned", as a rule's relation reads.
String ruleWho(Json? relation) => 'Anyone ${relation?.s('name') ?? 'related'}';

/// Resource groups of a rule's applies list: a pale box per resource with its action icons.
class AppliesList extends StatelessWidget {
  const AppliesList({super.key, required this.catalogue, required this.applies});
  final Json catalogue;
  final List<Json> applies;
  @override
  Widget build(BuildContext context) {
    final groups = <int, List<int>>{};
    for (final a in applies) {
      groups.putIfAbsent(a.i('resource'), () => []).add(a.i('action'));
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final e in groups.entries)
          () {
            final res = catalogue.list('resources').where((r) => r.i('id') == e.key).firstOrNull;
            final name = res == null ? 'Resource ${e.key}' : readable(res.str('name'));
            String act(int id) => res?.list('actions').where((x) => x.i('id') == id).map((x) => x.str('name')).firstOrNull ?? 'action $id';
            return Tooltip(
              message: '$name: ${e.value.map((a) => act(a).toLowerCase()).join(', ')}',
              child: Container(
                constraints: const BoxConstraints(minHeight: 28),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Ex.paper2,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: Ex.line2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(resourceIcon(res?.str('name') ?? ''), size: 13, color: Ex.ink),
                    const SizedBox(width: 4),
                    Text(name, style: Ex.text(size: 12.5, weight: FontWeight.w600)),
                    for (final a in e.value) ...[
                      const SizedBox(width: 4),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(6)),
                        child: Icon(actionIcon(act(a), resource: res?.str('name')), size: 13, color: Ex.tealInk),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }(),
      ],
    );
  }
}

class _RuleForm extends StatefulWidget {
  const _RuleForm({required this.role, required this.catalogue});
  final Json role;
  final Json catalogue;
  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> with SheetForm {
  late final _options = [for (final g in widget.catalogue.list('guards')) (guard: g, applies: appliesFor(widget.role, g.i('id')))];
  late int? _relation = _options.where((o) => o.applies.isNotEmpty).map((o) => o.guard.i('id')).firstOrNull;
  PlaceTarget? _place = (scope: 5, object: null, name: null);
  int? _expires;

  ({Json guard, List<Json> applies})? get _chosen => _options.where((o) => o.guard.i('id') == _relation).firstOrNull;

  Future<void> _submit() async {
    final o = _chosen;
    final t = _place;
    if (o == null || o.applies.isEmpty) return fail('Pick a relation.');
    if (t == null) return fail('Pick where the rule applies.');
    final role = widget.role.str('name');
    await run(() async {
      try {
        final r = await api.addRoleRule(
          widget.role.str('id'),
          o.guard.i('id'),
          scope: t.scope == 5 ? null : t.scope,
          object: t.scope == 5 ? null : t.object,
          expires: _expires == null ? null : _expires! + day - 1000,
        );
        if (t.object != null && t.name != null) rememberPlace(t.scope, t.object!, t.name!);
        final n = r.list('applies').length;
        toast('Rule added: ${ruleWho(r.obj('relation') ?? o.guard)} gets $role on ${plural(n, 'action')}');
        if (mounted) Navigator.of(context).pop(true);
      } on ApiError catch (e) {
        if (e.code == 'rule_applies_to_nothing') throw ApiError(e.status, e.code, 'None of $role\'s permissions can be limited to ${o.guard.str('name')}.');
        rethrow;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    return FormFrame(
      title: 'Add a rule',
      error: error,
      busy: busy,
      submit: 'Add rule',
      busyText: 'Adding…',
      onSubmit: chosen == null || chosen.applies.isEmpty || _place == null ? null : _submit,
      children: [
        Text.rich(
          TextSpan(
            style: Ex.text(size: 14, color: Ex.muted, height: 1.45),
            children: [
              const TextSpan(text: 'Anyone who is '),
              TextSpan(
                text: chosen?.guard.str('name') ?? '…',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Ex.ink),
              ),
              TextSpan(
                text:
                    ' of an item gets ${widget.role.str('name')}\'s permissions on that item only. Every active staff member is covered; nobody needs to be added.',
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GroupLabel('Relation'),
            for (final o in _options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _RelationOption(
                  guard: o.guard,
                  on: _relation == o.guard.i('id'),
                  off: o.applies.isEmpty,
                  onTap: () => setState(() => _relation = o.guard.i('id')),
                ),
              ),
          ],
        ),
        if (chosen != null && chosen.applies.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GroupLabel('Applies to'),
              AppliesList(catalogue: widget.catalogue, applies: chosen.applies),
            ],
          ),
        PlacePicker(legend: 'Where it applies', onChanged: (t) => setState(() => _place = t)),
        _until(_expires, 'Leave empty to keep it until removed.', (v) => setState(() => _expires = v)),
      ],
    );
  }
}

/// A radio card: the relation's icon, name and description (greyed when no permission on the role takes it).
class _RelationOption extends StatelessWidget {
  const _RelationOption({required this.guard, required this.on, required this.off, required this.onTap});
  final Json guard;
  final bool on;
  final bool off;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: off ? Ex.paper2 : Ex.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: on ? Ex.teal : Ex.line),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: off ? null : onTap,
      child: Container(
        decoration: on
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Ex.tealSoft, spreadRadius: 3)],
              )
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(on ? LucideIcons.circleDot : LucideIcons.circle, size: 16, color: off ? Ex.faint : (on ? Ex.teal : Ex.muted)),
            const SizedBox(width: 10),
            Icon(guardIcon, size: 16, color: off ? Ex.faint : (on ? Ex.tealInk : Ex.muted)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    readable(guard.str('name')),
                    style: Ex.text(size: 14, weight: FontWeight.w600, color: off ? Ex.faint : Ex.ink),
                  ),
                  Text(
                    off ? 'No permission on this role can use it' : guard.s('description') ?? '',
                    style: Ex.mutedSmall.copyWith(color: off ? Ex.faint : null),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

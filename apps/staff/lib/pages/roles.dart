// Roles: a plain list of roles. Opening one shows a sheet with two tabs: Permissions (resources with
// access set, their actions and relation guards) and Assignments (who holds it where, + to assign).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'roles_grant.dart';
import 'staff_shared.dart';

/// "Platform", "Grade · CBC › Grade 7": the relation's own object_name, so no lookups.
String relationPlace(Json h) => h.i('scope') == 5 ? 'Platform' : '${scopeName[h.i('scope')] ?? 'Scope'} · ${h.s('object_name') ?? 'removed'}';

/// The catalogue changes only with a deploy: fetched once.
Future<Json>? _catalogue;
Future<Json> catalogue() => _catalogue ??= api.catalogue().catchError((Object e) {
  _catalogue = null;
  throw e;
});

class RolesPage extends StatefulWidget {
  const RolesPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<RolesPage> createState() => _RolesPageState();
}

class _RolesPageState extends State<RolesPage> {
  late final _panel = RoutePanel(this);
  late final _roles = Fetched(api.roles, start: false);
  bool _newPending = false;
  bool _grantPending = false;

  RouteArgs get args => widget.args;
  bool get _canRoles => session.canAny('roles', 'list');

  String get _path => args.p('id') == null ? '/roles' : '/roles/${args.p('id')}';

  @override
  void initState() {
    super.initState();
    if (_canRoles) _roles.load();
    _sync();
  }

  @override
  void didUpdateWidget(covariant RolesPage old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _panel.dispose();
    _roles.dispose();
    super.dispose();
  }

  void _sync() {
    _panel.show(
      session.canAny('roles', 'view') ? args.p('id') : null,
      title: 'Role details',
      wide: true,
      body: (id) => RoleDetail(id: id, roles: () => _roles.data ?? const [], onChanged: () => _roles.load(quiet: true), onOpen: _openRole, onClose: _closeRole),
      closeTo: () => withQuery('/roles', args.query),
    );
    if (args.q('new') == null) {
      _newPending = false;
    } else if (!_newPending && session.canAny('roles', 'create')) {
      _newPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(withQuery(_path, {...args.query, 'new': null}));
        _create();
      });
    }
    if (args.q('grant') == null) {
      _grantPending = false;
    } else if (!_grantPending && session.canAny('relations', 'assign role')) {
      _grantPending = true;
      final preset = (holder: args.q('holder'), department: args.q('department'));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(withQuery(_path, {...args.query, 'grant': null, 'holder': null, 'department': null}));
        _grant(holder: preset.holder, department: preset.department);
      });
    }
  }

  void _openRole(String id) => context.go(withQuery('/roles/$id', args.query));
  void _closeRole() => context.go(withQuery('/roles', args.query));

  Future<void> _create() async {
    String? id;
    final ok = await openForm(
      context,
      title: 'New role',
      intro: 'Starts with no permissions. To start from a default, clone it instead.',
      submit: 'Create role',
      fields: const [
        FieldSpec('name', 'Name', required: true, max: 80),
        FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500),
      ],
      onSubmit: (v) async => id = (await api.createRole(v.text('name')!, description: v.text('description'))).s('id'),
    );
    if (!ok || !mounted) return;
    toast('Role created');
    _roles.load(quiet: true);
    if (id != null) _openRole(id!);
  }

  Future<void> _grant({String? holder, String? department}) async {
    final ok = await showGrant(context, roles: _roles.data ?? const [], holder: holder, department: department);
    if (!ok || !mounted) return;
    session.refreshMe();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, _roles]),
    builder: (context, _) => SingleChildScrollView(
      child: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHead(
              title: 'Roles',
              sub: 'A role is a set of permissions. Open one to change what it allows and who it is assigned to.',
              actions: [
                if (session.canAny('roles', 'create'))
                  FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add, size: 18), label: const Text('New role')),
              ],
            ),
            if (!_canRoles)
              const EmptyState(icon: Icons.key_off_outlined, title: 'You cannot see roles')
            else
              FetchedView<List<Json>>(
                fetched: _roles,
                rows: 6,
                builder: (c, roles) => _RoleList(roles: roles, selected: args.p('id'), onOpen: _openRole, onChanged: () => _roles.load(quiet: true)),
              ),
          ],
        ),
      ),
    ),
  );
}

class _RoleChips extends StatelessWidget {
  const _RoleChips(this.r);
  final Json r;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      if (r.b('locked')) const ToneChip('Default', tone: Tone.info),
      if (r.i('source') == 3) const ToneChip('Automatic', tone: Tone.info),
      if (!r.b('enabled')) const ToneChip('Disabled', tone: Tone.bad),
    ],
  );
}

bool _hasChips(Json r) => r.b('locked') || r.i('source') == 3 || !r.b('enabled');

/// Clones a role; resolves the new role's id, or null when cancelled.
Future<String?> cloneRole(BuildContext context, Json r) async {
  String? id;
  final ok = await openForm(
    context,
    title: 'Clone ${r.str('name')}',
    intro: 'The copy starts with the same permissions and can be edited.',
    submit: 'Clone role',
    fields: [FieldSpec('name', 'Name of the copy', required: true, max: 80, value: '${r.str('name')} (copy)')],
    onSubmit: (v) async => id = (await api.cloneRole(r.str('id'), v.text('name')!)).s('id'),
  );
  if (!ok) return null;
  toast('Role cloned');
  return id;
}

/// Enables or disables a role after asking; resolves true when it changed.
Future<bool> toggleRole(BuildContext context, Json r) async {
  final on = r.b('enabled');
  final ok = await confirmAction(
    context,
    title: on ? 'Disable ${r.str('name')}?' : 'Enable ${r.str('name')}?',
    body: on
        ? 'Everyone holding it loses what it allows at once. Their relations stay, so enabling it again restores them.'
        : 'Everyone holding it gets what it allows at once.',
    action: on ? 'Disable role' : 'Enable role',
    danger: on,
    run: () => api.updateRole(r.str('id'), enabled: !on),
  );
  if (!ok) return false;
  toast(on ? 'Role disabled' : 'Role enabled');
  session.refreshMe();
  return true;
}

class _RoleList extends StatelessWidget {
  const _RoleList({required this.roles, required this.selected, required this.onOpen, required this.onChanged});
  final List<Json> roles;
  final String? selected;
  final ValueChanged<String> onOpen;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    if (roles.isEmpty) return const EmptyState(icon: Icons.key_outlined, title: 'No roles');
    String? nameOf(String? id) => roles.where((r) => r.str('id') == id).map((r) => r.str('name')).firstOrNull;
    final canOpen = session.canAny('roles', 'view');
    return Column(
      children: [
        for (final r in roles)
          LineTile(
            selected: selected == r.str('id'),
            onTap: canOpen ? () => onOpen(r.str('id')) : null,
            leading: const RowIcon(Icons.key_outlined),
            title: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [Text(r.str('name')), if (_hasChips(r)) _RoleChips(r)],
            ),
            subtitle: Text('${r.s('description') ?? 'No description'}${nameOf(r.s('parent')) != null ? ' · cloned from ${nameOf(r.s('parent'))}' : ''}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (session.can('roles', 'clone'))
                  Tip(
                    icon: Icons.copy_outlined,
                    label: 'Clone',
                    size: 18,
                    onPressed: () async {
                      final id = await cloneRole(context, r);
                      if (id == null) return;
                      onChanged();
                      onOpen(id);
                    },
                  ),
                if (session.can('roles', 'enable or disable')) ...[
                  const SizedBox(width: 6),
                  Tip(
                    icon: r.b('enabled') ? Icons.pause_outlined : Icons.play_arrow_outlined,
                    label: r.b('enabled') ? 'Disable' : 'Enable',
                    size: 18,
                    onPressed: () async {
                      if (await toggleRole(context, r)) onChanged();
                    },
                  ),
                ],
                if (canOpen)
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.chevron_right, size: 20, color: Ex.faint),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class RoleDetail extends StatefulWidget {
  const RoleDetail({super.key, required this.id, required this.roles, required this.onChanged, required this.onOpen, required this.onClose});
  final String id;
  final List<Json> Function() roles;
  final VoidCallback onChanged;
  final ValueChanged<String> onOpen;
  final VoidCallback onClose;
  @override
  State<RoleDetail> createState() => _RoleDetailState();
}

class _RoleDetailState extends State<RoleDetail> {
  final _open = <int>{};
  String _tab = 'permissions';
  late final _role = Fetched(() async {
    final r = await Future.wait([api.role(widget.id), catalogue()]);
    return (role: r[0], catalogue: r[1]);
  });
  late final _holders = Fetched(() => api.roleAssignments(widget.id), start: session.canAny('relations', 'list holders'));
  bool _busy = false;

  @override
  void dispose() {
    _role.dispose();
    _holders.dispose();
    super.dispose();
  }

  bool _editable(Json r) => (session.can('permissions', 'add to role') || session.can('permissions', 'remove from role'));

  /// Runs a permission change; the answer carries the role's new permissions and resources.
  Future<void> _change(Future<Json> Function() f, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final out = await f();
      final d = _role.data!;
      _role.set((role: {...d.role, 'permissions': out['permissions'], 'resources': out['resources']}, catalogue: d.catalogue));
      toast(done);
      session.refreshMe();
      widget.onChanged();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reload() async {
    await _role.load(quiet: true);
    widget.onChanged();
  }

  Future<void> _edit(Json r) async {
    final ok = await openForm(
      context,
      title: 'Edit role',
      submit: 'Save',
      fields: [
        FieldSpec('name', 'Name', required: true, max: 80, value: r.str('name')),
        FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500, value: r.s('description') ?? ''),
      ],
      onSubmit: (v) => api.updateRole(r.str('id'), name: v.text('name'), description: v.text('description')),
    );
    if (!ok) return;
    toast('Role saved');
    await _reload();
  }

  Future<void> _remove(Json r) async {
    final ok = await confirmAction(
      context,
      title: 'Delete ${r.str('name')}?',
      body: 'Everyone holding it loses it. This cannot be undone.',
      action: 'Delete role',
      run: () => api.deleteRole(r.str('id')),
    );
    if (!ok) return;
    toast('Role deleted');
    widget.onChanged();
    widget.onClose();
  }

  Future<void> _revoke(Json h) async {
    final ok = await confirmAction(
      context,
      title: 'Take ${h.str('role_name')} from ${h.s('holder_name') ?? 'this holder'}?',
      action: 'Revoke role',
      run: () => api.revoke(role: h.str('role'), scope: h.i('scope'), object: h.str('object'), kind: h.i('kind'), holder: h.str('holder')),
    );
    if (!ok) return;
    toast('Role revoked');
    _holders.load(quiet: true);
    session.refreshMe();
  }

  @override
  Widget build(BuildContext context) => FetchedView<({Json role, Json catalogue})>(
    fetched: _role,
    rows: 8,
    height: 40,
    builder: (context, d) => ListenableBuilder(listenable: Listenable.merge([session, _holders]), builder: (context, _) => _body(d.role, d.catalogue)),
  );

  Widget _body(Json r, Json cat) {
    final editable = _editable(r);
    return PanelBody(
      children: [
        PanelHead(
          leading: const RowIcon(Icons.key_outlined, size: 52),
          title: r.str('name'),
          lines: [Text(r.s('description') ?? 'No description')],
          chips: [if (_hasChips(r)) _RoleChips(r)],
        ),
        Toolbar(
          children: [
            if (session.can('roles', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Edit name and description', onPressed: () => _edit(r)),
            if (session.can('roles', 'clone'))
              Tip(
                icon: Icons.copy_outlined,
                label: 'Clone',
                onPressed: () async {
                  final id = await cloneRole(context, r);
                  if (id == null) return;
                  widget.onChanged();
                  widget.onOpen(id);
                },
              ),
            if (session.can('roles', 'enable or disable'))
              OutlinedButton.icon(
                onPressed: () async {
                  if (await toggleRole(context, r)) await _reload();
                },
                icon: Icon(r.b('enabled') ? Icons.pause_outlined : Icons.play_arrow_outlined, size: 18),
                label: Text(r.b('enabled') ? 'Disable' : 'Enable'),
              ),
            if (session.can('roles', 'delete')) DangerButton(icon: Icons.delete_outline, label: 'Delete role', onPressed: () => _remove(r)),
          ],
        ),
        FilterTabs<String>(
          value: _tab,
          options: [
            ('permissions', 'Permissions', r.list('permissions').length),
            if (_canHolders)
              ('assignments', 'Assignments', _holders.data == null ? null : _holders.data!.list('holders').length + _holders.data!.list('rules').length),
          ],
          onChanged: (v) => setState(() => _tab = v),
        ),
        const SizedBox(height: 4),
        if (_tab == 'assignments' && _canHolders) ..._assignments(r, cat) else ..._permissions(r, cat, editable),
      ],
    );
  }

  bool get _canHolders => session.canAny('relations', 'list holders');

  /// Who holds the role and where, and the rules that give it by relation. + assigns it.
  List<Widget> _assignments(Json r, Json cat) {
    final d = _holders.data;
    final canAssign = session.canAny('relations', 'assign role') && r.i('source') == 0 && r.b('enabled');
    final canRevoke = session.canAny('relations', 'revoke role');
    final holders = d?.list('holders') ?? const <Json>[];
    final rules = d?.list('rules') ?? const <Json>[];
    return [
      SectionTitle(
        'Assigned to',
        trailing: canAssign ? Tip(icon: Icons.add, label: 'Assign to a person or by a rule', onPressed: () => _assign(r, cat)) : null,
      ),
      if (d == null)
        const Skeleton(rows: 3)
      else if (holders.isEmpty && rules.isEmpty)
        EmptyState(
          icon: Icons.person_off_outlined,
          title: r.i('source') == 3 ? 'Held automatically' : 'Not assigned yet',
          body: r.i('source') == 3
              ? 'Every department head holds it on their own department.'
              : (canAssign ? 'Use + to assign it to a person, a department, or by a rule.' : null),
        )
      else ...[
        for (final rule in rules)
          LineTile(
            dense: true,
            leading: RowIcon(guardIcon, tone: Tone.info, size: 32),
            title: Text(_who(rule.obj('relation')?.str('name') ?? ''), style: Ex.text(size: 14.5)),
            subtitle: Text(
              '${_appliesText(cat, rule.list('applies'))} · ${relationPlace(rule)}${rule.i('expires') > 0 ? ' · until ${date(rule.n('expires'))}' : ''}',
            ),
            trailing: canRevoke ? Tip(icon: Icons.close, label: 'Remove rule', size: 18, onPressed: () => _removeRule(r, rule)) : null,
          ),
        for (final h in holders)
          LineTile(
            dense: true,
            leading: h.i('kind') == 1
                ? const RowIcon(Icons.apartment_outlined, tone: Tone.off, size: 32)
                : PersonAvatar(name: h.s('holder_name') ?? '?', id: h.s('holder'), photo: h.n('holder_photo'), size: 32),
            title: Text(h.s('holder_name') ?? h.str('holder'), style: Ex.text(size: 14.5)),
            subtitle: Text(
              '${h.i('kind') == 1 ? 'Everyone in the department · ' : ''}${relationPlace(h)}${h.i('expires') > 0 ? ' · until ${date(h.n('expires'))}' : ''}',
            ),
            trailing: canRevoke ? Tip(icon: Icons.close, label: 'Revoke', size: 18, onPressed: () => _revoke(h)) : null,
          ),
      ],
    ];
  }

  /// "Lessons: view, publish · Questions: view"
  String _appliesText(Json cat, List<Json> applies) {
    final by = <int, List<String>>{};
    for (final a in applies) {
      by.putIfAbsent(a.i('resource'), () => []).add(_actionName(cat, a.i('resource'), a.i('action')));
    }
    return by.entries.map((e) => '${_cap(_catRes(cat, e.key).str('name'))}: ${e.value.join(', ')}').join(' · ');
  }

  Future<void> _assign(Json r, Json cat) async {
    final how = await pickOne<String>(
      context,
      title: 'Assign ${r.str('name')}',
      options: const [
        ('person', 'To a person or department', 'A staff member, or everyone in a department, on a place you pick'),
        ('rule', 'By a rule', 'Anyone with a relationship to an item can act on that item, e.g. tickets assigned to them'),
      ],
    );
    if (how == null || !mounted) return;
    if (how == 'person') {
      final ok = await showGrant(context, roles: widget.roles(), role: r.str('id'));
      if (!ok || !mounted) return;
    } else {
      // Only relations that fit at least one of the role's actions make a useful rule.
      final fit = {
        for (final res in r.list('resources'))
          for (final a in res.list('actions')) ..._ids(a['guards']),
      };
      final options = [
        for (final g in cat.list('guards'))
          if (fit.contains(g.i('id'))) (g.i('id'), _who(g.str('name')), g.s('description')),
      ];
      if (options.isEmpty) {
        toast('None of this role\'s permissions can be limited by a relationship. Add one that can first.', bad: true);
        return;
      }
      final g = await pickOne<int>(context, title: 'Who gets ${r.str('name')}?', options: options);
      if (g == null || !mounted) return;
      try {
        await api.addRoleRule(r.str('id'), g);
        toast('Rule added');
      } catch (e) {
        toastError(e);
        return;
      }
    }
    _holders.load(quiet: true);
    session.refreshMe();
  }

  Future<void> _removeRule(Json r, Json rule) async {
    final ok = await confirmAction(
      context,
      title: 'Remove this rule?',
      body: 'Anyone who held ${r.str('name')} only through it loses it at once.',
      action: 'Remove rule',
      run: () => api.removeRoleRule(r.str('id'), rule.str('id')),
    );
    if (!ok) return;
    toast('Rule removed');
    _holders.load(quiet: true);
    session.refreshMe();
  }

  List<Widget> _permissions(Json r, Json cat, bool editable) {
    return [
      SectionTitle(
        'Resources  ${n(r.list('resources').length)}',
        trailing: editable ? Tip(icon: Icons.add, label: 'Add a resource', onPressed: _busy ? null : () => _addResource(r, cat)) : null,
      ),
      if (editable) const Hint('Tap a resource to see its actions. You can only give what you hold yourself.'),
      if (r.list('resources').isEmpty)
        EmptyState(icon: Icons.key_off_outlined, title: 'No permissions yet', body: editable ? 'Add a resource with the + button.' : null)
      else
        for (final res in r.list('resources')) _resource(r, res, cat, editable),
    ];
  }

  Json _catRes(Json cat, int id) => cat.list('resources').firstWhere((x) => x.i('id') == id, orElse: () => <String, dynamic>{});
  String _actionName(Json cat, int res, int action) => actionName(_catRes(cat, res).list('actions'), action);
  Json? _guard(Json cat, int? id) => id == null ? null : cat.list('guards').where((g) => g.i('id') == id).firstOrNull;
  String _guardText(Json cat, int? id) => _guard(cat, id) == null ? 'whole scope' : 'only if ${_guard(cat, id)!.str('name')}';

  /// Picks a resource the role does not have yet, then its actions.
  Future<void> _addResource(Json r, Json cat) async {
    final have = {for (final x in r.list('resources')) x.i('resource')};
    final left = cat.list('resources').where((x) => !have.contains(x.i('id'))).toList();
    if (left.isEmpty) return toast('This role already has every resource.');
    final picked = await pickOne<Json>(
      context,
      title: 'Add a resource',
      options: [for (final x in left) (x, _cap(x.str('name')), plural(x.list('actions').length, 'action'))],
    );
    if (picked == null || !mounted) return;
    final chosen = await _pickActions(_cap(picked.str('name')), picked.str('name'), [for (final a in picked.list('actions')) (a.i('id'), a.str('name'))]);
    if (chosen == null || chosen.isEmpty) return;
    await _change(
      () => api.setRoleResource(r.str('id'), picked.i('id'), [
        for (final a in chosen) {'action': a},
      ]),
      '${_cap(picked.str('name'))} added',
    );
  }

  /// A sheet with actions (icon + name) to tick; answers the ticked ids.
  Future<Set<int>?> _pickActions(String title, String resource, List<(int, String)> actions) {
    final chosen = <int>{};
    return showModalBottomSheet<Set<int>>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 12, 4),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: Ex.heading(size: 18))),
                  TextButton(
                    onPressed: () => set(() {
                      final all = chosen.length == actions.length;
                      chosen.clear();
                      if (!all) chosen.addAll(actions.map((a) => a.$1));
                    }),
                    child: Text(chosen.length == actions.length ? 'Clear all' : 'Select all'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final a in actions)
                    CheckboxListTile(
                      value: chosen.contains(a.$1),
                      onChanged: (on) => set(() => on == true ? chosen.add(a.$1) : chosen.remove(a.$1)),
                      secondary: ActionBadge(action: a.$2, resource: resource, on: chosen.contains(a.$1), size: 34),
                      title: Text(_cap(a.$2)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: FilledButton(onPressed: () => Navigator.of(c).pop(chosen), child: const Text('Add')),
            ),
          ],
        ),
      ),
    );
  }

  /// + on a resource: add actions it lacks, or put a guard on some of its actions.
  Future<void> _plus(Json r, Json res, Json cat) async {
    final guards = {for (final a in res.list('actions')) ..._ids(a['guards'])};
    final missing = [for (final id in _ids(res['missing'])) (id, _actionName(cat, res.i('resource'), id))];
    final what = await pickOne<String>(
      context,
      title: _cap(res.str('name')),
      options: [
        if (missing.isNotEmpty) ('actions', 'Add actions', '${missing.length} more available'),
        if (guards.isNotEmpty) ('guard', 'Add a relation guard', 'Limit actions to records related to the holder'),
      ],
    );
    if (what == null || !mounted) return;
    if (what == 'actions') {
      final chosen = await _pickActions(_cap(res.str('name')), res.str('name'), missing);
      if (chosen == null || chosen.isEmpty) return;
      final keep = [
        for (final a in res.list('actions')) {'action': a.i('action'), 'guard': a.n('guard')},
      ];
      await _change(
        () => api.setRoleResource(r.str('id'), res.i('resource'), [
          ...keep,
          for (final a in chosen) {'action': a},
        ]),
        'Actions added',
      );
      return;
    }
    final g = await pickOne<int>(
      context,
      title: 'Which relation?',
      options: [
        for (final id in guards)
          if (_guard(cat, id) != null) (id, _cap(_guard(cat, id)!.str('name')), _guard(cat, id)!.s('description')),
      ],
    );
    if (g == null || !mounted) return;
    final fits = res.list('actions').where((a) => _ids(a['guards']).contains(g)).toList();
    final chosen = await _pickActions('Only if ${_guard(cat, g)!.str('name')}', res.str('name'), [for (final a in fits) (a.i('action'), a.str('name'))]);
    if (chosen == null || chosen.isEmpty) return;
    await _change(() async {
      Json out = {};
      for (final a in chosen) {
        out = await api.setRoleAction(r.str('id'), res.i('resource'), a, g);
      }
      return out;
    }, 'Guard added');
  }

  /// Tapping an action: change its guard or remove it.
  Future<void> _action(Json r, Json res, Json a, Json cat) async {
    final allowed = _ids(a['guards']);
    final pick = await pickOne<int>(
      context,
      title: '${_cap(a.str('name'))} · ${_guardText(cat, a.n('guard'))}',
      options: [
        if (a.n('guard') != null) (-1, 'Whole scope', 'Remove the guard'),
        for (final id in allowed)
          if (id != a.n('guard') && _guard(cat, id) != null) (id, 'Only if ${_guard(cat, id)!.str('name')}', _guard(cat, id)!.s('description')),
        (-2, 'Remove this action', null),
      ],
    );
    if (pick == null || !mounted) return;
    if (pick == -2) {
      await _change(() => api.removeRoleAction(r.str('id'), res.i('resource'), a.i('action')), '${_cap(a.str('name'))} removed');
    } else {
      await _change(() => api.setRoleAction(r.str('id'), res.i('resource'), a.i('action'), pick == -1 ? null : pick), 'Guard changed');
    }
  }

  /// One resource: its granted actions as icons (guarded ones marked); + and remove on the right.
  Widget _resource(Json r, Json res, Json cat, bool editable) {
    final id = res.i('resource');
    final held = {for (final a in res.list('actions')) a.i('action'): a};
    final all = _catRes(cat, id).list('actions');
    final open = _open.contains(id);
    final buttons = [
      if (editable) ...[
        Tip(icon: Icons.add, label: 'Add actions or a guard', size: 18, onPressed: _busy ? null : () => _plus(r, res, cat)),
        const SizedBox(width: 6),
        Tip(
          icon: Icons.delete_outline,
          label: 'Remove ${res.str('name')}',
          size: 18,
          danger: true,
          onPressed: _busy
              ? null
              : () => confirmAction(
                  context,
                  title: 'Remove ${res.str('name')} from ${r.str('name')}?',
                  body: 'Everyone holding the role loses these ${plural(held.length, 'action')}.',
                  action: 'Remove',
                  run: () async => _change(() => api.removeRoleResource(r.str('id'), id), '${_cap(res.str('name'))} removed'),
                ),
        ),
        const SizedBox(width: 4),
      ],
      AnimatedRotation(
        turns: open ? 0.5 : 0,
        duration: const Duration(milliseconds: 180),
        child: const Icon(Icons.expand_more, color: Ex.muted),
      ),
    ];
    // The whole row toggles; actions show only when it is open.
    final head = InkWell(
      onTap: () => setState(() => open ? _open.remove(id) : _open.add(id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(resourceIcon(res.str('name')), size: 20, color: Ex.tealInk),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _cap(res.str('name')),
                      style: Ex.text(size: 15, weight: FontWeight.w700),
                    ),
                    TextSpan(
                      text: '\n${held.length} of ${all.length}${held.values.any((a) => a.n('guard') != null) ? ' · guarded' : ''}',
                      style: Ex.mutedSmall,
                    ),
                  ],
                ),
              ),
            ),
            ...buttons,
          ],
        ),
      ),
    );
    final rows = [
      for (final c in all)
        () {
          final aid = c.i('id');
          final a = held[aid];
          final on = a != null;
          return InkWell(
            onTap: !editable || _busy
                ? null
                : on
                ? () => _action(r, res, a, cat)
                : () => _change(() => api.setRoleAction(r.str('id'), id, aid, null), '${_cap(c.str('name'))} added'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  ActionBadge(action: c.str('name'), resource: res.str('name'), on: on, guarded: on && a.n('guard') != null, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: _cap(c.str('name')),
                            style: Ex.text(size: 14, weight: FontWeight.w600, color: on ? Ex.ink : Ex.faint),
                          ),
                          TextSpan(text: '\n${on ? _guardText(cat, a.n('guard')) : 'not granted'}', style: Ex.mutedSmall),
                        ],
                      ),
                    ),
                  ),
                  if (editable) Icon(on ? Icons.tune : Icons.add, size: 18, color: Ex.muted),
                ],
              ),
            ),
          );
        }(),
    ];
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          if (open)
            Padding(
              padding: const EdgeInsets.only(left: 30, bottom: 10),
              child: Column(children: rows),
            ),
        ],
      ),
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

List<int> _ids(Object? v) => v is List
    ? [
        for (final x in v)
          if (x is num) x.toInt() else if (x is Map && x['id'] is num) (x['id'] as num).toInt(),
      ]
    : <int>[];

String actionName(List<Json> actions, int id) =>
    actions.where((a) => a.i('id') == id).map((a) => a.str('name')).firstOrNull ?? (id >= 0 && id < actions.length ? actions[id].str('name') : '$id');

/// A rule's relation in plain words: who gets the role, on which items.
String _who(String relation) => switch (relation) {
  'assigned' => 'Anyone assigned to the item',
  'author' => 'The author of the item',
  'owner' => 'The owner of the item',
  'panel' => 'Anyone on the item\'s panel',
  'starter' => 'Whoever started the item',
  _ => 'Anyone who is the $relation of the item',
};

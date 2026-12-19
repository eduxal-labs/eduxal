// Roles: a plain list of roles. Opening one shows a drawer with two tabs: Permissions (the resources the role
// has actions on, each action a chip with its relation guard) and Assignments (who holds it where, and rules).

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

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
      final place = args.q('place');
      final preset = (holder: args.q('holder'), department: args.q('department'), place: place?.split(',').take(4).toList(), role: args.q('role'));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(withQuery(_path, {...args.query, 'grant': null, 'holder': null, 'department': null, 'place': null, 'role': null}));
        _grant(holder: preset.holder, department: preset.department, place: preset.place, roleName: preset.role);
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
      intro: 'Starts with no permissions. To start from another role, clone it instead.',
      submit: 'Create role',
      fields: const [
        FieldSpec('name', 'Name', required: true, max: 80),
        FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500),
      ],
      onSubmit: (v) async {
        final r = await api.createRole(v.text('name')!, description: v.text('description'));
        id = r.s('id');
        toast('${r.s('name') ?? v.text('name')} created');
      },
    );
    if (!ok || !mounted) return;
    _roles.load(quiet: true);
    if (id != null) _openRole(id!);
  }

  Future<void> _grant({String? holder, String? department, List<String>? place, String? roleName}) async {
    var roles = _roles.data;
    if (roles == null && roleName != null) {
      // Opened from a link before the list loaded: the preset role needs the names.
      try {
        roles = await api.roles();
      } catch (_) {}
      if (!mounted) return;
    }
    final ok = await showGrant(context, roles: roles ?? const [], holder: holder, department: department, place: place, roleName: roleName);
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
              sub: 'A role is a set of permissions. Holding it on a place (the platform, a curriculum node or a department) covers everything under it.',
              actions: [if (session.canAny('roles', 'create')) Tip(icon: LucideIcons.plus, label: 'New role', primary: true, onPressed: _create)],
            ),
            if (!_canRoles)
              const EmptyState(icon: LucideIcons.key, title: 'You cannot list roles')
            else
              FetchedView<List<Json>>(
                fetched: _roles,
                rows: 6,
                builder: (c, roles) => _RoleList(roles: roles, selected: args.p('id'), onOpen: _openRole),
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
    onSubmit: (v) async {
      final c = await api.cloneRole(r.str('id'), v.text('name')!);
      id = c.s('id');
      toast('${c.s('name') ?? v.text('name')} created');
    },
  );
  return ok ? id : null;
}

/// Enables or disables a role after asking; resolves true when it changed.
Future<bool> toggleRole(BuildContext context, Json r) async {
  final on = r.b('enabled');
  final ok = await confirmAction(
    context,
    title: on ? 'Disable ${r.str('name')}?' : 'Enable ${r.str('name')}?',
    body: on
        ? 'Everyone holding it loses what it allows at once. Their assignments stay, so enabling it again restores them.'
        : 'Everyone holding it gets what it allows at once.',
    action: on ? 'Disable role' : 'Enable role',
    danger: on,
    run: () => api.updateRole(r.str('id'), enabled: !on),
  );
  if (!ok) return false;
  toast(on ? '${r.str('name')} disabled' : '${r.str('name')} enabled');
  session.refreshMe();
  return true;
}

/// Every role; the whole row opens it.
class _RoleList extends StatelessWidget {
  const _RoleList({required this.roles, required this.selected, required this.onOpen});
  final List<Json> roles;
  final String? selected;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    if (roles.isEmpty) return const EmptyState(icon: LucideIcons.key, title: 'No roles yet');
    String? nameOf(String? id) => roles.where((r) => r.str('id') == id).map((r) => r.str('name')).firstOrNull;
    final canOpen = session.canAny('roles', 'view');
    return Column(
      children: [
        for (final r in roles)
          LineTile(
            selected: selected == r.str('id'),
            onTap: canOpen ? () => onOpen(r.str('id')) : null,
            leading: RowIcon(LucideIcons.key, tone: r.b('enabled') ? Tone.info : Tone.off),
            title: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [Text(r.str('name')), if (_hasChips(r)) _RoleChips(r)],
            ),
            subtitle: Text('${r.s('description') ?? 'No description'}${nameOf(r.s('parent')) != null ? ' · cloned from ${nameOf(r.s('parent'))}' : ''}'),
            trailing: const Icon(Icons.chevron_right, size: 18, color: Ex.faint),
          ),
      ],
    );
  }
}

/// Held on the platform with this guard (or with none): only then can it be granted or taken back.
bool _mine(String resource, String action, [int? guard]) =>
    listOf(session.me?.obj('can')?.obj(resource)?[action]).any((p) => p.i('scope') == 5 && (p.n('guard') == null || p.n('guard') == guard));

Json? _guardOf(Json cat, int? id) => id == null ? null : cat.list('guards').where((g) => g.i('id') == id).firstOrNull;

/// "only if author".
String _guardPhrase(Json cat, int? id) => 'only if ${_guardOf(cat, id)?.s('name') ?? 'guard ${id ?? '?'}'}';

/// The guards that can go on one action of a resource.
List<Json> _guardsFor(Json cat, Json res, int action) {
  final ids = idsOf(res.list('actions').where((a) => a.i('id') == action).firstOrNull?['guards']);
  return cat.list('guards').where((g) => ids.contains(g.i('id'))).toList();
}

/// Every guard that can go on at least one of the resource's actions.
List<Json> _resourceGuards(Json cat, Json res) {
  final ids = {...idsOf(res['guards']), for (final a in res.list('actions')) ...idsOf(a['guards'])};
  return cat.list('guards').where((g) => ids.contains(g.i('id'))).toList();
}

String _actName(Json res, int action) => res.list('actions').where((a) => a.i('id') == action).map((a) => a.str('name')).firstOrNull ?? 'action';

/// The paler teal tile a resource's icon sits in.
class _ResIcon extends StatelessWidget {
  const _ResIcon(this.name);
  final String name;
  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(color: Ex.tealSoft, borderRadius: BorderRadius.circular(10)),
    child: Icon(resourceIcon(name), size: 18, color: Ex.tealInk),
  );
}

/// Small uppercase heading between groups ("RULES").
class _SubHead extends StatelessWidget {
  const _SubHead(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 2),
    child: Text(
      text.toUpperCase(),
      style: Ex.text(size: 12, weight: FontWeight.w700, color: Ex.faint).copyWith(letterSpacing: 0.48),
    ),
  );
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
  final _addMenu = MenuController();
  bool _busy = false;

  @override
  void dispose() {
    _role.dispose();
    _holders.dispose();
    super.dispose();
  }

  bool get _canAdd => session.can('permissions', 'add to role');
  bool get _canRemove => session.can('permissions', 'remove from role');
  bool get _editable => _canAdd || _canRemove;

  void _saved(Json out) {
    final d = _role.data!;
    _role.set((role: {...d.role, 'permissions': out['permissions'], 'resources': out['resources']}, catalogue: d.catalogue));
    session.refreshMe();
    widget.onChanged();
  }

  /// Runs a permission change; the answer carries the role's new permissions and resources.
  Future<void> _change(Future<Json> Function() f, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      _saved(await f());
      toast(done);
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
      submit: 'Update',
      fields: [
        FieldSpec('name', 'Name', required: true, max: 80, value: r.str('name')),
        FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500, value: r.s('description') ?? ''),
      ],
      onSubmit: (v) => api.updateRole(r.str('id'), name: v.text('name'), description: v.text('description')),
    );
    if (!ok) return;
    toast('Role updated');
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
    toast('${r.str('name')} deleted');
    widget.onChanged();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) => FetchedView<({Json role, Json catalogue})>(
    fetched: _role,
    rows: 8,
    height: 40,
    builder: (context, d) => ListenableBuilder(listenable: Listenable.merge([session, _holders]), builder: (context, _) => _body(d.role, d.catalogue)),
  );

  Widget _body(Json r, Json cat) => PanelBody(
    children: [
      PanelHead(
        leading: const RowIcon(LucideIcons.key, size: 56),
        title: r.str('name'),
        lines: [Text(r.s('description') ?? 'No description')],
        chips: [if (_hasChips(r)) _RoleChips(r)],
      ),
      Toolbar(
        children: [
          if (session.can('roles', 'edit')) Tip(icon: LucideIcons.pencil, label: 'Edit name and description', onPressed: () => _edit(r)),
          if (session.can('roles', 'clone'))
            Tip(
              icon: LucideIcons.copy,
              label: 'Clone',
              onPressed: () async {
                final id = await cloneRole(context, r);
                if (id == null) return;
                widget.onChanged();
                widget.onOpen(id);
              },
            ),
          if (session.can('roles', 'enable or disable'))
            Tip(
              icon: r.b('enabled') ? LucideIcons.pause : LucideIcons.play,
              label: r.b('enabled') ? 'Disable' : 'Enable',
              onPressed: () async {
                if (await toggleRole(context, r)) await _reload();
              },
            ),
          if (session.can('roles', 'delete')) Tip(icon: LucideIcons.trash2, label: 'Delete role', danger: true, onPressed: () => _remove(r)),
        ],
      ),
      const SizedBox(height: 10),
      FilterTabs<String>(
        value: _tab,
        options: [('permissions', 'Permissions', r.list('permissions').length), ('assignments', 'Assignments', null)],
        onChanged: (v) => setState(() => _tab = v),
      ),
      const SizedBox(height: 18),
      if (_tab == 'assignments') ..._assignments(r, cat) else ..._permissions(r, cat),
    ],
  );

  // ---------- permissions ----------

  List<Widget> _permissions(Json r, Json cat) {
    final perms = <String, int?>{for (final p in r.list('permissions')) '${p.i('resource')}:${p.i('action')}': p.n('guard')};
    bool has(int res, int a) => perms.containsKey('$res:$a');
    final rows = cat.list('resources').where((x) => x.list('actions').any((a) => has(x.i('id'), a.i('id')))).toList();
    final free = cat.list('resources').where((x) => !rows.contains(x)).toList();
    final total = r.list('permissions').length;
    return [
      Row(
        children: [
          Expanded(child: Text('${n(total)} action${total == 1 ? '' : 's'} on ${n(rows.length)} resource${rows.length == 1 ? '' : 's'}', style: Ex.mutedSmall)),
          if (_editable && _canAdd && free.isNotEmpty)
            Tip(icon: LucideIcons.plus, label: 'Add resource', size: 16, primary: true, onPressed: _busy ? null : () => _add(r, cat, free, perms, null)),
        ],
      ),
      if (_editable)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Click a resource to see its actions. Click an action to change its relation guard or remove it. You can only grant what you hold on the platform yourself.',
            style: Ex.mutedSmall,
          ),
        ),
      const SizedBox(height: 4),
      if (rows.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(_editable && _canAdd ? 'No permissions yet. Add a resource with + to start.' : 'This role allows nothing yet.', style: Ex.mutedSmall),
        )
      else
        for (final (i, res) in rows.indexed) _resource(r, res, cat, perms, free, last: i == rows.length - 1),
    ];
  }

  Future<void> _add(Json r, Json cat, List<Json> free, Map<String, int?> perms, Json? start) async {
    final out = await showSheet<Json>(context, (c) => _AddDialog(role: r, catalogue: cat, free: free, start: start, perms: perms), maxWidth: 600);
    if (out != null && mounted) _saved(out);
  }

  Widget _resource(Json r, Json res, Json cat, Map<String, int?> perms, List<Json> free, {required bool last}) {
    final id = res.i('id');
    final acts = res.list('actions').where((a) => perms.containsKey('$id:${a.i('id')}')).toList();
    final guarded = acts.where((a) => perms['$id:${a.i('id')}'] != null).length;
    final hasGuards = _resourceGuards(cat, res).isNotEmpty;
    final more = res.list('actions').length > acts.length || hasGuards;
    final open = _open.contains(id);
    final name = readable(res.str('name'));
    return Container(
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: Ex.line2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => open ? _open.remove(id) : _open.add(id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                    child: Row(
                      children: [
                        _ResIcon(res.str('name')),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: Ex.text(size: 15, weight: FontWeight.w600)),
                              const SizedBox(height: 1),
                              Text('${acts.length} of ${res.list('actions').length}${guarded > 0 ? ' · $guarded guarded' : ''}', style: Ex.mutedSmall),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(LucideIcons.chevronDown, size: 18, color: Color(0xFF4B5173)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_editable)
                Padding(
                  padding: const EdgeInsets.only(left: 8, right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_canAdd && more)
                        Tip(
                          icon: LucideIcons.plus,
                          label: hasGuards ? 'Add actions or a relation guard' : 'Add actions',
                          size: 16,
                          onPressed: _busy ? null : () => _add(r, cat, free, perms, res),
                        ),
                      if (_canRemove && acts.every((a) => _mine(res.str('name'), a.str('name')))) ...[
                        const SizedBox(width: 6),
                        Tip(
                          icon: LucideIcons.trash2,
                          label: 'Remove resource',
                          size: 16,
                          danger: true,
                          onPressed: _busy
                              ? null
                              : () => confirmAction(
                                  context,
                                  title: 'Remove $name from ${r.str('name')}?',
                                  body: 'Everyone holding the role loses every action on it at once.',
                                  action: 'Remove resource',
                                  danger: true,
                                  run: () async => _change(() => api.removeRoleResource(r.str('id'), id), '$name removed'),
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(46, 2, 4, 14),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in acts)
                    _ActChip(
                      catalogue: cat,
                      res: res,
                      action: a,
                      guard: perms['$id:${a.i('id')}'],
                      editable: _editable,
                      busy: _busy,
                      canAdd: _canAdd,
                      canRemove: _canRemove,
                      onGuard: (g) => _change(
                        () => api.setRoleAction(r.str('id'), id, a.i('id'), g),
                        g == null ? '${readable(a.str('name'))}: no guard' : '${readable(a.str('name'))}: ${_guardPhrase(cat, g)}',
                      ),
                      onRemove: () => _change(() => api.removeRoleAction(r.str('id'), id, a.i('id')), '${readable(a.str('name'))} removed'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------- assignments ----------

  List<Widget> _assignments(Json r, Json cat) {
    final canList = session.canAny('relations', 'list holders');
    final d = _holders.data;
    final grantable = session.canAny('relations', 'assign role') && r.i('source') == 0 && r.b('enabled');
    final canRevoke = session.canAny('relations', 'revoke role');
    final holders = d?.list('holders') ?? const <Json>[];
    final rules = d?.list('rules') ?? const <Json>[];
    final count = holders.length + rules.length;
    return [
      Row(
        children: [
          Expanded(child: Text(d == null ? '' : '${n(count)} assignment${count == 1 ? '' : 's'}', style: Ex.mutedSmall)),
          if (grantable)
            MenuAnchor(
              controller: _addMenu,
              alignmentOffset: const Offset(-258, 6),
              style: _menuStyle,
              menuChildren: [
                SizedBox(
                  width: 278,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MenuItem(
                        icon: LucideIcons.user,
                        label: 'A person',
                        hint: 'A staff member or a department, on a place',
                        strong: true,
                        onTap: () async {
                          _addMenu.close();
                          if (await showGrant(context, roles: widget.roles(), role: r.str('id')) && mounted) {
                            _holders.load(quiet: true);
                            session.refreshMe();
                          }
                        },
                      ),
                      _MenuItem(
                        icon: LucideIcons.link,
                        label: 'A rule',
                        hint: 'Anyone related to an item gets the role\'s permissions on that item',
                        strong: true,
                        onTap: () async {
                          _addMenu.close();
                          if (await showRule(context, role: r, catalogue: cat) && mounted) {
                            _holders.load(quiet: true);
                            session.refreshMe();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
              builder: (c, ctl, _) =>
                  Tip(icon: LucideIcons.plus, label: 'Add an assignment', size: 16, primary: true, onPressed: () => ctl.isOpen ? ctl.close() : ctl.open()),
            ),
        ],
      ),
      if (!canList)
        Text('You cannot see who holds roles.', style: Ex.mutedSmall)
      else if (d == null)
        const Skeleton(rows: 3)
      else ...[
        if (rules.isNotEmpty) ...[
          const _SubHead('Rules'),
          for (final rule in rules)
            _line(
              top: true,
              leading: Padding(padding: const EdgeInsets.only(top: 2), child: RowIcon(guardIcon, size: 36)),
              children: [
                Text(ruleWho(rule.obj('relation')), style: Ex.text(size: 15, weight: FontWeight.w600)),
                Text(
                  '${rule.obj('relation')?.s('description') ?? 'Only items they are related to'} · ${relationPlace(rule)}${rule.i('expires') > 0 ? ' · until ${date(rule.n('expires'))}' : ''}',
                  style: Ex.mutedSmall,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: AppliesList(catalogue: cat, applies: rule.list('applies')),
                ),
              ],
              trailing: canRevoke ? Tip(icon: LucideIcons.trash2, label: 'Remove rule', size: 16, onPressed: () => _removeRule(r, rule)) : null,
            ),
          const _SubHead('People and departments'),
        ],
        if (holders.isEmpty)
          EmptyState(
            icon: LucideIcons.users,
            title: r.i('source') == 3
                ? 'Held automatically'
                : rules.isNotEmpty
                ? 'No people or departments'
                : 'Nobody holds this role',
            body: r.i('source') == 3
                ? 'Every department head holds it on their department.'
                : (grantable ? 'Add a staff member, a department or a rule with +.' : null),
          )
        else
          for (final (i, h) in holders.indexed)
            _line(
              last: i == holders.length - 1,
              leading: h.i('kind') == 1
                  ? const RowIcon(LucideIcons.building, tone: Tone.off, size: 32)
                  : PersonAvatar(name: h.s('holder_name') ?? '?', id: h.s('holder'), photo: h.n('holder_photo'), size: 32),
              children: [
                Text.rich(
                  TextSpan(
                    style: Ex.text(size: 15),
                    children: [
                      TextSpan(text: h.s('holder_name') ?? h.str('holder')),
                      if (h.i('kind') == 1) TextSpan(text: ' (everyone in it)', style: Ex.mutedSmall),
                    ],
                  ),
                ),
                Text('${relationPlace(h)}${h.i('expires') > 0 ? ' · until ${date(h.n('expires'))}' : ''}', style: Ex.mutedSmall),
              ],
              trailing: canRevoke && r.i('source') == 0 ? Tip(icon: LucideIcons.x, label: 'Revoke', size: 16, onPressed: () => _revoke(r, h)) : null,
            ),
      ],
    ];
  }

  /// The web's .line-item: a row with a hairline under it (none under the last).
  Widget _line({required Widget leading, required List<Widget> children, Widget? trailing, bool last = false, bool top = false}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: Ex.line2)),
    ),
    child: Row(
      crossAxisAlignment: top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        leading,
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing],
      ],
    ),
  );

  Future<void> _revoke(Json r, Json h) async {
    final ok = await confirmAction(
      context,
      title: 'Take ${r.str('name')} from ${h.s('holder_name') ?? 'this holder'}?',
      body: 'They lose what this role allows there at once.',
      action: 'Revoke role',
      run: () => api.revoke(role: r.str('id'), scope: h.i('scope'), object: h.str('object'), kind: h.i('kind'), holder: h.str('holder')),
    );
    if (!ok) return;
    toast('${r.str('name')} taken from ${h.s('holder_name') ?? 'the holder'}');
    _holders.load(quiet: true);
    session.refreshMe();
  }

  Future<void> _removeRule(Json r, Json rule) async {
    final ok = await confirmAction(
      context,
      title: 'Remove this rule?',
      body:
          '${ruleWho(rule.obj('relation'))} no longer gets ${r.str('name')}\'s permissions on those items${rule.i('scope') == 5 ? '' : ' in ${rule.s('object_name') ?? 'that place'}'}.',
      action: 'Remove rule',
      run: () => api.removeRoleRule(r.str('id'), rule.str('id')),
    );
    if (!ok) return;
    toast('Rule removed');
    _holders.load(quiet: true);
    session.refreshMe();
  }
}

final _menuStyle = MenuStyle(
  backgroundColor: const WidgetStatePropertyAll(Ex.white),
  surfaceTintColor: const WidgetStatePropertyAll(Ex.white),
  padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
  elevation: const WidgetStatePropertyAll(10),
  shadowColor: const WidgetStatePropertyAll(Color(0x40141A4A)),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: Ex.line),
    ),
  ),
);

/// One row of a small menu: icon, label and an optional muted hint; checked rows are teal.
class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.icon, required this.label, this.hint, this.onTap, this.checked = false, this.danger = false, this.strong = false});
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback? onTap;
  final bool checked;
  final bool danger;
  final bool strong;
  @override
  Widget build(BuildContext context) {
    final off = onTap == null && !checked;
    final fg = off ? Ex.faint : (danger ? Ex.redInk : Ex.ink);
    return Material(
      color: checked ? Ex.tealSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        hoverColor: Ex.paper2,
        onTap: checked ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon, size: 16, color: off ? Ex.faint : (danger ? Ex.redInk : (checked ? Ex.tealInk : Ex.muted))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Ex.text(size: 13.5, color: fg, weight: strong ? FontWeight.w600 : FontWeight.w400, height: 1.3),
                    ),
                    if (hint != null) Text(hint!, style: Ex.text(size: 12, color: off ? Ex.faint : Ex.muted, height: 1.3)),
                  ],
                ),
              ),
              if (checked) const Icon(LucideIcons.check, size: 14, color: Ex.tealInk),
            ],
          ),
        ),
      ),
    );
  }
}

/// One action the role has: its icon and name in a chip, a guard badge when guarded. Clicking opens its menu:
/// the relation guards that apply (or none) and Remove.
class _ActChip extends StatefulWidget {
  const _ActChip({
    required this.catalogue,
    required this.res,
    required this.action,
    required this.guard,
    required this.editable,
    required this.busy,
    required this.canAdd,
    required this.canRemove,
    required this.onGuard,
    required this.onRemove,
  });
  final Json catalogue;
  final Json res;
  final Json action;
  final int? guard;
  final bool editable;
  final bool busy;
  final bool canAdd;
  final bool canRemove;
  final ValueChanged<int?> onGuard;
  final VoidCallback onRemove;
  @override
  State<_ActChip> createState() => _ActChipState();
}

class _ActChipState extends State<_ActChip> {
  final _menu = MenuController();
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final cat = widget.catalogue;
    final res = widget.res;
    final a = widget.action;
    final name = readable(a.str('name'));
    final label = widget.guard == null ? name : '$name · ${_guardPhrase(cat, widget.guard)}';
    final face = Container(
      height: 32,
      constraints: const BoxConstraints(minWidth: 32),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Ex.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _isOpen ? Ex.teal : Ex.line),
        boxShadow: _isOpen ? const [BoxShadow(color: Ex.tealSoft, spreadRadius: 3)] : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(actionIcon(a.str('name'), resource: res.str('name')), size: 16, color: Ex.ink),
          const SizedBox(width: 6),
          Text(name, style: Ex.text(size: 12.5, weight: FontWeight.w600)),
        ],
      ),
    );
    final chip = Stack(
      clipBehavior: Clip.none,
      children: [
        face,
        if (widget.guard != null)
          Positioned(
            top: -6,
            right: -6,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Ex.ink,
                shape: BoxShape.circle,
                border: Border.all(color: Ex.white, width: 2),
              ),
              child: Icon(guardIcon, size: 10, color: Colors.white),
            ),
          ),
      ],
    );
    if (!widget.editable) return Tooltip(message: label, child: chip);
    final options = _guardsFor(cat, res, a.i('id'));
    bool ok(int? g) => widget.canAdd && _mine(res.str('name'), a.str('name'), g);
    Widget option(int? id, String text, String? hint, IconData icon) => _MenuItem(
      icon: icon,
      label: text,
      hint: hint,
      checked: widget.guard == id,
      onTap: ok(id)
          ? () {
              _menu.close();
              widget.onGuard(id);
            }
          : null,
    );
    return MenuAnchor(
      controller: _menu,
      style: _menuStyle,
      alignmentOffset: const Offset(0, 6),
      onOpen: () => setState(() => _isOpen = true),
      onClose: () => setState(() => _isOpen = false),
      menuChildren: [
        SizedBox(
          width: 248,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Ex.line2)),
                ),
                child: Row(
                  children: [
                    Icon(actionIcon(a.str('name'), resource: res.str('name')), size: 16, color: Ex.ink),
                    const SizedBox(width: 8),
                    Text(name, style: Ex.text(size: 14, weight: FontWeight.w600)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
                      child: Text(
                        'RELATION GUARD',
                        style: Ex.text(size: 11.5, weight: FontWeight.w700, color: Ex.faint).copyWith(letterSpacing: 0.46),
                      ),
                    ),
                    if (options.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                        child: Text('$name takes no guard: it covers the whole place the role is held on.', style: Ex.mutedSmall.copyWith(height: 1.4)),
                      )
                    else ...[
                      option(null, 'No guard', 'The whole place the role is held on', LucideIcons.circleDot),
                      for (final g in options) option(g.i('id'), readable('only if ${g.str('name')}'), g.s('description'), guardIcon),
                    ],
                  ],
                ),
              ),
              if (widget.canRemove)
                Container(
                  padding: const EdgeInsets.only(top: 4),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Ex.line2)),
                  ),
                  child: _MenuItem(
                    icon: LucideIcons.trash2,
                    label: 'Remove from role',
                    danger: true,
                    onTap: _mine(res.str('name'), a.str('name'))
                        ? () {
                            _menu.close();
                            widget.onRemove();
                          }
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ],
      builder: (c, ctl, _) => Tooltip(
        message: _isOpen ? '' : label,
        child: InkWell(borderRadius: BorderRadius.circular(10), onTap: widget.busy ? null : () => ctl.isOpen ? ctl.close() : ctl.open(), child: chip),
      ),
    );
  }
}

/// Pick a resource (from the top +), then its actions and a guard for them; a resource's + starts on the
/// resource, where "Relation guard" puts a guard (or none) on actions the role already has. Pops the saved
/// { permissions, resources }.
class _AddDialog extends StatefulWidget {
  const _AddDialog({required this.role, required this.catalogue, required this.free, required this.start, required this.perms});
  final Json role;
  final Json catalogue;
  final List<Json> free;
  final Json? start;
  final Map<String, int?> perms;
  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  late Json? _res = widget.start;
  String _q = '';
  String _mode = 'actions';
  Set<int> _acts = {};
  int? _guard;
  String? _error;
  bool _busy = false;

  Json get _cat => widget.catalogue;
  bool _has(int a) => widget.perms.containsKey('${_res!.i('id')}:$a');
  int? _current(int a) => widget.perms['${_res!.i('id')}:$a'];
  bool get _existing => _res != null && _res!.list('actions').any((a) => _has(a.i('id')));
  List<Json> get _guards => _res == null ? const [] : _resourceGuards(_cat, _res!);
  bool _takes(int a, int? g) => g == null || idsOf(_res?.list('actions').where((x) => x.i('id') == a).firstOrNull?['guards']).contains(g);
  int? _effective(int a) => _takes(a, _guard) ? _guard : null;
  List<Json> get _tiles => _res == null
      ? const []
      : _mode == 'actions'
      ? _res!.list('actions').where((a) => !_has(a.i('id'))).toList()
      : _res!.list('actions').where((a) => _has(a.i('id'))).toList();
  bool _usable(int a) {
    final name = _actName(_res!, a);
    return _mode == 'actions'
        ? _mine(_res!.str('name'), name, _effective(a))
        : _takes(a, _guard) && _mine(_res!.str('name'), name, _guard) && _current(a) != _guard;
  }

  List<Json> get _pickable => _tiles.where((a) => _usable(a.i('id'))).toList();
  List<int> get _chosen => _acts.where((a) => _tiles.any((t) => t.i('id') == a) && _usable(a)).toList();
  bool get _allOn => _pickable.isNotEmpty && _pickable.every((a) => _acts.contains(a.i('id')));

  void _reset() {
    _acts = {};
    _error = null;
  }

  void _pickGuard(int? g) => setState(() {
    _guard = g;
    if (_mode == 'guard') _acts = {for (final a in _pickable) a.i('id')};
  });

  void _switchMode(String m) {
    setState(() {
      _mode = m;
      _reset();
      if (m != 'guard') _guard = null;
    });
    if (m == 'guard') _pickGuard(_guards.firstOrNull?.i('id'));
  }

  Future<void> _save() async {
    final r = _res;
    final list = _chosen;
    if (r == null || list.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final rows = [for (final a in list) (action: a, guard: _mode == 'guard' ? _guard : _effective(a))];
      final id = widget.role.str('id');
      final out = !_existing
          ? await api.setRoleResource(id, r.i('id'), [
              for (final x in rows) {'action': x.action, 'guard': x.guard},
            ])
          : rows.length == 1
          ? await api.setRoleAction(id, r.i('id'), rows.first.action, rows.first.guard)
          : await api.rolePermissions(
              id,
              add: [
                for (final x in rows) {'resource': r.i('id'), 'action': x.action, 'guard': x.guard},
              ],
            );
      final n = list.length;
      final s = n == 1 ? '' : 's';
      toast(
        _mode == 'guard'
            ? (_guard == null ? 'Guard taken off $n action$s' : '${readable(_guardOf(_cat, _guard)?.s('name') ?? 'Guard')} guard on $n action$s')
            : n == 1
            ? 'Permission added'
            : '$n permissions added',
      );
      if (mounted) Navigator.of(context).pop(out);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = errorText(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = _res;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (res != null && widget.start == null) ...[
                IconButton(
                  tooltip: 'Back to resources',
                  icon: const Icon(LucideIcons.chevronLeft, size: 18),
                  onPressed: () => setState(() {
                    _res = null;
                    _mode = 'actions';
                    _guard = null;
                    _reset();
                  }),
                ),
                const SizedBox(width: 4),
              ],
              if (res != null) ...[_ResIcon(res.str('name')), const SizedBox(width: 10)],
              Expanded(child: Text(res == null ? 'Add a resource' : readable(res.str('name')), style: Ex.heading(size: 19))),
              IconButton(tooltip: 'Close', icon: const Icon(LucideIcons.x, size: 18), onPressed: () => Navigator.of(context).pop()),
            ],
          ),
          const SizedBox(height: 14),
          if (res == null) ..._picker() else ..._editor(res),
        ],
      ),
    );
  }

  List<Widget> _picker() {
    final t = _q.trim().toLowerCase();
    final list = widget.free
        .where((r) => t.isEmpty || readable(r.str('name')).toLowerCase().contains(t) || r.list('actions').any((a) => a.str('name').toLowerCase().contains(t)))
        .toList();
    return [
      TextField(autofocus: true, decoration: searchDecoration('Find a resource or action'), onChanged: (v) => setState(() => _q = v)),
      const SizedBox(height: 10),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text('Nothing matches that.', style: Ex.mutedSmall),
        )
      else
        for (final r in list)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _res = r),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  _ResIcon(r.str('name')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(readable(r.str('name')), style: Ex.text(size: 15, weight: FontWeight.w600)),
                  ),
                  if (isWide(context)) ...[
                    for (final a in r.list('actions').take(6)) ...[
                      Icon(actionIcon(a.str('name'), resource: r.str('name')), size: 14, color: Ex.muted),
                      const SizedBox(width: 5),
                    ],
                    if (r.list('actions').length > 6) Text('+${r.list('actions').length - 6}', style: Ex.text(size: 13, color: Ex.muted)),
                    const SizedBox(width: 12),
                  ],
                  Text('${r.list('actions').length} action${r.list('actions').length == 1 ? '' : 's'}', style: Ex.mutedSmall),
                  const SizedBox(width: 12),
                  const Icon(LucideIcons.chevronRight, size: 16, color: Ex.faint),
                ],
              ),
            ),
          ),
    ];
  }

  Widget _secHead(String title, {Widget? trailing}) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Expanded(child: Text(title, style: Ex.heading(size: 15))),
      ?trailing,
    ],
  );

  Widget _guardPicker() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _GuardOption(
        icon: LucideIcons.circleDot,
        title: 'No guard',
        hint: _mode == 'guard' ? 'Take the guard off: the whole place the role is held on' : 'The whole place the role is held on',
        on: _guard == null,
        onTap: () => _pickGuard(null),
      ),
      for (final g in _guards)
        _GuardOption(
          icon: guardIcon,
          title: readable('only if ${g.str('name')}'),
          hint: g.s('description'),
          on: _guard == g.i('id'),
          onTap: _tiles.any((a) => _takes(a.i('id'), g.i('id'))) ? () => _pickGuard(g.i('id')) : null,
        ),
    ],
  );

  List<Widget> _editor(Json res) {
    final tiles = _tiles;
    final pickable = _pickable;
    final chosen = _chosen;
    final noGuard = _mode == 'actions' && _guard != null ? chosen.where((a) => _effective(a) == null).toList() : const <int>[];
    final n = chosen.length;
    return [
      if (_existing && _guards.isNotEmpty) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: _SegSwitch(
            value: _mode,
            options: const [('actions', LucideIcons.plus, 'Actions'), ('guard', LucideIcons.shield, 'Relation guard')],
            onChanged: _switchMode,
          ),
        ),
        const SizedBox(height: 14),
      ],
      if (_mode == 'guard') ...[
        Text('A guard limits actions to the records the holder is related to. Pick one, then the actions it goes on.', style: Ex.mutedSmall),
        const SizedBox(height: 8),
        _guardPicker(),
        const SizedBox(height: 14),
      ],
      _secHead(
        _mode == 'guard' ? 'On these actions' : 'Actions',
        trailing: pickable.length > 1
            ? InkWell(
                onTap: () => setState(() => _acts = _allOn ? {} : {for (final a in pickable) a.i('id')}),
                child: Text(
                  _allOn ? 'Clear' : 'Select all',
                  style: Ex.text(size: 13, color: Ex.tealInk, weight: FontWeight.w600),
                ),
              )
            : null,
      ),
      const SizedBox(height: 8),
      if (tiles.isEmpty)
        Text('The role already has every action on this resource.', style: Ex.mutedSmall)
      else ...[
        LayoutBuilder(
          builder: (c, box) {
            final cols = ((box.maxWidth + 8) / (96 + 8)).floor().clamp(1, 12);
            final w = (box.maxWidth - 8 * (cols - 1)) / cols;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in tiles)
                  SizedBox(
                    width: w,
                    child: () {
                      final id = a.i('id');
                      final ok = _usable(id);
                      final on = _acts.contains(id) && ok;
                      final badge = _mode == 'actions' ? (_acts.contains(id) ? _effective(id) : null) : (_acts.contains(id) ? _guard : _current(id));
                      return _ActTile(
                        icon: actionIcon(a.str('name'), resource: res.str('name')),
                        name: readable(a.str('name')),
                        where: badge == null ? null : _guardPhrase(_cat, badge),
                        on: on,
                        off: !ok,
                        guarded: badge != null,
                        onTap: ok ? () => setState(() => _acts = _acts.contains(id) ? ({..._acts}..remove(id)) : {..._acts, id}) : null,
                      );
                    }(),
                  ),
              ],
            );
          },
        ),
        if (noGuard.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            '${noGuard.map((a) => readable(_actName(res, a))).join(', ')} take${noGuard.length == 1 ? 's' : ''} no guard and will cover the whole place.',
            style: Ex.mutedSmall,
          ),
        ],
        if (pickable.length < tiles.length) ...[
          const SizedBox(height: 8),
          Text(
            _mode == 'guard'
                ? 'Greyed actions cannot take this guard, already have it, or are not yours to grant.'
                : 'Greyed actions are ones you do not hold on the platform yourself.',
            style: Ex.mutedSmall,
          ),
        ],
      ],
      if (_mode == 'actions' && _guards.isNotEmpty && tiles.isNotEmpty) ...[
        const SizedBox(height: 14),
        _secHead('Relation guard'),
        const SizedBox(height: 8),
        Text('Optional: limit the new actions to records the holder is related to.', style: Ex.mutedSmall),
        const SizedBox(height: 8),
        _guardPicker(),
      ],
      if (_error != null) ErrorBox(_error!),
      const SizedBox(height: 16),
      Wrap(
        alignment: WrapAlignment.end,
        spacing: 10,
        runSpacing: 10,
        children: [
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: n == 0 || _busy ? null : _save,
            child: Text(
              _busy
                  ? 'Saving…'
                  : _mode == 'guard'
                  ? (n > 0 ? 'Apply to $n' : 'Apply')
                  : (n > 0 ? 'Add $n' : 'Add'),
            ),
          ),
        ],
      ),
    ];
  }
}

/// A radio card for a relation guard (or none).
class _GuardOption extends StatelessWidget {
  const _GuardOption({required this.icon, required this.title, this.hint, required this.on, this.onTap});
  final IconData icon;
  final String title;
  final String? hint;
  final bool on;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Opacity(
      opacity: onTap == null && !on ? 0.5 : 1,
      child: Material(
        color: on ? Ex.tealSoft : Ex.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: on ? Ex.teal : Ex.line2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, size: 18, color: on ? Ex.tealInk : Ex.muted),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                      if (hint != null) Text(hint!, style: Ex.mutedSmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// An action to pick: icon tile, name, the guard it would get, a check when picked.
class _ActTile extends StatelessWidget {
  const _ActTile({required this.icon, required this.name, this.where, required this.on, required this.off, required this.guarded, this.onTap});
  final IconData icon;
  final String name;
  final String? where;
  final bool on;
  final bool off;
  final bool guarded;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final border = on ? Ex.teal : Ex.line2;
    return Material(
      color: on ? Ex.tealSoft : (off ? Ex.paper : Ex.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: on ? Ex.white : (off ? Colors.transparent : Ex.paper2), borderRadius: BorderRadius.circular(12)),
                        child: Icon(icon, size: 20, color: off ? Ex.faint : (on ? Ex.tealInk : Ex.ink)),
                      ),
                      if (guarded)
                        Positioned(
                          top: -6,
                          right: -6,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: Ex.ink,
                              shape: BoxShape.circle,
                              border: Border.all(color: Ex.white, width: 2),
                            ),
                            child: Icon(guardIcon, size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: Ex.text(size: 12.5, weight: FontWeight.w600, color: off ? Ex.faint : Ex.ink, height: 1.25),
                  ),
                  if (where != null)
                    Text(
                      where!,
                      textAlign: TextAlign.center,
                      style: Ex.text(size: 11.5, color: Ex.muted, height: 1.3),
                    ),
                ],
              ),
            ),
            if (on)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(color: Ex.teal, shape: BoxShape.circle),
                  child: const Icon(LucideIcons.check, size: 12, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The web's .seg-switch: a pill of options, the picked one white.
class _SegSwitch extends StatelessWidget {
  const _SegSwitch({required this.value, required this.options, required this.onChanged});
  final String value;
  final List<(String, IconData, String)> options;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final o in options)
          Material(
            color: o.$1 == value ? Ex.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            elevation: o.$1 == value ? 1 : 0,
            shadowColor: const Color(0x33141A4A),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onChanged(o.$1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(o.$2, size: 15, color: o.$1 == value ? Ex.ink : Ex.muted),
                    const SizedBox(width: 6),
                    Text(
                      o.$3,
                      style: Ex.text(size: 13.5, weight: FontWeight.w600, color: o.$1 == value ? Ex.ink : Ex.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

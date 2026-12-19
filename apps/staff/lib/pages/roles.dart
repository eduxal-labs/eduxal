// Roles and access: roles and their permissions (from /system/catalogue), a role x resource matrix,
// and relations: who holds which role where, with grant and revoke.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../labels.dart';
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

  /// Bumped after a grant so the holders list reloads.
  int _relVersion = 0;

  RouteArgs get args => widget.args;
  bool get _canRoles => session.canAny('roles', 'list');
  bool get _canHolders => session.canAny('relations', 'list holders');

  String get _tab {
    final t = args.q('tab');
    if (!_canRoles) return 'holders';
    if (t == 'holders' && _canHolders) return 'holders';
    return t == 'matrix' ? 'matrix' : 'roles';
  }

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
    setState(() => _relVersion++);
    session.refreshMe();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, _roles]),
    builder: (context, _) {
      final tab = _tab;
      return SingleChildScrollView(
        child: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHead(
                title: 'Roles and access',
                sub: 'A role is a set of permissions. Holding it on a place (the platform, a curriculum node or a department) covers everything under it.',
                actions: [
                  if (tab == 'roles' && session.canAny('roles', 'create'))
                    FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add, size: 18), label: const Text('New role')),
                  if (tab == 'holders' && session.canAny('relations', 'assign role'))
                    FilledButton.icon(onPressed: () => _grant(), icon: const Icon(Icons.shield_outlined, size: 18), label: const Text('Grant a role')),
                ],
              ),
              FilterTabs<String>(
                value: tab,
                options: [
                  if (_canRoles) ...[('roles', 'Roles', _roles.data?.length), ('matrix', 'Permission matrix', null)],
                  if (_canHolders) ('holders', 'Who holds what', null),
                ],
                onChanged: (v) => context.go(withQuery(_path, {...args.query, 'tab': v == 'roles' ? null : v})),
              ),
              const SizedBox(height: 12),
              switch (tab) {
                'matrix' => FetchedView<List<Json>>(
                  fetched: _roles,
                  rows: 8,
                  height: 36,
                  builder: (c, roles) => Matrix(roles: roles),
                ),
                'holders' => Holders(roles: _roles.data ?? const [], version: _relVersion),
                _ => FetchedView<List<Json>>(
                  fetched: _roles,
                  rows: 6,
                  builder: (c, roles) => _RoleList(roles: roles, selected: args.p('id'), onOpen: _openRole, onChanged: () => _roles.load(quiet: true)),
                ),
              },
            ],
          ),
        ),
      );
    },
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

// ---------- matrix ----------

/// Resource rows x role columns: a full dot when the role holds every action, a ring for some.
class Matrix extends StatefulWidget {
  const Matrix({super.key, required this.roles});
  final List<Json> roles;
  @override
  State<Matrix> createState() => _MatrixState();
}

class _MatrixState extends State<Matrix> {
  late Future<(List<Json>, Json)> _f = _load();

  Future<(List<Json>, Json)> _load() async {
    final r = await Future.wait([Future.wait(widget.roles.map((r) => api.role(r.str('id')))), catalogue()]);
    return (r[0] as List<Json>, r[1] as Json);
  }

  @override
  void didUpdateWidget(covariant Matrix old) {
    super.didUpdateWidget(old);
    if (old.roles.map((r) => r['id']).join() != widget.roles.map((r) => r['id']).join()) _f = _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!session.canAny('roles', 'view')) return const EmptyState(icon: Icons.key_outlined, title: 'You can list roles but not open them');
    return FutureBuilder<(List<Json>, Json)>(
      future: _f,
      builder: (c, s) {
        if (s.hasError) return ErrorState(error: s.error, retry: () => setState(() => _f = _load()));
        if (!s.hasData) return const Skeleton(rows: 8, height: 36);
        final (details, cat) = s.data!;
        return _table(details, cat.list('resources'));
      },
    );
  }

  Widget _table(List<Json> details, List<Json> resources) {
    Widget head(String text, {bool off = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Ex.text(size: 12.5, weight: FontWeight.w700, color: off ? Ex.faint : Ex.ink),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            const _Dot(full: true),
            Text('every action ·', style: Ex.mutedSmall),
            const _Dot(full: false),
            Text('some actions · blank none. Hover or long-press a cell for the actions.', style: Ex.mutedSmall),
          ],
        ),
        const SizedBox(height: 10),
        Scrollbar(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 12),
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              columnWidths: const {0: IntrinsicColumnWidth()},
              border: const TableBorder(horizontalInside: BorderSide(color: Ex.line2)),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Ex.line)),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text('Resource', style: Ex.text(size: 12.5, weight: FontWeight.w700)),
                    ),
                    for (final d in details)
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 84, maxWidth: 130),
                        child: head(d.str('name'), off: !d.b('enabled')),
                      ),
                  ],
                ),
                for (final res in resources)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 16, 10),
                        child: Text(res.str('name'), style: Ex.text(size: 14, weight: FontWeight.w600)),
                      ),
                      for (final d in details) _cell(d, res),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _cell(Json d, Json res) {
    final actions = res.list('actions');
    final held = d.list('permissions').where((p) => p.i('resource') == res.i('id')).toList();
    final names = held.map((p) => actionName(actions, p.i('action'))).join(', ');
    final kind = held.isEmpty ? null : held.length == actions.length;
    return Tooltip(
      message: kind == null ? '${d.str('name')} · ${res.str('name')}: none' : '${d.str('name')} · ${res.str('name')}: $names',
      child: SizedBox(
        height: 40,
        child: Center(
          child: kind == null
              ? const SizedBox.shrink()
              : Semantics(
                  label: kind ? 'every action' : 'some actions: $names',
                  child: _Dot(full: kind),
                ),
        ),
      ),
    );
  }
}

/// An action's name by its id (ids are positions in the catalogue).
String actionName(List<Json> actions, int id) =>
    actions.where((a) => a.i('id') == id).map((a) => a.str('name')).firstOrNull ?? (id >= 0 && id < actions.length ? actions[id].str('name') : '$id');

class _Dot extends StatelessWidget {
  const _Dot({required this.full});
  final bool full;
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: full ? Ex.teal : Ex.tealSoft,
      border: Border.all(color: Ex.teal, width: 2),
    ),
  );
}

// ---------- one role ----------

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
  late final _role = Fetched(() async {
    final r = await Future.wait([api.role(widget.id), catalogue()]);
    _picked = _keys(r[0]);
    return (role: r[0], catalogue: r[1]);
  });
  late final _holders = Fetched(() => api.relations(role: widget.id), start: session.canAny('relations', 'list holders'));
  Set<String> _picked = {};
  bool _saving = false;

  static Set<String> _keys(Json role) => {for (final p in role.list('permissions')) '${p.i('resource')}:${p.i('action')}'};

  @override
  void dispose() {
    _role.dispose();
    _holders.dispose();
    super.dispose();
  }

  bool _editable(Json r) => !r.b('locked') && (session.can('permissions', 'add to role') || session.can('permissions', 'remove from role'));

  ({List<Json> add, List<Json> remove}) _diff(Json r) {
    final before = _keys(r);
    Json toP(String k) => {'resource': int.parse(k.split(':')[0]), 'action': int.parse(k.split(':')[1])};
    return (add: _picked.where((k) => !before.contains(k)).map(toP).toList(), remove: before.where((k) => !_picked.contains(k)).map(toP).toList());
  }

  Future<void> _save(Json r, Json cat) async {
    setState(() => _saving = true);
    try {
      final d = _diff(r);
      final out = await api.rolePermissions(r.str('id'), add: d.add, remove: d.remove);
      final next = {...r, 'permissions': out['permissions'] ?? r['permissions']};
      _picked = _keys(next);
      _role.set((role: next, catalogue: cat));
      toast('Permissions saved');
      session.refreshMe();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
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
    final diff = _diff(r);
    final changes = diff.add.length + diff.remove.length;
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
            if (!r.b('locked') && session.can('roles', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Edit name and description', onPressed: () => _edit(r)),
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
            if (!r.b('locked') && session.can('roles', 'delete')) DangerButton(icon: Icons.delete_outline, label: 'Delete role', onPressed: () => _remove(r)),
          ],
        ),
        if (r.b('locked')) const Hint('Default roles are locked: they can be disabled or cloned, not edited.', icon: Icons.lock_outline),
        if (_holders.data != null)
          DetailBlock(
            title: 'Held by',
            count: _holders.data!.length,
            empty: r.i('source') == 3 ? 'Held automatically by every department head on their department.' : 'Nobody holds this role.',
            children: [
              for (final h in _holders.data!)
                LineTile(
                  dense: true,
                  leading: RowIcon(h.i('kind') == 1 ? Icons.apartment_outlined : Icons.person_outline, tone: Tone.off, size: 32),
                  title: Text(h.s('holder_name') ?? h.str('holder'), style: Ex.text(size: 14.5)),
                  subtitle: Text('${relationPlace(h)}${h.i('expires') > 0 ? ' · until ${date(h.n('expires'))}' : ''}'),
                  trailing: session.canAny('relations', 'revoke role') ? Tip(icon: Icons.close, label: 'Revoke', size: 18, onPressed: () => _revoke(h)) : null,
                ),
            ],
          ),
        SectionTitle(
          'Permissions  ${n(_picked.length)}',
          trailing: editable && changes > 0
              ? Wrap(
                  spacing: 8,
                  children: [
                    TextButton(onPressed: _saving ? null : () => setState(() => _picked = _keys(r)), child: const Text('Undo')),
                    FilledButton(onPressed: _saving ? null : () => _save(r, cat), child: Text(_saving ? 'Saving…' : 'Save ${plural(changes, 'change')}')),
                  ],
                )
              : null,
        ),
        if (editable) const Hint('You can only add permissions you hold on the platform yourself.'),
        for (final res in cat.list('resources')) _resource(res, editable),
      ],
    );
  }

  /// One resource: its actions as checkboxes, and a box that ticks them all.
  Widget _resource(Json res, bool editable) {
    final actions = res.list('actions');
    String key(Json a) => '${res.i('id')}:${a.i('id')}';
    final count = actions.where((a) => _picked.contains(key(a))).length;
    final all = count == actions.length && actions.isNotEmpty;
    void setAll(bool on) => setState(() {
      for (final a in actions) {
        on ? _picked.add(key(a)) : _picked.remove(key(a));
      }
    });
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ex.line2)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (editable)
                Checkbox(
                  tristate: true,
                  value: count == 0 ? false : (all ? true : null),
                  onChanged: (_) => setAll(!all),
                  semanticLabel: 'Every ${res.str('name')} action',
                ),
              Text(
                res.str('name'),
                style: Ex.text(size: 14.5, weight: FontWeight.w700, color: count > 0 ? Ex.ink : Ex.ink2),
              ),
              const SizedBox(width: 8),
              Text('$count/${actions.length}', style: Ex.mutedSmall),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: editable ? 8 : 0),
            child: Wrap(
              spacing: 4,
              runSpacing: 0,
              children: [
                for (final a in actions)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: editable ? () => setState(() => _picked.contains(key(a)) ? _picked.remove(key(a)) : _picked.add(key(a))) : null,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: _picked.contains(key(a)),
                            onChanged: editable ? (on) => setState(() => on == true ? _picked.add(key(a)) : _picked.remove(key(a))) : null,
                            visualDensity: VisualDensity.compact,
                          ),
                          Text(a.str('name'), style: Ex.text(size: 13.5, color: editable || _picked.contains(key(a)) ? Ex.ink : Ex.muted)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- who holds what ----------

class Holders extends StatefulWidget {
  const Holders({super.key, required this.roles, required this.version});
  final List<Json> roles;
  final int version;
  @override
  State<Holders> createState() => _HoldersState();
}

class _HoldersState extends State<Holders> {
  String _role = '';
  int _scope = -1; // -1: anywhere
  late Fetched<List<Json>> _list = _fetch();

  Fetched<List<Json>> _fetch() => Fetched(() => api.relations(role: _role.isEmpty ? null : _role, scope: _scope < 0 ? null : _scope));

  void _refetch() {
    final old = _list;
    _list = _fetch();
    old.dispose();
  }

  @override
  void didUpdateWidget(covariant Holders old) {
    super.didUpdateWidget(old);
    if (old.version != widget.version) _list.load(quiet: true);
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  Future<void> _revoke(Json h) async {
    final ok = await confirmAction(
      context,
      title: 'Take ${h.str('role_name')} from ${h.s('holder_name') ?? 'this holder'}?',
      body: 'They lose what this role allows there at once.',
      action: 'Revoke role',
      run: () => api.revoke(role: h.str('role'), scope: h.i('scope'), object: h.str('object'), kind: h.i('kind'), holder: h.str('holder')),
    );
    if (!ok) return;
    toast('Role revoked');
    _list.load(quiet: true);
    session.refreshMe();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final filters = [
      if (widget.roles.isNotEmpty)
        SelectBox<String>(
          label: 'Role',
          value: _role,
          options: [('', 'Every role'), for (final r in widget.roles) (r.str('id'), r.str('name'))],
          onChanged: (v) => setState(() {
            _role = v;
            _refetch();
          }),
        ),
      SelectBox<int>(
        label: 'Where',
        value: _scope,
        options: [
          (-1, 'Anywhere'),
          for (final s in [5, 3, 0, 1, 2, 6, 7]) (s, scopeName[s]!),
        ],
        onChanged: (v) => setState(() {
          _scope = v;
          _refetch();
        }),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          Row(
            children: [
              for (final f in filters)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(width: 260, child: f),
                ),
            ],
          )
        else
          for (final f in filters) Padding(padding: const EdgeInsets.only(bottom: 10), child: f),
        const SizedBox(height: 8),
        FetchedView<List<Json>>(
          fetched: _list,
          rows: 6,
          builder: (c, list) {
            if (list.isEmpty) return const EmptyState(icon: Icons.shield_outlined, title: 'Nobody holds a role here');
            final canRevoke = session.canAny('relations', 'revoke role');
            return wide ? _table(list, canRevoke) : _tiles(list, canRevoke);
          },
        ),
      ],
    );
  }

  Widget _tiles(List<Json> list, bool canRevoke) => Column(
    children: [
      for (final h in list)
        LineTile(
          leading: RowIcon(h.i('kind') == 1 ? Icons.apartment_outlined : Icons.person_outline, tone: Tone.off),
          title: Text(h.s('holder_name') ?? h.str('holder')),
          subtitle: Text('${h.str('role_name')} · ${relationPlace(h)}${h.i('expires') > 0 ? ' · until ${date(h.n('expires'))}' : ''}'),
          trailing: canRevoke ? Tip(icon: Icons.close, label: 'Revoke', size: 18, onPressed: () => _revoke(h)) : null,
        ),
    ],
  );

  Widget _table(List<Json> list, bool canRevoke) {
    Widget row(List<Widget> cells, {bool header = false}) => Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: header ? Ex.line : Ex.line2)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: header ? 10 : 8),
      child: Row(
        children: [
          Expanded(flex: 3, child: cells[0]),
          Expanded(flex: 2, child: cells[1]),
          Expanded(flex: 3, child: cells[2]),
          Expanded(flex: 1, child: cells[3]),
          SizedBox(
            width: 48,
            child: Align(alignment: Alignment.centerRight, child: cells[4]),
          ),
        ],
      ),
    );
    Text th(String s) => Text(
      s,
      style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.muted),
    );
    return Column(
      children: [
        row([th('Holder'), th('Role'), th('Where'), th('Since'), const SizedBox.shrink()], header: true),
        for (final h in list)
          row([
            Row(
              children: [
                Icon(h.i('kind') == 1 ? Icons.apartment_outlined : Icons.person_outline, size: 16, color: Ex.muted),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    h.s('holder_name') ?? h.str('holder'),
                    style: Ex.text(size: 14, weight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(h.str('role_name'), style: Ex.text(size: 14)),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: relationPlace(h), style: Ex.text(size: 14)),
                  if (h.i('expires') > 0) TextSpan(text: ' · until ${date(h.n('expires'))}', style: Ex.mutedSmall),
                ],
              ),
            ),
            Text(date(h.n('created')), style: Ex.mutedSmall),
            canRevoke ? Tip(icon: Icons.close, label: 'Revoke', size: 18, onPressed: () => _revoke(h)) : const SizedBox.shrink(),
          ]),
      ],
    );
  }
}

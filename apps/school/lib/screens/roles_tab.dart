// Roles (a tab of People): the LIST of roles, full width (name, how many people hold it, how many actions, on or off), with search (a role, or
// a person or department that holds one), a filter and the add button. Opening a role opens the ROLE PAGE (phones and wide screens alike) with
// two tabs: Permissions (pick what the role may do: a switch for each action, grouped by area, with search; an action with an "only where"
// condition shows it in words) and Assignments (who holds THIS role, where and until when; give it to people or a department, take it away).
// Rename, copy, turn off and delete are icon buttons on the role page. The rules are the old role page's: only actions that can be put on a
// role and that the person may pass on are offered, nobody locks themselves out of role management (refuseLockout). Old keys (roles,
// permissions, assignments) all land on the list.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/selection.dart';
import '../ui/tabs_row.dart' show AddAction, TabsRow;
import '../ui/managed_list.dart';
import '../ui/filters.dart';
import '../ui/person_row.dart';
import '../ui/paging.dart';
import '../ui/scope.dart';
import '../ui/switch_row.dart' show tellIfRefused;
import 'office_a_common.dart';
import 'office_a_grant.dart';
import 'office_a_role.dart';
import 'office_a_where.dart';
import 'office_b_common.dart' show box;
import 'office_roles.dart';

/// The areas a role's actions are grouped under, and the resources (tables) in each. A table not named falls under Other.
const roleAreas = <(String, List<String>)>[
  ('People', ['users', 'memberships', 'staff', 'teachers', 'departments', 'assignments', 'contacts']),
  ('Students', ['students', 'identifiers', 'guardians', 'placements', 'records', 'transfers']),
  ('Roles and settings', ['roles', 'permissions', 'relations', 'audit', 'settings', 'keeping', 'idcard', 'channels']),
  (
    'Classes and teaching',
    [
      'curriculums',
      'grades',
      'subjects',
      'topics',
      'lessons',
      'formats',
      'bands',
      'terms',
      'streams',
      'allocations',
      'schedules',
      'periods',
      'timetables',
      'slots',
      'progress',
      'registers',
      'attendance',
      'assessments',
      'homeworks',
      'coverage',
    ],
  ),
  ('Exams', ['exams', 'papers', 'results', 'answers', 'attempts', 'reports', 'lines', 'sheets']),
  ('Fees', ['structures', 'fees', 'choices', 'invoices', 'items', 'waivers', 'payments', 'settlements', 'requests', 'charges', 'reversals', 'picks']),
  ('Spending and pay', ['categories', 'expenses', 'purchases', 'needs', 'deliveries', 'pay', 'adjusts', 'runs', 'payslips', 'closings', 'tallies', 'advances', 'recoveries', 'payrules']),
  (
    'Books and accounts',
    [
      'accounts',
      'journals',
      'jlines',
      'mapping',
      'counters',
      'numbers',
      'finrules',
      'fin_limits',
      'fyears',
      'ledger',
      'bankaccts',
      'moves',
      'recons',
      'recon_lines',
      'ticks',
      'asks',
      'repeats',
      'budgets',
      'budget_lines',
      'amendments',
      'suppliers',
      'quotes',
      'quote_lines',
      'orders',
      'sinvoices',
      'spays',
      'stat_rates',
      'slip_stat',
      'remits',
      'sponsors',
      'sponsor_pays',
      'unmatched',
      'refunds',
      'printlog',
      'statement_log',
    ],
  ),
  ('Health and discipline', ['incidents', 'cases', 'statements', 'levels', 'conditions', 'visits', 'doses', 'restocks']),
  ('Notices', ['notices', 'targets', 'reads']),
  (
    'Facilities and stock',
    [
      'stores',
      'stock',
      'batches',
      'movements',
      'counts',
      'assets',
      'services',
      'books',
      'copies',
      'loans',
      'houses',
      'housestaff',
      'cubes',
      'beds',
      'rolls',
      'leaves',
      'menus',
      'meals',
      'labs',
      'bookings',
      'damages',
      'shares',
    ],
  ),
  ('Online school', ['hours', 'enrolments', 'offers', 'meetings', 'presence', 'prices', 'rates', 'skills', 'payouts', 'tasks', 'replies', 'limits']),
];

/// The area a table is listed under.
String roleAreaOf(String table) {
  for (final (name, tables) in roleAreas) {
    if (tables.contains(table)) return name;
  }
  return 'Other';
}

/// Roles: the list. [sub] is an old key (permissions, assignments): it lands here too.
class RolesPlace extends StatefulWidget {
  const RolesPlace({super.key, this.sub});
  final String? sub;
  @override
  State<RolesPlace> createState() => _RolesPlaceState();
}

class _RolesPlaceState extends State<RolesPlace> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canCreate = s.access.anywhere('roles', 'create');
    return NoChrome(
      child: SchoolWatch<({List<RoleRow> roles, Map<String, List<Holding>> held})>(
        tables: roleTables,
        query: (db, s) {
          final held = <String, List<Holding>>{};
          for (final h in assignmentsOf(db)) {
            (held[h.role] ??= []).add(h);
          }
          return (roles: roleRows(db), held: held);
        },
        builder: (context, d) {
          final roles = d.roles;
          final wide = isWide(context);
          final q = _q.trim().toLowerCase();
          final newRole = canCreate ? Tip(icon: LucideIcons.squarePlus, label: 'New role', primary: true, onPressed: () => _create(context)) : null;
          final search = ExSearchField(onChanged: (v) => setState(() => _q = v), hint: 'Find a role, a person or a department');
          final kinds = {for (final r in roles) r.kind};
          final a = s.access;
          // what in a holding the search matched: the person or department, or where it applies
          bool hit(Holding h) => q.isNotEmpty && (h.who.toLowerCase().contains(q) || h.where.toLowerCase().contains(q));
          // roles that go together in one bulk action are weighed together: each alone may be harmless, both may lock this person out
          final gone = <String>{};
          const lockout = 'it would take away your own access to roles';
          Widget list() => ManagedList<RoleRow>(
            id: 'roles',
            what: 'roles',
            specs: [
              if (kinds.length > 1) FilterSpec('kind', 'Kind', [for (final k in kinds.toList()..sort()) (k, k)]),
              const FilterSpec('state', 'State', [('on', 'On'), ('off', 'Off')]),
              const FilterSpec('held', 'Held', [('some', 'Held by someone'), ('nobody', 'Nobody holds it')]),
            ],
            search: wide
                ? Row(
                    children: [
                      Expanded(child: search),
                      if (newRole != null) ...[const SizedBox(width: 8), newRole],
                    ],
                  )
                : search,
            rowsFor: (f) => [
              for (final r in roles)
                if ((q.isEmpty || r.name.toLowerCase().contains(q) || (d.held[r.id] ?? const []).any(hit)) &&
                    (f['kind'] == null || r.kind == f['kind']) &&
                    (f['state'] == null || (f['state'] == 'on') == r.on) &&
                    (f['held'] == null || (f['held'] == 'some') == (r.held > 0)))
                  r,
            ],
            keyOf: (r) => r.id,
            actions: [
              if (a.anywhere('roles', 'enable')) ...[
                BulkAction<RoleRow>(
                  icon: LucideIcons.toggleRight,
                  label: 'Turn on',
                  done: 'turned on',
                  reason: (r) => r.on ? 'already on' : null,
                  run: (r) async {
                    setRoleOn(s, r.id, r.name, true);
                    return null;
                  },
                ),
                BulkAction<RoleRow>(
                  icon: LucideIcons.toggleLeft,
                  label: 'Turn off',
                  danger: true,
                  done: 'turned off',
                  reason: (r) => !r.on ? 'already off' : (losesRoleManagement(s, role: r.id, gone: true) ? 'it gives you your own access to roles' : null),
                  ask: BulkAsk(title: 'Turn these roles off?', yes: 'Turn off', names: (r) => '${r.name} (${people(r.held)})'),
                  run: (r) async {
                    if (losesRoleManagement(s, role: r.id, gone: true, goneToo: gone)) return lockout;
                    gone.add(r.id);
                    setRoleOn(s, r.id, r.name, false);
                    return null;
                  },
                ),
              ],
              if (a.anywhere('roles', 'delete'))
                BulkAction<RoleRow>(
                  icon: LucideIcons.trash2,
                  label: 'Delete',
                  danger: true,
                  done: 'deleted',
                  reason: (r) => losesRoleManagement(s, role: r.id, gone: true) ? 'it gives you your own access to roles' : null,
                  ask: BulkAsk(title: 'Delete these roles?', yes: 'Delete', names: (r) => '${r.name} (${people(r.held)})'),
                  run: (r) async {
                    if (losesRoleManagement(s, role: r.id, gone: true, goneToo: gone)) return lockout;
                    gone.add(r.id);
                    deleteRoleNow(s, r.id, r.name);
                    return null;
                  },
                ),
            ],
            builder: (context, shown, sel) => Group(
              title: plural(shown.length, 'role'),
              top: 14,
              empty: 'No role matches.',
              children: [
                for (final r in shown)
                  SelectableItem(
                    id: r.id,
                    item: Item(
                      key: ValueKey('role-${r.id}'),
                      icon: Icons.key_outlined,
                      tint: r.on ? Tint.ink : Tint.muted,
                      title: r.name,
                      waiting: r.waiting,
                      meta: [
                        people(r.held),
                        plural(r.actions, 'action'),
                        if (q.isNotEmpty) ...[for (final h in (d.held[r.id] ?? const <Holding>[]).where(hit).take(2)) '${h.who}, ${h.where}${h.expires == null ? '' : ' until ${date(h.expires)}'}'],
                      ].join(' · '),
                      right: r.on ? 'On' : 'Off',
                      rightTint: r.on ? Tint.teal : Tint.red,
                      onTap: () => go(context, RolePage(id: r.id)),
                    ),
                  ),
              ],
            ),
          );
          if (roles.isEmpty) {
            return SectionPage(
              children: [
                EmptyPage(
                  icon: Icons.key_outlined,
                  title: 'No roles yet',
                  body: canCreate ? 'Owners can do everything. Make a role, such as Bursar or Class teacher, to let others do part of it.' : 'Roles the school makes show here.',
                  addIcon: LucideIcons.shieldPlus,
                  addLabel: 'New role',
                  onAdd: canCreate ? () => _create(context) : null,
                ),
              ],
            );
          }
          return SectionPage(
            fab: canCreate ? areaFab(context, 'New role', () => _create(context)) : null,
            children: [
              if (!wide)
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 10),
                  child: Note('Open a role to switch on what it may do and to see who holds it. Owners can do everything.', tint: Tint.muted),
                ),
              list(),
            ],
          );
        },
      ),
    );
  }

  /// A new role opens on its own page.
  Future<void> _create(BuildContext context) async {
    final db = School.of(context).db;
    final before = {for (final r in db.select('SELECT id FROM roles')) hexOf(r['id'])};
    await createRole(context, open: false);
    if (!mounted) return;
    final made = [for (final r in db.select('SELECT id FROM roles')) hexOf(r['id'])].where((id) => !before.contains(id)).firstOrNull;
    if (made == null) return;
    // ignore: use_build_context_synchronously
    go(this.context, RolePage(id: made));
  }
}

/// The page of one role, on phones and on wide screens: its name and kind, icon buttons to rename, copy, turn off or on, and delete it, and
/// two tabs: Permissions (what it may do) and Assignments (who holds it).
class RolePage extends StatefulWidget {
  const RolePage({super.key, required this.id, this.tab});
  final String id;

  /// 'permissions' (the default) or 'assignments'.
  final String? tab;
  @override
  State<RolePage> createState() => _RolePageState();
}

class _RolePageState extends State<RolePage> {
  late String _tab = widget.tab == 'assignments' ? 'assignments' : 'permissions';
  bool _leaving = false;

  String get id => widget.id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    final rid = bytesOf(id);
    return ChromeHost(
      builder: (context, chrome) => SchoolWatch(
        tables: roleTables,
        query: (db, s) {
          final role = db.first('SELECT r.*, p.name AS parent_name FROM roles r LEFT JOIN roles p ON p.id = r.parent WHERE r.id = ?', [rid]);
          return (
            role: role,
            lines: [
              for (final p in db.select('SELECT resource, action, guard, relation, path FROM permissions WHERE role = ?', [rid]))
                _Line(p['resource'] as int, p['action'] as int, p['guard'] as int?, p['relation'] as int?, p['path'] as String?),
            ],
            kind: roleKind(db, id, role?['parent_name'] as String?),
            everyone: heldByEveryone(db, id),
            holders: db.count('SELECT count(*) FROM relations WHERE role = ? AND kind = 0 AND (expires IS NULL OR expires > ?)', [rid, DateTime.now().millisecondsSinceEpoch]),
            waiting: waitingIds(db, 'permissions').contains(id),
          );
        },
        builder: (context, d) {
          final r = d.role;
          if (r == null) {
            if (!_leaving) {
              _leaving = true;
              WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
            }
            return Scaffold(
              body: SectionPage(children: const [Note('This role was deleted.', tint: Tint.muted)]),
            );
          }
          final a = s.access;
          final name = r['name'] as String;
          final on = r['enabled'] == 1;
          final desc = (r['description'] as String?) ?? '';
          final canGive = a.anywhere('relations', 'assign');
          final add = _tab == 'assignments' && canGive ? AddAction('Give this role', () => go(context, GrantPage(role: id))) : null;
          final tools = <Widget>[
            if (a.anywhere('roles', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Rename', onPressed: () => editRole(context, id, r)),
            if (a.anywhere('roles', 'clone')) Tip(icon: Icons.copy_outlined, label: 'Copy', onPressed: () => _clone(context, name, d.lines)),
            if (a.anywhere('roles', 'enable'))
              Tip(icon: on ? LucideIcons.toggleRight : LucideIcons.toggleLeft, label: on ? 'Turn off' : 'Turn on', onPressed: () => toggleRole(context, id, name, on)),
            if (a.anywhere('roles', 'delete')) Tip(icon: Icons.delete_outline, label: 'Delete', danger: true, onPressed: () => _delete(context, name, d.everyone ? -1 : d.holders)),
          ];
          final tabs = ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 380 : double.infinity),
            child: Segments<String>(items: const [('permissions', 'Permissions'), ('assignments', 'Assignments')], value: _tab, onChanged: (v) => setState(() => _tab = v)),
          );
          return Scaffold(
            appBar: wide
                ? null
                : AppBar(
                    titleSpacing: 4,
                    leadingWidth: 62,
                    leading: const Center(child: BackSquare(size: 40)),
                    title: Text(name, style: Ex.heading(size: 17), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
            body: SectionPage(
              fabSlot: true,
              fab: !wide && add != null ? add.fab() : null,
              children: [
                if (wide) ...[const Align(alignment: Alignment.centerLeft, child: BackSquare()), const SizedBox(height: 6)],
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (wide) Text(name, style: Ex.heading(size: 24, weight: FontWeight.w700)),
                            Text(
                              '${d.kind} · ${d.everyone ? 'held by everyone in the school' : plural(d.holders, 'person', 'people')}${on ? '' : ' · off'}',
                              style: Ex.text(size: 13.5, color: kMuted),
                            ),
                            if (desc.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(desc, style: Ex.text(size: 14, color: kBody)),
                              ),
                          ],
                        ),
                      ),
                      for (final (i, t) in tools.indexed)
                        Padding(
                          padding: EdgeInsets.only(left: i == 0 ? 8 : 6),
                          child: t,
                        ),
                    ],
                  ),
                ),
                if (d.waiting)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Note('Changes to what it allows are waiting to sync.', tint: Tint.amber),
                  ),
                ChromeRow(
                  chrome: chrome,
                  row: (c, ch) => TabsRow(tabs: tabs, filter: ch.filter, add: add),
                ),
                const SizedBox(height: 6),
                TabBody(
                  id: _tab,
                  child: _tab == 'assignments' ? AssignmentsTab(role: id) : RolePanel(id: id, onGone: () => Navigator.of(context).maybePop()),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _clone(BuildContext context, String name, List<_Line> lines) async {
    final s = School.of(context);
    final cat = Catalogue.current!;
    final copy = await cloneRole(context, id, name, [
      for (final l in lines)
        if (cat.id(l.resource)?.actionId(l.action) != null) (l.resource, cat.id(l.resource)!.actionId(l.action)!, l.guard, l.relation, l.path),
    ]);
    if (copy == null || !context.mounted) return;
    done('Copy made.', offline: !s.sync.online);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => School(
          ctx: s,
          child: RolePage(id: copy),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, String name, int holders) async {
    if (await deleteRole(context, id, name, holders) && mounted) Navigator.of(context).maybePop();
  }
}

/// One switch of a role, as a selection sees it.
class _Act {
  const _Act(this.res, this.action, this.line, this.have, this.label);
  final ResourceDef res;
  final ActionDef action;
  final _Line? line;
  final Map<int, _Line> have;
  final String label;
  String get key => '${res.id}:${action.id}';
}

class _Line {
  const _Line(this.resource, this.action, this.guard, this.relation, this.path);
  final int resource;
  final int action;
  final int? guard;
  final int? relation;
  final String? path;
  bool get limited => guard != null || relation != null || path != null;
  int get key => resource * 1000 + action;
}

/// What one role may do (the Permissions tab of its page): every area with a switch for each action, with search.
class RolePanel extends StatefulWidget {
  const RolePanel({super.key, required this.id, required this.onGone});
  final String id;

  /// The role was deleted or is gone: leave this page.
  final VoidCallback onGone;
  @override
  State<RolePanel> createState() => _RolePanelState();
}

class _RolePanelState extends State<RolePanel> {
  String _q = '';

  /// Resources the person opened or closed against how they start (open when the role has lines in them).
  final _flipped = <int>{};

  String get id => widget.id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final cat = Catalogue.current!;
    final rid = bytesOf(id);
    return SchoolWatch(
      tables: roleTables,
      query: (db, s) {
        final role = db.first('SELECT r.*, p.name AS parent_name FROM roles r LEFT JOIN roles p ON p.id = r.parent WHERE r.id = ?', [rid]);
        return (
          role: role,
          lines: [
            for (final p in db.select('SELECT resource, action, guard, relation, path FROM permissions WHERE role = ?', [rid]))
              _Line(p['resource'] as int, p['action'] as int, p['guard'] as int?, p['relation'] as int?, p['path'] as String?),
          ],
          kind: roleKind(db, id, role?['parent_name'] as String?),
          everyone: heldByEveryone(db, id),
          holders: db.count('SELECT count(*) FROM relations WHERE role = ? AND kind = 0 AND (expires IS NULL OR expires > ?)', [rid, DateTime.now().millisecondsSinceEpoch]),
          waiting: waitingIds(db, 'permissions').contains(id),
        );
      },
      builder: (context, d) {
        final r = d.role;
        if (r == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? widget.onGone() : null);
          return const Note('This role was deleted.', tint: Tint.muted);
        }
        final a = s.access;
        final name = r['name'] as String;
        final on = r['enabled'] == 1;
        final canAdd = a.anywhere('permissions', 'add');
        final canRemove = a.anywhere('permissions', 'remove');
        final desc = (r['description'] as String?) ?? '';
        final byResource = <int, Map<int, _Line>>{};
        for (final l in d.lines) {
          byResource.putIfAbsent(l.resource, () => {})[l.action] = l;
        }
        final q = _q.trim().toLowerCase();
        // the resources to show, by area: what can be put on a role and passed on, plus what the role has already
        final blocks = <String, List<Widget>>{};
        final switches = <_Act>[];
        var anyShown = false;
        final resources = [...cat.resources]..sort((x, y) => resourceLabel(x.table).compareTo(resourceLabel(y.table)));
        for (final res in resources) {
          final have = byResource[res.id] ?? const <int, _Line>{};
          final give = {for (final x in givable(s, res)) x.id};
          final acts = [
            for (final x in res.actions)
              if (have.containsKey(x.id) || give.contains(x.id)) x,
          ];
          if (acts.isEmpty) continue;
          final label = resourceLabel(res.table);
          final area = roleAreaOf(res.table);
          final hit = q.isEmpty || label.toLowerCase().contains(q) || area.toLowerCase().contains(q);
          final shown = [
            for (final x in acts)
              if (hit || x.label.toLowerCase().contains(q)) x,
          ];
          if (shown.isEmpty) continue;
          anyShown = true;
          final onCount = have.length;
          final byDefault = onCount > 0;
          final open = q.isNotEmpty || (_flipped.contains(res.id) ? !byDefault : byDefault);
          if (open) {
            for (final x in shown) {
              switches.add(_Act(res, x, have[x.id], have, label));
            }
          }
          (blocks[area] ??= []).add(
            _ResourceBlock(
              key: ValueKey('res-${res.table}'),
              role: id,
              roleName: name,
              res: res,
              label: label,
              lines: have,
              shown: shown,
              total: acts.length,
              open: open,
              canAdd: canAdd,
              canRemove: canRemove,
              everyone: d.everyone,
              onToggle: () => setState(() => _flipped.contains(res.id) ? _flipped.remove(res.id) : _flipped.add(res.id)),
            ),
          );
        }
        final areaOrder = [for (final (n, _) in roleAreas) n, 'Other'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            ManagedList<_Act>(
              id: 'role-$id',
              what: 'actions',
              search: ExSearchField(onChanged: (v) => setState(() => _q = v), hint: 'Find an action'),
              rowsFor: (f) => switches,
              keyOf: (x) => x.key,
              actions: [
                if (canAdd)
                  BulkAction<_Act>(
                    icon: LucideIcons.toggleRight,
                    label: 'Switch on',
                    done: 'switched on',
                    reason: (x) => x.line != null ? 'already on' : (x.have.isEmpty && d.everyone ? 'say where it applies on one action first' : null),
                    batch: (rows) async {
                      for (final res in {for (final x in rows) x.res}) {
                        final mine = [
                          for (final x in rows)
                            if (x.res == res) x,
                        ];
                        final same = {for (final l in mine.first.have.values) (l.relation, l.path, l.guard)};
                        final lim = same.length == 1 ? (relation: same.first.$1, path: same.first.$2, guard: same.first.$3) : (relation: null, path: null, guard: null);
                        addPerms(
                          s,
                          id,
                          res,
                          [for (final x in mine) x.action],
                          guard: lim.guard,
                          relation: lim.relation,
                          path: lim.path,
                          what: 'Change what $name allows on ${mine.first.label.toLowerCase()}',
                        );
                      }
                      return null;
                    },
                  ),
                if (canRemove)
                  BulkAction<_Act>(
                    icon: LucideIcons.toggleLeft,
                    label: 'Switch off',
                    danger: true,
                    done: 'switched off',
                    reason: (x) => x.line == null ? 'already off' : (losesRoleManagement(s, role: id, lose: {x.res.id * 1000 + x.action.id}) ? 'it gives you your own access to roles' : null),
                    ask: BulkAsk(title: 'Switch these off for $name?', yes: 'Switch off', names: (x) => '${x.label}: ${x.action.label}'),
                    batch: (rows) async {
                      if (refuseLockout(s, role: id, lose: {for (final x in rows) x.res.id * 1000 + x.action.id})) return 'it would take away your own access to roles';
                      for (final res in {for (final x in rows) x.res}) {
                        final mine = [
                          for (final x in rows)
                            if (x.res == res) x,
                        ];
                        removePerms(s, id, res, [for (final x in mine) x.action], what: 'Change what $name allows on ${mine.first.label.toLowerCase()}');
                      }
                      return null;
                    },
                  ),
              ],
              empty: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Note(q.isEmpty ? 'Nothing here can be switched on by you.' : 'No action matches.', tint: Tint.muted),
              ),
              builder: (context, rows, sel) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!anyShown)
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Note(q.isEmpty ? 'Nothing here can be switched on by you.' : 'No action matches.', tint: Tint.muted),
                    )
                  else
                    for (final area in areaOrder)
                      if (blocks[area] case final list? when list.isNotEmpty) ...[Padding(padding: const EdgeInsets.only(top: 22, bottom: 8), child: GroupTitle(area)), CardList(list)],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('A shield under an action means it works only where a condition holds. Tap it to change.', style: Ex.text(size: 12.5, color: kMuted)),
            ),
          ],
        );
      },
    );
  }
}

/// One resource inside a role: its name and how many actions are on, then (open) a switch for each action.
class _ResourceBlock extends StatelessWidget {
  const _ResourceBlock({
    super.key,
    required this.role,
    required this.roleName,
    required this.res,
    required this.label,
    required this.lines,
    required this.shown,
    required this.total,
    required this.open,
    required this.canAdd,
    required this.canRemove,
    required this.everyone,
    required this.onToggle,
  });
  final String role;
  final String roleName;
  final ResourceDef res;
  final String label;
  final Map<int, _Line> lines;
  final List<ActionDef> shown;
  final int total;
  final bool open;
  final bool canAdd;
  final bool canRemove;
  final bool everyone;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final cat = Catalogue.current!;
    final on = lines.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Item(
          icon: tableIcon(res.table),
          tint: on > 0 ? Tint.ink : Tint.muted,
          title: label,
          meta: on == 0 ? '$total actions, none on' : '$on of $total on${lines.values.any((l) => l.limited) ? ' · limited' : ''}',
          onTap: onToggle,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (open && on > 0 && canRemove) Tip(icon: LucideIcons.eraser, label: 'Clear', size: 16, onPressed: () => _clear(context)),
              Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18, color: kMuted),
            ],
          ),
        ),
        if (open)
          for (final x in shown) _action(context, cat, x),
      ],
    );
  }

  Widget _action(BuildContext context, Catalogue cat, ActionDef x) {
    final line = lines[x.id];
    final on = line != null;
    final words = on && line.limited ? cat.limitWords(line.relation, line.guard, path: line.path) : null;
    final enabled = on ? canRemove : canAdd;
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            toggled: on,
            label: '$label, ${x.label}',
            child: ExcludeSemantics(
              child: SelectableItem(
                id: '${res.id}:${x.id}',
                item: Item(
                  key: ValueKey('act-${res.table}-${x.name}'),
                  icon: x.read ? LucideIcons.eye : LucideIcons.pencil,
                  tint: on ? Tint.teal : Tint.muted,
                  title: x.label,
                  meta: x.read ? 'See only' : null,
                  onTap: enabled ? () => _flip(context, x, line) : null,
                  trailing: ExSwitch(value: on, onChanged: enabled ? (_) => _flip(context, x, line) : null),
                ),
              ),
            ),
          ),
          if (words != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: canAdd ? () => _where(context, x, line!) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFFF6F4EE), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      Icon(guardIcon, size: 16, color: Ex.ink),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(cap(words), style: Ex.text(size: 13, weight: FontWeight.w600)),
                      ),
                      if (canAdd) const Icon(Icons.edit_outlined, size: 16, color: kMuted),
                    ],
                  ),
                ),
              ),
            )
          else if (on && canAdd)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 10, bottom: 4),
                child: TextButton(onPressed: () => _where(context, x, line), child: const Text('Where')),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _flip(BuildContext context, ActionDef x, _Line? line) async {
    final s = School.of(context);
    if (line != null) {
      // off: never take away one's own way to manage roles
      if (refuseLockout(s, role: role, lose: {res.id * 1000 + x.id})) return;
      removePerms(s, role, res, [x], what: 'Change what $roleName allows on ${label.toLowerCase()}');
      tellIfRefused(s.sync, '${x.label} is back on.');
      return;
    }
    // on: the same limits as the lines beside it, so a new line never reaches further than they do
    final same = {for (final l in lines.values) (l.relation, l.path, l.guard)};
    var lim = same.length == 1 ? (relation: same.first.$1, path: same.first.$2, guard: same.first.$3) : (relation: null, path: null, guard: null);
    if (lines.isEmpty && everyone) {
      // a role held by everyone reaches nobody in particular until it has a condition: take the role's own, or ask
      final conds = roleConditions(s.db, role);
      final rels = roleRelationships(s.db, role);
      if (conds.length == 1 && rels.isEmpty) {
        lim = (relation: conds.first, path: null, guard: null);
      } else {
        final picked = await pickLimits(context, res: res, title: 'Where ${x.label.toLowerCase()} applies', prefer: conds.isEmpty && rels.length == 1 ? rels.first : null, button: 'Add');
        if (picked == null || !context.mounted) return;
        lim = picked;
      }
    }
    addPerms(s, role, res, [x], guard: lim.guard, relation: lim.relation, path: lim.path, what: 'Change what $roleName allows on ${label.toLowerCase()}');
    tellIfRefused(s.sync, '${x.label} is off again.');
  }

  Future<void> _where(BuildContext context, ActionDef x, _Line line) async {
    final s = School.of(context);
    final lim = await pickLimits(context, res: res, title: 'Where ${x.label.toLowerCase()} applies', relation: line.relation, path: line.path, guard: line.guard);
    if (lim == null || (lim.relation == line.relation && lim.path == line.path && lim.guard == line.guard) || !context.mounted) return;
    // loosening to "everywhere" can take away nothing; narrowing could, if it is what gives the person role management
    if ((lim.relation != null || lim.path != null || lim.guard != null) && refuseLockout(s, role: role, lose: {res.id * 1000 + x.id})) return;
    addPerms(s, role, res, [x], guard: lim.guard, relation: lim.relation, path: lim.path, what: 'Change where $roleName applies');
    done(lim.relation == null && lim.path == null && lim.guard == null ? 'Now applies wherever the role is held.' : 'Limits changed.', offline: !s.sync.online);
  }

  Future<void> _clear(BuildContext context) async {
    final s = School.of(context);
    if (refuseLockout(s, role: role, lose: {for (final l in lines.values) l.key})) return;
    final ok = await confirm(context, title: 'Clear $label from $roleName?', body: 'Everyone holding the role loses these ${plural(lines.length, 'action')} at once.', yes: 'Clear', danger: true);
    if (!ok) return;
    removePerms(s, role, res, [for (final l in lines.values) res.actionId(l.action)!], what: 'Remove ${label.toLowerCase()} from $roleName');
    done('$label cleared.', offline: !s.sync.online);
  }
}

// ---------- assignments ----------

/// Who holds THIS role (the Assignments tab of its page): people, departments or everyone, where and until when. Those ending soon come
/// first, marked. Give it (the button of the tabs row) and take it away (one, or several at once).
class AssignmentsTab extends StatefulWidget {
  const AssignmentsTab({super.key, required this.role});
  final String role;
  @override
  State<AssignmentsTab> createState() => _AssignmentsTabState();
}

class Holding {
  const Holding(this.role, this.roleName, this.scope, this.object, this.kind, this.holder, this.who, this.expires, this.where);
  final String role;
  final String roleName;
  final int scope;
  final String object;
  final int kind;
  final String holder;
  final String who;
  final int? expires;
  final String where;
}

/// A role ends "soon" when it ends within this many days.
const endingSoonDays = 14;

/// The roles held now, those with an end date first (soonest first), then the rest by role and holder.
List<Holding> assignmentsOf(Db db) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return [
    for (final e in db.select(
      'SELECT re.role, ro.name AS role_name, re.resource, re.object, re.kind, re.holder, re.expires, coalesce(u.name, d.name) AS who FROM relations re '
      'JOIN roles ro ON ro.id = re.role LEFT JOIN users u ON re.kind = 0 AND u.id = re.holder LEFT JOIN departments d ON re.kind = 1 AND d.id = re.holder '
      'WHERE re.expires IS NULL OR re.expires > ? ORDER BY re.expires IS NULL, re.expires, ro.name, who',
      [now],
    ))
      Holding(
        hexOf(e['role']),
        e['role_name'] as String,
        e['resource'] as int,
        hexOf(e['object']),
        e['kind'] as int,
        hexOf(e['holder']),
        e['kind'] == Holder.everyone ? 'Everyone in the school' : (e['who'] as String?) ?? 'Someone',
        e['expires'] as int?,
        e['resource'] == Scope.school ? 'Whole school' : placeName(db, e['resource'] as int, e['object']),
      ),
  ];
}

class _AssignmentsTabState extends State<AssignmentsTab> {
  String _q = '';
  int _shown = pageSize;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canTake = s.access.anywhere('relations', 'revoke');
    final id = 'held-${widget.role}';
    return SchoolWatch<List<Holding>>(
      tables: roleTables,
      query: (db, s) => [
        for (final h in assignmentsOf(db))
          if (h.role == widget.role) h,
      ],
      builder: (context, all) {
        final wide = isWide(context);
        final now = DateTime.now().millisecondsSinceEpoch;
        final q = _q.trim().toLowerCase();
        final search = ExSearchField(
          onChanged: (v) => setState(() {
            _q = v;
            _shown = pageSize;
          }),
          hint: 'Person or department',
        );
        bool soonOf(Holding h) => h.expires != null && h.expires! - now <= endingSoonDays * 86400000;
        String keyOf(Holding h) => '${h.role}-${h.kind}-${h.holder}-${h.scope}-${h.object}';
        final specs = [
          const FilterSpec('holder', 'Held by', [('${Holder.user}', 'People'), ('${Holder.department}', 'Departments'), ('${Holder.everyone}', 'Everyone')]),
          const FilterSpec('ends', 'Ends', [('soon', 'Ends soon'), ('set', 'Has an end date'), ('never', 'No end date')]),
        ];
        List<Holding> rowsFor(FilterState f) => [
          for (final h in all)
            if ((f['holder'] == null || '${h.kind}' == f['holder']) &&
                (f['ends'] == null || (f['ends'] == 'soon' ? soonOf(h) : (f['ends'] == 'set' ? h.expires != null : h.expires == null))) &&
                (q.isEmpty || h.who.toLowerCase().contains(q) || h.where.toLowerCase().contains(q)))
              h,
        ];
        // holdings taken away together are weighed together, so nobody locks themselves out
        final revoked = <(String, int, String, int)>{};
        if (all.isEmpty)
          return const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Note('Nobody holds this role yet.', tint: Tint.muted),
          );
        return ManagedList<Holding>(
          id: id,
          what: 'holdings',
          specs: specs,
          search: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(width: wide ? 420 : double.infinity, child: search),
          ),
          rowsFor: rowsFor,
          keyOf: keyOf,
          actions: [
            if (canTake)
              BulkAction<Holding>(
                icon: LucideIcons.x,
                label: 'Take away',
                danger: true,
                done: 'taken away',
                reason: (h) => losesRoleManagement(s, role: h.role, revoke: (h.role, h.scope, h.object, h.kind)) ? 'it would take away your own access to roles' : null,
                ask: BulkAsk(title: 'Take these roles away?', yes: 'Take away', names: (h) => '${h.roleName} from ${h.kind == Holder.everyone ? 'everyone' : h.who}'),
                run: (h) async {
                  final it = (h.role, h.scope, h.object, h.kind);
                  if (losesRoleManagement(s, role: h.role, revoke: it, revokedToo: revoked)) return 'it would take away your own access to roles';
                  revoked.add(it);
                  revokeRole(
                    s,
                    role: h.role,
                    roleName: h.roleName,
                    scope: h.scope,
                    object: h.object,
                    kind: h.kind,
                    holder: h.holder,
                    holderName: h.kind == Holder.everyone ? 'everyone in the school' : h.who,
                  );
                  return null;
                },
              ),
          ],
          builder: (context, rows, sel) => Group(
            title: plural(rows.length, 'holding'),
            top: 18,
            children: [
              for (final h in rows.take(_shown))
                SelectableItem(
                  id: keyOf(h),
                  item: Item(
                    key: ValueKey('held-${keyOf(h)}'),
                    leading: h.kind == Holder.department || h.kind == Holder.everyone ? null : userFace(h.holder, h.who),
                    icon: switch (h.kind) {
                      Holder.department => Icons.apartment_outlined,
                      Holder.everyone => Icons.groups_outlined,
                      _ => Icons.person_outline,
                    },
                    tint: soonOf(h) ? Tint.amber : (h.kind == Holder.everyone ? Tint.teal : Tint.ink),
                    title: h.who,
                    tag: soonOf(h) ? 'Ends soon' : null,
                    tagTint: Tint.amber,
                    meta: '${h.where} · ${h.expires == null ? 'no end date' : 'until ${date(h.expires)}'}${h.kind == Holder.department ? ' · everyone in it' : ''}',
                    trailing: canTake
                        ? Tip(
                            icon: LucideIcons.x,
                            label: 'Remove',
                            hint: 'Take ${h.roleName} away from ${h.who}',
                            size: 16,
                            danger: true,
                            onPressed: () => takeRole(
                              context,
                              role: h.role,
                              roleName: h.roleName,
                              scope: h.scope,
                              object: h.object,
                              kind: h.kind,
                              holder: h.holder,
                              holderName: h.kind == Holder.everyone ? 'everyone in the school' : h.who,
                            ),
                          )
                        : null,
                  ),
                ),
              if (rows.length > _shown) ShowMore(shown: _shown, onPressed: () => setState(() => _shown += pageSize)),
            ],
          ),
        );
      },
    );
  }
}

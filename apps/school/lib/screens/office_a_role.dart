// One role, following the roles and access rule (requirements section 9):
// - only the resources that have access set are listed;
// - a + icon button at the top adds a resource (then its actions);
// - each listed resource has its own + to add actions, each with an optional "only where"
//   condition and an optional row guard (catalogue.guards: own record, what they recorded,
//   colleagues). The condition is a ready-made one (catalogue.conditions: guardian of the student,
//   teaches the class, class teacher, department head, a teacher here, on the staff) or one built
//   in words, "only where I am [guardian] of a [student]" (permissions.path, see
//   office_a_where.dart); the limits are shown under the resource and can be changed or removed;
// - every action is its icon (ActionBadge) with its name as the tooltip; tapping one changes its
//   limits or removes it.
// Also who holds it (people, departments or everyone in the school; where, until; remove), give
// this role, edit, copy, turn off/on, delete. Nothing is locked: defaults are edited like any other
// role. The one safeguard: you cannot take role management away from yourself (owners keep it).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/switch_row.dart';
import 'office_a_common.dart';
import 'office_a_grant.dart';
import 'office_a_where.dart';
import 'office_roles.dart';

void openRole(BuildContext context, String id) => go(context, RolePage(id: id));

/// New, empty role; opens it.
Future<void> createRole(BuildContext context) async {
  final s = School.of(context);
  final id = newId();
  var name = '';
  final ok = await openForm(
    context,
    title: 'New role',
    intro: 'It starts with nothing allowed. Add what it may do with the + buttons. To start from another role, open it and copy it.',
    submit: 'Create',
    fields: const [
      FieldSpec('name', 'Name', required: true, max: 80),
      FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500),
    ],
    onSubmit: (v) async {
      name = v.text('name')!;
      s.sync.act(
        'roles',
        'create',
        RolesCreate(id: id, name: name, description: v.text('description')),
        what: 'Create the role $name',
        local: (l) => l.put('roles', {
          'id': id,
          'name': name,
          'description': v.text('description'),
          'locked': 0,
          'enabled': 1,
          'source': 0,
          'created': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    },
  );
  if (!ok || !context.mounted) return;
  done('$name created.', offline: !s.sync.online);
  openRole(context, hexOf(id));
}

class _Perm {
  const _Perm(this.action, this.guard, this.relation, this.path);
  final ActionDef action;

  /// Row guard (0 own record, 4 author, 9 colleague).
  final int? guard;

  /// "Only where" condition (a relation id from catalogue.conditions).
  final int? relation;

  /// Open "only where" condition, "route@relationship".
  final String? path;

  bool get limited => guard != null || relation != null || path != null;
}

class RolePage extends StatelessWidget {
  const RolePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final cat = Catalogue.current!;
    final rid = bytesOf(id);
    return SchoolWatch(
      tables: roleTables,
      query: (db, s) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final role = db.first('SELECT r.*, p.name AS parent_name FROM roles r LEFT JOIN roles p ON p.id = r.parent WHERE r.id = ?', [rid]);
        final perms = <int, List<_Perm>>{};
        for (final p in db.select('SELECT resource, action, guard, relation, path FROM permissions WHERE role = ? ORDER BY resource, action', [rid])) {
          final a = cat.id(p['resource'] as int)?.actionId(p['action'] as int);
          if (a != null) perms.putIfAbsent(p['resource'] as int, () => []).add(_Perm(a, p['guard'] as int?, p['relation'] as int?, p['path'] as String?));
        }
        return (
          role: role,
          perms: perms,
          kind: roleKind(db, id, role?['parent_name'] as String?),
          everyone: heldByEveryone(db, id),
          holders: db.select(
            'SELECT re.*, coalesce(u.name, d.name) AS who FROM relations re LEFT JOIN users u ON re.kind = 0 AND u.id = re.holder '
            'LEFT JOIN departments d ON re.kind = 1 AND d.id = re.holder WHERE re.role = ? AND (re.expires IS NULL OR re.expires > ?) ORDER BY who',
            [rid, now],
          ),
          waitingPerms: waitingIds(db, 'permissions').contains(id),
          waitingRelations: waitingIds(db, 'relations').contains(id),
        );
      },
      builder: (context, d) {
        final r = d.role;
        if (r == null) {
          return const DrillPage(
            title: 'Role',
            children: [Note('This role was deleted.', tint: Tint.muted)],
          );
        }
        final name = r['name'] as String;
        final on = r['enabled'] == 1;
        final wide = isWide(context);
        final a = s.access;
        final canAdd = a.anywhere('permissions', 'add');
        final canRemove = a.anywhere('permissions', 'remove');
        final canGive = a.anywhere('relations', 'assign') && on && giveableRoles(s).any((x) => x.$1 == id);

        final resources = <Widget>[
          for (final e in d.perms.entries)
            if (cat.id(e.key) != null) _ResourceBlock(role: id, roleName: name, res: cat.id(e.key)!, perms: e.value, canAdd: canAdd, canRemove: canRemove),
        ];
        final allows = Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const GroupTitle('What this role can do'),
                    const SizedBox(width: 6),
                    Text(
                      '${resources.length}',
                      style: Ex.text(size: 12, weight: FontWeight.w600, color: Ex.faint),
                    ),
                    const Spacer(),
                    if (d.waitingPerms)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: Pill('Waiting to sync', tint: Tint.amber),
                      ),
                    if (canAdd) PlusButton(tooltip: 'Add a resource', onPressed: () => _addResource(context, d.perms.keys.toSet())),
                  ],
                ),
              ),
              CardList(
                resources.isEmpty
                    ? [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(canAdd ? 'Nothing allowed yet. Use + to add a resource.' : 'Nothing allowed yet.', style: Ex.text(size: 14, color: kMuted)),
                        ),
                      ]
                    : resources,
              ),
              if (resources.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Hover or long-press an action to see its name. ${canAdd ? 'Tap it to change where it applies, or remove it. ' : ''}A small shield marks an action that applies only where a condition holds.',
                    style: Ex.text(size: 12.5, color: kMuted),
                  ),
                ),
            ],
          ),
        );

        final holders = Group(
          title: 'Who holds it',
          count: d.holders.length,
          empty: 'Nobody holds it yet.',
          trailing: canGive
              ? PlusButton(
                  tooltip: 'Give this role',
                  onPressed: () => go(context, GrantPage(role: id)),
                )
              : null,
          children: [
            for (final h in d.holders)
              Item(
                icon: switch (h['kind']) {
                  Holder.department => Icons.apartment_outlined,
                  Holder.everyone => Icons.groups_outlined,
                  _ => Icons.person_outline,
                },
                tint: h['expires'] == null ? (h['kind'] == Holder.everyone ? Tint.teal : Tint.ink) : Tint.amber,
                title: h['kind'] == Holder.everyone ? 'Everyone in the school' : (h['who'] as String?) ?? 'Someone',
                waiting: d.waitingRelations,
                meta:
                    '${switch (h['kind']) {
                      Holder.department => 'Everyone in the department · ',
                      Holder.everyone => 'Reaches people through its conditions · ',
                      _ => '',
                    }}${placeName(s.db, h['resource'] as int, h['object'])} · ${h['expires'] == null ? 'no end date' : 'until ${date(h['expires'] as int)}'}',
                trailing: !a.anywhere('relations', 'revoke')
                    ? null
                    : Tip(
                        icon: LucideIcons.x,
                        label: 'Take this role away',
                        size: 16,
                        danger: true,
                        onPressed: () => takeRole(
                          context,
                          role: id,
                          roleName: name,
                          scope: h['resource'] as int,
                          object: hexOf(h['object']),
                          kind: h['kind'] as int,
                          holder: hexOf(h['holder']),
                          holderName: h['kind'] == Holder.everyone ? 'everyone in the school' : (h['who'] as String?) ?? 'this holder',
                        ),
                      ),
              ),
          ],
        );

        final desc = (r['description'] as String?) ?? '';
        final people = d.holders.where((h) => h['kind'] == 0).length;
        return DetailPage(
          kind: 'Role',
          hero: DetailHero(
            leading: Container(
              width: wide ? 56 : 72,
              height: wide ? 56 : 72,
              decoration: BoxDecoration(color: on ? Tint.teal.bg : const Color(0xFFEEF0F6), shape: BoxShape.circle),
              child: Icon(Icons.key_outlined, size: wide ? 24 : 30, color: on ? Tint.teal.fg : kMuted),
            ),
            title: name,
            subtitle: d.everyone ? '${d.kind} · held by everyone in the school' : d.kind,
            lines: [if (desc.isNotEmpty) Text(desc)],
            chips: [if (!on) const Pill('Off', tint: Tint.amber)],
            closeRoom: false,
          ),
          attention: [
            if (!on) (text: 'This role is off: holders keep it but it allows nothing until it is turned on', tone: Tone.wait),
            if (d.waitingPerms) (text: 'Changes to what it allows are waiting to sync', tone: Tone.wait),
          ],
          actions: [
            if (canGive)
              Tip(
                icon: Icons.person_add_alt,
                label: 'Give',
                primary: true,
                onPressed: () => go(context, GrantPage(role: id)),
              ),
            if (a.anywhere('roles', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(context, r)),
            if (a.anywhere('roles', 'clone')) Tip(icon: Icons.copy_outlined, label: 'Copy', onPressed: () => _clone(context, name, d.perms)),
            if (a.anywhere('roles', 'delete'))
              Tip(icon: Icons.delete_outline, label: 'Delete', danger: true, onPressed: () => _delete(context, name, d.everyone ? -1 : d.holders.length)),
          ],
          facts: [KeyFact('Held by', d.everyone ? 'Everyone' : plural(people, 'person'), onTap: null), KeyFact('Resources', '${resources.length}')],
          details: [
            ('Kind', d.kind),
            if (r['parent_name'] != null) ('Copied from', r['parent_name'] as String),
            ('State', on ? 'On' : 'Off'),
            if (r['created'] != null) ('Created', date(r['created'] as int?)),
          ],
          children: [
            if (a.anywhere('roles', 'enable'))
              Group(
                title: 'State',
                top: 0,
                children: [
                  SwitchRow(
                    icon: Icons.key_outlined,
                    title: 'Role is on',
                    meta: on ? 'Holders get what it allows.' : 'Off. Holders keep it, but it allows nothing.',
                    value: on,
                    onChanged: (v) => _toggle(context, name, !v),
                  ),
                ],
              ),
            allows,
            holders,
          ],
        );
      },
    );
  }

  // ---------- permissions ----------

  Future<void> _addResource(BuildContext context, Set<int> have) async {
    final s = School.of(context);
    final cat = Catalogue.current!;
    final left = [
      for (final r in cat.resources)
        if (!have.contains(r.id) && givable(s, r).isNotEmpty) r,
    ]..sort((a, b) => resourceLabel(a.table).compareTo(resourceLabel(b.table)));
    if (left.isEmpty) return toast('Nothing left to add.');
    final res = await openSheet<ResourceDef>(
      context,
      title: 'Add a resource',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in left) Item(icon: tableIcon(r.table), title: resourceLabel(r.table), meta: plural(givable(s, r).length, 'action'), onTap: () => Navigator.of(c).pop(r)),
        ],
      ),
    );
    if (res == null || !context.mounted) return;
    final chosen = await pickActions(context, title: resourceLabel(res.table), res: res, actions: givable(s, res));
    if (chosen == null || chosen.isEmpty || !context.mounted) return;
    // A role held by everyone keeps its condition by default, so a new line does not reach everyone:
    // the same ready-made condition, or the same relationship by its nearest way from this resource.
    final conds = roleConditions(s.db, id);
    final rels = roleRelationships(s.db, id);
    final lim = await pickLimits(
      context,
      res: res,
      title: 'Where ${resourceLabel(res.table).toLowerCase()} applies',
      relation: conds.length == 1 && rels.isEmpty ? conds.first : null,
      prefer: conds.isEmpty && rels.length == 1 ? rels.first : null,
      button: 'Add',
    );
    if (lim == null) return;
    addPerms(s, id, res, chosen, guard: lim.guard, relation: lim.relation, path: lim.path, what: 'Allow ${resourceLabel(res.table).toLowerCase()} in this role');
    done('${resourceLabel(res.table)} added.', offline: !s.sync.online);
  }

  Future<void> _edit(BuildContext context, Map<String, Object?> r) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Edit role',
      submit: 'Save',
      fields: [
        FieldSpec('name', 'Name', required: true, max: 80, value: r['name'] as String),
        FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500, value: (r['description'] as String?) ?? ''),
      ],
      onSubmit: (v) async {
        s.sync.act(
          'roles',
          'edit',
          RolesEdit(id: bytesOf(id), name: v.text('name'), description: v.text('description')),
          what: 'Edit the role ${r['name']}',
          local: (l) => l.put('roles', {'id': bytesOf(id), 'name': v.text('name'), 'description': v.text('description')}),
        );
        done('Role saved.', offline: !s.sync.online);
      },
    );
  }

  Future<void> _clone(BuildContext context, String name, Map<int, List<_Perm>> perms) async {
    final s = School.of(context);
    final copy = newId();
    var ok = false;
    await openForm(
      context,
      title: 'Copy $name',
      intro: 'The copy allows the same things and nobody holds it yet. Change it as you like.',
      submit: 'Copy',
      fields: [FieldSpec('name', 'Name of the copy', required: true, max: 80, value: '$name (copy)')],
      onSubmit: (v) async {
        final now = DateTime.now().millisecondsSinceEpoch;
        s.sync.act(
          'roles',
          'clone',
          RolesClone(id: copy, source: bytesOf(id), name: v.text('name')),
          what: 'Copy the role $name',
          local: (l) {
            l.put('roles', {'id': copy, 'name': v.text('name'), 'locked': 0, 'enabled': 1, 'source': 0, 'parent': bytesOf(id), 'created': now});
            perms.forEach((res, list) {
              for (final p in list) {
                l.put('permissions', {
                  'role': copy,
                  'resource': res,
                  'action': p.action.id,
                  'guard': p.guard,
                  'anchor': _anchor(p.relation),
                  'relation': p.relation,
                  'path': p.path,
                  'created': now,
                });
              }
            });
          },
        );
        ok = true;
      },
    );
    if (!ok || !context.mounted) return;
    done('Copy made.', offline: !s.sync.online);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => School(
          ctx: s,
          child: RolePage(id: hexOf(copy)),
        ),
      ),
    );
  }

  Future<void> _toggle(BuildContext context, String name, bool on) async {
    final s = School.of(context);
    if (on && refuseLockout(s, role: id, gone: true)) return;
    // only turning it off asks: that is what takes things away
    if (on && !await confirm(context, title: 'Turn $name off?', body: 'Everyone holding it loses what it allows at once, until you turn it on again. Who holds it is kept.', yes: 'Disable', danger: true)) return;
    s.sync.act(
      'roles',
      'enable',
      RolesEnable(id: bytesOf(id), enabled: !on),
      what: '${on ? 'Turn off' : 'Turn on'} the role $name',
      local: (l) => l.put('roles', {'id': bytesOf(id), 'enabled': on ? 0 : 1}),
    );
    tellIfRefused(s.sync, 'The school did not allow that. $name is ${on ? 'on' : 'off'} again.');
    done('$name is ${on ? 'off' : 'on'}.', offline: !s.sync.online);
  }

  Future<void> _delete(BuildContext context, String name, int holders) async {
    final s = School.of(context);
    if (refuseLockout(s, role: id, gone: true)) return;
    final ok = await confirm(
      context,
      title: 'Delete $name?',
      body:
          '${holders < 0
              ? 'Everyone in the school loses what it allows at once.'
              : holders == 0
              ? 'Nobody holds it.'
              : '${people(holders)} lose it at once.'} This cannot be undone. To stop it for a while, turn it off instead.',
      yes: 'Delete',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final rid = bytesOf(id);
    s.sync.act(
      'roles',
      'delete',
      RolesDelete(id: rid),
      what: 'Delete the role $name',
      local: (l) {
        for (final p in s.db.select('SELECT resource, action FROM permissions WHERE role = ?', [rid])) {
          l.remove('permissions', {'role': rid, 'resource': p['resource'], 'action': p['action']});
        }
        for (final h in s.db.select('SELECT resource, object, kind, holder FROM relations WHERE role = ?', [rid])) {
          l.remove('relations', {'role': rid, 'resource': h['resource'], 'object': h['object'], 'kind': h['kind'], 'holder': h['holder']});
        }
        l.remove('roles', {'id': rid});
      },
    );
    done('$name deleted.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

/// The scope a condition is about (permissions.anchor); the school fills it in too.
int? _anchor(int? relation) => relation == null ? null : Catalogue.current?.conditions[relation]?.anchor;

/// Actions of `res` this user may put in a role: you can only give what you hold over the whole school.
List<ActionDef> givable(SchoolCtx s, ResourceDef res) => [
  for (final a in res.actions)
    if (a.kind != 'local' && (s.access.owner || s.access.grants.any((g) => g.resource == res.id && g.action == a.id && g.scope == Scope.school))) a,
];

/// Puts actions on a role (or changes their limits), one permissions.add each. `relation` (a
/// ready-made condition) or `path` (an open one, "route@relationship") is the "only where"
/// condition, never both; `guard` the row guard.
void addPerms(SchoolCtx s, String role, ResourceDef res, Iterable<ActionDef> actions, {int? guard, int? relation, String? path, required String what}) {
  if (path != null) relation = null;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final a in actions) {
    s.sync.act(
      'permissions',
      'add',
      PermissionsAdd(
        role: bytesOf(role),
        resource: Int64(res.id),
        action: Int64(a.id),
        guard: guard == null ? null : Int64(guard),
        relation: relation == null ? null : Int64(relation),
        path: path,
      ),
      what: '$what (${a.label.toLowerCase()})',
      local: (l) => l.put('permissions', {
        'role': bytesOf(role),
        'resource': res.id,
        'action': a.id,
        'guard': guard,
        'anchor': _anchor(relation),
        'relation': relation,
        'path': path,
        'created': now,
      }),
    );
  }
}

void removePerms(SchoolCtx s, String role, ResourceDef res, Iterable<ActionDef> actions, {required String what}) {
  for (final a in actions) {
    s.sync.act(
      'permissions',
      'remove',
      PermissionsRemove(role: bytesOf(role), resource: Int64(res.id), action: Int64(a.id)),
      what: '$what (${a.label.toLowerCase()})',
      local: (l) => l.remove('permissions', {'role': bytesOf(role), 'resource': res.id, 'action': a.id}),
    );
  }
}

/// A sheet of actions (icon and name) to tick; answers the ticked ones.
Future<List<ActionDef>?> pickActions(
  BuildContext context, {
  required String title,
  required ResourceDef res,
  required List<ActionDef> actions,
  String button = 'Next',
  Set<int> start = const {},
}) {
  final chosen = <int>{...start};
  return openSheet<List<ActionDef>>(
    context,
    title: title,
    action: button,
    onAction: (c) async => [
      for (final a in actions)
        if (chosen.contains(a.id)) a,
    ],
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => set(() {
                final all = chosen.length == actions.length;
                chosen.clear();
                if (!all) chosen.addAll(actions.map((a) => a.id));
              }),
              child: Text(chosen.length == actions.length ? 'Clear' : 'All'),
            ),
          ),
          for (final a in actions)
            CheckboxListTile(
              value: chosen.contains(a.id),
              onChanged: (v) => set(() => v == true ? chosen.add(a.id) : chosen.remove(a.id)),
              secondary: ActionBadge(action: actionKey(a), resource: res.table, on: chosen.contains(a.id), tooltip: a.label, size: 32),
              title: Text(a.label, style: Ex.text(size: 14.5)),
              subtitle: a.read ? Text('See only', style: Ex.text(size: 12.5, color: kMuted)) : null,
              contentPadding: EdgeInsets.zero,
            ),
        ],
      ),
    ),
  );
}

/// One resource in a role: icon and name, its actions as icons, their limits in words; + adds
/// actions (with their limits), the bin removes the resource.
class _ResourceBlock extends StatelessWidget {
  const _ResourceBlock({required this.role, required this.roleName, required this.res, required this.perms, required this.canAdd, required this.canRemove});
  final String role;
  final String roleName;
  final ResourceDef res;
  final List<_Perm> perms;
  final bool canAdd;
  final bool canRemove;

  @override
  Widget build(BuildContext context) {
    final cat = Catalogue.current!;
    final limits = <(int?, String?, int?), List<_Perm>>{};
    for (final p in perms) {
      if (p.limited) limits.putIfAbsent((p.relation, p.path, p.guard), () => []).add(p);
    }
    final label = resourceLabel(res.table);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: Tint.ink.bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(tableIcon(res.table), size: 18, color: Tint.ink.fg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                    Text('${perms.length} of ${res.actions.length} actions${limits.isEmpty ? '' : ' · limited'}', style: Ex.text(size: 12.5, color: kMuted)),
                  ],
                ),
              ),
              if (canAdd) PlusButton(tooltip: 'Add actions to $label', onPressed: () => _plus(context)),
              if (canRemove)
                IconButton(
                  tooltip: 'Remove $label from this role',
                  icon: const Icon(Icons.delete_outline, size: 19, color: kMuted),
                  onPressed: () => _removeAll(context),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in perms)
                ActionBadge(
                  action: actionKey(p.action),
                  resource: res.table,
                  guarded: p.limited,
                  tooltip: '${p.action.label}${p.limited ? ' · ${cat.limitWords(p.relation, p.guard, path: p.path)}' : ''}',
                  onTap: canAdd || canRemove ? () => _tapAction(context, p) : null,
                ),
            ],
          ),
          for (final l in limits.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: canAdd ? () => _editLimits(context, l.key.$1, l.key.$2, l.key.$3, l.value) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFFF6F4EE), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(guardIcon, size: 16, color: Ex.ink),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: cap(cat.limitWords(l.key.$1, l.key.$3, path: l.key.$2) ?? ''),
                                style: Ex.text(size: 13, weight: FontWeight.w600),
                              ),
                              TextSpan(
                                text: '\nFor ${l.value.map((p) => p.action.label.toLowerCase()).join(', ')}',
                                style: Ex.text(size: 12.5, color: kMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (canAdd) const Icon(Icons.edit_outlined, size: 16, color: kMuted),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  int _key(ActionDef a) => res.id * 1000 + a.id;

  /// Would changing these lines to `lim` (or removing them, `lim` null) lock the user out of roles?
  bool _locks(SchoolCtx s, Iterable<_Perm> list, [Limits? lim]) {
    if (lim != null && lim.relation == null && lim.path == null && lim.guard == null) return false;
    return refuseLockout(s, role: role, lose: {for (final p in list) _key(p.action)});
  }

  Future<void> _plus(BuildContext context) async {
    final s = School.of(context);
    final have = {for (final p in perms) p.action.id};
    final missing = [
      for (final a in givable(s, res))
        if (!have.contains(a.id)) a,
    ];
    final label = resourceLabel(res.table).toLowerCase();
    if (missing.isEmpty) return toast('Every action on $label you can give is already in this role. Tap an action to change where it applies.');
    final chosen = await pickActions(context, title: 'Add to $label', res: res, actions: missing);
    if (chosen == null || chosen.isEmpty || !context.mounted) return;
    // New lines start with the condition the resource's lines already share.
    final conds = {for (final p in perms) (p.relation, p.path)};
    final one = conds.length == 1 ? conds.first : null;
    final lim = await pickLimits(context, res: res, title: 'Where ${plural(chosen.length, 'action')} apply', relation: one?.$1, path: one?.$2, button: 'Add');
    if (lim == null) return;
    addPerms(s, role, res, chosen, guard: lim.guard, relation: lim.relation, path: lim.path, what: 'Change what $roleName allows on $label');
    done('${plural(chosen.length, 'action')} added.', offline: !s.sync.online);
  }

  Future<void> _tapAction(BuildContext context, _Perm p) async {
    final s = School.of(context);
    final cat = Catalogue.current!;
    final pick = await pickOne<int>(
      context,
      title: '${p.action.label} · ${cat.limitWords(p.relation, p.guard, path: p.path) ?? 'wherever the role is held'}',
      options: [
        if (canAdd) (-3, 'Change where it applies', 'An "only where" condition and which records'),
        if (canRemove) (-2, 'Remove this action', 'Holders can no longer ${p.action.label.toLowerCase()}'),
      ],
    );
    if (pick == null || !context.mounted) return;
    if (pick == -2) {
      if (_locks(s, [p])) return;
      removePerms(s, role, res, [p.action], what: 'Change what $roleName allows on ${resourceLabel(res.table).toLowerCase()}');
      done('${p.action.label} removed.', offline: !s.sync.online);
      return;
    }
    await _editLimits(context, p.relation, p.path, p.guard, [p]);
  }

  Future<void> _editLimits(BuildContext context, int? relation, String? path, int? guard, List<_Perm> list) async {
    final s = School.of(context);
    final lim = await pickLimits(
      context,
      res: res,
      title: 'Where ${list.map((p) => p.action.label.toLowerCase()).join(', ')} applies',
      relation: relation,
      path: path,
      guard: guard,
    );
    if (lim == null || (lim.relation == relation && lim.path == path && lim.guard == guard) || !context.mounted) return;
    if (_locks(s, list, lim)) return;
    addPerms(s, role, res, [for (final p in list) p.action], guard: lim.guard, relation: lim.relation, path: lim.path, what: 'Change where $roleName applies');
    done(lim.relation == null && lim.path == null && lim.guard == null ? 'Now applies wherever the role is held.' : 'Limits changed.', offline: !s.sync.online);
  }

  Future<void> _removeAll(BuildContext context) async {
    final s = School.of(context);
    final label = resourceLabel(res.table);
    if (_locks(s, perms)) return;
    final ok = await confirm(
      context,
      title: 'Remove $label from $roleName?',
      body: 'Everyone holding the role loses these ${plural(perms.length, 'action')} at once.',
      yes: 'Remove',
      danger: true,
    );
    if (!ok) return;
    removePerms(s, role, res, [for (final p in perms) p.action], what: 'Remove ${label.toLowerCase()} from $roleName');
    done('$label removed.', offline: !s.sync.online);
  }
}

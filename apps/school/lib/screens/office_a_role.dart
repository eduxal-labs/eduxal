// One role, following the roles and access rule (requirements section 9):
// - only the resources that have access set are listed;
// - a + icon button at the top adds a resource (then its actions);
// - each listed resource has its own + to add actions or a relation guard (the ReBAC condition,
//   e.g. "only children they are a guardian of"); guards are shown under the resource and can be
//   changed or removed;
// - every action is its icon (ActionBadge) with its name as the tooltip; tapping one changes its
//   guard or removes it.
// Also who holds it (where, until; remove), give this role, edit, copy, turn off/on, delete.
// Nothing is locked: defaults are edited like any other role.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_common.dart';
import 'office_a_grant.dart';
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
    submit: 'Create role',
    fields: const [FieldSpec('name', 'Name', required: true, max: 80), FieldSpec('description', 'What it is for', type: FieldType.textarea, max: 500)],
    onSubmit: (v) async {
      name = v.text('name')!;
      s.sync.act(
        'roles',
        'create',
        RolesCreate(id: id, name: name, description: v.text('description')),
        what: 'Create the role $name',
        local: (l) => l.put('roles', {'id': id, 'name': name, 'description': v.text('description'), 'locked': 0, 'enabled': 1, 'source': 0, 'created': DateTime.now().millisecondsSinceEpoch}),
      );
    },
  );
  if (!ok || !context.mounted) return;
  done('$name created.', offline: !s.sync.online);
  openRole(context, hexOf(id));
}

class _Perm {
  const _Perm(this.action, this.guard);
  final ActionDef action;
  final int? guard;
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
        for (final p in db.select('SELECT resource, action, guard FROM permissions WHERE role = ? ORDER BY resource, action', [rid])) {
          final a = cat.id(p['resource'] as int)?.actionId(p['action'] as int);
          if (a != null) perms.putIfAbsent(p['resource'] as int, () => []).add(_Perm(a, p['guard'] as int?));
        }
        return (
          role: role,
          perms: perms,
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
        if (r == null) return const DrillPage(title: 'Role', children: [Note('This role was deleted.', tint: Tint.muted)]);
        final name = r['name'] as String;
        final on = r['enabled'] == 1;
        final source = (r['source'] as int?) ?? 0;
        final wide = isWide(context);
        final a = s.access;
        final canAdd = a.anywhere('permissions', 'add');
        final canRemove = a.anywhere('permissions', 'remove');
        final canGive = a.anywhere('relations', 'assign') && source == Source.manual && on && giveableRoles(s).any((x) => x.$1 == id);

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
                    const Expanded(child: GroupTitle('What this role can do')),
                    if (d.waitingPerms) const Padding(padding: EdgeInsets.only(right: 8), child: Pill('Waiting to sync', tint: Tint.amber)),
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
                    'Hover or long-press an action to see its name. ${canAdd ? 'Tap it to limit or remove it. ' : ''}A small shield marks an action limited by a relation.',
                    style: Ex.text(size: 12.5, color: kMuted),
                  ),
                ),
            ],
          ),
        );

        final holders = Group(
          title: 'Who holds it',
          top: wide ? 0 : 22,
          empty: switch (source) {
            Source.allocations => 'Everyone who teaches a subject holds it, on the classes and subjects they teach (${people(roleHolders(s.db, id, source))}).',
            Source.guardians => 'Every guardian holds it, for their own children (${people(roleHolders(s.db, id, source))}).',
            Source.heads => 'Every head of department holds it, on their department (${people(roleHolders(s.db, id, source))}).',
            _ => 'Nobody holds it yet.',
          },
          trailing: canGive ? PlusButton(tooltip: 'Give this role', onPressed: () => go(context, GrantPage(role: id))) : null,
          children: [
            for (final h in d.holders)
              Item(
                icon: h['kind'] == 1 ? Icons.apartment_outlined : Icons.person_outline,
                tint: h['expires'] == null ? Tint.ink : Tint.amber,
                title: (h['who'] as String?) ?? 'Someone',
                waiting: d.waitingRelations,
                meta: '${h['kind'] == 1 ? 'Everyone in the department · ' : ''}${placeName(s.db, h['resource'] as int, h['object'])} · ${h['expires'] == null ? 'no end date' : 'until ${date(h['expires'] as int)}'}',
                action: a.anywhere('relations', 'revoke') ? 'Remove' : null,
                onAction: () => takeRole(
                  context,
                  role: id,
                  roleName: name,
                  scope: h['resource'] as int,
                  object: hexOf(h['object']),
                  kind: h['kind'] as int,
                  holder: hexOf(h['holder']),
                  holderName: (h['who'] as String?) ?? 'this holder',
                ),
              ),
          ],
        );

        final tools = <Widget>[
          if (a.anywhere('roles', 'edit')) IconButton(tooltip: 'Edit name and description', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, r)),
          if (a.anywhere('roles', 'clone')) IconButton(tooltip: 'Copy this role', icon: const Icon(Icons.copy_outlined), onPressed: () => _clone(context, name, d.perms)),
          if (a.anywhere('roles', 'enable'))
            IconButton(tooltip: on ? 'Turn this role off' : 'Turn this role on', icon: Icon(on ? Icons.toggle_on_outlined : Icons.toggle_off_outlined), onPressed: () => _toggle(context, name, on)),
          if (a.anywhere('roles', 'delete')) IconButton(tooltip: 'Delete this role', icon: const Icon(Icons.delete_outline, color: Ex.redInk), onPressed: () => _delete(context, name, d.holders.length)),
        ];
        final desc = (r['description'] as String?) ?? '';
        return DrillPage(
          title: name,
          subtitle: '${roleKind(source, r['parent_name'] as String?)} · ${on ? 'On' : 'Off'}',
          action: canGive ? 'Give this role' : null,
          onAction: () => go(context, GrantPage(role: id)),
          actions: tools,
          rail: wide ? narrow([holders]) : const [],
          children: [
            if (desc.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(desc, style: Ex.text(size: 14.5, color: kBody))),
            if (!on) ...[const SizedBox(height: 12), const Note('This role is off. Holders keep it but it allows nothing until you turn it on.', tint: Tint.amber, icon: Icons.toggle_off_outlined)],
            allows,
            if (!wide) holders,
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
          for (final r in left)
            Item(
              icon: tableIcon(r.table),
              title: resourceLabel(r.table),
              meta: plural(givable(s, r).length, 'action'),
              onTap: () => Navigator.of(c).pop(r),
            ),
        ],
      ),
    );
    if (res == null || !context.mounted) return;
    final chosen = await pickActions(context, title: resourceLabel(res.table), res: res, actions: givable(s, res));
    if (chosen == null || chosen.isEmpty) return;
    addPerms(s, id, res, chosen, null, what: 'Allow ${resourceLabel(res.table).toLowerCase()} in this role');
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
      submit: 'Copy role',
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
                l.put('permissions', {'role': copy, 'resource': res, 'action': p.action.id, 'guard': p.guard, 'created': now});
              }
            });
          },
        );
        ok = true;
      },
    );
    if (!ok || !context.mounted) return;
    done('Copy made.', offline: !s.sync.online);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => School(ctx: s, child: RolePage(id: hexOf(copy)))));
  }

  Future<void> _toggle(BuildContext context, String name, bool on) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: on ? 'Turn $name off?' : 'Turn $name on?',
      body: on ? 'Everyone holding it loses what it allows at once, until you turn it on again. Who holds it is kept.' : 'Everyone holding it gets what it allows at once.',
      yes: on ? 'Turn off' : 'Turn on',
      danger: on,
    );
    if (!ok) return;
    s.sync.act('roles', 'enable', RolesEnable(id: bytesOf(id), enabled: !on), what: '${on ? 'Turn off' : 'Turn on'} the role $name', local: (l) => l.put('roles', {'id': bytesOf(id), 'enabled': on ? 0 : 1}));
    done('$name is ${on ? 'off' : 'on'}.', offline: !s.sync.online);
  }

  Future<void> _delete(BuildContext context, String name, int holders) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Delete $name?',
      body: '${holders == 0 ? 'Nobody holds it.' : '${people(holders)} lose it at once.'} This cannot be undone. To stop it for a while, turn it off instead.',
      yes: 'Delete role',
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

/// Actions of `res` this user may put in a role: you can only give what you hold.
List<ActionDef> givable(SchoolCtx s, ResourceDef res) => [
  for (final a in res.actions)
    if (a.kind != 'local' && (s.access.owner || s.access.grants.any((g) => g.resource == res.id && g.action == a.id))) a,
];

/// Adds (or re-guards) actions on a role, one permissions.add each.
void addPerms(SchoolCtx s, String role, ResourceDef res, Iterable<ActionDef> actions, int? guard, {required String what}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final a in actions) {
    s.sync.act(
      'permissions',
      'add',
      PermissionsAdd(role: bytesOf(role), resource: Int64(res.id), action: Int64(a.id), guard: guard == null ? null : Int64(guard)),
      what: '$what (${a.label.toLowerCase()})',
      local: (l) => l.put('permissions', {'role': bytesOf(role), 'resource': res.id, 'action': a.id, 'guard': guard, 'created': now}),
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
Future<List<ActionDef>?> pickActions(BuildContext context, {required String title, required ResourceDef res, required List<ActionDef> actions, String button = 'Add', Set<int> start = const {}}) {
  final chosen = <int>{...start};
  return openSheet<List<ActionDef>>(
    context,
    title: title,
    action: button,
    onAction: (c) async => [for (final a in actions) if (chosen.contains(a.id)) a],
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
              child: Text(chosen.length == actions.length ? 'Clear all' : 'Select all'),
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

/// Picks a relation guard from the catalogue; -1 = no guard (whole place).
Future<int?> pickGuard(BuildContext context, {required String title, int? current, bool allowNone = true}) {
  final cat = Catalogue.current!;
  return pickOne<int>(
    context,
    title: title,
    options: [
      if (allowNone && current != null) (-1, 'No limit', 'Wherever the role is held'),
      for (final e in cat.relations.entries)
        if (e.key != current) (e.key, 'Only: ${e.value}', null),
    ],
  );
}

/// One resource in a role: icon and name, its actions as icons, its guards in words; + adds
/// actions or a guard, the bin removes the resource.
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
    final guards = <int, List<_Perm>>{};
    for (final p in perms) {
      if (p.guard != null) guards.putIfAbsent(p.guard!, () => []).add(p);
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
                    Text('${perms.length} of ${res.actions.length} actions${guards.isEmpty ? '' : ' · limited'}', style: Ex.text(size: 12.5, color: kMuted)),
                  ],
                ),
              ),
              if (canAdd) PlusButton(tooltip: 'Add an action or a relation guard to $label', onPressed: () => _plus(context)),
              if (canRemove)
                IconButton(tooltip: 'Remove $label from this role', icon: const Icon(Icons.delete_outline, size: 19, color: kMuted), onPressed: () => _removeAll(context)),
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
                  guarded: p.guard != null,
                  tooltip: '${p.action.label}${p.guard == null ? '' : ' · only: ${cat.relations[p.guard] ?? 'limited'}'}',
                  onTap: canAdd || canRemove ? () => _tapAction(context, p) : null,
                ),
            ],
          ),
          for (final g in guards.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: canAdd ? () => _editGuard(context, g.key, g.value) : null,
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
                              TextSpan(text: 'Only: ${cat.relations[g.key] ?? 'limited'}', style: Ex.text(size: 13, weight: FontWeight.w600)),
                              TextSpan(text: '\nFor ${g.value.map((p) => p.action.label.toLowerCase()).join(', ')}', style: Ex.text(size: 12.5, color: kMuted)),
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

  Future<void> _plus(BuildContext context) async {
    final s = School.of(context);
    final have = {for (final p in perms) p.action.id};
    final missing = [for (final a in givable(s, res)) if (!have.contains(a.id)) a];
    final what = await pickOne<String>(
      context,
      title: resourceLabel(res.table),
      options: [
        if (missing.isNotEmpty) ('actions', 'Add actions', '${missing.length} more you can give'),
        ('guard', 'Add a relation guard', 'Limit actions to records related to the holder, e.g. only their own child'),
      ],
    );
    if (what == null || !context.mounted) return;
    if (what == 'actions') {
      final chosen = await pickActions(context, title: 'Add to ${resourceLabel(res.table).toLowerCase()}', res: res, actions: missing);
      if (chosen == null || chosen.isEmpty) return;
      addPerms(s, role, res, chosen, null, what: 'Change what $roleName allows on ${resourceLabel(res.table).toLowerCase()}');
      done('${plural(chosen.length, 'action')} added.', offline: !s.sync.online);
      return;
    }
    final g = await pickGuard(context, title: 'Which relation?', allowNone: false);
    if (g == null || !context.mounted) return;
    final cat = Catalogue.current!;
    final chosen = await pickActions(
      context,
      title: 'Only: ${cat.relations[g]}',
      res: res,
      actions: [for (final p in perms) p.action],
      button: 'Limit these',
      start: {for (final p in perms) if (p.guard == null) p.action.id},
    );
    if (chosen == null || chosen.isEmpty) return;
    addPerms(s, role, res, chosen, g, what: 'Limit $roleName on ${resourceLabel(res.table).toLowerCase()}');
    done('Guard added.', offline: !s.sync.online);
  }

  Future<void> _tapAction(BuildContext context, _Perm p) async {
    final s = School.of(context);
    final cat = Catalogue.current!;
    final pick = await pickOne<int>(
      context,
      title: '${p.action.label} · ${p.guard == null ? 'no limit' : 'only: ${cat.relations[p.guard]}'}',
      options: [
        if (canAdd) (-3, p.guard == null ? 'Limit it with a relation guard' : 'Change or remove its guard', null),
        if (canRemove) (-2, 'Remove this action', 'Holders can no longer ${p.action.label.toLowerCase()}'),
      ],
    );
    if (pick == null || !context.mounted) return;
    if (pick == -2) {
      removePerms(s, role, res, [p.action], what: 'Change what $roleName allows on ${resourceLabel(res.table).toLowerCase()}');
      done('${p.action.label} removed.', offline: !s.sync.online);
      return;
    }
    final g = await pickGuard(context, title: '${p.action.label}: limit to', current: p.guard);
    if (g == null || !context.mounted) return;
    addPerms(s, role, res, [p.action], g == -1 ? null : g, what: 'Change the guard on $roleName');
    done(g == -1 ? 'Guard removed.' : 'Guard changed.', offline: !s.sync.online);
  }

  Future<void> _editGuard(BuildContext context, int guard, List<_Perm> list) async {
    final s = School.of(context);
    final g = await pickGuard(context, title: 'Change the guard for ${list.map((p) => p.action.label.toLowerCase()).join(', ')}', current: guard);
    if (g == null || !context.mounted) return;
    addPerms(s, role, res, [for (final p in list) p.action], g == -1 ? null : g, what: 'Change the guard on $roleName');
    done(g == -1 ? 'Guard removed.' : 'Guard changed.', offline: !s.sync.online);
  }

  Future<void> _removeAll(BuildContext context) async {
    final s = School.of(context);
    final label = resourceLabel(res.table);
    final ok = await confirm(context, title: 'Remove $label from $roleName?', body: 'Everyone holding the role loses these ${plural(perms.length, 'action')} at once.', yes: 'Remove', danger: true);
    if (!ok) return;
    removePerms(s, role, res, [for (final p in perms) p.action], what: 'Remove ${label.toLowerCase()} from $roleName');
    done('$label removed.', offline: !s.sync.online);
  }
}

// One role's actions (the rules of requirements section 9) and the things done to a whole role: new, rename, copy, turn on
// or off, delete. The page that shows a role with its switches is in roles_tab.dart (RolePage).
// - only actions that can be put on a role and that the person holds themselves are offered (givable);
// - an action may carry an "only where" condition and a row guard (catalogue.guards: own record, what they recorded,
//   colleagues): a ready-made condition (catalogue.conditions) or one built in words (permissions.path, office_a_where.dart);
// - nothing is locked: defaults are edited like any other role. The one safeguard: you cannot take role management away from
//   yourself (owners keep it).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/switch_row.dart' show tellIfRefused;
import 'office_roles.dart' show people;
import 'office_a_grant.dart';
import 'roles_tab.dart' show RolePage;

void openRole(BuildContext context, String id) => go(context, RolePage(id: id));

/// New, empty role; opens it.
Future<void> createRole(BuildContext context, {bool open = true}) async {
  final s = School.of(context);
  final id = newId();
  var name = '';
  final ok = await openForm(
    context,
    title: 'New role',
    intro: 'It starts with nothing allowed. Switch on what it may do. To start from another role, open it and copy it.',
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
  if (open) openRole(context, hexOf(id));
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

/// Renames a role or changes what it is for.
Future<void> editRole(BuildContext context, String id, Map<String, Object?> r) async {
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

/// Copies a role with its lines (resource, action, guard, relation, path); answers the copy's id, or null when not made.
Future<String?> cloneRole(BuildContext context, String id, String name, List<(int, ActionDef, int?, int?, String?)> lines) async {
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
          for (final (res, action, guard, relation, path) in lines) {
            l.put('permissions', {'role': copy, 'resource': res, 'action': action.id, 'guard': guard, 'anchor': _anchor(relation), 'relation': relation, 'path': path, 'created': now});
          }
        },
      );
      ok = true;
    },
  );
  return ok ? hexOf(copy) : null;
}

/// Turns a role on or off, on this device at once and sent to the school (the caller asked first where it takes things away).
void setRoleOn(SchoolCtx s, String id, String name, bool enable) => s.sync.act(
  'roles',
  'enable',
  RolesEnable(id: bytesOf(id), enabled: enable),
  what: '${enable ? 'Turn on' : 'Turn off'} the role $name',
  local: (l) => l.put('roles', {'id': bytesOf(id), 'enabled': enable ? 1 : 0}),
);

/// Turns a role off or on (`on` is what it is now: true asks, because turning off takes things away).
Future<void> toggleRole(BuildContext context, String id, String name, bool on) async {
  final s = School.of(context);
  if (on && refuseLockout(s, role: id, gone: true)) return;
  // only turning it off asks: that is what takes things away
  if (on && !await confirm(context, title: 'Turn $name off?', body: 'Everyone holding it loses what it allows at once, until you turn it on again. Who holds it is kept.', yes: 'Disable', danger: true)) return;
  setRoleOn(s, id, name, !on);
  tellIfRefused(s.sync, 'The school did not allow that. $name is ${on ? 'on' : 'off'} again.');
  done('$name is ${on ? 'off' : 'on'}.', offline: !s.sync.online);
}

/// Deletes a role after asking; true when it was deleted. `holders` is how many people hold it, -1 for everyone.
Future<bool> deleteRole(BuildContext context, String id, String name, int holders) async {
  final s = School.of(context);
  if (refuseLockout(s, role: id, gone: true)) return false;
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
  if (!ok || !context.mounted) return false;
  deleteRoleNow(s, id, name);
  done('$name deleted.', offline: !s.sync.online);
  return true;
}

/// Deletes a role on this device at once and sends it (the caller asked first).
void deleteRoleNow(SchoolCtx s, String id, String name) {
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
}

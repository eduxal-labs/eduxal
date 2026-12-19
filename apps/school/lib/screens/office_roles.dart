// Office > Roles and access: every role with who holds it, how it is held (given by hand, or
// automatically from who teaches what, guardians, department heads) and whether it is on. Every
// role can be edited, copied, turned off or deleted; none is locked. Roles ending soon sit in the
// rail. "Give a role" is the main action; "New role" makes an empty one. One role's page is in
// office_a_role.dart, giving a role in office_a_grant.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_grant.dart';
import 'office_a_role.dart';

const roleTables = {'roles', 'relations', 'permissions', 'allocations', 'guardians', 'assignments', 'users', 'departments', 'changes'};

/// How a role is held, in words.
String roleKind(int source, String? parent) => switch (source) {
  Source.allocations => 'Automatic · from who teaches what',
  Source.guardians => 'Automatic · from guardians',
  Source.heads => 'Automatic · department heads',
  _ => parent == null ? 'Given by hand' : 'Copy of $parent',
};

/// How many hold a role now.
int roleHolders(Db db, String id, int source) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return switch (source) {
    Source.allocations => db.count('SELECT count(DISTINCT teacher) FROM allocations'),
    Source.guardians => db.count('SELECT count(DISTINCT user) FROM guardians'),
    Source.heads => db.count('SELECT count(*) FROM assignments WHERE head = 1'),
    _ => db.count('SELECT count(*) FROM relations WHERE role = ? AND (expires IS NULL OR expires > ?)', [bytesOf(id), now]),
  };
}

class RoleRow {
  const RoleRow(this.id, this.name, this.kind, this.held, this.on, this.actions, this.waiting);
  final String id;
  final String name;
  final String kind;
  final int held;
  final bool on;
  final int actions;
  final bool waiting;
}

List<RoleRow> roleRows(Db db) {
  final wait = waitingIds(db, 'roles');
  final names = {for (final r in db.select('SELECT id, name FROM roles')) hexOf(r['id']): r['name'] as String};
  return [
    for (final r in db.select('SELECT r.id, r.name, r.enabled, r.source, r.parent, (SELECT count(*) FROM permissions p WHERE p.role = r.id) AS n FROM roles r ORDER BY r.enabled DESC, r.name'))
      RoleRow(
        hexOf(r['id']),
        r['name'] as String,
        roleKind((r['source'] as int?) ?? 0, r['parent'] == null ? null : names[hexOf(r['parent'])]),
        roleHolders(db, hexOf(r['id']), (r['source'] as int?) ?? 0),
        r['enabled'] == 1,
        r['n'] as int,
        wait.contains(hexOf(r['id'])),
      ),
  ];
}

String people(int n) => n == 0 ? 'Nobody' : plural(n, 'person', 'people');

class RolesArea extends StatelessWidget {
  const RolesArea({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canGive = s.access.anywhere('relations', 'assign');
    final canCreate = s.access.anywhere('roles', 'create');
    return SchoolWatch(
      tables: roleTables,
      query: (db, s) {
        final now = DateTime.now().millisecondsSinceEpoch;
        return (
          roles: roleRows(db),
          ending: db.select(
            'SELECT re.role, ro.name AS role_name, re.resource, re.object, re.kind, re.holder, re.expires, coalesce(u.name, d.name) AS who FROM relations re '
            'JOIN roles ro ON ro.id = re.role LEFT JOIN users u ON re.kind = 0 AND u.id = re.holder LEFT JOIN departments d ON re.kind = 1 AND d.id = re.holder '
            'WHERE re.expires IS NOT NULL AND re.expires > ? ORDER BY re.expires LIMIT 8',
            [now],
          ),
        );
      },
      builder: (context, d) {
        final wide = isWide(context);
        void give() => go(context, const GrantPage());
        final ending = Group(
          title: 'Ending soon',
          top: wide ? 0 : 22,
          empty: 'No role has an end date.',
          children: [
            for (final e in d.ending)
              Item(
                icon: Icons.schedule,
                tint: Tint.amber,
                title: '${e['role_name']}${e['resource'] == Scope.school ? '' : ' · ${placeName(s.db, e['resource'] as int, e['object'])}'}',
                meta: '${e['who'] ?? 'Someone'} · ends ${date(e['expires'] as int)}',
                onTap: () => openRole(context, hexOf(e['role'])),
              ),
          ],
        );
        const note = Note('Owners can do everything. Every role can be changed, copied, turned off or deleted. Roles marked automatic are held by everyone who teaches, is a guardian or heads a department.', tint: Tint.muted);
        final newRole = canCreate
            ? (wide
                  ? OutlinedButton.icon(onPressed: () => createRole(context), icon: const Icon(Icons.add, size: 18), label: const Text('New role'))
                  : PlusButton(tooltip: 'New role', onPressed: () => createRole(context)))
            : null;
        final list = wide
            ? Padding(
                padding: const EdgeInsets.only(top: 18),
                child: ATable(
                  columns: const [('Role', 14), ('Held by', 8), ('Kind', 14), ('Allows', 7), ('State', 5)],
                  rows: [
                    for (final r in d.roles)
                      ARow(
                        [
                          nameCell(r.name, waiting: r.waiting),
                          cell(people(r.held), muted: true),
                          cell(r.kind, muted: true),
                          cell(plural(r.actions, 'action'), muted: true),
                          cell(r.on ? 'On' : 'Off', tint: r.on ? Tint.teal : Tint.red),
                        ],
                        onTap: () => openRole(context, r.id),
                      ),
                  ],
                ),
              )
            : Group(
                title: 'Roles',
                top: 18,
                children: [
                  for (final r in d.roles)
                    Item(
                      icon: Icons.key_outlined,
                      tint: r.on ? Tint.ink : Tint.muted,
                      title: r.name,
                      tag: r.on ? null : 'Off',
                      tagTint: Tint.red,
                      waiting: r.waiting,
                      meta: '${people(r.held)} · ${r.kind} · ${plural(r.actions, 'action')}',
                      onTap: () => openRole(context, r.id),
                    ),
                ],
              );
        return SectionPage(
          bottom: canGive ? areaBottom(context, 'Give a role', give) : null,
          rail: wide ? narrow([ending, const SizedBox(height: 14), note]) : const [],
          children: [
            AreaHead('Roles and access', subtitle: 'Who can do what at ${s.name}', action: canGive ? 'Give a role' : null, onAction: give, more: [?newRole]),
            list,
            if (!wide) ...[ending, const SizedBox(height: 14), note],
          ],
        );
      },
    );
  }
}

AreaSummary rolesSummary(SchoolCtx s) {
  final roles = s.db.count('SELECT count(*) FROM roles');
  final temp = s.db.count('SELECT count(*) FROM relations WHERE expires IS NOT NULL AND expires > ?', [DateTime.now().millisecondsSinceEpoch]);
  return AreaSummary('${plural(roles, 'role')}${temp > 0 ? ' · $temp temporary' : ''}');
}

/// START screens for this area.
void devRoles(BuildContext c, SchoolCtx s, String key) {
  switch (key) {
    case 'role':
      final r = s.db.first("SELECT id FROM roles WHERE name = 'Bursar'") ?? s.db.first('SELECT id FROM roles LIMIT 1');
      if (r != null) devGo(c, s, RolePage(id: hexOf(r['id'])));
    case 'role2':
      final r = s.db.first("SELECT id FROM roles WHERE name = 'Class teacher'");
      if (r != null) devGo(c, s, RolePage(id: hexOf(r['id'])));
    case 'grant':
      devGo(c, s, const GrantPage());
  }
}

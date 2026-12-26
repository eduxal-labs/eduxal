// Office > Roles and access: every role with who holds it (people, departments, or everyone in the
// school; a role held by everyone reaches people through its "only where" conditions: guardians,
// who teaches what, class teachers, department heads) and whether it is on. Every role can be
// edited, copied, turned off or deleted; none is locked. Roles ending soon sit in the
// rail. "Give a role" is the main action; "New role" makes an empty one. One role's page is in
// office_a_role.dart, giving a role in office_a_grant.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../env.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_grant.dart';
import 'office_a_role.dart';
import 'office_a_where.dart';

const roleTables = {'roles', 'relations', 'permissions', 'allocations', 'guardians', 'assignments', 'users', 'departments', 'changes'};

/// Everyone in the school holds `id` (relations.kind 2).
bool heldByEveryone(Db db, String id) => db.count('SELECT count(*) FROM relations WHERE role = ? AND kind = 2', [bytesOf(id)]) > 0;

/// The "only where" conditions on a role's lines.
Set<int> roleConditions(Db db, String id) => {
  for (final r in db.select('SELECT DISTINCT relation FROM permissions WHERE role = ? AND relation IS NOT NULL', [bytesOf(id)])) r['relation'] as int,
};

/// The relationships of the open "only where" conditions on a role's lines (permissions.path).
Set<String> roleRelationships(Db db, String id) => {
  for (final r in db.select('SELECT DISTINCT path FROM permissions WHERE role = ? AND path IS NOT NULL', [bytesOf(id)])) Paths.relationship(r['path'] as String),
};

/// How a role is held, in words: for a role held by everyone, its condition.
String roleKind(Db db, String id, String? parent) {
  if (heldByEveryone(db, id)) {
    final c = roleConditions(db, id);
    final p = roleRelationships(db, id);
    final cat = Catalogue.current;
    final label = c.length == 1 && p.isEmpty
        ? cat?.conditions[c.first]?.label
        : c.isEmpty && p.length == 1 && cat != null
        ? cat.pathWords('@${p.first}')
        : null;
    return label != null
        ? cap(label)
        : c.isEmpty && p.isEmpty
        ? 'Everyone, no conditions'
        : 'Everyone, with conditions';
  }
  return parent == null ? 'Given by hand' : 'Copy of $parent';
}

/// How many hold a role now; -1 = everyone in the school.
int roleHolders(Db db, String id) {
  if (heldByEveryone(db, id)) return -1;
  final now = DateTime.now().millisecondsSinceEpoch;
  return db.count('SELECT count(*) FROM relations WHERE role = ? AND (expires IS NULL OR expires > ?)', [bytesOf(id), now]);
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
    for (final r in db.select(
      'SELECT r.id, r.name, r.enabled, r.parent, (SELECT count(*) FROM permissions p WHERE p.role = r.id) AS n FROM roles r ORDER BY r.enabled DESC, r.name',
    ))
      RoleRow(
        hexOf(r['id']),
        r['name'] as String,
        roleKind(db, hexOf(r['id']), r['parent'] == null ? null : names[hexOf(r['parent'])]),
        roleHolders(db, hexOf(r['id'])),
        r['enabled'] == 1,
        r['n'] as int,
        wait.contains(hexOf(r['id'])),
      ),
  ];
}

String people(int n) => n < 0
    ? 'Everyone'
    : n == 0
    ? 'Nobody'
    : plural(n, 'person', 'people');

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
                meta: '${e['kind'] == Holder.everyone ? 'Everyone in the school' : e['who'] ?? 'Someone'} · ends ${date(e['expires'] as int)}',
                onTap: () => openRole(context, hexOf(e['role'])),
              ),
          ],
        );
        const note = Note(
          'Owners can do everything. Every role can be changed, copied, turned off or deleted. A role held by everyone in the school reaches people through its "only where" conditions, such as guardians of a student or whoever teaches a class.',
          tint: Tint.muted,
        );
        final newRole = canCreate
            ? (wide
                  ? Tip(icon: LucideIcons.squarePlus, label: 'New role', onPressed: () => createRole(context))
                  : PlusButton(tooltip: 'New role', onPressed: () => createRole(context)))
            : null;
        final list = wide
            ? Padding(
                padding: const EdgeInsets.only(top: 18),
                child: ATable(
                  columns: const [('Role', 14), ('Held by', 8), ('Kind', 14), ('Allows', 7), ('State', 5)],
                  rows: [
                    for (final r in d.roles)
                      ARow([
                        nameCell(r.name, waiting: r.waiting),
                        cell(people(r.held), muted: true),
                        cell(r.kind, muted: true),
                        cell(plural(r.actions, 'action'), muted: true),
                        cell(r.on ? 'On' : 'Off', tint: r.on ? Tint.teal : Tint.red),
                      ], onTap: () => openRole(context, r.id)),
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
        if (d.roles.isEmpty) {
          return SectionPage(
            children: [
              AreaHead('Roles and access'),
              EmptyPage(
                icon: Icons.key_outlined,
                title: 'No roles yet',
                body: canCreate ? 'Owners can do everything. Make a role, such as Bursar or Class teacher, to let others do part of it.' : 'Roles the school makes show here.',
                addIcon: LucideIcons.shieldPlus,
                addLabel: 'New role',
                onAdd: canCreate ? () => createRole(context) : null,
              ),
            ],
          );
        }
        return SectionPage(
          fab: canGive ? areaFab(context, 'Give a role', give) : null,
          rail: wide ? narrow([ending, const SizedBox(height: 14), note]) : const [],
          children: [
            AreaHead(
              'Roles and access',
              more: [
                ?newRole,
                if (canGive && wide) ...[const SizedBox(width: 8), Tip(icon: Icons.key_outlined, label: 'Give a role', primary: true, onPressed: give)],
              ],
            ),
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
    case 'role3':
      final r = s.db.first("SELECT id FROM roles WHERE name = 'Subject teacher'");
      if (r != null) devGo(c, s, RolePage(id: hexOf(r['id'])));
    case 'where' || 'where2':
      // The open "only where" builder: Guardian gets incidents "only where I am guardian of a
      // student" (demo data only), then (where) the picker opens on it.
      final r = s.db.first("SELECT id FROM roles WHERE name = 'Guardian'");
      final res = Catalogue.current!.table('incidents')!;
      if (r == null) return;
      const path = 'student>students@guardians.user.student';
      if (demoMode) {
        for (final a in ['list', 'view']) {
          final act = res.action(a);
          if (act == null) continue;
          s.db.execute('INSERT OR REPLACE INTO permissions (role, resource, action, created, path) VALUES (?, ?, ?, ?, ?)', [
            r['id'],
            res.id,
            act.id,
            DateTime.now().millisecondsSinceEpoch,
            path,
          ]);
        }
        s.db.touch({'permissions'});
      }
      devGo(c, s, RolePage(id: hexOf(r['id'])));
      if (key == 'where') Future.delayed(const Duration(milliseconds: 900), () => c.mounted ? pickLimits(c, res: res, title: 'Where list, view applies', path: path) : null);
    case 'grant':
      devGo(c, s, const GrantPage());
    case 'grant2':
      devGo(c, s, const GrantPage(everyone: true));
  }
}

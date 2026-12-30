// Office > People > Departments: groups of staff (Science, Boarding, Games …) that roles can be given
// to as a whole. Create, rename, put one under another, delete (refused while others sit under it),
// and add or remove members and the head. One person's departments are also on their page.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/selection.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'grades_class.dart' show confirmDelete;
import 'office_a_common.dart';
import 'office_a_people.dart';
import 'office_b_common.dart' show inform;
import 'department_work.dart';
import 'office_people.dart' show peopleTables;

/// The icon of a department, and of adding one (+ joined with it).
const departmentIcon = LucideIcons.folderTree;
const departmentAddIcon = LucideIcons.folderPlus;

class DeptRow {
  const DeptRow(this.id, this.name, this.description, this.parent, this.members, this.head);
  final String id;
  final String name;
  final String? description;
  final String? parent;
  final int members;
  final String? head;
}

List<DeptRow> departmentsOf(Db db) => [
  for (final r in db.select(
    'SELECT d.id, d.name, d.description, d.parent, (SELECT count(*) FROM assignments a WHERE a.department = d.id) AS members, '
    '(SELECT u.name FROM assignments a JOIN users u ON u.id = a.staff WHERE a.department = d.id AND a.head = 1 LIMIT 1) AS head '
    'FROM departments d ORDER BY d.name',
  ))
    DeptRow(
      hexOf(r['id']),
      r['name'] as String,
      r['description'] as String?,
      r['parent'] == null ? null : hexOf(r['parent']),
      (r['members'] as int?) ?? 0,
      r['head'] as String?,
    ),
];

/// "Science › Biology": a department's place under its parents.
String departmentPath(Db db, String id) {
  final names = <String>[];
  String? at = id;
  for (var i = 0; at != null && i < 8; i++) {
    final r = db.first('SELECT name, parent FROM departments WHERE id = ?', [bytesOf(at)]);
    if (r == null) break;
    names.insert(0, r['name'] as String);
    at = r['parent'] == null ? null : hexOf(r['parent']);
  }
  return names.join(' › ');
}

/// The Departments tab of People: each department with its head and size; tap to open it.
class DepartmentsTab extends StatelessWidget {
  const DepartmentsTab({super.key, required this.rows});
  final List<DeptRow> rows;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (rows.isEmpty) {
      final canCreate = s.access.anywhere('departments', 'create');
      return EmptyPage(
        icon: departmentIcon,
        title: 'No departments yet',
        body: canCreate
            ? 'Group staff into departments such as Sciences or Boarding. A role given to a department reaches everyone in it.'
            : 'Departments show here once the school makes them.',
        addIcon: departmentAddIcon,
        addLabel: 'Create a department',
        onAdd: canCreate ? () => createDepartment(context) : null,
        make: const Make('departments'),
      );
    }
    final a = s.access;
    return ManagedList<DeptRow>(
      id: 'departments',
      what: 'departments',
      specs: const [
        FilterSpec('level', 'Level', [('top', 'On their own'), ('under', 'Under another')]),
        FilterSpec('head', 'Head', [('has', 'Has a head'), ('none', 'No head yet')]),
      ],
      rowsFor: (f) => [
        for (final d in rows)
          if ((f['level'] == null || (f['level'] == 'top') == (d.parent == null)) && (f['head'] == null || (f['head'] == 'has') == (d.head != null))) d,
      ],
      keyOf: (d) => d.id,
      actions: [
        if (a.anywhere('departments', 'delete'))
          BulkAction<DeptRow>(
            icon: LucideIcons.trash2,
            label: 'Delete',
            danger: true,
            done: 'deleted',
            reason: (d) => rows.any((x) => x.parent == d.id) ? 'has departments under it' : null,
            ask: BulkAsk(title: 'Delete these departments?', yes: 'Delete', names: (d) => d.name),
            run: (d) async {
              deleteDepartment(s, d.id, d.name);
              return null;
            },
          ),
      ],
      builder: (context, shown, sel) => Group(
        title: plural(shown.length, 'department'),
        top: 18,
        empty: 'No department matches.',
        children: [
          for (final d in shown)
            SelectableItem(
              id: d.id,
              item: Item(
                icon: departmentIcon,
                title: d.parent == null ? d.name : departmentPath(s.db, d.id),
                meta: [plural(d.members, 'member'), if (d.head != null) 'Head: ${d.head}'].join(' · '),
                onTap: () => go(context, DepartmentPage(id: d.id)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Deletes a department (the caller asked first): its members leave it and the roles given through it end, as the engine does.
void deleteDepartment(SchoolCtx s, String id, String name) {
  final members = s.db.select('SELECT staff FROM assignments WHERE department = ?', [bytesOf(id)]);
  s.sync.act(
    'departments',
    'delete',
    DepartmentsDelete(id: bytesOf(id)),
    what: 'Delete the $name department',
    local: (l) {
      for (final m in members) {
        l.remove('assignments', {'staff': m['staff'], 'department': bytesOf(id)});
      }
      l.remove('departments', {'id': bytesOf(id)});
    },
  );
}

/// One department: its members (with the head), what sits under it, and edit / move / delete.
class DepartmentPage extends StatefulWidget {
  const DepartmentPage({super.key, required this.id, this.tab});
  final String id;

  /// The tab to open on: members, meetings, records or requests.
  final String? tab;

  @override
  State<DepartmentPage> createState() => _DepartmentPageState();
}

class _DepartmentPageState extends State<DepartmentPage> {
  String get id => widget.id;
  late String tab = widget.tab ?? 'members';

  /// What this person may see of a department besides its members: Meetings, Records, Requests.
  List<(String, String)> _tabs(SchoolCtx s) => [
    ('members', 'Members'),
    if (s.access.anywhere('dept_meetings', 'list')) ('meetings', 'Meetings'),
    if (s.access.anywhere('dept_records', 'all') || s.access.anywhere('dept_records', 'list')) ('records', 'Records'),
    if (s.access.anywhere('purchases', 'list') || s.access.anywhere('purchases', 'create')) ('requests', 'Requests'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final key = bytesOf(id);
    return SchoolWatch(
      tables: peopleTables,
      query: (db, s) => (
        d: db.first('SELECT name, description, parent FROM departments WHERE id = ?', [key]),
        members: db.select(
          'SELECT a.staff, a.head, u.name, st.title FROM assignments a JOIN users u ON u.id = a.staff LEFT JOIN staff st ON st.user = a.staff WHERE a.department = ? ORDER BY a.head DESC, u.name',
          [key],
        ),
        under: db.select('SELECT id, name FROM departments WHERE parent = ? ORDER BY name', [key]),
        roles: db.count('SELECT count(*) FROM relations WHERE kind = 1 AND holder = ?', [key]),
        staff: db.count('SELECT count(*) FROM staff WHERE user NOT IN (SELECT staff FROM assignments WHERE department = ?)', [key]),
      ),
      builder: (context, x) {
        final d = x.d;
        if (d == null) {
          return const DrillPage(
            title: 'Department',
            children: [Note('This department is no longer on this device.', tint: Tint.muted)],
          );
        }
        final name = d['name'] as String;
        final a = s.access;
        final canAdd = a.anywhere('assignments', 'add') && x.staff > 0;
        final canRemove = a.anywhere('assignments', 'remove');
        final canHead = a.anywhere('assignments', 'head');
        final parent = d['parent'] == null ? null : hexOf(d['parent']);
        return DrillPage(
          title: name,
          subtitle: parent == null ? (d['description'] as String?) : 'Under ${departmentPath(s.db, parent)}',
          actions: [
            if (a.anywhere('departments', 'edit'))
              Tip(icon: LucideIcons.pencil, label: 'Rename or describe', onPressed: () => _edit(context, name, d['description'] as String?)),
            if (a.anywhere('departments', 'move'))
              Tip(icon: LucideIcons.folderInput, label: 'Put under another department', onPressed: () => _move(context, name, parent)),
            if (a.anywhere('departments', 'delete'))
              Padding(
                padding: EdgeInsets.only(right: isWide(context) ? 0 : 12, left: 4),
                child: Tip(
                  icon: LucideIcons.trash2,
                  label: 'Delete $name',
                  danger: true,
                  onPressed: () => _delete(context, name, x.under.length, x.members, x.roles),
                ),
              ),
          ],
          children: [
            if (_tabs(s).length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Segments<String>(
                  items: _tabs(s),
                  value: _tabs(s).any((t) => t.$1 == tab) ? tab : 'members',
                  expand: false,
                  onChanged: (v) => setState(() => tab = v),
                ),
              ),
            if (tab == 'meetings') DepartmentMeetings(dept: id, name: name),
            if (tab == 'records') DepartmentRecords(dept: id, name: name),
            if (tab == 'requests') DepartmentRequests(dept: id, name: name),
            if (tab == 'members' || !_tabs(s).any((t) => t.$1 == tab)) ...[
              if (parent != null && d['description'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(d['description'] as String, style: Ex.text(size: 14, color: kMuted)),
                ),
              ManagedList<Map<String, Object?>>(
                id: 'department-members',
                what: 'members',
                rowsFor: (f) => x.members,
                keyOf: (m) => hexOf(m['staff']),
                actions: [
                  if (canRemove)
                    BulkAction<Map<String, Object?>>(
                      icon: Icons.person_remove_outlined,
                      label: 'Take out',
                      danger: true,
                      done: 'taken out',
                      ask: BulkAsk(title: 'Take out of $name?', yes: 'Take out', names: (m) => m['name'] as String),
                      run: (m) async {
                        s.sync.act(
                          'assignments',
                          'remove',
                          AssignmentsRemove(staff: m['staff'] as List<int>, department: bytesOf(id)),
                          what: 'Take ${m['name']} out of $name',
                          local: (l) => l.remove('assignments', {'staff': m['staff'], 'department': bytesOf(id)}),
                        );
                        return null;
                      },
                    ),
                ],
                empty: Group(
                  title: 'Members',
                  top: 18,
                  empty: 'Nobody in this department yet.',
                  trailing: canAdd ? PlusButton(tooltip: 'Add someone to $name', icon: LucideIcons.userPlus, onPressed: () => _addMember(context, name)) : null,
                  children: const [],
                ),
                builder: (context, members, sel) => Group(
                  title: 'Members',
                  count: members.length,
                  top: 18,
                  trailing: canAdd ? PlusButton(tooltip: 'Add someone to $name', icon: LucideIcons.userPlus, onPressed: () => _addMember(context, name)) : null,
                  children: [
                    for (final m in members)
                      SelectableItem(
                        id: hexOf(m['staff']),
                        item: Item(
                          icon: Icons.person_outline,
                          leading: PersonPhoto(kind: PersonKind.user, id: hexOf(m['staff']), name: m['name'] as String, size: 36),
                          title: m['name'] as String,
                          tag: m['head'] == 1 ? 'Head' : null,
                          tagTint: Tint.teal,
                          meta: (m['title'] as String?) ?? 'Staff',
                          onTap: () => go(context, PersonPage(user: hexOf(m['staff']))),
                          trailing: canHead || canRemove
                              ? Tip(
                                  icon: Icons.more_horiz,
                                  label: 'Head or remove',
                                  size: 16,
                                  onPressed: () => departmentMember(
                                    context,
                                    user: hexOf(m['staff']),
                                    name: m['name'] as String,
                                    dept: id,
                                    deptName: name,
                                    head: m['head'] == 1,
                                    canHead: canHead,
                                    canRemove: canRemove,
                                  ),
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
              if (x.under.isNotEmpty || a.anywhere('departments', 'create'))
                Group(
                  title: 'Within $name',
                  count: x.under.length,
                  empty: 'No department sits under this one.',
                  trailing: a.anywhere('departments', 'create')
                      ? PlusButton(
                          tooltip: 'Create a department under $name',
                          icon: departmentAddIcon,
                          onPressed: () => createDepartment(context, parent: id),
                          make: const Make('departments'),
                        )
                      : null,
                  children: [
                    for (final u in x.under)
                      Item(
                        icon: departmentIcon,
                        title: u['name'] as String,
                        onTap: () => go(context, DepartmentPage(id: hexOf(u['id']))),
                      ),
                  ],
                ),
              if (x.roles > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Note('${plural(x.roles, 'role')} given to $name reach everyone in it.', tint: Tint.muted),
                ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _edit(BuildContext context, String name, String? description) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Edit $name',
      submit: 'Save',
      fields: [
        FieldSpec('name', 'Name', required: true, value: name, max: 60),
        FieldSpec('description', 'What it does', type: FieldType.textarea, value: description ?? '', max: 200, hint: 'Optional'),
      ],
      onSubmit: (v) async {
        final n = v.text('name')!;
        if (n != name && s.db.count('SELECT count(*) FROM departments WHERE name = ? AND id <> ?', [n, bytesOf(id)]) > 0) {
          throw ApiError(409, 'name_taken', 'There is already a department called $n.');
        }
        s.sync.act(
          'departments',
          'edit',
          DepartmentsEdit(id: bytesOf(id), name: n == name ? null : n, description: v.text('description') ?? ''),
          what: 'Edit the $name department',
          local: (l) => l.put('departments', {'id': bytesOf(id), 'name': n, 'description': v.text('description')}),
        );
        done('Saved.', offline: !s.sync.online);
      },
    );
  }

  Future<void> _move(BuildContext context, String name, String? parent) async {
    final s = School.of(context);
    // not under itself or anything under it (the engine's department_loop)
    final below = <String>{id};
    for (var grew = true; grew;) {
      grew = false;
      for (final r in s.db.select('SELECT id, parent FROM departments WHERE parent IS NOT NULL')) {
        if (below.contains(hexOf(r['parent'])) && below.add(hexOf(r['id']))) grew = true;
      }
    }
    final options = [
      if (parent != null) ('', 'On its own', 'Not under another department'),
      for (final d in departmentsOf(s.db))
        if (!below.contains(d.id) && d.id != parent) (d.id, departmentPath(s.db, d.id), null),
    ];
    if (options.isEmpty) {
      await inform(context, title: 'Nowhere to move $name', body: 'Create another department first, then $name can sit under it.');
      return;
    }
    if (!context.mounted) return;
    final to = await pickOne<String>(context, title: 'Put $name under', options: options);
    if (to == null || !context.mounted) return;
    s.sync.act(
      'departments',
      'move',
      DepartmentsMove(id: bytesOf(id), parent: to.isEmpty ? null : bytesOf(to)),
      what: to.isEmpty ? 'Take $name out from under another department' : 'Put $name under ${departmentPath(s.db, to)}',
      local: (l) => l.put('departments', {'id': bytesOf(id), 'parent': to.isEmpty ? null : bytesOf(to)}),
    );
    done(to.isEmpty ? '$name is on its own now.' : '$name is now under ${departmentPath(s.db, to)}.', offline: !s.sync.online);
  }

  Future<void> _delete(BuildContext context, String name, int under, List<Map<String, Object?>> members, int roles) async {
    final s = School.of(context);
    if (under > 0) {
      await inform(
        context,
        title: '$name can\'t be deleted yet',
        body: '${plural(under, 'department')} ${under == 1 ? 'sits' : 'sit'} under it. Move or delete ${under == 1 ? 'it' : 'them'} first.',
      );
      return;
    }
    final goes = [if (members.isNotEmpty) '${plural(members.length, 'member')} leave it', if (roles > 0) '${plural(roles, 'role')} given through it end'];
    final ok = await confirmDelete(
      context,
      name: name,
      title: 'Delete $name?',
      body: goes.isEmpty ? 'The department is removed.' : 'The department is removed: ${goes.join(' and ')}. People stay on the staff.',
      yes: 'Delete',
      typed: goes.isNotEmpty,
    );
    if (!ok || !context.mounted) return;
    s.sync.act(
      'departments',
      'delete',
      DepartmentsDelete(id: bytesOf(id)),
      what: 'Delete the $name department',
      local: (l) {
        for (final m in members) {
          l.remove('assignments', {'staff': m['staff'], 'department': bytesOf(id)});
        }
        l.remove('departments', {'id': bytesOf(id)});
      },
    );
    done('$name deleted.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }

  Future<void> _addMember(BuildContext context, String name) async {
    final s = School.of(context);
    final people = s.db.select(
      'SELECT st.user, u.name, st.title FROM staff st JOIN users u ON u.id = st.user LEFT JOIN memberships m ON m.user = st.user '
      'WHERE (m.status IS NULL OR m.status IN (0, 1)) AND st.user NOT IN (SELECT staff FROM assignments WHERE department = ?) ORDER BY u.name',
      [bytesOf(id)],
    );
    final pick = await pickOne<String>(
      context,
      title: 'Add to $name',
      options: [for (final p in people) (hexOf(p['user']), p['name'] as String, p['title'] as String?)],
    );
    if (pick == null || !context.mounted) return;
    _assign(s, pick, people.firstWhere((p) => hexOf(p['user']) == pick)['name'] as String, id, name);
  }
}

void _assign(SchoolCtx s, String user, String name, String dept, String deptName) {
  s.sync.act(
    'assignments',
    'add',
    AssignmentsAdd(staff: bytesOf(user), department: bytesOf(dept)),
    what: 'Add $name to $deptName',
    local: (l) => l.put('assignments', {'staff': bytesOf(user), 'department': bytesOf(dept), 'head': 0, 'created': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name is now in $deptName.', offline: !s.sync.online);
}

/// From a person's page: pick a department to add them to.
Future<void> addToDepartment(BuildContext context, {required String user, required String name}) async {
  final s = School.of(context);
  final mine = {
    for (final r in s.db.select('SELECT department FROM assignments WHERE staff = ?', [bytesOf(user)])) hexOf(r['department']),
  };
  final options = [
    for (final d in departmentsOf(s.db))
      if (!mine.contains(d.id)) (d.id, departmentPath(s.db, d.id), plural(d.members, 'member')),
  ];
  final pick = await pickOne<String>(context, title: 'Add $name to', options: options);
  if (pick == null || !context.mounted) return;
  _assign(s, user, name, pick, departmentPath(s.db, pick));
}

/// A member of a department: make or stop being its head, or take them out of it.
Future<void> departmentMember(
  BuildContext context, {
  required String user,
  required String name,
  required String dept,
  required String deptName,
  required bool head,
  required bool canHead,
  required bool canRemove,
}) async {
  final s = School.of(context);
  final pick = canHead && canRemove
      ? await pickOne<int>(
          context,
          title: '$name in $deptName',
          options: [
            (0, head ? 'No longer the head' : 'Make head of $deptName', null),
            (1, 'Take out of $deptName', 'Roles given to the department stop reaching them'),
          ],
        )
      : (canHead ? 0 : 1);
  if (pick == null || !context.mounted) return;
  final pk = {'staff': bytesOf(user), 'department': bytesOf(dept)};
  if (pick == 0) {
    s.sync.act(
      'assignments',
      'head',
      AssignmentsHead(staff: bytesOf(user), department: bytesOf(dept), head: !head),
      what: head ? '$name is no longer head of $deptName' : 'Make $name head of $deptName',
      local: (l) => l.put('assignments', {...pk, 'head': head ? 0 : 1}),
    );
    done(head ? '$name is no longer the head.' : '$name is now head of $deptName.', offline: !s.sync.online);
    return;
  }
  final ok = await confirm(
    context,
    title: 'Take $name out of $deptName?',
    body: 'They stay on the staff. Roles given to $deptName stop reaching them.',
    yes: 'Remove',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  s.sync.act(
    'assignments',
    'remove',
    AssignmentsRemove(staff: bytesOf(user), department: bytesOf(dept)),
    what: 'Take $name out of $deptName',
    local: (l) => l.remove('assignments', pk),
  );
  done('$name is no longer in $deptName.', offline: !s.sync.online);
}

/// Creates a department, optionally under another.
Future<void> createDepartment(BuildContext context, {String? parent}) async {
  final s = School.of(context);
  final all = departmentsOf(s.db);
  await openForm(
    context,
    title: parent == null ? 'New department' : 'New department under ${departmentPath(s.db, parent)}',
    submit: 'Create',
    fields: [
      const FieldSpec('name', 'Name', required: true, max: 60, placeholder: 'Sciences, Boarding, Games …'),
      const FieldSpec('description', 'What it does', type: FieldType.textarea, max: 200, hint: 'Optional'),
      if (parent == null && all.isNotEmpty)
        FieldSpec('parent', 'Under', type: FieldType.select, value: '', options: [('', 'On its own'), for (final d in all) (d.id, departmentPath(s.db, d.id))]),
    ],
    onSubmit: (v) async {
      final name = v.text('name')!;
      if (s.db.count('SELECT count(*) FROM departments WHERE name = ?', [name]) > 0)
        throw ApiError(409, 'name_taken', 'There is already a department called $name.');
      final under = parent ?? v.text('parent');
      final id = newId();
      s.sync.act(
        'departments',
        'create',
        DepartmentsCreate(id: id, name: name, description: v.text('description'), parent: under == null ? null : bytesOf(under)),
        what: 'Create the $name department',
        local: (l) => l.put('departments', {
          'id': id,
          'name': name,
          'description': v.text('description'),
          'parent': under == null ? null : bytesOf(under),
          'created': DateTime.now().millisecondsSinceEpoch,
        }),
      );
      done('$name created.', offline: !s.sync.online);
    },
  );
}

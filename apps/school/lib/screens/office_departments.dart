// Office > People > Departments: groups of staff (Science, Boarding, Games …) that roles can be given
// to as a whole. Create, rename, put one under another, delete (refused while others sit under it),
// and add or remove members and the head. One person's departments are also on their page.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/selection.dart';
import '../ui/scope.dart';
import 'grades_class.dart' show confirmDelete;
import 'office_a_people.dart';
import 'office_b_common.dart' show inform;
import 'department_work.dart';
import 'dept_kit.dart';
import 'dept_people.dart';
import '../ui/tabs_row.dart';
import '../ui/photo.dart' show UserPhoto;
import 'office_people.dart' show peopleTables;

/// The icon of a department, and of adding one (+ joined with it).
const departmentIcon = LucideIcons.folderTree;
const departmentAddIcon = LucideIcons.folderPlus;

class DeptRow {
  const DeptRow(this.id, this.name, this.description, this.parent, this.members, this.head, [this.deputies = const []]);
  final String id;
  final String name;
  final String? description;
  final String? parent;
  final int members;
  final String? head;

  /// The names of its deputies.
  final List<String> deputies;
}

List<DeptRow> departmentsOf(Db db) => [
  for (final r in db.select(
    'SELECT d.id, d.name, d.description, d.parent, (SELECT count(*) FROM assignments a WHERE a.department = d.id) AS members, '
    '(SELECT u.name FROM assignments a JOIN users u ON u.id = a.staff WHERE a.department = d.id AND a.head = 1 LIMIT 1) AS head, '
    "(SELECT group_concat(u.name, char(1)) FROM assignments a JOIN users u ON u.id = a.staff WHERE a.department = d.id AND a.deputy = 1) AS deputies "
    'FROM departments d ORDER BY d.name',
  ))
    DeptRow(
      hexOf(r['id']),
      r['name'] as String,
      r['description'] as String?,
      r['parent'] == null ? null : hexOf(r['parent']),
      (r['members'] as int?) ?? 0,
      r['head'] as String?,
      [for (final x in '${r['deputies'] ?? ''}'.split('\u0001')) if (x.isNotEmpty) x],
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
                meta: [if (d.members > 0 || a.can('assignments', 'list', [(scope: Scope.department, object: d.id)])) plural(d.members, 'member'), if (d.head != null) 'Head: ${d.head}', if (d.deputies.isNotEmpty) d.deputies.length == 1 ? 'Deputy: ${d.deputies.first}' : '${d.deputies.length} deputies'].join(' · '),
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

/// One department: its people (the head and deputies first), its meetings and its requests, and what sits under it. Rename, move and delete are the
/// icons at the top; adding is the icon at the far right of the tabs row (a round button at the bottom right of a phone).
class DepartmentPage extends StatefulWidget {
  const DepartmentPage({super.key, required this.id, this.tab});
  final String id;

  /// The tab to open on: members, meetings or requests.
  final String? tab;

  @override
  State<DepartmentPage> createState() => _DepartmentPageState();
}

class _DepartmentPageState extends State<DepartmentPage> {
  String get id => widget.id;
  late String tab = widget.tab == 'records' ? 'members' : (widget.tab ?? 'members');

  /// What this person may see of a department besides its members: Meetings and Requests.
  List<(String, String)> _tabs(SchoolCtx s) => [
    ('members', 'Members'),
    if (s.access.anywhere('dept_meetings', 'list')) ('meetings', 'Meetings'),
    if (s.access.anywhere('purchases', 'list') || s.access.anywhere('purchases', 'create')) ('requests', 'Requests'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final key = bytesOf(id);
    return SchoolWatch(
      tables: {...peopleTables, 'dept_records', 'dept_meetings'},
      query: (db, s) => (
        d: db.first('SELECT name, description, parent FROM departments WHERE id = ?', [key]),
        members: deptMembers(db, id),
        under: db.select('SELECT id, name FROM departments WHERE parent = ? ORDER BY name', [key]),
        roles: db.count('SELECT count(*) FROM relations WHERE kind = 1 AND holder = ?', [key]),
        staff: db.count('SELECT count(*) FROM staff WHERE user NOT IN (SELECT staff FROM assignments WHERE department = ?)', [key]),
        records: db.count('SELECT count(*) FROM dept_records WHERE department = ?', [key]),
      ),
      builder: (context, x) {
        final d = x.d;
        if (d == null) {
          return const DrillPage(title: 'Department', children: [Note('This department is no longer on this device.', tint: Tint.muted)]);
        }
        final name = d['name'] as String;
        final a = s.access;
        final here = (scope: Scope.department, object: id);
        final canAdd = a.can('assignments', 'add', [here]) && x.staff > 0;
        final parent = d['parent'] == null ? null : hexOf(d['parent']);
        final tabs = _tabs(s);
        final shown = tabs.any((t) => t.$1 == tab) ? tab : 'members';
        final add = switch (shown) {
          'members' when canAdd => AddAction('Add someone', () => addToThisDepartment(context, dept: id, deptName: name), icon: LucideIcons.userPlus),
          'meetings' when a.canFully('dept_meetings', 'plan', [here]) => AddAction('Plan a meeting', () => planMeeting(context, id, name), icon: LucideIcons.calendarPlus),
          'requests' when mayAsk(s) => AddAction('Ask for something', () => askFinance(context, id, name), icon: LucideIcons.filePlus),
          _ => null,
        };
        return DrillPage(
          title: name, named: true,
          subtitle: parent == null ? (d['description'] as String?) : 'Under ${departmentPath(s.db, parent)}',
          fab: phoneAdd(context, add),
          actions: [
            if (a.can('departments', 'edit', [here])) DeptIcon(icon: LucideIcons.pencil, tooltip: 'Rename or describe', onPressed: () => _edit(context, name, d['description'] as String?)),
            if (a.anywhere('departments', 'move')) DeptIcon(icon: LucideIcons.folderInput, tooltip: 'Put under another department', onPressed: () => _move(context, name, parent)),
            if (a.anywhere('departments', 'delete'))
              Padding(
                padding: EdgeInsets.only(right: isWide(context) ? 0 : 8),
                child: DeptIcon(icon: LucideIcons.trash2, tooltip: 'Delete $name', danger: true, onPressed: () => _delete(context, name, x.under.length, x.members.length, x.roles)),
              ),
          ],
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: TabsRow(
                tabs: tabs.length > 1 ? Segments<String>(items: tabs, value: shown, expand: false, onChanged: (v) => setState(() => tab = v)) : null,
                add: add,
              ),
            ),
            if (shown == 'meetings') DepartmentMeetings(dept: id, name: name),
            if (shown == 'requests') DepartmentRequests(dept: id, name: name),
            if (shown == 'members') ..._members(context, s, x, name, parent, d['description'] as String?, here),
          ],
        );
      },
    );
  }

  List<Widget> _members(BuildContext context, SchoolCtx s, dynamic x, String name, String? parent, String? description, Place here) {
    final a = s.access;
    final List<DeptMember> people = x.members;
    final canRank = mayRank(s, id);
    final canRemove = a.can('assignments', 'remove', [here]);
    final canAdd = a.can('assignments', 'add', [here]) && (x.staff as int) > 0;
    return [
      if (parent != null && description != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(description, style: Ex.text(size: 14, color: kMuted))),
      ManagedList<DeptMember>(
        id: 'department-members',
        what: 'members',
        rowsFor: (f) => people,
        keyOf: (m) => m.id,
        actions: [
          if (canRemove)
            BulkAction<DeptMember>(
              icon: Icons.person_remove_outlined,
              label: 'Take out',
              danger: true,
              done: 'taken out',
              reason: (m) => m.rank != Rank.member && !canRank ? 'only someone who may choose heads and deputies takes them out' : null,
              ask: BulkAsk(title: 'Take out of $name?', yes: 'Take out', names: (m) => m.name),
              run: (m) async {
                s.sync.act(
                  'assignments',
                  'remove',
                  AssignmentsRemove(staff: bytesOf(m.id), department: bytesOf(id)),
                  what: 'Take ${m.name} out of $name',
                  local: (l) => l.remove('assignments', {'staff': bytesOf(m.id), 'department': bytesOf(id)}),
                );
                return null;
              },
            ),
        ],
        empty: Group(title: 'Members', top: 18, empty: a.can('assignments', 'list', [here]) ? 'Nobody in this department yet.' : 'Who is in this department is not shown to you.', children: const []),
        builder: (context, members, sel) => Group(
          title: 'Members',
          count: members.length,
          top: 18,
          children: [
            for (final m in members)
              SelectableItem(
                id: m.id,
                item: Item(
                  icon: Icons.person_outline,
                  leading: UserPhoto(user: m.id, name: m.name, size: 40),
                  title: m.name,
                  tag: rankTag(m.rank),
                  tagTint: rankTint(m.rank),
                  meta: m.title ?? 'Staff',
                  onTap: () => go(context, PersonPage(user: m.id)),
                  trailing: canRank || mayTakeOut(s, id, m)
                      ? DeptIcon(
                          icon: Icons.more_horiz,
                          tooltip: 'Change what ${m.name} is, or take out',
                          onPressed: () => departmentMember(context, user: m.id, name: m.name, dept: id, deptName: name, rank: m.rank),
                        )
                      : null,
                ),
              ),
          ],
        ),
      ),
      if (canAdd && people.isEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Align(alignment: Alignment.centerLeft, child: DeptButton('Add someone', icon: LucideIcons.userPlus, onPressed: () => addToThisDepartment(context, dept: id, deptName: name)))),
      if ((x.under as List).isNotEmpty || a.anywhere('departments', 'create'))
        Group(
          title: 'Within $name',
          count: (x.under as List).length,
          empty: 'No department sits under this one.',
          top: 24,
          trailing: a.anywhere('departments', 'create')
              ? MakeAnchor(
                  make: const Make('departments'),
                  onManual: () => createDepartment(context, parent: id),
                  manualTip: 'Create a department under $name',
                  builder: (c, press) => DeptIcon(icon: departmentAddIcon, tooltip: 'Create a department under $name', onPressed: press),
                )
              : null,
          children: [
            for (final u in (x.under as List<Map<String, Object?>>)) Item(icon: departmentIcon, title: u['name'] as String, onTap: () => go(context, DepartmentPage(id: hexOf(u['id'])))),
          ],
        ),
      if ((x.roles as int) > 0) Padding(padding: const EdgeInsets.only(top: 14), child: Note('${plural(x.roles as int, 'role')} given to $name reach everyone in it.', tint: Tint.muted)),
      if ((x.records as int) > 0)
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: InkWell(
            onTap: () => go(context, DepartmentRecordsPage(dept: id, name: name)),
            borderRadius: BorderRadius.circular(Rad.button),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined, size: 18, color: kMuted),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${plural(x.records as int, 'record')} written before', style: Ex.text(size: 13.5, color: kMuted))),
                  Text('Read', style: Ex.text(size: 13.5, color: Ex.tealInk, weight: FontWeight.w600)),
                  const Icon(Icons.chevron_right, size: 18, color: Ex.faint),
                ],
              ),
            ),
          ),
        ),
    ];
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

  Future<void> _delete(BuildContext context, String name, int under, int members, int roles) async {
    final s = School.of(context);
    if (under > 0) {
      await inform(
        context,
        title: '$name can\'t be deleted yet',
        body: '${plural(under, 'department')} ${under == 1 ? 'sits' : 'sit'} under it. Move or delete ${under == 1 ? 'it' : 'them'} first.',
      );
      return;
    }
    final goes = [if (members > 0) '${plural(members, 'member')} leave it', if (roles > 0) '${plural(roles, 'role')} given through it end'];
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
        for (final m in s.db.select('SELECT staff FROM assignments WHERE department = ?', [bytesOf(id)])) {
          l.remove('assignments', {'staff': m['staff'], 'department': bytesOf(id)});
        }
        l.remove('departments', {'id': bytesOf(id)});
      },
    );
    done('$name deleted.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }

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
      if (s.db.count('SELECT count(*) FROM departments WHERE name = ?', [name]) > 0) {
        throw ApiError(409, 'name_taken', 'There is already a department called $name.');
      }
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

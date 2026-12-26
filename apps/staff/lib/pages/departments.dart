// Departments: teams of staff, nested, with heads. A head holds the Department head role there automatically.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'blocks.dart';
import 'staff_shared.dart';

class DepartmentsPage extends StatefulWidget {
  const DepartmentsPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<DepartmentsPage> createState() => _DepartmentsPageState();
}

class _DepartmentsPageState extends State<DepartmentsPage> {
  late final _panel = RoutePanel(this);
  final _list = Fetched(api.departments);
  bool _newPending = false;

  RouteArgs get args => widget.args;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant DepartmentsPage old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _panel.dispose();
    _list.dispose();
    super.dispose();
  }

  void _sync() {
    _panel.show(
      args.p('id'),
      title: 'Department details',
      body: (id) => DepartmentDetail(id: id, all: () => _list.data ?? const [], onChanged: _reload, onLeave: _panel.close, onAdd: _create),
      closeTo: () => '/departments',
    );
    if (args.q('new') == null) {
      _newPending = false;
    } else if (!_newPending && session.canAny('departments', 'create')) {
      _newPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(withQuery(args.p('id') == null ? '/departments' : '/departments/${args.p('id')}', {...args.query, 'new': null}));
        _create();
      });
    }
  }

  void _reload() {
    _list.load(quiet: true);
    session.refreshDepartments();
  }

  Future<void> _create([String parent = '']) async {
    String? id;
    final ok = await openForm(
      context,
      title: 'Add a department',
      submit: 'Add department',
      fields: [
        const FieldSpec('name', 'Name', required: true, max: 80),
        const FieldSpec('description', 'What it does', type: FieldType.textarea, max: 500),
        FieldSpec(
          'parent',
          'Inside',
          type: FieldType.select,
          value: parent,
          options: [('', 'Nothing (top level)'), for (final d in _list.data ?? const <Json>[]) (d.str('id'), d.str('name'))],
        ),
      ],
      onSubmit: (v) async {
        final r = await api.createDepartment(name: v.text('name')!, description: v.text('description'), parent: v.text('parent'));
        id = r.s('id');
      },
    );
    if (!ok || !mounted) return;
    toast('Department added');
    _reload();
    if (id != null) context.go('/departments/$id');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, _list]),
    builder: (context, _) {
      final all = _list.data;
      return SingleChildScrollView(
        child: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHead(
                title: 'Departments',
                sub: all == null ? 'Loading…' : '${n(all.length)} departments',
                actions: [
                  if (session.canAny('departments', 'create'))
                    Tip(icon: LucideIcons.layersPlus, label: 'Add a department', primary: true, onPressed: () => _create()),
                ],
              ),
              FetchedView<List<Json>>(fetched: _list, rows: 4, builder: (c, list) => _rows(list)),
            ],
          ),
        ),
      );
    },
  );

  Widget _rows(List<Json> all) {
    // Only top-level departments here; the ones inside open from their parent's sheet.
    final tops = all.where((d) => d.s('parent') == null || !all.any((x) => x.str('id') == d.str('parent'))).toList();
    if (tops.isEmpty) {
      return EmptyState(
        icon: Icons.apartment_outlined,
        title: 'No departments yet',
        action: session.canAny('departments', 'create')
            ? Tip(icon: LucideIcons.layersPlus, label: 'Add a department', primary: true, onPressed: () => _create())
            : null,
      );
    }
    String nameOf(String id) => all.where((d) => d.str('id') == id).map((d) => d.str('name')).firstOrNull ?? '—';
    return Column(
      children: [
        Group(
          children: [
            for (final d in tops)
              DepartmentRow(
                d: d,
                all: all,
                selected: args.p('id') == d.str('id'),
                sub: d.s('description') ?? (d.s('parent') != null ? 'Inside ${nameOf(d.str('parent'))}' : 'No description'),
              ),
          ],
        ),
      ],
    );
  }
}

int _inside(List<Json> all, String id) => all.where((x) => x.s('parent') == id).length;

/// A department in a list: icon, name, a line under it, how many are inside and its member count.
class DepartmentRow extends StatelessWidget {
  const DepartmentRow({super.key, required this.d, required this.all, required this.sub, this.selected = false, this.counts = true});
  final Json d;
  final List<Json> all;
  final String sub;
  final bool selected;

  /// Counts on the right (the page list) rather than in the line under the name (the sheet).
  final bool counts;
  @override
  Widget build(BuildContext context) {
    final inside = _inside(all, d.str('id'));
    return LineTile(
      selected: selected,
      onTap: () => context.go('/departments/${d.str('id')}'),
      leading: const RowIcon(Icons.apartment_outlined),
      title: Text(d.str('name')),
      subtitle: Text(sub),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (counts) ...[
            if (inside > 0) Text('${n(inside)} inside ·', style: Ex.mutedSmall),
            if (inside > 0) const SizedBox(width: 4),
            Text(plural(d.i('members'), 'member'), style: Ex.mutedSmall),
            const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }
}

/// One department: its members and heads, with edit, add, remove and head changes gated on the department chain.
class DepartmentDetail extends StatefulWidget {
  const DepartmentDetail({super.key, required this.id, required this.all, required this.onChanged, required this.onLeave, required this.onAdd});
  final String id;
  final void Function(String parent) onAdd;
  final List<Json> Function() all;
  final VoidCallback onChanged;
  final VoidCallback onLeave;
  @override
  State<DepartmentDetail> createState() => _DepartmentDetailState();
}

class _DepartmentDetailState extends State<DepartmentDetail> {
  late final _d = Fetched(() => api.department(widget.id));
  bool _busy = false;

  List<Place> get _chain => session.departmentChain(widget.id);

  @override
  void dispose() {
    _d.dispose();
    super.dispose();
  }

  Future<void> _changed() async {
    await _d.load(quiet: true);
    widget.onChanged();
  }

  Future<void> _edit(Json d) async {
    final ok = await openForm(
      context,
      title: 'Edit department',
      submit: 'Update',
      fields: [
        FieldSpec('name', 'Name', required: true, max: 80, value: d.str('name')),
        FieldSpec('description', 'What it does', type: FieldType.textarea, max: 500, value: d.s('description') ?? ''),
        FieldSpec(
          'parent',
          'Inside',
          type: FieldType.select,
          value: d.s('parent') ?? '',
          options: [('', 'Nothing (top level)'), for (final x in widget.all().where((x) => x.str('id') != d.str('id'))) (x.str('id'), x.str('name'))],
        ),
      ],
      onSubmit: (v) => api.updateDepartment(d.str('id'), {'name': v.text('name'), 'description': v.text('description'), 'parent': v.text('parent')}),
    );
    if (!ok) return;
    toast('Department updated');
    await _changed();
  }

  /// Runs a quick change with its error as a toast.
  Future<void> _act(Future<void> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add(Json d, List<Json> addable) async {
    final picked = await showSheet<String>(
      context,
      (c) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Add to ${d.str('name')}', style: Ex.heading(size: 19))),
                Tip(icon: Icons.close, label: 'Close', size: 18, onPressed: () => Navigator.of(c).pop()),
              ],
            ),
            const SizedBox(height: 12),
            if (addable.isEmpty)
              Text('Everyone is already in this department.', style: Ex.mutedSmall)
            else
              Group(
                children: [
                  for (final s in addable)
                    LineTile(
                      dense: true,
                      leading: PersonAvatar(name: s.str('name'), id: s.s('id'), size: 32),
                      title: Text(s.str('name')),
                      subtitle: Text(s.str('title')),
                      onTap: () => Navigator.of(c).pop(s.str('id')),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    await _act(() async {
      await api.setMember(d.str('id'), picked);
      toast('Member added');
      await _changed();
    });
  }

  Future<void> _toggleHead(Json d, Json m) => _act(() async {
    final head = m.b('head');
    await api.setMember(d.str('id'), m.str('id'), head: !head);
    toast(head ? '${m.str('name')} is no longer head' : '${m.str('name')} now heads ${d.str('name')}');
    await _changed();
  });

  Future<void> _remove(Json d, Json m) async {
    final ok = await confirmAction(
      context,
      title: 'Remove ${m.str('name')}?',
      body: 'They leave ${d.str('name')} and lose any role the department holds.',
      action: 'Remove',
      run: () => api.removeMember(d.str('id'), m.str('id')),
    );
    if (!ok) return;
    toast('${m.str('name')} removed from ${d.str('name')}');
    await _changed();
  }

  bool _canAdd(List<Place> chain) => session.can('departments', 'add member', chain) && session.staffList.value.isNotEmpty;

  @override
  Widget build(BuildContext context) => FetchedView<Json>(
    fetched: _d,
    height: 44,
    builder: (context, d) =>
        ListenableBuilder(listenable: Listenable.merge([session, session.staffList, session.departmentList]), builder: (context, _) => _body(d)),
  );

  Widget _body(Json d) {
    final chain = _chain;
    final members = d.list('members');
    final all = widget.all();
    final parent = d.s('parent') == null ? null : all.where((x) => x.str('id') == d.str('parent')).firstOrNull;
    final children = all.where((x) => x.s('parent') == d.str('id')).toList();
    final canCreate = session.canAny('departments', 'create');
    final addable = session.staffList.value.where((s) => s.i('status') < 3 && !members.any((m) => m.str('id') == s.str('id'))).toList();
    final canHead = session.can('departments', 'set head', chain);
    final canRemove = session.can('departments', 'remove member', chain);
    return PanelBody(
      children: [
        if (parent != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => context.go('/departments/${parent.str('id')}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.chevronLeft, size: 16, color: Ex.tealInk),
                      const SizedBox(width: 4),
                      Text(
                        parent.str('name'),
                        style: Ex.text(size: 15, weight: FontWeight.w600, color: Ex.tealInk),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        PanelHead(
          leading: RowIcon(LucideIcons.building, size: isWide(context) ? 56 : 72),
          title: d.str('name'),
          lines: [Text(d.s('description') ?? 'Department')],
        ),
        Toolbar(
          children: [
            if (session.can('departments', 'edit', chain)) Tip(icon: LucideIcons.pencil, label: 'Edit', onPressed: () => _edit(d)),
            if (session.canAny('relations', 'assign role'))
              Tip(
                icon: LucideIcons.key,
                label: 'Grant role',
                onPressed: () {
                  widget.onLeave();
                  context.go('/roles?grant=1&department=${d.str('id')}');
                },
              ),
            if (session.can('departments', 'delete', chain))
              Tip(
                icon: LucideIcons.trash2,
                label: 'Delete',
                danger: true,
                onPressed: () async {
                  final ok = await confirmAction(
                    context,
                    title: 'Delete ${d.str('name')}?',
                    body: 'Its members leave it, and roles held through it end. This cannot be undone.',
                    action: 'Delete department',
                    run: () => api.deleteDepartment(d.str('id')),
                  );
                  if (!ok) return;
                  toast('${d.str('name')} deleted');
                  widget.onChanged();
                  widget.onLeave();
                },
              ),
          ],
        ),
        KeyFacts([
          KeyFact('Members', n(members.length)),
          KeyFact(
            'Head',
            members.where((m) => m.b('head')).map((m) => m.str('name')).firstOrNull ?? 'None',
            tone: members.any((m) => m.b('head')) ? null : Tone.wait,
          ),
          if (children.isNotEmpty) KeyFact('Inside', n(children.length)),
        ]),
        if (children.isNotEmpty || canCreate)
          DrawerBlock(
            title: 'Departments inside',
            count: children.length,
            empty: 'None yet.',
            trailing: canCreate
                ? Tip(icon: LucideIcons.layersPlus, label: 'Add a department inside', size: 16, onPressed: () => widget.onAdd(d.str('id')))
                : null,
            children: [
              for (final c in children)
                DepartmentRow(
                  d: c,
                  all: all,
                  counts: false,
                  sub: [plural(c.i('members'), 'member'), if (_inside(all, c.str('id')) > 0) '${n(_inside(all, c.str('id')))} inside'].join(' · '),
                ),
            ],
          ),
        DrawerBlock(
          title: 'Members',
          count: members.length,
          empty: 'Nobody yet.',
          // Adding is a + at the section's edge that opens a picker (Geek, Dec 21), not a select in the list.
          trailing: _canAdd(chain) ? Tip(icon: LucideIcons.userPlus, label: 'Add member', size: 16, onPressed: _busy ? null : () => _add(d, addable)) : null,
          children: [
            for (final (i, m) in members.indexed)
              LineItem(
                last: i == members.length - 1,
                leading: PersonAvatar(name: m.str('name'), id: m.s('id'), size: 32),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canHead)
                      Tip(
                        icon: LucideIcons.crown,
                        label: m.b('head') ? 'Stop heading' : 'Make head',
                        size: 16,
                        primary: m.b('head'),
                        onPressed: _busy ? null : () => _toggleHead(d, m),
                      ),
                    if (canHead && canRemove) const SizedBox(width: 6),
                    if (canRemove) Tip(icon: LucideIcons.x, label: 'Remove from department', size: 16, onPressed: () => _remove(d, m)),
                  ],
                ),
                children: [
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(m.str('name'), style: Ex.text(size: 15)),
                      if (m.b('head')) const ToneChip('Head', tone: Tone.info),
                    ],
                  ),
                  Text(m.str('title'), style: Ex.mutedSmall),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

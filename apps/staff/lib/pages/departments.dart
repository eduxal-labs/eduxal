// Departments: teams of staff, nested, with heads. A head holds the Department head role there automatically.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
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
      body: (id) => DepartmentDetail(id: id, all: () => _list.data ?? const [], onChanged: _reload, onLeave: _panel.close),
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

  Future<void> _create() async {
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
          value: '',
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

  /// Parents first, children indented under them.
  List<(Json, int)> _ordered(List<Json> all) {
    final out = <(Json, int)>[];
    final seen = <String>{};
    void walk(String? parent, int depth) {
      for (final d in all.where((x) => x.s('parent') == parent)) {
        out.add((d, depth));
        seen.add(d.str('id'));
        if (depth < 6) walk(d.str('id'), depth + 1);
      }
    }

    walk(null, 0);
    for (final d in all) {
      if (!seen.contains(d.str('id'))) out.add((d, 0));
    }
    return out;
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
                    FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add, size: 18), label: const Text('Add a department')),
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
    if (all.isEmpty) return const EmptyState(icon: Icons.apartment_outlined, title: 'No departments yet');
    String nameOf(String id) => all.where((d) => d.str('id') == id).map((d) => d.str('name')).firstOrNull ?? '—';
    final indent = isWide(context) ? 28.0 : 16.0;
    return Column(
      children: [
        for (final (d, depth) in _ordered(all))
          LineTile(
            selected: args.p('id') == d.str('id'),
            onTap: () => context.go('/departments/${d.str('id')}'),
            leading: Padding(
              padding: EdgeInsets.only(left: depth * indent),
              child: const RowIcon(Icons.apartment_outlined),
            ),
            title: Text(d.str('name')),
            subtitle: Text(d.s('description') ?? (d.s('parent') != null ? 'Inside ${nameOf(d.str('parent'))}' : 'Top level')),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(plural(d.i('members'), 'member'), style: Ex.mutedSmall),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 20, color: Ex.faint),
              ],
            ),
          ),
      ],
    );
  }
}

/// One department: its members and heads, with edit, add, remove and head changes gated on the department chain.
class DepartmentDetail extends StatefulWidget {
  const DepartmentDetail({super.key, required this.id, required this.all, required this.onChanged, required this.onLeave});
  final String id;
  final List<Json> Function() all;
  final VoidCallback onChanged;
  final VoidCallback onLeave;
  @override
  State<DepartmentDetail> createState() => _DepartmentDetailState();
}

class _DepartmentDetailState extends State<DepartmentDetail> {
  late final _d = Fetched(() => api.department(widget.id));
  String _adding = '';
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
      submit: 'Save',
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
    toast('Department saved');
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

  Future<void> _add(Json d) => _act(() async {
    if (_adding.isEmpty) return;
    await api.setMember(d.str('id'), _adding);
    setState(() => _adding = '');
    toast('Member added');
    await _changed();
  });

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
    toast('Removed');
    await _changed();
  }

  @override
  Widget build(BuildContext context) => FetchedView<Json>(
    fetched: _d,
    height: 44,
    builder: (context, d) => ListenableBuilder(listenable: Listenable.merge([session, session.staffList]), builder: (context, _) => _body(d)),
  );

  Widget _body(Json d) {
    final chain = _chain;
    final members = d.list('members');
    final parent = d.s('parent') == null ? null : widget.all().where((x) => x.str('id') == d.str('parent')).map((x) => x.str('name')).firstOrNull;
    final addable = session.staffList.value.where((s) => s.i('status') < 3 && !members.any((m) => m.str('id') == s.str('id'))).toList();
    final canHead = session.can('departments', 'set head', chain);
    final canRemove = session.can('departments', 'remove member', chain);
    return PanelBody(
      children: [
        PanelHead(
          leading: const RowIcon(Icons.apartment_outlined, size: 52),
          title: d.str('name'),
          lines: [Text(d.s('description') ?? 'No description'), if (d.s('parent') != null) Text('Inside ${parent ?? ''}')],
        ),
        Toolbar(
          children: [
            if (session.can('departments', 'edit', chain)) Tip(icon: Icons.edit_outlined, label: 'Edit department', onPressed: () => _edit(d)),
            if (session.canAny('relations', 'assign role'))
              OutlinedButton.icon(
                onPressed: () {
                  widget.onLeave();
                  context.go('/roles?tab=holders&grant=1&department=${d.str('id')}');
                },
                icon: const Icon(Icons.key_outlined, size: 18),
                label: const Text('Grant a role to this department'),
              ),
          ],
        ),
        DetailBlock(
          title: 'Members',
          count: members.length,
          empty: 'Nobody yet.',
          children: [
            for (final m in members)
              LineTile(
                dense: true,
                leading: PersonAvatar(name: m.str('name'), id: m.s('id'), size: 32),
                title: Row(
                  children: [
                    Flexible(child: Text(m.str('name'), overflow: TextOverflow.ellipsis)),
                    if (m.b('head')) ...[const SizedBox(width: 8), const ToneChip('Head', tone: Tone.info)],
                  ],
                ),
                subtitle: Text(m.str('title')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canHead)
                      IconButton(
                        tooltip: m.b('head') ? 'Stop heading' : 'Make head',
                        onPressed: _busy ? null : () => _toggleHead(d, m),
                        isSelected: m.b('head'),
                        icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                        selectedIcon: const Icon(Icons.workspace_premium, size: 18, color: Ex.tealInk),
                        style: IconButton.styleFrom(
                          side: const BorderSide(color: Ex.line3),
                          backgroundColor: m.b('head') ? Ex.tealSoft : Ex.white,
                        ),
                      ),
                    if (canHead && canRemove) const SizedBox(width: 6),
                    if (canRemove) Tip(icon: Icons.close, label: 'Remove from department', size: 18, onPressed: () => _remove(d, m)),
                  ],
                ),
              ),
            if (session.can('departments', 'add member', chain) && session.staffList.value.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectBox<String>(
                        label: 'Staff member to add',
                        value: _adding,
                        options: [('', 'Add a staff member…'), for (final s in addable) (s.str('id'), '${s.str('name')} · ${s.str('title')}')],
                        onChanged: (v) => setState(() => _adding = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _adding.isEmpty || _busy ? null : () => _add(d),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

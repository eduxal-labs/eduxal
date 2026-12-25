// Staff: everyone who works for Eduxal. Hire, edit titles, pause, record leaving, and see roles.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../names.dart';
import '../route_args.dart';
import '../session.dart';
import 'blocks.dart';
import 'hire_dialog.dart';
import 'roles_grant.dart' show readable, relName, ruleScopeName;
import 'schools_kit.dart' show FilterBar, SelectFilter;
import 'staff_shared.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  late final _panel = RoutePanel(this);
  late Fetched<List<Json>> _list = _fetch();
  String? _loadedFor;
  bool _newPending = false;

  RouteArgs get args => widget.args;
  String get _show => args.q('show') ?? 'current';
  String? get _department => args.q('department');

  Fetched<List<Json>> _fetch() {
    _loadedFor = _department ?? '';
    return Fetched(() => api.staff(_department));
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant StaffPage old) {
    super.didUpdateWidget(old);
    if ((_department ?? '') != _loadedFor) {
      _list.dispose();
      _list = _fetch();
    }
    _sync();
  }

  @override
  void dispose() {
    _panel.dispose();
    _list.dispose();
    super.dispose();
  }

  /// Opens the detail named by the route, and the hire form for ?new=1.
  void _sync() {
    _panel.show(
      args.p('id'),
      title: 'Staff details',
      body: (id) => StaffDetail(id: id, onChanged: _reload, onLeave: _panel.close),
      closeTo: () => withQuery('/staff', args.query),
    );
    if (args.q('new') == null) {
      _newPending = false;
    } else if (!_newPending && session.canAny('employments', 'hire')) {
      _newPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(withQuery(_path, {...args.query, 'new': null}));
        _hire();
      });
    }
  }

  String get _path => args.p('id') == null ? '/staff' : '/staff/${args.p('id')}';

  void _reload() {
    _list.load(quiet: true);
    session.refreshStaff();
  }

  void _filter(String key, String? value) => context.go(withQuery(_path, {...args.query, key: value}));

  Future<void> _hire() async {
    final id = await showHire(context, department: _department);
    if (id == null || !mounted) return;
    _reload();
    context.go(withQuery('/staff/$id', args.query));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, session.departmentList, _list]),
    builder: (context, _) {
      final all = _list.data;
      final current = all?.where((s) => s.i('status') < 3).length;
      final paused = all?.where((s) => s.i('status') == 2).length;
      final left = all?.where((s) => s.i('status') == 3).length;
      final deps = session.departmentList.value;
      final tabs = FilterTabs<String>(
        value: _show,
        options: [('current', 'Current', current), ('paused', 'Paused', paused), ('left', 'Left', left)],
        onChanged: (v) => _filter('show', v == 'current' ? null : v),
      );
      return SingleChildScrollView(
        child: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHead(
                title: 'Staff',
                sub: all == null ? 'Loading…' : '${n(current!)} people work at Eduxal',
                actions: [
                  if (session.canAny('employments', 'hire')) Tip(icon: LucideIcons.userPlus, label: 'Add a teacher or staff', primary: true, onPressed: _hire),
                ],
              ),
              if (deps.isEmpty) tabs,
              if (deps.isNotEmpty)
                FilterBar(
                  tabs: tabs,
                  children: [
                    SelectFilter(
                      label: 'Department',
                      value: _department ?? '',
                      options: [('', 'All departments'), for (final d in deps) (d.str('id'), d.str('name'))],
                      onChanged: (v) => _filter('department', v.isEmpty ? null : v),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              FetchedView<List<Json>>(fetched: _list, rows: 6, builder: (c, list) => _rows(list)),
            ],
          ),
        ),
      );
    },
  );

  Widget _rows(List<Json> list) {
    final shown = list.where((s) {
      final st = s.i('status');
      return _show == 'left'
          ? st == 3
          : _show == 'paused'
          ? st == 2
          : st < 3;
    }).toList();
    if (shown.isEmpty) return const EmptyState(icon: Icons.badge_outlined, title: 'Nobody here');
    final wide = isWide(context);
    return Column(
      children: [
        Group(
          children: [
            for (final s in shown)
              LineTile(
                selected: args.p('id') == s.str('id'),
                onTap: () => context.go(withQuery('/staff/${s.str('id')}', args.query)),
                leading: PersonAvatar(name: s.str('name'), id: s.s('id'), photo: s.n('photo')),
                title: Text(s.str('name')),
                subtitle: Text('${s.str('title')}${s.s('license') != null ? ' · ${s.s('issuer') ?? 'licence'} ${s.str('license')}' : ''}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (wide) ...[Text(s.str('phone'), style: Ex.mutedSmall), const SizedBox(width: 14)],
                    StatusChip(label(staffStatus, s.n('status'))),
                    // Phones open the row with a tap; no chevron (as the web).
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// One staff member: facts, departments, roles held directly, and employment records.
class StaffDetail extends StatefulWidget {
  const StaffDetail({super.key, required this.id, required this.onChanged, required this.onLeave});
  final String id;
  final VoidCallback onChanged;

  /// Closes the panel before going to another page.
  final VoidCallback onLeave;
  @override
  State<StaffDetail> createState() => _StaffDetailState();
}

class _StaffDetailState extends State<StaffDetail> {
  late final _s = Fetched(() => api.staffMember(widget.id));

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  Future<void> _changed() async {
    await _s.load(quiet: true);
    widget.onChanged();
  }

  void _goTo(String path) {
    widget.onLeave();
    context.go(path);
  }

  Future<void> _editTitle(Json s) async {
    final ok = await openForm(
      context,
      title: 'Edit job title',
      submit: 'Update',
      fields: [FieldSpec('title', 'Job title', required: true, max: 100, value: s.str('title'))],
      onSubmit: (v) => api.updateStaff(s.str('id'), {'title': v.text('title')}),
    );
    if (!ok) return;
    toast('Job title updated');
    await _changed();
  }

  Future<void> _pause(Json s) async {
    final paused = s.i('status') == 2;
    final ok = await confirmAction(
      context,
      title: paused ? 'Resume ${s.str('name')}?' : 'Pause ${s.str('name')}?',
      body: paused ? 'Their roles apply again at once.' : 'They keep their roles but hold no access while paused.',
      action: paused ? 'Resume' : 'Pause',
      danger: !paused,
      run: () => api.updateStaff(s.str('id'), {'status': paused ? 1 : 2}),
    );
    if (!ok) return;
    toast(paused ? 'Resumed' : 'Paused');
    await _changed();
  }

  Future<void> _leave(Json s) async {
    final kinds = [if (session.can('employments', 'record quit')) ('2', 'They quit'), if (session.can('employments', 'fire')) ('1', 'Let go')];
    final ok = await openForm(
      context,
      title: '${s.str('name')} is leaving',
      intro: 'This removes every role and department they hold. It cannot be undone; hiring them again starts fresh.',
      submit: 'Record leaving',
      danger: true,
      fields: [
        FieldSpec('kind', 'Why', type: FieldType.select, required: true, value: kinds.firstOrNull?.$1, options: kinds),
        const FieldSpec('reason', 'Note', type: FieldType.textarea, max: 1000),
        const FieldSpec('effective', 'Last day', type: FieldType.date, hint: 'Leave empty for today.'),
      ],
      onSubmit: (v) {
        final at = v.ms('effective');
        // Midday on the chosen day, as the web app does, so time zones cannot move it a day.
        return api.leave(s.str('id'), kind: int.parse(v.text('kind')!), reason: v.text('reason'), effective: at == null ? null : at + day ~/ 2);
      },
    );
    if (!ok) return;
    toast('Leaving recorded');
    await _changed();
  }

  Future<void> _revoke(Json s, Json r) async {
    final ok = await confirmAction(
      context,
      title: 'Take ${r.str('name')} from ${s.str('name')}?',
      body: 'They lose what this role allows there at once.',
      action: 'Revoke role',
      run: () => api.revoke(role: r.str('role'), scope: r.i('scope'), object: r.str('object'), kind: 0, holder: s.str('id')),
    );
    if (!ok) return;
    toast('${r.str('name')} taken from ${s.str('name')}');
    await _changed();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _s,
    builder: (context, _) {
      final e = _s.error;
      // Staff permissions held on a curriculum or department reach only the staff related to it.
      if (_s.data == null && e is ApiError && e.status == 403) {
        return const PanelBody(
          children: [
            EmptyState(icon: LucideIcons.lock, title: 'Outside what you can see', body: 'You can only open staff who work under the places you look after.'),
          ],
        );
      }
      return FetchedView<Json>(
        fetched: _s,
        rows: 6,
        height: 44,
        builder: (context, s) => ListenableBuilder(listenable: session, builder: (context, _) => _body(s)),
      );
    },
  );

  Widget _body(Json s) {
    final self = myId(session.account) == s.str('id');
    final status = s.i('status');
    return PanelBody(
      children: [
        PanelHead(
          leading: PersonAvatar(name: s.str('name'), id: s.s('id'), photo: s.n('photo'), size: isWide(context) ? 56 : 72),
          title: s.str('name'),
          lines: [Text('${s.str('title')} · ${s.str('phone')}')],
          chips: [StatusChip(label(staffStatus, status))],
        ),
        NeedsAttention([
          if (status == 2) (text: 'Paused', tone: Tone.wait),
          if (status < 3 && s.list('roles').isEmpty && s.list('departments').isEmpty) (text: 'No roles or departments yet', tone: Tone.wait),
        ]),
        if (status < 3)
          Toolbar(
            children: [
              if (session.canAny('staff', 'edit title')) Tip(icon: LucideIcons.pencil, label: 'Job title', onPressed: () => _editTitle(s)),
              if (session.canAny('relations', 'assign role'))
                Tip(icon: LucideIcons.key, label: 'Grant role', onPressed: () => _goTo('/roles?grant=1&holder=${s.str('id')}')),
              if (!self && session.can('staff', 'change status'))
                Tip(icon: status == 2 ? LucideIcons.play : LucideIcons.pause, label: status == 2 ? 'Resume' : 'Pause', onPressed: () => _pause(s)),
              if (!self && (session.can('employments', 'fire') || session.can('employments', 'record quit')))
                Tip(icon: LucideIcons.doorOpen, label: 'Leaving', danger: true, onPressed: () => _leave(s)),
            ],
          ),
        KeyFacts([
          KeyFact('Departments', n(s.list('departments').length)),
          KeyFact('Roles', n(s.list('roles').length)),
          KeyFact('Staff since', date(s.n('created'))),
        ]),
        DrawerBlock(
          title: 'Departments',
          count: s.list('departments').length,
          empty: 'In no department.',
          children: [
            for (final (i, d) in s.list('departments').indexed)
              LineItem(
                last: i == s.list('departments').length - 1,
                trailing: d.b('head') ? const ToneChip('Head', tone: Tone.info) : null,
                children: [
                  session.canAny('departments', 'view')
                      ? LinkText(d.str('name'), onTap: () => _goTo('/departments/${d.str('id')}'))
                      : Text(d.str('name'), style: Ex.text(size: 15)),
                ],
              ),
          ],
        ),
        // Shown only when they have some (the web has no such block when empty).
        if (s.list('members').isNotEmpty)
          DrawerBlock(
            title: 'Relationships',
            count: s.list('members').length,
            empty: 'Not related to any curriculum, grade, subject or topic.',
            children: [
              for (final (i, m) in s.list('members').indexed)
                LineItem(
                  last: i == s.list('members').length - 1,
                  leading: const RowIcon(LucideIcons.bookOpen, size: 36),
                  trailing: ToneChip(relName(m.s('relationship')), tone: m.i('relation') == 1 ? Tone.info : Tone.off),
                  children: [
                    Text(m.s('name') ?? 'Removed', style: Ex.text(size: 15)),
                    Text(
                      '${readable(ruleScopeName(m.i('scope')))}${m.n('expires') != null && m.i('expires') > 0 ? ' · until ${date(m.n('expires'))}' : ''}',
                      style: Ex.mutedSmall,
                    ),
                  ],
                ),
            ],
          ),
        DrawerBlock(
          title: 'Roles held directly',
          count: s.list('roles').length,
          empty: 'No roles. Department roles and head roles apply on top.',
          children: [
            for (final (i, r) in s.list('roles').indexed)
              LineItem(
                last: i == s.list('roles').length - 1,
                leading: const RowIcon(LucideIcons.key, size: 36),
                trailing: session.canAny('relations', 'revoke role')
                    ? Tip(icon: LucideIcons.x, label: 'Revoke role', size: 16, onPressed: () => _revoke(s, r))
                    : null,
                children: [
                  Text(r.str('name'), style: Ex.text(size: 15, weight: FontWeight.w600)),
                  Row(
                    children: [
                      Flexible(
                        child: PlaceName(scope: r.i('scope'), object: r.str('object'), style: Ex.mutedSmall),
                      ),
                      if (r.n('expires') != null && r.i('expires') > 0) Text(' · until ${date(r.n('expires'))}', style: Ex.mutedSmall),
                    ],
                  ),
                ],
              ),
          ],
        ),
        DrawerBlock(
          title: 'Employment',
          empty: 'No records.',
          children: [
            for (final (i, e) in s.list('employments').indexed)
              LineItem(
                top: true,
                last: i == s.list('employments').length - 1,
                leading: SizedBox(width: 96, child: Text(date(e.n('effective')), style: Ex.mutedSmall)),
                children: [
                  Text(employmentKind[e.n('kind')] ?? '${e.n('kind')}', style: Ex.text(size: 15)),
                  if (e.s('reason') != null) Text(e.str('reason'), style: Ex.mutedSmall),
                ],
              ),
          ],
        ),
        InfoRows([
          ('Email', s.s('email') ?? '—'),
          ('Licence', s.s('license') == null ? '—' : '${s.str('license')}${s.s('issuer') != null ? ' · ${s.str('issuer')}' : ''}'),
        ]),
      ],
    );
  }
}

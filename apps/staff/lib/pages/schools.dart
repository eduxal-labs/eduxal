// Schools: list with filters, register a school with its owner, and a detail panel to edit it,
// change its status, add owners, set residency, pick its curriculums and see its billing.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import '../session.dart';
import 'school_payments.dart';
import 'school_register.dart';
import 'schools_kit.dart';
import 'staff_shared.dart' show showSheet;

const _statusTabs = [('', 'All', null), ('1', 'Active', null), ('0', 'Trial', null), ('2', 'Suspended', null), ('3', 'Closed', null)];

List<(String, String)> _countryOptions() => [for (final c in session.countries.value) (c.str('code'), c.str('name'))];

String _place(Json s) => [s.s('county'), session.countryName(s.str('country'))].where((x) => x != null && x.isNotEmpty).join(', ');

class SchoolsPage extends StatefulWidget {
  const SchoolsPage({super.key, this.args = const RouteArgs()});
  final RouteArgs args;
  @override
  State<SchoolsPage> createState() => _SchoolsPageState();
}

class _SchoolsPageState extends State<SchoolsPage> {
  RouteArgs get a => widget.args;
  late final Paged _list = Paged(
    (before) => api.schools(status: int.tryParse(a.q('status') ?? ''), q: _nz(a.q('q')), country: _nz(a.q('country')), kind: int.tryParse(a.q('kind') ?? ''), test: int.tryParse(a.q('test') ?? ''), limit: 50, before: before),
  )..addListener(_rebuild);
  late final RoutedPanel _panel = RoutedPanel(
    this,
    title: (_) => 'School details',
    closeTo: () => withQuery('/schools', a.query),
    builder: (c, id) => SchoolDetail(id: id, onChanged: () => _list.load(quiet: true), leave: _panel.leave),
  );

  static String? _nz(String? s) => s == null || s.isEmpty ? null : s;
  String _filters(RouteArgs x) => '${x.q('status')}|${x.q('q')}|${x.q('country')}|${x.q('kind')}|${x.q('test')}';
  void _rebuild() => setState(() {});

  @override
  void initState() {
    super.initState();
    _list.load();
    session.countries.addListener(_rebuild);
    _maybeNew();
  }

  @override
  void didUpdateWidget(covariant SchoolsPage old) {
    super.didUpdateWidget(old);
    if (_filters(old.args) != _filters(a)) _list.load();
    _maybeNew();
  }

  @override
  void dispose() {
    session.countries.removeListener(_rebuild);
    _list.dispose();
    _panel.dispose();
    super.dispose();
  }

  /// ?new=1 opens the register form (from the palette or the overview).
  bool _newPending = false;
  void _maybeNew() {
    if (_newPending || a.q('new') == null || !session.canAny('schools', 'register')) return;
    _newPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _newPending = false;
      if (!mounted) return;
      context.go(withQuery('/schools${a.p('id') == null ? '' : '/${a.p('id')}'}', a.query, {'new': null}));
      _register();
    });
  }

  void _set(Map<String, String?> changes) => context.go(withQuery('/schools', a.query, changes));

  Future<void> _register() async {
    final s = await showRegisterSchool(context);
    if (s == null) return;
    toast('${s.str('name')} registered');
    _list.load(quiet: true);
    if (mounted) context.go(withQuery('/schools/${s.str('id')}', a.query));
  }

  @override
  Widget build(BuildContext context) {
    _panel.sync(a.p('id'));
    final wide = isWide(context);
    final status = a.q('status') ?? '';
    final filtered = (a.q('q') ?? '').isNotEmpty || status.isNotEmpty || (a.q('country') ?? '').isNotEmpty || (a.q('kind') ?? '').isNotEmpty || (a.q('test') ?? '').isNotEmpty;
    final canRegister = session.canAny('schools', 'register');
    final sub = _list.loading
        ? 'Loading…'
        : '${n(_list.items.length)}${_list.next != null ? '+' : ''} schools${status.isEmpty ? '' : ' · ${label(schoolStatus, int.tryParse(status)).$1.toLowerCase()}'}';

    return PageScroll(
      onRefresh: _list.load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHead(
            title: 'Schools',
            sub: sub,
            actions: [if (canRegister) Tip(icon: LucideIcons.buildingComplexPlus, label: 'Register', primary: true, onPressed: _register)],
          ),
          FilterTabs<String>(value: status, options: _statusTabs, onChanged: (v) => _set({'status': v})),
          FilterBar(
            children: [
              SearchField(initial: a.q('q') ?? '', hint: 'Search by name or short name', onSearch: (v) => _set({'q': v})),
              SelectFilter(
                label: 'Country',
                value: a.q('country') ?? '',
                options: [('', 'All countries'), ..._countryOptions()],
                onChanged: (v) => _set({'country': v}),
              ),
              SelectFilter(
                label: 'Type',
                value: a.q('kind') ?? '',
                options: [('', 'All types'), for (final (v, l) in schoolKindChoices) (v, l)],
                onChanged: (v) => _set({'kind': v}),
              ),
              SelectFilter(
                label: 'Test',
                value: a.q('test') ?? '',
                options: const [('', 'All schools'), ('1', 'Test only'), ('0', 'Not Test')],
                onChanged: (v) => _set({'test': v}),
              ),
            ],
          ),
          if (_list.error != null)
            ErrorState(error: _list.error, retry: _list.load)
          else if (_list.loading)
            const Skeleton(rows: 6, height: 60)
          else if (_list.items.isEmpty)
            EmptyState(
              icon: Icons.school_outlined,
              title: filtered ? 'No schools match' : 'No schools yet',
              body: canRegister && !filtered ? 'Register the first school on Eduxal.' : null,
              action: canRegister && !filtered ? Tip(icon: LucideIcons.buildingComplexPlus, label: 'Register', primary: true, onPressed: _register) : null,
            )
          else ...[
            Group(
              children: [
                for (final s in _list.items)
                  LineTile(
                    selected: a.p('id') == s.str('id'),
                    leading: SchoolMark(name: s.str('name'), id: s.s('id'), size: 40),
                    title: Text(s.str('name')),
                    subtitle: Text('${schoolKindName(s.i('kind'))} · ${_place(s)} · ${s.str('slug')}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (wide)
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Text('since ${date(s.n('created'))}', style: Ex.mutedSmall),
                          ),
                        if (isTest(s)) const Padding(padding: EdgeInsets.only(right: 6), child: TestBadge()),
                        StatusChip(label(schoolStatus, s.n('status'))),
                      ],
                    ),
                    onTap: () => context.go(withQuery('/schools/${s.str('id')}', a.query)),
                  ),
              ],
            ),
            if (_list.next != null) ShowMore(busy: _list.more, onPressed: _list.loadMore),
          ],
        ],
      ),
    );
  }
}

// ---------- detail ----------

class SchoolDetail extends StatefulWidget {
  const SchoolDetail({super.key, required this.id, required this.onChanged, required this.leave});
  final String id;
  final VoidCallback onChanged;

  /// Closes the panel and opens another address.
  final void Function(String path) leave;
  @override
  State<SchoolDetail> createState() => _SchoolDetailState();
}

class _SchoolDetailState extends State<SchoolDetail> {
  final _overdue = ValueNotifier<List<Json>>(const []);
  final _channels = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _overdue.dispose();
    _channels.dispose();
    super.dispose();
  }

  Json? _s;
  Object? _error;
  List<Json>? _members;
  List<Json>? _catalog;

  @override
  void initState() {
    super.initState();
    _load();
    _loadMembers();
    if (session.canAny('adoptions', 'adopt curriculum')) {
      api.publicCurriculums().then((l) => mounted ? setState(() => _catalog = l) : null, onError: (_) {});
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final s = await api.school(widget.id);
      if (mounted) setState(() => _s = s);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _loadMembers() async {
    try {
      final m = await api.schoolMembers(widget.id);
      if (mounted) setState(() => _members = m);
    } catch (e) {
      if (mounted) setState(() => _members = const []);
    }
  }

  Future<void> _changed() async {
    await _load();
    widget.onChanged();
  }

  Future<void> _edit(Json s) => openForm(
    context,
    title: 'Edit school',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'School name', required: true, max: 120, value: s.str('name')),
      FieldSpec('slug', 'Short name', required: true, max: 40, value: s.str('slug')),
      FieldSpec('country', 'Country', type: FieldType.select, required: true, value: s.str('country'), options: _countryOptions()),
      FieldSpec('county', 'County or region', max: 80, value: s.str('county')),
      // The type is Offline or Online for every school, Test ones too; Test is its own switch on the page.
      FieldSpec('kind', 'Type', type: FieldType.select, value: '${s.i('kind')}', required: true, options: schoolKindChoices),
    ],
    onSubmit: (v) async {
      await api.updateSchool(s.str('id'), {
        'name': v.text('name'),
        'slug': v.text('slug'),
        'country': v.text('country'),
        'county': v.text('county'),
        'kind': int.parse(v.text('kind') ?? '0'),
      });
      toast('School saved');
      await _changed();
    },
  );

  /// Switch Test on: says what it means in plain words and asks for the school's name, which System checks again.
  Future<void> _makeTest(Json s) => openForm(
    context,
    title: 'Switch Test on for ${s.str('name')}?',
    intro:
        'The school stays ${schoolKindName(s.i('kind'))}. Nothing in it is deleted. '
        'It can then be filled with made-up people and work. No real messages, payment prompts or bills are sent, '
        'and it is left out of Eduxal\'s totals and the list of online schools. Type the school\'s name to confirm.',
    submit: 'Switch on',
    danger: true,
    fields: [FieldSpec('name', 'School name', required: true, placeholder: s.str('name'))],
    onSubmit: (v) async {
      final typed = (v.text('name') ?? '').trim();
      if (typed != s.str('name')) throw const FormatException('That is not the school\'s name.');
      await api.makeTestSchool(s.str('id'), typed);
      toast('Test is on for ${s.str('name')}');
      await _changed();
    },
  );

  /// Switch Test off; the server refuses while the school holds generated data, so the text says to clear it first.
  Future<void> _leaveTest(Json s) {
    final type = schoolKindName(s.i('kind'));
    return confirmAction(
      context,
      title: 'Switch Test off for ${s.str('name')}?',
      body: 'The school stays $type. If it still holds generated people or work, clear them first: open the school, then Test tools, then Generate, then Clear. Until then it stays a Test school.',
      action: 'Switch off',
      danger: false,
      run: () async {
        await api.revertTestSchool(s.str('id'));
        toast('Test is off for ${s.str('name')}');
        await _changed();
      },
    );
  }

  Future<void> _setStatus(Json s) {
    final now = s.i('status');
    final opts = [0, 1, 2, 3].where((x) => x != now && (x == 3 ? session.can('schools', 'close') : session.can('schools', 'change status'))).toList();
    return openForm(
      context,
      title: 'Change status',
      intro: 'Now ${schoolStatus[now]?.$1 ?? 'unknown'}. Closing a school ends access for everyone in it.',
      submit: 'Save',
      fields: [
        FieldSpec(
          'status',
          'New status',
          type: FieldType.select,
          required: true,
          value: opts.isEmpty ? '' : '${opts.first}',
          options: [for (final x in opts) ('$x', schoolStatus[x]!.$1)],
        ),
      ],
      onSubmit: (v) async {
        final status = int.parse(v.text('status')!);
        await api.updateSchool(s.str('id'), {'status': status});
        toast('${s.str('name')} is now ${schoolStatus[status]!.$1.toLowerCase()}');
        await _changed();
      },
    );
  }

  Future<void> _addOwner(Json s) async {
    if (await showAddOwner(context, s.str('id')) != true) return;
    toast('Owner added');
    await _load();
    _loadMembers();
  }

  Future<void> _removeOwner(Json s, Json o) => confirmAction(
    context,
    title: 'Remove ${o.str('name')} as owner?',
    body: '${o.str('name')} stops running ${s.str('name')} but stays a member. A school always keeps at least one owner.',
    action: 'Remove',
    run: () async {
      try {
        await api.removeOwner(s.str('id'), o.str('id'));
      } on ApiError catch (e) {
        if (e.code == 'last_owner') {
          throw ApiError(409, 'last_owner', '${o.str('name')} is the only owner of ${s.str('name')}. Add another owner first, then remove them');
        }
        rethrow;
      }
      toast('${o.str('name')} is no longer an owner');
      await _load();
      _loadMembers();
    },
  );

  Future<void> _settings(Json s) {
    final set = s.obj('settings');
    return openForm(
      context,
      title: 'Data residency',
      intro: 'Where the school’s data lives, and where a local serving copy is kept.',
      submit: 'Save',
      fields: [
        if (session.can('settings', 'set residency'))
          FieldSpec(
            'residency',
            'Residency',
            type: FieldType.select,
            required: true,
            value: '${set?.i('residency') ?? 0}',
            options: [
              for (final x in [0, 1, 2]) ('$x', residencyName[x]!),
            ],
          ),
        if (session.can('settings', 'set replica'))
          FieldSpec('replica', 'Serving copy', max: 40, value: set?.str('replica') ?? '', placeholder: 'ke-nairobi', hint: 'Leave empty for none.'),
      ],
      onSubmit: (v) async {
        final residency = v.containsKey('residency') ? int.parse(v.text('residency') ?? '0') : null;
        // replica: left out unless its field was shown (null clears it).
        final r = v.containsKey('replica')
            ? await api.schoolSettings(s.str('id'), residency: residency, replica: v.text('replica'))
            : await api.schoolSettings(s.str('id'), residency: residency);
        if (mounted) setState(() => _s = {...s, 'settings': r});
        toast('Residency saved');
      },
    );
  }

  /// Pick a curriculum to adopt (the + at the section's edge).
  Future<void> _adopt(Json s, List<Json> catalog) async {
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
                Expanded(child: Text('Add', style: Ex.heading(size: 19))),
                Tip(icon: Icons.close, label: 'Close', size: 18, onPressed: () => Navigator.of(c).pop()),
              ],
            ),
            const SizedBox(height: 12),
            if (catalog.isEmpty)
              const Muted('Every curriculum is already adopted.')
            else
              Group(
                children: [
                  for (final x in catalog) Entry(icon: LucideIcons.book, title: x.str('name'), chevron: false, onTap: () => Navigator.of(c).pop(x.str('id'))),
                ],
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    try {
      await api.adopt(s.str('id'), picked);
      toast('Curriculum added');
      await _load();
    } catch (e) {
      toastError(e);
    }
  }

  Future<void> _drop(Json s, Json c) => confirmAction(
    context,
    title: 'Drop ${c.str('name')}?',
    body: '${s.str('name')} stops teaching ${c.str('name')}. Their records stay in the school.',
    action: 'Drop',
    run: () async {
      await api.drop(s.str('id'), c.str('id'));
      toast('${c.str('name')} dropped');
      await _load();
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorState(error: _error, retry: _load);
    final s = _s;
    if (s == null) return const Padding(padding: EdgeInsets.all(22), child: Skeleton(rows: 6, height: 44));
    final canEdit = session.can('schools', 'edit');
    final settings = s.obj('settings');
    final curriculums = s.list('curriculums');
    final catalog = (_catalog ?? const <Json>[]).where((c) => !curriculums.any((x) => x['id'] == c['id'])).toList();

    return RefreshIndicator(
      onRefresh: _changed,
      child: ListView(
        padding: EdgeInsets.fromLTRB(isWide(context) ? 22 : 16, 18, isWide(context) ? 22 : 16, 32),
        children: [
          DetailHero(
            leading: SchoolMark(name: s.str('name'), id: s.s('id'), size: isWide(context) ? 56 : 72),
            title: s.str('name'),
            subtitle: [schoolKindName(s.i('kind')), _place(s)].whereType<String>().where((x) => x.isNotEmpty).join(' · '),
            chips: [if (isTest(s)) const TestBadge(), StatusChip(label(schoolStatus, s.n('status')))],
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_overdue, _channels]),
            builder: (context, _) {
              final due = _overdue.value;
              final owed = due.fold<int>(0, (t, i) => t + i.i('amount') - i.i('paid'));
              return NeedsAttention([
                if (due.isNotEmpty)
                  (text: '${due.length == 1 ? '1 invoice' : '${due.length} invoices'} overdue · ${money(owed, due.first.str('currency'))}', tone: Tone.bad),
                if (s.i('agreed') == 0) (text: 'Data agreement not accepted yet', tone: Tone.wait),
                if (s.list('owners').where((o) => o.i('status') == 1).isEmpty) (text: 'No active owner', tone: Tone.wait),
                if (_channels.value == 0) (text: 'No paybill or till, so parents cannot pay fees through Eduxal', tone: Tone.wait),
              ]);
            },
          ),
          DetailActions([
            if (canEdit) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => _edit(s)),
            if (canEdit) Tip(icon: Icons.person_add_alt, label: 'Owner', onPressed: () => _addOwner(s)),
            if (session.can('settings', 'set residency') || session.can('settings', 'set replica'))
              Tip(icon: Icons.public, label: 'Residency', onPressed: () => _settings(s)),
            if (session.can('schools', 'change status') || session.can('schools', 'close'))
              Tip(icon: Icons.block, label: 'Status', danger: true, onPressed: () => _setStatus(s)),
          ]),
          if (canEdit)
            SwitchListTile(
              key: const Key('testSwitch'),
              contentPadding: EdgeInsets.zero,
              value: isTest(s),
              onChanged: (on) => on ? _makeTest(s) : _leaveTest(s),
              title: const Text('Test'),
              subtitle: const Text('Made-up people and work. The type stays the same.'),
            ),
          KeyFacts([
            KeyFact('Members', n(s.i('members'))),
            KeyFact('Curriculums', n(curriculums.length), tone: curriculums.isEmpty ? Tone.wait : null),
            KeyFact('Owners', n(s.list('owners').length)),
          ]),

          // Curriculums
          DetailBlock(
            title: 'Curriculums',
            count: curriculums.length,
            // Actions sit at the section's edge as icon buttons, not as a form inside it (Geek, Dec 21).
            trailing: session.can('adoptions', 'adopt curriculum') && _catalog != null
                ? Tip(icon: LucideIcons.bookPlus, label: 'Add', size: 18, onPressed: () => _adopt(s, catalog))
                : null,
            children: [
              if (curriculums.isEmpty)
                const Muted('None adopted yet.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in curriculums)
                      InputChip(
                        label: Text(c.str('name')),
                        backgroundColor: Ex.infoSoft,
                        side: BorderSide.none,
                        onDeleted: session.can('adoptions', 'drop curriculum') ? () => _drop(s, c) : null,
                        deleteButtonTooltipMessage: 'Drop ${c.str('name')}',
                        deleteIcon: const Icon(Icons.close, size: 16),
                      ),
                  ],
                ),
            ],
          ),

          SchoolBilling(school: s.str('id'), leave: widget.leave, overdue: _overdue),
          SchoolPayments(key: ValueKey(s.str('id')), school: s.str('id'), count: _channels),

          // Owners
          DetailBlock(
            title: 'Owners',
            count: s.list('owners').length,
            children: [
              if (s.list('owners').isEmpty) const Muted('No owners.'),
              for (final o in s.list('owners'))
                ItemLine(
                  title: Text(o.str('name'), style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                  sub: Text(o.str('phone')),
                  trailing: [
                    StatusChip(label(memberStatus, o.n('status'))),
                    if (canEdit) Tip(icon: Icons.close, size: 18, label: 'Remove', onPressed: () => _removeOwner(s, o)),
                  ],
                ),
            ],
          ),

          // Members
          DetailBlock(
            title: 'Members',
            count: _members?.length,
            children: [
              if (_members == null)
                const Skeleton(rows: 2, height: 40)
              else if (_members!.isEmpty)
                const Muted('No members.')
              else
                for (final m in _members!)
                  ItemLine(
                    title: Row(
                      children: [
                        Flexible(child: Text(m.str('name'), overflow: TextOverflow.ellipsis)),
                        if (m.b('owner')) ...[const SizedBox(width: 6), const ToneChip('Owner', tone: Tone.info)],
                      ],
                    ),
                    sub: Text(m.str('phone')),
                    trailing: [StatusChip(label(memberStatus, m.n('status')))],
                  ),
            ],
          ),
          InfoRows([
            ('Short name', s.str('slug')),
            ('Data agreement', s.i('agreed') > 0 ? 'Accepted ${date(s.n('agreed'))}' : 'Not yet accepted'),
            ('Residency', residencyName[settings?.i('residency') ?? 0] ?? '—'),
            ('Serving copy', settings?.s('replica') ?? 'None'),
            ('On Eduxal since', date(s.n('created'))),
          ]),
        ],
      ),
    );
  }
}

// ---------- billing (from SchoolBilling.tsx; the billing pages themselves live under /billing) ----------

/// A school's subscriptions and invoices, for those who may view billing.
class SchoolBilling extends StatefulWidget {
  const SchoolBilling({super.key, required this.school, required this.leave, this.overdue});
  final String school;

  /// Told the school's overdue invoices once they load (for the page's Needs attention).
  final ValueNotifier<List<Json>>? overdue;
  final void Function(String path) leave;
  @override
  State<SchoolBilling> createState() => _SchoolBillingState();
}

class _SchoolBillingState extends State<SchoolBilling> {
  List<Json>? _subs;
  List<Json>? _invoices;
  bool get _canSubs => session.can('subscriptions', 'view');
  bool get _canInvoices => session.can('invoices', 'view');

  @override
  void initState() {
    super.initState();
    if (_canSubs) {
      api
          .subscriptions(school: widget.school)
          .then((l) => mounted ? setState(() => _subs = l) : null, onError: (_) => mounted ? setState(() => _subs = const []) : null);
    }
    if (_canInvoices) {
      api.invoices(school: widget.school).then((l) {
        widget.overdue?.value = l.where((i) => i.i('status') == 3).toList();
        if (mounted) setState(() => _invoices = l);
      }, onError: (_) => mounted ? setState(() => _invoices = const []) : null);
    }
  }

  Widget _line({required String title, required String sub, required Label status, required String path}) => InkWell(
    onTap: () => widget.leave(path),
    child: ItemLine(
      title: Text(title, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
      sub: Text(sub),
      trailing: [StatusChip(status)],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!_canSubs && !_canInvoices) return const SizedBox.shrink();
    final subs = _subs ?? const <Json>[];
    final invoices = _invoices ?? const <Json>[];
    final school = widget.school;
    final canSub = session.can('subscriptions', 'subscribe');
    final canInvoice = session.can('invoices', 'issue') && subs.any((s) => s.i('status') == 1 || s.i('status') == 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_canSubs)
          DetailBlock(
            title: 'Subscriptions',
            count: _subs?.length,
            trailing: canSub
                ? Tip(icon: LucideIcons.creditCardPlus, label: 'Add', size: 18, onPressed: () => widget.leave('/billing/subscriptions?school=$school&new=1'))
                : null,
            children: [
              if (_subs == null)
                const Skeleton(rows: 1, height: 44)
              else if (subs.isEmpty)
                const Muted('No subscription. The school is on its trial or not billed yet.')
              else
                for (final s in subs)
                  _line(
                    title: s.str('plan_name'),
                    sub: [
                      s.i('unit') == 0 ? '${n(s.i('seats'))} seats' : 'Whole school',
                      if (s.i('discount') > 0) '${s.i('discount')}% off',
                      '${money(((s.i('unit') == 0 ? s.i('seats') : 1) * s.i('price') * (100 - s.i('discount')) / 100).round(), s.str('currency'))} per ${periodName(s.i('months'))}',
                      'until ${date(s.n('ends'))}',
                    ].join(' · '),
                    status: label(subscriptionStatus, s.n('status')),
                    path: '/billing/subscriptions/${s.str('id')}',
                  ),
            ],
          ),
        if (_canInvoices)
          DetailBlock(
            title: 'Invoices',
            count: _invoices?.length,
            trailing: canInvoice
                ? Tip(icon: LucideIcons.receipt, label: 'Draft', size: 18, onPressed: () => widget.leave('/billing/invoices?school=$school&new=1'))
                : null,
            children: [
              if (_invoices == null)
                const Skeleton(rows: 1, height: 44)
              else if (invoices.isEmpty)
                const Muted('No invoices.')
              else ...[
                for (final i in invoices.take(5))
                  _line(
                    title: money(i.i('amount'), i.str('currency')),
                    sub: 'Due ${date(i.n('due'))}${i.i('paid') > 0 && i.i('status') != 2 ? ' · ${money(i.i('paid'), i.str('currency'))} paid' : ''}',
                    status: label(invoiceStatus, i.n('status')),
                    path: '/billing/invoices/${i.str('id')}',
                  ),
                if (invoices.length > 5) LinkText('All ${n(invoices.length)} invoices', onTap: () => widget.leave('/billing/invoices?school=$school')),
              ],
            ],
          ),
      ],
    );
  }
}

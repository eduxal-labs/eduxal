// Schools: list with filters, register a school with its owner, and a detail panel to edit it,
// change its status, add owners, set residency, pick its curriculums and see its billing.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import '../session.dart';
import 'schools_kit.dart';

const _statusTabs = [('', 'All', null), ('1', 'Active', null), ('0', 'Trial', null), ('2', 'Suspended', null), ('3', 'Closed', null)];
const _kinds = [('0', 'School'), ('1', 'Eduxal online school')];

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
    (before) => api.schools(status: int.tryParse(a.q('status') ?? ''), q: _nz(a.q('q')), country: _nz(a.q('country')), limit: 50, before: before),
  )..addListener(_rebuild);
  late final RoutedPanel _panel = RoutedPanel(
    this,
    title: (_) => 'School details',
    closeTo: () => withQuery('/schools', a.query),
    builder: (c, id) => SchoolDetail(id: id, onChanged: () => _list.load(quiet: true), leave: _panel.leave),
  );

  static String? _nz(String? s) => s == null || s.isEmpty ? null : s;
  String _filters(RouteArgs x) => '${x.q('status')}|${x.q('q')}|${x.q('country')}';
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

  Future<void> _register() => openForm(
    context,
    title: 'Register a school',
    intro: 'The owner gets access when they next sign in with this phone number. Someone new is invited.',
    submit: 'Register school',
    fields: [
      const FieldSpec('name', 'School name', required: true, max: 120, placeholder: 'Hillcrest Academy'),
      const FieldSpec(
        'slug',
        'Short name',
        max: 40,
        hint: 'Used in links and sign-in. Lowercase letters, digits and dashes. Left empty, it is made from the name.',
      ),
      FieldSpec('country', 'Country', type: FieldType.select, required: true, value: 'KE', options: _countryOptions()),
      const FieldSpec('county', 'County or region', max: 80),
      const FieldSpec('kind', 'Kind', type: FieldType.select, value: '0', required: true, options: _kinds),
      const FieldSpec('phone', "Owner's phone", type: FieldType.tel, required: true, placeholder: '+254712345678', hint: 'With the country code.'),
      const FieldSpec('owner', "Owner's name", max: 100, hint: 'Needed when the owner has no Eduxal account yet.'),
    ],
    onSubmit: (v) async {
      final name = v.text('name')!;
      final s = await api.registerSchool({
        'name': name,
        'slug': v.text('slug') ?? slugify(name),
        'country': v.text('country'),
        'county': ?v.text('county'),
        'kind': int.parse(v.text('kind') ?? '0'),
        'owner': {'phone': v.text('phone'), 'name': ?v.text('owner')},
      });
      toast('${s.str('name')} registered');
      _list.load(quiet: true);
      if (mounted) context.go(withQuery('/schools/${s.str('id')}', a.query));
    },
  );

  @override
  Widget build(BuildContext context) {
    _panel.sync(a.p('id'));
    final wide = isWide(context);
    final status = a.q('status') ?? '';
    final filtered = (a.q('q') ?? '').isNotEmpty || status.isNotEmpty || (a.q('country') ?? '').isNotEmpty;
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
            actions: [if (canRegister) Tip(icon: LucideIcons.plus, label: 'Register a school', primary: true, onPressed: _register)],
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
              body: canRegister && !filtered ? 'Register the first one with Register a school.' : null,
            )
          else ...[
            for (final s in _list.items)
              LineTile(
                selected: a.p('id') == s.str('id'),
                leading: SchoolMark(name: s.str('name'), id: s.s('id'), size: 40),
                title: Text(s.str('name')),
                subtitle: Text('${_place(s)} · ${s.str('slug')}${s.i('kind') == 1 ? ' · online school' : ''}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (wide)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text('since ${date(s.n('created'))}', style: Ex.mutedSmall),
                      ),
                    StatusChip(label(schoolStatus, s.n('status'))),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 20, color: Ex.faint),
                  ],
                ),
                onTap: () => context.go(withQuery('/schools/${s.str('id')}', a.query)),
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
  Json? _s;
  Object? _error;
  List<Json>? _members;
  List<Json>? _catalog;
  String _adopting = '';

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
      FieldSpec('kind', 'Kind', type: FieldType.select, value: '${s.i('kind')}', required: true, options: _kinds),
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

  Future<void> _setStatus(Json s) {
    final now = s.i('status');
    final opts = [0, 1, 2, 3].where((x) => x != now && (x == 3 ? session.can('schools', 'close') : session.can('schools', 'change status'))).toList();
    return openForm(
      context,
      title: 'Change status',
      intro: 'Now ${schoolStatus[now]?.$1 ?? 'unknown'}. Closing a school ends access for everyone in it.',
      submit: 'Change status',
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

  Future<void> _addOwner(Json s) => openForm(
    context,
    title: 'Add an owner',
    intro: 'Owners run the school in the Eduxal app. Someone without an account is invited and joins when they sign in.',
    submit: 'Add owner',
    fields: const [
      FieldSpec('phone', 'Phone', type: FieldType.tel, required: true, placeholder: '+254712345678'),
      FieldSpec('name', 'Name', max: 100, hint: 'Needed for someone without an account.'),
    ],
    onSubmit: (v) async {
      await api.addOwner(s.str('id'), phone: v.text('phone')!, name: v.text('name'));
      toast('Owner added');
      await _load();
      _loadMembers();
    },
  );

  Future<void> _removeOwner(Json s, Json o) => confirmAction(
    context,
    title: 'Remove ${o.str('name')} as owner?',
    body: '${o.str('name')} stops running ${s.str('name')} but stays a member. A school always keeps at least one owner.',
    action: 'Remove owner',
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

  Future<void> _adopt(Json s) async {
    final cid = _adopting;
    if (cid.isEmpty) return;
    try {
      await api.adopt(s.str('id'), cid);
      setState(() => _adopting = '');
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
    action: 'Drop curriculum',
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
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
        children: [
          Row(
            children: [
              SchoolMark(name: s.str('name'), id: s.s('id'), size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(s.str('name'), style: Ex.heading(size: 20)),
                    const SizedBox(height: 2),
                    Text('${_place(s)} · since ${date(s.n('created'))}', style: Ex.mutedSmall),
                    const SizedBox(height: 6),
                    StatusChip(label(schoolStatus, s.n('status'))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canEdit) Tip(icon: Icons.edit_outlined, label: 'Edit school', onPressed: () => _edit(s)),
              if (canEdit) Tip(icon: Icons.person_add_alt, label: 'Add an owner', onPressed: () => _addOwner(s)),
              if (session.can('settings', 'set residency') || session.can('settings', 'set replica'))
                Tip(icon: Icons.public, label: 'Data residency', onPressed: () => _settings(s)),
              if (session.can('schools', 'change status') || session.can('schools', 'close'))
                OutlinedButton.icon(
                  onPressed: () => _setStatus(s),
                  style: OutlinedButton.styleFrom(foregroundColor: Ex.redInk),
                  icon: const Icon(Icons.block, size: 18),
                  label: const Text('Change status'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Fact.text('Short name', s.str('slug')),
          Fact.text('Kind', schoolKind[s.i('kind')] ?? '${s.i('kind')}'),
          Fact.text('Members', n(s.i('members'))),
          Fact.text('Data agreement', s.i('agreed') > 0 ? 'Accepted ${date(s.n('agreed'))}' : 'Not yet accepted'),
          Fact.text('Residency', residencyName[settings?.i('residency') ?? 0] ?? '—'),
          Fact.text('Serving copy', settings?.s('replica') ?? 'None'),

          // Curriculums
          DetailBlock(
            title: 'Curriculums',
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
              if (session.can('adoptions', 'adopt curriculum') && _catalog != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: SelectFilter(
                        label: 'Curriculum to adopt',
                        value: _adopting,
                        options: [('', 'Add a curriculum…'), for (final c in catalog) (c.str('id'), c.str('name'))],
                        onChanged: (v) => setState(() => _adopting = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tip(icon: Icons.add, label: 'Adopt curriculum', onPressed: _adopting.isEmpty ? null : () => _adopt(s)),
                  ],
                ),
              ],
            ],
          ),

          SchoolBilling(school: s.str('id'), leave: widget.leave),

          // Owners
          DetailBlock(
            title: 'Owners',
            children: [
              if (s.list('owners').isEmpty) const Muted('No owners.'),
              for (final o in s.list('owners'))
                ItemLine(
                  title: Text(o.str('name'), style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                  sub: Text(o.str('phone')),
                  trailing: [
                    StatusChip(label(memberStatus, o.n('status'))),
                    if (canEdit) Tip(icon: Icons.close, size: 18, label: 'Remove ${o.str('name')} as owner', onPressed: () => _removeOwner(s, o)),
                  ],
                ),
            ],
          ),

          // Members
          DetailBlock(
            title: 'Members',
            trailing: _members == null ? null : Text(n(_members!.length), style: Ex.mutedSmall),
            children: [
              const Muted('Ordinary members are added inside the school. Learner records stay in the school.'),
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
        ],
      ),
    );
  }
}

// ---------- billing (from SchoolBilling.tsx; the billing pages themselves live under /billing) ----------

/// A school's subscriptions and invoices, for those who may view billing.
class SchoolBilling extends StatefulWidget {
  const SchoolBilling({super.key, required this.school, required this.leave});
  final String school;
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
      api
          .invoices(school: widget.school)
          .then((l) => mounted ? setState(() => _invoices = l) : null, onError: (_) => mounted ? setState(() => _invoices = const []) : null);
    }
  }

  Widget _line({required String title, required String sub, required Label status, required String path}) => InkWell(
    onTap: () => widget.leave(path),
    child: ItemLine(
      title: Text(title, style: Ex.text(size: 14.5, weight: FontWeight.w600)),
      sub: Text(sub),
      trailing: [
        StatusChip(status),
        const Icon(Icons.chevron_right, size: 18, color: Ex.faint),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!_canSubs && !_canInvoices) return const SizedBox.shrink();
    final subs = _subs ?? const <Json>[];
    final invoices = _invoices ?? const <Json>[];
    final school = widget.school;
    return DetailBlock(
      title: 'Billing',
      children: [
        if (_canSubs)
          if (_subs == null)
            const Skeleton(rows: 1, height: 44)
          else if (subs.isEmpty)
            const Muted('No subscriptions.')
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
        if (_canInvoices)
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
            if (invoices.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: LinkText('All ${n(invoices.length)} invoices', onTap: () => widget.leave('/billing/invoices?school=$school')),
                ),
              ),
          ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (session.can('subscriptions', 'subscribe'))
              OutlinedButton.icon(
                onPressed: () => widget.leave('/billing/subscriptions?school=$school&new=1'),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Subscription'),
              ),
            if (session.can('invoices', 'issue') && subs.any((s) => s.i('status') == 1 || s.i('status') == 2))
              OutlinedButton.icon(
                onPressed: () => widget.leave('/billing/invoices?school=$school&new=1'),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: const Text('Draft invoice'),
              ),
          ],
        ),
      ],
    );
  }
}

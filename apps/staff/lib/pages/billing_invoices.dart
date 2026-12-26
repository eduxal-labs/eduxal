// Billing > Invoices: the list, an invoice's detail (lines, payments, status moves) and drafting one.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import 'billing_common.dart';
import 'billing_kit.dart';

const _tabs = [('', 'All'), ('0', 'Draft'), ('1', 'Issued'), ('3', 'Overdue'), ('2', 'Paid'), ('4', 'Void')];

/// Issued and past its due date, but not marked overdue yet.
bool _late(Json i) => (i.i('status') == 1 || i.i('status') == 3) && i.i('due') < startOfToday();

String _rowSub(Json i) {
  final due = date(i.n('due'));
  return switch (i.i('status')) {
    0 => 'Drafted ${date(i.n('created'))} · due $due',
    2 => 'Paid · was due $due',
    4 => 'Void · was due $due',
    _ => 'Due $due${_late(i) ? ' · ${n(((startOfToday() - i.i('due')) / day).floor())} days late' : ''}',
  };
}

class InvoicesSection extends StatefulWidget {
  const InvoicesSection({super.key, required this.args, required this.id, required this.creating, required this.head});
  final RouteArgs args;
  final String? id;
  final bool creating;
  final List<Widget> head;
  @override
  State<InvoicesSection> createState() => _InvoicesSectionState();
}

class _InvoicesSectionState extends State<InvoicesSection> {
  List<Json> _items = [];
  bool _loading = true;
  Object? _error;
  int _seq = 0;
  bool _creatingOpen = false;

  String? get _school => widget.args.q('school');
  String get _path => '/billing/invoices${widget.id == null ? '' : '/${widget.id}'}';

  @override
  void initState() {
    super.initState();
    _load();
    _maybeCreate();
  }

  @override
  void didUpdateWidget(covariant InvoicesSection old) {
    super.didUpdateWidget(old);
    if (old.args.q('school') != _school) _load();
    _maybeCreate();
  }

  Future<void> _load({bool quiet = false}) async {
    final mine = ++_seq;
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await api.invoices(school: (_school ?? '').isEmpty ? null : _school);
      if (mounted && mine == _seq) setState(() => (_items = r, _error = null));
    } catch (e) {
      if (mounted && mine == _seq) {
        if (quiet) {
          toastError(e);
        } else {
          setState(() => _error = e);
        }
      }
    } finally {
      if (mounted && mine == _seq) setState(() => _loading = false);
    }
  }

  void _open(String id) => context.go(withQuery('/billing/invoices/$id', widget.args.query));
  void _close() => context.go(withQuery('/billing/invoices', widget.args.query));

  void _maybeCreate() {
    if (!widget.creating || _creatingOpen || !can('invoices', 'issue')) return;
    _creatingOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final school = _school;
      final opened = await openModal<String>(context, (c) => DraftInvoice(school: (school ?? '').isEmpty ? null : school));
      if (!mounted) return;
      if (opened != null) _load(quiet: true);
      context.go(withQuery(opened != null ? '/billing/invoices/$opened' : _path, widget.args.query, {'new': null}));
      _creatingOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final st = args.q('status') ?? '', q = (args.q('q') ?? '').toLowerCase();
    final shown = _items.where((i) => (st.isEmpty || '${i.i('status')}' == st) && (q.isEmpty || i.str('school_name').toLowerCase().contains(q))).toList();
    int count(int s) => _items.where((i) => i.i('status') == s).length;

    final list = <Widget>[
      ...widget.head,
      ListFilters(
        args: args,
        path: _path,
        statuses: [for (final t in _tabs) (t.$1, t.$2, t.$1 == '0' || t.$1 == '1' || t.$1 == '3' ? count(int.parse(t.$1)) : null)],
        schoolName: _items.firstOrNull?.str('school_name'),
        placeholder: 'Search by school',
      ),
      if (_error != null)
        ErrorState(error: _error, retry: _load)
      else if (_loading)
        const Skeleton(rows: 6, height: 64)
      else if (shown.isEmpty)
        EmptyState(
          icon: Icons.receipt_long_outlined,
          title: q.isNotEmpty || st.isNotEmpty ? 'No invoices match' : 'No invoices yet',
          body: can('invoices', 'issue') && q.isEmpty ? 'Draft one from a school’s subscription.' : null,
          action: can('invoices', 'issue') && q.isEmpty && st.isEmpty
              ? Tip(
                  icon: LucideIcons.filePlus,
                  label: 'Draft an invoice',
                  primary: true,
                  onPressed: () => context.go(Uri(path: GoRouterState.of(context).uri.path, queryParameters: {...widget.args.query, 'new': '1'}).toString()),
                )
              : null,
        )
      else ...[
        Group(
          children: [
            for (final i in shown)
              BillRow(
                name: i.str('school_name'),
                school: i.s('school'),
                sub: _rowSub(i),
                subBad: _late(i),
                amount: Text(money(i.i('amount'), i.str('currency'))),
                struck: i.i('status') == 4,
                amountSub: i.i('paid') > 0 && i.i('status') != 2 ? '${money(i.i('paid'), i.str('currency'))} paid' : null,
                status: label(invoiceStatus, i.n('status')),
                selected: widget.id == i.str('id'),
                onTap: () => _open(i.str('id')),
              ),
          ],
        ),
        if (_items.length >= 300)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text('Showing the newest 300 invoices. Open a school to see all of its own.', style: Ex.mutedSmall, textAlign: TextAlign.center),
          ),
      ],
    ];

    final id = widget.id;
    return DetailSplit(
      wideDetail: true,
      list: list,
      detailTitle: 'Invoice',
      onClose: _close,
      detail: id == null ? null : InvoiceDetail(key: ValueKey(id), id: id, onChanged: () => _load(quiet: true)),
    );
  }
}

// ---------- one invoice ----------

class InvoiceDetail extends StatefulWidget {
  const InvoiceDetail({super.key, required this.id, required this.onChanged});
  final String id;
  final VoidCallback onChanged;
  @override
  State<InvoiceDetail> createState() => _InvoiceDetailState();
}

class _InvoiceDetailState extends State<InvoiceDetail> {
  Json? _inv;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _error = null);
    try {
      final r = await api.invoice(widget.id);
      if (mounted) setState(() => _inv = r);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _changed(Json r, String text) {
    if (mounted) setState(() => _inv = r);
    toast(text);
    widget.onChanged();
  }

  Future<void> _act(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
    } catch (e) {
      toastError(friendly(e));
      _fetch();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int _balance(Json i) => math.max(0, i.i('amount') - i.i('paid'));

  /// Why a draft cannot be issued yet, or null when it can.
  String? _cannotIssue(Json i) => i.list('items').isEmpty
      ? 'Add a line before issuing'
      : i.i('amount') <= 0
      ? 'The total must be above zero to issue'
      : null;

  void _issue(Json i) => confirmAction(
    context,
    title: 'Issue this invoice to ${i.str('school_name')}?',
    body: '${money(i.i('amount'), i.str('currency'))}, due ${date(i.n('due'))}. Once issued its lines are fixed and payments can be recorded against it.',
    action: 'Issue invoice',
    danger: false,
    run: () async => _changed(await billed(api.setInvoiceStatus(i.str('id'), 1)), 'Invoice issued'),
  );

  void _move(Json i, int status, String text) => _act(() async => _changed(await billed(api.setInvoiceStatus(i.str('id'), status)), text));

  void _void(Json i) => confirmAction(
    context,
    title: 'Void this invoice?',
    body: '${i.str('school_name')} will owe nothing on it. It stays on record as void and cannot change again.',
    action: 'Void invoice',
    run: () async => _changed(await billed(api.setInvoiceStatus(i.str('id'), 4)), 'Invoice voided'),
  );

  Future<void> _delete(Json i) async {
    final ok = await confirmAction(
      context,
      title: 'Delete this draft?',
      body: 'It was never issued, so ${i.str('school_name')} never saw it. This cannot be undone.',
      action: 'Delete draft',
      run: () => api.deleteInvoice(i.str('id')),
    );
    if (!ok || !mounted) return;
    toast('Draft deleted');
    widget.onChanged();
    context.go('/billing/invoices');
  }

  void _removeLine(Json i, Json x) => confirmAction(
    context,
    title: 'Remove this ${x.i('amount') < 0 ? 'credit' : 'charge'}?',
    body: '${money(x.i('amount').abs(), i.str('currency'))} comes off the draft.',
    action: 'Remove line',
    run: () async => _changed(await billed(api.removeInvoiceLine(i.str('id'), x.str('id'))), 'Line removed'),
  );

  void _adjust(Json i) {
    // One choice per subscription on the invoice.
    final subs = <String, String>{for (final x in i.list('items')) x.str('subscription'): x.str('plan_name')};
    final cur = i.str('currency');
    openForm(
      context,
      title: 'Add an adjustment',
      intro: 'A line on this draft: a charge that adds to it, or a credit that takes off. In $cur.',
      submit: 'Add line',
      fields: [
        const FieldSpec(
          'kind',
          'Kind',
          type: FieldType.select,
          required: true,
          value: 'credit',
          options: [('credit', 'Credit (lowers the total)'), ('charge', 'Charge (adds to the total)')],
        ),
        FieldSpec('amount', 'Amount ($cur)', type: FieldType.money, required: true, placeholder: '1500.00', max: 16),
        if (subs.length > 1)
          FieldSpec(
            'subscription',
            'For',
            type: FieldType.select,
            required: true,
            value: subs.keys.first,
            options: [for (final e in subs.entries) (e.key, e.value)],
          ),
      ],
      onSubmit: (v) async {
        final cents = toCents(v.text('amount') ?? '');
        if (cents == null || cents <= 0) throw bad('Enter an amount above zero, such as 1500 or 1500.50');
        final credit = v['kind'] == 'credit';
        final r = await billed(api.addAdjustment(i.str('id'), subscription: v.text('subscription') ?? subs.keys.first, amount: credit ? -cents : cents));
        _changed(r, credit ? 'Credit added' : 'Charge added');
      },
    );
  }

  void _pay(Json i) {
    final bal = _balance(i), cur = i.str('currency');
    openForm(
      context,
      title: 'Record a payment',
      intro: 'Balance ${money(bal, cur)}, the most that can be recorded. Once payments cover the total, the invoice is marked paid.',
      submit: 'Record payment',
      fields: [
        FieldSpec('amount', 'Amount ($cur)', type: FieldType.money, required: true, value: (bal / 100).toStringAsFixed(2), max: 16),
        FieldSpec(
          'method',
          'Paid by',
          type: FieldType.select,
          required: true,
          value: '1',
          options: [
            for (final m in [1, 2, 3, 0]) ('$m', paymentMethod[m]!),
          ],
        ),
        const FieldSpec('receipt', 'Receipt', required: true, max: 60, placeholder: 'M-Pesa code or bank reference'),
        const FieldSpec('phone', 'Phone that paid', type: FieldType.tel, max: 20, placeholder: '+254712345678'),
      ],
      onSubmit: (v) async {
        final cents = toCents(v.text('amount') ?? '');
        if (cents == null || cents <= 0) throw bad('Enter an amount above zero');
        if (cents > bal) throw bad('That is more than the balance. Enter at most ${money(bal, cur)}.');
        final r = await billed(
          api.recordPayment(i.str('id'), amount: cents, method: int.parse(v['method'] as String), receipt: v.text('receipt')!, phone: v.text('phone')),
        );
        _changed(r, r.i('status') == 2 ? 'Payment recorded · invoice paid' : 'Payment recorded');
      },
    );
  }

  void _refund(Json i, Json p) {
    final receipt = p.str('receipt');
    final back = i.i('status') == 2 ? ', which goes back to ${i.i('due') < DateTime.now().millisecondsSinceEpoch ? 'overdue (it is past due)' : 'issued'}' : '';
    confirmAction(
      context,
      title: 'Refund ${money(p.i('amount'), p.str('currency'))}?',
      body: 'The payment${receipt.isNotEmpty ? ' $receipt' : ''} stops counting toward this invoice$back. Send the money back yourself; this records it.',
      action: 'Refund payment',
      run: () async {
        final r = await api.refundPayment(p.str('id'));
        _changed(
          r,
          i.i('status') == 2 && r.i('status') != 2 ? 'Payment refunded · invoice ${label(invoiceStatus, r.n('status')).$1.toLowerCase()}' : 'Payment refunded',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final i = _inv;
    if (i == null) {
      return _error != null ? ErrorState(error: _error, retry: _fetch) : const Padding(padding: EdgeInsets.all(22), child: Skeleton(rows: 6, height: 44));
    }
    final status = i.i('status'), cur = i.str('currency');
    final mayIssue = can('invoices', 'issue');
    final why = _cannotIssue(i);
    final late = _late(i);
    final items = i.list('items'), payments = i.list('payments');

    // The web's .drawer-body: 22 px round on wide screens, 18/16/28 on phones.
    final wide = isWide(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(wide ? 22 : 16, 18, wide ? 22 : 16, wide ? 32 : 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SchoolMark(name: i.str('school_name'), id: i.s('school'), size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(money(i.i('amount'), cur), style: Ex.heading(size: 22).copyWith(decoration: status == 4 ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 3),
                  // One run of text, so the date wraps after the link as the web's line does.
                  Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: SchoolLink(id: i.str('school'), name: i.str('school_name')),
                        ),
                        TextSpan(text: ' · invoice of ${date(i.n('created'))}'),
                      ],
                    ),
                    style: Ex.text(size: 13.5, color: Ex.muted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      StatusChip(label(invoiceStatus, status)),
                      if (late && status == 1) const ToneChip('Past due', tone: Tone.bad),
                    ],
                  ),
                ],
              ),
            ),
            // Room for the drawer's close button, as the web's drawer head.
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 16),
        NeedsAttention([
          if (late && status != 2 && status != 4 && _balance(i) > 0) (text: '${money(_balance(i), cur)} past due since ${date(i.n('due'))}', tone: Tone.bad),
          if (status == 0 && mayIssue && why != null) (text: why, tone: Tone.wait),
        ]),
        DetailActions([
          if (status == 0 && mayIssue) Tip(icon: Icons.send_outlined, label: 'Issue', primary: true, onPressed: _busy || why != null ? null : () => _issue(i)),
          if ((status == 1 || status == 3) && can('payments', 'record payment'))
            Tip(icon: Icons.payments_outlined, label: 'Record payment', primary: true, onPressed: _busy ? null : () => _pay(i)),
          if (status == 0 && mayIssue) Tip(icon: Icons.add, label: 'Adjustment', onPressed: _busy ? null : () => _adjust(i)),
          if (status == 1 && mayIssue) Tip(icon: Icons.schedule, label: 'Mark overdue', onPressed: _busy ? null : () => _move(i, 3, 'Marked overdue')),
          if (status == 3 && mayIssue) Tip(icon: Icons.refresh, label: 'Mark issued', onPressed: _busy ? null : () => _move(i, 1, 'Marked issued')),
          if (status != 0 && status != 2 && status != 4 && can('invoices', 'void'))
            Tip(icon: Icons.block, danger: true, label: 'Void', onPressed: _busy || i.i('paid') > 0 ? null : () => _void(i)),
          // A draft was never sent, so it can simply go.
          if (status == 0 && can('invoices', 'void'))
            Tip(icon: LucideIcons.trash2, danger: true, label: 'Delete draft', onPressed: _busy ? null : () => _delete(i)),
        ]),
        const SizedBox(height: 18),
        FactGrid([
          ('Total', Text(money(i.i('amount'), cur))),
          ('Paid', Text(money(i.i('paid'), cur))),
          ('Balance', Text(status == 4 ? '—' : money(_balance(i), cur), style: _balance(i) > 0 && late ? const TextStyle(color: Ex.redInk) : null)),
          ('Due', Text(date(i.n('due')), style: late ? const TextStyle(color: Ex.redInk) : null)),
        ]),
        if (status == 0)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 16, color: Ex.muted),
                const SizedBox(width: 6),
                Expanded(child: Text('A draft can still get adjustments. Issuing it fixes its lines and lets payments be recorded.', style: Ex.mutedSmall)),
              ],
            ),
          ),
        const BlockTitle('Lines'),
        if (items.isEmpty) Text('No lines.', style: Ex.mutedSmall),
        for (final x in items)
          LineRow(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: itemKind[x.i('kind')] ?? 'Line', style: Ex.strong),
                          TextSpan(text: ' · ${x.str('plan_name')}', style: Ex.mutedSmall),
                        ],
                      ),
                    ),
                    Text(
                      x.i('kind') == 2
                          ? (x.i('amount') < 0 ? 'Credit' : 'Charge')
                          : '${n(x.i('quantity'))} × ${money(x.i('price'), cur)}${x.i('discount') != 0 ? ' · ${x.i('discount')}% off' : ''}',
                      style: Ex.mutedSmall,
                    ),
                  ],
                ),
              ),
              Text(money(x.i('amount'), cur), style: Ex.strong),
              if (status == 0 && x.i('kind') == 2 && mayIssue) ...[
                const SizedBox(width: 6),
                Tip(icon: LucideIcons.trash2, label: 'Remove line', size: 16, danger: true, onPressed: _busy ? null : () => _removeLine(i, x)),
              ],
            ],
          ),
        LineRow(
          strong: true,
          children: [
            Expanded(child: Text('Total', style: Ex.strong)),
            Text(money(i.i('amount'), cur), style: Ex.strong),
          ],
        ),
        BlockTitle('Payments', count: payments.isEmpty ? null : n(payments.length)),
        if (payments.isEmpty) Text(status == 0 ? 'Payments can be recorded once the invoice is issued.' : 'No payments yet.', style: Ex.mutedSmall),
        for (final p in payments)
          _PaymentRow(
            p: p,
            refund: p.i('status') == 1 && can('payments', 'refund') ? (_busy ? null : () => _refund(i, p)) : null,
            canRefund: p.i('status') == 1 && can('payments', 'refund'),
          ),
      ],
    );
  }
}

/// The button, with a tooltip saying why it is disabled when there is a reason.

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.p, required this.refund, required this.canRefund});
  final Json p;
  final VoidCallback? refund;
  final bool canRefund;
  @override
  Widget build(BuildContext context) {
    final meta = [
      paymentMethod[p.i('method')] ?? 'Payment',
      if (p.str('receipt').isNotEmpty) p.str('receipt'),
      if (p.str('phone').isNotEmpty) p.str('phone'),
    ].join(' · ');
    final ok = p.i('status') == 1;
    return LineRow(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: ok ? Ex.tealSoft : Ex.paper3, shape: BoxShape.circle),
          child: Icon(Icons.payments_outlined, size: 16, color: ok ? Ex.tealInk : Ex.muted),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(money(p.i('amount'), p.str('currency')), style: Ex.strong.copyWith(decoration: p.i('status') == 3 ? TextDecoration.lineThrough : null)),
              Text(meta, style: Ex.mutedSmall, overflow: TextOverflow.ellipsis),
              Text(dateTime(p.n('created')), style: Ex.mutedSmall),
            ],
          ),
        ),
        StatusChip(label(paymentStatus, p.n('status'))),
        if (canRefund) ...[const SizedBox(width: 8), Tip(icon: Icons.undo, label: 'Refund payment', size: 18, onPressed: refund)],
      ],
    );
  }
}

// ---------- drafting ----------

/// The draft form. Pops with the id of the invoice to open (the new draft, or the school's existing one).
class DraftInvoice extends StatefulWidget {
  const DraftInvoice({super.key, this.school});
  final String? school;
  @override
  State<DraftInvoice> createState() => _DraftInvoiceState();
}

class _DraftInvoiceState extends State<DraftInvoice> {
  final _seeSubs = can('subscriptions', 'view');

  /// Schools that can be invoiced (those with an active or past-due subscription), with those subscriptions.
  List<({String id, String name, List<Json> subs})>? _schools;
  late String _schoolId = widget.school ?? '';
  SchoolPick? _picked;
  int? _due = startOfToday() + 14 * day;
  bool _extra = true;
  late String _from, _to;
  bool _busy = false;
  String? _error;

  /// The school's existing draft, when the API refused a second one (409 draft_exists names it).
  String? _draft;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _to = monthKey(DateTime(now.year, now.month - 1));
    _from = monthKey(DateTime(now.year, now.month - 3));
    if (_seeSubs) _loadSubs();
  }

  Future<void> _loadSubs() async {
    try {
      final subs = (await api.subscriptions()).where((s) => s.i('status') == 1 || s.i('status') == 2);
      final m = <String, ({String id, String name, List<Json> subs})>{};
      for (final s in subs) {
        m.putIfAbsent(s.str('school'), () => (id: s.str('school'), name: s.str('school_name'), subs: <Json>[])).subs.add(s);
      }
      final list = m.values.toList()..sort((a, b) => a.name.compareTo(b.name));
      if (mounted) setState(() => _schools = list);
    } catch (e) {
      if (mounted) setState(() => (_schools = [], _error = errorText(e)));
    }
  }

  List<String> get _months => _extra ? monthsBetween(_from, _to) : const [];

  Future<void> _submit() async {
    final school = _seeSubs ? (_schoolId.isEmpty ? null : _schoolId) : _picked?.id;
    if (school == null) return setState(() => _error = 'Pick a school');
    if (_due == null) return setState(() => _error = 'Pick a due date');
    if (_extra && _months.isEmpty) return setState(() => _error = 'The first month must come before the last');
    setState(() => (_busy = true, _error = null, _draft = null));
    try {
      final inv = await api.draftInvoice(school: school, due: _due!, months: _months.isEmpty ? null : _months);
      toast('Draft of ${money(inv.i('amount'), inv.str('currency'))} made');
      if (mounted) Navigator.of(context).pop(inv.str('id'));
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (err is ApiError && err.code == 'draft_exists') {
          _draft = RegExp(r'[0-9a-f]{24}').firstMatch(err.message)?.group(0);
          _error = 'This school already has a draft invoice. Finish or void it before drafting another.';
        } else {
          _error = errorText(friendly(err));
        }
      });
    }
  }

  Widget _schoolField() {
    if (!_seeSubs) return SchoolPicker(value: _picked, onChanged: (v) => setState(() => _picked = v));
    final schools = _schools;
    if (schools == null) return const Skeleton(rows: 1, height: 54);
    final chosen = schools.where((s) => s.id == _schoolId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldInput(
          spec: FieldSpec(
            'school',
            'School',
            type: FieldType.select,
            required: true,
            placeholder: 'Pick a school…',
            options: [for (final s in schools) (s.id, s.name)],
          ),
          value: _schoolId,
          onChanged: (v) => setState(() => _schoolId = '$v'),
        ),
        if (schools.isEmpty) const Hint('No school has an active subscription, so there is nothing to invoice.'),
        if (_schoolId.isNotEmpty && chosen == null && schools.isNotEmpty) const Hint('This school has no active subscription.', bad: true),
        if (chosen != null)
          Hint(chosen.subs.map((s) => '${s.str('plan_name')}: ${money(perPeriod(s), s.str('currency'))} per ${periodName(s.i('months'))}').join(' · ')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final months = _months;
    return ModalFrame(
      title: 'Draft an invoice',
      intro: 'One line per active subscription of the school, at its seats, price and discount. Nothing is sent until you issue it.',
      busy: _busy,
      submit: 'Make draft',
      onSubmit: _submit,
      error: _error,
      errorAction: _draft == null ? null : TextButton(onPressed: () => Navigator.of(context).pop(_draft), child: const Text('Open the draft')),
      children: [
        _schoolField(),
        const SizedBox(height: 14),
        FieldInput(
          spec: const FieldSpec('due', 'Due', type: FieldType.date, required: true),
          value: _due,
          onChanged: (v) => setState(() => _due = v as int?),
        ),
        const SizedBox(height: 8),
        FieldInput(
          spec: const FieldSpec(
            'extra',
            'Charge extra seats from usage',
            type: FieldType.checkbox,
            hint: 'Learners above the seats in these months, spread over the plan period, added as an extra seats line.',
          ),
          value: _extra,
          onChanged: (v) => setState(() => _extra = v == true),
        ),
        if (_extra) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: MonthField(label: 'From', value: _from, onChanged: (v) => setState(() => _from = v)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MonthField(label: 'To', value: _to, onChanged: (v) => setState(() => _to = v)),
              ),
            ],
          ),
          if (months.isNotEmpty)
            Hint('${plural(months.length, 'month')}: ${monthName(months.first)}${months.length > 1 ? ' to ${monthName(months.last)}' : ''}'),
        ],
      ],
    );
  }
}

// Billing > Subscriptions: the list, a subscription's detail (seats, discount, dates, grades, learners by
// month, status moves) and subscribing a school.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import '../session.dart';
import 'billing_common.dart';
import 'billing_kit.dart';
import 'schools_kit.dart' show SelectFilter;

const _tabs = [('', 'All'), ('1', 'Active'), ('0', 'Trial'), ('2', 'Past due'), ('3', 'Cancelled')];

class SubscriptionsSection extends StatefulWidget {
  const SubscriptionsSection({super.key, required this.args, required this.id, required this.creating, required this.head});
  final RouteArgs args;
  final String? id;
  final bool creating;
  final List<Widget> head;
  @override
  State<SubscriptionsSection> createState() => _SubscriptionsSectionState();
}

class _SubscriptionsSectionState extends State<SubscriptionsSection> {
  List<Json> _items = [];
  bool _loading = true;
  Object? _error;
  int _seq = 0;
  bool _creatingOpen = false;

  String? get _school => widget.args.q('school');
  String get _path => '/billing/subscriptions${widget.id == null ? '' : '/${widget.id}'}';

  @override
  void initState() {
    super.initState();
    _load();
    _maybeCreate();
  }

  @override
  void didUpdateWidget(covariant SubscriptionsSection old) {
    super.didUpdateWidget(old);
    if (old.args.q('school') != _school) _load();
    _maybeCreate();
  }

  Future<void> _load({bool quiet = false}) async {
    final mine = ++_seq;
    if (!quiet) setState(() => (_loading = true, _error = null));
    try {
      final r = await api.subscriptions(school: (_school ?? '').isEmpty ? null : _school);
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

  void _open(String id) => context.go(withQuery('/billing/subscriptions/$id', widget.args.query));
  void _close() => context.go(withQuery('/billing/subscriptions', widget.args.query));

  void _maybeCreate() {
    if (!widget.creating || _creatingOpen || !can('subscriptions', 'subscribe')) return;
    _creatingOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final s = _school;
      final preset = (s ?? '').isEmpty ? null : (id: s!, name: _items.where((x) => x.str('school') == s).firstOrNull?.str('school_name') ?? '');
      final made = await openModal<String>(context, (c) => NewSubscription(school: preset));
      if (!mounted) return;
      if (made != null) _load(quiet: true);
      context.go(withQuery(made != null ? '/billing/subscriptions/$made' : _path, widget.args.query, {'new': null}));
      _creatingOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final st = args.q('status') ?? '', q = (args.q('q') ?? '').toLowerCase();
    final shown = _items
        .where(
          (s) =>
              (st.isEmpty || '${s.i('status')}' == st) &&
              (q.isEmpty || s.str('school_name').toLowerCase().contains(q) || s.str('plan_name').toLowerCase().contains(q)),
        )
        .toList();
    int count(int x) => _items.where((s) => s.i('status') == x).length;

    final list = <Widget>[
      ...widget.head,
      ListFilters(
        args: args,
        path: _path,
        statuses: [for (final t in _tabs) (t.$1, t.$2, t.$1 == '2' || t.$1 == '0' ? count(int.parse(t.$1)) : null)],
        schoolName: _items.firstOrNull?.str('school_name'),
        placeholder: 'Search by school or plan',
      ),
      if (_error != null)
        ErrorState(error: _error, retry: _load)
      else if (_loading)
        const Skeleton(rows: 6, height: 64)
      else if (shown.isEmpty)
        EmptyState(
          icon: Icons.school_outlined,
          title: q.isNotEmpty || st.isNotEmpty ? 'No subscriptions match' : 'No subscriptions yet',
          body: can('subscriptions', 'subscribe') && q.isEmpty ? 'Put a school on a plan with the Subscribe a school button.' : null,
        )
      else ...[
        Group(
          children: [
            for (final s in shown)
              BillRow(
                name: s.str('school_name'),
                school: s.s('school'),
                sub:
                    '${s.str('plan_name')} · ${s.i('unit') == 0 ? '${n(s.i('seats'))} seats' : 'whole school'}${s.i('discount') != 0 ? ' · ${s.i('discount')}% off' : ''}',
                amount: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: money(perPeriod(s), s.str('currency'))),
                      TextSpan(text: ' / ${periodName(s.i('months'))}', style: Ex.mutedSmall),
                    ],
                  ),
                ),
                amountSub: '${s.i('status') == 3 ? 'ended' : 'until'} ${date(s.n('ends'))}',
                status: label(subscriptionStatus, s.n('status')),
                selected: widget.id == s.str('id'),
                onTap: () => _open(s.str('id')),
              ),
          ],
        ),
        if (_items.length >= 300)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text('Showing the newest 300 subscriptions. Open a school to see all of its own.', style: Ex.mutedSmall, textAlign: TextAlign.center),
          ),
      ],
    ];

    final id = widget.id;
    return DetailSplit(
      wideDetail: true,
      list: list,
      detailTitle: 'Subscription',
      onClose: _close,
      detail: id == null ? null : SubscriptionDetail(key: ValueKey(id), id: id, onChanged: () => _load(quiet: true)),
    );
  }
}

// ---------- one subscription ----------

class SubscriptionDetail extends StatefulWidget {
  const SubscriptionDetail({super.key, required this.id, required this.onChanged});
  final String id;
  final VoidCallback onChanged;
  @override
  State<SubscriptionDetail> createState() => _SubscriptionDetailState();
}

class _SubscriptionDetailState extends State<SubscriptionDetail> {
  Json? _sub;
  Object? _error;
  bool _busy = false;

  /// The plan's grades (null until known, or when the caller cannot view plans).
  List<Json>? _planGrades;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _error = null);
    try {
      final r = await api.subscription(widget.id);
      if (!mounted) return;
      setState(() => _sub = r);
      if (_planGrades == null && can('plans', 'view')) {
        final p = await api.plan(r.str('plan'));
        if (mounted) setState(() => _planGrades = p.list('grades'));
      }
    } catch (e) {
      if (mounted && _sub == null) setState(() => _error = e);
    }
  }

  void _changed(Json r, String text) {
    if (mounted) setState(() => _sub = r);
    toast(text);
    widget.onChanged();
  }

  Future<void> _act(Future<void> Function() run) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await run();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _canEdit => can('subscriptions', 'change seats') || can('subscriptions', 'set discount') || can('subscriptions', 'subscribe');

  /// After a status change: the API moves a trial school to active when it gets an active subscription, and an
  /// active school back to trial when its last live subscription is cancelled. Says so when the school changed.
  Future<void> _statusChanged(Json before, Json r, String text) async {
    var note = '';
    if (before.i('status') != r.i('status') && session.canAny('schools', 'view')) {
      try {
        final school = await api.school(r.str('school'));
        if (r.i('status') == 3 && school.i('status') == 0) {
          note = ' · school back on trial';
        } else if (r.i('status') == 1 && school.i('status') == 1) {
          note = ' · school active';
        }
      } catch (_) {
        // The toast still says what happened to the subscription.
      }
    }
    _changed(r, text + note);
  }

  void _edit(Json s) {
    final seats = s.i('unit') == 0 && can('subscriptions', 'change seats');
    final discount = can('subscriptions', 'set discount');
    final status = can('subscriptions', 'subscribe') && s.i('status') != 3;
    openForm(
      context,
      title: 'Edit subscription',
      intro: '${s.str('school_name')} on ${s.str('plan_name')}. Changes apply to the next invoice; issued invoices keep their lines.',
      submit: 'Save',
      fields: [
        if (seats)
          FieldSpec(
            'seats',
            'Seats',
            type: FieldType.number,
            required: true,
            value: '${s.i('seats')}',
            hint: 'Learners paid for. More learners than this are billed as extra seats.',
          ),
        if (discount) FieldSpec('discount', 'Discount (%)', type: FieldType.number, required: true, value: '${s.i('discount')}'),
        if (status) ...[
          FieldSpec(
            'status',
            'Status',
            type: FieldType.select,
            required: true,
            value: '${s.i('status')}',
            options: [
              for (final x in [0, 1, 2]) ('$x', subscriptionStatus[x]!.$1),
            ],
          ),
          FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: s.n('ends')),
        ],
      ],
      onSubmit: (v) async {
        final b = <String, Object>{};
        if (seats) {
          final x = int.tryParse(v.text('seats') ?? '');
          if (x == null || x < 0) throw bad('Seats must be a whole number');
          if (x != s.i('seats')) b['seats'] = x;
        }
        if (discount) {
          final d = int.tryParse(v.text('discount') ?? '');
          if (d == null || d < 0 || d > 100) throw bad('Discount is a whole percent from 0 to 100');
          if (d != s.i('discount')) b['discount'] = d;
        }
        if (status) {
          final st = int.parse(v['status'] as String);
          if (st != s.i('status')) b['status'] = st;
          final ends = v.ms('ends');
          if (ends != null) {
            if (ends <= s.i('starts')) throw bad('It must end after it starts');
            if (date(ends) != date(s.n('ends'))) b['ends'] = ends;
          }
        }
        if (b.isEmpty) return;
        await _statusChanged(s, await api.updateSubscription(s.str('id'), b), 'Subscription saved');
      },
    );
  }

  void _setStatus(Json s, int status, String text) => _act(() async => _statusChanged(s, await api.updateSubscription(s.str('id'), {'status': status}), text));

  void _cancel(Json s) => confirmAction(
    context,
    title: 'Cancel ${s.str('school_name')}’s ${s.str('plan_name')}?',
    body:
        'It stops being invoiced. Invoices already made stay as they are. If this is the school’s last subscription that is not cancelled, '
        'an active school goes back to trial; subscribing it again makes it active.',
    action: 'Cancel subscription',
    run: () async => _statusChanged(s, await api.updateSubscription(s.str('id'), {'status': 3}), 'Subscription cancelled'),
  );

  Future<void> _grades(Json s) async {
    final r = await openModal<Json>(context, (c) => _GradesForm(sub: s, grades: _planGrades!));
    if (r != null) _changed(r, 'Grades saved');
  }

  @override
  Widget build(BuildContext context) {
    final s = _sub;
    if (s == null) {
      return _error != null ? ErrorState(error: _error, retry: _fetch) : const Padding(padding: EdgeInsets.all(22), child: Skeleton(rows: 6, height: 44));
    }
    final status = s.i('status');
    final pg = _planGrades;
    final grades = s.list('grades');
    final mayActivate = can('subscriptions', 'subscribe');

    // The web's .drawer-body: 22 px round on wide screens, 18/16/28 on phones.
    final wide = isWide(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(wide ? 22 : 16, 18, wide ? 22 : 16, wide ? 32 : 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SchoolMark(name: s.str('school_name'), id: s.s('school'), size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SchoolLink(id: s.str('school'), name: s.str('school_name'), style: Ex.heading(size: 20), plain: true),
                  const SizedBox(height: 3),
                  Text('${s.str('plan_name')} · ${priceText(s)}', style: Ex.text(size: 13.5, color: Ex.muted)),
                  const SizedBox(height: 6),
                  StatusChip(label(subscriptionStatus, status)),
                ],
              ),
            ),
            // Room for the drawer's close button, as the web's drawer head.
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 16),
        // As the web's bill toolbar: icon buttons on the left, the main action pushed to the right (all right on phones).
        Row(
          spacing: 8,
          children: [
            if (!isWide(context)) const Spacer(),
            if (_canEdit && status != 3) Tip(icon: Icons.edit_outlined, label: 'Edit seats, discount and dates', onPressed: _busy ? null : () => _edit(s)),
            if (can('subscriptions', 'change grades') && can('plans', 'view') && status != 3 && (pg?.isNotEmpty ?? false))
              Tip(icon: Icons.layers_outlined, label: 'Change grades', onPressed: _busy ? null : () => _grades(s)),
            if (can('invoices', 'issue') && (status == 1 || status == 2))
              Tip(
                icon: Icons.receipt_long_outlined,
                label: 'Draft an invoice for this school',
                onPressed: () => context.go('/billing/invoices?school=${s.str('school')}&new=1'),
              ),
            if (can('subscriptions', 'cancel') && status != 3)
              Tip(icon: Icons.block, label: 'Cancel subscription', danger: true, onPressed: _busy ? null : () => _cancel(s)),
            if (isWide(context)) const Spacer(),
            if (status == 0 && mayActivate)
              FilledButton.icon(
                onPressed: _busy ? null : () => _setStatus(s, 1, 'Subscription active'),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Activate'),
              ),
            if (status == 2 && mayActivate)
              FilledButton.icon(
                onPressed: _busy ? null : () => _setStatus(s, 1, 'Back to active'),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Mark active'),
              ),
            if (status == 3 && mayActivate)
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _setStatus(s, 1, 'Subscription restored'),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Restore'),
              ),
          ],
        ),
        const SizedBox(height: 18),
        FactGrid([
          ('Seats', Text(s.i('unit') == 0 ? n(s.i('seats')) : 'Whole school')),
          ('Discount', Text(s.i('discount') != 0 ? '${s.i('discount')}%' : 'None')),
          ('Per ${periodName(s.i('months'))}', Text(money(perPeriod(s), s.str('currency')))),
          ('Runs', Text('${date(s.n('starts'))} – ${date(s.n('ends'))}')),
        ]),
        const BlockTitle('Grades'),
        if (grades.isEmpty)
          Text(
            'Every grade the plan covers${pg != null && pg.isNotEmpty
                ? ': ${pg.map((g) => g.str('name')).join(', ')}'
                : pg != null
                ? ' (the whole school)'
                : ''}.',
            style: Ex.mutedSmall,
          )
        else
          Wrap(spacing: 6, runSpacing: 6, children: [for (final g in grades) ToneChip(g.str('name'), tone: Tone.info)]),
        _Usage(sub: s, onChanged: (r) => _changed(r, 'Learners saved')),
      ],
    );
  }
}

// ---------- learners by month ----------

/// Learners by month: the school reports them; staff can correct a month or add one.
class _Usage extends StatefulWidget {
  const _Usage({required this.sub, required this.onChanged});
  final Json sub;
  final ValueChanged<Json> onChanged;
  @override
  State<_Usage> createState() => _UsageState();
}

class _UsageState extends State<_Usage> {
  String _month = monthKey();
  final _learners = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _learners.dispose();
    super.dispose();
  }

  bool get _editable => session.can('usage', 'view') && can('subscriptions', 'change seats') && widget.sub.i('status') != 3;

  /// correct: editing a listed month replaces its count; adding a month keeps the highest, like the school's reports.
  Future<void> _save(String m, String value, {bool correct = false}) async {
    final v = int.tryParse(value.trim());
    if (m.isEmpty || v == null || v < 0) return toast('Enter a whole number of learners', bad: true);
    setState(() => _busy = true);
    try {
      widget.onChanged(await api.setUsage(widget.sub.str('id'), month: m, learners: v, correct: correct));
      if (!correct) _learners.clear();
    } catch (e) {
      toastError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sub;
    final perLearner = s.i('unit') == 0;
    final usage = s.list('usage');
    final edit = _editable;
    final head = Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BlockTitle('Learners by month'),
        Text(
          'The school reports its learner count daily and each month keeps the highest. Editing a listed month replaces its count, so an over-count can be fixed; '
          'adding a month that is already listed keeps the higher count. '
          '${perLearner ? 'Learners above the seats are billed as extra seats.' : 'This plan is per school, so learners do not change the price.'}',
          style: Ex.mutedSmall,
        ),
        const SizedBox(height: 8),
        _UsageLine(
          month: Text('Month', style: head),
          learners: Text('Learners', style: head),
          extra: perLearner
              ? Tooltip(
                  message: 'Learners above the seats',
                  child: Text('Extra', style: head, textAlign: TextAlign.right),
                )
              : null,
          action: edit ? const SizedBox() : null,
          strong: true,
        ),
        if (usage.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: isWide(context) ? 12 : 6),
            child: Text('No months reported yet.', style: Ex.mutedSmall),
          ),
        for (final u in usage)
          _UsageRow(
            key: ValueKey(u.str('month')),
            sub: s,
            month: u.str('month'),
            learners: u.i('learners'),
            editable: edit,
            busy: _busy,
            onSave: (m, v) => _save(m, v, correct: true),
          ),
        if (edit)
          _UsageLine(
            // A compact month picker in the table row, as the web's month input (no label above it).
            month: Align(
              alignment: Alignment.centerLeft,
              child: SelectFilter(label: 'Month', value: _month, options: monthOptions(), onChanged: (v) => setState(() => _month = v)),
            ),
            learners: TextField(
              controller: _learners,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(hintText: 'Learners', isDense: true),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(_month, _learners.text),
            ),
            extra: perLearner ? const SizedBox() : null,
            action: Tip(
              icon: Icons.add,
              label: 'Add month',
              size: 18,
              onPressed: _busy || _learners.text.trim().isEmpty ? null : () => _save(_month, _learners.text),
            ),
          ),
      ],
    );
  }
}

/// One line of the usage table: month, learners, extra (per-learner plans), and a save/add button.
class _UsageLine extends StatelessWidget {
  const _UsageLine({required this.month, required this.learners, this.extra, this.action, this.strong = false});
  final Widget month;
  final Widget learners;
  final Widget? extra;
  final Widget? action;
  final bool strong;
  @override
  Widget build(BuildContext context) {
    // Columns as the web's table: Month and Learners share the width, Extra is narrower, the button 48px.
    final wide = isWide(context);
    return Container(
      padding: EdgeInsets.symmetric(vertical: strong ? 10 : 6, horizontal: wide ? 12 : 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: strong ? Ex.line3 : Ex.line2)),
      ),
      child: Row(
        children: [
          Expanded(flex: 5, child: month),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: strong
                ? learners
                : Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(width: wide ? 120 : 72, child: learners),
                  ),
          ),
          if (extra != null) ...[
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Align(alignment: Alignment.centerRight, child: extra),
            ),
          ],
          if (action != null) ...[const SizedBox(width: 8), SizedBox(width: 40, child: action)],
        ],
      ),
    );
  }
}

class _UsageRow extends StatefulWidget {
  const _UsageRow({
    super.key,
    required this.sub,
    required this.month,
    required this.learners,
    required this.editable,
    required this.busy,
    required this.onSave,
  });
  final Json sub;
  final String month;
  final int learners;
  final bool editable;
  final bool busy;
  final Future<void> Function(String month, String value) onSave;
  @override
  State<_UsageRow> createState() => _UsageRowState();
}

class _UsageRowState extends State<_UsageRow> {
  late final _c = TextEditingController(text: '${widget.learners}');

  @override
  void didUpdateWidget(covariant _UsageRow old) {
    super.didUpdateWidget(old);
    if (old.learners != widget.learners) _c.text = '${widget.learners}';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seats = widget.sub.i('seats');
    final over = widget.learners > seats;
    final dirty = _c.text != '${widget.learners}';
    return _UsageLine(
      month: Text(monthName(widget.month), style: Ex.text(size: 14)),
      learners: widget.editable
          ? Semantics(
              label: 'Learners in ${monthName(widget.month)}',
              child: TextField(
                controller: _c,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(isDense: true),
                onChanged: (_) => setState(() {}),
                onSubmitted: (v) => widget.onSave(widget.month, v),
              ),
            )
          : Text(n(widget.learners), textAlign: TextAlign.right, style: Ex.text(size: 14)),
      extra: widget.sub.i('unit') == 0
          ? Text(
              over ? '+${n(widget.learners - seats)}' : '—',
              textAlign: TextAlign.right,
              style: Ex.text(size: 14, color: over ? Ex.redInk : Ex.muted),
            )
          : null,
      action: widget.editable
          ? (dirty
                ? Tip(icon: Icons.check, label: 'Save', size: 18, onPressed: widget.busy ? null : () => widget.onSave(widget.month, _c.text))
                : const SizedBox())
          : null,
    );
  }
}

// ---------- grades ----------

/// Pops with the saved subscription.
class _GradesForm extends StatefulWidget {
  const _GradesForm({required this.sub, required this.grades});
  final Json sub;
  final List<Json> grades;
  @override
  State<_GradesForm> createState() => _GradesFormState();
}

class _GradesFormState extends State<_GradesForm> {
  late Set<String> _picked = {...(widget.sub.list('grades').isNotEmpty ? widget.sub.list('grades') : widget.grades).map((g) => g.str('id'))};
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_picked.isEmpty) return setState(() => _error = 'Pick at least one grade');
    setState(() => (_busy = true, _error = null));
    try {
      final all = _picked.length == widget.grades.length;
      final r = await api.updateSubscription(widget.sub.str('id'), {'grades': all ? <String>[] : _picked.toList()});
      if (mounted) Navigator.of(context).pop(r);
    } catch (e) {
      if (mounted) setState(() => (_busy = false, _error = errorText(e)));
    }
  }

  @override
  Widget build(BuildContext context) => ModalFrame(
    title: 'Grades',
    intro: 'The grades of ${widget.sub.str('plan_name')} that ${widget.sub.str('school_name')} uses. Learner usage counts only these.',
    busy: _busy,
    submit: 'Save grades',
    onSubmit: _submit,
    error: _error,
    children: [GradePicks(grades: widget.grades, picked: _picked, onChanged: (s) => setState(() => _picked = s))],
  );
}

// ---------- subscribing ----------

/// Pops with the new subscription's id.
class NewSubscription extends StatefulWidget {
  const NewSubscription({super.key, this.school});
  final SchoolPick? school;
  @override
  State<NewSubscription> createState() => _NewSubscriptionState();
}

class _NewSubscriptionState extends State<NewSubscription> {
  /// A field label above its input, as the web's <label>.
  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t, style: Ex.text(size: 14, weight: FontWeight.w600)),
  );

  Widget _labelled(String label, Widget input) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_label(label), input]);

  List<Json>? _plans;
  late SchoolPick? _picked = widget.school;
  String? _presetName;
  String _planId = '';
  final _seats = TextEditingController();
  final _discount = TextEditingController(text: '0');
  String _status = '1';
  int? _starts = startOfToday();
  int? _ends;
  bool _endsTouched = false;
  Set<String> _grades = {};
  bool _busy = false;
  String? _error;

  Json? get _plan => _plans?.where((p) => p.str('id') == _planId).firstOrNull;

  @override
  void initState() {
    super.initState();
    if (can('plans', 'view')) {
      api.plans().then(
        (l) {
          if (mounted) setState(() => _plans = l.where((p) => p.i('status') == 0).toList());
        },
        onError: (Object e) {
          if (mounted) setState(() => (_plans = [], _error = errorText(e)));
        },
      );
    }
    final preset = widget.school;
    if (preset != null && preset.name.isEmpty && session.canAny('schools', 'view')) {
      api.school(preset.id).then((s) {
        if (mounted) setState(() => _presetName = s.str('name'));
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    _seats.dispose();
    _discount.dispose();
    super.dispose();
  }

  /// The pick, named once the preset school's name is known.
  SchoolPick? get _school {
    final s = _picked;
    if (s != null && s.name.isEmpty && s.id == widget.school?.id) return (id: s.id, name: _presetName ?? '');
    return s;
  }

  /// One period long, ending the day before, unless the end was set by hand.
  void _autoEnds() {
    final p = _plan, s = _starts;
    if (p == null || s == null || _endsTouched) return;
    final d = DateTime.fromMillisecondsSinceEpoch(s);
    _ends = DateTime(d.year, d.month + p.i('months'), d.day - 1).millisecondsSinceEpoch;
  }

  void _pickPlan(String id) => setState(() {
    _planId = id;
    _grades = {...?_plan?.list('grades').map((g) => g.str('id'))};
    _autoEnds();
  });

  Future<void> _submit() async {
    final s = _school, p = _plan;
    if (s == null) return setState(() => _error = 'Pick a school');
    if (p == null) return setState(() => _error = 'Pick a plan');
    final perLearner = p.i('unit') == 0;
    final seatN = perLearner ? int.tryParse(_seats.text.trim()) : 0;
    if (perLearner && (seatN == null || seatN < 1)) return setState(() => _error = 'Seats must be a whole number of learners');
    final d = _discount.text.trim().isEmpty ? 0 : int.tryParse(_discount.text.trim());
    if (d == null || d < 0 || d > 100) return setState(() => _error = 'Discount is a whole percent from 0 to 100');
    if (_starts == null || _ends == null || _ends! <= _starts!) return setState(() => _error = 'It must end after it starts');
    final planGrades = p.list('grades');
    if (planGrades.isNotEmpty && _grades.isEmpty) return setState(() => _error = 'Pick at least one grade');
    setState(() => (_busy = true, _error = null));
    try {
      final all = _grades.length == planGrades.length;
      final r = await api.subscribe({
        'school': s.id,
        'plan': p.str('id'),
        'seats': seatN,
        'status': int.parse(_status),
        'starts': _starts,
        'ends': _ends,
        if (d != 0) 'discount': d,
        if (!all) 'grades': _grades.toList(),
      });
      toast('${s.name.isEmpty ? 'School' : s.name} is on ${p.str('name')}');
      if (mounted) Navigator.of(context).pop(r.str('id'));
    } catch (e) {
      if (mounted) setState(() => (_busy = false, _error = errorText(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _plan;
    final plans = _plans;
    final seatsN = int.tryParse(_seats.text.trim()) ?? 0;
    return ModalFrame(
      title: 'Subscribe a school',
      intro:
          'Puts a school on a plan. An active subscription makes a school on trial active (also one sent back to trial when its subscriptions were cancelled).',
      busy: _busy,
      submit: 'Subscribe',
      onSubmit: p == null ? null : _submit,
      error: _error,
      children: [
        SchoolPicker(value: _school, onChanged: (v) => setState(() => _picked = v)),
        const SizedBox(height: 14),
        if (!can('plans', 'view'))
          const Hint('You need permission to view plans to subscribe a school.')
        else if (plans == null)
          const Skeleton(rows: 1, height: 54)
        else
          FieldInput(
            spec: FieldSpec(
              'plan',
              'Plan',
              type: FieldType.select,
              required: true,
              placeholder: 'Pick a plan…',
              options: [for (final x in plans) (x.str('id'), '${x.str('name')} · ${priceText(x)}')],
            ),
            value: _planId,
            onChanged: (v) => _pickPlan('$v'),
          ),
        if (p != null) ...[
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.i('unit') == 0)
                Expanded(
                  child: _labelled(
                    'Seats',
                    TextField(
                      controller: _seats,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: 'Learners paid for'),
                    ),
                  ),
                ),
              if (p.i('unit') == 0 && can('subscriptions', 'set discount')) const SizedBox(width: 12),
              if (can('subscriptions', 'set discount'))
                Expanded(
                  child: _labelled('Discount (%)', TextField(controller: _discount, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}))),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FieldInput(
                  spec: const FieldSpec('starts', 'Starts', type: FieldType.date, required: true),
                  value: _starts,
                  onChanged: (v) => setState(() {
                    _starts = v as int?;
                    _autoEnds();
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FieldInput(
                  spec: const FieldSpec('ends', 'Ends', type: FieldType.date, required: true),
                  value: _ends,
                  onChanged: (v) => setState(() {
                    _endsTouched = true;
                    _ends = v as int?;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _label('Status'),
          // Two radios in a row, as the web.
          RadioGroup<String>(
            groupValue: _status,
            onChanged: (v) => setState(() => _status = v ?? _status),
            child: Row(
              children: [
                for (final (v, t) in const [('1', 'Active'), ('0', 'Trial')])
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    hoverColor: Colors.transparent,
                    onTap: () => setState(() => _status = v),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: Radio<String>(value: v, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: VisualDensity.compact),
                          ),
                          const SizedBox(width: 8),
                          Text(t, style: Ex.text(size: 14)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _label('Grades'),
          if (p.list('grades').isEmpty)
            const Hint('This plan covers the whole school.')
          else ...[
            GradePicks(grades: p.list('grades'), picked: _grades, onChanged: (s) => setState(() => _grades = s)),
            Hint(_grades.length == p.list('grades').length ? 'Every grade of the plan.' : '${n(_grades.length)} of ${n(p.list('grades').length)} grades.'),
          ],
          if (p.i('unit') == 0 && seatsN > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${money(perPeriod({'unit': 0, 'seats': seatsN, 'price': p.i('price'), 'discount': int.tryParse(_discount.text.trim()) ?? 0}), p.str('currency'))} '
                'per ${periodName(p.i('months'))}, before extra seats.',
                style: Ex.mutedSmall,
              ),
            ),
        ],
      ],
    );
  }
}

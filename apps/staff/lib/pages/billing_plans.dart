// Billing > Plans: what Eduxal sells, with editing, retiring and offering again.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import '../session.dart';
import 'billing_common.dart';
import 'billing_kit.dart';

class PlansSection extends StatefulWidget {
  const PlansSection({super.key, required this.args, required this.creating, required this.head});
  final RouteArgs args;
  final bool creating;
  final List<Widget> head;
  @override
  State<PlansSection> createState() => _PlansSectionState();
}

class _PlansSectionState extends State<PlansSection> {
  List<Json> _items = [];
  bool _loading = true;
  Object? _error;
  bool _creatingOpen = false;

  @override
  void initState() {
    super.initState();
    _load();
    _maybeCreate();
  }

  @override
  void didUpdateWidget(covariant PlansSection old) {
    super.didUpdateWidget(old);
    _maybeCreate();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => (_loading = true, _error = null));
    try {
      final r = await api.plans();
      if (mounted) setState(() => (_items = r, _error = null));
    } catch (e) {
      if (!mounted) return;
      if (quiet) {
        toastError(e);
      } else {
        setState(() => _error = e);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _maybeCreate() {
    if (!widget.creating || _creatingOpen || !can('plans', 'create')) return;
    _creatingOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final done = await openModal<bool>(context, (c) => const PlanForm());
      if (!mounted) return;
      if (done == true) _load(quiet: true);
      context.go(withQuery('/billing/plans', widget.args.query, {'new': null}));
      _creatingOpen = false;
    });
  }

  Future<void> _edit(Json p) async {
    final done = await openModal<bool>(context, (c) => PlanForm(plan: p));
    if (done == true) _load(quiet: true);
  }

  Future<void> _delete(Json p) async {
    final ok = await confirmAction(
      context,
      title: 'Delete ${p.str('name')}?',
      body: 'Nobody is subscribed to it. This cannot be undone.',
      action: 'Delete plan',
      run: () => api.deletePlan(p.str('id')),
    );
    if (!ok) return;
    toast('Plan deleted');
    _load();
  }

  void _retire(Json p) => confirmAction(
    context,
    title: 'Retire ${p.str('name')}?',
    body: 'No new school can be put on it. The ${plural(p.i('subscriptions'), 'subscription')} already on it carry on and keep being invoiced.',
    action: 'Retire plan',
    run: () async {
      await api.updatePlan(p.str('id'), {'status': 1});
      toast('${p.str('name')} retired');
      await _load(quiet: true);
    },
  );

  Future<void> _restore(Json p) async {
    try {
      await api.updatePlan(p.str('id'), {'status': 0});
      toast('${p.str('name')} is offered again');
      await _load(quiet: true);
    } catch (e) {
      toastError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = <Widget>[
      ...widget.head,
      if (_error != null)
        ErrorState(error: _error, retry: _load)
      else if (_loading)
        const Skeleton(rows: 4, height: 72)
      else if (_items.isEmpty)
        EmptyState(
          icon: Icons.layers_outlined,
          title: 'No plans yet',
          body: can('plans', 'create') ? 'Add what Eduxal sells.' : null,
          action: can('plans', 'create')
              ? Tip(
                  icon: LucideIcons.tagPlus,
                  label: 'New plan',
                  primary: true,
                  onPressed: () => context.go(Uri(path: GoRouterState.of(context).uri.path, queryParameters: {...widget.args.query, 'new': '1'}).toString()),
                )
              : null,
        )
      else
        for (final p in _items)
          _PlanRow(
            plan: p,
            onEdit: can('plans', 'edit') ? () => _edit(p) : null,
            onRetire: can('plans', 'retire') ? () => _retire(p) : null,
            onRestore: can('plans', 'retire') ? () => _restore(p) : null,
            onDelete: can('plans', 'delete') && p.i('subscriptions') == 0 ? () => _delete(p) : null,
          ),
    ];
    return DetailSplit(list: list, detailTitle: 'Plan', onClose: () {});
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.plan, this.onEdit, this.onRetire, this.onRestore, this.onDelete});
  final Json plan;
  final VoidCallback? onEdit, onRetire, onRestore, onDelete;
  @override
  Widget build(BuildContext context) {
    final p = plan;
    final retired = p.i('status') == 1;
    final grades = p.list('grades');
    final subs = p.i('subscriptions');
    final subsText = subs != 0 ? plural(subs, 'subscription') : 'No subscriptions';
    final wide = isWide(context);
    final actions = TipGroup(
      keep: 2,
      spacing: 6,
      tips: [
        if (onEdit != null) Tip(icon: Icons.edit_outlined, label: 'Edit plan', size: 18, onPressed: onEdit),
        if (onRetire != null)
          retired
              ? Tip(icon: Icons.refresh, label: 'Offer again', size: 18, onPressed: onRestore)
              : Tip(icon: Icons.archive_outlined, label: 'Retire plan', size: 18, danger: true, onPressed: onRetire),
        if (onDelete != null) Tip(icon: LucideIcons.trash2, label: 'Delete plan', size: 18, danger: true, onPressed: onDelete),
      ],
    );
    return Opacity(
      opacity: retired ? 0.7 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Ex.line2)),
        ),
        child: Row(
          // As the web: the icon is centred on the row; on phones the count and the buttons share the last line.
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Ex.infoSoft, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.layers_outlined, size: 18, color: Ex.ink2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(p.str('name'), style: Ex.text(size: 15, weight: FontWeight.w600)),
                      if (retired) StatusChip(label(planStatus, 1)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(priceText(p), style: Ex.mutedSmall),
                  const SizedBox(height: 4),
                  if (grades.isEmpty)
                    Text('Whole school', style: Ex.mutedSmall)
                  else
                    for (final (cur, gs) in byCurriculum(grades))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              cur,
                              style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Ex.muted),
                            ),
                            for (final g in gs.take(8)) ToneChip(g.str('name')),
                            if (gs.length > 8) Text('+${n(gs.length - 8)}', style: Ex.mutedSmall),
                          ],
                        ),
                      ),
                  if (!wide) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: Text(subsText, style: Ex.mutedSmall)),
                        actions,
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (wide) ...[const SizedBox(width: 12), Text(subsText, style: Ex.mutedSmall), const SizedBox(width: 12), actions],
          ],
        ),
      ),
    );
  }
}

/// New plan, or editing one. Pops true once saved.
class PlanForm extends StatefulWidget {
  const PlanForm({super.key, this.plan});
  final Json? plan;
  @override
  State<PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends State<PlanForm> {
  late final Json? _p = widget.plan;
  late final _name = TextEditingController(text: _p?.str('name') ?? '');
  late final _price = TextEditingController(text: _p == null ? '' : (_p.i('price') / 100).toStringAsFixed(2));
  late String _currency = _p?.str('currency') ?? 'KES';
  late String _unit = '${_p?.i('unit') ?? 0}';
  late String _months = '${_p?.i('months') ?? 3}';
  late Set<String> _picked = {...?_p?.list('grades').map((g) => g.str('id'))};
  List<Json>? _grades;
  final bool _mayCurriculums = session.canAny('curriculums', 'view');
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_mayCurriculums) {
      allGrades().then(
        (g) {
          if (mounted) setState(() => _grades = g);
        },
        onError: (_) {
          if (mounted) setState(() => _grades = []);
        },
      );
    } else {
      _grades = [];
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  /// Grades to choose from: every grade, plus the plan's own when the caller cannot list curriculums.
  List<Json> get _choices {
    final list = [...?_grades];
    for (final g in _p?.list('grades') ?? <Json>[]) {
      if (!list.any((x) => x['id'] == g['id'])) list.add(g);
    }
    return list;
  }

  List<String> get _currencies => ({'KES', ...session.countries.value.map((c) => c.str('currency')).where((c) => c.isNotEmpty)}.toList()..sort());

  Future<void> _submit() async {
    final cents = toCents(_price.text);
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Give the plan a name');
    if (cents == null || cents < 0 || _price.text.trim().isEmpty) return setState(() => _error = 'Enter a price, such as 450 or 450.50');
    setState(() => (_busy = true, _error = null));
    try {
      final g = _picked.toList();
      final p = _p;
      if (p != null) {
        final b = <String, Object>{};
        if (name != p.str('name')) b['name'] = name;
        if (cents != p.i('price')) b['price'] = cents;
        final before = {...p.list('grades').map((x) => x.str('id'))};
        if (g.length != before.length || g.any((x) => !before.contains(x))) b['grades'] = g;
        if (b.isNotEmpty) await api.updatePlan(p.str('id'), b);
        toast('Plan saved');
      } else {
        await api.createPlan({
          'name': name,
          'price': cents,
          'currency': _currency,
          'unit': int.parse(_unit),
          'months': int.parse(_months),
          if (g.isNotEmpty) 'grades': g,
        });
        toast('$name added');
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => (_busy = false, _error = errorText(e)));
    }
  }

  /// A field label above its input, as the web's <label>.
  Widget _label(String text, {String? note}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          if (note != null)
            TextSpan(
              text: ' $note',
              style: Ex.text(size: 13.5, color: Ex.muted, weight: FontWeight.w400),
            ),
        ],
      ),
      style: Ex.text(size: 14, weight: FontWeight.w600),
    ),
  );

  Widget _fixed(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label(label),
      InputDecorator(
        decoration: const InputDecoration(enabled: false),
        child: Text(value, style: Ex.text(size: 15, color: Ex.muted)),
      ),
    ],
  );

  Widget _select(String label, String value, List<(String, String)> options, ValueChanged<String> on) => FieldInput(
    spec: FieldSpec(label, label, type: FieldType.select, required: true, options: options),
    value: value,
    onChanged: (v) => on('$v'),
  );

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final choices = _choices;
    return ModalFrame(
      title: p == null ? 'New plan' : 'Edit plan',
      intro: p == null ? null : 'A new price applies to invoices drafted from now on. Issued invoices keep theirs.',
      busy: _busy,
      submit: p == null ? 'Add plan' : 'Save',
      onSubmit: _submit,
      error: _error,
      children: [
        _label('Name'),
        TextField(
          controller: _name,
          maxLength: 80,
          decoration: const InputDecoration(hintText: 'Junior Secondary', counterText: ''),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _label('Price'),
                  TextField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: '450.00'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: p == null
                  ? _select('Currency', _currency, [for (final c in _currencies) (c, c)], (v) => setState(() => _currency = v))
                  : _fixed('Currency', _currency),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: p == null
                  ? _select('Per', _unit, const [('0', 'Learner'), ('1', 'School')], (v) => setState(() => _unit = v))
                  : _fixed('Per', unitName[p.i('unit')] ?? ''),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: p == null
                  ? _select('Every', _months, const [
                      ('1', 'Month'),
                      ('3', 'Term (3 months)'),
                      ('6', '6 months'),
                      ('12', 'Year'),
                    ], (v) => setState(() => _months = v))
                  : _fixed('Every', periodName(p.i('months'))),
            ),
          ],
        ),
        if (p != null) const Hint('Currency, unit and period are fixed once a plan exists. Make a new plan to change them.'),
        const SizedBox(height: 14),
        _label('Grades', note: '(none: the whole school)'),
        if (_grades == null)
          const Skeleton(rows: 1, height: 80)
        else if (choices.isEmpty)
          Hint(_mayCurriculums ? 'No grades in any curriculum yet.' : 'You cannot view curriculums, so grades cannot be picked here.')
        else
          GradePicks(grades: choices, picked: _picked, onChanged: (s) => setState(() => _picked = s)),
      ],
    );
  }
}

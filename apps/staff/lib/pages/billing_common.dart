// Billing helpers: prices, billing conflicts in plain words, list filters, the school picker and grade picks.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../labels.dart';
import '../route_args.dart';
import '../session.dart';
import 'billing_kit.dart';

/// Billing permissions are held on the platform, so these checks pass no chain.
bool can(String resource, String action) => session.can(resource, action);

/// What a subscription costs per period, before extra seats.
int perPeriod(Json s) => (((s.i('unit') == 0 ? s.i('seats') : 1) * s.i('price') * (100 - s.i('discount'))) / 100).round();

String priceText(Json p) => '${money(p.i('price'), p.str('currency'))} per ${unitName[p.i('unit')] ?? 'unit'} per ${periodName(p.i('months'))}';

int startOfToday() {
  final d = DateTime.now();
  return DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
}

const day = 86400000;

ApiError bad(String message) => ApiError(400, 'invalid_field', message);

/// Billing conflicts from the API, in words staff can act on.
const _billingErrors = <String, String>{
  'duplicate_invoice': 'This school already has an invoice due on that day. Pick another due date, or open the existing invoice.',
  'subscription_not_found': 'That subscription is not this school’s, so it cannot have a line on this invoice.',
  'mixed_currencies': 'That subscription is billed in another currency. An invoice holds one currency; draft a separate invoice for it.',
  'overpayment': 'That is more than the balance. Record at most the balance; take any extra as a separate arrangement.',
  'invalid_move': 'The invoice cannot move to that status from where it is now. Refresh to see its current status.',
  'empty_invoice': 'An invoice needs at least one line and a total above zero before it can be issued.',
  'has_payments': 'Refund its payments before voiding it.',
  'final': 'Paid and void invoices do not change.',
  'not_draft': 'Only drafts can get new lines. Refresh to see its current status.',
  'no_subscriptions': 'This school has no active subscription, so there is nothing to invoice.',
};

Object friendly(Object e) => e is ApiError && _billingErrors[e.code] != null ? ApiError(e.status, e.code, _billingErrors[e.code]!) : e;

/// Runs an API call, turning billing conflicts into clear messages.
Future<T> billed<T>(Future<T> f) async {
  try {
    return await f;
  } catch (e) {
    throw friendly(e);
  }
}

/// "2027-01" .. "2027-03" -> each month in between, at most 24.
List<String> monthsBetween(String from, String to) {
  final out = <String>[];
  final f = from.split('-').map(int.parse).toList(), t = to.split('-').map(int.parse).toList();
  var y = f[0], m = f[1];
  while ((y < t[0] || (y == t[0] && m <= t[1])) && out.length < 24) {
    out.add('$y-${m.toString().padLeft(2, '0')}');
    if (++m > 12) {
      m = 1;
      y++;
    }
  }
  return out;
}

/// Months to pick from, newest first: `ahead` months after this one down to `back` months before it.
List<(String, String)> monthOptions({int back = 36, int ahead = 0}) {
  final now = DateTime.now();
  return [
    for (var k = ahead; k >= -back; k--)
      () {
        final key = monthKey(DateTime(now.year, now.month + k));
        return (key, monthName(key));
      }(),
  ];
}

/// A select of months, for usage and invoice ranges.
class MonthField extends StatelessWidget {
  const MonthField({super.key, required this.label, required this.value, required this.onChanged, this.ahead = 0});
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int ahead;
  @override
  Widget build(BuildContext context) => FieldInput(
    spec: FieldSpec(
      'month',
      label,
      type: FieldType.select,
      required: true,
      options: monthOptions(ahead: ahead),
    ),
    value: value,
    onChanged: (v) => onChanged('$v'),
  );
}

// ---------- list filters ----------

/// Status tabs, a school name search and, when the list is narrowed to one school, a chip to undo it.
/// Everything lives in the address (?status, ?q, ?school), like the web page.
class ListFilters extends StatefulWidget {
  const ListFilters({super.key, required this.args, required this.path, required this.statuses, this.schoolName, required this.placeholder});
  final RouteArgs args;

  /// The address of the current view, kept when filters change.
  final String path;
  final List<(String, String, int?)> statuses;
  final String? schoolName;
  final String placeholder;
  @override
  State<ListFilters> createState() => _ListFiltersState();
}

class _ListFiltersState extends State<ListFilters> {
  late final _q = TextEditingController(text: widget.args.q('q') ?? '');
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _go(Map<String, String?> changes) => context.go(withQuery(widget.path, widget.args.query, changes));

  void _onSearch(String v) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _go({'q': v.trim()});
    });
  }

  @override
  Widget build(BuildContext context) {
    final school = widget.args.q('school');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilterTabs<String>(
          value: widget.args.q('status') ?? '',
          options: [for (final s in widget.statuses) (s.$1, s.$2, s.$3 == null || s.$3 == 0 ? null : n(s.$3!))],
          onChanged: (v) => _go({'status': v}),
        ),
        const SizedBox(height: 12),
        if (school != null && school.isNotEmpty)
          InputChip(
            avatar: const Icon(Icons.school_outlined, size: 16),
            label: Text(widget.schoolName ?? 'One school'),
            deleteButtonTooltipMessage: 'Show every school',
            onDeleted: () => _go({'school': null}),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: TextField(controller: _q, onChanged: _onSearch, decoration: searchDecoration(widget.placeholder)),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ---------- school picker ----------

typedef SchoolPick = ({String id, String name});

/// Find a school by name (needs schools.list); shows the pick with a button to change it.
class SchoolPicker extends StatefulWidget {
  const SchoolPicker({super.key, required this.value, required this.onChanged});
  final SchoolPick? value;
  final ValueChanged<SchoolPick?> onChanged;
  @override
  State<SchoolPicker> createState() => _SchoolPickerState();
}

class _SchoolPickerState extends State<SchoolPicker> {
  Timer? _timer;
  String _term = '';
  List<Json>? _results;
  int _seq = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onInput(String v) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), () => _search(v.trim()));
  }

  Future<void> _search(String t) async {
    final mine = ++_seq;
    setState(() => _term = t);
    if (t.length < 2) return setState(() => _results = null);
    try {
      final r = (await api.schools(q: t, limit: 6)).list('items');
      if (mounted && mine == _seq) setState(() => _results = r);
    } catch (e) {
      if (mounted && mine == _seq) setState(() => _results = null);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text('School', style: Ex.text(size: 14, weight: FontWeight.w600)),
      ),
      _field(context),
    ],
  );

  Widget _field(BuildContext context) {
    final v = widget.value;
    if (v != null) {
      return Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
        decoration: BoxDecoration(
          color: Ex.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Ex.line3),
        ),
        child: Row(
          children: [
            SchoolMark(name: v.name.isEmpty ? '?' : v.name, id: v.id, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Text(v.name.isEmpty ? 'Selected school' : v.name, style: Ex.strong, overflow: TextOverflow.ellipsis),
            ),
            Tip(icon: Icons.close, label: 'Pick another school', size: 18, onPressed: () => widget.onChanged(null)),
          ],
        ),
      );
    }
    final may = session.canAny('schools', 'list');
    final r = _results;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          enabled: may,
          onChanged: _onInput,
          decoration: InputDecoration(hintText: may ? 'Search schools by name' : 'You cannot search schools'),
        ),
        if (r != null && r.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: Ex.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Ex.line),
            ),
            child: Column(
              children: [
                for (final s in r)
                  ListTile(
                    dense: true,
                    leading: SchoolMark(name: s.str('name'), id: s.s('id'), size: 28),
                    title: Text(s.str('name'), overflow: TextOverflow.ellipsis),
                    trailing: Text(s.str('slug'), style: Ex.mutedSmall),
                    onTap: () => widget.onChanged((id: s.str('id'), name: s.str('name'))),
                  ),
              ],
            ),
          ),
        if (r != null && r.isEmpty) Hint('No school matches “$_term”.'),
      ],
    );
  }
}

// ---------- grade picks ----------

/// Pick grades among those a plan covers, grouped by curriculum. Grade: { id, name, curriculum? }.
class GradePicks extends StatelessWidget {
  const GradePicks({super.key, required this.grades, required this.picked, required this.onChanged});
  final List<Json> grades;
  final Set<String> picked;
  final ValueChanged<Set<String>> onChanged;
  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Json>>{};
    for (final g in grades) {
      groups.putIfAbsent(g.str('curriculum'), () => []).add(g);
    }
    // As the web's .bill-grades: a heading per curriculum, then checkboxes in columns of at least 120px.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in groups.entries) ...[
          if (e.key.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 6),
              child: Text(
                e.key,
                style: Ex.text(size: 12.5, weight: FontWeight.w600, color: Ex.muted),
              ),
            ),
          LayoutBuilder(
            builder: (context, box) {
              final cols = ((box.maxWidth + 12) / 132).floor().clamp(1, 12);
              final w = (box.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  for (final g in e.value)
                    SizedBox(
                      width: w,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => onChanged(picked.contains(g.str('id')) ? ({...picked}..remove(g.str('id'))) : ({...picked, g.str('id')})),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: Checkbox(
                                  value: picked.contains(g.str('id')),
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: (on) => onChanged(on == true ? ({...picked, g.str('id')}) : ({...picked}..remove(g.str('id')))),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(g.str('name'), overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

/// A plan's grades grouped under their curriculum's name.
List<(String, List<Json>)> byCurriculum(List<Json> grades) {
  final m = <String, List<Json>>{};
  for (final g in grades) {
    m.putIfAbsent(g.str('curriculum'), () => []).add(g);
  }
  return [for (final e in m.entries) (e.key, e.value)];
}

/// Every grade of every curriculum, for picking a plan's grades: { id, name, curriculum, position }.
Future<List<Json>> allGrades() async {
  final curs = await api.curriculums();
  final lists = await Future.wait(
    curs.map(
      (c) async => [
        for (final g in await api.children('curriculums', c.str('id'), 'grades'))
          {'id': g.str('id'), 'name': g.str('name'), 'curriculum': c.str('name'), 'position': g.i('position')},
      ],
    ),
  );
  final all = lists.expand((l) => l).toList();
  all.sort((a, b) {
    final c = a.str('curriculum').compareTo(b.str('curriculum'));
    return c != 0 ? c : a.i('position') - b.i('position');
  });
  return all;
}

/// A billing list row: mark, name and a line under it, an amount column and a status chip.
/// On phones the amount stacks over the chip.
class BillRow extends StatelessWidget {
  const BillRow({
    super.key,
    required this.name,
    this.school,
    required this.sub,
    this.subBad = false,
    required this.amount,
    this.amountSub,
    this.struck = false,
    required this.status,
    this.selected = false,
    required this.onTap,
  });
  final String name;

  /// The school id: picks the mark's colour, as on the web.
  final String? school;
  final String sub;
  final bool subBad;
  final Widget amount;
  final String? amountSub;
  final bool struck;
  final Label status;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    Widget amt(CrossAxisAlignment align) => Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        DefaultTextStyle.merge(
          style: Ex.text(size: 14.5, weight: FontWeight.w700).copyWith(decoration: struck ? TextDecoration.lineThrough : null),
          child: amount,
        ),
        if (amountSub != null) Text(amountSub!, style: Ex.mutedSmall),
      ],
    );
    final subText = Text(sub, style: subBad ? Ex.text(size: 13, color: Ex.redInk) : null);
    return LineTile(
      selected: selected,
      onTap: onTap,
      leading: SchoolMark(name: name, id: school),
      title: Text(name),
      // Phones, as the web: the amount on its own line under the name, the status at its right.
      subtitle: wide
          ? subText
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                subText,
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: amt(CrossAxisAlignment.start)),
                    StatusChip(status),
                  ],
                ),
              ],
            ),
      trailing: wide
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                amt(CrossAxisAlignment.end),
                const SizedBox(width: 14),
                SizedBox(
                  width: 96,
                  child: Align(alignment: Alignment.centerLeft, child: StatusChip(status)),
                ),
              ],
            )
          : null,
    );
  }
}

/// A school's name, linked to its page when the caller may view schools.
class SchoolLink extends StatelessWidget {
  const SchoolLink({super.key, required this.id, required this.name, this.style, this.plain = false});
  final String id;
  final String name;
  final TextStyle? style;

  /// As the web's .plain-link (a drawer title): the text's own colour, no underline.
  final bool plain;
  @override
  Widget build(BuildContext context) {
    final s = style ?? Ex.text(size: 13.5, color: Ex.muted);
    if (!session.canAny('schools', 'view')) return Text(name, style: s);
    return InkWell(
      onTap: () => context.go('/schools/$id'),
      hoverColor: plain ? Colors.transparent : null,
      child: Text(
        name,
        style: plain ? s : s.copyWith(color: Ex.tealInk, decoration: TextDecoration.underline, decorationColor: Ex.tealInk.withValues(alpha: 0.4)),
      ),
    );
  }
}

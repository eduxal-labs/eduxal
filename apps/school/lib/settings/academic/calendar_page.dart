// Settings > Academics > School calendar: how many terms a year has (a trimester is three, a semester two, or another number from 1 to 6), the day a year normally starts, how long
// each term lasts and the holiday after it (in days, weeks or months), with the year these give shown as you change them. Saved for the school and used for the years made from now on:
// a year that exists never changes because of it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../data/ids.dart';
import '../../data/term_words.dart';
import '../../proto/actions.pb.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'calendar_math.dart';
import 'fields.dart';
import 'year_preview.dart';
import 'years_data.dart';

const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// What a calendar says in a line: "Three terms from 6 January".
String calendarWords(Calendar c) {
  final n = switch (c.terms) { 1 => 'One term', 2 => 'Two terms', 3 => 'Three terms', 4 => 'Four terms', 5 => 'Five terms', _ => 'Six terms' };
  return '$n from ${c.day} ${monthNames[c.month - 1]}';
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late Calendar _saved;
  late Calendar _c;
  late bool _other;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _saved = _c = readCalendar(School.of(context).db).calendar;
    _other = _c.terms != 2 && _c.terms != 3;
  }

  void _set(Calendar c) => setState(() => _c = c);

  void _system(int terms) {
    setState(() => _other = false);
    _set(withTerms(_c, terms));
  }

  void _plan(int number, TermPlan Function(TermPlan) f) => _set(Calendar(_c.terms, _c.month, _c.day, [for (final p in _c.plan) p.number == number ? f(p) : p]));

  Future<void> _save() async {
    final s = School.of(context);
    final c = _c;
    s.sync.act(
      'settings',
      'calendar',
      SettingsCalendar(
        terms: Int64(c.terms),
        month: Int64(c.month),
        day: Int64(c.day),
        plan: [for (final p in c.plan) SettingsCalendar_PlanItem(number: Int64(p.number), length: Int64(p.length), unit: Int64(p.unit.index), gap: Int64(p.gap), gapunit: Int64(p.gapUnit.index))],
      ),
      what: 'Set the school calendar: ${calendarWords(c)}',
      local: (l) {
        final now = DateTime.now().millisecondsSinceEpoch;
        l.put('calendar', {'id': bytesOf(s.id), 'terms': c.terms, 'month': c.month, 'day': c.day, 'updated': now});
        for (final r in s.db.select('SELECT number FROM term_plans')) {
          l.remove('term_plans', {'number': r['number']});
        }
        for (final p in c.plan) {
          l.put('term_plans', {'number': p.number, 'length': p.length, 'unit': p.unit.index, 'gap': p.gap, 'gapunit': p.gapUnit.index});
        }
      },
    );
    done('School calendar saved. Years made from now on follow it.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final problem = calendarProblem(_c);
    final changed = _c != _saved;
    final today = DateTime.now();
    final year = () {
      final here = startIn(today.year, _c.month, _c.day);
      return here.isBefore(DateTime(today.year, today.month, today.day - 200)) ? startIn(today.year + 1, _c.month, _c.day) : here;
    }();
    final shown = problem == null ? cut(year, _c.plan) : null;
    final preview = _Preview(shown?.terms, shown?.next, problem, _c.terms);
    final group = _c.terms == 3 ? 3 : (_c.terms == 2 ? 2 : 0);
    return DrillPage(
      title: 'School calendar',
      subtitle: 'How a year is cut into terms',
      action: 'Save',
      onAction: changed && problem == null ? _save : null,
      rail: wide ? [preview] : const [],
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 6),
                const GroupTitle('Terms in a year'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ExChip(label: 'Trimester', selected: !_other && group == 3, onTap: () => _system(3)),
                    ExChip(label: 'Semester', selected: !_other && group == 2, onTap: () => _system(2)),
                    ExChip(label: 'Another number', selected: _other, onTap: () => setState(() => _other = true)),
                  ],
                ),
                Hint(_other ? 'Choose how many terms the year has.' : (_c.terms == 3 ? 'A trimester: the year has three terms.' : 'A semester: the year has two terms.')),
                if (_other) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var n = 1; n <= mostTerms; n++)
                        ExChip(label: '$n', selected: _c.terms == n, semanticLabel: plural(n, 'term'), onTap: () => _set(withTerms(_c, n))),
                    ],
                  ),
                ],
                const SizedBox(height: 22),
                const GroupTitle('The year normally starts'),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 104,
                      child: ExSelect<int>(
                        label: 'Day',
                        choices: [for (var d = 1; d <= DateTime(2024, _c.month + 1, 0).day; d++) ExChoice(d, '$d')],
                        value: _c.day,
                        onChanged: (v) => v == null ? null : _set(Calendar(_c.terms, _c.month, v, _c.plan)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ExSelect<int>(
                        label: 'Month',
                        choices: [for (var m = 1; m <= 12; m++) ExChoice(m, monthNames[m - 1])],
                        value: _c.month,
                        onChanged: (v) {
                          if (v == null) return;
                          final last = DateTime(2024, v + 1, 0).day;
                          _set(Calendar(_c.terms, v, _c.day > last ? last : _c.day, _c.plan));
                        },
                      ),
                    ),
                  ],
                ),
                if (!wide) ...[const SizedBox(height: 22), preview],
                const SizedBox(height: 22),
                const GroupTitle('Each term and its holiday'),
                const SizedBox(height: 10),
                for (final p in _c.plan) _TermPlanCard(p, last: p.number == _c.terms, onChanged: (f) => _plan(p.number, f)),
                const SizedBox(height: 6),
                const Hint('Saved for the school and used for the years made from now on. A year that exists already never changes because of it.'),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.terms, this.next, this.problem, this.count);
  final List<Cut>? terms;
  final DateTime? next;
  final String? problem;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kCardBorder)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GroupTitle('The year this gives'),
        const SizedBox(height: 12),
        if (terms == null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(problem ?? '', style: Ex.text(size: 14, color: Ex.redInk))) else ...[
          YearBar(terms: terms!, next: next),
          const SizedBox(height: 6),
          TermLines(terms: terms!, next: next),
        ],
      ],
    ),
  );
}

class _TermPlanCard extends StatelessWidget {
  const _TermPlanCard(this.p, {required this.last, required this.onChanged});
  final TermPlan p;
  final bool last;
  final void Function(TermPlan Function(TermPlan)) onChanged;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(termWord(p.number), style: Ex.text(size: 15, weight: FontWeight.w600)),
        const SizedBox(height: 12),
        SpanField(label: 'Lasts', n: p.length == 0 ? null : p.length, unit: p.unit, onChanged: (n, u) => onChanged((q) => q.copy(length: n ?? 0, unit: u))),
        const SizedBox(height: 14),
        SpanField(label: last ? 'Holiday after (until the year starts)' : 'Holiday after', n: p.gap, unit: p.gapUnit, onChanged: (n, u) => onChanged((q) => q.copy(gap: n ?? 0, gapUnit: u))),
      ],
    ),
  );
}

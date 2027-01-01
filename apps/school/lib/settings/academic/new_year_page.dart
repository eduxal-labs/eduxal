// Making an academic year: a name (2027, or 2026-2027 when it runs into the next year), the day it starts, and its terms worked out from the school calendar, all shown before
// anything is saved. Any date can be changed here. Saving makes the year and all its terms in one action (safe to send twice).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../data/ids.dart';
import '../../data/term_words.dart';
import '../../proto/actions.pb.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'calendar_math.dart';
import 'calendar_page.dart' show CalendarPage;
import 'fields.dart';
import 'years_data.dart';
import 'year_preview.dart';

const _day = 86400000;

class NewYearPage extends StatefulWidget {
  const NewYearPage({super.key});
  @override
  State<NewYearPage> createState() => _NewYearPageState();
}

class _NewYearPageState extends State<NewYearPage> {
  late DateTime _start;
  late List<Cut> _terms;
  late Calendar _cal;
  late bool _saved;
  String _name = '';
  bool _named = false;
  bool _ready = false;
  bool _busy = false;

  void _cut() {
    final c = cut(_start, _cal.plan);
    _terms = c.terms;
    if (!_named) _name = _label().name;
  }

  ({String name, int number}) _label() => yearLabel(_terms.first.starts, _terms.last.ends);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    final r = readCalendar(s.db);
    _cal = r.calendar;
    _saved = r.saved;
    _start = nextYearStart(readYears(s.db), _cal, DateTime.now());
    _cut();
  }

  /// What stops the year from being saved, as a line under the field it is about; null when nothing does.
  ({String? name, String? start, String? term, int? at}) _problems(List<YearRow> years) {
    String? name, start, term;
    int? at;
    final n = _name.trim();
    if (n.isEmpty) name = 'Give the year a name.';
    final number = _label().number;
    if (name == null && years.any((y) => y.name == n)) name = 'There is already a year called $n.';
    if (years.any((y) => y.number == number)) start = 'There is already a year that starts in $number. Choose another day.';
    for (final t in _terms) {
      final p = termProblem(years, yearNumber: number, number: t.number, starts: t.starts, ends: t.ends, extra: [for (final o in _terms) (o.number, o.starts, o.ends)]);
      if (p != null) {
        term = '${termWord(t.number)}: $p';
        at = t.number;
        break;
      }
    }
    return (name: name, start: start, term: term, at: at);
  }

  void _setTerm(int number, {DateTime? starts, DateTime? ends}) {
    setState(() {
      _terms = [
        for (final t in _terms)
          if (t.number != number)
            t
          else
            Cut(
              number,
              starts == null ? t.starts : DateTime(starts.year, starts.month, starts.day).millisecondsSinceEpoch,
              ends == null ? t.ends : DateTime(ends.year, ends.month, ends.day).millisecondsSinceEpoch + _day - 1,
            ),
      ];
      if (!_named) _name = _label().name;
    });
  }

  Future<void> _save(List<YearRow> years) async {
    if (_busy) return;
    final p = _problems(years);
    if (p.name != null || p.start != null || p.term != null) return;
    _busy = true;
    final s = School.of(context);
    final id = newId(), number = _label().number, name = _name.trim(), now = DateTime.now().millisecondsSinceEpoch;
    final ids = {for (final t in _terms) t.number: newId()};
    s.sync.act(
      'terms',
      'year',
      TermsYear(
        id: id,
        name: name,
        number: Int64(number),
        starts: Int64(_terms.first.starts),
        terms: [for (final t in _terms) TermsYear_TermsItem(id: ids[t.number], number: Int64(t.number), starts: Int64(t.starts), ends: Int64(t.ends))],
      ),
      what: 'Create the academic year $name',
      local: (l) {
        l.put('years', {'id': id, 'name': name, 'number': number, 'starts': _terms.first.starts, 'ends': _terms.last.ends, 'created': now, 'updated': now});
        for (final t in _terms) {
          l.put('terms', {'id': ids[t.number], 'year': number, 'number': t.number, 'name': termTitle(t.number, name), 'starts': t.starts, 'ends': t.ends, 'created': now, 'academic': id});
        }
      },
    );
    done('$name created with ${plural(_terms.length, 'term')}.', offline: !s.sync.online);
    Navigator.of(context).pop(hexOf(id));
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<YearRow>>(
      tables: const {'years', 'terms', 'calendar', 'term_plans'},
      query: (db, _) => readYears(db),
      builder: (context, years) {
        final p = _problems(years);
        final bad = p.name != null || p.start != null || p.term != null;
        final label = _label();
        return DrillPage(
          title: 'New academic year',
          subtitle: 'The terms come from the school calendar',
          action: 'Save the year',
          onAction: bad ? null : () => _save(years),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    TextBox(label: 'Name', value: _name, error: p.name, onChanged: (v) => setState(() {
                      _name = v;
                      _named = v.trim().isNotEmpty;
                      if (!_named) _name = label.name;
                    })),
                    Hint(_named && _name.trim() != label.name ? 'The year number is ${label.number}: fees, classes and exams keep it.' : 'A year inside one calendar year is named by it, and one that runs into the next by both: ${label.name}. You can change it.'),
                    const SizedBox(height: 16),
                    ExDateField(
                      label: 'The year starts',
                      value: _start,
                      error: p.start,
                      first: DateTime(DateTime.now().year - 6),
                      last: DateTime(DateTime.now().year + 6),
                      onChanged: (d) => setState(() {
                        _start = d;
                        _cut();
                      }),
                    ),
                    const SizedBox(height: 22),
                    YearBar(terms: _terms, next: cut(_start, _cal.plan).next, highlight: p.at),
                    const SizedBox(height: 14),
                    for (final t in _terms) _TermCard(t, starts: (d) => _setTerm(t.number, starts: d), ends: (d) => _setTerm(t.number, ends: d), error: p.at == t.number ? p.term : null),
                    if (p.term != null && p.at == null) Hint(p.term!, bad: true),
                    const SizedBox(height: 6),
                    Hint(
                      _saved
                          ? 'Worked out from the school calendar: ${_cal.terms == 3 ? 'three terms' : _cal.terms == 2 ? 'two terms' : plural(_cal.terms, 'term')}, each with its holiday.'
                          : 'Worked out from the usual calendar of three terms. The school can set its own.',
                    ),
                    if (s.access.anywhere('settings', 'calendar'))
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(onPressed: () => go(context, const CalendarPage()), child: const Text('Open the school calendar')),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TermCard extends StatelessWidget {
  const _TermCard(this.t, {required this.starts, required this.ends, this.error});
  final Cut t;
  final ValueChanged<DateTime> starts;
  final ValueChanged<DateTime> ends;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final first = DateTime.fromMillisecondsSinceEpoch(t.starts), last = DateTime.fromMillisecondsSinceEpoch(t.ends);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: error == null ? kCardBorder : Ex.redInk)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(termWord(t.number), style: Ex.text(size: 15, weight: FontWeight.w600)),
              Text(daysWords(termDays(t.starts, t.ends)), style: Ex.text(size: 13, color: kMuted)),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (c, box) {
              final a = ExDateField(label: 'Starts', value: DateTime(first.year, first.month, first.day), onChanged: starts, first: DateTime(first.year - 3), last: DateTime(first.year + 3));
              final b = ExDateField(label: 'Ends', value: DateTime(last.year, last.month, last.day), onChanged: ends, first: DateTime(first.year - 3), last: DateTime(first.year + 3));
              return box.maxWidth < 420
                  ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 10), b])
                  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
            },
          ),
          if (error != null) Hint(error!, bad: true),
        ],
      ),
    );
  }
}

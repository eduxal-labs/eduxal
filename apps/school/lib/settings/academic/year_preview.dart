// A year as it would be made: a bar of its terms and holidays drawn to scale, and a line for each term with its dates. Used by the school calendar (what the settings give) and by
// the making of a year (what will be saved).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../data/term_words.dart';
import '../../ui/kit.dart';
import 'calendar_math.dart';

const _day = 86400000;

/// A number of days as words: 91 days is "13 weeks", 30 is "30 days".
String daysWords(int days) {
  if (days <= 0) return 'no days';
  if (days % 7 == 0 && days >= 14) return spanWords(days ~/ 7, Unit.weeks);
  return spanWords(days, Unit.days);
}

/// The length of a term from its first day to its last, in days.
int termDays(int starts, int ends) => ((ends + 1 - starts) / _day).round();

/// The terms and holidays of a year, to scale; `next` is the first day after the last holiday (when known).
class YearBar extends StatelessWidget {
  const YearBar({super.key, required this.terms, this.next, this.highlight});
  final List<Cut> terms;
  final DateTime? next;

  /// A term to draw darker (the one being edited).
  final int? highlight;

  @override
  Widget build(BuildContext context) {
    if (terms.isEmpty) return const SizedBox.shrink();
    final parts = <(String, int, bool, int?)>[];
    for (var i = 0; i < terms.length; i++) {
      final t = terms[i];
      parts.add((roman(t.number), termDays(t.starts, t.ends), true, t.number));
      final to = i + 1 < terms.length ? terms[i + 1].starts : (next?.millisecondsSinceEpoch);
      if (to != null && to > t.ends + 1) parts.add(('', ((to - (t.ends + 1)) / _day).round(), false, null));
    }
    final label = [for (final t in terms) '${termWord(t.number)} ${date(t.starts)} to ${date(t.ends)}'].join(', ');
    return Semantics(
      label: 'The year: $label',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 30,
          child: Row(
            children: [
              for (final (word, days, term, number) in parts)
                Expanded(
                  flex: days < 1 ? 1 : days,
                  child: Container(
                    margin: EdgeInsets.only(right: 1.5),
                    alignment: Alignment.center,
                    color: term ? (number == highlight ? Ex.teal : const Color(0xFF3FB8A6)) : Ex.paper3,
                    child: term
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(word, style: Ex.text(size: 12, weight: FontWeight.w700, color: Ex.white)),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line for each term: its name, its dates and how long it lasts, with the holiday that follows.
class TermLines extends StatelessWidget {
  const TermLines({super.key, required this.terms, this.next});
  final List<Cut> terms;
  final DateTime? next;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < terms.length; i++) ...[
        if (i > 0) const Divider(height: 1, thickness: 1, color: kLine),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(termWord(terms[i].number), style: Ex.text(size: 14.5, weight: FontWeight.w600)),
                  Text(daysWords(termDays(terms[i].starts, terms[i].ends)), style: Ex.text(size: 13, color: kMuted)),
                ],
              ),
              const SizedBox(height: 2),
              Text('${date(terms[i].starts)} to ${date(terms[i].ends)}', style: Ex.text(size: 13.5, color: kBody)),
              if (_holiday(i) case final h?) ...[
                const SizedBox(height: 2),
                Text(h, style: Ex.text(size: 12.5, color: kMuted)),
              ],
            ],
          ),
        ),
      ],
    ],
  );

  String? _holiday(int i) {
    final to = i + 1 < terms.length ? terms[i + 1].starts : next?.millisecondsSinceEpoch;
    if (to == null) return null;
    final days = ((to - (terms[i].ends + 1)) / _day).round();
    if (days <= 0) return null;
    return i + 1 < terms.length ? 'Then ${daysWords(days)} of holiday' : 'Then ${daysWords(days)} of holiday, and the next year starts ${date(to)}';
  }
}

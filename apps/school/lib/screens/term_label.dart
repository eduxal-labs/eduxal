// A record's date decides its term: the name of the term it falls in (shown as a small label), and an optional filter by term
// for the long lists of Health and Discipline.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../data/term_words.dart';

/// A term as a span of time, for finding which one a date falls in.
class TermSpan {
  const TermSpan(this.id, this.name, this.starts, this.ends);
  final String id;
  final String name;
  final int starts;
  final int ends;
}

/// Every term, oldest first, named by its number and its year: Term II 2027 (a term with no number of its own keeps the name it has).
List<TermSpan> termSpans(Db db) => [
  for (final r in db.select('SELECT t.id, t.name, t.number, t.year, t.starts, t.ends, y.name AS yname FROM terms t LEFT JOIN years y ON y.id = t.academic ORDER BY t.starts'))
    TermSpan(
      hexOf(r['id']),
      r['number'] is int ? termTitle(r['number'] as int, (r['yname'] as String?) ?? '${r['year'] ?? ''}') : ((r['name'] as String?) ?? ''),
      (r['starts'] as int?) ?? 0,
      (r['ends'] as int?) ?? 0,
    ),
];

/// The term a date falls in (its day counts: a term ends at the end of its last day), or null when it falls in none.
TermSpan? termAt(List<TermSpan> terms, int? ms) {
  if (ms == null) return null;
  TermSpan? hit;
  for (final t in terms) {
    if (ms >= t.starts && ms < t.ends + 86400000) hit = t; // the later of two overlapping terms wins
  }
  return hit;
}

/// The name of the term a date falls in, or null.
String? termNameAt(List<TermSpan> terms, int? ms) => termAt(terms, ms)?.name;

/// The SQL and arguments that keep rows whose `column` falls in `term` (null: all of them).
(String, List<Object?>) termWhere(String column, TermSpan? term) => term == null ? ('1 = 1', const []) : ('$column >= ? AND $column < ?', [term.starts, term.ends + 86400000]);

/// A small button "All terms" / the term's name; opens the list of terms to pick one. `value` is a term's id or null for all.
class TermFilter extends StatelessWidget {
  const TermFilter({super.key, required this.terms, required this.value, required this.onChanged});
  final List<TermSpan> terms;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (terms.isEmpty) return const SizedBox.shrink();
    final now = terms.where((t) => t.id == value).firstOrNull;
    return ExHint(
      message: 'Show one term',
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 12)),
        onPressed: () async {
          // 'all' stands for no term: a choice is never an empty string
          final pick = await pickOne<String>(context, title: 'Show one term', options: [('all', 'All terms', null), for (final t in terms.reversed) (t.id, t.name, null)]);
          if (pick != null) onChanged(pick == 'all' ? null : pick);
        },
        icon: const Icon(LucideIcons.listFilter, size: 15),
        label: Text(now?.name ?? 'All terms', overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

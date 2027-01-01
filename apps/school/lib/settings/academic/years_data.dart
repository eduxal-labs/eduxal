// What the Academics page and the year forms read: the school's academic years with their terms, read from the tables on this device. A term that no year holds yet (a school
// whose years have not reached this device, or a term made by an older app) is shown in a year of its own number, so nothing ever goes missing from the list.

import '../../data/db.dart';
import '../../data/ids.dart';
import '../../data/term_words.dart';
import 'calendar_math.dart';

const day = 86400000;

/// Where a term is now: over, current or ahead, by its dates alone.
enum When { over, current, ahead }

class YearTerm {
  const YearTerm(this.id, this.number, this.starts, this.ends, this.year);
  final String id;
  final int number;
  final int starts;
  final int ends;
  final YearRow year;

  When when(int now) => ends < now ? When.over : (starts > now ? When.ahead : When.current);

  /// Term II
  String get word => termWord(number);

  /// Term II 2027: the name kept for the places that show one line.
  String get title => termTitle(number, year.name);
}

class YearRow {
  YearRow(this.id, this.name, this.number, this.starts, this.ends, {required this.real});

  /// The year's id (hex), or n2027 for a year that is only a number on its terms.
  final String id;
  final String name;

  /// Its first calendar year: what fees, classes and exams keep in their year columns.
  final int number;
  final int starts;
  final int ends;

  /// A row of the years table (false: made up from the year numbers of its terms).
  final bool real;
  final List<YearTerm> terms = [];

  bool current(int now) => terms.any((t) => t.when(now) == When.current) || (starts <= now && now <= ends);
  YearTerm? currentTerm(int now) => terms.where((t) => t.when(now) == When.current).firstOrNull;
}

/// The years, newest first, each with its terms in order.
List<YearRow> readYears(Db db) {
  final years = <String, YearRow>{};
  final byNumber = <int, YearRow>{};
  for (final r in db.select('SELECT id, name, number, starts, ends FROM years')) {
    final y = YearRow(hexOf(r['id']), (r['name'] as String?) ?? '', (r['number'] as int?) ?? 0, (r['starts'] as int?) ?? 0, (r['ends'] as int?) ?? 0, real: true);
    years[y.id] = y;
    byNumber[y.number] = y;
  }
  final loose = <int, List<Map<String, Object?>>>{};
  final terms = db.select('SELECT id, year, number, starts, ends, academic FROM terms ORDER BY starts');
  for (final r in terms) {
    final y = r['academic'] == null ? null : years[hexOf(r['academic'])];
    final home = y ?? byNumber[(r['year'] as int?) ?? 0];
    if (home != null) {
      home.terms.add(YearTerm(hexOf(r['id']), (r['number'] as int?) ?? 1, (r['starts'] as int?) ?? 0, (r['ends'] as int?) ?? 0, home));
    } else {
      (loose[(r['year'] as int?) ?? DateTime.fromMillisecondsSinceEpoch((r['starts'] as int?) ?? 0).year] ??= []).add(r);
    }
  }
  for (final e in loose.entries) {
    final first = e.value.map((r) => (r['starts'] as int?) ?? 0).reduce((a, b) => a < b ? a : b), last = e.value.map((r) => (r['ends'] as int?) ?? 0).reduce((a, b) => a > b ? a : b);
    final y = YearRow('n${e.key}', '${e.key}', e.key, first, last, real: false);
    for (final r in e.value) {
      y.terms.add(YearTerm(hexOf(r['id']), (r['number'] as int?) ?? 1, (r['starts'] as int?) ?? 0, (r['ends'] as int?) ?? 0, y));
    }
    years[y.id] = y;
  }
  for (final y in years.values) {
    y.terms.sort((a, b) => a.number.compareTo(b.number));
  }
  return years.values.toList()..sort((a, b) => b.starts.compareTo(a.starts));
}

/// Every term of the school with its year, oldest first.
List<YearTerm> allTerms(List<YearRow> years) => [for (final y in years) ...y.terms]..sort((a, b) => a.starts.compareTo(b.starts));

/// The calendar the school saved, or the one a school has before it saves any (three terms from January).
({Calendar calendar, bool saved}) readCalendar(Db db) {
  final row = db.first('SELECT terms, month, day FROM calendar LIMIT 1');
  if (row == null) return (calendar: kenya, saved: false);
  final plan = [
    for (final p in db.select('SELECT number, length, unit, gap, gapunit FROM term_plans ORDER BY number'))
      TermPlan(
        (p['number'] as int?) ?? 1,
        (p['length'] as int?) ?? 1,
        Unit.values[((p['unit'] as int?) ?? 1).clamp(0, 2)],
        (p['gap'] as int?) ?? 0,
        Unit.values[((p['gapunit'] as int?) ?? 1).clamp(0, 2)],
      ),
  ];
  final n = (row['terms'] as int?) ?? 3;
  final c = Calendar(n, (row['month'] as int?) ?? 1, (row['day'] as int?) ?? 1, plan.length == n ? plan : planFor(n));
  return (calendar: c, saved: true);
}

/// The first day of the year after the last one: the day the school's calendar says, in the calendar year after the latest year (or this year when there is none).
DateTime nextYearStart(List<YearRow> years, Calendar c, DateTime today) {
  if (years.isEmpty) {
    final here = startIn(today.year, c.month, c.day);
    return here.isBefore(DateTime(today.year, today.month, today.day - 120)) ? startIn(today.year + 1, c.month, c.day) : here;
  }
  final latest = years.first;
  var at = startIn(latest.number + 1, c.month, c.day);
  final lastEnd = DateTime.fromMillisecondsSinceEpoch(latest.ends);
  final after = DateTime(lastEnd.year, lastEnd.month, lastEnd.day + 1);
  if (!at.isAfter(after)) at = after;
  return at;
}

/// What is wrong with a term's dates and place, against the terms the school has, in words; null when it is fine. The same rules the school keeps: the end is after the start,
/// terms never overlap, and the terms of a year follow each other in their order. `skip` is the term being changed; `extra` are terms of a year that is being made.
String? termProblem(List<YearRow> years, {String? skip, required int yearNumber, required int number, required int starts, required int ends, List<(int number, int starts, int ends)> extra = const []}) {
  if (ends <= starts) return 'The end must be after the start.';
  for (final t in allTerms(years)) {
    if (t.id == skip) continue;
    if (starts <= t.ends && t.starts <= ends) return 'It overlaps ${t.title}: terms never overlap.';
    if (t.year.number == yearNumber && t.number != number && (t.number < number ? t.ends >= starts : ends >= t.starts)) {
      return '${termWord(number)} must come ${t.number < number ? 'after' : 'before'} ${termWord(t.number)}.';
    }
  }
  for (final (n, s, e) in extra) {
    if (n == number) continue;
    if (starts <= e && s <= ends) return 'It overlaps ${termWord(n)}.';
    if (n < number ? e >= starts : ends >= s) return '${termWord(number)} must come ${n < number ? 'after' : 'before'} ${termWord(n)}.';
  }
  return null;
}

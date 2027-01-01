// The school calendar as sums: how a year is cut into terms and holidays. The same rules as the school's own, so that what is shown
// before a year is saved is what the school makes. Dates are whole days of the device's calendar; a term ends at the last moment of its last day.

import '../../data/term_words.dart';

/// What a length is counted in.
enum Unit { days, weeks, months }

const unitWords = {Unit.days: ('day', 'days'), Unit.weeks: ('week', 'weeks'), Unit.months: ('month', 'months')};

/// "13 weeks", "1 month".
String spanWords(int n, Unit u) => '$n ${n == 1 ? unitWords[u]!.$1 : unitWords[u]!.$2}';

/// How many terms a school may have, and the longest a term or a holiday may be in each unit.
const mostTerms = 6;
const longest = {Unit.days: 366, Unit.weeks: 52, Unit.months: 12};

/// A year of terms and holidays is never longer than this many days.
const longestYear = 372;

/// One term of the calendar: how long it lasts and the holiday after it.
class TermPlan {
  const TermPlan(this.number, this.length, this.unit, this.gap, this.gapUnit);
  final int number;
  final int length;
  final Unit unit;
  final int gap;
  final Unit gapUnit;

  TermPlan copy({int? length, Unit? unit, int? gap, Unit? gapUnit}) => TermPlan(number, length ?? this.length, unit ?? this.unit, gap ?? this.gap, gapUnit ?? this.gapUnit);

  @override
  bool operator ==(Object other) => other is TermPlan && other.number == number && other.length == length && other.unit == unit && other.gap == gap && other.gapUnit == gapUnit;
  @override
  int get hashCode => Object.hash(number, length, unit, gap, gapUnit);
}

/// A term with its dates (the end is the last moment of its last day, in ms since 1970).
class Cut {
  const Cut(this.number, this.starts, this.ends);
  final int number;
  final int starts;
  final int ends;
}

/// A calendar: the number of terms, the day a year normally starts, and a plan for each term.
class Calendar {
  const Calendar(this.terms, this.month, this.day, this.plan);
  final int terms;
  final int month;
  final int day;
  final List<TermPlan> plan;
  bool get isDefault => this == kenya;

  @override
  bool operator ==(Object other) => other is Calendar && other.terms == terms && other.month == month && other.day == day && _same(other.plan, plan);
  @override
  int get hashCode => Object.hash(terms, month, day, Object.hashAll(plan));
  static bool _same(List<TermPlan> a, List<TermPlan> b) => a.length == b.length && [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);
}

/// Three terms from January: 13, 13 and 10 weeks, with holidays of 4, 4 and 7 weeks.
const kenya = Calendar(3, 1, 6, [
  TermPlan(1, 13, Unit.weeks, 4, Unit.weeks),
  TermPlan(2, 13, Unit.weeks, 4, Unit.weeks),
  TermPlan(3, 10, Unit.weeks, 7, Unit.weeks),
]);

/// A plan for a number of terms that fits a year: the ready one for three, and shared out evenly for the others.
List<TermPlan> planFor(int terms) {
  if (terms == 3) return kenya.plan;
  if (terms == 2) return const [TermPlan(1, 17, Unit.weeks, 6, Unit.weeks), TermPlan(2, 17, Unit.weeks, 12, Unit.weeks)];
  final teaching = ((52 - 4 * (terms - 1) - 8) ~/ terms).clamp(4, 40);
  return [for (var i = 1; i <= terms; i++) TermPlan(i, teaching, Unit.weeks, i == terms ? 8 : 4, Unit.weeks)];
}

/// A calendar for another number of terms: what was chosen is kept for the terms that stay, new terms get the ready plan.
Calendar withTerms(Calendar c, int terms) {
  if (terms == c.terms) return c;
  final ready = planFor(terms);
  return Calendar(terms, c.month, c.day, [for (var i = 0; i < terms; i++) i < c.plan.length && c.terms <= terms ? c.plan[i] : ready[i]]);
}

/// A date moved on by some days, weeks or months. Months keep the day of the month, or fall back to the end of a shorter month.
DateTime addSpan(DateTime d, int n, Unit u) {
  switch (u) {
    case Unit.days:
      return DateTime(d.year, d.month, d.day + n);
    case Unit.weeks:
      return DateTime(d.year, d.month, d.day + 7 * n);
    case Unit.months:
      final last = DateTime(d.year, d.month + n + 1, 0).day;
      return DateTime(d.year, d.month + n, d.day < last ? d.day : last);
  }
}

/// About how many days a length is, for checking that a plan fits in a year.
double spanDays(int n, Unit u) => switch (u) { Unit.days => n.toDouble(), Unit.weeks => 7.0 * n, Unit.months => n * 30.44 };

DateTime _day(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime(d.year, d.month, d.day);
}

/// A term cut from its first day and the length of it; the end is the last moment of its last day.
int _endOf(DateTime first, int n, Unit u) => addSpan(first, n, u).millisecondsSinceEpoch - 1;

/// The terms a plan gives for a year that starts on `starts`, and the day the next year would start when it follows the same holidays.
({List<Cut> terms, DateTime next}) cut(DateTime starts, List<TermPlan> plan) {
  final out = <Cut>[];
  var at = DateTime(starts.year, starts.month, starts.day);
  for (final p in [...plan]..sort((a, b) => a.number.compareTo(b.number))) {
    final ends = _endOf(at, p.length, p.unit);
    out.add(Cut(p.number, at.millisecondsSinceEpoch, ends));
    at = addSpan(_day(ends + 1), p.gap, p.gapUnit);
  }
  return (terms: out, next: at);
}

/// What is wrong with a calendar, in plain words, or null when it is fine.
String? calendarProblem(Calendar c) {
  if (c.terms < 1 || c.terms > mostTerms) return 'A school has 1 to $mostTerms terms.';
  if (c.plan.length != c.terms) return 'Give the length and the holiday of every term.';
  if (c.day < 1 || c.day > DateTime(2024, c.month + 1, 0).day) return 'That month has no such day.';
  var days = 0.0;
  for (final p in c.plan) {
    if (p.length < 1 || p.length > longest[p.unit]!) return '${termWord(p.number)} can last 1 to ${spanWords(longest[p.unit]!, p.unit)}.';
    if (p.gap < 0 || p.gap > longest[p.gapUnit]!) return 'A holiday can last 0 to ${spanWords(longest[p.gapUnit]!, p.gapUnit)}.';
    days += spanDays(p.length, p.unit) + spanDays(p.gap, p.gapUnit);
  }
  if (days > longestYear) return 'The terms and holidays together are longer than a year.';
  return null;
}

/// The day a year normally starts in a calendar year (a 29 February falls back to the 28th in years without one).
DateTime startIn(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day < last ? day : last);
}

/// The name a year gets by itself (2027, or 2026-2027 when it runs into the next calendar year) and its number (its first calendar year).
({String name, int number}) yearLabel(int starts, int ends) {
  final a = DateTime.fromMillisecondsSinceEpoch(starts).year, b = DateTime.fromMillisecondsSinceEpoch(ends).year;
  return (name: a == b ? '$a' : '$a-$b', number: a);
}

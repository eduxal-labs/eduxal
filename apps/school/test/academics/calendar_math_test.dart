// The calendar sums, the words for terms and the grading rows: the same cases the school's own tests work out by hand, so that what the app shows before a year is saved is what the
// school makes.
import 'package:eduxal_school/data/grading.dart';
import 'package:eduxal_school/data/term_words.dart';
import 'package:eduxal_school/settings/academic/calendar_math.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime day(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime(d.year, d.month, d.day);
}

String ymd(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

void main() {
  group('terms in words', () {
    test('roman numerals', () {
      expect([for (var n = 1; n <= 6; n++) roman(n)], ['I', 'II', 'III', 'IV', 'V', 'VI']);
      expect(roman(9), 'IX');
      expect(roman(0), '0');
    });
    test('Term I, II, III and a term with its year', () {
      expect(termWord(1), 'Term I');
      expect(termWord(3), 'Term III');
      expect(termTitle(2, '2027'), 'Term II 2027');
      expect(termTitle(2, '2026-2027'), 'Term II 2026-2027');
      expect(termTitle(2, ''), 'Term II');
    });
  });

  group('cutting a year', () {
    test('three terms from 6 January: 13, 13 and 10 weeks with holidays of 4, 4 and 7', () {
      final c = cut(DateTime(2027, 1, 6), kenya.plan);
      expect(c.terms.length, 3);
      expect(ymd(c.terms[0].starts), '2027-01-06');
      expect(ymd(c.terms[0].ends), '2027-04-06');
      expect(ymd(c.terms[1].starts), '2027-05-05');
      expect(c.terms[1].number, 2);
      // every term ends at the last moment of its last day
      for (final t in c.terms) {
        expect(DateTime.fromMillisecondsSinceEpoch(t.ends).hour, 23);
        expect(DateTime.fromMillisecondsSinceEpoch(t.ends).minute, 59);
      }
      for (var i = 1; i < 3; i++) {
        expect(c.terms[i].starts, greaterThan(c.terms[i - 1].ends));
      }
      expect(c.next.difference(DateTime(2027, 1, 6)).inDays, lessThan(372));
    });
    test('holidays in days after a term, months for a term', () {
      final c = cut(DateTime(2027, 1, 5), const [
        TermPlan(1, 10, Unit.weeks, 27, Unit.days),
        TermPlan(2, 3, Unit.months, 30, Unit.days),
        TermPlan(3, 2, Unit.months, 45, Unit.days),
      ]);
      expect(ymd(c.terms[1].starts), ymd(addSpan(day(c.terms[0].ends + 1), 27, Unit.days).millisecondsSinceEpoch));
      expect(ymd(c.next.millisecondsSinceEpoch), ymd(addSpan(day(c.terms[2].ends + 1), 45, Unit.days).millisecondsSinceEpoch));
    });
    test('months keep the day or fall back to the end of the month', () {
      expect(addSpan(DateTime(2027, 1, 31), 1, Unit.months), DateTime(2027, 2, 28));
      expect(addSpan(DateTime(2028, 1, 31), 1, Unit.months), DateTime(2028, 2, 29));
      expect(addSpan(DateTime(2027, 11, 15), 3, Unit.months), DateTime(2028, 2, 15));
      expect(addSpan(DateTime(2027, 1, 6), 2, Unit.weeks), DateTime(2027, 1, 20));
    });
    test('a 29 February start falls back in a year without one', () {
      expect(startIn(2028, 2, 29), DateTime(2028, 2, 29));
      expect(startIn(2027, 2, 29), DateTime(2027, 2, 28));
    });
    test('a year is named by its calendar year, or by two when it crosses', () {
      expect(yearLabel(DateTime(2027, 1, 6).millisecondsSinceEpoch, DateTime(2027, 11, 1).millisecondsSinceEpoch), (name: '2027', number: 2027));
      expect(yearLabel(DateTime(2026, 9, 1).millisecondsSinceEpoch, DateTime(2027, 6, 1).millisecondsSinceEpoch), (name: '2026-2027', number: 2026));
    });
  });

  group('what a calendar may be', () {
    test('the ready plans fit a year, for one to six terms', () {
      for (var n = 1; n <= 6; n++) {
        expect(planFor(n).length, n);
        expect(calendarProblem(Calendar(n, 1, 6, planFor(n))), isNull, reason: '$n terms');
      }
    });
    test('the Kenyan default is fine', () => expect(calendarProblem(kenya), isNull));
    test('wrong calendars say why', () {
      expect(calendarProblem(Calendar(7, 1, 6, planFor(6))), isNotNull);
      expect(calendarProblem(Calendar(3, 1, 6, kenya.plan.sublist(0, 2))), isNotNull);
      expect(calendarProblem(Calendar(3, 2, 30, kenya.plan)), contains('no such day'));
      expect(calendarProblem(Calendar(1, 1, 6, const [TermPlan(1, 0, Unit.weeks, 4, Unit.weeks)])), contains('Term I'));
      expect(calendarProblem(Calendar(2, 1, 6, const [TermPlan(1, 30, Unit.weeks, 4, Unit.weeks), TermPlan(2, 30, Unit.weeks, 4, Unit.weeks)])), contains('longer than a year'));
    });
    test('another number of terms gets the ready plan for it, which fits a year; the same number keeps what was chosen', () {
      final two = withTerms(kenya, 2);
      expect(two.plan.length, 2);
      expect(two.month, 1);
      final six = withTerms(kenya, 6);
      expect(six.plan, planFor(6));
      expect(calendarProblem(six), isNull);
      final mine = Calendar(3, 2, 9, const [TermPlan(1, 12, Unit.weeks, 3, Unit.weeks), TermPlan(2, 12, Unit.weeks, 3, Unit.weeks), TermPlan(3, 9, Unit.weeks, 3, Unit.weeks)]);
      expect(withTerms(mine, 3), mine);
    });
  });

  group('grading rows', () {
    List<({String label, int low, int points})> rows(List<(String, int, int)> r) => [for (final x in r) (label: x.$1, low: x.$2, points: x.$3)];
    test('the ready sets are complete scales', () {
      for (final set in readySets) {
        expect(scaleProblem(rows(set.rows)), isNull, reason: set.name);
        expect(set.rows.last.$2, 0);
      }
      expect(readySets[0].rows.length, 12);
      expect(readySets[0].rows.first.$3, 12);
      expect(readySets[1].rows.map((r) => r.$1), ['EE1', 'EE2', 'ME1', 'ME2', 'AE1', 'AE2', 'BE1', 'BE2']);
    });
    test('what can be wrong with rows', () {
      expect(scaleProblem(const []), isNotNull);
      expect(scaleProblem(rows([('A', 5000, 2), ('B', 0, 1)])), isNull);
      expect(scaleProblem(rows([('A', 5000, 2), ('B', 100, 1)])), contains('starts at 0'));
      expect(scaleProblem(rows([('A', 5000, 2), ('B', 5000, 1), ('C', 0, 0)])), contains('must start below'));
      expect(scaleProblem(rows([('A', 6000, 2), ('A', 0, 1)])), contains('twice'));
      expect(scaleProblem(rows([(' ', 6000, 2), ('B', 0, 1)])), isNotNull);
      expect(scaleProblem(rows([('A', 6000, 200), ('B', 0, 1)])), contains('points'));
      expect(scaleProblem(rows([('A', 0, 1)])), isNull);
    });
    test('percents as people write them', () {
      expect(percentText(7500), '75');
      expect(percentText(7999), '79.99');
      expect(percentText(7950), '79.5');
      expect(parsePercent('75'), 7500);
      expect(parsePercent('79,99'), 7999);
      expect(parsePercent('100'), 10000);
      expect(parsePercent('101'), isNull);
      expect(parsePercent(''), isNull);
      expect(parsePercent('x'), isNull);
    });
    test('the band a score falls in', () {
      const scale = [ScaleBand('a', 'A', 5000, 10000, 2), ScaleBand('b', 'B', 0, 4999, 1)];
      expect(bandAt(scale, 5000)?.label, 'A');
      expect(bandAt(scale, 4999)?.label, 'B');
      expect(bandAt(scale, 10000)?.label, 'A');
      expect(bandAt(scale, 0)?.label, 'B');
      expect(bandAt(const [], 50), isNull);
    });
  });
}

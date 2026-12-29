// The loan arithmetic: the owner's two examples, months and the monthly amount both ways, and that no cent is ever lost or invented.
import 'package:eduxal_school/data/loan_math.dart';
import 'package:flutter_test/flutter_test.dart';

String kes(int c) => 'KES ${(c / 100).toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}';

void main() {
  test('50,000 at 5,000 a month is 10 months of 5,000', () {
    final t = loanTerms(5000000, monthly: 500000)!;
    expect((t.monthly, t.months), (500000, 10));
    final s = loanSchedule(5000000, t.monthly, 202701);
    expect(s.length, 10);
    expect(s.every((l) => l.amount == 500000), isTrue);
    expect(s.first.month, 202701);
    expect(s.last.month, 202710);
    expect(scheduleWords(s, kes), '10 months of KES 5,000');
  });

  test('52,000 at 5,000 a month is 10 months of 5,000 and a last one of 2,000', () {
    final t = loanTerms(5200000, monthly: 500000)!;
    expect(t.months, 11);
    final s = loanSchedule(5200000, t.monthly, 202711);
    expect(s.length, 11);
    expect(s.take(10).every((l) => l.amount == 500000), isTrue);
    expect(s.last.amount, 200000);
    expect(s.last.month, 202809, reason: 'the year turns over');
    expect(scheduleWords(s, kes), '10 months of KES 5,000 and a last one of KES 2,000');
  });

  test('months and the monthly amount work out each other', () {
    expect(monthsFor(5000000, 500000), 10);
    expect(monthsFor(5000001, 500000), 11, reason: 'one cent over needs one more month');
    expect(monthlyFor(5000000, 10), 500000);
    expect(monthlyFor(5000000, 3), 1666667, reason: 'rounded up, so three months always cover it');
    final byMonths = loanTerms(5000000, months: 3)!;
    expect((byMonths.monthly, byMonths.months), (1666667, 3));
    final byMonthly = loanTerms(5000000, monthly: byMonths.monthly)!;
    expect(byMonthly.months, 3, reason: 'and back again');
    expect(loanTerms(5000000, monthly: 0), isNull);
  });

  test('a monthly amount above the loan is the whole loan, in one month; no terms means none', () {
    final t = loanTerms(100000, monthly: 900000)!;
    expect((t.monthly, t.months), (100000, 1));
    expect(scheduleWords(loanSchedule(100000, 100000, 202701), kes), '1 month of KES 1,000');
    expect(loanTerms(0, monthly: 100), isNull);
    expect(loanTerms(100000), isNull);
    expect(loanTerms(100000, months: 0), isNull);
    expect(loanTerms(100000000, monthly: 100), isNull, reason: 'longer than ${maxLoanMonths} months');
  });

  test('the schedule never loses or invents a cent', () {
    for (final amount in [1, 99, 100, 1234567, 5000000, 5200000, 9999999, 100000001]) {
      for (final monthly in [1, 7, 100, 333333, 500000, 1000000, 99999999]) {
        final t = loanTerms(amount, monthly: monthly);
        if (t == null) continue;
        final s = loanSchedule(amount, t.monthly, 202701);
        expect(s.fold<int>(0, (a, l) => a + l.amount), amount, reason: '$amount at $monthly');
        expect(s.length, t.months);
        expect(s.every((l) => l.amount > 0 && l.amount <= t.monthly), isTrue);
      }
      for (var months = 1; months <= 36; months++) {
        final t = loanTerms(amount, months: months);
        if (t == null) continue;
        final s = loanSchedule(amount, t.monthly, 202701);
        expect(s.fold<int>(0, (a, l) => a + l.amount), amount, reason: '$amount over $months');
        expect(t.months, lessThanOrEqualTo(months), reason: 'never longer than asked');
      }
    }
  });

  test('months of the year', () {
    expect(addMonth(202612, 1), 202701);
    expect(addMonth(202701, 12), 202801);
    expect(addMonth(202701, 0), 202701);
    expect(addMonth(202711, 14), 202901);
    expect(thisMonth(DateTime(2027, 3, 9)), 202703);
  });

  test('a limit says how far over a new total would be', () {
    const ok = LimitCheck(limit: 24000000, before: 10000000, amount: 5000000);
    expect((ok.after, ok.over, ok.isOver), (15000000, 0, false));
    const over = LimitCheck(limit: 24000000, before: 20000000, amount: 5000000);
    expect((over.after, over.over, over.isOver), (25000000, 1000000, true));
    const exactly = LimitCheck(limit: 24000000, before: 20000000, amount: 4000000);
    expect(exactly.isOver, isFalse, reason: 'exactly at the limit is not over it');
  });
}

// The arithmetic of a staff loan, the same as the school's (services/school/src/loans.ts), so the form shows the schedule before anyone agrees:
// all amounts are whole cents, never a fraction of one, and no cent is lost or invented.
//   months = ceil(amount / monthly)      monthly = ceil(amount / months)      the last month takes what is left.
// 50,000 at 5,000 a month is 10 months of 5,000. 52,000 at 5,000 a month is 10 months of 5,000 and a last one of 2,000.
// The school works it out again and has the last word; this only shows what to expect.

/// The longest a loan may run, in months.
const maxLoanMonths = 120;

/// How many monthly amounts it takes to pay [amount] back.
int monthsFor(int amount, int monthly) => monthly <= 0 ? 0 : (amount + monthly - 1) ~/ monthly;

/// The monthly amount to pay [amount] back over [months] (the last month is what is left, never more).
int monthlyFor(int amount, int months) => months <= 0 ? 0 : (amount + months - 1) ~/ months;

/// A month as yyyymm plus a number of months.
int addMonth(int month, int n) {
  final i = (month ~/ 100) * 12 + (month % 100) - 1 + n;
  return (i ~/ 12) * 100 + (i % 12) + 1;
}

/// The month now, as yyyymm.
int thisMonth([DateTime? now]) {
  final d = now ?? DateTime.now();
  return d.year * 100 + d.month;
}

typedef Instalment = ({int month, int amount});

/// What was asked, worked out: the monthly amount and the number of months.
typedef LoanTerms = ({int monthly, int months});

/// The terms of a loan from either the monthly amount or the number of months (the other is worked out); null when neither is usable or it runs too long.
LoanTerms? loanTerms(int amount, {int? monthly, int? months}) {
  if (amount <= 0) return null;
  int m, n;
  if (monthly != null && monthly > 0) {
    m = monthly > amount ? amount : monthly;
    n = monthsFor(amount, m);
  } else if (months != null && months > 0) {
    m = monthlyFor(amount, months);
    n = monthsFor(amount, m);
  } else {
    return null;
  }
  if (n < 1 || n > maxLoanMonths) return null;
  return (monthly: m, months: n);
}

/// The whole schedule from the first month, nothing skipped: every month's instalment, the last one what is left.
List<Instalment> loanSchedule(int amount, int monthly, int first) {
  final out = <Instalment>[];
  if (amount <= 0 || monthly <= 0) return out;
  var left = amount, month = first;
  while (left > 0 && out.length < maxLoanMonths * 4) {
    final take = left < monthly ? left : monthly;
    out.add((month: month, amount: take));
    left -= take;
    month = addMonth(month, 1);
  }
  return out;
}

/// The schedule in one sentence: "10 months of KES 5,000" or "10 months of KES 5,000 and a last one of KES 2,000".
String scheduleWords(List<Instalment> lines, String Function(int) cash) {
  if (lines.isEmpty) return '';
  final first = lines.first.amount, last = lines.last.amount;
  String months(int n) => n == 1 ? '1 month' : '$n months';
  if (lines.length == 1) return '1 month of ${cash(first)}';
  if (last == first) return '${months(lines.length)} of ${cash(first)}';
  return '${months(lines.length - 1)} of ${cash(first)} and a last one of ${cash(last)}';
}

/// What a limit says about one more amount: the limit, what is outstanding now, the new total and how far over it would be.
class LimitCheck {
  const LimitCheck({required this.limit, required this.before, required this.amount});
  final int limit;
  final int before;
  final int amount;
  int get after => before + amount;
  int get over => after > limit ? after - limit : 0;
  bool get isOver => over > 0;
}

// Loans and payouts: what the screens read from the device (the school's rows) and the plain words for each state.
// The school holds every rule: the limit, the order of recovery, a third of the pay always left, who may approve, pay or send.
// The app only shows the same numbers, and asks. Amounts are whole cents.

import '../data/db.dart';
import '../data/ids.dart';
import '../data/loan_math.dart';
import 'salary_data.dart';

// ---------- loans ----------

/// staffloans.status in plain words: 0 waiting · 1 approved (terms agreed, waiting for the person) · 2 accepted (ready to pay out) · 3 paid out · 4 finished · 5 refused · 6 withdrawn · 7 written off.
String loanState(Map<String, Object?> l, {bool mine = false}) {
  final st = l['status'] as int? ?? 0;
  return switch (st) {
    0 => 'Waiting for approval',
    1 => mine ? 'Waiting for you to accept' : 'Waiting for the person to accept',
    2 => 'Ready to pay out',
    3 => (l['left'] as int? ?? 0) < (l['amount'] as int? ?? 0) ? 'Being paid back' : 'Paid out',
    4 => 'Finished',
    5 => 'Refused',
    6 => 'Withdrawn',
    7 => 'Written off',
    _ => '',
  };
}

/// The groups of the Loans tab, in order; refused, withdrawn and written off are together as Closed.
const loanGroups = ['Waiting for approval', 'Waiting for the person', 'Ready to pay out', 'Being paid back', 'Finished', 'Closed'];
String loanGroup(Map<String, Object?> l) => switch (l['status'] as int? ?? 0) {
  0 => 'Waiting for approval',
  1 => 'Waiting for the person',
  2 => 'Ready to pay out',
  3 => 'Being paid back',
  4 => 'Finished',
  _ => 'Closed',
};

/// Loan events (loanevents.kind).
const loanEventWords = {1: 'Taken from pay', 2: 'Monthly amount changed', 3: 'Month skipped', 4: 'Paid back early', 5: 'Written off', 6: 'Terms accepted'};

/// How a loan is paid back early (staffloans.repay `how`).
const repayWays = [(0, 'Cash'), (1, 'M-Pesa'), (2, 'Bank'), (3, 'Other')];

/// What one person may have outstanding in loans: the limit (months of basic pay, or an exception made for them), what is outstanding now, and how many requests are open.
class LoanRoom {
  const LoanRoom({required this.basic, required this.months, required this.limit, required this.exception, required this.before, required this.open});
  final int? basic;
  final int months;
  final int limit;
  final bool exception;
  final int before;
  final int open;

  LimitCheck check(int amount) => LimitCheck(limit: limit, before: before, amount: amount);

  /// How the limit is made up, in words.
  String get basis => exception ? 'agreed for this person' : '$months ${months == 1 ? 'month' : 'months'} of basic pay';

  /// [except] is a loan that is being decided: it is not counted as outstanding yet (the same as the school's own sum).
  static LoanRoom of(Db db, String school, List<int> user, {List<int>? except}) {
    var months = 3, limit = 0, exception = false, before = 0, open = 0;
    final basic = db.value('SELECT basic FROM pay WHERE user = ?', [user]) as int?;
    if (db.hasTable('loanlimits')) {
      final r = db.first('SELECT months FROM loanlimits WHERE id = ?', [bytesOf(school)]);
      if (r?['months'] != null) months = r!['months'] as int;
    }
    limit = basic == null ? 0 : months * basic;
    if (db.hasTable('loanlimits')) {
      final e = db.first('SELECT amount FROM loanlimits WHERE user = ? AND amount IS NOT NULL ORDER BY updated DESC LIMIT 1', [user]);
      if (e != null) {
        limit = e['amount'] as int;
        exception = true;
      }
    }
    if (db.hasTable('staffloans')) {
      for (final l in db.select('SELECT id, status, amount, "left" FROM staffloans WHERE user = ?', [user])) {
        final st = l['status'] as int;
        if (st <= 2) open++;
        if (except != null && hexOf(l['id']) == hexOf(except)) continue;
        if (st == 1 || st == 2) before += l['amount'] as int;
        if (st == 3) before += l['left'] as int;
      }
    }
    return LoanRoom(basic: basic, months: months, limit: limit, exception: exception, before: before, open: open);
  }
}

/// The advance limit seen the same way, for the warning before approving: what is outstanding now, without [except].
extension AdvanceLimit on AdvanceRoom {
  LimitCheck check(int amount) => LimitCheck(limit: limit, before: owed, amount: amount);
}

/// The record that something was approved over the limit (overs: ref is the advance or loan, kind 0 advance · 1 loan), or null.
Map<String, Object?>? overOf(Db db, Object? ref) => db.hasTable('overs') ? db.first('SELECT o.*, u.name AS who FROM overs o LEFT JOIN users u ON u.id = o.staff WHERE o.ref = ?', [ref]) : null;

/// Every record of going over the limit, by the hex of the advance or loan.
Map<String, Map<String, Object?>> oversByRef(Db db) => db.hasTable('overs') ? {for (final o in db.select('SELECT * FROM overs')) hexOf(o['ref']): o} : const {};

/// The warning in plain words, with the four numbers.
String overWords(LimitCheck c, String Function(int?) cash, String basis, {String what = 'advances'}) =>
    'The limit for $what is ${plainCash(cash(c.limit))} ($basis). ${plainCash(cash(c.before))} is outstanding now, so with this one it would be ${plainCash(cash(c.after))}: ${plainCash(cash(c.over))} over the limit.';

/// One month's instalment as it stands: what the school took (or will take), what the schedule asked, and the state.
typedef PlanRow = ({int month, int amount, int due, String state});

/// The whole schedule of a paid loan, month by month: months already taken from a paid run (with any shortfall), then what is still ahead, worked out from what is left,
/// the monthly amount in force and the months skipped (the same reading of the rows as the school's own).
List<PlanRow> loanPlan(Map<String, Object?> loan, List<Map<String, Object?>> events, {int? today}) {
  final amount = loan['amount'] as int, first = loan['first'] as int;
  final out = <PlanRow>[];
  var left = amount;
  var last = 0;
  final taken = [for (final e in events) if (e['kind'] == 1 && e['rstatus'] == 2) e]..sort((a, b) => (a['month'] as int).compareTo(b['month'] as int));
  for (final e in taken) {
    final m = e['month'] as int, a = e['amount'] as int, due = (e['due'] as int?) ?? a;
    out.add((month: m, amount: a, due: due, state: due > a ? 'Short' : 'Taken'));
    left -= a;
    if (m > last) last = m;
  }
  for (final e in events) {
    if (e['kind'] == 4 || e['kind'] == 5) left -= e['amount'] as int;
  }
  if (left <= 0 || (loan['status'] != 3 && loan['status'] != 2 && loan['status'] != 1 && loan['status'] != 0)) return out;
  final changes = [for (final e in events) if (e['kind'] == 2) e]..sort((a, b) => ((a['month'] as int?) ?? 0).compareTo((b['month'] as int?) ?? 0));
  final skipped = {for (final e in events) if (e['kind'] == 3) e['month'] as int};
  int monthlyIn(int month) {
    var m = loan['monthly'] as int;
    for (final c in changes) {
      if (((c['month'] as int?) ?? 0) <= month) m = c['amount'] as int;
    }
    return m;
  }

  var month = last == 0 ? first : addMonth(last, 1);
  if (month < first) month = first;
  var guard = 0;
  while (left > 0 && guard++ < maxLoanMonths * 4) {
    if (skipped.contains(month)) {
      out.add((month: month, amount: 0, due: 0, state: 'Skipped'));
    } else {
      final due = monthlyIn(month), take = left < due ? left : due;
      out.add((month: month, amount: take, due: take, state: 'To come'));
      left -= take;
    }
    month = addMonth(month, 1);
  }
  return out;
}

// ---------- payouts ----------

/// disbursements.state: 0 prepared · 1 approved · 2 sending · 3 sent · 4 paid · 5 failed · 6 unknown (needs checking) · 7 cancelled · 8 reversed.
const payoutSteps = ['Prepared', 'Approved', 'Sending', 'Sent', 'Paid', 'Failed', 'Needs checking', 'Cancelled', 'Reversed'];
const payoutPurposes = ['Salary', 'Advance', 'Loan', 'Refund', 'Supplier'];
const payoutProviders = ['By hand', 'M-Pesa', 'Simulated'];

/// Does this payout need someone to look at it: it is unknown, or the school flagged it.
bool needsChecking(Map<String, Object?> d) => d['state'] == 6 || d['flag'] == 1;
String payoutState(Map<String, Object?> d) => needsChecking(d) ? 'Needs checking' : (d['state'] is int && (d['state'] as int) >= 0 && (d['state'] as int) < payoutSteps.length ? payoutSteps[d['state'] as int] : '');
String payoutPurpose(Object? p) => p is int && p >= 0 && p < payoutPurposes.length ? payoutPurposes[p] : 'Payment';
String payoutProvider(Object? p) => p is int && p >= 0 && p < payoutProviders.length ? payoutProviders[p] : '';
bool isSimulated(Map<String, Object?> d) => d['provider'] == 2;

/// What went wrong in a difference (recon.kind), in plain words.
const reconKinds = {
  0: 'The payment does not match what was sent',
  1: 'Paid, but no expense was entered',
  2: 'Sent a long time ago and still not settled',
  3: 'Paid after it was marked failed',
  4: 'Marked failed, but it was paid',
  5: 'Two different receipts',
  6: 'A result nobody expected',
  7: 'May have been paid twice',
  8: 'Paid, but there is no receipt',
  9: 'The expense does not match the payment',
  10: 'The month is closed, so the expense was not entered',
};

/// The groups of the Payouts page, in order. 'Needs checking' is always first and cannot be hidden.
const payoutGroups = ['Needs checking', 'To approve', 'To send', 'On its way', 'Paid', 'Failed', 'Cancelled'];
String payoutGroup(Map<String, Object?> d) {
  if (needsChecking(d)) return 'Needs checking';
  return switch (d['state'] as int? ?? 0) {
    0 => 'To approve',
    1 => 'To send',
    2 || 3 => 'On its way',
    4 => 'Paid',
    5 => 'Failed',
    _ => 'Cancelled',
  };
}

/// The settings of M-Pesa payouts as the school holds them (off until an owner switches them on).
typedef PayoutSettings = ({bool enabled, bool paused, List<int>? channel, int per, int day, int? balance, int? balanceAt, String? reason});

PayoutSettings payoutSettings(Db db) {
  Map<String, Object?>? r;
  if (db.hasTable('payset')) r = db.first('SELECT * FROM payset LIMIT 1');
  return (enabled: r?['enabled'] == 1, paused: r?['paused'] == 1, channel: r?['channel'] as List<int>?, per: (r?['per'] as int?) ?? 0, day: (r?['day'] as int?) ?? 0, balance: r?['balance'] as int?, balanceAt: r?['balance_at'] as int?, reason: r?['reason'] as String?);
}

/// What shows of a payslip when its payout is sent or paid: the person's own payout row for that run (the latest attempt).
Map<String, Object?>? payoutOfSlip(Db db, List<int> run, List<int> user) =>
    db.hasTable('disbursements') ? db.first('SELECT * FROM disbursements WHERE purpose = 0 AND run = ? AND user = ? ORDER BY attempt DESC, created DESC LIMIT 1', [run, user]) : null;

/// The status of each payslip of a run for the run page: paid, failed, needs checking, in progress or not yet.
String slipPayState(Map<String, Object?> slip, Map<String, Object?>? payout) {
  if (slip['expense'] != null) return 'Paid';
  if (payout == null) return 'Not yet';
  final st = payout['state'] as int;
  if (st == 7 || st == 8) return 'Not yet';
  return payoutState(payout);
}

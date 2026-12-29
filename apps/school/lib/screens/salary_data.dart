// Salaries: what the screens read from the device (the school's rows, never worked out here beyond reading them back), and the words for each state.
// The server holds every rule: whole cents, a third of the pay always left, one open request, who may approve or pay.
// The app only asks, and says plainly what the school answered.

import 'dart:convert';

import '../data/db.dart';
import '../data/ids.dart';

/// Advance states in plain words (advances.status: 0 waiting · 1 approved · 2 paid out · 3 refused · 4 withdrawn · 5 finished).
const advanceSteps = ['Waiting', 'Approved', 'Paid out', 'Refused', 'Withdrawn', 'Finished'];

/// How an advance stands for the people who handle it: paid out and nothing taken yet, or being recovered.
String advanceState(Map<String, Object?> a) {
  final status = a['status'] as int? ?? 0;
  if (status == 2) return (a['left'] as int? ?? 0) < (a['amount'] as int? ?? 0) ? 'Being recovered' : 'Paid out';
  return status >= 0 && status < advanceSteps.length ? advanceSteps[status] : '';
}

/// The groups of the Advances tab, in order.
const advanceGroups = ['Waiting', 'Approved', 'Paid out', 'Being recovered', 'Finished', 'Refused'];

/// One-off charge kinds (charges.kind).
const chargeKinds = ['Loss or damage', 'Fine', 'Other'];
String chargeKind(Object? k) => k is int && k >= 0 && k < chargeKinds.length ? chargeKinds[k] : 'Other';

/// The school's limits for advances: how much may be outstanding (a share of one month's basic pay, in percent), open requests each, longest repayment.
class PayRules {
  const PayRules({this.cap = 100, this.open = 1, this.months = 12});
  final int cap;
  final int open;
  final int months;
  static PayRules of(Db db) {
    final r = db.first('SELECT * FROM payrules LIMIT 1');
    return r == null ? const PayRules() : PayRules(cap: r['cap'] as int, open: r['open'] as int, months: r['months'] as int);
  }

  String get capWords => cap == 100 ? 'one month\'s basic pay' : '$cap% of one month\'s basic pay';
}

/// What one person may still ask for: the limit, what is outstanding already, and how many requests are open.
class AdvanceRoom {
  const AdvanceRoom({required this.basic, required this.limit, required this.owed, required this.open, required this.rules});
  final int? basic;
  final int limit;
  final int owed;
  final int open;
  final PayRules rules;
  int get free => limit - owed < 0 ? 0 : limit - owed;
  bool get canAsk => basic != null && open < rules.open && free > 0;

  static AdvanceRoom of(Db db, List<int> user) {
    final rules = PayRules.of(db);
    final basic = db.value('SELECT basic FROM pay WHERE user = ?', [user]) as int?;
    var owed = 0, open = 0;
    for (final a in db.select('SELECT status, amount, "left" FROM advances WHERE user = ?', [user])) {
      final st = a['status'] as int;
      if (st == 1) owed += a['amount'] as int;
      if (st == 2) owed += a['left'] as int;
      if (st == 0 || st == 1) open++;
    }
    return AdvanceRoom(basic: basic, limit: basic == null ? 0 : (basic * rules.cap) ~/ 100, owed: owed, open: open, rules: rules);
  }
}

/// A person who is paid by the school: active staff and teachers, with their job title and pay (null = not set).
class StaffPay {
  const StaffPay({required this.user, required this.name, required this.title, required this.basic, this.photo});
  final List<int> user;
  final String name;
  final String title;
  final int? basic;
  final int? photo;
  String get id => hexOf(user);
}

/// Every active staff member (teachers are staff), those whose pay is not set first, then by name.
List<StaffPay> staffPay(Db db) => [
  for (final r in db.select('''SELECT st.user AS user, st.title AS title, u.name AS name, u.photo AS photo, p.basic AS basic
      FROM staff st JOIN users u ON u.id = st.user LEFT JOIN pay p ON p.user = st.user
      WHERE st.status = 0 ORDER BY (p.basic IS NOT NULL), lower(u.name)'''))
    StaffPay(user: r['user'] as List<int>, name: r['name'] as String, title: (r['title'] as String?) ?? '', basic: r['basic'] as int?, photo: r['photo'] as int?),
];

/// The people a run for a month would leave out because no pay is set for them.
List<StaffPay> withoutPay(Db db) => [for (final p in staffPay(db)) if (p.basic == null) p];

/// Words for "N people": "1 person", "3 people".
String people(int n) => n == 1 ? '1 person' : '$n people';

/// The lines of a payslip as the school wrote them: [kind, name, amount] with kind 0 allowance · 1 deduction · 2 one-off charge · 3 advance recovered.
List<({int kind, String name, int amount})> payslipLines(Object? json) {
  if (json is! String || json.isEmpty) return const [];
  try {
    final raw = jsonDecode(json) as List;
    return [for (final l in raw) if (l is List && l.length >= 3) (kind: (l[0] as num).toInt(), name: '${l[1]}', amount: (l[2] as num).toInt())];
  } catch (_) {
    return const [];
  }
}

/// A sum as people say it: "KES 45,000", and with cents only when there are some ("KES 45,000.50").
String plainCash(String s) => s.endsWith('.00') ? s.substring(0, s.length - 3) : s;

/// A loan instalment line is written by the school as "Loan instalment: <reason> (left after: 47000.00)": the words without the bracket, and what is left after it in cents.
String loanLineTitle(String name) => name.replaceAll(RegExp(r' \(left after: [^)]*\)'), '');
int? loanLineLeft(String name) {
  final m = RegExp(r'left after: ([0-9]+(?:\.[0-9]+)?)').firstMatch(name);
  return m == null ? null : (double.parse(m[1]!) * 100).round();
}
bool isLoanLine(String name) => name.startsWith('Loan instalment');

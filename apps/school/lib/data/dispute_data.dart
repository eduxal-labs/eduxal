// Disputes about payments marked paid: what the screens read from the device (the school's rows) and the plain words for each state.
// The school holds every rule (src/disputes.ts); the app shows the same facts, offers only what the school would allow, and asks.
// Tables: payreceipts (a payment that was marked paid), disputes (the case) and disputesteps (what happened in it, never edited).

import 'access.dart';
import 'db.dart';
import 'ids.dart';

const day = 86400000;

/// A payment older than this cannot be disputed here.
const disputeWindow = 730 * day;

/// Several disputes about one person's payments, or about payments by hand with no reference, show to the owners from this many, within a year.
const patternMin = 3;
const patternSpan = 365 * day;

/// payreceipts.kind / disputes.kind.
const paidKinds = ['month\'s pay', 'advance', 'loan'];
String paidKind(Object? k) => k is int && k >= 0 && k < paidKinds.length ? paidKinds[k] : 'payment';

/// payreceipts.provider: how the school paid.
String receiptHow(Map<String, Object?> r, String Function(Object?) method) => switch (r['provider']) {
  1 => 'Sent by M-Pesa',
  2 => 'Sent by simulated M-Pesa',
  _ => 'Paid by hand${r['method'] != null ? ': ${method(r['method'])}' : ''}',
};

/// payreceipts.state: 0 paid · 1 reversed · 2 paid in part.
bool receiptReversed(Map<String, Object?> r) => r['state'] == 1;

/// disputes.status.
const dOpen = 0, dAnswered = 1, dOwner = 2, dReceived = 3, dAgreed = 4, dWithdrawn = 5, dLate = 6;
bool isOpen(Object? status) => status == dOpen || status == dAnswered || status == dOwner;

const claimWords = ['Never arrived', 'Less than it says', 'Wrong number or account'];
String claimOf(Object? c) => c is int && c >= 0 && c < claimWords.length ? claimWords[c] : '';

/// The state of a dispute in words, for the person it is about ([mine]) or for the school.
String disputeState(Map<String, Object?> d, {bool mine = false}) {
  switch (d['status']) {
    case dOpen:
      return mine ? 'With finance' : 'With finance';
    case dAnswered:
      return mine ? 'Finance answered: your turn' : 'Answered: waiting for the person';
    case dOwner:
      return 'With an owner';
    case dReceived:
      return d['how'] == 1 ? 'An owner decided it was received' : 'Closed: received';
    case dAgreed:
      return 'Agreed: it was not received';
    case dWithdrawn:
      return 'Taken back';
    case dLate:
      return 'Closed: the money arrived late';
    default:
      return '';
  }
}

/// Short chip for lists.
String disputeChip(Map<String, Object?> d) => switch (d['status']) {
  dOpen => 'With finance',
  dAnswered => 'Answered',
  dOwner => 'With an owner',
  dReceived => 'Received',
  dAgreed => 'Agreed',
  dWithdrawn => 'Taken back',
  dLate => 'Arrived late',
  _ => '',
};

/// The filters of the Disputes list in Finance.
const disputeFilters = [('open', 'Open'), ('finance', 'With finance'), ('owner', 'With owner'), ('overdue', 'Overdue'), ('closed', 'Closed')];
bool disputeMatches(String filter, Map<String, Object?> d) => switch (filter) {
  'finance' => d['status'] == dOpen,
  'owner' => d['status'] == dOwner,
  'overdue' => isOpen(d['status']) && d['overdue'] != null,
  'closed' => !isOpen(d['status']),
  _ => isOpen(d['status']),
};

/// disputesteps.kind: the title of each step.
const stepKinds = {
  0: 'Opened',
  1: 'Safaricom asked',
  2: 'Safaricom answered',
  3: 'Finance answered',
  4: 'I got it',
  5: 'Still not received',
  6: 'Agreed: not received',
  7: 'An owner decided it was received',
  8: 'Taken back',
  9: 'Opened again',
  10: 'Note',
  11: 'Owners told',
  12: 'Overdue',
  13: 'Reminder',
  14: 'Books corrected',
  15: 'Taken from pay: given back',
  16: 'Returned in pay',
  17: 'The money arrived late',
  18: 'Safaricom returned it',
  19: 'Paid again',
  20: 'Picture',
  21: 'Warning for finance',
  22: 'A pattern',
  23: 'A write-off that no longer stands',
};
String stepTitle(Object? kind) => stepKinds[kind] ?? 'Step';

/// The steps are written by the school in plain English with the month as a number (202612): said as a month here.
String stepText(Map<String, Object?> s, String Function(int) month) {
  final t = (s['text'] as String?) ?? '';
  return t.replaceAllMapped(RegExp(r'pay of (\d{6})\b'), (m) => 'pay of ${month(int.parse(m[1]!))}');
}

/// A step the school adds when an approved run still takes money for an advance or a loan that is in dispute.
final _warnRun = RegExp(r'The pay of (\d{6}) is approved and still takes');
int? warnedMonth(Map<String, Object?> s) {
  if (s['kind'] != 21) return null;
  final m = _warnRun.firstMatch((s['text'] as String?) ?? '');
  return m == null ? null : int.parse(m[1]!);
}

/// Did Safaricom say the money went to a different number than the person's own?
bool wentElsewhere(Map<String, Object?> s) => s['kind'] == 2 && ((s['text'] as String?) ?? '').contains('DIFFERENT number');

/// Who recorded, sent or approved a payment (payreceipts.handlers: ids in hex, comma between). The first one recorded or sent it.
List<String> handlersOf(Map<String, Object?>? r) {
  final h = r?['handlers'];
  return h is String && h.isNotEmpty ? [for (final x in h.split(',')) if (x.isNotEmpty) x] : const [];
}

/// The small-school rule: the owners allowed the person who paid to answer too.
bool relaxedOf(Db db) => (db.value('SELECT relaxed FROM settings LIMIT 1') as int? ?? 0) == 1;

/// What this person may do with one dispute, and why not when something is closed to them.
class DisputeRights {
  const DisputeRights({
    required this.person,
    required this.owner,
    required this.handled,
    required this.relaxed,
    required this.mayAnswer,
    required this.mayAgree,
    required this.mayLate,
    required this.mayBehalf,
  });

  /// The dispute is about this person's own payment: nobody answers their own dispute.
  final bool person;
  final bool owner;

  /// This person recorded, sent or approved the payment.
  final bool handled;
  final bool relaxed;

  /// The role gives the right (before any of the conflicts above).
  final bool mayAnswer, mayAgree, mayLate, mayBehalf;

  /// Closed to them because of a conflict, and the words for it.
  bool get blocked => person || (handled && !relaxed);
  bool get canAnswer => mayAnswer && !blocked;
  bool get canAgree => mayAgree && !blocked;
  bool get canLate => mayLate && !blocked;

  /// Deciding it was received is for an owner only.
  bool get canDecide => owner && !blocked;

  /// Has a right to answer or decide at all (so the buttons are shown, enabled or not).
  bool get isHelper => mayAnswer || mayAgree || owner;

  String? get why => person
      ? 'This is your own payment, so someone else answers.'
      : handled && !relaxed
      ? (owner ? 'You are an owner and you paid this one, so someone else answers.' : 'You paid this one, so someone else answers.')
      : null;

  /// When the small-school rule lets the payer answer: said plainly, so nobody thinks it is the usual way.
  String? get relaxedNote => handled && relaxed && !person ? 'You paid this one. The school allows that here, so you may answer, but the person or an owner still has to close it.' : null;

  static DisputeRights of(Access a, Db db, Map<String, Object?> d, Map<String, Object?>? receipt) => DisputeRights(
    person: hexOf(d['user']) == a.me,
    owner: a.owner,
    handled: handlersOf(receipt).contains(a.me),
    relaxed: relaxedOf(db),
    mayAnswer: a.owner || a.anywhere('disputes', 'answer'),
    mayAgree: a.owner || a.anywhere('disputes', 'agree'),
    mayLate: a.owner || a.anywhere('disputes', 'late'),
    mayBehalf: a.owner || a.anywhere('disputes', 'behalf'),
  );
}

/// What a dispute asks of this person right now: null when nothing.
/// 'person' = a reply or a second chance, 'finance' = to answer, 'owner' = to decide or look at something overdue.
String? needsFrom(Access a, Db db, Map<String, Object?> d, Map<String, Object?>? receipt) {
  final status = d['status'] as int;
  final r = DisputeRights.of(a, db, d, receipt);
  if (r.person) {
    if (status == dAnswered) return 'person';
    if (status == dReceived && d['how'] == 1 && (d['reopens'] as int? ?? 0) == 0) return 'person';
    return null;
  }
  if (!isOpen(status)) return null;
  if (a.owner && r.canDecide && (status == dOwner || d['overdue'] != null)) return 'owner';
  if (!a.owner && r.canAnswer && (status == dOpen || status == dOwner)) return 'finance';
  return null;
}

/// Every dispute that waits for this person, newest wait last (the one waiting longest first).
List<({Map<String, Object?> d, String role})> disputeNeeds(Db db, Access a) {
  if (!db.hasTable('disputes')) return const [];
  final out = <({Map<String, Object?> d, String role})>[];
  for (final d in db.select('SELECT d.*, u.name AS name FROM disputes d LEFT JOIN users u ON u.id = d.user WHERE d.status IN (0, 1, 2, 3) ORDER BY d.since')) {
    final rec = db.hasTable('payreceipts') ? db.first('SELECT * FROM payreceipts WHERE id = ?', [d['receipt']]) : null;
    final role = needsFrom(a, db, d, rec);
    if (role != null) out.add((d: d, role: role));
  }
  return out;
}

/// How many disputes wait for this person as finance or an owner (not their own).
int disputeNeedCount(Db db, Access a) => disputeNeeds(db, a).where((n) => n.role != 'person').length;

/// A pattern the owners see: several disputes in the last year about payments that the same person recorded or sent, or about payments by hand with no reference.
typedef DisputePattern = ({String kind, String? user, int count, List<String> disputes});

List<DisputePattern> patternsOf(Db db, {int? now}) {
  if (!db.hasTable('disputes') || !db.hasTable('payreceipts')) return const [];
  final since = (now ?? DateTime.now().millisecondsSinceEpoch) - patternSpan;
  final by = <String, List<String>>{};
  final noref = <String>[];
  for (final d in db.select('SELECT id, receipt FROM disputes WHERE opened >= ? AND status <> 5', [since])) {
    final rec = db.first('SELECT handlers, provider, reference FROM payreceipts WHERE id = ?', [d['receipt']]);
    if (rec == null) continue;
    final first = handlersOf(rec).firstOrNull;
    final id = hexOf(d['id']);
    if (first != null) (by[first] ??= []).add(id);
    final ref = rec['reference'];
    if (rec['provider'] == 0 && (ref == null || (ref is String && ref.isEmpty))) noref.add(id);
  }
  return [
    for (final e in by.entries)
      if (e.value.length >= patternMin) (kind: 'payer', user: e.key, count: e.value.length, disputes: e.value),
    if (noref.length >= patternMin) (kind: 'noref', user: null, count: noref.length, disputes: noref),
  ];
}

/// The advances and loans that have an open dispute: nothing is taken from pay for them. By the hex of the advance or loan id.
Map<String, Map<String, Object?>> onHold(Db db) {
  if (!db.hasTable('disputes')) return const {};
  return {
    for (final d in db.select('SELECT id, number, status, kind, ref FROM disputes WHERE kind IN (1, 2) AND status IN (0, 1, 2)')) hexOf(d['ref']): d,
  };
}

const onHoldWords = 'On hold';
const onHoldPerson = 'Nothing is taken from your pay for this while the dispute is open.';
const onHoldSchool = 'Nothing is taken from pay for this while the dispute is open.';

/// What is still owed back to the person for money taken from their pay for a payment that never arrived.
int owingOf(Map<String, Object?> d) {
  final left = ((d['credit'] as int?) ?? 0) - ((d['refunded'] as int?) ?? 0);
  return left < 0 ? 0 : left;
}

/// A payslip line the school wrote for money given back: "Returned: …".
bool isReturnedLine(String name) => name.startsWith('Returned:');

/// "Returned: taken from your pay for money you did not receive (dispute 12)" in two parts: what it is, and the dispute.
({String title, String? dispute}) returnedLine(String name) {
  final body = name.replaceFirst(RegExp(r'^Returned:\s*'), '');
  final m = RegExp(r'\s*\((?:dispute|Dispute)\s+#?(\d+)\)\s*$').firstMatch(body);
  final text = m == null ? body : body.substring(0, m.start);
  return (title: text.isEmpty ? 'Returned to you' : '${text[0].toUpperCase()}${text.substring(1)}', dispute: m?[1]);
}

/// Is this payment too old to dispute?
bool tooOld(Map<String, Object?> r, [int? now]) => (now ?? DateTime.now().millisecondsSinceEpoch) - (r['paid'] as int) > disputeWindow;

/// May this receipt be disputed now: paid, not too old, no dispute that blocks it. (A taken-back dispute may be opened again.)
bool canDispute(Map<String, Object?> r, int? dstatus, [int? now]) =>
    r['state'] == 0 && !tooOld(r, now) && (r['dispute'] == null || dstatus == dWithdrawn);

/// The number of a dispute as people say it: "#12" (a dispute that is still on its way to the school has none yet).
String numberOf(Object? n) => n is int && n > 0 ? '#$n' : 'New';

/// The receipts of one person with what is known of each: the run, advance or loan it was for, and its dispute.
List<Map<String, Object?>> receiptsOf(Db db, List<int> user) {
  if (!db.hasTable('payreceipts')) return const [];
  return db.select('''SELECT r.*, n.month AS month, a.reason AS areason, l.reason AS lreason,
      d.number AS dnumber, d.status AS dstatus, d.how AS dhow, d.id AS did
    FROM payreceipts r LEFT JOIN runs n ON n.id = r.ref AND r.kind = 0 LEFT JOIN advances a ON a.id = r.ref AND r.kind = 1
      LEFT JOIN staffloans l ON l.id = r.ref AND r.kind = 2 LEFT JOIN disputes d ON d.id = r.dispute
    WHERE r.user = ? ORDER BY r.paid DESC, r.created DESC''', [user]);
}

/// The open dispute about one advance or loan (its id), if any: the one that puts it on hold.
Map<String, Object?>? holdOf(Db db, Object? ref) =>
    db.hasTable('disputes') ? db.first('SELECT id, number, status, kind FROM disputes WHERE ref = ? AND kind IN (1, 2) AND status IN (0, 1, 2) LIMIT 1', [ref]) : null;

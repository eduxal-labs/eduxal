// Staff loans. A staff member asks (an amount, how it is paid back, a reason) and sees the whole month-by-month schedule before sending; finance approves
// (it may lower the amount or change the terms, and says why) and sees the limit first; the person reads the same terms and accepts them in the app;
// only then is the money paid out (by hand, or by M-Pesa from the Payouts tab). Every run takes the agreed amount by itself.
// The school holds every rule; this screen shows what it answers. The arithmetic shown here is the school's (data/loan_math.dart).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/dispute_data.dart';
import '../data/ids.dart';
import '../data/loan_math.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart' show Local;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show centsOf, typedCash;
import 'disputes.dart' show HoldNote;
import 'finance.dart' show monthName;
import 'finance_data.dart';
import 'loan_data.dart';
import 'loan_pdf.dart';
import 'office_b_common.dart';
import 'payouts.dart' show payLoan;
import 'reference_guard.dart';
import 'salary_data.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

/// "KES 5,000" (cents only when there are some).
String _c(SchoolCtx s, int? cents) => plainCash(s.cash(cents));

// ---------- pieces shared by the pages ----------

/// The numbers of a limit: the limit, what is outstanding, the new total and how far over; with the school's record of it (and the reason) once approved over the limit.
Widget overGroup(SchoolCtx s, LimitCheck c, String basis, {Map<String, Object?>? record, String title = 'Over the limit'}) {
  final over = record != null;
  final limit = over ? record['limit'] as int : c.limit, before = over ? record['before'] as int : c.before, after = over ? record['after'] as int : c.after, by = over ? record['over'] as int : c.over;
  return Group(title: title, top: 18, children: [
    Item(key: const Key('over-limit'), icon: Icons.tune, title: 'The limit', meta: basis, right: _c(s, limit)),
    Item(key: const Key('over-before'), icon: Icons.account_balance_wallet_outlined, title: over ? 'Outstanding before' : 'Outstanding now', right: _c(s, before)),
    Item(key: const Key('over-after'), icon: Icons.add, title: over ? 'Total with this one' : 'New total', right: _c(s, after)),
    Item(key: const Key('over-by'), icon: Icons.warning_amber_rounded, tint: Tint.amber, title: 'Over the limit by', right: _c(s, by), rightTint: Tint.amber),
    if (over) Item(key: const Key('over-reason'), icon: Icons.notes_outlined, title: 'Why it was approved anyway', meta: '${record['reason']}${record['who'] != null ? ' · ${record['who']}' : ''}'),
  ]);
}

/// The whole schedule, month by month. [rows] come from [loanSchedule] (before anyone agrees) or [loanPlan] (a paid loan).
class ScheduleView extends StatelessWidget {
  const ScheduleView({super.key, required this.rows, required this.total, this.title = 'Month by month'});
  final List<PlanRow> rows;
  final int total;
  final String title;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    var left = total;
    return Group(title: title, top: 18, count: rows.length, children: [
      for (final r in rows)
        Builder(builder: (_) {
          left -= r.amount;
          final after = left < 0 ? 0 : left;
          final short = r.state == 'Short';
          return Item(
            key: ValueKey('plan-${r.month}'),
            icon: r.state == 'Taken' ? Icons.check_circle_outline : short ? Icons.warning_amber_rounded : r.state == 'Skipped' ? Icons.arrow_forward : Icons.event_outlined,
            tint: r.state == 'Taken' ? Tint.teal : short ? Tint.amber : r.state == 'Skipped' ? Tint.muted : Tint.ink,
            title: monthName(r.month),
            meta: short
                ? '${_c(s, r.amount)} taken, ${_c(s, r.due)} was due. The rest waits: the loan runs longer.'
                : r.state == 'Skipped'
                ? 'Skipped: nothing is taken this month'
                : '${r.state == 'Taken' ? 'Taken' : 'To pay'} · ${_c(s, after)} left after',
            right: r.state == 'Skipped' ? null : _c(s, r.amount),
            rightTint: short ? Tint.amber : Tint.ink,
          );
        }),
    ]);
  }
}

List<PlanRow> _futureRows(List<Instalment> lines) => [for (final l in lines) (month: l.month, amount: l.amount, due: l.amount, state: 'To come')];

/// The months a loan may start from: this month and the eleven after it (the school refuses a month already gone).
List<(String, String)> startMonths({int? keep}) {
  final now = thisMonth();
  final ms = {for (var i = 0; i < 12; i++) addMonth(now, i), if (keep != null && keep >= now) keep}.toList()..sort();
  return [for (final m in ms) ('$m', monthName(m))];
}

// ---------- the Loans tab of Salaries ----------

class LoansTab extends StatelessWidget {
  const LoansTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> rows, Map<String, Map<String, Object?>> overs, Map<String, Map<String, Object?>> holds})>(
      tables: const {'staffloans', 'users', 'overs', 'disputes'},
      query: (db, s) => (
        holds: onHold(db),
        rows: db.hasTable('staffloans') ? db.select('SELECT l.*, u.name AS name FROM staffloans l LEFT JOIN users u ON u.id = l.user ORDER BY l.created DESC') : const [],
        overs: oversByRef(db),
      ),
      builder: (context, d) {
        final groups = {for (final g in loanGroups) g: <Map<String, Object?>>[]};
        for (final l in d.rows) {
          groups[loanGroup(l)]?.add(l);
        }
        var out = 0, owed = 0;
        for (final l in d.rows) {
          if (l['status'] == 3 || l['status'] == 4 || l['status'] == 7) out += l['amount'] as int;
          if (l['status'] == 3) owed += l['left'] as int;
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.rows.any((l) => l['status'] == 3 || l['status'] == 4))
            Group(title: 'The books', top: 18, children: [
              Item(key: const Key('loans-out'), icon: Icons.payments_outlined, title: 'Lent to staff', meta: 'Not an expense: it is money owed to the school', right: _c(s, out)),
              Item(key: const Key('loans-owed'), icon: Icons.hourglass_empty, tint: owed > 0 ? Tint.amber : Tint.teal, title: 'Still to be paid back', right: _c(s, owed)),
            ]),
          for (final g in loanGroups)
            if (groups[g]!.isNotEmpty)
              Group(title: '$g · ${groups[g]!.length}', top: 18, children: [
                for (final l in groups[g]!)
                  Item(
                    key: ValueKey('loan-${hexOf(l['id'])}'),
                    icon: Icons.account_balance_outlined,
                    tint: g == 'Closed' ? Tint.muted : Tint.ink,
                    title: '${l['name'] ?? 'Staff'} · ${_c(s, l['amount'] as int?)}',
                    tag: d.holds.containsKey(hexOf(l['id'])) ? onHoldWords : (d.overs.containsKey(hexOf(l['id'])) ? 'Over limit' : null),
                    tagTint: Tint.amber,
                    meta: '${g == 'Closed' ? '${loanState(l)} · ' : ''}${l['reason']} · ${_c(s, l['monthly'] as int?)} a month for ${l['months']} ${l['months'] == 1 ? 'month' : 'months'}${l['status'] == 3 ? ' · ${_c(s, l['left'] as int?)} left' : ''}',
                    onTap: () => go(context, LoanPage(id: hexOf(l['id']))),
                  ),
              ]),
          if (d.rows.isEmpty)
            const EmptyPage(icon: Icons.account_balance_outlined, title: 'No loans yet', body: 'Staff ask for a loan on their own Pay page. You see each request here, approve or refuse it, and pay it out. Every run takes the agreed amount by itself.'),
        ]);
      },
    );
  }
}

// ---------- ask for a loan (or enter one for someone) ----------

/// The form: an amount, how it is paid back (a monthly amount or a number of months), the first month and a reason. The whole schedule follows what is typed.
class LoanFormPage extends StatefulWidget {
  const LoanFormPage({super.key, this.user, this.name});

  /// Set when finance enters a loan for someone else.
  final List<int>? user;
  final String? name;
  @override
  State<LoanFormPage> createState() => _LoanFormPageState();
}

class _LoanFormPageState extends State<LoanFormPage> {
  final _amount = TextEditingController();
  final _value = TextEditingController();
  final _reason = TextEditingController();
  bool _byMonthly = true;
  int _first = addMonth(thisMonth(), 1);
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _value.dispose();
    _reason.dispose();
    super.dispose();
  }

  LoanTerms? get _terms {
    final amount = centsOf(_amount.text.trim());
    if (amount == null || amount < 1) return null;
    final v = _value.text.trim();
    if (_byMonthly) {
      final m = centsOf(v);
      return m == null || m < 1 ? null : loanTerms(amount, monthly: m);
    }
    final n = int.tryParse(v);
    return n == null ? null : loanTerms(amount, months: n);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final user = widget.user ?? s.meBytes;
    final room = LoanRoom.of(s.db, s.id, user);
    final amount = centsOf(_amount.text.trim());
    final terms = _terms;
    final check = amount == null || amount < 1 ? null : room.check(amount);
    final lines = terms == null ? const <Instalment>[] : loanSchedule(amount!, terms.monthly, _first);
    final forMe = widget.user == null;
    return AreaPage(
      title: forMe ? 'Ask for a loan' : 'Enter a loan for ${widget.name}',
      subtitle: room.basic == null ? 'Pay is not set yet' : 'Up to ${_c(s, room.limit)} at a time',
      action: forMe ? 'Ask' : 'Enter',
      asFab: false,
      onAction: _send,
      children: [
        const SizedBox(height: 14),
        Note(
          room.basic == null
              ? '${forMe ? 'Your' : 'Their'} pay is not set yet, so a loan cannot be worked out. Set the pay first.'
              : '${forMe ? 'You' : 'They'} may have up to ${_c(s, room.limit)} in loans at a time (${room.basis}); ${_c(s, room.before)} is outstanding now. Nothing is paid until ${forMe ? 'you have' : 'they have'} read the terms and accepted them.',
          tint: room.basic == null ? Tint.amber : Tint.teal,
        ),
        const SizedBox(height: 16),
        Field(label: 'How much', child: TextField(key: const Key('loan-amount'), controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Amount', prefix: s.currency), onChanged: (_) => setState(() => _error = null))),
        Field(
          label: 'How it is paid back',
          hint: 'It is taken from each month\'s pay, always leaving at least a third of it.',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Segments<bool>(items: const [(true, 'A monthly amount'), (false, 'A number of months')], value: _byMonthly, onChanged: (v) => setState(() {
              _byMonthly = v;
              _value.clear();
            })),
            const SizedBox(height: 8),
            TextField(key: const Key('loan-value'), controller: _value, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: _byMonthly ? 'Amount each month' : 'Number of months', prefix: _byMonthly ? s.currency : null), onChanged: (_) => setState(() => _error = null)),
          ]),
        ),
        Field(
          label: 'First month taken from pay',
          child: DropdownButtonFormField<int>(key: const Key('loan-first'), initialValue: _first, isExpanded: true, decoration: box(hint: ''), items: [for (final m in startMonths(keep: _first)) DropdownMenuItem(value: int.parse(m.$1), child: Text(m.$2))], onChanged: (v) => setState(() => _first = v ?? _first)),
        ),
        Field(label: 'Why', child: TextField(key: const Key('loan-reason'), controller: _reason, maxLength: 300, decoration: box(hint: 'For example: School fees'), onChanged: (_) => setState(() => _error = null))),
        if (check != null && check.isOver)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Note(
              'This is above the limit: ${_c(s, check.before)} is outstanding now, so with this loan it would be ${_c(s, check.after)}, ${_c(s, check.over)} over ${_c(s, check.limit)}. You can still ask, but it cannot be approved until the school\'s owner raises the limit or agrees to more for ${forMe ? 'you' : widget.name}.',
              tint: Tint.amber,
              icon: Icons.warning_amber_rounded,
            ),
          ),
        if (terms != null) ...[
          Group(title: 'What is paid back', top: 6, children: [
            Item(key: const Key('loan-summary'), icon: Icons.event_repeat_outlined, tint: Tint.teal, title: scheduleWords(lines, (c) => _c(s, c)), meta: 'From ${monthName(_first)} to ${monthName(lines.last.month)} · ${_c(s, amount)} in all'),
          ]),
          ScheduleView(rows: _futureRows(lines), total: amount!),
        ],
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      ],
    );
  }

  Future<void> _send() async {
    final s = School.of(context);
    final user = widget.user ?? s.meBytes;
    final room = LoanRoom.of(s.db, s.id, user);
    final amount = centsOf(_amount.text.trim());
    final terms = _terms;
    final reason = _reason.text.trim();
    if (room.basic == null) return setState(() => _error = 'Pay is not set yet, so a loan cannot be worked out.');
    if (room.open >= 1) return setState(() => _error = 'There is a loan request that is not finished. Wait until it is paid out, or withdraw it first.');
    if (amount == null || amount < 1) return setState(() => _error = 'Type an amount above zero.');
    if (terms == null) return setState(() => _error = _byMonthly ? 'Type how much is paid back each month. A loan runs for at most $maxLoanMonths months.' : 'Type the number of months, from 1 to $maxLoanMonths.');
    if (reason.isEmpty) return setState(() => _error = 'Say what the loan is for.');
    final id = newId();
    final byOther = widget.user != null;
    final what = byOther ? 'Entered a loan of ${_c(s, amount)} for ${widget.name}' : 'Asked for a loan of ${_c(s, amount)}';
    void local(Local l) => l.put('staffloans', {'id': id, 'user': user, 'by': s.meBytes, 'asked': amount, 'amount': amount, 'monthly': terms.monthly, 'months': terms.months, 'first': _first, 'reason': reason, 'status': 0, 'left': 0, 'created': _now(), 'updated': _now()});
    if (byOther) {
      s.sync.act('staffloans', 'enter', StaffloansEnter(id: id, user: user, amount: Int64(amount), monthly: _byMonthly ? Int64(terms.monthly) : null, months: _byMonthly ? null : Int64(terms.months), first: Int64(_first), reason: reason), what: what, local: local);
    } else {
      s.sync.act('staffloans', 'request', StaffloansRequest(id: id, amount: Int64(amount), monthly: _byMonthly ? Int64(terms.monthly) : null, months: _byMonthly ? null : Int64(terms.months), first: Int64(_first), reason: reason), what: what, local: local);
    }
    done(byOther ? 'Entered. Someone else approves it.' : 'Asked. You are told when it is approved or refused.', offline: !s.sync.online);
    if (mounted) Navigator.of(context).maybePop();
  }
}

/// Finance enters a loan for a person: choose them first (those on the staff with pay set), then the same form.
Future<void> enterLoan(BuildContext context) async {
  final s = School.of(context);
  final people = [for (final p in staffPay(s.db)) if (p.basic != null && p.id != s.me) p];
  if (people.isEmpty) {
    await inform(context, title: 'Nobody to enter a loan for', body: 'A loan is worked out from pay. Set what each person is paid first (nobody enters a loan for themselves: they ask on their own Pay page).');
    return;
  }
  if (!context.mounted) return;
  final who = await openSheet<StaffPay>(context, title: 'Enter a loan for', builder: (c) => Column(children: [
    for (final p in people)
      ListTile(
        key: ValueKey('loan-for-${p.id}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        title: Text(p.name, style: Ex.text(size: 15, weight: FontWeight.w600)),
        subtitle: Text(p.title, style: Ex.text(size: 13, color: kMuted)),
        onTap: () => Navigator.of(c).pop(p),
      ),
  ]));
  if (who == null || !context.mounted) return;
  go(context, LoanFormPage(user: who.user, name: who.name));
}

// ---------- one loan ----------

class LoanPage extends StatelessWidget {
  const LoanPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({Map<String, Object?>? l, List<Map<String, Object?>> events, Map<String, Object?>? over, Map<String, Object?>? hold})>(
      tables: const {'staffloans', 'loanevents', 'runs', 'users', 'staff', 'overs', 'disputes'},
      query: (db, s) => (
        hold: holdOf(db, bytesOf(id)),
        l: db.hasTable('staffloans')
            ? db.first('''SELECT l.*, u.name AS name, st.status AS sstatus, ap.name AS approver_name, py.name AS payer_name FROM staffloans l LEFT JOIN users u ON u.id = l.user LEFT JOIN staff st ON st.user = l.user
                LEFT JOIN users ap ON ap.id = l.approver LEFT JOIN users py ON py.id = l.payer WHERE l.id = ?''', [bytesOf(id)])
            : null,
        events: db.hasTable('loanevents') ? db.select('SELECT e.*, r.status AS rstatus, u.name AS who_name FROM loanevents e LEFT JOIN runs r ON r.id = e.run LEFT JOIN users u ON u.id = e.who WHERE e.loan = ? ORDER BY e.created', [bytesOf(id)]) : const [],
        over: overOf(db, bytesOf(id)),
      ),
      builder: (context, d) {
        final l = d.l;
        if (l == null) return const AreaPage(title: 'Loan', children: [Note('This loan is not here any more.')]);
        final status = l['status'] as int;
        final mine = hexOf(l['user']) == s.me;
        final name = (l['name'] as String?) ?? 'Staff';
        final a = s.access;
        final canApprove = status == 0 && !mine && a.anywhere('staffloans', 'approve');
        final canRefuse = !mine && status <= 2 && a.anywhere('staffloans', 'refuse');
        final canWithdraw = mine && status <= 1 && a.anywhere('staffloans', 'withdraw');
        final canAccept = mine && status == 1 && a.anywhere('staffloans', 'accept');
        final canPay = status == 2 && !mine && a.anywhere('staffloans', 'pay');
        final canManage = status == 3 && !mine && (a.anywhere('staffloans', 'change') || a.anywhere('staffloans', 'repay') || a.anywhere('staffloans', 'takeall') || a.anywhere('staffloans', 'writeoff'));
        final agreed = (status >= 1 && status <= 4) || status == 7;
        final rows = status == 3 || status == 4 || status == 7 ? loanPlan(l, d.events) : _futureRows(loanSchedule(l['amount'] as int, l['monthly'] as int, l['first'] as int));
        final room = LoanRoom.of(s.db, s.id, l['user'] as List<int>, except: l['id'] as List<int>);
        var taken = 0, repaid = 0, written = 0;
        for (final e in d.events) {
          if (e['kind'] == 1 && e['rstatus'] == 2) taken += e['amount'] as int;
          if (e['kind'] == 4) repaid += e['amount'] as int;
          if (e['kind'] == 5) written += e['amount'] as int;
        }
        final left = status == 3 ? l['left'] as int : (status == 4 || status == 7 ? 0 : l['amount'] as int);
        final byFinance = l['by'] != null && hexOf(l['by']) != hexOf(l['user']);
        return AreaPage(
          title: name,
          subtitle: '${loanState(l, mine: mine)} · ${_c(s, l['amount'] as int?)}',
          action: canAccept ? 'Read and accept' : null,
          asFab: false,
          onAction: () => go(context, LoanAcceptPage(id: id)),
          tools: [
            if (canApprove) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => go(context, LoanApprovePage(id: id))),
            if (canPay) Tip(icon: Icons.payments_outlined, label: 'Pay', primary: true, onPressed: () => payLoan(context, l)),
            if (agreed) Tip(icon: Icons.print_outlined, label: 'Print', onPressed: () => saveLoanPdf(context, school: s.name, name: name, loan: l, rows: rows, approver: l['approver_name'] as String?, payer: l['payer_name'] as String?)),
            if (canRefuse) Tip(icon: Icons.block, label: 'Refuse', onPressed: () => refuseLoan(context, l)),
            if (canWithdraw) Tip(icon: Icons.undo, label: 'Withdraw', onPressed: () => withdrawLoan(context, l)),
          ],
          children: [
            if (d.hold != null) HoldNote(hold: d.hold!, mine: mine),
            if (status == 1 && mine) const Padding(padding: EdgeInsets.only(top: 14), child: Note('The terms are agreed. Read them below, then accept. Nothing is paid out until you accept.', icon: Icons.fact_check_outlined)),
            if (status == 1 && !mine) Padding(padding: const EdgeInsets.only(top: 14), child: Note('Waiting for $name to read and accept the terms. Nothing is paid out until they do.', tint: Tint.muted)),
            if (status == 2 && !mine) Padding(padding: const EdgeInsets.only(top: 14), child: Note('$name accepted the terms. It can be paid out now.')),
            if (l['sstatus'] == 2 && status == 3 && left > 0)
              Padding(padding: const EdgeInsets.only(top: 14), child: Note('$name left the school with ${_c(s, left)} of this loan still to be paid back. Take the rest from the next pay, or write it off.', tint: Tint.red, icon: Icons.warning_amber_rounded)),
            if (d.over != null) overGroup(s, room.check(l['amount'] as int), room.basis, record: d.over, title: 'Approved over the limit'),
            if (status == 0 && room.basic != null && room.check(l['amount'] as int).isOver && !mine)
              Padding(padding: const EdgeInsets.only(top: 14), child: Note('This loan is above the limit. ${overWords(room.check(l['amount'] as int), s.cash, room.basis, what: 'loans')} It cannot be approved until the school\'s owner raises the limit or agrees to more for $name.', tint: Tint.amber, icon: Icons.warning_amber_rounded)),
            _agreement(s, l, rows: rows),
            Group(title: 'Where it stands', top: 18, children: [
              Item(icon: Icons.flag_outlined, title: loanState(l, mine: mine)),
              Item(icon: Icons.edit_note, title: byFinance ? 'Entered by finance' : 'Asked by $name', meta: when(l['created'] as int?)),
              if (l['approver_name'] != null) Item(icon: Icons.how_to_reg_outlined, title: status == 5 ? 'Refused by' : 'Approved by', right: '${l['approver_name']}', meta: when(l['approved'] as int?)),
              if (l['accepted'] != null) Item(icon: Icons.fact_check_outlined, tint: Tint.teal, title: 'Terms accepted', meta: when(l['accepted'] as int?)),
              if (l['payer_name'] != null) Item(icon: Icons.payments_outlined, title: 'Paid out by', right: '${l['payer_name']}', meta: '${when(l['paid'] as int?)} · ${payMethod(l['method'])}${l['reference'] != null ? ' · ${l['reference']}' : ''}'),
            ]),
            if (status == 3 || status == 4 || status == 7)
              Group(title: 'The balance', top: 18, children: [
                Item(key: const Key('loan-given'), icon: Icons.payments_outlined, title: 'Paid out', right: _c(s, l['amount'] as int?)),
                Item(key: const Key('loan-taken'), icon: Icons.event_note_outlined, title: 'Taken from pay', right: _c(s, taken)),
                if (repaid > 0) Item(icon: Icons.undo, title: 'Paid back early', right: _c(s, repaid)),
                if (written > 0) Item(icon: Icons.delete_outline, tint: Tint.amber, title: 'Written off', right: _c(s, written)),
                Item(key: const Key('loan-left'), icon: Icons.hourglass_empty, tint: left == 0 ? Tint.teal : Tint.amber, title: mine ? 'Still owed' : 'Still to be paid back', right: _c(s, left), rightTint: left == 0 ? Tint.teal : Tint.amber),
              ]),
            ScheduleView(rows: rows, total: l['amount'] as int, title: status >= 3 ? 'Month by month' : 'The plan, month by month'),
            if (d.events.any((e) => e['kind'] != 1 && e['kind'] != 6))
              Group(title: 'What changed', top: 18, children: [
                for (final e in d.events)
                  if (e['kind'] != 1 && e['kind'] != 6)
                    Item(
                      icon: Icons.history,
                      title: loanEventWords[e['kind']] ?? 'Change',
                      meta: '${e['kind'] == 2 && e['month'] != null ? 'From ${monthName(e['month'] as int)} · ' : e['kind'] == 3 && e['month'] != null ? '${monthName(e['month'] as int)} · ' : ''}${e['reason'] ?? ''}${e['who_name'] != null ? ' · ${e['who_name']}' : ''} · ${when(e['created'] as int?)}',
                      right: e['kind'] == 3 ? null : _c(s, e['amount'] as int?),
                    ),
              ]),
            if (canManage)
              Group(title: 'Manage this loan', top: 18, children: [
                if (a.anywhere('staffloans', 'change')) Item(key: const Key('loan-change'), icon: Icons.edit_outlined, title: 'Change the monthly amount', meta: 'From a month you choose. What was agreed stays in the history.', chevron: true, onTap: () => changeLoan(context, l)),
                if (a.anywhere('staffloans', 'skip')) Item(key: const Key('loan-skip'), icon: Icons.arrow_forward, title: 'Skip a month', meta: 'Nothing is taken that month; the loan runs one month longer.', chevron: true, onTap: () => skipLoan(context, l, rows)),
                if (a.anywhere('staffloans', 'repay')) Item(key: const Key('loan-repay'), icon: Icons.undo, title: 'Record a repayment', meta: 'Money paid back to the school: cash, M-Pesa or bank.', chevron: true, onTap: () => repayLoan(context, l)),
                if (a.anywhere('staffloans', 'takeall')) Item(key: const Key('loan-takeall'), icon: Icons.logout, title: 'Take the rest from the next pay', meta: 'For someone who is leaving. A third of the pay is still left.', chevron: true, onTap: () => takeAllLoan(context, l)),
                if (a.anywhere('staffloans', 'writeoff')) Item(key: const Key('loan-writeoff'), icon: Icons.delete_outline, tint: Tint.red, title: 'Write off what is left', meta: 'Only an owner. It becomes a cost to the school.', danger: true, chevron: true, onTap: () => writeOffLoan(context, l)),
              ]),
          ],
        );
      },
    );
  }
}

/// The agreed terms in rows: the same on the person's page and finance's.
Widget _agreement(SchoolCtx s, Map<String, Object?> l, {required List<PlanRow> rows}) {
  final status = l['status'] as int;
  return Group(title: status == 0 ? 'The request' : 'The terms', top: 18, children: [
    Item(icon: Icons.request_quote_outlined, title: 'Asked for', right: _c(s, l['asked'] as int?)),
    if (l['asked'] != l['amount']) Item(icon: Icons.edit_outlined, tint: Tint.amber, title: 'Agreed', right: _c(s, l['amount'] as int?), meta: 'Finance lowered the amount'),
    Item(key: const Key('terms-monthly'), icon: Icons.event_repeat_outlined, title: 'Each month', right: _c(s, l['monthly'] as int?)),
    Item(key: const Key('terms-months'), icon: Icons.calendar_month_outlined, title: 'Over', right: '${l['months']} ${l['months'] == 1 ? 'month' : 'months'}'),
    Item(key: const Key('terms-first'), icon: Icons.event_outlined, title: 'First month', right: monthName(l['first'] as int)),
    Item(key: const Key('terms-words'), icon: Icons.format_list_bulleted, title: scheduleWords(loanSchedule(l['amount'] as int, l['monthly'] as int, l['first'] as int), (c) => _c(s, c))),
    Item(icon: Icons.notes_outlined, title: 'Why', meta: '${l['reason']}'),
    if (l['note'] != null) Item(icon: Icons.chat_bubble_outline, title: status == 5 ? 'Why it was refused' : 'Finance\'s note', meta: '${l['note']}'),
  ]);
}

// ---------- approving ----------

class LoanApprovePage extends StatefulWidget {
  const LoanApprovePage({super.key, required this.id});
  final String id;
  @override
  State<LoanApprovePage> createState() => _LoanApproveState();
}

class _LoanApproveState extends State<LoanApprovePage> {
  final _amount = TextEditingController();
  final _value = TextEditingController();
  final _note = TextEditingController();
  bool _byMonthly = true;
  int _first = 0;
  bool _ready = false;
  String? _error;
  Map<String, Object?> _l = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    _l = s.db.first('SELECT l.*, u.name AS name FROM staffloans l LEFT JOIN users u ON u.id = l.user WHERE l.id = ?', [bytesOf(widget.id)]) ?? {};
    if (_l.isEmpty) return;
    _amount.text = typedCash(_l['amount'] as int?);
    _value.text = typedCash(_l['monthly'] as int?);
    final now = thisMonth(), f = _l['first'] as int;
    _first = f < now ? now : f;
  }

  @override
  void dispose() {
    _amount.dispose();
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  LoanTerms? get _terms {
    final amount = centsOf(_amount.text.trim());
    if (amount == null || amount < 1) return null;
    final v = _value.text.trim();
    if (_byMonthly) {
      final m = centsOf(v);
      return m == null || m < 1 ? null : loanTerms(amount, monthly: m);
    }
    final n = int.tryParse(v);
    return n == null ? null : loanTerms(amount, months: n);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (_l.isEmpty) return const AreaPage(title: 'Loan', children: [Note('This loan is not here any more.')]);
    final name = (_l['name'] as String?) ?? 'Staff';
    final room = LoanRoom.of(s.db, s.id, _l['user'] as List<int>, except: _l['id'] as List<int>);
    final amount = centsOf(_amount.text.trim());
    final terms = _terms;
    final check = amount == null || amount < 1 ? null : room.check(amount);
    final lines = terms == null ? const <Instalment>[] : loanSchedule(amount!, terms.monthly, _first);
    final blocked = check != null && check.isOver;
    return AreaPage(
      title: 'Approve the loan',
      subtitle: '$name · asked for ${_c(s, _l['asked'] as int?)}',
      action: 'Approve',
      asFab: false,
      onAction: blocked ? null : _send,
      children: [
        const SizedBox(height: 14),
        Note('You may lower the amount or change how it is paid back. If you do, say why. ${name.split(' ').first} then reads the terms and accepts them before any money is paid out.', icon: Icons.fact_check_outlined),
        const SizedBox(height: 16),
        Field(label: 'Amount', child: TextField(key: const Key('approve-amount'), controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Amount', prefix: s.currency), onChanged: (_) => setState(() => _error = null))),
        Field(
          label: 'How it is paid back',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Segments<bool>(items: const [(true, 'A monthly amount'), (false, 'A number of months')], value: _byMonthly, onChanged: (v) => setState(() {
              _byMonthly = v;
              _value.text = v ? typedCash(terms?.monthly ?? _l['monthly'] as int?) : '${terms?.months ?? _l['months']}';
            })),
            const SizedBox(height: 8),
            TextField(key: const Key('approve-value'), controller: _value, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: _byMonthly ? 'Amount each month' : 'Number of months', prefix: _byMonthly ? s.currency : null), onChanged: (_) => setState(() => _error = null)),
          ]),
        ),
        Field(label: 'First month taken from pay', child: DropdownButtonFormField<int>(key: const Key('approve-first'), initialValue: _first, isExpanded: true, decoration: box(hint: ''), items: [for (final m in startMonths(keep: _first)) DropdownMenuItem(value: int.parse(m.$1), child: Text(m.$2))], onChanged: (v) => setState(() => _first = v ?? _first))),
        Field(label: 'Note', hint: 'Needed when the amount or the terms change', child: TextField(key: const Key('approve-note'), controller: _note, maxLength: 300, decoration: box(hint: 'Note'), onChanged: (_) => setState(() => _error = null))),
        if (check != null) _limit(context, s, check, room, name),
        if (terms != null) ...[
          Group(title: 'What $name pays back', top: 6, children: [
            Item(key: const Key('approve-summary'), icon: Icons.event_repeat_outlined, tint: Tint.teal, title: scheduleWords(lines, (c) => _c(s, c)), meta: 'From ${monthName(_first)} to ${monthName(lines.last.month)} · ${_c(s, amount)} in all'),
          ]),
          ScheduleView(rows: _futureRows(lines), total: amount!),
        ],
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Note(_error!, tint: Tint.red, icon: Icons.error_outline)),
      ],
    );
  }

  Widget _limit(BuildContext context, SchoolCtx s, LimitCheck check, LoanRoom room, String name) {
    if (!check.isOver) {
      return Group(title: 'The limit', top: 0, children: [Item(key: const Key('within-limit'), icon: Icons.check_circle_outline, tint: Tint.teal, title: 'Within the limit', meta: '${_c(s, check.after)} of ${_c(s, check.limit)} (${room.basis}) would be outstanding.')]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      overGroup(s, check, room.basis),
      const SizedBox(height: 10),
      Note('This loan cannot be approved: it is above the limit. The school\'s owner can raise the limit in Finance settings, or agree to more for $name. Or lower the amount above.', tint: Tint.red, icon: Icons.block),
      if (s.access.anywhere('loanlimits', 'except'))
        Group(title: '', top: 10, children: [Item(key: const Key('give-exception'), icon: Icons.person_add_alt, title: 'Agree to more for $name', meta: 'An exception, with a reason', chevron: true, onTap: () => exceptLoanLimit(context, user: _l['user'] as List<int>, name: name))]),
    ]);
  }

  Future<void> _send() async {
    final s = School.of(context);
    final amount = centsOf(_amount.text.trim());
    final terms = _terms;
    if (amount == null || amount < 1) return setState(() => _error = 'Type an amount above zero.');
    if (amount > (_l['asked'] as int)) return setState(() => _error = 'The amount can be lowered, not raised. They asked for ${_c(s, _l['asked'] as int?)}.');
    if (terms == null) return setState(() => _error = 'Type how it is paid back: an amount each month, or a number of months (at most $maxLoanMonths).');
    final changed = amount != _l['asked'] || terms.monthly != _l['monthly'] || _first != _l['first'];
    final note = _note.text.trim();
    if (changed && note.isEmpty) return setState(() => _error = 'Say why the amount or the terms were changed.');
    final id = _l['id'] as List<int>;
    s.sync.act(
      'staffloans',
      'approve',
      StaffloansApprove(id: id, amount: amount != _l['amount'] ? Int64(amount) : null, monthly: Int64(terms.monthly), first: _first != _l['first'] ? Int64(_first) : null, note: note.isEmpty ? null : note),
      what: 'Approved the loan for ${_l['name']}',
      local: (l) => upd(l, s.db, 'staffloans', {'id': id, 'status': 1, 'amount': amount, 'monthly': terms.monthly, 'months': terms.months, 'first': _first, 'note': note.isEmpty ? null : note, 'approver': s.meBytes, 'approved': _now(), 'updated': _now()}),
    );
    done('Approved. ${(_l['name'] as String? ?? 'The person').split(' ').first} now reads the terms and accepts them.', offline: !s.sync.online);
    if (mounted) Navigator.of(context).maybePop();
  }
}

// ---------- accepting: the person reads the same terms ----------

class LoanAcceptPage extends StatelessWidget {
  const LoanAcceptPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'staffloans', 'users'},
      query: (db, s) => db.first('SELECT l.*, u.name AS name, ap.name AS approver_name FROM staffloans l LEFT JOIN users u ON u.id = l.user LEFT JOIN users ap ON ap.id = l.approver WHERE l.id = ?', [bytesOf(id)]),
      builder: (context, l) {
        if (l == null) return const AreaPage(title: 'The terms', children: [Note('This loan is not here any more.')]);
        final status = l['status'] as int;
        final lines = loanSchedule(l['amount'] as int, l['monthly'] as int, l['first'] as int);
        final canAccept = status == 1 && hexOf(l['user']) == s.me && s.access.anywhere('staffloans', 'accept');
        return AreaPage(
          title: 'The terms of your loan',
          subtitle: status == 1 ? 'Read them, then accept' : loanState(l, mine: true),
          action: canAccept ? 'Accept the terms' : null,
          asFab: false,
          onAction: () => _accept(context, l),
          tools: [Tip(icon: Icons.print_outlined, label: 'Print', onPressed: () => saveLoanPdf(context, school: s.name, name: (l['name'] as String?) ?? 'Me', loan: l, rows: _futureRows(lines), approver: l['approver_name'] as String?))],
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Note(
                status == 1 ? 'You are agreeing to borrow ${_c(s, l['amount'] as int?)} from ${s.name}. It is taken from your pay, ${scheduleWords(lines, (c) => _c(s, c))}, from ${monthName(l['first'] as int)}. Nothing is paid out until you accept.' : 'These are the terms of your loan.',
                icon: Icons.fact_check_outlined,
              ),
            ),
            _agreement(s, l, rows: _futureRows(lines)),
            ScheduleView(rows: _futureRows(lines), total: l['amount'] as int, title: 'Every month'),
            const Padding(padding: EdgeInsets.only(top: 14), child: Note('Every month\'s pay takes the amount by itself, after any advance, and always leaves at least a third of your pay. If a month\'s pay is too small, less is taken and the loan runs a little longer. Nothing is lost.', tint: Tint.muted)),
          ],
        );
      },
    );
  }

  Future<void> _accept(BuildContext context, Map<String, Object?> l) async {
    final s = School.of(context);
    if (!await confirm(context, title: 'Accept these terms?', body: 'You agree to pay back ${_c(s, l['amount'] as int?)}: ${scheduleWords(loanSchedule(l['amount'] as int, l['monthly'] as int, l['first'] as int), (c) => _c(s, c))}, from ${monthName(l['first'] as int)}. After this the school can pay the loan out.', yes: 'Accept')) return;
    s.sync.act('staffloans', 'accept', StaffloansAccept(id: l['id'] as List<int>), what: 'Accepted the terms of the loan', local: (x) => upd(x, s.db, 'staffloans', {'id': l['id'], 'status': 2, 'accepted': _now(), 'updated': _now()}));
    done('Accepted. The school can pay it out now.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }
}

// ---------- the steps that need a reason ----------

Future<void> refuseLoan(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Refuse the loan', intro: 'They are told, with your reason.', submit: 'Refuse', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('staffloans', 'refuse', StaffloansRefuse(id: l['id'] as List<int>, reason: v.text('reason')!), what: 'Refused the loan', local: (x) => upd(x, s.db, 'staffloans', {'id': l['id'], 'status': 5, 'note': v.text('reason'), 'approver': s.meBytes, 'approved': _now(), 'updated': _now()}));
  });
  if (ok) done('Refused.', offline: !s.sync.online);
}

Future<void> withdrawLoan(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Withdraw this loan?', body: 'Nothing is paid out. You can ask again afterwards.', yes: 'Withdraw', danger: true)) return;
  s.sync.act('staffloans', 'withdraw', StaffloansWithdraw(id: l['id'] as List<int>), what: 'Withdrew the loan request', local: (x) => upd(x, s.db, 'staffloans', {'id': l['id'], 'status': 6, 'updated': _now()}));
  done('Withdrawn.', offline: !s.sync.online);
}

/// Paid by hand: how the school paid and a reference, one expense (the existing way; M-Pesa is a payout).
Future<void> payLoanByHand(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  final guard = ReferenceGuard();
  final expense = newId();
  final ok = await openForm(
    context,
    title: 'Pay out ${_c(s, l['amount'] as int?)}',
    intro: 'Say how the school paid ${l['name'] ?? 'them'}. It is money owed back to the school, taken from each pay.',
    submit: 'Pay out',
    fields: [
      FieldSpec('method', 'How', type: FieldType.select, required: true, value: '2', options: [for (final m in payMethods) ('${m.$1}', m.$2)]),
      const FieldSpec('reference', 'Reference', max: 80),
    ],
    onSubmit: (v) async {
      guard.check(v.text('reference'));
      final method = int.parse(v.text('method') ?? '2');
      s.sync.act('staffloans', 'pay', StaffloansPay(id: l['id'] as List<int>, expense: expense, method: Int64(method), reference: v.text('reference')), what: 'Paid out the loan for ${l['name']}', local: (x) => upd(x, s.db, 'staffloans', {'id': l['id'], 'status': 3, 'payer': s.meBytes, 'paid': _now(), 'method': method, 'reference': v.text('reference'), 'expense': expense, 'left': l['amount'], 'updated': _now()}));
    },
  );
  if (ok) done('Paid out.', offline: !s.sync.online);
}

Future<void> changeLoan(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Change the monthly amount', intro: '${_c(s, l['left'] as int?)} is left to pay back. From the month you choose, this amount is taken. What was agreed stays in the history.', submit: 'Change', fields: [
    FieldSpec('monthly', 'New amount each month', type: FieldType.money, required: true, value: typedCash(l['monthly'] as int?)),
    FieldSpec('from', 'From', type: FieldType.select, required: true, value: '${addMonth(thisMonth(), 1)}', options: startMonths()),
    const FieldSpec('reason', 'Why', required: true, max: 300),
  ], onSubmit: (v) async {
    final m = centsOf(v.text('monthly'));
    if (m == null || m < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    s.sync.act('staffloans', 'change', StaffloansChange(id: l['id'] as List<int>, monthly: Int64(m), from: Int64(int.parse(v.text('from')!)), reason: v.text('reason')!), what: 'Changed the monthly amount of a loan');
  });
  if (ok) done('Changed. The runs from that month take the new amount.', offline: !s.sync.online);
}

Future<void> skipLoan(BuildContext context, Map<String, Object?> l, List<PlanRow> rows) async {
  final s = School.of(context);
  final months = [for (final r in rows) if (r.state == 'To come' && r.month >= thisMonth()) r.month];
  if (months.isEmpty) {
    await inform(context, title: 'No month to skip', body: 'Every month is already taken, or skipped.');
    return;
  }
  if (!context.mounted) return;
  final ok = await openForm(context, title: 'Skip a month', intro: 'Nothing is taken from the pay of that month, and the loan runs one month longer.', submit: 'Skip', fields: [
    FieldSpec('month', 'Which month', type: FieldType.select, required: true, value: '${months.first}', options: [for (final m in months.take(24)) ('$m', monthName(m))]),
    const FieldSpec('reason', 'Why', required: true, max: 300),
  ], onSubmit: (v) async {
    s.sync.act('staffloans', 'skip', StaffloansSkip(id: l['id'] as List<int>, month: Int64(int.parse(v.text('month')!)), reason: v.text('reason')!), what: 'Skipped a month of a loan');
  });
  if (ok) done('Skipped.', offline: !s.sync.online);
}

Future<void> repayLoan(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  final left = l['left'] as int;
  final ok = await openForm(context, title: 'Record a repayment', intro: 'Money paid back to the school before the pay takes it. ${_c(s, left)} is left to pay back.', submit: 'Record', fields: [
    const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
    FieldSpec('how', 'How', type: FieldType.select, required: true, value: '0', options: [for (final w in repayWays) ('${w.$1}', w.$2)]),
    const FieldSpec('reference', 'Reference', max: 40),
  ], onSubmit: (v) async {
    final a = centsOf(v.text('amount'));
    if (a == null || a < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    if (a > left) throw ApiError(0, 'more_than_left', 'Only ${_c(s, left)} is left of this loan.');
    s.sync.act('staffloans', 'repay', StaffloansRepay(id: l['id'] as List<int>, amount: Int64(a), how: Int64(int.parse(v.text('how') ?? '0')), reference: v.text('reference')), what: 'Recorded a repayment of a loan');
  });
  if (ok) done('Recorded.', offline: !s.sync.online);
}

Future<void> takeAllLoan(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Take the rest from the next pay', intro: '${_c(s, l['left'] as int?)} is taken from the pay of the month you choose, as far as it can be without leaving less than a third of the pay. What does not fit waits for the next month.', submit: 'Take it', danger: true, fields: [
    FieldSpec('from', 'From the pay of', type: FieldType.select, required: true, value: '${thisMonth()}', options: startMonths()),
    const FieldSpec('reason', 'Why', required: true, max: 280, placeholder: 'For example: leaving the school'),
  ], onSubmit: (v) async {
    s.sync.act('staffloans', 'takeall', StaffloansTakeall(id: l['id'] as List<int>, from: Int64(int.parse(v.text('from')!)), reason: v.text('reason')!), what: 'Took the rest of a loan from the next pay');
  });
  if (ok) done('Done. The next runs take the rest.', offline: !s.sync.online);
}

Future<void> writeOffLoan(BuildContext context, Map<String, Object?> l) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Write off the loan', intro: '${_c(s, l['left'] as int?)} will not be paid back. It becomes a cost to the school and cannot be undone. Only an owner can do this.', submit: 'Write off', danger: true, fields: const [FieldSpec('reason', 'Why', required: true, max: 300)], onSubmit: (v) async {
    s.sync.act('staffloans', 'writeoff', StaffloansWriteoff(id: l['id'] as List<int>, reason: v.text('reason')!), what: 'Wrote off a loan');
  });
  if (ok) done('Written off.', offline: !s.sync.online);
}

// ---------- the loan limit ----------

/// An exception for one person: the most they may have outstanding in loans, with a reason (owners only).
Future<void> exceptLoanLimit(BuildContext context, {List<int>? user, String? name}) async {
  final s = School.of(context);
  List<int>? who = user;
  var whoName = name;
  if (who == null) {
    final people = [for (final p in staffPay(s.db)) if (p.basic != null) p];
    if (people.isEmpty) {
      await inform(context, title: 'Nobody to choose', body: 'An exception is for a person on the staff whose pay is set.');
      return;
    }
    if (!context.mounted) return;
    final pick = await openSheet<StaffPay>(context, title: 'Agree to more for', builder: (c) => Column(children: [
      for (final p in people) ListTile(key: ValueKey('exception-for-${p.id}'), contentPadding: const EdgeInsets.symmetric(horizontal: 4), title: Text(p.name, style: Ex.text(size: 15, weight: FontWeight.w600)), subtitle: Text('${p.title} · ${s.cash(p.basic)} a month', style: Ex.text(size: 13, color: kMuted)), onTap: () => Navigator.of(c).pop(p)),
    ]));
    if (pick == null || !context.mounted) return;
    who = pick.user;
    whoName = pick.name;
  }
  final room = LoanRoom.of(s.db, s.id, who);
  if (!context.mounted) return;
  final id = newId();
  final u = who;
  final ok = await openForm(context, title: 'Agree to more for $whoName', intro: 'The most $whoName may have outstanding in loans at one time. Now it is ${_c(s, room.limit)} (${room.basis}). The reason is kept in the history.', submit: 'Save', fields: [
    FieldSpec('amount', 'The most in loans at one time', type: FieldType.money, required: true, value: typedCash(room.limit)),
    const FieldSpec('reason', 'Why', required: true, max: 300),
  ], onSubmit: (v) async {
    final a = centsOf(v.text('amount'));
    if (a == null || a < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
    s.sync.act('loanlimits', 'except', LoanlimitsExcept(id: id, user: u, amount: Int64(a), reason: v.text('reason')!), what: 'Agreed to more in loans for $whoName', local: (l) => l.put('loanlimits', {'id': id, 'user': u, 'amount': a, 'reason': v.text('reason'), 'staff': s.meBytes, 'created': _now(), 'updated': _now()}));
  });
  if (ok) done('Saved. $whoName may now have more in loans.', offline: !s.sync.online);
}

Future<void> removeLoanException(BuildContext context, Map<String, Object?> ex, String name) async {
  final s = School.of(context);
  if (!await confirm(context, title: 'Take the exception away?', body: '$name goes back to the school\'s limit. Loans already agreed stay.', yes: 'Take away', danger: true)) return;
  s.sync.act('loanlimits', 'unexcept', LoanlimitsUnexcept(id: ex['id'] as List<int>), what: 'Took away an exception for $name', local: (l) => l.remove('loanlimits', {'id': ex['id']}));
  done('Taken away.', offline: !s.sync.online);
}

Future<void> setLoanMonths(BuildContext context, int now) async {
  final s = School.of(context);
  final ok = await openForm(context, title: 'Loan limit', intro: 'The most a person may have outstanding in loans, in months of their basic pay. A loan above it cannot be approved until you raise it, or agree to more for that person.', submit: 'Save', fields: [
    FieldSpec('months', 'Months of basic pay', type: FieldType.number, required: true, value: '$now'),
  ], onSubmit: (v) async {
    final m = int.tryParse(v.text('months') ?? '');
    if (m == null || m < 1 || m > 24) throw ApiError(0, 'months_invalid', 'Months are from 1 to 24.');
    s.sync.act('loanlimits', 'set', LoanlimitsSet(months: Int64(m)), what: 'Set the loan limit to $m months of pay', local: (l) => l.put('loanlimits', {'id': bytesOf(s.id), 'months': m, 'staff': s.meBytes, 'created': _now(), 'updated': _now()}));
  });
  if (ok) done('Loan limit saved.', offline: !s.sync.online);
}

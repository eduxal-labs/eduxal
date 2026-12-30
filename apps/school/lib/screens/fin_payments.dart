// Finance > Payments: record one or many (cash, M-Pesa, bank deposit, cheque, card, other, with the reference and the account it went into), the
// list of every payment, those waiting for someone else to confirm, money that came without a known student, and refunds. The app RECORDS what was
// paid and what is paid back; it sends no money (the M-Pesa prompt to a guardian is the one thing that asks a phone, and it is elsewhere).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/selection.dart';
import '../ui/scope.dart';
import 'fin_forms.dart';
import 'finance.dart' show monthName;
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_receipts.dart';
import 'office_b_common.dart';
import 'office_b_fees.dart' show openApply, openInvoices, settleLocal;

const _day = 86400000;
int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ _day) * _day;

/// What a student has in credit: money paid and not yet used on an invoice, less refunds that are approved or paid (the same sum the school makes).
int creditOf(Db db, Object? student) {
  int sum(String sql) => (db.value(sql, [student]) as int?) ?? 0;
  final paid = sum('SELECT sum(amount) FROM payments WHERE student = ? AND status IN (0, 1)');
  final used = sum('SELECT sum(s.amount) FROM settlements s JOIN payments p ON p.id = s.payment WHERE p.student = ? AND p.status IN (0, 1)');
  final back = sum('SELECT sum(amount) FROM refunds WHERE student = ? AND status IN (1, 2)');
  return paid - used - back;
}

bool _verifies(Db db) => (db.value('SELECT verify FROM finrules LIMIT 1') as int?) == 1;

class FinPayments extends StatelessWidget {
  const FinPayments({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    return SchoolWatch<(int, int, int)>(
      tables: const {'payments', 'unmatched', 'refunds'},
      query: (db, s) => ((db.value('SELECT count(*) FROM payments WHERE status = 3') as int?) ?? 0, (db.value('SELECT count(*) FROM unmatched WHERE status = 0') as int?) ?? 0, (db.value('SELECT count(*) FROM refunds WHERE status IN (0, 1)') as int?) ?? 0),
      builder: (context, n) {
        final (pending, unmatched, refunds) = n;
        return Subs(
          start: start,
          items: [
            ('list', 'List'),
            if (a.anywhere('payments', 'confirm') || pending > 0) ('pending', pending > 0 ? 'Pending · $pending' : 'Pending'),
            if (a.anywhere('unmatched', 'list')) ('unmatched', unmatched > 0 ? 'Unmatched · $unmatched' : 'Unmatched'),
            if (a.anywhere('refunds', 'list')) ('refunds', refunds > 0 ? 'Refunds · $refunds' : 'Refunds'),
          ],
          top: (context, key) => ActionBar(actions: [
            if (key == 'list') ...[
              ('Record a payment', Icons.add, a.anywhere('payments', 'take') || a.anywhere('payments', 'cash') ? () => openTake(context) : null, true),
              ('Record several', LucideIcons.listPlus, a.anywhere('payments', 'many') ? () => openMany(context) : null, false),
            ],
            if (key == 'unmatched') ('Record money received', Icons.add, a.anywhere('unmatched', 'add') ? () => openUnmatched(context) : null, true),
            if (key == 'refunds') ('Ask for a refund', Icons.add, a.anywhere('refunds', 'ask') ? () => openRefundAsk(context) : null, true),
          ]),
          build: (context, key) => switch (key) {
            'pending' => const PendingPayments(),
            'unmatched' => const UnmatchedList(),
            'refunds' => const RefundsList(),
            _ => const PaymentsList(),
          },
        );
      },
    );
  }
}

// ---- recording ----

/// The words under the form: what it will do.
String _howWords(Db db, bool wait) => wait ? 'A bank deposit or cheque waits for someone else to confirm it before it counts.' : 'It goes on the oldest invoice the student owes; what is left over stays as credit.';

/// Record one payment, any way of paying. Asks in words before it is recorded.
Future<void> openTake(BuildContext context, {String? student}) async {
  final s = School.of(context);
  final wait = _verifies(s.db);
  var method = '0';
  final ok = await openForm(
    context,
    title: 'Record a payment',
    intro: 'This only records money the school has received. ${_howWords(s.db, wait)}',
    submit: 'Record',
    fields: [
      studentField('student', value: student),
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      FieldSpec('method', 'How it was paid', type: FieldType.select, required: true, value: method, options: methodOptions()),
      FieldSpec('account', 'Into which account', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', hint: 'Needed for a bank deposit or a cheque: the slip or cheque number', max: 80),
      const FieldSpec('payer', 'Paid by', hint: 'Name or phone, for the receipt', max: 80),
      FieldSpec('paid', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount'));
      method = v.text('method') ?? '0';
      final m = int.parse(method), ref = v.text('reference');
      if ((m == 2 || m == 3) && ref == null) throw ApiError(0, 'bad_args', 'A bank deposit or a cheque needs its reference.');
      final st = bytesOf(v.text('student')!), name = s.db.first('SELECT name FROM students WHERE id = ?', [st])?['name'] ?? 'the student';
      if (!await sure(context, title: 'Record ${s.cash(amount)}?', body: 'Record ${s.cash(amount)} (${amountInWordsShort(amount, s.currency)}) paid by ${methodNames[m].toLowerCase()} for $name.', yes: 'Record')) throw ApiError(0, 'cancelled', 'Not recorded.');
      recordTake(s, student: st, name: '$name', amount: amount, method: m, reference: ref, payer: v.text('payer'), paid: v.ms('paid') ?? _midnight(_now()), account: v.text('account'));
    },
  );
  if (ok) done('Payment recorded. The receipt number comes from the school.', offline: !s.sync.online);
}

/// "twelve thousand shillings" in short, for the questions: the full words are on the receipt.
String amountInWordsShort(int cents, String currency) => '${plain(cents)} $currency';
String plain(int cents) => plainMoney(cents);

/// Sends one payment and shows it at once (offline too): it waits for its receipt number from the school.
void recordTake(SchoolCtx s, {required List<int> student, required String name, required int amount, required int method, String? reference, String? payer, required int paid, String? account}) {
  final id = newId(), wait = _verifies(s.db) && (method == 2 || method == 3);
  final inv = wait ? null : openInvoices(s.db, student).firstOrNull;
  final acc = account == null || account.isEmpty ? null : bytesOf(account);
  s.sync.act(
    'payments',
    'take',
    PaymentsTake(id: id, student: student, amount: Int64(amount), payer: payer, paid: Int64(paid), invoice: inv?.id as List<int>?, method: Int64(method), reference: reference, account: acc),
    what: 'Recorded ${s.cash(amount)} ${methodNames[method].toLowerCase()} for $name',
    local: (l) {
      l.put('payments', {'id': id, 'student': student, 'amount': amount, 'method': method, 'reference': reference, 'payer': payer, 'paid': paid, 'staff': s.meBytes, 'status': wait ? 3 : (inv == null || amount > inv.balance ? 1 : 0), 'created': _now(), 'account': acc});
      if (inv != null) settleLocal(l, s.db, inv, id, amount);
    },
  );
}

/// Record several payments of one kind (a list from the bank, the day's cash) in one go.
Future<void> openMany(BuildContext context) async {
  final s = School.of(context);
  await go(context, ManyPage(db: s.db));
}

class ManyPage extends StatefulWidget {
  const ManyPage({super.key, required this.db});
  final Db db;
  @override
  State<ManyPage> createState() => _ManyPageState();
}

class _Line {
  StudentHit? student;
  final amount = TextEditingController();
  final reference = TextEditingController();
}

class _ManyPageState extends State<ManyPage> {
  String _method = '0';
  String _account = '';
  int _paid = _midnight(_now());
  final _lines = [_Line(), _Line(), _Line()];

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final needRef = _method == '2' || _method == '3';
    final ready = [for (final l in _lines) if (l.student != null && (centsFrom(l.amount.text) ?? 0) > 0 && (!needRef || l.reference.text.trim().isNotEmpty)) l];
    final total = ready.fold<int>(0, (t, l) => t + (centsFrom(l.amount.text) ?? 0));
    return Scaffold(
      appBar: AppBar(leadingWidth: 68, leading: const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())), title: Text('Record several payments', style: Ex.heading(size: 17))),
      body: SectionPage(children: [
        const Explain('One way of paying, one account and one date for all of them. Each line is a student and what they paid.'),
        Field(label: 'How it was paid', child: Wrap(spacing: 8, runSpacing: 8, children: [for (final (v, w) in methodOptions()) Toggle(w, on: _method == v, onTap: () => setState(() => _method = v))])),
        Field(
          label: 'Into which account',
          child: DropdownButtonFormField<String>(
            initialValue: _account,
            decoration: box(),
            items: [for (final (v, w) in accountOptions(s.db)) DropdownMenuItem(value: v, child: Text(w))],
            onChanged: (v) => setState(() => _account = v ?? ''),
          ),
        ),
        Field(
          label: 'Date',
          child: OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(dayText(_paid)),
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: DateTime.fromMillisecondsSinceEpoch(_paid, isUtc: true), firstDate: DateTime(2000), lastDate: DateTime.now());
              if (d != null) setState(() => _paid = dayOfMs(d));
            },
          ),
        ),
        for (var i = 0; i < _lines.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kCardBorder)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PickField(
                value: _lines[i].student == null ? null : '${_lines[i].student!.name} · ${_lines[i].student!.line}',
                placeholder: 'Student ${i + 1}',
                icon: Icons.search,
                onTap: () async {
                  final h = await pickStudent(context);
                  if (h != null) setState(() => _lines[i].student = h);
                },
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: _lines[i].amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(prefix: s.currency, hint: 'Amount'), onChanged: (_) => setState(() {}))),
                if (needRef) ...[const SizedBox(width: 8), Expanded(child: TextField(controller: _lines[i].reference, decoration: box(hint: 'Reference'), onChanged: (_) => setState(() {})))],
              ]),
            ]),
          ),
        Row(children: [
          OutlinedButton.icon(onPressed: () => setState(() => _lines.add(_Line())), icon: const Icon(Icons.add, size: 18), label: const Text('Another line'), style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44))),
          const Spacer(),
          Text('${ready.length} of ${_lines.length} ready · ${s.cash(total)}', style: Ex.text(size: 13, color: kMuted)),
        ]),
        SheetButtons(
          primary: 'Record ${ready.length} payments',
          onPrimary: ready.isEmpty
              ? null
              : () async {
                  final m = int.parse(_method);
                  if (!await sure(context, title: 'Record ${ready.length} payments?', body: 'Record ${s.cash(total)} paid by ${methodNames[m].toLowerCase()}: ${ready.take(3).map((l) => '${l.student!.name} ${s.cash(centsFrom(l.amount.text))}').join(', ')}${ready.length > 3 ? ' and ${ready.length - 3} more' : ''}.', yes: 'Record')) return;
                  final entries = [for (final l in ready) PaymentsMany_EntriesItem(id: newId(), student: bytesOf(l.student!.id), amount: Int64(centsFrom(l.amount.text)!), reference: l.reference.text.trim().isEmpty ? null : l.reference.text.trim())];
                  final acc = _account.isEmpty ? null : bytesOf(_account);
                  final wait = _verifies(s.db) && (m == 2 || m == 3);
                  s.sync.act(
                    'payments',
                    'many',
                    PaymentsMany(method: Int64(m), account: acc, paid: Int64(_paid), entries: entries),
                    what: 'Recorded ${ready.length} payments, ${s.cash(total)}',
                    local: (l) {
                      for (final e in entries) {
                        l.put('payments', {'id': e.id, 'student': e.student, 'amount': e.amount.toInt(), 'method': m, 'reference': e.hasReference() ? e.reference : null, 'paid': _paid, 'staff': s.meBytes, 'status': wait ? 3 : 1, 'created': _now(), 'account': acc});
                      }
                    },
                  );
                  if (context.mounted) Navigator.of(context).pop();
                  done('${ready.length} payments recorded.', offline: !s.sync.online);
                },
        ),
      ]),
    );
  }
}

// ---- the list ----

String _state(Map<String, Object?> p) => switch (p['status']) { 3 => 'waiting to be confirmed', 2 => 'reversed', 1 => 'credit held', _ => 'on invoices' };

class PaymentsList extends StatelessWidget {
  const PaymentsList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'payments', 'students', 'settlements', 'bankaccts'},
      query: (db, s) => db.select('SELECT p.*, st.name AS sname, st.number AS snumber, a.name AS aname FROM payments p LEFT JOIN students st ON st.id = p.student LEFT JOIN bankaccts a ON a.id = p.account ORDER BY coalesce(p.booked, p.paid) DESC, p.created DESC LIMIT 3000'),
      builder: (context, rows) {
        final months = {for (final p in rows) monthOfMs(p['paid'] as int?)}.toList()..sort((a, b) => b.compareTo(a));
        return FinList(
          id: 'fin-payments',
          what: 'payments',
          rows: rows,
          hint: 'Student, reference or receipt',
          text: (p) => '${p['sname']} ${p['snumber']} ${p['reference'] ?? ''} ${p['payer'] ?? ''} ${p['receipt'] ?? ''}',
          specs: [
            FilterSpec('method', 'How', [for (final (v, w) in methodOptions()) (v, w)]),
            const FilterSpec('state', 'State', [('kept', 'Counted'), ('pending', 'Waiting'), ('reversed', 'Reversed')]),
            FilterSpec('month', 'Month', [for (final m in months) ('$m', monthName(m))]),
          ],
          match: (p, f) => (f['method'] == null || '${p['method']}' == f['method']) && (f['month'] == null || '${monthOfMs(p['paid'] as int?)}' == f['month']) && (f['state'] == null || (f['state'] == 'pending' ? p['status'] == 3 : f['state'] == 'reversed' ? p['status'] == 2 : p['status'] == 0 || p['status'] == 1)),
          empty: EmptyPage(icon: Icons.payments_outlined, title: 'No payments yet', body: 'Record the money the school receives. Each payment gets a numbered receipt.', addIcon: s.access.anywhere('payments', 'take') ? Icons.add : null, addLabel: s.access.anywhere('payments', 'take') ? 'Record a payment' : null, onAdd: s.access.anywhere('payments', 'take') ? () => openTake(context) : null),
          item: (context, p) => Item(
            icon: p['status'] == 2 ? Icons.undo : p['status'] == 3 ? Icons.hourglass_empty : Icons.payments_outlined,
            tint: p['status'] == 2 ? Tint.muted : p['status'] == 3 ? Tint.amber : Tint.teal,
            title: '${p['sname'] ?? 'Unknown'} · ${s.cash(p['amount'] as int?)}',
            meta: '${methodNames[((p['method'] as int?) ?? 0).clamp(0, 5)]}${(p['reference'] as String?)?.isNotEmpty == true ? ' · ${p['reference']}' : ''} · ${when(p['paid'] as int?)} · ${_state(p)}',
            right: p['receipt'] != null ? '#${p['receipt']}' : (p['status'] == 2 ? '' : 'waiting'),
            waiting: p['staff'] != null && p['receipt'] == null && p['status'] != 2 && p['status'] != 3 && p['created'] == p['created'] && (p['created'] as int? ?? 0) > _now() - 600000,
            onTap: () => openPayment(context, hexOf(p['id'])),
          ),
        );
      },
    );
  }
}

/// Waits for someone other than the person who recorded it to confirm a bank deposit or a cheque.
class PendingPayments extends StatelessWidget {
  const PendingPayments({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'payments', 'students'},
      query: (db, s) => db.select('SELECT p.*, st.name AS sname, st.number AS snumber FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.status = 3 ORDER BY p.paid'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('A bank deposit or a cheque counts only when someone other than the person who recorded it confirms the money is in the account. The school can turn this on in Settings.'),
        FinList(
          id: 'fin-pending',
          what: 'payments',
          rows: rows,
          text: (p) => '${p['sname']} ${p['reference'] ?? ''}',
          empty: const EmptyPage(icon: Icons.check_circle_outline, title: 'Nothing waits', body: 'Bank deposits and cheques that wait to be confirmed show here.'),
          actions: [
            BulkAction<Row_>(
              icon: Icons.check,
              label: 'Confirm',
              done: 'confirmed',
              reason: (p) => !s.access.anywhere('payments', 'confirm') ? 'you may not confirm payments' : (p['staff'] != null && hexOf(p['staff']) == s.access.me ? 'you recorded it yourself' : null),
              total: (rows) => s.cash(rows.fold<int>(0, (t, p) => t + ((p['amount'] as int?) ?? 0))),
              ask: BulkAsk<Row_>(title: 'Confirm these payments?', yes: 'Confirm', names: (p) => '${p['sname']} ${s.cash(p['amount'] as int?)}'),
              run: (p) async {
                s.sync.act('payments', 'confirm', PaymentsConfirm(id: p['id'] as List<int>), what: 'Confirmed ${s.cash(p['amount'] as int?)} for ${p['sname']}', local: (l) => l.put('payments', {...p, 'status': 1, 'confirmer': s.meBytes, 'confirmed': _now()}));
                return null;
              },
            ),
          ],
          item: (context, p) => Item(
            icon: Icons.hourglass_empty,
            tint: Tint.amber,
            title: '${p['sname'] ?? ''} · ${s.cash(p['amount'] as int?)}',
            meta: '${methodNames[((p['method'] as int?) ?? 2).clamp(0, 5)]} · ${p['reference'] ?? ''} · ${when(p['paid'] as int?)}',
            tag: p['staff'] == null ? null : 'by ${userName(s.db, p['staff'])}',
            onTap: () => openPayment(context, hexOf(p['id'])),
          ),
        ),
      ]),
    );
  }
}

// ---- one payment ----

/// One payment: details, its receipt, and what may be done with it: confirm, apply credit, move to another student, reverse (with a reason).
Future<void> openPayment(BuildContext context, String payment) {
  final s = School.of(context);
  final p = s.db.first('SELECT p.*, st.name AS sname, a.name AS aname FROM payments p LEFT JOIN students st ON st.id = p.student LEFT JOIN bankaccts a ON a.id = p.account WHERE p.id = ?', [bytesOf(payment)]);
  if (p == null) return Future.value();
  final status = p['status'];
  final canApply = status == 1 && openInvoices(s.db, p['student']).isNotEmpty && s.access.anywhere('payments', 'apply');
  final canReverse = status != 2 && s.access.anywhere('payments', 'reverse');
  final canConfirm = status == 3 && s.access.anywhere('payments', 'confirm') && !(p['staff'] != null && hexOf(p['staff']) == s.access.me);
  final canMove = status != 2 && s.access.anywhere('payments', 'move');
  return sheet<void>(
    context,
    title: '${s.cash(p['amount'] as int?)} · ${methodNames[((p['method'] as int?) ?? 0).clamp(0, 5)]}',
    builder: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Line('For', (p['sname'] as String?) ?? ''),
      Line('Receipt', p['receipt'] != null ? 'No. ${p['receipt']}' : (status == 3 ? 'After it is confirmed' : 'Waiting for the school\'s number')),
      if ((p['reference'] as String?)?.isNotEmpty == true) Line('Reference', '${p['reference']}'),
      if ((p['payer'] as String?)?.isNotEmpty == true) Line('Paid by', '${p['payer']}'),
      if (p['aname'] != null) Line('Into', '${p['aname']}'),
      Line('Received', when(p['paid'] as int?)),
      if (p['staff'] != null) Line('Recorded by', userName(s.db, p['staff'])),
      if (p['confirmer'] != null) Line('Confirmed by', '${userName(s.db, p['confirmer'])}, ${when(p['confirmed'] as int?)}'),
      if (p['sponsor'] != null) Line('Sponsor', '${s.db.first('SELECT name FROM sponsors WHERE id = ?', [p['sponsor']])?['name'] ?? ''}'),
      if ((p['why'] as String?)?.isNotEmpty == true && status != 2) Line('Note', '${p['why']}'),
      Line('State', _state(p)),
      if (status == 2) Line('Reversed', '${p['why'] ?? ''}${p['reverser'] != null ? ' · ${userName(s.db, p['reverser'])}' : ''}${p['reversed'] != null ? ', ${when(p['reversed'] as int?)}' : ''}'),
      if (s.access.anywhere('payments', 'receipt') && status != 3)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.receipt_long_outlined, size: 18),
            label: const Text('Receipt'),
            onPressed: () {
              Navigator.of(c).pop();
              openReceipt(context, payment);
            },
          ),
        ),
      if (canConfirm)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Confirm it is in the account'),
            onPressed: () async {
              if (!await sure(c, title: 'Confirm ${s.cash(p['amount'] as int?)}?', body: '${p['sname']}\'s ${methodNames[((p['method'] as int?) ?? 2).clamp(0, 5)].toLowerCase()} of ${s.cash(p['amount'] as int?)} is in the account. It then counts and gets its receipt.', yes: 'Confirm')) return;
              s.sync.act('payments', 'confirm', PaymentsConfirm(id: p['id'] as List<int>), what: 'Confirmed ${s.cash(p['amount'] as int?)} for ${p['sname']}', local: (l) => l.put('payments', {...p, 'status': 1, 'confirmer': s.meBytes, 'confirmed': _now()}));
              if (c.mounted) Navigator.of(c).pop();
              done('Confirmed.', offline: !s.sync.online);
            },
          ),
        ),
      if (canApply) SheetButtons(primary: 'Apply to an invoice', onPrimary: () { Navigator.of(c).pop(); openApply(context, payment); }),
      if (canMove)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(LucideIcons.arrowRightLeft, size: 18),
            label: const Text('Put on another student'),
            onPressed: () {
              Navigator.of(c).pop();
              movePayment(context, p);
            },
          ),
        ),
      if (canReverse)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: Ex.redInk),
            icon: const Icon(Icons.undo, size: 18),
            label: Text((p['method'] == 3) ? 'Cheque bounced: reverse' : 'Reverse'),
            onPressed: () async {
              final nav = Navigator.of(c);
              if (await reversePayment(c, p)) nav.pop();
            },
          ),
        ),
    ]),
  );
}

/// A payment taken by mistake, or a cheque that bounced: it is reversed with a reason, and the row stays.
Future<bool> reversePayment(BuildContext context, Map<String, Object?> p) async {
  final s = School.of(context);
  final who = (p['sname'] as String?) ?? 'the student';
  final cheque = p['method'] == 3;
  return openForm(
    context,
    title: 'Reverse ${s.cash(p['amount'] as int?)}?',
    intro: 'It is taken off $who and the invoices it paid owe it again. The payment stays in the books, marked reversed, with your name, the time and the reason. Use this for a payment recorded by mistake or a bounced cheque.',
    submit: 'Reverse',
    danger: true,
    fields: [FieldSpec('reason', 'Why', required: true, max: 300, value: cheque ? 'Cheque bounced' : null)],
    onSubmit: (v) async {
      s.sync.act(
        'payments',
        'reverse',
        PaymentsReverse(id: p['id'] as List<int>, reason: v.text('reason')),
        what: 'Reversed ${s.cash(p['amount'] as int?)} from $who',
        local: (l) {
          upd(l, s.db, 'payments', {'id': p['id'], 'status': 2, 'why': v.text('reason'), 'reverser': s.meBytes, 'reversed': _now()});
          for (final st in s.db.select('SELECT invoice, amount FROM settlements WHERE payment = ?', [p['id']])) {
            final inv = s.db.first('SELECT settled FROM invoices WHERE id = ?', [st['invoice']]);
            l.remove('settlements', {'payment': p['id'], 'invoice': st['invoice']});
            final left = (((inv?['settled'] as int?) ?? 0) - ((st['amount'] as int?) ?? 0)).clamp(0, 1 << 62);
            upd(l, s.db, 'invoices', {'id': st['invoice'], 'status': left > 0 ? 1 : 0, 'settled': left});
          }
        },
      );
    },
  ).then((ok) {
    if (ok) done('Payment reversed.', offline: !s.sync.online);
    return ok;
  });
}

/// A payment put on the wrong student: the first is reversed and a new one is made for the right student, both with the reason.
Future<void> movePayment(BuildContext context, Map<String, Object?> p) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Put on another student',
    intro: 'The payment of ${s.cash(p['amount'] as int?)} for ${p['sname']} is reversed and a new payment is made for the student you choose, with the same amount, day and way of paying. Both stay in the books with your reason.',
    submit: 'Move',
    danger: true,
    fields: [studentField('student', label: 'The right student'), const FieldSpec('reason', 'Why', required: true, max: 300)],
    onSubmit: (v) async {
      final to = bytesOf(v.text('student')!), name = s.db.first('SELECT name FROM students WHERE id = ?', [to])?['name'];
      if (listEquals(to, p['student'] as List<int>)) throw ApiError(0, 'bad_args', 'That is the student it is on already.');
      if (!await sure(context, title: 'Move ${s.cash(p['amount'] as int?)}?', body: 'Take ${s.cash(p['amount'] as int?)} off ${p['sname']} and put it on $name.', yes: 'Move', danger: true)) throw ApiError(0, 'cancelled', 'Not moved.');
      s.sync.act('payments', 'move', PaymentsMove(id: p['id'] as List<int>, to: newId(), student: to, reason: v.text('reason')!), what: 'Moved ${s.cash(p['amount'] as int?)} from ${p['sname']} to $name');
    },
  );
  if (ok) done('Moved.', offline: !s.sync.online);
}

bool listEquals(List<int> a, List<int> b) => a.length == b.length && Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

// ---- money that came without a known student ----

Future<void> openUnmatched(BuildContext context) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Money received',
    intro: 'Money that came without a known student waits here until someone gives it to a student. It is in the school\'s account already.',
    submit: 'Record',
    fields: [
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      FieldSpec('method', 'How it came', type: FieldType.select, required: true, value: '1', options: methodOptions()),
      FieldSpec('account', 'Into which account', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', hint: 'The M-Pesa code, the slip or the cheque number', max: 80),
      const FieldSpec('payer', 'Sent by', max: 80),
      FieldSpec('paid', 'Date', type: FieldType.date, required: true, value: _midnight(_now())),
      const FieldSpec('note', 'Note', max: 300),
    ],
    onSubmit: (v) async {
      final amount = needCents(v.text('amount')), id = newId(), acc = v.text('account') == null ? null : bytesOf(v.text('account')!);
      s.sync.act(
        'unmatched',
        'add',
        UnmatchedAdd(id: id, amount: Int64(amount), method: Int64(int.parse(v.text('method') ?? '1')), reference: v.text('reference'), payer: v.text('payer'), paid: Int64(v.ms('paid') ?? _now()), account: acc, note: v.text('note')),
        what: 'Recorded ${s.cash(amount)} that came without a student',
        local: (l) => l.put('unmatched', {'id': id, 'amount': amount, 'method': int.parse(v.text('method') ?? '1'), 'reference': v.text('reference'), 'payer': v.text('payer'), 'paid': v.ms('paid') ?? _now(), 'account': acc, 'note': v.text('note'), 'status': 0, 'staff': s.meBytes, 'created': _now()}),
      );
    },
  );
  if (ok) done('Recorded. It waits for a student.', offline: !s.sync.online);
}

class UnmatchedList extends StatelessWidget {
  const UnmatchedList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'unmatched', 'students'},
      query: (db, s) => db.select('SELECT u.*, st.name AS sname FROM unmatched u LEFT JOIN payments p ON p.id = u.payment LEFT JOIN students st ON st.id = p.student ORDER BY u.status, u.paid DESC LIMIT 1000'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Money that came without a known student (a paybill payment with a wrong account number, a deposit with no name). It stays here until it is given to a student, or returned.'),
        FinList(
          id: 'fin-unmatched',
          what: 'amounts',
          rows: rows,
          text: (u) => '${u['reference'] ?? ''} ${u['payer'] ?? ''} ${u['note'] ?? ''} ${u['sname'] ?? ''}',
          specs: const [FilterSpec('state', 'State', [('0', 'Waiting'), ('1', 'Given to a student'), ('2', 'Returned')])],
          match: (u, f) => f['state'] == null || '${u['status']}' == f['state'],
          empty: const EmptyPage(icon: Icons.check_circle_outline, title: 'Nothing unmatched', body: 'Money received without a known student shows here until it is given to one.'),
          item: (context, u) => Item(
            icon: u['status'] == 0 ? Icons.help_outline : Icons.check_circle_outline,
            tint: u['status'] == 0 ? Tint.amber : Tint.muted,
            title: '${s.cash(u['amount'] as int?)} · ${methodNames[((u['method'] as int?) ?? 1).clamp(0, 5)]}',
            meta: [if ((u['reference'] as String?)?.isNotEmpty == true) '${u['reference']}', if ((u['payer'] as String?)?.isNotEmpty == true) '${u['payer']}', when(u['paid'] as int?), if (u['note'] != null) '${u['note']}', if (u['status'] == 1) 'given to ${u['sname'] ?? 'a student'}', if (u['status'] == 2) 'returned'].join(' · '),
            chevron: u['status'] == 0,
            onTap: u['status'] == 0 ? () => openUnmatchedOne(context, u) : null,
          ),
        ),
      ]),
    );
  }
}

Future<void> openUnmatchedOne(BuildContext context, Map<String, Object?> u) async {
  final s = School.of(context);
  final can = s.access.anywhere('unmatched', 'give');
  await sheet<void>(
    context,
    title: s.cash(u['amount'] as int?),
    builder: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Line('Came by', methodNames[((u['method'] as int?) ?? 1).clamp(0, 5)]),
      if (u['reference'] != null) Line('Reference', '${u['reference']}'),
      if (u['payer'] != null) Line('Sent by', '${u['payer']}'),
      Line('Date', when(u['paid'] as int?)),
      if (u['note'] != null) Line('Note', '${u['note']}'),
      if (can) SheetButtons(primary: 'Give to a student', onPrimary: () { Navigator.of(c).pop(); giveUnmatched(context, u); }, secondary: 'Return to the sender', onSecondary: () { Navigator.of(c).pop(); returnUnmatched(context, u); }),
    ]),
  );
}

Future<void> giveUnmatched(BuildContext context, Map<String, Object?> u) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Give to a student',
    intro: 'The ${s.cash(u['amount'] as int?)} becomes this student\'s payment, with its own receipt, on their oldest invoice.',
    submit: 'Give',
    fields: [studentField('student')],
    onSubmit: (v) async {
      final st = bytesOf(v.text('student')!), name = s.db.first('SELECT name FROM students WHERE id = ?', [st])?['name'];
      if (!await sure(context, title: 'Give ${s.cash(u['amount'] as int?)} to $name?', body: 'The money received${u['reference'] != null ? ' with reference ${u['reference']}' : ''} is put on $name\'s fees.', yes: 'Give')) throw ApiError(0, 'cancelled', 'Not given.');
      s.sync.act('unmatched', 'give', UnmatchedGive(id: u['id'] as List<int>, payment: newId(), student: st, invoice: openInvoices(s.db, st).firstOrNull?.id as List<int>?), what: 'Gave ${s.cash(u['amount'] as int?)} to $name', local: (l) => l.put('unmatched', {...u, 'status': 1}));
    },
  );
  if (ok) done('Given to the student.', offline: !s.sync.online);
}

Future<void> returnUnmatched(BuildContext context, Map<String, Object?> u) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Return to the sender',
    intro: 'The ${s.cash(u['amount'] as int?)} goes back out of the account. Say why, and record how it was sent back (the app sends no money).',
    submit: 'Return',
    danger: true,
    fields: const [FieldSpec('reason', 'Why', required: true, max: 300)],
    onSubmit: (v) async {
      s.sync.act('unmatched', 'return', UnmatchedReturn(id: u['id'] as List<int>, reason: v.text('reason')!), what: 'Returned ${s.cash(u['amount'] as int?)} to the sender', local: (l) => l.put('unmatched', {...u, 'status': 2}));
    },
  );
  if (ok) done('Recorded as returned.', offline: !s.sync.online);
}

// ---- refunds ----

const refundSteps = ['Asked', 'Approved', 'Paid', 'Refused'];

Future<void> openRefundAsk(BuildContext context, {String? student}) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Ask for a refund',
    intro: 'Money a student has paid and not used can be paid back: at most what they have in credit. Someone else approves it, and someone else records it paid.',
    submit: 'Ask',
    fields: [studentField('student', value: student), const FieldSpec('amount', 'Amount', type: FieldType.money, required: true), const FieldSpec('reason', 'Why', required: true, max: 300)],
    onSubmit: (v) async {
      final st = bytesOf(v.text('student')!), amount = needCents(v.text('amount')), credit = creditOf(s.db, st);
      final name = s.db.first('SELECT name FROM students WHERE id = ?', [st])?['name'];
      if (amount > credit) throw ApiError(0, 'over_credit', '$name has ${s.cash(credit < 0 ? 0 : credit)} in credit: a refund can be no more than that.');
      final id = newId();
      s.sync.act('refunds', 'ask', RefundsAsk(id: id, student: st, amount: Int64(amount), reason: v.text('reason')!), what: 'Asked to refund ${s.cash(amount)} to $name', local: (l) => l.put('refunds', {'id': id, 'student': st, 'amount': amount, 'reason': v.text('reason'), 'status': 0, 'asker': s.meBytes, 'created': _now()}));
    },
  );
  if (ok) done('Asked. Someone else approves it.', offline: !s.sync.online);
}

class RefundsList extends StatelessWidget {
  const RefundsList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'refunds', 'students'},
      query: (db, s) => db.select('SELECT r.*, st.name AS sname FROM refunds r LEFT JOIN students st ON st.id = r.student ORDER BY r.status IN (2, 3), r.created DESC LIMIT 1000'),
      builder: (context, rows) => FinList(
        id: 'fin-refunds',
        what: 'refunds',
        rows: rows,
        text: (r) => '${r['sname']} ${r['reason']}',
        specs: [FilterSpec('state', 'State', [for (var i = 0; i < refundSteps.length; i++) ('$i', refundSteps[i])])],
        match: (r, f) => f['state'] == null || '${r['status']}' == f['state'],
        empty: const EmptyPage(icon: Icons.undo, title: 'No refunds', body: 'A refund pays back money a student has in credit.'),
        item: (context, r) => Item(
          icon: Icons.undo,
          tint: r['status'] == 3 ? Tint.muted : r['status'] == 2 ? Tint.teal : Tint.amber,
          title: '${r['sname'] ?? ''} · ${s.cash(r['amount'] as int?)}',
          meta: '${refundSteps[((r['status'] as int?) ?? 0).clamp(0, 3)]} · ${r['reason']}${r['number'] != null ? ' · refund ${r['number']}' : ''}',
          tag: r['asker'] == null ? null : 'asked by ${userName(s.db, r['asker'])}',
          chevron: r['status'] == 0 || r['status'] == 1,
          onTap: () => openRefund(context, r),
        ),
      ),
    );
  }
}

Future<void> openRefund(BuildContext context, Map<String, Object?> r) async {
  final s = School.of(context), a = s.access;
  final mineAsked = r['asker'] != null && hexOf(r['asker']) == a.me, mineApproved = r['approver'] != null && hexOf(r['approver']) == a.me;
  final relaxed = (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int?) == 1;
  final status = r['status'] as int? ?? 0;
  await sheet<void>(
    context,
    title: '${s.cash(r['amount'] as int?)} for ${r['sname']}',
    builder: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Line('State', refundSteps[status.clamp(0, 3)]),
      Line('Why', '${r['reason']}'),
      if (r['asker'] != null) Line('Asked by', userName(s.db, r['asker'])),
      if (r['approver'] != null) Line('Decided by', '${userName(s.db, r['approver'])}, ${when(r['decided'] as int?)}'),
      Line('Credit now', s.cash(creditOf(s.db, r['student']))),
      if (status == 0 && a.anywhere('refunds', 'approve') && (!mineAsked || relaxed))
        SheetButtons(primary: 'Approve', onPrimary: () { Navigator.of(c).pop(); decideRefund(context, r, true); }, secondary: a.anywhere('refunds', 'refuse') ? 'Refuse' : null, onSecondary: () { Navigator.of(c).pop(); decideRefund(context, r, false); }),
      if (status == 0 && a.anywhere('refunds', 'approve') && mineAsked && !relaxed) const Padding(padding: EdgeInsets.only(top: 12), child: Note('Someone else approves a refund you asked for.')),
      if (status == 1 && a.anywhere('refunds', 'pay') && (!mineApproved || relaxed)) SheetButtons(primary: 'Record it paid', onPrimary: () { Navigator.of(c).pop(); payRefund(context, r); }),
      if (status == 1 && a.anywhere('refunds', 'pay') && mineApproved && !relaxed) const Padding(padding: EdgeInsets.only(top: 12), child: Note('Someone else records the refund paid: the person who approves it does not pay it.')),
    ]),
  );
}

Future<void> decideRefund(BuildContext context, Map<String, Object?> r, bool yes) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: yes ? 'Approve the refund?' : 'Refuse the refund',
    intro: yes ? 'Approve paying back ${s.cash(r['amount'] as int?)} to ${r['sname']}. The student\'s credit is held for it from now on.' : 'The refund of ${s.cash(r['amount'] as int?)} for ${r['sname']} is not paid. Say why.',
    submit: yes ? 'Approve' : 'Refuse',
    danger: !yes,
    fields: yes ? const [] : const [FieldSpec('reason', 'Why', required: true, max: 300)],
    onSubmit: (v) async {
      if (yes) {
        s.sync.act('refunds', 'approve', RefundsApprove(id: r['id'] as List<int>), what: 'Approved the refund of ${s.cash(r['amount'] as int?)} for ${r['sname']}', local: (l) => l.put('refunds', {...r, 'status': 1, 'approver': s.meBytes, 'decided': _now()}));
      } else {
        s.sync.act('refunds', 'refuse', RefundsRefuse(id: r['id'] as List<int>, reason: v.text('reason')!), what: 'Refused the refund for ${r['sname']}', local: (l) => l.put('refunds', {...r, 'status': 3, 'approver': s.meBytes, 'decided': _now()}));
      }
    },
  );
  if (ok) done(yes ? 'Approved.' : 'Refused.', offline: !s.sync.online);
}

Future<void> payRefund(BuildContext context, Map<String, Object?> r) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Record the refund paid',
    intro: 'Record how ${s.cash(r['amount'] as int?)} was paid to ${r['sname']}\'s family. The app sends no money: this is for the school\'s books.',
    submit: 'Record',
    fields: [
      FieldSpec('method', 'How it was paid', type: FieldType.select, required: true, value: '0', options: methodOptions()),
      FieldSpec('account', 'From which account', type: FieldType.select, value: '', options: accountOptions(s.db)),
      const FieldSpec('reference', 'Reference', hint: 'Needed for M-Pesa, bank and cheque', max: 80),
    ],
    onSubmit: (v) async {
      final m = int.parse(v.text('method') ?? '0'), ref = v.text('reference');
      if ((m == 1 || m == 2 || m == 3) && ref == null) throw ApiError(0, 'bad_args', 'Give the reference of the payment.');
      if (!await sure(context, title: 'Record ${s.cash(r['amount'] as int?)} paid?', body: '${s.cash(r['amount'] as int?)} was paid back to ${r['sname']}\'s family by ${methodNames[m].toLowerCase()}.', yes: 'Record')) throw ApiError(0, 'cancelled', 'Not recorded.');
      final acc = v.text('account') == null ? null : bytesOf(v.text('account')!);
      s.sync.act('refunds', 'pay', RefundsPay(id: r['id'] as List<int>, method: Int64(m), account: acc, reference: ref), what: 'Recorded the refund of ${s.cash(r['amount'] as int?)} paid', local: (l) => l.put('refunds', {...r, 'status': 2, 'payer': s.meBytes, 'paid': _now(), 'method': m, 'account': acc, 'reference': ref}));
    },
  );
  if (ok) done('Recorded as paid. The refund gets its number from the school.', offline: !s.sync.online);
}

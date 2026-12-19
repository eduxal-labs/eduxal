// Paying fees and approving a transfer (guardian view).
//
// Pay sheet: full or half of the balance, the guardian's M-Pesa number, and the paybill with the
// invoice number as the account, which works from any phone. An M-Pesa request needs internet and
// the school must accept it; offline, without the right to send one, or when the school answers
// that requests are not available, the sheet says so and points to the paybill.
//
// Transfer: the guardian chooses whether health and discipline records go along (academic records
// always go). Transfers between schools are not open yet, so the screen shows the choice and says
// so instead of sending anything.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'children_data.dart';
import 'children_kit.dart';

/// Pay sheet for an invoice (or the first unpaid one of the user's children).
void openPay(BuildContext context, {String? invoice}) {
  final s = School.of(context);
  Invoice? inv = invoice == null ? null : invoiceById(s.db, invoice);
  if (inv == null) {
    final open = [for (final k in kidsOf(s.db, s)) ...invoicesOf(s.db, k).where((i) => i.balance > 0)]..sort((a, b) => a.due.compareTo(b.due));
    inv = open.firstOrNull;
  }
  if (inv == null || inv.balance <= 0) {
    toast('Nothing to pay right now. Every invoice is paid in full.');
    return;
  }
  final student = s.db.value('SELECT student FROM invoices WHERE id = ?', [bytesOf(inv.id)]);
  final kid = student == null ? null : kidOf(s.db, hexOf(student));
  if (kid == null) return;
  final phone = (s.db.value('SELECT phone FROM users WHERE id = ?', [s.meBytes]) as String?) ?? '';
  final i = inv;
  openSheet<void>(
    context,
    title: 'Pay fees for ${kid.first}',
    builder: (c) => _PaySheet(kid: kid, invoice: i, phone: phone, school: s),
  );
}

enum _State { ready, sending, sent, failed }

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.kid, required this.invoice, required this.phone, required this.school});
  final Kid kid;
  final Invoice invoice;
  final String phone;
  final SchoolCtx school;
  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  bool _half = false;
  late final _phone = TextEditingController(text: widget.phone);
  var _state = _State.ready;
  Object? _change;
  StreamSubscription<Set<String>>? _sub;

  SchoolCtx get s => widget.school;
  int get _amount => _half ? (widget.invoice.balance / 2).ceil() : widget.invoice.balance;

  @override
  void dispose() {
    _sub?.cancel();
    _phone.dispose();
    super.dispose();
  }

  void _send() {
    final phone = _phone.text.replaceAll(RegExp(r'[\s-]'), '');
    if (phone.length < 9) {
      toast('Enter the M-Pesa number that should get the request.');
      return;
    }
    final k = widget.kid;
    final inv = widget.invoice;
    final id = newId();
    final at = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'requests',
      'push',
      RequestsPush(id: id, student: k.bytes, invoice: bytesOf(inv.id), phone: phone, amount: Int64(_amount)),
      what: 'Asked M-Pesa for ${s.amount(_amount)} for ${k.first}\'s fees',
      local: (l) => l.put('requests', {
        'id': id,
        'checkout': '',
        'student': k.bytes,
        'invoice': bytesOf(inv.id),
        'phone': phone,
        'amount': _amount,
        'status': 0,
        'user': s.meBytes,
        'created': at,
        'updated': at,
      }),
    );
    _change = s.db.value('SELECT id FROM changes ORDER BY created DESC LIMIT 1');
    setState(() => _state = _State.sending);
    _sub = s.db.changes.listen((t) {
      if (t.contains('changes')) _check();
    });
    _check();
  }

  void _check() {
    if (_change == null || !mounted) return;
    final c = s.db.first('SELECT status, "values" FROM changes WHERE id = ?', [_change]);
    final status = c?['status'] as int?;
    if (status == 2) {
      setState(() => _state = _State.sent);
    } else if (status == 3) {
      // the school cannot send M-Pesa requests yet: the paybill is the way, so the refusal need not
      // wait on Today as well
      s.sync.discard(hexOf(_change));
      _sub?.cancel();
      setState(() => _state = _State.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    final k = widget.kid;
    final online = s.sync.online;
    final canPush = s.access.can('requests', 'push', [(scope: 4, object: k.id)]);
    final half = (inv.balance / 2).ceil();
    final (note, tint) = switch (_state) {
      _State.sent => ('Request sent. Enter your M-Pesa PIN on your phone. The receipt shows here by itself.', Tint.teal),
      _State.sending => ('Sending the request to M-Pesa…', Tint.muted),
      _State.failed => (
        'M-Pesa requests are not available at this school yet. Pay with the paybill above; it shows here once the school receives it.',
        Tint.amber,
      ),
      _State.ready when !canPush => ('Pay with the paybill above from any M-Pesa phone. The payment shows here once the school receives it.', Tint.muted),
      _State.ready when !online => (
        'You are offline, and M-Pesa needs internet. You can still pay with the paybill above; it will show here once this phone syncs.',
        Tint.amber,
      ),
      _ => ('', Tint.muted),
    };
    final send = _state == _State.ready && online && canPush;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Invoice', 'Invoice ${inv.number} · ${inv.name}'),
        if (send) ...[
          const SizedBox(height: 10),
          const GroupTitle('Amount'),
          const SizedBox(height: 8),
          Choice(title: s.amount(inv.balance), meta: 'Full balance', on: !_half, onTap: () => setState(() => _half = false)),
          if (inv.balance >= 200)
            Choice(title: s.amount(half), meta: 'Half now, the rest stays due ${dayMonth(inv.due)}', on: _half, onTap: () => setState(() => _half = true)),
          const SizedBox(height: 6),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'M-Pesa number', helperText: 'The request goes to this phone'),
          ),
          const SizedBox(height: 6),
        ] else
          Line('Balance', '${s.amount(inv.balance)} · due ${dayMonth(inv.due)}'),
        Line(send ? 'Or pay from any phone' : 'Pay from any phone', payHow(School.of(context).db, inv.number)),
        if (note.isNotEmpty) ...[const SizedBox(height: 8), Note(note, tint: tint, icon: tint == Tint.teal ? Icons.check_circle_outline : Icons.info_outline)],
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: send ? _send : () => Navigator.of(context).maybePop(),
          child: Text(send ? 'Send ${s.amount(_amount)} request' : 'Done'),
        ),
      ],
    );
  }
}

// ---------- transfer ----------

void openTransfer(BuildContext context, String student) => go(context, TransferPage(student: student));

class TransferPage extends StatefulWidget {
  const TransferPage({super.key, required this.student});
  final String student;
  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  bool _health = true;
  bool _discipline = false;

  @override
  Widget build(BuildContext context) => SchoolWatch<Kid?>(
    tables: const {'students', 'placements'},
    query: (db, s) => kidOf(db, widget.student),
    builder: (context, k) {
      final s = School.of(context);
      if (k == null) {
        return const DrillPage(
          title: 'Transfer request',
          children: [
            SizedBox(height: 14),
            Note('This child is no longer linked to you here.', tint: Tint.muted),
          ],
        );
      }
      Widget check(String title, String meta, bool value, ValueChanged<bool>? onChanged) => Item(
        icon: Icons.folder_outlined,
        title: title,
        meta: meta,
        leading: Checkbox(value: value, onChanged: onChanged == null ? null : (v) => onChanged(v ?? false)),
      );
      return DrillPage(
        title: 'Transfer request',
        subtitle: '${k.name} · leaving ${s.name}',
        action: 'Approve transfer',
        rail: railOf(context, [
          const Note('Nothing is lost. You keep a full copy for good, whatever you choose here.', tint: Tint.teal),
          const SizedBox(height: 12),
          Note(
            'Transfers between schools are not open yet. When ${s.name} releases ${k.first}, you approve here and the new school claims ${k.first} with a code. Approving opens then.',
            tint: Tint.amber,
          ),
        ]),
        children: [
          Group(
            title: 'What is happening',
            children: [
              Item(icon: Icons.school_outlined, title: '${s.name} releases ${k.first}', meta: 'Fees are checked first · the head releases'),
              Item(icon: Icons.school_outlined, title: 'The new school receives ${k.first}', meta: 'They claim with a code once you approve'),
            ],
          ),
          Group(
            title: 'Choose what goes with ${k.first}',
            children: [
              check('Report cards, results and attendance', 'Always included', true, null),
              check('Health records', 'Conditions and sick-bay visits', _health, (v) => setState(() => _health = v)),
              check('Discipline records', 'Incidents and decisions', _discipline, (v) => setState(() => _discipline = v)),
            ],
          ),
        ],
      );
    },
  );
}

/// How to pay without a request, from the school's active channels (synced from System): the primary
/// M-Pesa paybill or till first, then a bank. The invoice number is the account for a paybill.
String payHow(Db db, Object? invoice) {
  final c = db.first('SELECT provider, kind, number, name, account FROM channels WHERE status = 2 ORDER BY "primary" DESC, provider, kind LIMIT 1');
  if (c == null) return 'M-Pesa › Lipa na M-Pesa › Paybill › the school\'s business number · Account $invoice';
  final number = c['number'] as String;
  final name = c['name'] as String;
  return switch ((c['provider'], c['kind'])) {
    (0, 1) => 'M-Pesa › Lipa na M-Pesa › Buy Goods › Till $number ($name)',
    (0, _) => 'M-Pesa › Lipa na M-Pesa › Paybill › Business $number ($name) · Account $invoice',
    _ => '$name · $number · Reference $invoice${c['account'] == null ? '' : ' (${c['account']})'}',
  };
}

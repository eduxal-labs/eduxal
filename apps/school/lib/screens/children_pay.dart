// Paying fees and approving a transfer (guardian view).
//
// Pay sheet: full or half of the balance (or another whole amount), the guardian's M-Pesa number,
// and the paybill with the invoice number as the account, which works from any phone. A prompt
// (requests.push) needs internet; the sheet then follows the requests row live (waiting for the PIN,
// paid with the receipt, cancelled, failed with why, no answer) and can cancel it while it is open.
// The school's refusals (no channel, not a whole amount, a prompt already open, invoice closed)
// show in plain words with Try again.
//
// Transfer: once the school has released the child, a guardian approves and chooses whether health
// and discipline records go along (school records always go); while fees hold it, the page says so.
// When the school has prepared the records the code for the new school shows here.

import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../env.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'children_data.dart';
import 'children_kit.dart';
import 'mpesa.dart';
import 'transfers.dart';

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

enum _Amount { full, half, other }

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
  var _choice = _Amount.full;
  late final _phone = TextEditingController(text: widget.phone);
  final _other = TextEditingController();
  String? _error;

  /// The prompt this sheet follows (sent here, or one still open on this invoice), and its change.
  Uint8List? _request;
  String? _change;

  SchoolCtx get s => widget.school;
  int get _full => wholeUp(widget.invoice.balance);
  int get _half => wholeUp((widget.invoice.balance / 2).ceil());
  int? get _amount => switch (_choice) {
    _Amount.full => _full,
    _Amount.half => _half,
    _Amount.other => (() {
      final v = num.tryParse(_other.text.replaceAll(RegExp(r'[,\s]'), ''));
      return v == null || v <= 0 || v != v.truncate() ? null : v.toInt() * 100;
    })(),
  };

  @override
  void initState() {
    super.initState();
    // a prompt still open for this invoice (the sheet was closed while waiting): follow it again
    final open = s.db.first('SELECT id FROM requests WHERE invoice = ? AND status = 0 AND created > ? ORDER BY created DESC LIMIT 1', [
      bytesOf(widget.invoice.id),
      DateTime.now().millisecondsSinceEpoch - 5 * 60000,
    ]);
    if (open != null) _request = open['id'] as Uint8List;
  }

  @override
  void dispose() {
    _phone.dispose();
    _other.dispose();
    super.dispose();
  }

  void _send() {
    final phone = _phone.text.replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+?\d{9,13}$').hasMatch(phone)) return setState(() => _error = 'Enter the M-Pesa number that should get the prompt.');
    final amount = _amount;
    if (amount == null) return setState(() => _error = 'Type a whole amount, without cents.');
    if (amount > 25000000) return setState(() => _error = 'M-Pesa takes at most ${s.amount(25000000)} in one payment.');
    final k = widget.kid;
    final id = pushRequest(s, student: k.bytes, invoice: widget.invoice.id, phone: phone, amount: amount, what: 'Asked M-Pesa for ${s.amount(amount)} for ${k.first}\'s fees');
    setState(() {
      _error = null;
      _request = id;
      _change = lastChange(s.db);
    });
  }

  void _again() {
    final c = _change;
    // the refusal was shown here, so it need not wait on Today as well
    if (c != null && s.db.value('SELECT status FROM changes WHERE id = ?', [bytesOf(c)]) == 3) s.sync.discard(c);
    setState(() {
      _request = null;
      _change = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    final pay = Line(_request == null ? 'Or pay from any phone' : 'Pay from any phone', payHow(s.db, inv.number));
    if (_request != null) {
      return SchoolWatch<(Map<String, Object?>?, Map<String, Object?>?, Map<String, Object?>?)>(
        tables: const {'requests', 'changes', 'payments'},
        query: (db, _) {
          final r = db.first('SELECT * FROM requests WHERE id = ?', [_request]);
          final p = r?['payment'] == null ? null : db.first('SELECT reference, amount FROM payments WHERE id = ?', [r!['payment']]);
          final c = _change == null ? null : db.first('SELECT status, code, error FROM changes WHERE id = ?', [bytesOf(_change!)]);
          return (r, p, c);
        },
        builder: (context, v) => _following(context, v.$1, v.$2, v.$3, pay),
      );
    }
    return _form(context, pay);
  }

  /// Where the prompt is, from its requests row (and the change, until the school answers).
  Widget _following(BuildContext context, Map<String, Object?>? r, Map<String, Object?>? p, Map<String, Object?>? c, Widget pay) {
    final k = widget.kid;
    final refused = c?['status'] == 3;
    final status = refused ? -1 : (r?['status'] as int?) ?? -1;
    final amount = s.amount((r?['amount'] as int?) ?? 0);
    final phone = (r?['phone'] as String?) ?? _phone.text;
    final confirmed = c == null || c['status'] == 2;
    final (String text, Tint tint, IconData icon) = switch (status) {
      -1 when refused => (requestReasons[c!['code']] ?? (c['error'] as String?) ?? 'The school did not send the prompt.', Tint.amber, Icons.info_outline),
      -1 => ('This prompt is no longer on this device.', Tint.muted, Icons.info_outline),
      0 when !confirmed && !s.sync.online && !demoMode => ('Waiting for a connection to send the prompt…', Tint.muted, Icons.schedule),
      0 when !confirmed => ('Sending the prompt to $phone…', Tint.muted, Icons.schedule),
      0 => ('Prompt sent to $phone. Enter your M-Pesa PIN there to pay $amount. This updates by itself.', Tint.teal, Icons.smartphone_outlined),
      1 => (
        'Paid $amount. Thank you!${p?['reference'] == null ? '' : ' M-Pesa receipt ${p!['reference']}.'} It is on ${k.first}\'s fees now.',
        Tint.teal,
        Icons.check_circle_outline,
      ),
      2 => ('The prompt was cancelled. Nothing was paid.', Tint.muted, Icons.info_outline),
      3 => ('${requestResult(r?['result'] as String?)} Nothing was paid.', Tint.amber, Icons.info_outline),
      _ => ('Nobody answered the prompt within three minutes. Nothing was paid.', Tint.amber, Icons.info_outline),
    };
    final open = status == 0;
    final canCancel = open && confirmed && s.access.can('requests', 'cancel', [(scope: 4, object: k.id)]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Invoice', 'Invoice ${widget.invoice.number} · ${widget.invoice.name}'),
        Line('M-Pesa prompt', '$amount to $phone'),
        const SizedBox(height: 8),
        Note(text, tint: tint, icon: icon),
        if (open) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(minHeight: 3)),
        if (status != 1) pay,
        const SizedBox(height: 16),
        if (open) ...[
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: canCancel
                ? () {
                    cancelRequest(s, _request!);
                    done('Prompt cancelled.', offline: !s.sync.online);
                  }
                : null,
            child: const Text('Cancel'),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: open || status == 1 || status == -1 && !refused ? () => Navigator.of(context).maybePop() : _again,
          child: Text(open ? 'Close' : (status == 1 || status == -1 && !refused ? 'Done' : 'Retry')),
        ),
      ],
    );
  }

  Widget _form(BuildContext context, Widget pay) {
    final inv = widget.invoice;
    final k = widget.kid;
    final online = canPrompt(s);
    final canPush = s.access.can('requests', 'push', [(scope: 4, object: k.id)]);
    final channel = s.db.count('SELECT count(*) FROM channels WHERE provider = 0 AND status = 2') > 0;
    final String? note = !canPush
        ? 'Pay with the paybill above from any M-Pesa phone. The payment shows here once the school receives it.'
        : !channel
        ? 'This school has no M-Pesa paybill or till set up for prompts yet. Pay the way the school tells you; it shows here once received.'
        : !online
        ? 'You are offline, and M-Pesa prompts need internet. You can still pay from any phone as shown; it shows here once this phone syncs.'
        : null;
    final send = canPush && online && channel;
    final rounded = inv.balance % 100 != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Invoice', 'Invoice ${inv.number} · ${inv.name}'),
        if (send) ...[
          const SizedBox(height: 10),
          const GroupTitle('Amount'),
          const SizedBox(height: 8),
          Choice(
            title: s.amount(_full),
            meta: rounded ? 'Full balance, rounded up to a whole amount' : 'Full balance',
            on: _choice == _Amount.full,
            onTap: () => setState(() => _choice = _Amount.full),
          ),
          if (inv.balance >= 200)
            Choice(
              title: s.amount(_half),
              meta: 'Half now, the rest stays due ${dayMonth(inv.due)}',
              on: _choice == _Amount.half,
              onTap: () => setState(() => _choice = _Amount.half),
            ),
          Choice(title: 'Another amount', meta: 'Whole amounts only', on: _choice == _Amount.other, onTap: () => setState(() => _choice = _Amount.other)),
          if (_choice == _Amount.other)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: TextField(
                controller: _other,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Amount', prefixText: '${s.currency} ', helperText: 'More than the balance stays as credit'),
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
          const SizedBox(height: 6),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'M-Pesa number', helperText: 'The prompt goes to this phone'),
            onChanged: (_) => _error == null ? null : setState(() => _error = null),
          ),
          const SizedBox(height: 6),
        ] else
          Line('Balance', '${s.amount(inv.balance)} · due ${dayMonth(inv.due)}'),
        pay,
        if (_error != null) ...[const SizedBox(height: 8), Note(_error!, tint: Tint.red, icon: Icons.error_outline)],
        if (note != null) ...[const SizedBox(height: 8), Note(note, tint: online || !canPush ? Tint.muted : Tint.amber)],
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: send ? _send : () => Navigator.of(context).maybePop(),
          child: Text(send ? 'Send' : 'Done'),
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
  bool? _health;
  bool? _discipline;

  Future<void> _approve(SchoolCtx s, Kid k, Transfer t) async {
    final health = _health ?? t.health;
    final discipline = _discipline ?? t.incidents;
    final ok = await confirm(
      context,
      title: 'Approve ${k.first}\'s transfer?',
      body: '${s.name} prepares ${k.first}\'s records and a code for the new school. Going with ${k.first}: ${goingWith(health, discipline)}.',
      yes: 'Approve',
    );
    if (!ok || !mounted) return;
    approveTransfer(s, t, health: health, incidents: discipline);
    done('Approved. The code for the new school shows here in a moment.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid?, Transfer?, int)>(
    tables: const {'students', 'placements', 'transfers', 'changes', 'invoices', 'settlements'},
    query: (db, s) => (kidOf(db, widget.student), transferFor(db, widget.student), owedBy(db, widget.student)),
    builder: (context, v) {
      final (k, t0, owed) = v;
      final s = School.of(context);
      if (k == null) {
        return const DrillPage(
          title: 'Transfer',
          children: [
            SizedBox(height: 14),
            Note('This child is no longer linked to you here.', tint: Tint.muted),
          ],
        );
      }
      // a transfer that ended long ago is history: show the page as if none is open
      final t = t0 != null && (t0.open || DateTime.now().millisecondsSinceEpoch - t0.updated < 30 * 86400000) ? t0 : null;
      final canApprove = t != null && t.status == 0 && s.access.can('transfers', 'approve', [(scope: 4, object: k.id)]);
      final canSave = t != null && t.status >= 3 && t.status != 5 && s.access.can('transfers', 'download', [(scope: 4, object: k.id)]);
      final health = _health ?? t?.health ?? true;
      final discipline = _discipline ?? t?.incidents ?? false;
      final steps = Group(
        title: 'How a transfer works',
        children: [
          Item(icon: Icons.school_outlined, tint: (t?.status ?? -1) >= 0 ? Tint.teal : Tint.ink, title: '${s.name} releases ${k.first}', meta: 'Fees are checked first'),
          Item(icon: Icons.check_circle_outline, tint: (t?.status ?? -1) >= 2 && t?.status != 5 ? Tint.teal : Tint.ink, title: 'You approve', meta: 'And choose which records go'),
          Item(
            icon: Icons.qr_code,
            tint: (t?.status ?? -1) >= 3 && t?.status != 5 ? Tint.teal : Tint.ink,
            title: 'You get a code',
            meta: 'The new school types it to receive ${k.first}',
          ),
        ],
      );
      // one plain line for the states the chip alone doesn't explain (attention covers the rest)
      final String? line = switch (t?.status) {
        null => 'If ${k.first} is moving, ask ${s.name} to release them. You approve here, then the new school receives ${k.first} with a code.',
        0 when !canApprove => 'Another guardian approves this transfer.',
        2 => 'The code shows here in a moment.',
        4 => '${k.first} moved to ${t!.school ?? 'the new school'}.',
        5 => '${k.first} stays at ${s.name}.',
        6 => 'Ask ${s.name} to start the transfer again.',
        _ => null,
      };
      return DetailPage(
        kind: 'Transfer',
        hero: DetailHero(
          leading: PersonPhoto(kind: PersonKind.student, id: k.id, name: k.name, size: isWide(context) ? 56 : 72),
          title: k.name,
          subtitle: t == null ? 'No transfer is open' : (t.status == 4 ? 'Moved from ${s.name}' : 'Moving from ${s.name}'),
          chips: [if (t != null && t.status != 1) Pill(transferState(t), tint: transferTint(t.status))],
          closeRoom: false,
        ),
        attention: [
          if (t?.status == 0 && canApprove) (text: '${s.name} has released ${k.first}: check what goes with them and approve', tone: Tone.wait),
          if (t?.status == 1)
            (text: owed > 0 ? '${s.amount(owed)} owed: the transfer waits until the fees are paid or the school lifts the hold' : 'The transfer waits on fees', tone: Tone.bad),
        ],
        actions: [
          if (canApprove) Tip(icon: Icons.check, label: 'Approve', primary: true, onPressed: () => _approve(s, k, t)),
          if (t?.status == 1 && owed > 0) Tip(icon: Icons.payments_outlined, label: 'Pay', primary: true, onPressed: () => openPay(context)),
          if (canSave) Tip(icon: Icons.download_outlined, label: 'Download', onPressed: () => savePackage(context, t)),
        ],
        children: [
          if (line != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Note(line, tint: Tint.muted),
            ),
          if (t != null && t.status == 3 && t.code != null)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: TransferCode(code: t.code!, expires: t.expires, first: k.first),
            ),
          if (t != null && t.status <= 1)
            RecordsChoice(
              first: k.first,
              health: health,
              incidents: discipline,
              onHealth: canApprove ? (v) => setState(() => _health = v) : null,
              onIncidents: canApprove ? (v) => setState(() => _discipline = v) : null,
            )
          else if (t != null && t.status != 5)
            Group(
              title: 'Going with ${k.first}',
              children: [
                Item(icon: Icons.folder_outlined, title: goingWith(t.health, t.incidents).replaceFirst('s', 'S'), meta: 'As you chose when approving', waiting: t.waiting),
              ],
            ),
          if (t == null || t.open) steps,
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Note('Nothing is lost. You keep a full copy for good, whatever you choose here.', tint: Tint.teal),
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

// Finance > Receipts: each payment has a numbered receipt (the number comes from the school, so it is shown as "waiting" until it arrives): view it, print it
// or save it as a PDF (A4, A5 or the 80 mm roll), send it to the guardians again, and see who printed or sent it and when. A reversed payment says so on
// the paper; a reprint says Copy. It shows the school's name, logo and contacts, the amount in words and what is still owed after it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:fixnum/fixnum.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'finance.dart' show monthName;
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'office_b_common.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

/// "RC-00012": the prefix the school chose and the number.
String receiptNumber(Db db, int? n) {
  if (n == null) return 'waiting';
  final prefix = (db.value('SELECT prefix FROM counters WHERE kind = 0') as String?) ?? 'RC-';
  return '$prefix${n.toString().padLeft(5, '0')}';
}

class FinReceipts extends StatelessWidget {
  const FinReceipts({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'payments', 'students', 'counters', 'printlog'},
      query: (db, s) => db.select('SELECT p.*, st.name AS sname, st.number AS snumber, (SELECT count(*) FROM printlog l WHERE l.payment = p.id) AS prints FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.status IN (0, 1, 2) ORDER BY coalesce(p.booked, p.paid) DESC, p.created DESC LIMIT 3000'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('Every payment has a receipt with a number. Open one to print it, save it as a PDF or send it to the family again.'),
        FinList(
          id: 'fin-receipts',
          what: 'receipts',
          rows: rows,
          hint: 'Student, number or reference',
          text: (p) => '${p['sname']} ${p['snumber']} ${receiptNumber(s.db, p['receipt'] as int?)} ${p['reference'] ?? ''}',
          specs: [
            const FilterSpec('state', 'State', [('kept', 'Counted'), ('reversed', 'Reversed')]),
            FilterSpec('month', 'Month', [for (final m in ({for (final p in rows) monthOfMs(p['paid'] as int?)}.toList()..sort((a, b) => b.compareTo(a)))) ('$m', monthName(m))]),
          ],
          match: (p, f) => (f['month'] == null || '${monthOfMs(p['paid'] as int?)}' == f['month']) && (f['state'] == null || (f['state'] == 'reversed') == (p['status'] == 2)),
          empty: const EmptyPage(icon: Icons.receipt_long_outlined, title: 'No receipts yet', body: 'A receipt is made for every payment that is recorded.'),
          item: (context, p) => Item(
            icon: Icons.receipt_long_outlined,
            tint: p['status'] == 2 ? Tint.muted : Tint.teal,
            title: '${p['sname'] ?? ''} · ${s.cash(p['amount'] as int?)}',
            meta: '${receiptNumber(s.db, p['receipt'] as int?)} · ${when(p['paid'] as int?)}${p['status'] == 2 ? ' · reversed' : ''}${(p['prints'] as int? ?? 0) > 0 ? ' · printed or sent ${p['prints']}×' : ''}',
            chevron: true,
            onTap: () => openReceipt(context, hexOf(p['id'])),
          ),
        ),
      ]),
    );
  }
}

Future<void> openReceipt(BuildContext context, String payment) => go(context, ReceiptPage(payment: payment));

/// What the student still owes after this payment: the books' statement up to the day of the payment, or (without a connection) invoices less payments up to then.
Future<int?> balanceAfter(SchoolCtx s, Map<String, Object?> p) async {
  final day = (((p['booked'] ?? p['paid']) as int) ~/ 86400000) * 86400000 + 86399999;
  try {
    final d = await Books.get(s.id, 'statement', {'student': hexOf(p['student']), 'to': day});
    return asInt(d['closing']);
  } catch (_) {
    final owed = (s.db.value('SELECT sum(total - waived) FROM invoices WHERE student = ? AND status != 3 AND created <= ?', [p['student'], day]) as int?) ?? 0;
    final paid = (s.db.value('SELECT sum(amount) FROM payments WHERE student = ? AND status IN (0, 1) AND coalesce(booked, paid) <= ?', [p['student'], day]) as int?) ?? 0;
    return owed - paid;
  }
}

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key, required this.payment});
  final String payment;
  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  int? _balance;
  bool _got = false;
  ReceiptSize _size = ReceiptSize.a4;

  Future<void> _build(SchoolCtx s, Map<String, Object?> p, {required bool print}) async {
    final head = await letterhead(context);
    final st = s.db.first('SELECT st.name, st.number, (SELECT sm.name FROM placements pl JOIN streams sm ON sm.id = pl.stream WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS cls FROM students st WHERE st.id = ?', [p['student']]);
    final copies = (s.db.value('SELECT count(*) FROM printlog WHERE payment = ? AND kind IN (0, 1, 2)', [p['id']]) as int?) ?? 0;
    final bytes = await receiptPdf(
      head: head,
      size: _size,
      number: receiptNumber(s.db, p['receipt'] as int?),
      student: '${st?['name'] ?? ''}',
      admission: st == null ? null : '${st['number']}',
      className: st?['cls'] as String?,
      amount: p['amount'] as int,
      currency: s.currency,
      cash: s.cash,
      method: methodNames[((p['method'] as int?) ?? 0).clamp(0, 5)],
      reference: p['reference'] as String?,
      payer: p['payer'] as String?,
      paid: p['paid'] as int,
      receivedBy: p['staff'] == null ? null : userName(s.db, p['staff']),
      balanceAfter: _balance,
      account: s.db.first('SELECT name FROM bankaccts WHERE id = ?', [p['account']])?['name'] as String?,
      reversed: p['status'] == 2,
      reversedWhy: p['why'] as String?,
      copy: copies > 0,
      pending: p['status'] == 3,
    );
    s.sync.act('payments', 'printed', PaymentsPrinted(id: p['id'] as List<int>, log: newId(), kind: Int64(print ? 0 : 1), copy: copies > 0), what: 'Receipt ${receiptNumber(s.db, p['receipt'] as int?)} saved', local: (l) => l.put('printlog', {'id': newId(), 'payment': p['id'], 'kind': print ? 0 : 1, 'staff': s.meBytes, 'time': _now(), 'copy': copies > 0 ? 1 : 0}));
    if (!mounted) return;
    await saveFile(context, title: 'Save the receipt', name: 'receipt-${receiptNumber(s.db, p['receipt'] as int?)}-${p['paid']}.pdf', bytes: bytes, said: 'Receipt saved as a PDF.');
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, List<Map<String, Object?>>)>(
      tables: const {'payments', 'printlog', 'students', 'counters'},
      query: (db, s) => (
        db.first('SELECT p.*, st.name AS sname, st.number AS snumber, a.name AS aname FROM payments p LEFT JOIN students st ON st.id = p.student LEFT JOIN bankaccts a ON a.id = p.account WHERE p.id = ?', [bytesOf(widget.payment)]),
        db.select('SELECT l.*, u.name AS who FROM printlog l LEFT JOIN users u ON u.id = l.staff WHERE l.payment = ? ORDER BY l.time DESC', [bytesOf(widget.payment)]),
      ),
      builder: (context, d) {
        final (p, log) = d;
        if (p == null) return const Scaffold(body: Center(child: Text('This payment is not here.')));
        if (!_got) {
          _got = true;
          balanceAfter(s, p).then((b) => mounted ? setState(() => _balance = b) : null);
        }
        final reversed = p['status'] == 2, pending = p['status'] == 3;
        final number = receiptNumber(s.db, p['receipt'] as int?);
        final copy = log.any((l) => const [0, 1, 2].contains(l['kind']));
        final canSend = s.access.anywhere('payments', 'printed');
        return Scaffold(
          appBar: AppBar(leadingWidth: 68, leading: const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())), title: Text('Receipt', style: Ex.heading(size: 17))),
          body: SectionPage(children: [
            // The paper, as it will print.
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(s.name, style: Ex.heading(size: 17)),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('RECEIPT', style: Ex.heading(size: 20)), Text(number, style: Ex.heading(size: 17, color: Ex.tealInk))]),
                if (reversed || pending || copy)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(border: Border.all(color: reversed ? Ex.redInk : kMuted, width: 1.4), borderRadius: BorderRadius.circular(6)),
                    child: Center(child: Text(reversed ? 'REVERSED' : pending ? 'NOT CONFIRMED YET' : 'COPY', style: Ex.heading(size: 14, color: reversed ? Ex.redInk : kMuted))),
                  ),
                const Divider(height: 24),
                Line('Date', when(p['paid'] as int?)),
                Line('Received from', '${p['payer'] ?? p['sname'] ?? ''}'),
                Line('For the fees of', '${p['sname'] ?? ''} (no. ${p['snumber'] ?? ''})'),
                Line('Paid by', '${methodNames[((p['method'] as int?) ?? 0).clamp(0, 5)]}${(p['reference'] as String?)?.isNotEmpty == true ? ' · ${p['reference']}' : ''}'),
                if (p['aname'] != null) Line('Into', '${p['aname']}'),
                const Divider(height: 24),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Amount', style: Ex.text(size: 13, color: kMuted)),
                  Text(s.cash(p['amount'] as int?), style: Ex.heading(size: 22, color: reversed ? Ex.redInk : Ex.ink)),
                ]),
                const SizedBox(height: 4),
                Text(amountInWords(p['amount'] as int, s.currency), style: Ex.text(size: 12.5, color: kMuted, height: 1.4)),
                if (_balance != null) ...[
                  const SizedBox(height: 12),
                  Line(_balance! > 0 ? 'Still owed' : _balance! < 0 ? 'In credit' : 'Balance', _balance == 0 ? 'Nothing owed' : s.cash(_balance!.abs())),
                ],
                if (reversed) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Reversed${p['why'] != null ? ': ${p['why']}' : ''}. It is not counted.', style: Ex.text(size: 13, color: Ex.redInk))),
                if (p['staff'] != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Received by ${userName(s.db, p['staff'])}', style: Ex.text(size: 12.5, color: kMuted))),
              ]),
            ),
            const SizedBox(height: 14),
            if (p['receipt'] == null && !pending) const Note('The number comes from the school. It shows here as soon as this device is online.', tint: Tint.amber),
            Field(label: 'Paper', child: Wrap(spacing: 8, runSpacing: 8, children: [Toggle('A4', on: _size == ReceiptSize.a4, onTap: () => setState(() => _size = ReceiptSize.a4)), Toggle('A5', on: _size == ReceiptSize.a5, onTap: () => setState(() => _size = ReceiptSize.a5)), Toggle('80 mm roll', on: _size == ReceiptSize.roll, onTap: () => setState(() => _size = ReceiptSize.roll))])),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: pending ? null : () => _build(s, p, print: true), icon: const Icon(Icons.print_outlined, size: 18), label: const Text('Print'), style: FilledButton.styleFrom(minimumSize: const Size(44, 48))),
              OutlinedButton.icon(onPressed: pending ? null : () => _build(s, p, print: false), icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Save as PDF'), style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48))),
              if (canSend && !reversed && !pending)
                OutlinedButton.icon(
                  onPressed: () async {
                    if (!await sure(context, title: 'Send the receipt again?', body: 'The family of ${p['sname']} hears of the receipt ${receiptNumber(s.db, p['receipt'] as int?)} for ${s.cash(p['amount'] as int?)}.', yes: 'Send')) return;
                    s.sync.act('payments', 'printed', PaymentsPrinted(id: p['id'] as List<int>, log: newId(), kind: Int64(3), copy: true), what: 'Sent the receipt again', local: (l) => l.put('printlog', {'id': newId(), 'payment': p['id'], 'kind': 3, 'staff': s.meBytes, 'time': _now(), 'copy': 1}));
                    done('Sent to the family.', offline: !s.sync.online);
                  },
                  icon: const Icon(Icons.send_outlined, size: 18),
                  label: const Text('Send again'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
                ),
            ]),
            Group(title: 'Printed and sent', top: 22, empty: 'Not printed or sent yet.', children: [
              for (final l in log) Item(icon: [Icons.print_outlined, Icons.download_outlined, Icons.send_outlined, Icons.send_outlined][((l['kind'] as int?) ?? 0).clamp(0, 3)], title: ['Printed', 'Saved as a PDF', 'Shared', 'Sent to the family'][((l['kind'] as int?) ?? 0).clamp(0, 3)], meta: '${l['who'] ?? ''} · ${when(l['time'] as int?)}${l['copy'] == 1 ? ' · copy' : ''}'),
            ]),
          ]),
        );
      },
    );
  }
}

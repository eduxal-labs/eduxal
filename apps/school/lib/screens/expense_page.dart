// One expense: what it was, its receipt photo, and reversing it. The receipt is taken or picked, kept on this device
// and sent by itself when online (files/expenses/{id}/receipt). It may be added once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'file_queue.dart';
import 'finance.dart' show reverseExpense;
import 'finance_data.dart';
import 'fin_kit.dart' show tipButton;
import 'fin_spend.dart' show saveVoucher;
import 'office_b_common.dart';

class ExpensePage extends StatelessWidget {
  const ExpensePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final path = 'expenses/$id/receipt';
    return SchoolWatch<({Map<String, Object?>? e, bool reversed, String? cat})>(
      tables: const {'expenses', 'categories'},
      query: (db, s) {
        final e = db.first('SELECT * FROM expenses WHERE id = ?', [bytesOf(id)]);
        return (
          e: e,
          reversed: e != null && db.value('SELECT 1 FROM expenses WHERE reverses = ?', [e['id']]) != null,
          cat: e == null ? null : db.value('SELECT name FROM categories WHERE id = ?', [e['category']]) as String?,
        );
      },
      builder: (context, d) {
        final e = d.e;
        if (e == null) return const AreaPage(title: 'Expense', children: [Note('This expense is not here any more.')]);
        final isReversal = e['reverses'] != null;
        final sent = e['photo'] != null;
        final canPhoto = !isReversal && !sent && s.access.anywhere('expenses', 'photo');
        final canReverse = !isReversal && !d.reversed && s.access.anywhere('expenses', 'reverse');
        return AreaPage(
          title: '${e['payee']}',
          subtitle: '${d.cat ?? ''} · ${when(e['day'] as int?)}',
          tools: [
            tipButton('Payment voucher', Icons.receipt_long_outlined, () => saveVoucher(context, e)),
            if (canReverse) Tip(icon: Icons.undo, label: 'Reverse', onPressed: () => reverseExpense(context, e)),
          ],
          children: [
            Group(title: 'Expense', top: 18, children: [
              Item(icon: Icons.receipt_outlined, title: isReversal ? 'Reversal' : 'Amount', right: '${isReversal ? '−' : ''}${s.cash(e['amount'] as int?)}'),
              Item(icon: Icons.payments_outlined, title: payMethod(e['method']), meta: [if (e['reference'] != null) '${e['reference']}', if (e['note'] != null) '${e['note']}', if (isReversal) 'Reason: ${e['reason']}', if (d.reversed) 'Reversed'].join(' · ')),
            ]),
            if (!isReversal)
              Group(title: 'Receipt', top: 18, children: [
                if (sent) Padding(padding: const EdgeInsets.all(12), child: SchoolPhoto(path: path)),
                if (sent) const Item(icon: Icons.cloud_done_outlined, tint: Tint.teal, title: 'Sent', meta: 'The school has the receipt'),
                if (!sent && !canPhoto) const Item(icon: Icons.image_outlined, tint: Tint.muted, title: 'No receipt photo'),
                if (canPhoto) Item(icon: Icons.add_photo_alternate_outlined, title: 'Add receipt', meta: 'Take or pick a photo. It is sent when you are online.', chevron: true, onTap: () => addReceipt(context, id)),
              ]),
            if (!isReversal) QueuedPhotos(under: path, title: 'Receipt on this device'),
          ],
        );
      },
    );
  }
}

Future<void> addReceipt(BuildContext context, String id) async {
  final s = School.of(context);
  final bytes = await choosePhoto(context, title: 'Receipt');
  if (bytes == null) return;
  await queuePhoto(s.sync, 'expenses/$id/receipt', bytes, name: 'Receipt.png');
  done(s.sync.online ? 'Receipt is being sent.' : 'Receipt saved. It is sent when you are online.', offline: !s.sync.online);
}

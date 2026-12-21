// Office > Fees: collected and outstanding, credit to apply, fee structures (published ones are
// locked; copy to next term), waivers to approve, M-Pesa prompts that did not go through (send
// again), payment details (M-Pesa channels, for holders of channels.manage) and the latest
// payments (each can be reversed). The sheets and the structure page are in office_b_fees.dart;
// prompts and payment details in mpesa.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_b_common.dart';
import 'office_b_fees.dart';
import 'mpesa.dart';

class FeesData {
  FeesData(this.db);
  final Db db;
  late final term = currentTerm(db);
  late final billed = (db.value('SELECT sum(total - waived) FROM invoices WHERE status != 3') as int?) ?? 0;
  late final _owing = db.first('''SELECT count(DISTINCT student) AS n, coalesce(sum(bal), 0) AS total FROM (
      SELECT i.student, i.total - i.waived - coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) AS bal
      FROM invoices i WHERE i.status IN (0, 1)) WHERE bal > 0''')!;
  late final outstanding = _owing['total'] as int;
  late final owingStudents = _owing['n'] as int;
  late final collected = (db.value('SELECT sum(amount) FROM payments WHERE status != 2') as int?) ?? 0;
  late final toApply = db.select(toApplySql);
  late final credit = db.select('''SELECT p.*, st.name AS sname, p.amount - coalesce((SELECT sum(amount) FROM settlements WHERE payment = p.id), 0) AS free
      FROM payments p JOIN students st ON st.id = p.student WHERE p.status = 1
      AND NOT EXISTS (SELECT 1 FROM invoices i WHERE i.student = p.student AND i.status IN (0, 1)) ORDER BY p.paid DESC''');
  late final failed = db.select(failedRequestsSql, [DateTime.now().millisecondsSinceEpoch - 7 * 86400000]);
  late final channel = db.first('SELECT kind, number, name FROM channels WHERE provider = 0 AND status = 2 ORDER BY "primary" DESC LIMIT 1');
  late final structures = db.select('SELECT st.*, t.name AS tname FROM structures st LEFT JOIN terms t ON t.id = st.term ORDER BY t.starts DESC, st.status, st.name');
  late final waivers = db.select(pendingWaiversSql);
  late final recent = db.select('''SELECT p.*, st.name AS sname FROM payments p LEFT JOIN students st ON st.id = p.student
      ORDER BY p.paid DESC LIMIT 8''');
}

class FeesArea extends StatelessWidget {
  const FeesArea({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<FeesData>(
      tables: const {'invoices', 'payments', 'settlements', 'structures', 'fees', 'waivers', 'requests', 'students', 'terms', 'channels'},
      query: (db, s) => FeesData(db),
      builder: (context, d) {
        final wide = isWide(context);
        final toApplySum = d.toApply.fold<int>(0, (a, p) => a + ((p['free'] as int?) ?? 0));
        final pct = d.billed == 0 ? 0 : (d.collected * 100 / d.billed).round();
        final canRecord = s.access.anywhere('payments', 'cash') || s.access.anywhere('payments', 'bank');
        final canPush = s.access.anywhere('requests', 'push');
        final ch = d.channel;
        final details = s.access.anywhere('channels', 'manage')
            ? Narrow(
                child: Group(
                  title: 'Payment details',
                  children: [
                    Item(
                      icon: Icons.credit_card,
                      tint: ch == null ? Tint.amber : Tint.teal,
                      title: ch == null ? 'No M-Pesa paybill or till yet' : '${ch['kind'] == 1 ? 'Till' : 'Paybill'} ${ch['number']}',
                      meta: ch == null ? 'Add one so guardians get prompts in the app' : '${ch['name']} · where guardians pay',
                      onTap: () => openChannels(context),
                    ),
                  ],
                ),
              )
            : null;
        final waivers = Narrow(
          child: Group(
            title: 'Needs a decision',
            top: wide ? 0 : 22,
            children: [
              if (d.waivers.isNotEmpty)
                Item(
                  icon: Icons.volunteer_activism_outlined,
                  tint: Tint.amber,
                  title: 'Approve ${plural(d.waivers.length, 'waiver')}',
                  meta: joinNames([for (final w in d.waivers) (w['sname'] as String?) ?? '']),
                  action: 'Review',
                  onTap: () => openWaivers(context),
                ),
            ],
          ),
        );
        return AreaPage(
          title: 'Fees',
          subtitle: d.term?.name,
          action: canRecord ? 'Record a payment' : null,
          onAction: () => openRecord(context),
          rail: [waivers, ?details],
          children: [
            const SizedBox(height: 10),
            Tiles([
              TileData('Collected', cashShort(s, d.collected), note: d.billed == 0 ? null : '$pct% of ${cashShort(s, d.billed)}', tint: Tint.teal),
              TileData('Outstanding', cashShort(s, d.outstanding), note: plural(d.owingStudents, 'student'), tint: d.outstanding > 0 ? Tint.amber : Tint.muted),
              TileData(
                'Credit to apply',
                '${d.toApply.length}',
                note: d.toApply.isEmpty ? 'All applied' : cashShort(s, toApplySum),
                tint: d.toApply.isEmpty ? Tint.teal : Tint.amber,
              ),
              TileData(
                'Waivers to approve',
                '${d.waivers.length}',
                note: d.waivers.isEmpty ? 'None waiting' : 'Waiting for you',
                tint: d.waivers.isEmpty ? Tint.muted : Tint.amber,
                onTap: d.waivers.isEmpty ? null : () => openWaivers(context),
              ),
            ]),
            Group(
              title: 'Credit to apply',
              children: [
                for (final p in d.toApply)
                  Item(
                    icon: Icons.link,
                    tint: Tint.amber,
                    title: '${cash(s, p['free'] as int?)} · ${p['sname']}',
                    meta: 'Unused credit and an invoice is open · ${paymentMeta(p)}',
                    action: 'Apply',
                    primary: true,
                    onTap: () => openApply(context, hexOf(p['id'])),
                  ),
              ],
            ),
            if (d.failed.isNotEmpty)
              Group(
                title: 'M-Pesa prompts that did not go through',
                trailing: canPush && d.failed.length > 1 ? TextButton(onPressed: () => resendRequests(context, d.failed), child: const Text('Send all again')) : null,
                children: [
                  for (final r in d.failed)
                    Item(
                      icon: Icons.sms_failed_outlined,
                      tint: Tint.red,
                      title: '${cash(s, r['amount'] as int?)} · ${r['sname'] ?? 'a student'}',
                      meta: '${r['status'] == 4 ? 'No answer' : requestResult(r['result'] as String?)} · ${r['phone']} · ${ago(r['updated'] as int?)}',
                      action: canPush ? 'Send again' : null,
                      onAction: canPush ? () => resendRequests(context, [r]) : null,
                    ),
                ],
              ),
            TableGroup(
              title: 'Fee structures',
              cols: const [Col('Structure', 4), Col('Applies to', 2), Col('Per student', 2), Col('State', 2)],
              empty: 'No fee structures yet.',
              rows: [
                for (final st in d.structures)
                  Row4(
                    [(st['name'] as String?) ?? '', appliesTo(d.db, st), cash(s, perStudent(d.db, st['id'])), structureState(st['status'])],
                    title: (st['name'] as String?) ?? '',
                    meta: '${appliesTo(d.db, st)} · ${cash(s, perStudent(d.db, st['id']))} per student',
                    right: structureState(st['status']),
                    rightTint: st['status'] == 0
                        ? Tint.amber
                        : st['status'] == 1
                        ? Tint.teal
                        : Tint.muted,
                    icon: Icons.receipt_long_outlined,
                    tint: st['status'] == 0 ? Tint.amber : Tint.ink,
                    onTap: () => go(context, StructurePage(id: hexOf(st['id']))),
                  ),
              ],
            ),
            if (d.credit.isNotEmpty)
              Group(
                title: 'Credit held',
                children: [
                  for (final p in d.credit)
                    Item(
                      icon: Icons.savings_outlined,
                      tint: Tint.muted,
                      title: '${cash(s, p['free'] as int?)} · ${p['sname']}',
                      meta: 'Goes to their next invoice · ${paymentMeta(p)}',
                      onTap: () => openPayment(context, hexOf(p['id'])),
                    ),
                ],
              ),
            TableGroup(
              title: 'Latest payments',
              cols: const [Col('Student', 3), Col('Amount', 2), Col('How', 2), Col('Received', 2)],
              empty: 'No payments yet.',
              rows: [
                for (final p in d.recent)
                  Row4(
                    [(p['sname'] as String?) ?? '—', cash(s, p['amount'] as int?), methodName(p['method']), p['status'] == 2 ? 'Reversed' : when(p['paid'] as int?)],
                    title: (p['sname'] as String?) ?? 'Payment',
                    meta: '${methodName(p['method'])} · ${when(p['paid'] as int?)}${p['status'] == 2 ? ' · reversed' : ''}',
                    right: cash(s, p['amount'] as int?),
                    rightTint: p['status'] == 2 ? Tint.muted : Tint.teal,
                    icon: Icons.payments_outlined,
                    tint: p['status'] == 2 ? Tint.muted : Tint.teal,
                    onTap: () => openPayment(context, hexOf(p['id'])),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

AreaSummary feesSummary(SchoolCtx s) {
  final d = FeesData(s.db);
  final a = s.access;
  final count = (a.anywhere('payments', 'apply') ? d.toApply.length : 0) +
      (a.anywhere('waivers', 'approve') ? d.waivers.length : 0) +
      (a.anywhere('structures', 'publish') ? d.structures.where((x) => x['status'] == 0).length : 0) +
      (a.anywhere('requests', 'push') ? d.failed.length : 0);
  final parts = [
    if (d.toApply.isNotEmpty) '${plural(d.toApply.length, 'credit')} to apply',
    if (d.waivers.isNotEmpty) '${plural(d.waivers.length, 'waiver')} to approve',
    if (d.toApply.isEmpty && d.waivers.isEmpty) '${cashShort(s, d.collected)} collected',
  ];
  return AreaSummary(parts.join(' · '), count);
}

/// START screens for this area: fees (record a payment), structure, match (apply credit), waivers, payment,
/// channels (payment details).
void devFees(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'fees':
      openRecord(c);
    case 'structure':
      final st = s.db.first('SELECT id FROM structures ORDER BY (SELECT count(*) FROM invoices i WHERE i.structure = structures.id) DESC LIMIT 1');
      if (st != null) go(c, StructurePage(id: hexOf(st['id'])));
    case 'match':
      final p = s.db.first(toApplySql);
      if (p != null) openApply(c, hexOf(p['id']));
    case 'waivers':
      openWaivers(c);
    case 'payment':
      final p = s.db.first('SELECT id FROM payments WHERE status = 0 ORDER BY paid DESC LIMIT 1');
      if (p != null) openPayment(c, hexOf(p['id']));
    case 'channels':
      openChannels(c);
    case 'channel':
      // the add form on top of the page (in the demo it stops at Save)
      openChannels(c);
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (c.mounted) openChannelForm(c);
      });
  }
}

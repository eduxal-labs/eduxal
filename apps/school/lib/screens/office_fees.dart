// Office > Fees: content and actions only (the numbers live on Home). Tabs: To do (waivers to
// approve, credit to apply, M-Pesa prompts that did not go through), Payments (latest, each can be
// reversed), Owing (send invoices to guardians: one, a class or everyone; invoices_send.dart), Structures (published ones are locked; copy to next term); credit held is listed under Payments. Payment
// details (M-Pesa channels, channels.manage) is an icon button beside the tabs. The sheets and the
// structure page are in office_b_fees.dart; prompts and payment details in mpesa.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart' show devGo;
import 'office_b_common.dart';
import 'office_b_fees.dart';
import 'academics.dart' show scopedTerm;
import 'mpesa.dart';
import 'invoices_send.dart';
import 'fees_edit.dart';
import '../ui/summary.dart' show streamName;

class FeesData {
  FeesData(this.db, [this.scope]);
  final Db db;

  /// The term a term page opened Fees on: structures and payments are then that term's.
  final ({Object? id, String name, int starts, int ends})? scope;
  late final term = scope ?? currentTerm(db);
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
  late final structures = scope == null
      ? db.select('SELECT st.*, t.name AS tname FROM structures st LEFT JOIN terms t ON t.id = st.term ORDER BY t.starts DESC, st.status, st.name')
      : db.select('SELECT st.*, t.name AS tname FROM structures st LEFT JOIN terms t ON t.id = st.term WHERE st.term = ? ORDER BY st.status, st.name', [scope!.id]);
  late final waivers = db.select(pendingWaiversSql);
  late final owed = owing(db);
  late final recent = scope == null
      ? db.select('''SELECT p.*, st.name AS sname FROM payments p LEFT JOIN students st ON st.id = p.student
      ORDER BY p.paid DESC LIMIT 8''')
      : db.select(
          '''SELECT p.*, st.name AS sname FROM payments p LEFT JOIN students st ON st.id = p.student
      WHERE p.paid BETWEEN ? AND ? ORDER BY p.paid DESC LIMIT 200''',
          [scope!.starts, scope!.ends],
        );
}

class FeesArea extends StatefulWidget {
  const FeesArea({super.key, this.tab});

  /// The tab to open on (development START screens).
  final String? tab;
  @override
  State<FeesArea> createState() => _FeesAreaState();
}

/// Fees is content and actions only (the numbers are on Home): tabs for what needs doing, the
/// payments, the fee structures and credit held; payment details is an icon button at the edge.
class _FeesAreaState extends State<FeesArea> {
  late String? _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final scope = scopedTerm(context);
    return SchoolWatch<FeesData>(
      tables: const {'invoices', 'payments', 'settlements', 'structures', 'fees', 'waivers', 'requests', 'students', 'terms', 'channels'},
      query: (db, s) => FeesData(db, scope),
      builder: (context, d) {
        final canRecord = s.access.anywhere('payments', 'cash') || s.access.anywhere('payments', 'bank');
        final canPush = s.access.anywhere('requests', 'push');
        final canCreate = s.access.anywhere('structures', 'create');
        final canCharge = s.access.anywhere('invoices', 'charge');
        final canWaive = s.access.anywhere('waivers', 'create');
        final ch = d.channel;
        final todo = d.waivers.length + d.toApply.length + d.failed.length;
        final tabs = <(String, String)>[
          ('todo', todo > 0 ? 'To do · $todo' : 'To do'),
          ('payments', 'Payments'),
          if (d.owed.isNotEmpty || canCharge || canWaive) ('owing', 'Owing'),
          ('structures', 'Structures'),
        ];
        final tab = _tab != null && tabs.any((t) => t.$1 == _tab) ? _tab! : (todo > 0 ? 'todo' : 'payments');

        final todoBody = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (todo == 0)
              const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Note('Nothing to do. Credit to apply, waivers to approve and M-Pesa prompts that did not go through show here.', tint: Tint.teal),
              ),
            if (d.waivers.isNotEmpty)
              Group(
                title: 'Needs a decision',
                top: 18,
                children: [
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
            Group(
              title: 'Credit to apply',
              top: 18,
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
                top: 18,
                trailing: canPush && d.failed.length > 1
                    ? IconButton.outlined(tooltip: 'Send all again', onPressed: () => resendRequests(context, d.failed), icon: const Icon(LucideIcons.rotateCw, size: 18))
                    : null,
                children: [
                  for (final r in d.failed)
                    Item(
                      icon: Icons.sms_failed_outlined,
                      tint: Tint.red,
                      title: '${cash(s, r['amount'] as int?)} · ${r['sname'] ?? 'a student'}',
                      meta: '${r['status'] == 4 ? 'No answer' : requestResult(r['result'] as String?)} · ${r['phone']} · ${ago(r['updated'] as int?)}',
                      action: canPush ? 'Resend' : null,
                      onAction: canPush ? () => resendRequests(context, [r]) : null,
                    ),
                ],
              ),
          ],
        );
        final paymentsBody = TableGroup(
          title: 'Latest payments',
          top: 18,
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
        );
        final structuresBody = d.structures.isEmpty
            ? EmptyPage(
                icon: Icons.receipt_long_outlined,
                title: 'No fee structures yet',
                body: 'A fee structure lists what students pay for a term. Publish it to invoice every student it applies to.',
                addIcon: canCreate ? LucideIcons.filePlus : null,
                addLabel: canCreate ? 'New fee structure' : null,
                onAdd: canCreate ? () => newStructure(context) : null,
                make: const Make('structures'),
              )
            : TableGroup(
                title: 'Fee structures',
                top: 18,
                cols: const [Col('Structure', 4), Col('Applies to', 2), Col('Per student', 2), Col('State', 2)],
                empty: 'No fee structures yet.',
                rows: [
                  for (final st in d.structures)
                    Row4(
                      [(st['name'] as String?) ?? '', appliesTo(d.db, st), cash(s, perStudent(d.db, st['id'])), st['needs'] == 1 ? 'Needs a term' : structureState(st['status'])],
                      title: (st['name'] as String?) ?? '',
                      meta: '${appliesTo(d.db, st)} · ${cash(s, perStudent(d.db, st['id']))} per student',
                      right: st['needs'] == 1 ? 'Needs a term' : structureState(st['status']),
                      rightTint: st['needs'] == 1
                          ? Tint.red
                          : st['status'] == 0
                          ? Tint.amber
                          : st['status'] == 1
                          ? Tint.teal
                          : Tint.muted,
                      icon: Icons.receipt_long_outlined,
                      tint: st['status'] == 0 ? Tint.amber : Tint.ink,
                      onTap: () => st['needs'] == 1 && s.access.anywhere('structures', 'assign') ? chooseTerm(context, st) : go(context, StructurePage(id: hexOf(st['id']))),
                    ),
                ],
              );
        final creditBody = Group(
          title: 'Credit held',
          top: 18,
          empty: 'No credit held.',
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
        );
        final canSend = s.access.anywhere('invoices', 'send');
        final owingBody = d.owed.isEmpty
            ? EmptyPage(
                icon: Icons.receipt_long_outlined,
                title: 'Nobody owes',
                body: 'Students with an unpaid invoice show here. A one-off charge, like a trip, is its own invoice.',
                addIcon: canCharge ? LucideIcons.filePlus : null,
                addLabel: canCharge ? 'Add a one-off charge' : null,
                onAdd: canCharge ? () => chargeStudent(context) : null,
                make: const Make('invoices'),
              )
            : TableGroup(
                title: 'Owing',
                top: 18,
                cols: const [Col('Student', 3), Col('Class', 2), Col('Owes', 2), Col('Invoice', 2)],
                empty: 'Nobody owes.',
                rows: [
                  for (final o in d.owed)
                    Row4(
                      [o.name, o.stream == null ? 'No class' : streamName(d.db, o.stream!), cash(s, o.balance), sentWords(o.sent)],
                      title: o.name,
                      meta: '${o.stream == null ? 'No class' : streamName(d.db, o.stream!)} · ${sentWords(o.sent)}${o.inApp == 0 ? ' · no guardian in the app' : ''}',
                      right: cash(s, o.balance),
                      rightTint: Tint.red,
                      icon: o.sent == null ? Icons.receipt_long_outlined : Icons.mark_email_read_outlined,
                      tint: o.sent == null ? Tint.amber : Tint.teal,
                      onTap: () => openStudentFees(context, o.student),
                    ),
                ],
              );
        final canChannels = s.access.anywhere('channels', 'manage');
        return AreaPage(
          title: 'Fees',
          subtitle: scope == null ? d.term?.name : null,
          // the + adds to what the tab lists (hidden while the tab is empty: its empty state has the button)
          action: switch (tab) {
            'payments' when canRecord => 'Record a payment',
            'structures' when canCreate && d.structures.isNotEmpty => 'New fee structure',
            'owing' when canCharge && d.owed.isNotEmpty => 'Add a one-off charge',
            _ => null,
          },
          icon: switch (tab) {
            'structures' || 'owing' => LucideIcons.filePlus,
            _ => Icons.add,
          },
          onAction: switch (tab) {
            'structures' => () => newStructure(context),
            'owing' => () => chargeStudent(context),
            _ => () => openRecord(context),
          },
          make: switch (tab) {
            'payments' => const Make('payments'),
            'structures' => const Make('structures'),
            'owing' => const Make('invoices'),
            _ => null,
          },
          tools: [
            if (canWaive && tab == 'owing') IconButton.outlined(tooltip: 'Add a waiver', onPressed: () => newWaiver(context), icon: const Icon(LucideIcons.badgePercent, size: 20)),
            if (canSend && tab == 'owing' && d.owed.isNotEmpty)
              IconButton.outlined(tooltip: 'Send invoices to guardians', onPressed: () => sendMany(context, d.owed), icon: const Icon(LucideIcons.send, size: 20)),
            if (canChannels)
              IconButton.outlined(
                tooltip: ch == null ? 'Add your M-Pesa paybill or till' : 'Payment details · ${ch['kind'] == 1 ? 'Till' : 'Paybill'} ${ch['number']}',
                onPressed: () => openChannels(context),
                icon: Badge(isLabelVisible: ch == null, smallSize: 8, backgroundColor: Tint.amber.fg, child: const Icon(LucideIcons.creditCard, size: 20)),
              ),
          ],
          tabs: Segments<String>(items: tabs, value: tab, onChanged: (v) => setState(() => _tab = v)),
          children: [
            TabBody(
              id: tab,
              child: switch (tab) {
                'todo' => todoBody,
                'structures' => structuresBody,
                'owing' => owingBody,
                // credit held is money already paid, so it sits under the payments
                _ => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [paymentsBody, if (d.credit.isNotEmpty) creditBody]),
              },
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
  final count =
      (a.anywhere('payments', 'apply') ? d.toApply.length : 0) +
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

/// START screens for this area: fees (record a payment), fees-structures, structure, structure-new,
/// structure-draft, student-fees, charge, waiver, match (apply credit), waivers, payment,
/// channels (payment details).
void devFees(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'owing':
      devGo(
        c,
        s,
        Scaffold(
          appBar: AppBar(
            leading: const Center(child: BackSquare(size: 40)),
            leadingWidth: 62,
            title: const Text('Fees'),
          ),
          body: const FeesArea(tab: 'owing'),
        ),
      );
    case 'fees':
      openRecord(c);
    case 'fees-structures':
      devGo(
        c,
        s,
        Scaffold(
          appBar: AppBar(title: const Text('Fees')),
          body: const FeesArea(tab: 'structures'),
        ),
      );
    case 'structure-new':
      newStructure(c);
    case 'structure-draft':
      final st = s.db.first('SELECT id FROM structures WHERE status = 0 LIMIT 1') ?? s.db.first('SELECT id FROM structures LIMIT 1');
      if (st != null) go(c, StructurePage(id: hexOf(st['id'])));
    case 'student-fees':
      final st = s.db.first('SELECT student FROM invoices GROUP BY student ORDER BY count(*) DESC LIMIT 1');
      if (st != null) openStudentFees(c, hexOf(st['student']));
    case 'charge':
      chargeStudent(c);
    case 'waiver':
      newWaiver(c);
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

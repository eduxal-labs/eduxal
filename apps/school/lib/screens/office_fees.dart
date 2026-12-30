// Office > Fees: content and actions only (the numbers live on Home). Tabs: To do (waivers to
// approve, credit to apply, M-Pesa prompts that did not go through), Payments (latest, each can be
// reversed), Owing (send invoices to guardians: one, a class or everyone; invoices_send.dart), Structures (published ones are locked; copy to next term); credit held is listed under Payments. Payment
// details (M-Pesa channels, channels.manage) is an icon button beside the tabs. The sheets and the
// structure page are in office_b_fees.dart; prompts in mpesa.dart; payment details are in Administration > Settings.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/paging.dart';
import '../ui/scope.dart';
import 'office.dart';
import 'office_a_common.dart' show devGo;
import 'office_b_common.dart';
import 'fees_optional.dart' show structureStudents;
import 'office_b_fees.dart';
import 'academics.dart' show scopedTerm;
import 'mpesa.dart';
import 'invoices_send.dart';
import 'fees_edit.dart';
import 'waiver_new.dart' show waiverLasts;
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
  late final structures = scope == null
      ? db.select('SELECT st.*, t.name AS tname FROM structures st LEFT JOIN terms t ON t.id = st.term ORDER BY t.starts DESC, st.status, st.name')
      : db.select('SELECT st.*, t.name AS tname FROM structures st LEFT JOIN terms t ON t.id = st.term WHERE st.term = ? ORDER BY st.status, st.name', [scope!.id]);
  late final waivers = db.select(pendingWaiversSql);
  late final allWaivers = db.select('SELECT w.*, st.name AS sname FROM waivers w JOIN students st ON st.id = w.student ORDER BY w.ended IS NOT NULL, w.kind, st.name');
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

const feesTables = {'invoices', 'payments', 'settlements', 'structures', 'fees', 'waivers', 'requests', 'students', 'terms', 'placements', 'streams'};

/// The sections of Fees this person has, with their names and what each holds.
List<({String key, String label, IconData icon, String meta, int count})> feesSections(FeesData d, SchoolCtx s) {
  final pending = d.waivers.length + d.toApply.length + d.failed.length;
  final canCharge = s.access.anywhere('invoices', 'charge'), canWaive = s.access.anywhere('waivers', 'create');
  final active = d.allWaivers.where((w) => w['ended'] == null && w['staff'] != null).length;
  return [
    (key: 'todo', label: 'Pending', icon: Icons.pending_actions_outlined, meta: pending == 0 ? 'Nothing waiting' : '$pending waiting', count: pending),
    (key: 'payments', label: 'Payments', icon: Icons.payments_outlined, meta: 'Money received', count: 0),
    if (d.owed.isNotEmpty || canCharge || canWaive)
      (key: 'owing', label: 'Invoices', icon: Icons.receipt_long_outlined, meta: d.owed.isEmpty ? 'Nobody owes' : '${plural(d.owed.length, 'student')} owing ${cash(s, d.outstanding)}', count: 0),
    if (d.allWaivers.isNotEmpty || canWaive) (key: 'waivers', label: 'Waivers', icon: LucideIcons.badgePercent, meta: active == 0 ? 'None now' : '$active in force', count: 0),
    (key: 'structures', label: 'Structures', icon: Icons.account_balance_wallet_outlined, meta: d.structures.isEmpty ? 'What students pay' : plural(d.structures.length, 'fee structure'), count: 0),
  ];
}

/// The sections of Fees as a list, each opening on its own (the Fees tab of Finance).
class FeesIndex extends StatelessWidget {
  const FeesIndex({super.key});
  @override
  Widget build(BuildContext context) {
    final scope = scopedTerm(context);
    return SchoolWatch<FeesData>(
      tables: feesTables,
      query: (db, s) => FeesData(db, scope),
      builder: (context, d) => Group(
        title: 'Fees',
        top: 18,
        children: [
          for (final x in feesSections(d, School.of(context)))
            Item(
              key: ValueKey('fees-${x.key}'),
              icon: x.icon,
              tint: x.count > 0 ? Tint.amber : Tint.ink,
              title: x.label,
              meta: x.meta,
              chevron: true,
              onTap: () => go(context, FeesArea(tab: x.key, only: true)),
            ),
        ],
      ),
    );
  }
}

class FeesArea extends StatefulWidget {
  const FeesArea({super.key, this.tab, this.only = false});

  /// Shows [tab] by itself, as opened from the list in Finance.
  final bool only;

  /// The tab to open on (development START screens).
  final String? tab;
  @override
  State<FeesArea> createState() => _FeesAreaState();
}

/// Fees is content and actions only (the numbers are on Home): tabs for what needs doing, the
/// payments, invoices, waivers, the fee structures and credit held.
class _FeesAreaState extends State<FeesArea> {
  late String? _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final scope = scopedTerm(context);
    return SchoolWatch<FeesData>(
      tables: feesTables,
      query: (db, s) => FeesData(db, scope),
      builder: (context, d) {
        final canRecord = s.access.anywhere('payments', 'cash') || s.access.anywhere('payments', 'bank');
        final canPush = s.access.anywhere('requests', 'push');
        final canCreate = s.access.anywhere('structures', 'create');
        final canCharge = s.access.anywhere('invoices', 'charge');
        final canWaive = s.access.anywhere('waivers', 'create');
        final todo = d.waivers.length + d.toApply.length + d.failed.length;
        final sections = feesSections(d, s);
        final tabs = [for (final x in sections) (x.key, x.count > 0 ? '${x.label} · ${x.count}' : x.label)];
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
                    leading: studentFace(p['student'], p['sname']),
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
              ManagedList<Map<String, Object?>>(
                id: 'failed-prompts',
                what: 'prompts',
                specs: [
                  const FilterSpec('why', 'What happened', [('none', 'No answer'), ('refused', 'Refused or failed')]),
                ],
                rowsFor: (f) => [
                  for (final r in d.failed)
                    if (f['why'] == null || (f['why'] == 'none') == (r['status'] == 4)) r,
                ],
                keyOf: (r) => hexOf(r['id']),
                actions: [
                  if (canPush)
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.rotateCw,
                      label: 'Send again',
                      done: 'sent again',
                      batch: (rows) async {
                        return await resendRequests(context, rows) ? bulkTold : bulkCancelled;
                      },
                    ),
                ],
                builder: (context, rows, sel) => Group(
                  title: 'M-Pesa prompts that did not go through',
                  top: 18,
                  trailing: canPush && rows.length > 1 ? IconButton.outlined(tooltip: 'Send all again', onPressed: () => resendRequests(context, rows), icon: const Icon(LucideIcons.rotateCw, size: 18)) : null,
                  children: [
                    for (final r in rows)
                      SelectableItem(
                        id: hexOf(r['id']),
                        item: Item(
                          icon: Icons.sms_failed_outlined,
                          leading: studentFace(r['student'], r['sname']),
                          tint: Tint.red,
                          title: '${cash(s, r['amount'] as int?)} · ${r['sname'] ?? 'a student'}',
                          meta: '${r['status'] == 4 ? 'No answer' : requestResult(r['result'] as String?)} · ${r['phone']} · ${ago(r['updated'] as int?)}',
                          action: canPush ? 'Resend' : null,
                          onAction: canPush ? () => resendRequests(context, [r]) : null,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
        final paymentsBody = ManagedList<Map<String, Object?>>(
          id: 'payments',
          what: 'payments',
          specs: [
            FilterSpec('method', 'How', [for (var i = 0; i < methods.length; i++) ('$i', methods[i])]),
            const FilterSpec('state', 'State', [('kept', 'Received'), ('reversed', 'Reversed')]),
          ],
          rowsFor: (f) => [
            for (final p in d.recent)
              if ((f['method'] == null || '${((p['method'] as int?) ?? 0).clamp(0, 4)}' == f['method']) && (f['state'] == null || (f['state'] == 'reversed') == (p['status'] == 2))) p,
          ],
          keyOf: (p) => hexOf(p['id']),
          empty: const TableGroup(title: 'Latest payments', top: 18, cols: [Col('Student', 3), Col('Amount', 2), Col('How', 2), Col('Received', 2)], empty: 'No payments yet.', rows: []),
          builder: (context, rows, sel) => TableGroup(
            title: 'Latest payments',
            top: 18,
            cols: const [Col('Student', 3), Col('Amount', 2), Col('How', 2), Col('Received', 2)],
            empty: 'No payments yet.',
            rows: [
              for (final p in rows)
                Row4(
                  [(p['sname'] as String?) ?? '—', cash(s, p['amount'] as int?), methodName(p['method']), p['status'] == 2 ? 'Reversed' : when(p['paid'] as int?)],
                  leading: studentFace(p['student'], p['sname'], size: 34),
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
        );
        final structuresBody = d.structures.isEmpty
            ? EmptyPage(
                icon: Icons.receipt_long_outlined,
                title: 'No fee structures yet',
                body: 'A fee structure is what students pay for a term. Publish it to invoice every student it applies to.',
                addIcon: canCreate ? LucideIcons.filePlus : null,
                addLabel: canCreate ? 'New fee structure' : null,
                onAdd: canCreate ? () => newStructure(context) : null,
                make: const Make('structures'),
              )
            : ManagedList<Map<String, Object?>>(
                id: 'structures',
                what: 'fee structures',
                specs: [
                  const FilterSpec('state', 'State', [('0', 'Draft'), ('1', 'Published'), ('2', 'Closed'), ('needs', 'Needs a term')]),
                ],
                rowsFor: (f) => [
                  for (final st in d.structures)
                    if (f['state'] == null || (f['state'] == 'needs' ? st['needs'] == 1 : '${(st['status'] as int?) ?? 0}' == f['state'])) st,
                ],
                keyOf: (st) => hexOf(st['id']),
                actions: [
                  // The same per-row functions the structure's own page runs, so permissions, the offline queue and the history are the same.
                  if (s.access.anywhere('structures', 'publish'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.send,
                      label: 'Publish',
                      done: 'published',
                      reason: (st) => structurePublishProblem(s, st) ?? (s.access.can('structures', 'publish', structurePlaces(st)) ? null : 'you may not publish it'),
                      ask: BulkAsk(title: 'Publish these fee structures? An invoice is made for every student each applies to, guardians see them, and they cannot be edited afterwards.', yes: 'Publish', names: (st) => '${st['name']}: ${appliesTo(d.db, st)}, ${cash(s, perStudent(d.db, st['id']))} each'),
                      total: (rows) => cash(s, [for (final st in rows) perStudent(d.db, st['id']) * structureStudents(d.db, st).length].fold<int>(0, (a, b) => a + b)),
                      run: (st) async {
                        publishStructureNow(s, structureWithLines(d.db, st), const {});
                        return null;
                      },
                    ),
                  if (s.access.anywhere('structures', 'close'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.circleStop,
                      label: 'Close',
                      danger: true,
                      done: 'closed',
                      reason: (st) => ((st['status'] as int?) ?? 0) >= 2 ? 'already closed' : (s.access.can('structures', 'close', structurePlaces(st)) ? null : 'you may not close it'),
                      ask: BulkAsk(title: 'Close these fee structures? No more invoices are made from them, also not for students who join later. Drafts are discarded. Invoices already made stay.', yes: 'Close', names: (st) => '${st['name']}: ${structureState(st['status'])}'),
                      run: (st) async {
                        closeStructureNow(s, st);
                        return null;
                      },
                    ),
                ],
                builder: (context, rows, sel) => TableGroup(
                  title: 'Fee structures',
                  top: 18,
                  cols: const [Col('Structure', 4), Col('Applies to', 2), Col('Per student', 2), Col('State', 2)],
                  empty: 'No fee structures yet.',
                  rows: [
                    for (final st in rows)
                      Row4(
                        [(st['name'] as String?) ?? '', appliesTo(d.db, st), cash(s, perStudent(d.db, st['id'])), st['needs'] == 1 ? 'Needs a term' : structureState(st['status'])],
                        id: hexOf(st['id']),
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
                ),
              );
        final creditBody = Group(
          title: 'Credit held',
          top: 18,
          empty: 'No credit held.',
          children: [
            for (final p in d.credit)
              Item(
                icon: Icons.savings_outlined,
                leading: studentFace(p['student'], p['sname']),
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
            : ManagedList<Owing>(
                id: 'owing',
                what: 'students',
                specs: [
                  FilterSpec('class', 'Class', [for (final c in {for (final o in d.owed) if (o.stream != null) o.stream!: streamName(d.db, o.stream!)}.entries) (c.key, c.value)]),
                  const FilterSpec('sent', 'Invoice', [('never', 'Not sent yet'), ('sent', 'Sent')]),
                  const FilterSpec('app', 'Guardian', [('no', 'None in the app')]),
                ],
                rowsFor: (f) => [
                  for (final o in d.owed)
                    if ((f['class'] == null || o.stream == f['class']) && (f['sent'] == null || (f['sent'] == 'never') == (o.sent == null)) && (f['app'] == null || o.inApp == 0)) o,
                ],
                keyOf: (o) => o.student,
                actions: [
                  if (canSend)
                    BulkAction<Owing>(
                      icon: LucideIcons.send,
                      label: 'Send invoice',
                      done: 'sent',
                      reason: (o) => o.sendable.isEmpty ? 'sent in the last 6 hours' : null,
                      ask: BulkAsk(title: 'Send these invoices?', yes: 'Send', names: (o) => o.name),
                      total: (rows) => s.cash(rows.fold<int>(0, (t, o) => t + o.balance)),
                      batch: (rows) async {
                        sendInvoices(s, rows);
                        return null;
                      },
                    ),
                ],
                builder: (context, all, sel) => Paged<Owing>(
                  rows: all,
                  build: (rows) => TableGroup(
                  title: 'Unpaid',
                  top: 18,
                  cols: const [Col('Student', 3), Col('Class', 2), Col('Owes', 2), Col('Invoice', 2)],
                  empty: 'Nobody owes.',
                  rows: [
                    for (final o in rows)
                      Row4(
                        [o.name, o.stream == null ? 'No class' : streamName(d.db, o.stream!), cash(s, o.balance), sentWords(o.sent)],
                        id: o.student,
                        leading: studentFace(bytesOf(o.student), o.name, size: 34),
                        title: o.name,
                        meta: '${o.stream == null ? 'No class' : streamName(d.db, o.stream!)} · ${sentWords(o.sent)}${o.inApp == 0 ? ' · no guardian in the app' : ''}',
                        right: cash(s, o.balance),
                        rightTint: Tint.red,
                        icon: o.sent == null ? Icons.receipt_long_outlined : Icons.mark_email_read_outlined,
                        tint: o.sent == null ? Tint.amber : Tint.teal,
                        onTap: () => openStudentFees(context, o.student),
                      ),
                  ],
                  ),
                ),
              );
        return AreaPage(
          title: widget.only ? sections.firstWhere((x) => x.key == tab).label : 'Fees',
          subtitle: scope == null ? d.term?.name : null,
          // the + adds to what the tab lists (hidden while the tab is empty: its empty state has the button)
          action: switch (tab) {
            'payments' when canRecord => 'Record a payment',
            'structures' when canCreate && d.structures.isNotEmpty => 'New fee structure',
            'owing' when canCharge && d.owed.isNotEmpty => 'Add a one-off charge',
            'waivers' when canWaive && d.allWaivers.isNotEmpty => 'Add a waiver',
            _ => null,
          },
          icon: switch (tab) {
            'structures' || 'owing' => LucideIcons.filePlus,
            _ => Icons.add,
          },
          onAction: switch (tab) {
            'structures' => () => newStructure(context),
            'owing' => () => chargeStudent(context),
            'waivers' => () => newWaiver(context),
            _ => () => openRecord(context),
          },
          make: switch (tab) {
            'payments' => const Make('payments'),
            'structures' => const Make('structures'),
            'owing' => const Make('invoices'),
            'waivers' => const Make('waivers'),
            _ => null,
          },
          tools: [
            if (canWaive && tab == 'owing') IconButton.outlined(tooltip: 'Add a waiver', onPressed: () => newWaiver(context), icon: const Icon(LucideIcons.badgePercent, size: 20)),
            if (canSend && tab == 'owing' && d.owed.isNotEmpty)
              IconButton.outlined(tooltip: 'Send invoices to guardians', onPressed: () => sendMany(context, d.owed), icon: const Icon(LucideIcons.send, size: 20)),
          ],
          tabs: widget.only ? null : Segments<String>(items: tabs, value: tab, onChanged: (v) => setState(() => _tab = v)),
          children: [
            TabBody(
              id: tab,
              child: switch (tab) {
                'todo' => todoBody,
                'structures' => structuresBody,
                'owing' => owingBody,
                'waivers' => waiversSection(context, d, canWaive),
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

/// Everyone who has a waiver, by its kind, with how much it is and how long it lasts; the ended ones last.
Widget waiversSection(BuildContext context, FeesData d, bool canWaive) {
  final s = School.of(context);
  if (d.allWaivers.isEmpty) {
    return EmptyPage(
      icon: LucideIcons.badgePercent,
      title: 'No waivers yet',
      body: 'Discounts, bursaries and sponsorships show here, with the students who have them.',
      addIcon: canWaive ? LucideIcons.badgePercent : null,
      addLabel: canWaive ? 'Add a waiver' : null,
      onAdd: canWaive ? () => newWaiver(context) : null,
      make: const Make('waivers'),
    );
  }
  Row4 row(Map<String, Object?> w) {
    final (state, tint) = w['ended'] != null
        ? ('Ended', Tint.muted)
        : w['staff'] == null
        ? ('Pending', Tint.amber)
        : ('In force', Tint.teal);
    final what = waiverLine(s, w, kind: w['ended'] != null), lasts = waiverLasts(d.db, w), name = (w['sname'] as String?) ?? '';
    return Row4(
      [name, what, lasts, state],
      leading: studentFace(w['student'], name, size: 34),
      id: w['ended'] == null ? hexOf(w['id']) : null,
      title: name,
      meta: '$what · $lasts',
      right: state,
      rightTint: tint,
      icon: Icons.volunteer_activism_outlined,
      tint: tint,
      onTap: () => openStudentFees(context, hexOf(w['student'])),
    );
  }

  Widget table(String title, List<Map<String, Object?>> rows, double top) => TableGroup(
    title: '$title · ${rows.length}',
    top: top,
    cols: const [Col('Student', 3), Col('Waiver', 3), Col('Lasts', 2), Col('State', 2)],
    rows: [for (final w in rows) row(w)],
    empty: 'None.',
  );
  return ManagedList<Map<String, Object?>>(
    id: 'waivers',
    what: 'waivers',
    specs: [
      FilterSpec('kind', 'Kind', [for (var i = 0; i < waiverKinds.length; i++) ('$i', waiverKinds[i])]),
      const FilterSpec('state', 'State', [('force', 'In force'), ('pending', 'Pending'), ('ended', 'Ended')]),
    ],
    rowsFor: (f) => [
      for (final w in d.allWaivers)
        if ((f['kind'] == null || '${((w['kind'] as int?) ?? 0).clamp(0, 3)}' == f['kind']) &&
            (f['state'] == null || f['state'] == (w['ended'] != null ? 'ended' : (w['staff'] == null ? 'pending' : 'force'))))
          w,
    ],
    keyOf: (w) => hexOf(w['id']),
    actions: [
      if (s.access.anywhere('waivers', 'approve'))
        BulkAction<Map<String, Object?>>(
          icon: Icons.check,
          label: 'Approve',
          done: 'approved',
          reason: (w) => w['ended'] != null ? 'ended' : (w['staff'] != null ? 'already in force' : null),
          ask: BulkAsk(title: 'Approve these waivers? They come off open invoices, and guardians see the new balance.', yes: 'Approve', names: (w) => '${w['sname']}: ${waiverLine(s, w)}'),
          run: (w) async {
            approveWaiverNow(s, w, '${w['sname']}');
            return null;
          },
        ),
      if (s.access.anywhere('waivers', 'delete'))
        BulkAction<Map<String, Object?>>(
          icon: LucideIcons.trash2,
          label: 'Delete',
          danger: true,
          done: 'deleted',
          reason: (w) => w['ended'] != null ? 'already ended, it stays on record' : (w['staff'] != null ? 'in force: end it instead' : null),
          ask: BulkAsk(title: 'Delete these waivers? They were never approved, so no invoice changes.', yes: 'Delete', names: (w) => '${w['sname']}: ${waiverLine(s, w)}'),
          run: (w) async {
            deleteWaiverNow(s, w, '${w['sname']}');
            return null;
          },
        ),
      if (s.access.anywhere('waivers', 'end'))
        BulkAction<Map<String, Object?>>(
          icon: LucideIcons.circleStop,
          label: 'End',
          danger: true,
          done: 'ended',
          reason: (w) => w['ended'] != null ? 'already ended' : (w['staff'] == null ? 'not approved yet' : null),
          ask: BulkAsk(title: 'End these waivers? Open invoices go back to the full amount.', yes: 'End', names: (w) => '${w['sname']}: ${waiverLine(s, w)}'),
          run: (w) async {
            endWaiverNow(s, w, '${w['sname']}');
            return null;
          },
        ),
    ],
    builder: (context, shown, sel) {
      final open = [for (final w in shown) if (w['ended'] == null) w], ended = [for (final w in shown) if (w['ended'] != null) w];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (open.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: Note('No waiver is in force now.', tint: Tint.muted),
            ),
          for (var k = 0; k < waiverKinds.length; k++)
            if ([for (final w in open) if (((w['kind'] as int?) ?? 0).clamp(0, 3) == k) w] case final rows when rows.isNotEmpty) table(waiverKinds[k], rows, 18),
          if (ended.isNotEmpty) table('Ended', ended, 22),
        ],
      );
    },
  );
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

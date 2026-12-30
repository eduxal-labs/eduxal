// Fees: the data and the sheets behind Office > Fees. Applying a payment's unused credit
// (payments.status 1) to one of its student's open invoices (every payment has a student);
// recording cash or bank payments; one payment with Reverse; approving waivers; one fee
// structure with its lines.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/access.dart' show Place, Scope;
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'fees_edit.dart';
import 'fees_optional.dart';

const methods = ['Cash', 'M-Pesa', 'Bank transfer', 'Cheque', 'Sponsor'];
String methodName(Object? m) => methods[((m as int?) ?? 0).clamp(0, 4)];

const waiverKinds = ['Discount', 'School sponsorship', 'Bursary', 'Outside sponsor'];

/// An invoice that still has something to pay.
class OpenInvoice {
  const OpenInvoice(this.id, this.number, this.balance, this.due, this.name, this.settled);
  final Object? id;
  final int number;
  final int balance;
  final int due;
  final String name;
  final int settled;
}

List<OpenInvoice> openInvoices(Db db, Object? student) => [
  for (final r in db.select(
    '''SELECT i.id, i.number, i.total, i.waived, i.due, s.name, coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) AS paid
       FROM invoices i LEFT JOIN structures s ON s.id = i.structure WHERE i.student = ? AND i.status IN (0, 1) ORDER BY i.due''',
    [student],
  ))
    if (((r['total'] as int?) ?? 0) - ((r['waived'] as int?) ?? 0) - (r['paid'] as int) > 0)
      OpenInvoice(
        r['id'],
        (r['number'] as int?) ?? 0,
        ((r['total'] as int?) ?? 0) - ((r['waived'] as int?) ?? 0) - (r['paid'] as int),
        (r['due'] as int?) ?? 0,
        (r['name'] as String?) ?? 'Invoice',
        r['paid'] as int,
      ),
];

/// Local effect of money landing on an invoice: the settlement row and the invoice's state.
void settleLocal(Local l, Db db, OpenInvoice inv, Object? payment, int amount) {
  final put = amount > inv.balance ? inv.balance : amount;
  l.put('settlements', {'payment': payment, 'invoice': inv.id, 'amount': put, 'created': DateTime.now().millisecondsSinceEpoch});
  upd(l, db, 'invoices', {'id': inv.id, 'status': put >= inv.balance ? 2 : 1, 'settled': inv.settled + put, 'updated': DateTime.now().millisecondsSinceEpoch});
}

/// Payments with unused credit (status 1) whose student owes on an open invoice. Every payment
/// has a student; credit is applied to one of that student's invoices.
const toApplySql = '''SELECT p.*, st.name AS sname, p.amount - coalesce((SELECT sum(amount) FROM settlements WHERE payment = p.id), 0) AS free
  FROM payments p JOIN students st ON st.id = p.student
  WHERE p.status = 1 AND EXISTS (SELECT 1 FROM invoices i WHERE i.student = p.student AND i.status IN (0, 1)) ORDER BY p.paid DESC''';

String paymentTitle(SchoolCtx s, Map<String, Object?> p) => '${cash(s, p['amount'] as int?)} · ${methodName(p['method'])}';
String paymentMeta(Map<String, Object?> p) => [
  if ((p['reference'] as String?)?.isNotEmpty == true) 'Ref "${p['reference']}"',
  if ((p['payer'] as String?)?.isNotEmpty == true) '${p['payer']}',
  when(p['paid'] as int?),
].join(' · ');

/// Apply a payment's unused credit to one of its student's open invoices.
Future<void> openApply(BuildContext context, String payment) {
  final s = School.of(context);
  final p = s.db.first(
    '''SELECT p.*, st.name AS sname, p.amount - coalesce((SELECT sum(amount) FROM settlements WHERE payment = p.id), 0) AS free
      FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.id = ?''',
    [bytesOf(payment)],
  );
  if (p == null) return Future.value();
  return sheet<void>(
    context,
    title: 'Apply ${cash(s, p['free'] as int?)} credit',
    builder: (c) => _ApplySheet(payment: p),
  );
}

class _ApplySheet extends StatefulWidget {
  const _ApplySheet({required this.payment});
  final Map<String, Object?> payment;
  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  int pick = 0;

  void _save(OpenInvoice inv) {
    final s = School.of(context);
    final p = widget.payment;
    final name = (p['sname'] as String?) ?? 'the student';
    final free = (p['free'] as int?) ?? 0;
    s.sync.act(
      'payments',
      'apply',
      PaymentsApply(id: p['id'] as List<int>, invoice: inv.id as List<int>),
      what: 'Applied ${cash(s, free)} credit to invoice ${inv.number} for $name',
      local: (l) {
        upd(l, s.db, 'payments', {'id': p['id'], 'status': free <= inv.balance ? 0 : 1});
        settleLocal(l, s.db, inv, p['id'], free);
      },
    );
    Navigator.of(context).pop();
    final left = inv.balance - free;
    done('Applied to invoice ${inv.number}. ${left > 0 ? 'Balance now ${cash(s, left)}.' : 'It is paid.'}', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final p = widget.payment;
    final list = openInvoices(s.db, p['student']);
    final chosen = pick < list.length ? list[pick] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('For', (p['sname'] as String?) ?? ''),
        if ((p['reference'] as String?)?.isNotEmpty == true) Line('Reference', '${p['reference']}'),
        Line('Received', '${when(p['paid'] as int?)} · ${methodName(p['method'])}'),
        const SubTitle('Which invoice?'),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Nothing is owed right now. The credit goes to their next invoice.', style: Ex.text(size: 13.5, color: kMuted)),
          ),
        for (var i = 0; i < list.length; i++)
          Choice(
            title: 'Invoice ${list[i].number} · ${list[i].name}',
            meta: 'owes ${cash(s, list[i].balance)} · due ${longDate(list[i].due)}',
            selected: pick == i,
            onTap: () => setState(() => pick = i),
          ),
        SheetButtons(primary: chosen == null ? 'Keep' : 'Apply', onPrimary: chosen == null ? () => Navigator.of(context).pop() : () => _save(chosen)),
      ],
    );
  }
}

/// Record cash, a bank transfer or a cheque. Goes on the student's oldest open invoice.
Future<void> openRecord(BuildContext context, {StudentHit? student}) => sheet<void>(
  context,
  title: 'Record a payment',
  builder: (c) => _RecordSheet(student: student),
);

class _RecordSheet extends StatefulWidget {
  const _RecordSheet({this.student});
  final StudentHit? student;
  @override
  State<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<_RecordSheet> {
  int method = 0;
  StudentHit? student;
  final amount = TextEditingController();
  final payer = TextEditingController();
  final reference = TextEditingController();

  @override
  void initState() {
    super.initState();
    student = widget.student;
  }

  @override
  void dispose() {
    amount.dispose();
    payer.dispose();
    reference.dispose();
    super.dispose();
  }

  int get cents => ((double.tryParse(amount.text.replaceAll(',', '').trim()) ?? 0) * 100).round();
  bool get ok => student != null && cents > 0 && (method == 0 || reference.text.trim().isNotEmpty);

  void _save() {
    final s = School.of(context);
    final st = student!;
    final inv = openInvoices(s.db, bytesOf(st.id)).firstOrNull;
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    final c = cents;
    final args = method == 0
        ? PaymentsCash(
            id: id,
            student: bytesOf(st.id),
            amount: Int64(c),
            payer: payer.text.trim().isEmpty ? null : payer.text.trim(),
            paid: Int64(now),
            invoice: inv?.id as List<int>?,
          )
        : PaymentsBank(
            id: id,
            student: bytesOf(st.id),
            amount: Int64(c),
            payer: payer.text.trim().isEmpty ? null : payer.text.trim(),
            paid: Int64(now),
            invoice: inv?.id as List<int>?,
            method: Int64(method),
            reference: reference.text.trim(),
          );
    s.sync.act(
      'payments',
      method == 0 ? 'cash' : 'bank',
      args,
      what: 'Recorded ${cash(s, c)} ${methodName(method).toLowerCase()} for ${st.name}',
      local: (l) {
        l.put('payments', {
          'id': id,
          'student': bytesOf(st.id),
          'amount': c,
          'method': method,
          'reference': method == 0 ? null : reference.text.trim(),
          'payer': payer.text.trim().isEmpty ? null : payer.text.trim(),
          'paid': now,
          'staff': s.meBytes,
          'status': inv == null || c > inv.balance ? 1 : 0,
          'created': now,
        });
        if (inv != null) settleLocal(l, s.db, inv, id, c);
      },
    );
    Navigator.of(context).pop();
    done('${cash(s, c)} recorded for ${st.name}.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final inv = student == null ? null : openInvoices(s.db, bytesOf(student!.id)).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Field(
          label: 'How it was paid',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in [0, 2, 3]) Toggle(methods[m], on: method == m, onTap: () => setState(() => method = m)),
            ],
          ),
        ),
        Field(
          label: 'Student',
          hint: student == null
              ? null
              : inv == null
              ? 'Owes nothing now: it is kept as credit.'
              : 'Goes to invoice ${inv.number} · owes ${cash(s, inv.balance)}',
          child: PickField(
            value: student == null ? null : '${student!.name} · ${student!.line}',
            placeholder: 'Choose a student',
            icon: Icons.search,
            onTap: () async {
              final h = await pickStudent(context);
              if (h != null) setState(() => student = h);
            },
          ),
        ),
        Field(
          label: 'Amount',
          child: TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: box(prefix: s.currency, hint: '0'),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Field(
          label: 'Paid by',
          hint: 'Name or phone, for the receipt',
          child: TextField(controller: payer, decoration: box()),
        ),
        if (method != 0)
          Field(
            label: method == 3 ? 'Cheque number' : 'Bank reference',
            child: TextField(controller: reference, decoration: box(), onChanged: (_) => setState(() {})),
          ),
        SheetButtons(primary: 'Record', onPrimary: ok ? _save : null),
      ],
    );
  }
}

/// One payment: details, apply unused credit and reverse.
Future<void> openPayment(BuildContext context, String payment) {
  final s = School.of(context);
  final p = s.db.first('SELECT p.*, st.name AS sname FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.id = ?', [bytesOf(payment)]);
  if (p == null) return Future.value();
  final canApply = p['status'] == 1 && openInvoices(s.db, p['student']).isNotEmpty && s.access.anywhere('payments', 'apply');
  final canReverse = p['status'] != 2 && s.access.anywhere('payments', 'reverse');
  return sheet<void>(
    context,
    title: paymentTitle(s, p),
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('For', (p['sname'] as String?) ?? ''),
        if ((p['reference'] as String?)?.isNotEmpty == true) Line('Reference', '${p['reference']}'),
        if ((p['payer'] as String?)?.isNotEmpty == true) Line('Paid by', '${p['payer']}'),
        Line('Received', '${when(p['paid'] as int?)} · ${methodName(p['method'])}'),
        if (p['staff'] != null) Line('Recorded by', userName(s.db, p['staff'])),
        Line('State', switch (p['status']) {
          0 => 'On the invoice',
          1 => 'Held as credit',
          _ => 'Reversed',
        }),
        if (canApply)
          SheetButtons(
            primary: 'Apply',
            onPrimary: () {
              Navigator.of(c).pop();
              openApply(context, payment);
            },
          ),
        if (canReverse)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: Ex.redInk),
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Reverse'),
              onPressed: () async {
                final nav = Navigator.of(c);
                if (await reversePayment(c, p)) nav.pop();
              },
            ),
          ),
      ],
    ),
  );
}

Future<bool> reversePayment(BuildContext context, Map<String, Object?> p) async {
  final s = School.of(context);
  final who = (p['sname'] as String?) ?? 'the student';
  final ok = await confirm(
    context,
    title: 'Reverse ${cash(s, p['amount'] as int?)}?',
    body: 'It is taken off $who and the invoice owes it again. Use this for a payment recorded by mistake or a bounced cheque. It cannot be undone.',
    yes: 'Reverse',
    danger: true,
  );
  if (!ok) return false;
  s.sync.act(
    'payments',
    'reverse',
    PaymentsReverse(id: p['id'] as List<int>),
    what: 'Reversed ${cash(s, p['amount'] as int?)} from $who',
    local: (l) {
      upd(l, s.db, 'payments', {'id': p['id'], 'status': 2});
      for (final st in s.db.select('SELECT invoice, amount FROM settlements WHERE payment = ?', [p['id']])) {
        final inv = s.db.first('SELECT settled FROM invoices WHERE id = ?', [st['invoice']]);
        l.remove('settlements', {'payment': p['id'], 'invoice': st['invoice']});
        final left = (((inv?['settled'] as int?) ?? 0) - ((st['amount'] as int?) ?? 0)).clamp(0, 1 << 62);
        upd(l, s.db, 'invoices', {'id': st['invoice'], 'status': left > 0 ? 1 : 0, 'settled': left});
      }
    },
  );
  done('Payment reversed.', offline: !s.sync.online);
  return true;
}

/// Waivers waiting for approval: approve the chosen ones, or reject them.
const pendingWaiversSql = '''SELECT w.*, st.name AS sname FROM waivers w JOIN students st ON st.id = w.student
  WHERE w.staff IS NULL AND w.ended IS NULL ORDER BY w.created''';

String waiverLine(SchoolCtx s, Map<String, Object?> w, {bool kind = true}) {
  final what = w['percent'] != null
      ? '${w['percent']}% of ${(w['line'] as String?)?.toLowerCase() ?? 'the invoice'}'
      : '${cash(s, w['amount'] as int?)} off ${(w['line'] as String?)?.toLowerCase() ?? 'the invoice'}';
  return [
    what,
    if (kind) waiverKinds[((w['kind'] as int?) ?? 0).clamp(0, 3)],
    if ((w['sponsor'] as String?)?.isNotEmpty == true) 'sponsor: ${w['sponsor']}',
    if ((w['reason'] as String?)?.isNotEmpty == true && w['reason'] != waiverKinds[((w['kind'] as int?) ?? 0).clamp(0, 3)]) '${w['reason']}',
  ].join(' · ');
}

Future<void> openWaivers(BuildContext context) {
  final s = School.of(context);
  final n = s.db.count('SELECT count(*) FROM ($pendingWaiversSql)');
  return sheet<void>(context, title: 'Approve ${plural(n, 'waiver')}', builder: (c) => const _WaiversSheet());
}

class _WaiversSheet extends StatefulWidget {
  const _WaiversSheet();
  @override
  State<_WaiversSheet> createState() => _WaiversSheetState();
}

class _WaiversSheetState extends State<_WaiversSheet> {
  Set<String>? chosen;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final list = s.db.select(pendingWaiversSql);
    chosen ??= {for (final w in list) hexOf(w['id'])};
    final picked = list.where((w) => chosen!.contains(hexOf(w['id']))).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isEmpty) Text('No waivers are waiting.', style: Ex.text(size: 14, color: kMuted)),
        if (list.isNotEmpty) const SubTitle('Waivers', top: 0),
        for (final w in list)
          Choice(
            check: true,
            title: (w['sname'] as String?) ?? '',
            meta: '${waiverLine(s, w)} · asked ${ago(w['created'] as int?)}',
            selected: chosen!.contains(hexOf(w['id'])),
            onTap: () => setState(() => chosen!.contains(hexOf(w['id'])) ? chosen!.remove(hexOf(w['id'])) : chosen!.add(hexOf(w['id']))),
          ),
        if (list.isNotEmpty) const Note('Approved waivers come off the invoices they cover. Guardians see the new balance.', tint: Tint.muted),
        if (list.isNotEmpty)
          SheetButtons(
            primary: 'Approve',
            onPrimary: picked.isEmpty ? null : () => _approve(picked),
            secondary: 'Reject',
            onSecondary: picked.isEmpty ? null : () => _reject(picked),
          ),
      ],
    );
  }

  Future<void> _approve(List<Map<String, Object?>> picked) async {
    final s = School.of(context);
    // guardians see the new balance at once: confirm first (requirements section 7)
    final ok = await confirm(
      context,
      title: 'Approve ${plural(picked.length, 'waiver')}?',
      body: 'They come off the invoices they cover, and guardians see the new balance.',
      yes: 'Approve',
    );
    if (!ok || !mounted) return;
    for (final w in picked) {
      approveWaiverNow(s, w, '${w['sname']}');
    }
    Navigator.of(context).pop();
    done('${plural(picked.length, 'waiver')} approved. Invoices are being updated.', offline: !s.sync.online);
  }

  Future<void> _reject(List<Map<String, Object?>> picked) async {
    final s = School.of(context);
    final nav = Navigator.of(context);
    final ok = await confirm(
      context,
      title: 'Reject ${plural(picked.length, 'waiver')}?',
      body: 'They are deleted. Whoever asked for them can ask again.',
      yes: 'Reject',
      danger: true,
    );
    if (!ok) return;
    for (final w in picked) {
      s.sync.act(
        'waivers',
        'delete',
        WaiversDelete(id: w['id'] as List<int>),
        what: 'Rejected a waiver for ${w['sname']}',
        local: (l) => l.remove('waivers', {'id': w['id']}),
      );
    }
    nav.pop();
    done('${plural(picked.length, 'waiver')} rejected.', offline: !s.sync.online);
  }
}

// ---------- structures ----------

const _structureStates = ['Draft', 'Published', 'Closed'];
String structureState(Object? s) => _structureStates[((s as int?) ?? 0).clamp(0, 2)];

/// The grades a structure is for: the ones it lists, or its single one.
List<List<int>> structureGrades(Map<String, Object?> st) => switch (st['grades']) {
  final String many when many.isNotEmpty => [for (final g in many.split(',')) bytesOf(g)],
  _ => [st['object'] as List<int>],
};

String appliesTo(Db db, Map<String, Object?> st) => switch (st['resource']) {
  1 => _together([for (final g in structureGrades(st)) (db.value('SELECT name FROM grades WHERE id = ?', [g]) as String?) ?? 'A grade']),
  2 => streamLabel(db, st['object']),
  _ => 'Whole school',
};

String _together(List<String> names) => names.length < 2 ? names.join() : '${names.take(names.length - 1).join(', ')} and ${names.last}';

/// Active students a published structure applies to who have no invoice from it yet: those who
/// joined after it was published (the engine's `targeted`, less those already invoiced).
int uninvoiced(Db db, Map<String, Object?> st) {
  if (chosenOnly(db, st['id'])) return 0; // they are chosen one by one
  const open = 'NOT EXISTS (SELECT 1 FROM invoices i WHERE i.student = t.id AND i.structure = ?)';
  final on = st['resource'] == 1 ? structureGrades(st) : [st['object']];
  return switch (st['resource']) {
    0 || null => db.count('SELECT count(*) FROM students t WHERE t.status = 0 AND $open', [st['id']]),
    _ => db.count(
      '''SELECT count(DISTINCT t.id) FROM placements p JOIN streams s ON s.id = p.stream JOIN students t ON t.id = p.student
         WHERE p."left" IS NULL AND t.status = 0 AND ${st['resource'] == 1 ? 's.grade' : 's.id'} IN (${on.map((_) => '?').join(', ')}) AND $open''',
      [...on, st['id']],
    ),
  };
}

/// What each student pays: the required lines, or all of it when nothing is required (each student chosen for it pays that).
int perStudent(Db db, Object? structure) =>
    (db.value('SELECT coalesce(sum(CASE WHEN optional = 0 THEN amount END), sum(amount)) FROM fees WHERE structure = ?', [structure]) as int?) ?? 0;

/// Where a structure sits, for the school's permissions: its grades, its class, or the whole school.
List<Place> structurePlaces(Map<String, Object?> st) => switch (st['resource']) {
  1 => [for (final g in structureGrades(st)) (scope: Scope.grade, object: hexOf(g))],
  2 => [(scope: Scope.stream, object: hexOf(st['object']))],
  _ => const [],
};

/// structures.publish with its local change (the caller asked first). [to]: the students chosen, for a structure that is not required.
void publishStructureNow(SchoolCtx s, Map<String, Object?> st, Set<String> to) => s.sync.act(
  'structures',
  'publish',
  StructuresPublish(id: st['id'] as List<int>, students: [for (final x in to) bytesOf(x)]),
  what: 'Published ${st['name']}',
  local: (l) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final left = to.isEmpty ? const <String>{} : takers(s.db, st['id']).difference(to);
    upd(l, s.db, 'structures', {'id': st['id'], 'status': 1, 'updated': now});
    for (final f in to.isEmpty ? const <Map<String, Object?>>[] : st['lines'] as List<Map<String, Object?>>) {
      for (final x in to) {
        l.put('choices', {'student': bytesOf(x), 'fee': f['id'], 'created': now});
      }
      for (final x in left) {
        l.remove('choices', {'student': bytesOf(x), 'fee': f['id']});
      }
    }
  },
);

/// structures.close with its local change (the caller asked first). A draft is closed the same way: it is discarded.
void closeStructureNow(SchoolCtx s, Map<String, Object?> st) => s.sync.act(
  'structures',
  'close',
  StructuresClose(id: st['id'] as List<int>),
  what: 'Closed ${st['name']}',
  local: (l) => upd(l, s.db, 'structures', {'id': st['id'], 'status': 2}),
);

/// Why this structure cannot be published or closed from the list, or null: the same rules its own page applies.
String? structurePublishProblem(SchoolCtx s, Map<String, Object?> st) {
  if (st['status'] != 0) return 'not a draft';
  if (st['needs'] == 1) return 'needs a term first';
  if (s.db.count('SELECT count(*) FROM fees WHERE structure = ?', [st['id']]) == 0) return 'no amount set yet';
  if (chosenOnly(s.db, st['id'])) return 'is for chosen students: publish it on its own page';
  return null;
}

/// The same structure as its own page has it, for the actions that need its lines.
Map<String, Object?> structureWithLines(Db db, Map<String, Object?> st) => {
  ...st,
  'lines': db.select('SELECT * FROM fees WHERE structure = ? ORDER BY position', [st['id']]),
  'applies': appliesTo(db, st),
};

class StructurePage extends StatelessWidget {
  const StructurePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'structures', 'fees', 'invoices', 'terms', 'students', 'placements', 'choices'},
      query: (db, s) {
        final st = db.first('SELECT st.*, t.name AS tname, t.starts AS tstarts FROM structures st LEFT JOIN terms t ON t.id = st.term WHERE st.id = ?', [bytesOf(id)]);
        if (st == null) return null;
        return {
          ...st,
          'lines': db.select('SELECT * FROM fees WHERE structure = ? ORDER BY position', [bytesOf(id)]),
          'invoices': db.count('SELECT count(*) FROM invoices WHERE structure = ? AND status != 3', [bytesOf(id)]),
          'waived': db.first('SELECT count(*) AS n, coalesce(sum(waived), 0) AS total FROM invoices WHERE structure = ? AND waived > 0', [bytesOf(id)]),
          'next': db.first('SELECT id, name, starts FROM terms WHERE starts > ? ORDER BY starts LIMIT 1', [st['tstarts'] ?? 0]),
          'applies': appliesTo(db, st),
          'per': perStudent(db, bytesOf(id)),
          'chosen': chosenOnly(db, bytesOf(id)) ? takers(db, bytesOf(id)).length : null,
          'missing': st['status'] == 1 ? uninvoiced(db, st) : 0,
        };
      },
      builder: (context, st) {
        if (st == null) return const DrillPage(title: 'Fee structure', children: [Note('This structure is no longer on this device.')]);
        final status = (st['status'] as int?) ?? 0;
        final lines = st['lines'] as List<Map<String, Object?>>;
        final waived = st['waived'] as Map<String, Object?>?;
        final next = st['next'] as Map<String, Object?>?;
        final invoices = st['invoices'] as int;
        final missing = st['missing'] as int;
        final chosen = st['chosen'] as int?;
        final canRefresh = missing > 0 && s.access.anywhere('structures', 'refresh');
        final canAdd = status == 0 && s.access.anywhere('fees', 'add');
        final canEditLine = status == 0 && s.access.anywhere('fees', 'edit');
        final canRemove = status == 0 && s.access.anywhere('fees', 'remove');
        final editable = status == 0 && (canAdd || canEditLine || canRemove);
        final required = lines.where((f) => f['optional'] != 1).fold(0, (n, f) => n + ((f['amount'] as int?) ?? 0));
        return DetailPage(
          kind: 'Fee structure',
          hero: DetailHero(
            leading: const HeroIcon(Icons.receipt_long_outlined),
            title: (st['name'] as String?) ?? 'Fee structure',
            subtitle: [st['applies'] as String, if (st['tname'] != null) st['tname'] as String].join(' · '),
            chips: [ToneChip(structureState(status), tone: status == 0 ? Tone.info : (status == 1 ? Tone.ok : Tone.off))],
            closeRoom: false,
          ),
          attention: [
            if (st['needs'] == 1) (text: 'This old structure has no term. Choose one so it can be used.', tone: Tone.wait),
            if (missing > 0) (text: '${plural(missing, 'student')} joined after publishing and ${missing == 1 ? 'has' : 'have'} no invoice yet', tone: Tone.wait)],
          actions: [
            if (st['needs'] == 1 && s.access.anywhere('structures', 'assign')) Tip(icon: Icons.event_outlined, label: 'Term', primary: true, onPressed: () => chooseTerm(context, st)),
            if (status == 0 && s.access.anywhere('structures', 'publish')) Tip(icon: LucideIcons.send, label: 'Publish', primary: true, onPressed: () => _publish(context, st)),
            if (status == 0 && s.access.anywhere('structures', 'edit')) Tip(icon: LucideIcons.pencil, label: 'Edit', onPressed: () => editStructure(context, st)),
            if (status == 1 && chosen != null && s.access.anywhere('choices', 'in') && s.access.anywhere('choices', 'out'))
              Tip(icon: LucideIcons.userPlus, label: 'Students', primary: true, onPressed: () => _students(context, st)),
            if (canRefresh) Tip(icon: Icons.receipt_long_outlined, label: 'Invoice', primary: true, onPressed: () => _refresh(context, st)),
            if (status == 1 && s.access.anywhere('structures', 'copy')) Tip(icon: Icons.copy_outlined, label: 'Copy', onPressed: () => _copy(context, st, next)),
            if (status < 2 && s.access.anywhere('structures', 'close'))
              Tip(icon: status == 0 ? LucideIcons.trash2 : actionIcon('close'), label: status == 0 ? 'Discard' : 'Close', danger: true, onPressed: () => _close(context, st)),
          ],
          facts: [
            KeyFact('Per student', cash(s, st['per'] as int)),
            KeyFact('Invoices made', '$invoices'),
            KeyFact('Due', longDate(st['due'] as int?)),
            KeyFact('Waivers', (waived?['n'] as int? ?? 0) == 0 ? 'None' : '${waived!['n']}'),
          ],
          details: [
            ('Applies to', st['applies'] as String),
            if (st['tname'] != null) ('Term', st['tname'] as String),
            ('Required', chosen == null ? 'Yes' : 'No, only for students chosen for it'),
            if (chosen != null) ('Chosen', plural(chosen, 'student')),
            if (lines.length > 1) ('Required lines total', cash(s, required)),
            if ((waived?['n'] as int? ?? 0) > 0) ('Waived in total', cash(s, waived!['total'] as int)),
            ('Status', structureState(status)),
          ],
          children: [
            if (editable && lines.isEmpty)
              EmptyPage(
                icon: Icons.receipt_long_outlined,
                title: 'No amount yet',
                body: 'Set what each student pays, then publish it.',
                addIcon: canAdd ? LucideIcons.pencil : null,
                addLabel: canAdd ? 'Set the amount' : null,
                onAdd: canAdd ? () => editStructure(context, st) : null,
              )
            else if (lines.length < 2)
              const SizedBox.shrink()
            else if (editable)
              Group(
                title: 'Lines',
                top: 20,
                trailing: canAdd ? IconButton.outlined(tooltip: 'Add a fee line', onPressed: () => openLine(context, st), icon: const Icon(LucideIcons.listPlus, size: 18)) : null,
                children: [
                  for (final f in lines)
                    Item(
                      icon: Icons.receipt_long_outlined,
                      tint: f['optional'] == 1 ? Tint.muted : Tint.ink,
                      title: (f['name'] as String?) ?? '',
                      meta: f['optional'] == 1 ? 'Not required · by choice' : 'Required',
                      right: cash(s, f['amount'] as int?),
                      rightTint: Tint.ink,
                      onTap: canEditLine ? () => openLine(context, st, line: f) : null,
                      trailing: canEditLine || canRemove
                          ? PopupMenuButton<String>(
                              tooltip: 'More',
                              icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
                              onSelected: (v) => v == 'edit' ? openLine(context, st, line: f) : removeLine(context, st, f),
                              itemBuilder: (_) => [
                                if (canEditLine) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                if (canRemove)
                                  PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove', style: Ex.text(size: 15, color: Ex.redInk)),
                                  ),
                              ],
                            )
                          : null,
                    ),
                ],
              )
            else
              TableGroup(
                title: 'Lines',
                top: 20,
                cols: const [Col('Item', 3), Col('Amount', 2), Col('Required', 2)],
                rows: [
                  for (final f in lines)
                    Row4(
                      [(f['name'] as String?) ?? '', cash(s, f['amount'] as int?), f['optional'] == 1 ? 'No' : 'Yes'],
                      title: (f['name'] as String?) ?? '',
                      meta: f['optional'] == 1 ? 'Not required · by choice' : 'Required',
                      right: cash(s, f['amount'] as int?),
                      rightTint: Tint.ink,
                      icon: Icons.receipt_long_outlined,
                      tint: f['optional'] == 1 ? Tint.muted : Tint.ink,
                    ),
                ],
                empty: 'No lines yet.',
              ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Note(
                status == 0
                    ? 'A draft makes no invoices. Publishing makes them, and then it cannot be edited.'
                    : 'A published structure cannot be edited, so old invoices never change. Close it, or copy it to next term and edit the copy.',
                tint: Tint.muted,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _publish(BuildContext context, Map<String, Object?> st) async {
    final s = School.of(context);
    if ((st['lines'] as List).isEmpty) {
      await inform(context, title: 'Set the amount first', body: 'Edit it and type what each student pays, then publish.');
      return;
    }
    // One that is not required goes to the students chosen here; a copy starts with last term's.
    Set<String>? who;
    if (st['chosen'] != null) {
      who = await go<Set<String>>(context, ChooseStudentsPage(title: 'Who gets it?', subtitle: '${st['name']}', action: 'Next', students: structureStudents(s.db, st), initial: takers(s.db, st['id'])));
      if (who == null || !context.mounted) return;
    }
    final to = who ?? const <String>{};
    final ok = await confirm(
      context,
      title: 'Publish ${st['name']}?',
      body: 'An invoice is made for ${who == null ? 'every student in ${st['applies']}' : plural(who.length, 'student')} and their guardians see it. After this the structure cannot be edited.',
      yes: 'Publish',
    );
    if (!ok) return;
    publishStructureNow(s, st, to);
    done('Published. Invoices are being made.', offline: !s.sync.online);
  }

  /// Who takes a published structure that is not required: switched on they are invoiced, switched off it comes off.
  Future<void> _students(BuildContext context, Map<String, Object?> st) async {
    final s = School.of(context);
    final before = takers(s.db, st['id']), all = structureStudents(s.db, st);
    final next = await go<Set<String>>(context, ChooseStudentsPage(title: 'Students', subtitle: '${st['name']}', action: 'Save', students: all, initial: before, needOne: false));
    if (next == null) return;
    // Someone who left the grade is not on the list, so they are not touched.
    final names = {for (final h in all) h.id: h.name}, add = next.difference(before), drop = before.intersection(names.keys.toSet()).difference(next);
    if (add.isEmpty && drop.isEmpty) return;
    if (drop.isNotEmpty) {
      if (!context.mounted) return;
      final ok = await confirm(context, title: 'Take it off ${plural(drop.length, 'student')}?', body: '${st['name']} comes off their unpaid invoice.', yes: 'Save');
      if (!ok) return;
    }
    for (final f in st['lines'] as List<Map<String, Object?>>) {
      for (final x in add) {
        takeFee(s, student: bytesOf(x), fee: f['id'] as List<int>, on: true, what: 'Added ${st['name']} for ${names[x]}');
      }
      for (final x in drop) {
        takeFee(s, student: bytesOf(x), fee: f['id'] as List<int>, on: false, what: 'Took ${st['name']} off ${names[x]}');
      }
    }
    done('Saved. Invoices are being updated.', offline: !s.sync.online);
  }

  void _refresh(BuildContext context, Map<String, Object?> st) {
    final s = School.of(context);
    // The server makes the invoices (numbers, items, credit), so nothing changes here until it has.
    s.sync.act('structures', 'refresh', StructuresRefresh(id: st['id'] as List<int>), what: 'Invoiced new students for ${st['name']}');
    done('Invoices are being made. Guardians see them shortly.', offline: !s.sync.online);
  }

  Future<void> _close(BuildContext context, Map<String, Object?> st) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: st['status'] == 0 ? 'Discard ${st['name']}?' : 'Close ${st['name']}?',
      body: st['status'] == 0
          ? 'The draft is closed without making any invoice. It stays listed as closed.'
          : 'No more invoices are made from it, also not for students who join later. Invoices already made stay as they are.',
      yes: st['status'] == 0 ? 'Discard' : 'Close',
      danger: true,
    );
    if (!ok) return;
    closeStructureNow(s, st);
    done(st['status'] == 0 ? 'Draft discarded.' : 'Structure closed.', offline: !s.sync.online);
  }

  Future<void> _copy(BuildContext context, Map<String, Object?> st, Map<String, Object?>? next) async {
    final s = School.of(context);
    if (next == null) {
      await inform(context, title: 'Create the next term first', body: 'A copy belongs to a term. Create the next term in Academics, then copy this structure to it.');
      return;
    }
    final id = newId();
    final lines = st['lines'] as List<Map<String, Object?>>;
    final feeIds = [for (final _ in lines) newId()];
    final shift = ((next['starts'] as int?) ?? 0) - ((st['tstarts'] as int?) ?? 0);
    final due = ((st['due'] as int?) ?? 0) + shift;
    final from = (st['tname'] as String?) ?? '';
    final name = from.isNotEmpty && (st['name'] as String).contains(from.split(' ').take(2).join(' '))
        ? (st['name'] as String).replaceAll(from.split(' ').take(2).join(' '), (next['name'] as String).split(' ').take(2).join(' '))
        : '${st['name']} · ${next['name']}';
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'structures',
      'copy',
      StructuresCopy(id: id, source: st['id'] as List<int>, term: next['id'] as List<int>, due: Int64(due), fees: feeIds),
      what: 'Copied ${st['name']} to ${next['name']}',
      local: (l) {
        l.put('structures', {
          'id': id,
          'name': name,
          'term': next['id'],
          'resource': st['resource'],
          'object': st['object'],
          'grades': st['grades'],
          'due': due,
          'status': 0,
          'staff': s.meBytes,
          'created': now,
          'updated': now,
        });
        for (var i = 0; i < lines.length; i++) {
          l.put('fees', {
            'id': feeIds[i],
            'structure': id,
            'name': lines[i]['name'],
            'amount': lines[i]['amount'],
            'optional': lines[i]['optional'],
            'position': lines[i]['position'],
          });
        }
      },
    );
    done('Copied to ${next['name']} as a draft.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }
}

/// An old structure with no term: pick one (structures.assign). Invoices already issued stay as they are.
Future<void> chooseTerm(BuildContext context, Map<String, Object?> st) async {
  final s = School.of(context);
  final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts DESC');
  if (terms.isEmpty) return toast('Add a term first in Academics.', bad: true);
  final ok = await openForm(context, title: 'Choose a term', intro: '${st['name']} needs a term. Invoices already sent do not change.', submit: 'Choose', fields: [
    FieldSpec('term', 'Term', type: FieldType.select, required: true, value: hexOf(terms.first['id']), options: [for (final t in terms) (hexOf(t['id']), t['name'] as String)]),
  ], onSubmit: (v) async {
    final t = v.text('term')!;
    final year = s.db.value('SELECT year FROM terms WHERE id = ?', [bytesOf(t)]);
    s.sync.act('structures', 'assign', StructuresAssign(id: st['id'] as List<int>, term: bytesOf(t)), what: 'Chose the term for ${st['name']}',
        local: (l) => upd(l, s.db, 'structures', {'id': st['id'], 'term': bytesOf(t), 'year': year, 'whole': 0, 'needs': 0, 'updated': DateTime.now().millisecondsSinceEpoch}));
  });
  if (ok) done('Term chosen.', offline: !s.sync.online);
}

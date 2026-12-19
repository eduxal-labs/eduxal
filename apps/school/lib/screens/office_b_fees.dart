// Fees: the data and the sheets behind Office > Fees. Matching a payment that came in without a
// student (status 1, kept as credit) to a student ranked by evidence; recording cash or bank
// payments; one payment with Reverse; approving waivers; one fee structure with its lines.

import 'package:eduxal_core/eduxal_core.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../sync/school.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';

const methods = ['Cash', 'M-Pesa', 'Bank transfer', 'Cheque', 'Sponsor'];
String methodName(Object? m) => methods[((m as int?) ?? 0).clamp(0, 4)];

const _kinds = ['Discount', 'School sponsorship', 'Bursary', 'Outside sponsor'];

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

/// Payments that came in without a known student.
const unmatchedSql = 'SELECT * FROM payments p WHERE p.status = 1 AND NOT EXISTS (SELECT 1 FROM students st WHERE st.id = p.student) ORDER BY p.paid DESC';

String paymentTitle(SchoolCtx s, Map<String, Object?> p) => '${cash(s, p['amount'] as int?)} · ${methodName(p['method'])}';
String paymentMeta(Map<String, Object?> p) => [
  if ((p['reference'] as String?)?.isNotEmpty == true) 'Ref "${p['reference']}"',
  if ((p['payer'] as String?)?.isNotEmpty == true) '${p['payer']}',
  when(p['paid'] as int?),
].join(' · ');

/// A student proposed for an unmatched payment, with the evidence for it.
class Candidate {
  Candidate(this.id, this.name, this.number, this.cls);
  final Object? id;
  final String name;
  final int number;
  final String cls;
  int score = 0;
  final why = <String>[];
  int owes = 0;
}

/// Ranks students by evidence: invoice or admission numbers in the reference or payer text,
/// the payer's phone against guardian phones, and the student's name (a lone surname only adds to
/// other evidence).
List<Candidate> rankCandidates(Db db, Map<String, Object?> p, {int limit = 4}) {
  final text = '${p['reference'] ?? ''} ${p['payer'] ?? ''}'.toUpperCase();
  final tokens = {for (final m in RegExp(r'\d+').allMatches(text)) m.group(0)!};
  final words = {for (final m in RegExp(r'[A-Z]{3,}').allMatches(text)) m.group(0)!};
  final payerDigits = ((p['payer'] as String?) ?? '').replaceAll(RegExp(r'\D'), '');
  final phone = payerDigits.length >= 9 ? payerDigits.substring(payerDigits.length - 9) : null;
  final out = <Candidate>[];
  for (final r in db.select('''SELECT st.id, st.name, st.number,
              (SELECT group_concat(number, ' ') FROM invoices i WHERE i.student = st.id) AS invs,
              (SELECT group_concat(u.phone, ' ') FROM guardians g JOIN users u ON u.id = g.user WHERE g.student = st.id) AS phones,
              (SELECT stream FROM placements pl WHERE pl.student = st.id AND pl."left" IS NULL LIMIT 1) AS stream
       FROM students st WHERE st.status = 0''')) {
    final c = Candidate(r['id'], (r['name'] as String?) ?? '', (r['number'] as int?) ?? 0, '');
    final invs = ((r['invs'] as String?) ?? '').split(' ').where((x) => x.isNotEmpty);
    final hit = invs.where(tokens.contains).firstOrNull;
    if (hit != null) {
      c.score += 5;
      c.why.add('invoice $hit matches');
    }
    if (tokens.contains('${c.number}')) {
      c.score += 4;
      c.why.add('admission number matches');
    }
    if (phone != null) {
      final phones = ((r['phones'] as String?) ?? '').split(' ').map((x) => x.replaceAll(RegExp(r'\D'), ''));
      if (phones.any((x) => x.length >= 9 && x.substring(x.length - 9) == phone)) {
        c.score += 4;
        c.why.add('guardian phone matches');
      }
    }
    final parts = c.name.toUpperCase().split(' ').where((x) => x.length >= 3).toList();
    if (parts.length > 1 && parts.every(words.contains)) {
      c.score += 2;
      c.why.add('name matches');
    } else if (c.score > 0 && parts.any(words.contains)) {
      c.score += 1;
      c.why.add('part of the name matches');
    }
    if (c.score == 0) continue;
    out.add(
      Candidate(c.id, c.name, c.number, streamLabel(db, r['stream']))
        ..score = c.score
        ..why.addAll(c.why)
        ..owes = openInvoices(db, c.id).fold(0, (a, i) => a + i.balance),
    );
  }
  out.sort((a, b) => b.score != a.score ? b.score.compareTo(a.score) : b.owes.compareTo(a.owes));
  return out.take(limit).toList();
}

/// Match an unmatched payment to a student, or keep it as credit.
Future<void> openMatch(BuildContext context, String payment) {
  final s = School.of(context);
  final p = s.db.first('SELECT * FROM payments WHERE id = ?', [bytesOf(payment)]);
  if (p == null) return Future.value();
  return sheet<void>(
    context,
    title: 'Match ${cash(s, p['amount'] as int?)}',
    builder: (c) => _MatchSheet(payment: p),
  );
}

class _MatchSheet extends StatefulWidget {
  const _MatchSheet({required this.payment});
  final Map<String, Object?> payment;
  @override
  State<_MatchSheet> createState() => _MatchSheetState();
}

class _MatchSheetState extends State<_MatchSheet> {
  late List<Candidate> list;
  int pick = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    list = rankCandidates(School.of(context).db, widget.payment);
  }

  Future<void> _search() async {
    final h = await pickStudent(context, title: 'Search for another student');
    if (h == null || !mounted) return;
    final db = School.of(context).db;
    final c = Candidate(bytesOf(h.id), h.name, h.number, h.cls)..owes = openInvoices(db, bytesOf(h.id)).fold(0, (a, i) => a + i.balance);
    setState(() {
      list = [c, ...list.where((x) => !sameId(x.id, c.id))];
      pick = 0;
    });
  }

  void _save() {
    final s = School.of(context);
    final p = widget.payment;
    final nav = Navigator.of(context);
    if (pick >= list.length) {
      nav.pop();
      done('Kept as credit. It stays in the list until a student is chosen.');
      return;
    }
    final c = list[pick];
    final inv = openInvoices(s.db, c.id).firstOrNull;
    if (inv == null) return;
    final amount = (p['amount'] as int?) ?? 0;
    s.sync.act(
      'payments',
      'apply',
      PaymentsApply(id: p['id'] as List<int>, invoice: inv.id as List<int>),
      what: 'Matched ${cash(s, amount)} to ${c.name}',
      local: (l) {
        upd(l, s.db, 'payments', {'id': p['id'], 'student': c.id, 'status': amount <= inv.balance ? 0 : 1});
        settleLocal(l, s.db, inv, p['id'], amount);
      },
    );
    nav.pop();
    final left = inv.balance - amount;
    done('Matched to ${c.name}. ${left > 0 ? 'Balance now ${cash(s, left)}.' : 'Invoice ${inv.number} is paid.'} Their guardian gets the receipt.', offline: !s.sync.online);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final p = widget.payment;
    final chosen = pick < list.length ? list[pick] : null;
    final nothingOwed = chosen != null && chosen.owes == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if ((p['reference'] as String?)?.isNotEmpty == true) Line('Reference typed', '"${p['reference']}"'),
        if ((p['payer'] as String?)?.isNotEmpty == true) Line('From', '${p['payer']}'),
        Line('Received', '${when(p['paid'] as int?)} · ${methodName(p['method'])}'),
        const SubTitle('Who is it for?'),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Nothing in the reference points to a student. Search for one, or keep it as credit.', style: Ex.text(size: 13.5, color: kMuted)),
          ),
        for (var i = 0; i < list.length; i++)
          Choice(
            title: list[i].name,
            meta: [
              'Adm ${list[i].number}',
              if (list[i].cls.isNotEmpty) list[i].cls,
              list[i].owes > 0 ? 'owes ${cash(s, list[i].owes)}' : 'owes nothing',
              ...list[i].why,
            ].join(' · '),
            selected: pick == i,
            onTap: () => setState(() => pick = i),
          ),
        Choice(title: 'Keep as credit', meta: 'Hold it until you find the student', selected: pick >= list.length, onTap: () => setState(() => pick = list.length)),
        if (nothingOwed) Note('${chosen.name} owes nothing right now. Keep it as credit, or pick another student.', tint: Tint.amber),
        SheetButtons(
          primary: chosen == null ? 'Keep as credit' : 'Match to ${chosen.name}',
          onPrimary: nothingOwed ? null : _save,
          secondary: 'Search for another student',
          onSecondary: _search,
        ),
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
            decoration: box(prefix: '${s.currency} ', hint: '${s.currency} 0'),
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
        SheetButtons(primary: 'Record payment', onPrimary: ok ? _save : null),
      ],
    );
  }
}

/// One payment: details, match (if it has no student) and reverse.
Future<void> openPayment(BuildContext context, String payment) {
  final s = School.of(context);
  final p = s.db.first('SELECT p.*, st.name AS sname FROM payments p LEFT JOIN students st ON st.id = p.student WHERE p.id = ?', [bytesOf(payment)]);
  if (p == null) return Future.value();
  final unmatched = p['status'] == 1 && p['sname'] == null;
  final canReverse = p['status'] != 2 && s.access.anywhere('payments', 'reverse');
  return sheet<void>(
    context,
    title: paymentTitle(s, p),
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('For', (p['sname'] as String?) ?? 'Not matched to a student yet'),
        if ((p['reference'] as String?)?.isNotEmpty == true) Line('Reference', '${p['reference']}'),
        if ((p['payer'] as String?)?.isNotEmpty == true) Line('Paid by', '${p['payer']}'),
        Line('Received', '${when(p['paid'] as int?)} · ${methodName(p['method'])}'),
        if (p['staff'] != null) Line('Recorded by', userName(s.db, p['staff'])),
        Line('State', switch (p['status']) {
          0 => 'On the invoice',
          1 => 'Held as credit',
          _ => 'Reversed',
        }),
        if (unmatched)
          SheetButtons(
            primary: 'Match to a student',
            onPrimary: () {
              Navigator.of(c).pop();
              openMatch(context, payment);
            },
          ),
        if (canReverse)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: Ex.redInk),
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Reverse payment'),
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
  final who = (p['sname'] as String?) ?? 'the school\'s credit';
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
        upd(l, s.db, 'invoices', {'id': st['invoice'], 'status': 1, 'settled': (((inv?['settled'] as int?) ?? 0) - ((st['amount'] as int?) ?? 0)).clamp(0, 1 << 62)});
      }
    },
  );
  done('Payment reversed.', offline: !s.sync.online);
  return true;
}

/// Waivers waiting for approval: approve the chosen ones, or reject them.
const pendingWaiversSql = '''SELECT w.*, st.name AS sname FROM waivers w JOIN students st ON st.id = w.student
  WHERE w.staff IS NULL AND w.ended IS NULL ORDER BY w.created''';

String waiverLine(SchoolCtx s, Map<String, Object?> w) {
  final what = w['percent'] != null
      ? '${w['percent']}% of ${(w['line'] as String?)?.toLowerCase() ?? 'the invoice'}'
      : '${cash(s, w['amount'] as int?)} off ${(w['line'] as String?)?.toLowerCase() ?? 'the invoice'}';
  return [
    what,
    _kinds[((w['kind'] as int?) ?? 0).clamp(0, 3)],
    if ((w['sponsor'] as String?)?.isNotEmpty == true) 'sponsor: ${w['sponsor']}',
    if ((w['reason'] as String?)?.isNotEmpty == true && w['reason'] != _kinds[((w['kind'] as int?) ?? 0).clamp(0, 3)]) '${w['reason']}',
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
            primary: picked.length == list.length && list.length > 1 ? 'Approve all ${list.length}' : 'Approve ${plural(picked.length, 'waiver')}',
            onPrimary: picked.isEmpty ? null : () => _approve(picked),
            secondary: 'Reject ${picked.length == list.length && list.length > 1 ? 'all' : plural(picked.length, 'waiver')}',
            onSecondary: picked.isEmpty ? null : () => _reject(picked),
          ),
      ],
    );
  }

  void _approve(List<Map<String, Object?>> picked) {
    final s = School.of(context);
    for (final w in picked) {
      s.sync.act(
        'waivers',
        'approve',
        WaiversApprove(id: w['id'] as List<int>),
        what: 'Approved a waiver for ${w['sname']}',
        local: (l) => upd(l, s.db, 'waivers', {'id': w['id'], 'staff': s.meBytes}),
      );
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

/// M-Pesa requests cannot be sent again from here yet: says so and offers the paybill route.
Future<void> resendRequests(BuildContext context, int count) => inform(
  context,
  title: 'Sending again is not available yet',
  body:
      '${plural(count, 'M-Pesa request')} did not go through. Sending a new prompt from here is not ready yet. For now, guardians can pay from any phone with the school paybill and the invoice number as the account.',
);

// ---------- structures ----------

const _structureStates = ['Draft', 'Published', 'Closed'];
String structureState(Object? s) => _structureStates[((s as int?) ?? 0).clamp(0, 2)];

String appliesTo(Db db, Map<String, Object?> st) => switch (st['resource']) {
  1 => (db.value('SELECT name FROM grades WHERE id = ?', [st['object']]) as String?) ?? 'A grade',
  2 => streamLabel(db, st['object']),
  _ => 'Whole school',
};

int perStudent(Db db, Object? structure) => (db.value('SELECT sum(amount) FROM fees WHERE structure = ? AND optional = 0', [structure]) as int?) ?? 0;

class StructurePage extends StatelessWidget {
  const StructurePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'structures', 'fees', 'invoices', 'terms'},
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
        };
      },
      builder: (context, st) {
        if (st == null) return const DrillPage(title: 'Fee structure', children: [Note('This structure is no longer on this device.')]);
        final status = (st['status'] as int?) ?? 0;
        final lines = st['lines'] as List<Map<String, Object?>>;
        final waived = st['waived'] as Map<String, Object?>?;
        final next = st['next'] as Map<String, Object?>?;
        final invoices = st['invoices'] as int;
        String? action;
        VoidCallback? onAction;
        if (status == 0 && s.access.anywhere('structures', 'publish')) {
          action = 'Publish';
          onAction = () => _publish(context, st);
        } else if (status == 1 && s.access.anywhere('structures', 'copy')) {
          action = next == null ? 'Copy to next term' : 'Copy to ${next['name']}';
          onAction = () => _copy(context, st, next);
        }
        return DrillPage(
          title: (st['name'] as String?) ?? 'Fee structure',
          subtitle: [structureState(status), if (status != 0) '${plural(invoices, 'invoice')} made', 'due ${longDate(st['due'] as int?)}'].join(' · '),
          action: action,
          onAction: onAction,
          actions: [
            if (status == 1 && s.access.anywhere('structures', 'close'))
              TextButton.icon(onPressed: () => _close(context, st), icon: Icon(actionIcon('close'), size: 18), label: const Text('Close')),
          ],
          rail: [
            Narrow(
              child: Group(
                title: 'Applies to',
                top: isWide(context) ? 0 : 22,
                children: [
                  Item(icon: Icons.groups_outlined, title: st['applies'] as String, meta: '${st['tname'] ?? ''} · ${cash(s, st['per'] as int)} per student'),
                  if ((waived?['n'] as int? ?? 0) > 0)
                    Item(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Waivers used',
                      meta: '${plural(waived!['n'] as int, 'student')} · ${cash(s, waived['total'] as int)} in total',
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Note(
                status == 0
                    ? 'A draft makes no invoices. Publishing makes one for every student it applies to, and then it cannot be edited.'
                    : 'A published structure cannot be edited, so old invoices never change. Close it, or copy it to next term and edit the copy.',
                tint: Tint.muted,
              ),
            ),
          ],
          children: [
            TableGroup(
              title: 'Lines',
              top: 16,
              cols: const [Col('Item', 3), Col('Amount', 2), Col('Required', 2)],
              rows: [
                for (final f in lines)
                  Row4(
                    [(f['name'] as String?) ?? '', cash(s, f['amount'] as int?), f['optional'] == 1 ? 'Optional' : 'Yes'],
                    title: (f['name'] as String?) ?? '',
                    meta: f['optional'] == 1 ? 'Optional · guardians choose' : 'Required',
                    right: cash(s, f['amount'] as int?),
                    rightTint: Tint.ink,
                    icon: Icons.receipt_long_outlined,
                    tint: f['optional'] == 1 ? Tint.muted : Tint.ink,
                  ),
              ],
              empty: 'No lines yet.',
            ),
          ],
        );
      },
    );
  }

  Future<void> _publish(BuildContext context, Map<String, Object?> st) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Publish ${st['name']}?',
      body: 'An invoice is made for every student in ${st['applies']} and their guardians see it. After this the structure cannot be edited.',
      yes: 'Publish',
    );
    if (!ok) return;
    s.sync.act(
      'structures',
      'publish',
      StructuresPublish(id: st['id'] as List<int>),
      what: 'Published ${st['name']}',
      local: (l) => upd(l, s.db, 'structures', {'id': st['id'], 'status': 1, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('Published. Invoices are being made.', offline: !s.sync.online);
  }

  Future<void> _close(BuildContext context, Map<String, Object?> st) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Close ${st['name']}?',
      body: 'No more invoices are made from it, also not for students who join later. Invoices already made stay as they are.',
      yes: 'Close',
      danger: true,
    );
    if (!ok) return;
    s.sync.act(
      'structures',
      'close',
      StructuresClose(id: st['id'] as List<int>),
      what: 'Closed ${st['name']}',
      local: (l) => upd(l, s.db, 'structures', {'id': st['id'], 'status': 2}),
    );
    done('Structure closed.', offline: !s.sync.online);
  }

  Future<void> _copy(BuildContext context, Map<String, Object?> st, Map<String, Object?>? next) async {
    final s = School.of(context);
    if (next == null) {
      await inform(context, title: 'Create the next term first', body: 'A copy belongs to a term. Create the next term in Terms and timetable, then copy this structure to it.');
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

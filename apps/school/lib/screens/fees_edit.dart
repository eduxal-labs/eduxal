// Fees: making and changing things. New fee structures and their edits (drafts only), the lines
// of a draft (add, edit, remove), one-off charges and cancelling an invoice, waivers (ask, end,
// delete a pending one), and one student's fees page that lists their invoices and waivers with
// those actions. The local checks match the engine (school/src/actions/fees.ts), so a refusal is
// explained here before anything is sent.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'academics.dart' show scopedTerm;
import 'invoices_send.dart';
import 'office_b_common.dart';
import 'office_b_fees.dart';
import 'finance_data.dart' show parseStructureWhere, structureWhereOptions;

const _day = 86400000;

/// Typed money to whole cents: "12,500.50" is 1250050. Null when empty, not a number, negative or finer than a cent.
/// Read as text, never as a decimal number, so 19.99 is 1999 and 1.005 is refused.
int? centsOf(String? t) {
  if (t == null) return null;
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t.replaceAll(RegExp(r'[,\s]'), ''));
  if (m == null) return null;
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '0').padRight(2, '0'));
}

/// Cents as a form would take them back: 1250000 is "12500", 1250050 is "12500.50".
String typedCash(int? cents) => cents == null ? '' : (cents % 100 == 0 ? '${cents ~/ 100}' : (cents / 100).toStringAsFixed(2));

// ---------- structures ----------

/// Where a structure can apply: the whole school, or any of the grades the school has classes in. Grades of the curriculum it
/// does not teach are not offered; two of the same name say their curriculum.
List<(String, String)> structureTargets(Db db) {
  final grades = db.select('''SELECT g.id, g.name, c.name AS cname FROM grades g LEFT JOIN curriculums c ON c.id = g.curriculum
    WHERE EXISTS (SELECT 1 FROM streams st WHERE st.grade = g.id AND st.closed IS NULL) ORDER BY c.name, g.position''');
  final names = <String, int>{};
  for (final g in grades) {
    names['${g['name']}'] = (names['${g['name']}'] ?? 0) + 1;
  }
  return [
    ('school', 'Whole school'),
    for (final g in grades) (hexOf(g['id']), names['${g['name']}']! > 1 && g['cname'] != null ? '${g['name']} · ${g['cname']}' : '${g['name']}'),
  ];
}

/// A new draft fee structure for the term it is opened on (or the current term); it opens next so
/// its lines can be added.
Future<void> newStructure(BuildContext context) async {
  final s = School.of(context);
  final term = scopedTerm(context) ?? currentTerm(s.db);
  final where = structureWhereOptions(s.db);
  if (where.isEmpty) {
    await inform(context, title: 'Create a term first', body: 'A fee structure belongs to a term or a whole year. Create the term in Academics, then add its fees.');
    return;
  }
  final id = newId();
  var name = '';
  final ok = await openForm(
    context,
    title: 'New fee structure',
    intro: 'It starts as a draft: add its lines, then publish it to invoice every student it applies to. A whole year bills each student once.',
    submit: 'Create',
    fields: [
      const FieldSpec('name', 'Name', required: true, placeholder: 'For example: Lower primary fees', max: 80),
      FieldSpec('where', 'For', type: FieldType.select, required: true, value: term == null ? where.first.$1 : 't:${hexOf(term.id)}', options: where),
      FieldSpec('to', 'Grades', type: FieldType.multi, required: true, value: 'school', alone: 'school', placeholder: 'Choose', hint: 'Tick one or more grades', options: structureTargets(s.db)),
      FieldSpec('due', 'Due', type: FieldType.date, required: true, value: (term?.starts ?? DateTime.now().millisecondsSinceEpoch) + 14 * _day),
    ],
    onSubmit: (v) async {
      name = v.text('name')!;
      final at = parseStructureWhere(v.text('where'));
      if (at == null) throw ApiError(0, 'bad_args', 'Choose a term or a year.');
      final to = v.many('to')..remove('school');
      final scope = to.isEmpty ? 0 : 1;
      final object = to.isEmpty ? null : bytesOf(to.first);
      final due = v.ms('due')!;
      final now = DateTime.now().millisecondsSinceEpoch;
      // A whole year sits on the first term of its year, as the school does it.
      final first = at.whole ? s.db.first('SELECT id FROM terms WHERE year = ? ORDER BY number LIMIT 1', [at.year]) : null;
      final Object? termId = at.whole ? (first == null ? null : first['id']) : at.term;
      final year = at.whole ? at.year : s.db.first('SELECT year FROM terms WHERE id = ?', [at.term])?['year'];
      s.sync.act(
        'structures',
        'plan',
        StructuresPlan(id: id, name: name, kind: Int64(at.whole ? 1 : 0), term: at.whole ? null : at.term, year: at.whole ? Int64(at.year!) : null, scope: Int64(scope), object: object, due: Int64(due), grades: [for (final g in to) bytesOf(g)]),
        what: 'Created the fee structure $name',
        local: (l) => l.put('structures', {
          'id': id,
          'name': name,
          'term': termId,
          'resource': scope,
          'object': object,
          'due': due,
          'status': 0,
          'staff': s.meBytes,
          'created': now,
          'updated': now,
          'year': year,
          'whole': at.whole ? 1 : 0,
          'needs': 0,
          'grades': to.length > 1 ? to.join(',') : null,
        }),
      );
    },
  );
  if (!ok) return;
  done('$name created as a draft. Add its lines.', offline: !s.sync.online);
  if (context.mounted) go(context, StructurePage(id: hexOf(id)));
}

/// The name and due date of a draft (a published structure never changes).
Future<void> editStructure(BuildContext context, Map<String, Object?> st) async {
  final s = School.of(context);
  if (st['status'] != 0) {
    await inform(context, title: 'Published structures cannot change', body: 'Old invoices never change. Close it, or copy it to next term and edit the copy.');
    return;
  }
  final ok = await openForm(
    context,
    title: 'Edit ${st['name']}',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, value: st['name'], max: 80),
      FieldSpec('due', 'Due', type: FieldType.date, required: true, value: st['due']),
    ],
    onSubmit: (v) async {
      final name = v.text('name')!, due = v.ms('due')!;
      s.sync.act(
        'structures',
        'edit',
        StructuresEdit(id: st['id'] as List<int>, name: name, due: Int64(due)),
        what: 'Edited the fee structure $name',
        local: (l) => upd(l, s.db, 'structures', {'id': st['id'], 'name': name, 'due': due, 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

/// Adds a line to a draft, or edits one ([line] given).
Future<void> openLine(BuildContext context, Map<String, Object?> st, {Map<String, Object?>? line}) async {
  final s = School.of(context);
  if (st['status'] != 0) {
    await inform(context, title: 'Published structures cannot change', body: 'Copy it to next term and change the copy.');
    return;
  }
  final ok = await openForm(
    context,
    title: line == null ? 'Add a fee line' : 'Edit ${line['name']}',
    intro: line == null ? 'To ${st['name']}. Each student it applies to is invoiced for the required lines; optional ones only for those who choose them.' : null,
    submit: line == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('name', 'Item', required: true, value: line?['name'], placeholder: 'For example: Tuition', max: 80),
      FieldSpec('amount', 'Amount', type: FieldType.money, required: true, value: typedCash(line?['amount'] as int?)),
      FieldSpec('optional', 'Optional (guardians choose it)', type: FieldType.checkbox, value: line?['optional'] == 1),
    ],
    onSubmit: (v) async {
      final name = v.text('name')!;
      final amount = centsOf(v.text('amount'));
      if (amount == null || amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
      final optional = v.flag('optional');
      if (line == null) {
        final id = newId();
        final position = ((s.db.value('SELECT max(position) FROM fees WHERE structure = ?', [st['id']]) as int?) ?? -1) + 1;
        s.sync.act(
          'fees',
          'add',
          FeesAdd(id: id, structure: st['id'] as List<int>, name: name, amount: Int64(amount), optional: optional, position: Int64(position)),
          what: 'Added $name to ${st['name']}',
          local: (l) => l.put('fees', {'id': id, 'structure': st['id'], 'name': name, 'amount': amount, 'optional': optional ? 1 : 0, 'position': position}),
        );
      } else {
        s.sync.act(
          'fees',
          'edit',
          FeesEdit(id: line['id'] as List<int>, name: name, amount: Int64(amount), optional: optional),
          what: 'Edited $name in ${st['name']}',
          local: (l) => upd(l, s.db, 'fees', {'id': line['id'], 'name': name, 'amount': amount, 'optional': optional ? 1 : 0}),
        );
      }
    },
  );
  if (ok) done(line == null ? 'Line added.' : 'Saved.', offline: !s.sync.online);
}

Future<void> removeLine(BuildContext context, Map<String, Object?> st, Map<String, Object?> line) async {
  final s = School.of(context);
  if (st['status'] != 0) {
    await inform(context, title: 'Published structures cannot change', body: 'Copy it to next term and change the copy.');
    return;
  }
  final ok = await confirm(context, title: 'Remove ${line['name']}?', body: 'It comes off ${st['name']}, with any choices guardians made for it.', yes: 'Remove', danger: true);
  if (!ok) return;
  s.sync.act(
    'fees',
    'remove',
    FeesRemove(id: line['id'] as List<int>),
    what: 'Removed ${line['name']} from ${st['name']}',
    local: (l) => l.remove('fees', {'id': line['id']}),
  );
  done('Line removed.', offline: !s.sync.online);
}

// ---------- invoices ----------

/// A one-off charge (a trip, a lost book): its own invoice with one line.
Future<void> chargeStudent(BuildContext context, {StudentHit? student}) async {
  final s = School.of(context);
  final who = student ?? await pickStudent(context, title: 'Charge which student?');
  if (who == null || !context.mounted) return;
  var name = '';
  var amount = 0;
  final ok = await openForm(
    context,
    title: 'Charge ${who.name}',
    intro: 'A separate invoice with one line. Any credit they hold is used for it.',
    submit: 'Charge',
    fields: [
      const FieldSpec('name', 'What for', required: true, placeholder: 'For example: School trip', max: 80),
      const FieldSpec('amount', 'Amount', type: FieldType.money, required: true),
      FieldSpec('due', 'Due', type: FieldType.date, required: true, value: DateTime.now().millisecondsSinceEpoch + 14 * _day),
    ],
    onSubmit: (v) async {
      name = v.text('name')!;
      amount = centsOf(v.text('amount')) ?? 0;
      if (amount < 1) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
      final due = v.ms('due')!;
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      final last = (s.db.value('SELECT max(number) FROM invoices') as int?) ?? 0;
      s.sync.act(
        'invoices',
        'charge',
        InvoicesCharge(id: id, student: bytesOf(who.id), name: name, amount: Int64(amount), due: Int64(due)),
        what: 'Charged ${who.name} for $name',
        local: (l) {
          l.put('invoices', {
            'id': id,
            'student': bytesOf(who.id),
            'structure': null,
            'number': last < 100000 ? 100000 : last + 1,
            'total': amount,
            'waived': 0,
            'settled': 0,
            'due': due,
            'status': 0,
            'created': now,
            'updated': now,
            'sent': null,
          });
          l.put('items', {'id': newId(), 'invoice': id, 'fee': null, 'name': name, 'amount': amount, 'subject': null});
        },
      );
    },
  );
  if (ok) done('${who.name} charged ${cash(s, amount)} for $name.', offline: !s.sync.online);
}

/// Cancels an invoice nothing was paid against (the engine refuses one with payments).
Future<void> cancelInvoice(BuildContext context, Map<String, Object?> inv, String who) async {
  final s = School.of(context);
  final paid = (s.db.value('SELECT coalesce(sum(amount), 0) FROM settlements WHERE invoice = ?', [inv['id']]) as int?) ?? 0;
  if (paid > 0) {
    await inform(
      context,
      title: 'Reverse its payments first',
      body: '${cash(s, paid)} was paid against invoice ${inv['number']}. Reverse those payments under Payments, then cancel it.',
    );
    return;
  }
  final ok = await confirm(
    context,
    title: 'Cancel invoice ${inv['number']}?',
    body: '$who no longer owes it, and guardians stop seeing it. This cannot be undone.',
    yes: 'Void',
    no: 'Keep',
    danger: true,
  );
  if (!ok) return;
  s.sync.act(
    'invoices',
    'cancel',
    InvoicesCancel(id: inv['id'] as List<int>),
    what: 'Cancelled invoice ${inv['number']} for $who',
    local: (l) => upd(l, s.db, 'invoices', {'id': inv['id'], 'status': 3, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('Invoice cancelled.', offline: !s.sync.online);
}

// ---------- waivers ----------

/// Asks for a waiver: a percent or an amount off, from a term on. It counts once approved.
Future<void> newWaiver(BuildContext context, {StudentHit? student}) async {
  final s = School.of(context);
  final who = student ?? await pickStudent(context, title: 'A waiver for which student?');
  if (who == null || !context.mounted) return;
  final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts DESC');
  if (terms.isEmpty) {
    await inform(context, title: 'Create a term first', body: 'A waiver starts in a term. Create the term in Academics first.');
    return;
  }
  final now = scopedTerm(context) ?? currentTerm(s.db);
  final ok = await openForm(
    context,
    title: 'Waiver for ${who.name}',
    intro: 'Give a percent or an amount off. It comes off their invoices once someone who can approve waivers approves it.',
    submit: 'Add',
    fields: [
      FieldSpec('kind', 'Kind', type: FieldType.select, required: true, value: '0', options: [for (var i = 0; i < waiverKinds.length; i++) ('$i', waiverKinds[i])]),
      const FieldSpec('percent', 'Percent off', type: FieldType.number, placeholder: '1 to 100', hint: 'Or leave empty and give an amount'),
      const FieldSpec('amount', 'Amount off', type: FieldType.money),
      const FieldSpec('line', 'Fee line (optional)', placeholder: 'For example: Tuition', hint: 'Empty: the whole invoice', max: 80),
      const FieldSpec('sponsor', 'Sponsor (optional)', max: 80),
      FieldSpec(
        'starts',
        'From',
        type: FieldType.select,
        required: true,
        value: now == null ? hexOf(terms.first['id']) : hexOf(now.id),
        options: [for (final t in terms) (hexOf(t['id']), t['name'] as String)],
      ),
      FieldSpec('ends', 'Until', type: FieldType.select, value: '', options: [('', 'Until it is ended'), for (final t in terms) (hexOf(t['id']), t['name'] as String)]),
      const FieldSpec('reason', 'Reason', type: FieldType.textarea, required: true, max: 500),
    ],
    onSubmit: (v) async {
      final pt = v.text('percent'), at = v.text('amount');
      if ((pt == null) == (at == null)) throw ApiError(0, 'bad_args', 'Give a percent or an amount, not both.');
      final percent = pt == null ? null : int.tryParse(pt);
      if (pt != null && (percent == null || percent < 1 || percent > 100)) throw ApiError(0, 'bad_args', 'The percent is a whole number from 1 to 100.');
      final amount = at == null ? null : centsOf(at);
      if (at != null && (amount == null || amount < 1)) throw ApiError(0, 'bad_args', 'Type an amount above zero.');
      final kind = int.parse(v.text('kind') ?? '0');
      final id = newId();
      final starts = bytesOf(v.text('starts')!), ends = v.text('ends') == null ? null : bytesOf(v.text('ends')!);
      final reason = v.text('reason')!, line = v.text('line'), sponsor = v.text('sponsor');
      s.sync.act(
        'waivers',
        'create',
        WaiversCreate(
          id: id,
          student: bytesOf(who.id),
          kind: Int64(kind),
          percent: percent == null ? null : Int64(percent),
          amount: amount == null ? null : Int64(amount),
          line: line,
          sponsor: sponsor,
          starts: starts,
          ends: ends,
          reason: reason,
        ),
        what: 'Asked for a waiver for ${who.name}',
        local: (l) => l.put('waivers', {
          'id': id,
          'student': bytesOf(who.id),
          'kind': kind,
          'percent': percent,
          'amount': amount,
          'line': line,
          'sponsor': sponsor,
          'starts': starts,
          'ends': ends,
          'reason': reason,
          'staff': null,
          'created': DateTime.now().millisecondsSinceEpoch,
          'ended': null,
        }),
      );
    },
  );
  if (ok) done('Waiver added. It counts once approved.', offline: !s.sync.online);
}

Future<void> approveWaiver(BuildContext context, Map<String, Object?> w, String who) async {
  final s = School.of(context);
  final ok = await confirm(context, title: 'Approve this waiver?', body: 'It comes off $who\'s open invoices, and guardians see the new balance.', yes: 'Approve');
  if (!ok) return;
  s.sync.act(
    'waivers',
    'approve',
    WaiversApprove(id: w['id'] as List<int>),
    what: 'Approved a waiver for $who',
    local: (l) => upd(l, s.db, 'waivers', {'id': w['id'], 'staff': s.meBytes}),
  );
  done('Waiver approved. Invoices are being updated.', offline: !s.sync.online);
}

/// Ends an approved waiver from now on; a pending one is deleted instead.
Future<void> endWaiver(BuildContext context, Map<String, Object?> w, String who) async {
  final s = School.of(context);
  if (w['staff'] == null) {
    final ok = await confirm(context, title: 'Delete this waiver?', body: 'It was never approved, so no invoice changes.', yes: 'Delete', danger: true);
    if (!ok) return;
    s.sync.act(
      'waivers',
      'delete',
      WaiversDelete(id: w['id'] as List<int>),
      what: 'Deleted a waiver for $who',
      local: (l) => l.remove('waivers', {'id': w['id']}),
    );
    done('Waiver deleted.', offline: !s.sync.online);
    return;
  }
  final ok = await confirm(context, title: 'End this waiver?', body: '$who\'s open invoices go back to the full amount. Paid invoices stay as they are.', yes: 'End', danger: true);
  if (!ok) return;
  s.sync.act(
    'waivers',
    'end',
    WaiversEnd(id: w['id'] as List<int>),
    what: 'Ended a waiver for $who',
    local: (l) => upd(l, s.db, 'waivers', {'id': w['id'], 'ended': DateTime.now().millisecondsSinceEpoch}),
  );
  done('Waiver ended. Invoices are being updated.', offline: !s.sync.online);
}

// ---------- one student's fees ----------

const _invoiceStates = ['Open', 'Part paid', 'Paid', 'Cancelled'];

void openStudentFees(BuildContext context, String student) => go(context, StudentFeesPage(student: student));

/// One student's invoices and waivers, with charge, waiver, send, cancel and end.
class StudentFeesPage extends StatelessWidget {
  const StudentFeesPage({super.key, required this.student});
  final String student;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'students', 'invoices', 'items', 'settlements', 'waivers', 'structures', 'terms', 'placements'},
      query: (db, s) {
        final st = db.first('SELECT id, name, number FROM students WHERE id = ?', [bytesOf(student)]);
        if (st == null) return null;
        return {
          ...st,
          'invoices': db.select(
            '''SELECT i.*, x.name AS xname, (SELECT name FROM items WHERE invoice = i.id LIMIT 1) AS iname,
            coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) AS paid
            FROM invoices i LEFT JOIN structures x ON x.id = i.structure WHERE i.student = ? ORDER BY i.status = 3, i.created DESC''',
            [bytesOf(student)],
          ),
          'waivers': db.select(
            '''SELECT w.*, a.name AS aname, b.name AS bname FROM waivers w LEFT JOIN terms a ON a.id = w.starts LEFT JOIN terms b ON b.id = w.ends
            WHERE w.student = ? ORDER BY w.ended IS NOT NULL, w.created DESC''',
            [bytesOf(student)],
          ),
          'owing': owing(db, student: student).firstOrNull,
        };
      },
      builder: (context, d) {
        if (d == null) return const DrillPage(title: 'Fees', children: [Note('This student is no longer on this device.')]);
        final name = (d['name'] as String?) ?? 'A student';
        final hit = StudentHit(student, name, (d['number'] as int?) ?? 0, '');
        final invoices = d['invoices'] as List<Map<String, Object?>>;
        final waivers = d['waivers'] as List<Map<String, Object?>>;
        final owed = d['owing'] as Owing?;
        final canCharge = s.access.anywhere('invoices', 'charge');
        final canCancel = s.access.anywhere('invoices', 'cancel');
        final canWaive = s.access.anywhere('waivers', 'create');
        final canApprove = s.access.anywhere('waivers', 'approve');
        final canEnd = s.access.anywhere('waivers', 'end');
        final canDelete = s.access.anywhere('waivers', 'delete');
        final canSend = s.access.anywhere('invoices', 'send');
        Widget? invoiceMenu(Map<String, Object?> i) {
          final open = (i['status'] as int? ?? 0) < 2;
          if (!open || !canCancel) return null;
          return PopupMenuButton<String>(
            tooltip: 'More',
            icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
            onSelected: (_) => cancelInvoice(context, i, name),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'cancel',
                child: Text('Void', style: Ex.text(size: 15, color: Ex.redInk)),
              ),
            ],
          );
        }

        Widget? waiverMenu(Map<String, Object?> w) {
          if (w['ended'] != null) return null;
          final pending = w['staff'] == null;
          final items = <PopupMenuEntry<String>>[
            if (pending && canApprove) const PopupMenuItem(value: 'approve', child: Text('Approve')),
            if (pending ? canDelete : canEnd)
              PopupMenuItem(
                value: 'end',
                child: Text(pending ? 'Delete waiver' : 'End waiver', style: Ex.text(size: 15, color: Ex.redInk)),
              ),
          ];
          if (items.isEmpty) return null;
          return PopupMenuButton<String>(
            tooltip: 'More',
            icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
            onSelected: (v) => v == 'approve' ? approveWaiver(context, w, name) : endWaiver(context, w, name),
            itemBuilder: (_) => items,
          );
        }

        final tools = <Widget>[
          if (canSend && owed != null) IconButton(tooltip: 'Send the invoice to guardians', onPressed: () => sendOne(context, owed), icon: const Icon(LucideIcons.send, size: 20)),
          if (canWaive)
            MakeAnchor(
              make: Make('waivers', context: {'student': student}),
              onManual: () => newWaiver(context, student: hit),
              manualTip: 'Add a waiver',
              builder: (c, press) => IconButton(tooltip: 'Add a waiver', onPressed: press, icon: const Icon(LucideIcons.badgePercent, size: 20)),
            ),
        ];
        return DrillPage(
          title: name,
          subtitle: owed == null ? 'Fees · nothing owed' : 'Fees · owes ${cash(s, owed.balance)}',
          actions: tools,
          fab: canCharge && invoices.isNotEmpty
              ? AddFab(
                  tooltip: 'Add a one-off charge',
                  icon: LucideIcons.filePlus,
                  onPressed: () => chargeStudent(context, student: hit),
                  make: Make('invoices', context: {'student': student}),
                )
              : null,
          children: [
            if (invoices.isEmpty)
              EmptyPage(
                icon: LucideIcons.receiptText,
                title: 'No invoices yet',
                body: 'Invoices come from published fee structures. A one-off charge, like a trip, is its own invoice.',
                addIcon: canCharge ? LucideIcons.filePlus : null,
                addLabel: canCharge ? 'Add a one-off charge' : null,
                onAdd: canCharge ? () => chargeStudent(context, student: hit) : null,
                make: Make('invoices', context: {'student': student}),
              )
            else
              Group(
                title: 'Invoices',
                top: 18,
                children: [
                  for (final i in invoices)
                    Item(
                      icon: Icons.receipt_long_outlined,
                      tint: switch (i['status']) {
                        3 => Tint.muted,
                        2 => Tint.teal,
                        _ => Tint.amber,
                      },
                      title: '${(i['xname'] ?? i['iname'] ?? 'Invoice') as String} · ${i['number']}',
                      meta: [
                        _invoiceStates[((i['status'] as int?) ?? 0).clamp(0, 3)],
                        'due ${longDate(i['due'] as int?)}',
                        if ((i['waived'] as int? ?? 0) > 0) '${cash(s, i['waived'] as int?)} waived',
                        if ((i['paid'] as int) > 0) '${cash(s, i['paid'] as int)} paid',
                      ].join(' · '),
                      right: cash(s, i['total'] as int?),
                      rightTint: i['status'] == 3 ? Tint.muted : Tint.ink,
                      trailing: invoiceMenu(i),
                    ),
                ],
              ),
            if (waivers.isNotEmpty || canWaive)
              Group(
                title: 'Waivers',
                top: 22,
                empty: 'No waivers. Discounts, bursaries and sponsorships are added with the waiver button at the top.',
                children: [
                  for (final w in waivers)
                    Item(
                      icon: Icons.volunteer_activism_outlined,
                      tint: w['ended'] != null
                          ? Tint.muted
                          : w['staff'] == null
                          ? Tint.amber
                          : Tint.teal,
                      title: waiverLine(s, w),
                      meta: [
                        w['ended'] != null
                            ? 'Ended ${when(w['ended'] as int?)}'
                            : w['staff'] == null
                            ? 'Waiting for approval'
                            : 'Approved',
                        'from ${w['aname'] ?? 'a term'}${w['bname'] == null ? '' : ' to ${w['bname']}'}',
                      ].join(' · '),
                      trailing: waiverMenu(w),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

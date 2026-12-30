// Finance > Fees: structures (as before, with copying to another term, year or grades), each student's fee account and balance, arrears by age
// (0-30, 31-60, 61-90 and over 90 days), a view by class with totals, statements (on screen, as a PDF, for one student or a whole class, and sent
// to the guardians the way invoices are) and the optional fees. Balances come from the school's books, so they agree with every other page.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'fees_edit.dart' show newStructure, openStudentFees;
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'office_b_common.dart';
import 'office_fees.dart' show FeesIndex;

int _now() => DateTime.now().millisecondsSinceEpoch;

class FinFees extends StatelessWidget {
  const FinFees({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    final books = a.anywhere('ledger', 'view');
    return Subs(
      start: start,
      items: [
        ('structures', 'Structures'),
        if (books) ...[('accounts', 'Accounts'), ('arrears', 'Arrears'), ('classes', 'Classes')],
        if (books || a.anywhere('invoices', 'send')) ('statements', 'Statements'),
        ('optional', 'Optional'),
      ],
      top: (context, key) => ActionBar(actions: [
        if (key == 'structures') ('New fee structure', Icons.add, a.anywhere('structures', 'plan') ? () => newStructure(context) : null, true),
      ]),
      build: (context, key) => switch (key) {
        'accounts' => const AccountsTab(),
        'arrears' => const ArrearsTab(),
        'classes' => const ClassesTab(),
        'statements' => const StatementsTab(),
        'optional' => const OptionalTab(),
        _ => const FeesIndex(),
      },
    );
  }
}

/// The classes a student is in now, by student id.
Map<String, String> classOf(Db db) => {
  for (final r in db.select('SELECT p.student, g.name AS g, s.name AS c FROM placements p JOIN streams s ON s.id = p.stream JOIN grades g ON g.id = s.grade WHERE p."left" IS NULL')) hexOf(r['student']): '${r['g']} ${r['c']}',
};

// ---- accounts and arrears ----

/// Every student who owes or is in credit, from the books: name, admission number, class, what is owed, what is paid ahead.
class AccountsTab extends StatelessWidget {
  const AccountsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<int>(
      tables: const {'payments', 'invoices'},
      query: (db, s) => (db.value('SELECT count(*) FROM payments') as int? ?? 0) + (db.value('SELECT count(*) FROM invoices') as int? ?? 0),
      builder: (context, changed) => BooksView(
        what: 'aging',
        query: const {'kind': 'receivable'},
        refresh: changed,
        builder: (context, d) {
          final cls = classOf(s.db);
          final rows = [for (final r in asRows(d['rows'])) {...r, 'cls': cls[r['party']] ?? ''}];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Explain('A fee account is what a student owes (invoices and charges, less waivers, payments and refunds). Money paid ahead shows as credit.'),
            FinList(
              id: 'fin-accounts',
              what: 'accounts',
              rows: rows,
              keyOf: (r) => '${r['party']}',
              hint: 'Name or admission number',
              text: (r) => '${r['name']} ${r['number']} ${r['cls']}',
              specs: [FilterSpec('state', 'Shows', const [('owes', 'Owes'), ('credit', 'In credit')]), FilterSpec('class', 'Class', [for (final c in ({for (final r in rows) if ((r['cls'] as String).isNotEmpty) r['cls'] as String}.toList()..sort())) (c, c)])],
              match: (r, f) => (f['state'] == null || (f['state'] == 'owes' ? asInt(r['total']) > 0 : asInt(r['credit']) > 0)) && (f['class'] == null || r['cls'] == f['class']),
              empty: const EmptyPage(icon: Icons.account_balance_wallet_outlined, title: 'Nobody owes anything', body: 'Students who owe fees, or have paid ahead, are listed here.'),
              item: (context, r) => Item(
                icon: Icons.person_outline,
                tint: asInt(r['total']) > 0 ? Tint.amber : Tint.teal,
                title: '${r['name']}',
                meta: 'Adm ${r['number'] ?? ''}${(r['cls'] as String).isEmpty ? '' : ' · ${r['cls']}'}',
                right: asInt(r['total']) > 0 ? s.cash(asInt(r['total'])) : asInt(r['credit']) > 0 ? '${s.cash(asInt(r['credit']))} ahead' : 'Nothing owed',
                rightTint: asInt(r['total']) > 0 ? Tint.red : Tint.teal,
                chevron: true,
                onTap: () => openStudentFees(context, '${r['party']}'),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

/// What is owed, by how old it is: the oldest invoices are counted as paid last.
class ArrearsTab extends StatelessWidget {
  const ArrearsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<int>(
      tables: const {'payments', 'invoices'},
      query: (db, s) => (db.value('SELECT count(*) FROM payments') as int? ?? 0) + (db.value('SELECT count(*) FROM invoices') as int? ?? 0),
      builder: (context, changed) => BooksView(
        what: 'aging',
        query: const {'kind': 'receivable'},
        refresh: changed,
        builder: (context, d) {
          final cls = classOf(s.db);
          final rows = [for (final r in asRows(d['rows'])) if (asInt(r['total']) > 0) r];
          final c = s.cash;
          final buckets = (d['buckets'] as List? ?? const [0, 0, 0, 0]).map(asInt).toList();
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Explain('Arrears are fees still owed. They are counted by how old the invoice is: the oldest are treated as paid first.'),
            Figures(children: [
              Figure(label: '0 to 30 days', value: c(buckets[0])),
              Figure(label: '31 to 60 days', value: c(buckets[1]), tint: buckets[1] > 0 ? Tint.amber : Tint.ink),
              Figure(label: '61 to 90 days', value: c(buckets[2]), tint: buckets[2] > 0 ? Tint.amber : Tint.ink),
              Figure(label: 'Over 90 days', value: c(buckets[3]), tint: buckets[3] > 0 ? Tint.red : Tint.ink),
            ]),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              const Note('Nobody owes anything.')
            else
              FinTable(
                heads: const ['Student', '0-30', '31-60', '61-90', 'Over 90', 'Owed'],
                wide: const [5],
                rows: [for (final r in rows.take(400)) ['${r['name']}${cls[r['party']] == null ? '' : '\n${cls[r['party']]}'}', c(asInt(r['b0'])), c(asInt(r['b31'])), c(asInt(r['b61'])), c(asInt(r['b90'])), c(asInt(r['total']))]],
                sums: ['${rows.length} students', c(buckets[0]), c(buckets[1]), c(buckets[2]), c(buckets[3]), c(asInt(d['total']))],
                onTap: (i) => openStudentFees(context, '${rows[i]['party']}'),
              ),
            if (rows.length > 400) Padding(padding: const EdgeInsets.only(top: 8), child: Text('The first 400 of ${rows.length} students are shown. The sums are for all of them.', style: Ex.text(size: 12.5, color: kMuted))),
            if (rows.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Save as PDF'),
                    onPressed: () async {
                      final head = await letterhead(context);
                      final bytes = await tablePdf(head: head, title: 'Fees owed by age', subtitle: 'On ${dayText(_midnight(_now()))}', heads: const ['Student', '0-30', '31-60', '61-90', 'Over 90', 'Owed'], rows: [for (final r in rows) ['${r['name']}', c(asInt(r['b0'])), c(asInt(r['b31'])), c(asInt(r['b61'])), c(asInt(r['b90'])), c(asInt(r['total']))]], sums: ['${rows.length} students', c(buckets[0]), c(buckets[1]), c(buckets[2]), c(buckets[3]), c(asInt(d['total']))]);
                      if (context.mounted) await saveFile(context, title: 'Save the arrears list', name: 'fees-owed-by-age.pdf', bytes: bytes, said: 'Saved as a PDF.');
                    },
                  ),
                ]),
              ),
          ]);
        },
      ),
    );
  }
}

int _midnight(int ms) => (ms ~/ 86400000) * 86400000;

/// A class at a time: how many students, how many owe, what is owed, what is paid ahead.
class ClassesTab extends StatelessWidget {
  const ClassesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return BooksView(
      what: 'aging',
      query: const {'kind': 'receivable'},
      builder: (context, d) {
        final byStudent = {for (final r in asRows(d['rows'])) '${r['party']}': r};
        final classes = s.db.select('SELECT s.id, g.name AS g, s.name AS c, g.position FROM streams s JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name');
        final rows = <List<String>>[];
        var students = 0, owing = 0, owed = 0, ahead = 0;
        final ids = <String>[];
        for (final cl in classes) {
          final list = s.db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [cl['id']]);
          var o = 0, n = 0, a = 0;
          for (final p in list) {
            final r = byStudent[hexOf(p['student'])];
            if (r == null) continue;
            if (asInt(r['total']) > 0) (o += asInt(r['total']), n++);
            a += asInt(r['credit']);
          }
          students += list.length;
          owing += n;
          owed += o;
          ahead += a;
          ids.add(hexOf(cl['id']));
          rows.add(['${cl['g']} ${cl['c']}', '${list.length}', '$n', s.cash(o), s.cash(a)]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Explain('The fees of each class today: how many students owe, how much, and how much has been paid ahead.'),
          if (rows.isEmpty) const Note('There are no classes yet.') else FinTable(heads: const ['Class', 'Students', 'Owing', 'Owed', 'Ahead'], wide: const [3, 4], rows: rows, sums: ['All classes', '$students', '$owing', s.cash(owed), s.cash(ahead)], onTap: (i) => go(context, ClassFeesPage(stream: ids[i]))),
        ]);
      },
    );
  }
}

class ClassFeesPage extends StatelessWidget {
  const ClassFeesPage({super.key, required this.stream});
  final String stream;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final cl = s.db.first('SELECT g.name AS g, s.name AS c FROM streams s JOIN grades g ON g.id = s.grade WHERE s.id = ?', [bytesOf(stream)]);
    final title = cl == null ? 'Class' : '${cl['g']} ${cl['c']}';
    return DrillPage(title: title, subtitle: 'Fees', children: [StatementsOfClass(stream: stream, name: title)]);
  }
}

// ---- statements ----

class StatementsTab extends StatelessWidget {
  const StatementsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final classes = s.db.select('SELECT s.id, g.name AS g, s.name AS c FROM streams s JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Explain('A statement lists what a student was charged and paid, with the balance after each line. Make one for a student or a whole class, save it as a PDF, or send it to the guardians the way invoices are sent.'),
      Group(title: 'One student', top: 8, children: [
        Item(icon: Icons.search, title: 'Choose a student', meta: 'Their statement, as a PDF or sent to the guardians', chevron: true, onTap: () async {
          final h = await pickStudent(context);
          if (h != null && context.mounted) openStatement(context, h.id);
        }),
      ]),
      Group(title: 'A whole class', top: 18, empty: 'There are no classes yet.', children: [for (final c in classes) Item(icon: Icons.groups_outlined, title: '${c['g']} ${c['c']}', chevron: true, onTap: () => go(context, ClassFeesPage(stream: hexOf(c['id']))))]),
    ]);
  }
}

/// The statements of a class: one PDF for all, or sent to every guardian who pays.
class StatementsOfClass extends StatefulWidget {
  const StatementsOfClass({super.key, required this.stream, required this.name});
  final String stream;
  final String name;
  @override
  State<StatementsOfClass> createState() => _StatementsOfClassState();
}

class _StatementsOfClassState extends State<StatementsOfClass> {
  bool _busy = false;
  bool _onlyOwing = true;

  Future<List<Map<String, Object?>>> _load(SchoolCtx s) async {
    final kids = s.db.select('SELECT st.id, st.name, st.number FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name', [bytesOf(widget.stream)]);
    final out = <Map<String, Object?>>[];
    for (final k in kids) {
      final d = await Books.get(s.id, 'statement', {'student': hexOf(k['id'])});
      out.add({...d, 'id': hexOf(k['id'])});
    }
    return _onlyOwing ? [for (final d in out) if (asInt(d['closing']) != 0 || asRows(d['rows']).isNotEmpty) d] : out;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final kids = (s.db.value('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(widget.stream)]) as int?) ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Item(icon: Icons.groups_outlined, title: widget.name, meta: '$kids students'),
      switchRow(icon: LucideIcons.filter, title: 'Only students with something on their account', meta: 'Leave out students who were never charged', value: _onlyOwing, onChanged: (v) => setState(() => _onlyOwing = v)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(44, 48)),
          icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_outlined, size: 18),
          label: const Text('Statements as one PDF'),
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _busy = true);
                  try {
                    final list = await _load(s);
                    final head = await letterhead(context);
                    final bytes = await statementsPdf(head: head, title: 'Fee statements ${widget.name}', cash: s.cash, students: [for (final d in list) (name: '${d['name']}', number: d['number'] == null ? null : '${d['number']}', className: widget.name, opening: asInt(d['opening']), closing: asInt(d['closing']), rows: [for (final r in asRows(d['rows'])) [dayText(asInt(r['day'])), '${r['memo']}', asInt(r['charge']) == 0 ? '' : s.cash(asInt(r['charge'])), asInt(r['paid']) == 0 ? '' : s.cash(asInt(r['paid'])), s.cash(asInt(r['balance']))]])]);
                    if (context.mounted) await saveFile(context, title: 'Save the statements', name: 'statements-${widget.name}.pdf', bytes: bytes, said: 'Statements saved as a PDF.');
                  } catch (e) {
                    toastError(e);
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
        ),
        if (s.access.anywhere('invoices', 'statement'))
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
            icon: const Icon(Icons.send_outlined, size: 18),
            label: const Text('Send to the guardians'),
            onPressed: _busy
                ? null
                : () async {
                    try {
                      final list = [for (final d in await _load(s)) if (asInt(d['closing']) > 0) d];
                      if (list.isEmpty) return done('Nobody in this class owes anything.');
                      if (!context.mounted) return;
                      final total = list.fold<int>(0, (t, d) => t + asInt(d['closing']));
                      if (!await sure(context, title: 'Send ${list.length} statements?', body: 'The guardians of ${list.length} students in ${widget.name} who owe ${s.cash(total)} in all hear what each owes. A student whose statement was sent in the last six hours is skipped.', yes: 'Send')) return;
                      for (final d in list) {
                        s.sync.act('invoices', 'statement', InvoicesStatement(id: newId(), student: bytesOf('${d['id']}'), balance: Int64(asInt(d['closing']))), what: 'Sent the statement of ${d['name']}');
                      }
                      done('${list.length} statements sent.', offline: !s.sync.online);
                    } catch (e) {
                      toastError(e);
                    }
                  },
          ),
      ]),
      const Padding(padding: EdgeInsets.only(top: 12), child: Note('Statements need a connection: they are read from the school\'s books.', tint: Tint.muted)),
    ]);
  }
}

void openStatement(BuildContext context, String student) => go(context, StatementPage(student: student));

/// One student's statement on screen, as a PDF, or sent to the guardians.
class StatementPage extends StatelessWidget {
  const StatementPage({super.key, required this.student});
  final String student;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final st = s.db.first('SELECT name, number FROM students WHERE id = ?', [bytesOf(student)]);
    return DrillPage(
      title: '${st?['name'] ?? 'Student'}',
      subtitle: 'Fee statement',
      children: [
        BooksView(
          what: 'statement',
          query: {'student': student},
          builder: (context, d) {
            final rows = asRows(d['rows']), c = s.cash, closing = asInt(d['closing']);
            Future<void> pdf() async {
              final head = await letterhead(context);
              final cls = classOf(s.db)[student];
              final bytes = await statementsPdf(head: head, title: 'Fee statement ${d['name']}', cash: c, students: [(name: '${d['name']}', number: d['number'] == null ? null : '${d['number']}', className: cls, opening: asInt(d['opening']), closing: closing, rows: [for (final r in rows) [dayText(asInt(r['day'])), '${r['memo']}', asInt(r['charge']) == 0 ? '' : c(asInt(r['charge'])), asInt(r['paid']) == 0 ? '' : c(asInt(r['paid'])), c(asInt(r['balance']))]])]);
              if (context.mounted) await saveFile(context, title: 'Save the statement', name: 'statement-${d['name']}.pdf', bytes: bytes, said: 'Statement saved as a PDF.');
            }

            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Figures(children: [Figure(label: 'Charged', value: c(asInt(d['charged']))), Figure(label: 'Paid', value: c(asInt(d['paid'])), tint: Tint.teal), Figure(label: closing >= 0 ? 'Owed now' : 'In credit', value: c(closing.abs()), tint: closing > 0 ? Tint.red : Tint.teal)]),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 48)), icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Save as PDF'), onPressed: pdf),
                if (s.access.anywhere('invoices', 'statement'))
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(44, 48)),
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: const Text('Send to the guardians'),
                    onPressed: () async {
                      if (!await sure(context, title: 'Send the statement?', body: 'The guardians of ${d['name']} hear that ${closing > 0 ? '${c(closing)} is owed' : closing < 0 ? '${c(-closing)} is in credit' : 'nothing is owed'}.', yes: 'Send')) return;
                      s.sync.act('invoices', 'statement', InvoicesStatement(id: newId(), student: bytesOf(student), balance: Int64(closing)), what: 'Sent the statement of ${d['name']}');
                      done('Statement sent.', offline: !s.sync.online);
                    },
                  ),
              ]),
              const SizedBox(height: 14),
              if (rows.isEmpty && asInt(d['opening']) == 0)
                const Note('Nothing has been charged or paid yet.')
              else
                FinTable(
                  heads: const ['Entry', 'Charged', 'Paid', 'Balance'],
                  wide: const [1, 2, 3],
                  rows: [
                    if (asInt(d['opening']) != 0) ['Brought forward', '', '', c(asInt(d['opening']))],
                    for (final r in rows) ['${dayText(asInt(r['day']))}\n${r['memo']}', asInt(r['charge']) == 0 ? '' : c(asInt(r['charge'])), asInt(r['paid']) == 0 ? '' : c(asInt(r['paid'])), c(asInt(r['balance']))],
                  ],
                  sums: ['Totals', c(asInt(d['charged'])), c(asInt(d['paid'])), c(closing)],
                ),
            ]);
          },
        ),
      ],
    );
  }
}

// ---- optional fees ----

/// The optional fee lines of the structures that are open, with how many students chose each.
class OptionalTab extends StatelessWidget {
  const OptionalTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'fees', 'choices', 'structures'},
      query: (db, s) => db.select('SELECT f.*, x.name AS xname, x.status AS xstatus, (SELECT count(*) FROM choices c WHERE c.fee = f.id) AS chose FROM fees f JOIN structures x ON x.id = f.structure WHERE f.optional = 1 AND x.status < 2 ORDER BY x.name, f.position'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('An optional fee is paid only by the students who choose it (transport, a trip, a club). Open a fee structure to choose who takes each one.'),
        if (rows.isEmpty)
          const EmptyPage(icon: Icons.checklist, title: 'No optional fees', body: 'Mark a fee line as optional when you add it to a fee structure.')
        else
          Group(title: 'Optional fees', top: 8, children: [for (final f in rows) Item(icon: Icons.checklist, title: '${f['name']} · ${s.cash(f['amount'] as int?)}', meta: '${f['xname']} · ${f['chose']} chose it', chevron: true, onTap: () => s.openSection('finance.fees.structures'))]),
      ]),
    );
  }
}

// Records > Library: books and their copies, lending to students and staff, returns, renewals, overdue.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'records_data.dart';
import 'records_kit.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

List<Widget> libraryChildren(BuildContext context, SchoolCtx s) {
  final books = s.db.select('SELECT b.*, (SELECT count(*) FROM copies c WHERE c.book = b.id) AS copies, (SELECT count(*) FROM copies c WHERE c.book = b.id AND c.status = 0) AS onshelf FROM books b ORDER BY b.title');
  if (books.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.book,
        title: 'No books yet',
        body: 'Add a book, then its copies. Each copy has its own code and can be lent once at a time.',
        addIcon: Icons.add,
        addLabel: 'Add a book',
        onAdd: s.access.anywhere('books', 'add') ? () => addBook(context) : null,
        make: const Make('books'),
      ),
    ];
  }
  final now = _now(), late = overdueLoans(s.db, now), out = openLoans(s.db).where((l) => (l['due'] as int) >= now).toList();
  Widget loan(Map<String, Object?> l, {bool isLate = false}) => Item(
    icon: RIcons.book,
    tint: isLate ? Tint.red : Tint.ink,
    title: '${l['title']} · ${l['who'] ?? 'Someone'}',
    meta: '${l['code'] ?? ''} · due ${dayLabel(l['due'] as int)}${(l['renewals'] as int) > 0 ? ' · renewed ${l['renewals']}' : ''}',
    tag: isLate ? 'Overdue' : null,
    tagTint: Tint.red,
    onTap: s.access.anywhere('loans', 'return') ? () => loanActions(context, l) : null,
  );
  return [
    Group(title: 'Overdue', count: late.isEmpty ? null : late.length, empty: 'Nothing is overdue.', children: [for (final l in late) loan(l, isLate: true)]),
    Group(title: 'Out now', count: out.isEmpty ? null : out.length, empty: 'Nothing is out.', children: [for (final l in out) loan(l)]),
    Group(
      title: 'Books',
      count: books.length,
      children: [
        for (final b in books)
          Item(
            icon: RIcons.book,
            title: b['title'] as String,
            meta: [if (b['author'] != null) b['author'], if (b['subject'] != null) b['subject'], if (b['shelf'] != null) 'Shelf ${b['shelf']}'].join(' · '),
            right: '${b['onshelf']} of ${b['copies']} in',
            onTap: () => go(context, BookPage(book: hexOf(b['id']))),
          ),
      ],
    ),
  ];
}

Future<void> addBook(BuildContext context) async {
  final s = School.of(context);
  final r = await askSheet(
    context,
    title: 'New book',
    fields: const [
      Ask('title', 'Title'),
      Ask('author', 'Author', optional: true),
      Ask('subject', 'Subject', optional: true),
      Ask('category', 'Category', optional: true, hint: 'Novel, textbook, reference'),
      Ask('shelf', 'Shelf', optional: true),
    ],
    action: 'Add',
  );
  if (r == null) return;
  String? n(String k) => r[k]!.isEmpty ? null : r[k];
  final id = newId();
  s.sync.act(
    'books',
    'add',
    BooksAdd(id: id, title: r['title'], author: n('author'), subject: n('subject'), category: n('category'), shelf: n('shelf')),
    what: 'Added the book ${r['title']}',
    local: (l) => l.put('books', {'id': id, 'title': r['title'], 'author': n('author'), 'subject': n('subject'), 'category': n('category'), 'shelf': n('shelf'), 'created': _now()}),
  );
  done('Book added.', offline: !s.sync.online);
}

class BookPage extends StatelessWidget {
  const BookPage({super.key, required this.book});
  final String book;
  @override
  Widget build(BuildContext context) => SchoolWatch<Map<String, Object?>?>(
    tables: const {'books', 'copies', 'loans'},
    query: (db, s) => db.first('SELECT * FROM books WHERE id = ?', [bytesOf(book)]),
    builder: (context, b) {
      final s = School.of(context);
      if (b == null) return const DrillPage(title: 'Book', children: [Note('Not on this device.', tint: Tint.muted)]);
      final copies = s.db.select('SELECT * FROM copies WHERE book = ? ORDER BY code', [b['id']]);
      return DrillPage(
        title: b['title'] as String,
        subtitle: [if (b['author'] != null) b['author'], if (b['shelf'] != null) 'Shelf ${b['shelf']}'].join(' · '),
        action: s.access.anywhere('copies', 'add') ? 'Copy' : null,
        onAction: () => addCopy(context, b),
        children: [
          Group(
            title: 'Copies',
            count: copies.length,
            empty: 'No copies yet.',
            children: [
              for (final c in copies)
                Item(
                  icon: RIcons.book,
                  title: c['code'] as String,
                  meta: copyStates[(c['status'] as int).clamp(0, 3)],
                  tag: c['status'] == 0 ? 'In' : null,
                  action: c['status'] == 0 && s.access.anywhere('loans', 'lend') ? 'Lend' : (c['status'] == 2 || c['status'] == 3) && s.access.anywhere('copies', 'mend') ? 'Mend' : null,
                  onAction: c['status'] == 0 ? () => lend(context, c) : () => mend(context, c),
                ),
            ],
          ),
        ],
      );
    },
  );
}

Future<void> addCopy(BuildContext context, Map<String, Object?> b) async {
  final s = School.of(context);
  final have = s.db.count('SELECT count(*) FROM copies WHERE book = ?', [b['id']]);
  final r = await askSheet(context, title: 'New copy', fields: [Ask('code', 'Code', hint: 'The number on the spine', initial: '${(b['title'] as String).split(' ').first.toUpperCase()}-${have + 1}')], action: 'Add');
  if (r == null) return;
  final id = newId(), now = _now();
  s.sync.act('copies', 'add', CopiesAdd(id: id, book: b['id'] as List<int>, code: r['code']), what: 'Added a copy of ${b['title']}', local: (l) => l.put('copies', {'id': id, 'book': b['id'], 'code': r['code'], 'status': 0, 'created': now, 'updated': now}));
  done('Copy added.', offline: !s.sync.online);
}

Future<void> mend(BuildContext context, Map<String, Object?> c) async {
  final s = School.of(context);
  s.sync.act('copies', 'mend', CopiesMend(id: c['id'] as List<int>), what: 'Put ${c['code']} back on the shelf', local: (l) => l.put('copies', {'id': c['id'], 'status': 0, 'updated': _now()}));
  done('Back on the shelf.', offline: !s.sync.online);
}

Future<void> lend(BuildContext context, Map<String, Object?> c) async {
  final s = School.of(context);
  final who = await pickAction(context, title: 'Lend to', actions: const [('0', 'A student'), ('1', 'A staff member')]);
  if (who == null || !context.mounted) return;
  String? borrower, name;
  if (who == '0') {
    final hit = await pickStudent(context);
    borrower = hit?.id;
    name = hit?.name;
  } else {
    final staff = s.db.select('SELECT u.id, u.name FROM staff f JOIN users u ON u.id = f.user WHERE f.status != 2 ORDER BY u.name');
    borrower = await pickFrom(context, title: 'Staff member', items: [for (final u in staff) (hexOf(u['id']), u['name'] as String, null)]);
    name = staff.where((u) => hexOf(u['id']) == borrower).map((u) => u['name'] as String).firstOrNull;
  }
  if (borrower == null) return;
  final lim = loanLimits(s.db);
  if (s.db.count('SELECT count(*) FROM loans WHERE borrower = ? AND state = 0', [bytesOf(borrower)]) >= lim.max) return toast('$name already has ${lim.max} books.');
  final id = newId(), now = _now();
  s.sync.act(
    'loans',
    'lend',
    LoansLend(id: id, copy: c['id'] as List<int>, kind: Int64(int.parse(who)), borrower: bytesOf(borrower)),
    what: 'Lent ${c['code']} to $name',
    local: (l) {
      l.put('loans', {'id': id, 'copy': c['id'], 'book': c['book'], 'kind': int.parse(who), 'borrower': bytesOf(borrower!), 'lent': now, 'due': now + lim.days * day, 'renewals': 0, 'state': 0, 'user': s.meBytes});
      l.put('copies', {'id': c['id'], 'status': 1, 'updated': now});
    },
  );
  done('Lent to $name. Due in ${lim.days} days.', offline: !s.sync.online);
}

Future<void> loanActions(BuildContext context, Map<String, Object?> loan) async {
  final s = School.of(context);
  final a = await pickAction(
    context,
    title: '${loan['title']}',
    note: '${loan['who']} · due ${dayLabel(loan['due'] as int)}',
    actions: [
      if (s.access.anywhere('loans', 'return')) ('return', 'Return'),
      if (s.access.anywhere('loans', 'renew')) ('renew', 'Renew'),
      if (s.access.anywhere('loans', 'lose')) ('lose', 'Lost'),
      if (s.access.anywhere('loans', 'damage')) ('damage', 'Damaged'),
    ],
  );
  if (a == null) return;
  final id = loan['id'] as List<int>, now = _now();
  switch (a) {
    case 'return':
      s.sync.act('loans', 'return', LoansReturn(id: id), what: 'Took back ${loan['title']}', local: (l) {
        l.put('loans', {'id': loan['id'], 'returned': now, 'state': 1});
        l.put('copies', {'id': loan['copy'], 'status': 0, 'updated': now});
      });
    case 'renew':
      s.sync.act('loans', 'renew', LoansRenew(id: id), what: 'Renewed ${loan['title']}', local: (l) => l.put('loans', {'id': loan['id'], 'due': (loan['due'] as int) + loanLimits(s.db).days * day, 'renewals': (loan['renewals'] as int) + 1}));
    case 'lose':
      s.sync.act('loans', 'lose', LoansLose(id: id), what: '${loan['title']} is lost', local: (l) {
        l.put('loans', {'id': loan['id'], 'returned': now, 'state': 2});
        l.put('copies', {'id': loan['copy'], 'status': 2, 'updated': now});
      });
    default:
      s.sync.act('loans', 'damage', LoansDamage(id: id), what: '${loan['title']} came back damaged', local: (l) {
        l.put('loans', {'id': loan['id'], 'returned': now, 'state': 3});
        l.put('copies', {'id': loan['copy'], 'status': 3, 'updated': now});
      });
  }
  done('Saved.', offline: !s.sync.online);
}

/// A student's own loans (and a guardian's view of their child's): shown on the student's page.
Widget studentLoans(BuildContext context, String student) => SchoolWatch<List<Map<String, Object?>>>(
  tables: const {'loans', 'books'},
  query: (db, s) => db.select('SELECT l.*, b.title FROM loans l JOIN books b ON b.id = l.book WHERE l.kind = 0 AND l.borrower = ? ORDER BY l.lent DESC LIMIT 30', [bytesOf(student)]),
  builder: (context, rows) => rows.isEmpty && !School.of(context).db.hasTable('loans')
      ? const SizedBox.shrink()
      : Group(
          title: 'Library books',
          count: rows.isEmpty ? null : rows.length,
          empty: 'No books borrowed.',
          children: [
            for (final l in rows)
              Item(
                icon: RIcons.book,
                tint: l['state'] == 0 && (l['due'] as int) < _now() ? Tint.red : Tint.ink,
                title: l['title'] as String,
                meta: l['state'] == 0 ? 'Due ${dayLabel(l['due'] as int)}' : '${loanStates[(l['state'] as int).clamp(0, 3)]} ${dayLabel((l['returned'] as int?) ?? (l['lent'] as int))}',
                tag: l['state'] == 0 && (l['due'] as int) < _now() ? 'Overdue' : null,
                tagTint: Tint.red,
              ),
          ],
        ),
);

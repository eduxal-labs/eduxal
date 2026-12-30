// Records > Library: books and their copies, lending to students and staff, returns, renewals, overdue.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import 'records_words.dart';
import '../ui/lists.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'office_b_common.dart';
import 'home_board.dart' show Mini;
import 'records.dart';
import 'records_data.dart';
import 'records_stock.dart' show addItem, stockGroups;
import 'records_book_form.dart';
import 'records_kit.dart';

int _now() => DateTime.now().millisecondsSinceEpoch;

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context) => RecordsFrame(
    title: 'Library',
    area: 'library',
    tabs: (c, s) => [
      // an empty list carries its own + button, so the page keeps none then
      RTab('books', 'Books', add: s.access.anywhere('books', 'add') && s.db.count('SELECT count(*) FROM books') > 0 ? 'Add a book' : null, onAdd: s.access.anywhere('books', 'add') ? (c) => addBookWithCopies(c) : null, make: const Make('books')),
      RTab('loans', 'Loans', add: s.access.anywhere('loans', 'lend') ? 'Lend a book' : null, onAdd: s.access.anywhere('loans', 'lend') ? (c) => lendABook(c) : null, make: const Make('loans')),
      const RTab('overdue', 'Overdue'),
      if (s.access.anywhere('keeping', 'view') || s.access.anywhere('keeping', 'library')) const RTab('limits', 'Limits'),
      if (storesOf(s.db, const [kindLibrary]).isNotEmpty) RTab('stock', 'Stock', add: s.access.anywhere('stock', 'add') ? 'Add an item' : null, onAdd: s.access.anywhere('stock', 'add') ? (c) => addItem(c, kinds: const [kindLibrary]) : null, make: const Make('stock')),
    ],
    numbers: (c, s, open) {
      final now = DateTime.now().millisecondsSinceEpoch, books = s.db.count('SELECT count(*) FROM books');
      final out = s.db.count('SELECT count(*) FROM loans WHERE state = 0'), late = overdueLoans(s.db, now).length;
      return [
        Mini(RIcons.book, Tint.ink, '$books', books == 1 ? 'Book' : 'Books', () => open('books')),
        Mini(RIcons.lend, Tint.ink, '$out', 'Out now', () => open('loans')),
        Mini(Icons.schedule, late > 0 ? Tint.red : Tint.muted, late == 0 ? 'None' : '$late', 'Overdue', () => open('overdue')),
      ];
    },
    body: (c, s, tab) => switch (tab) {
      'loans' => loansList(c, s),
      'overdue' => overdueList(c, s),
      'limits' => limitsList(c, s),
      'stock' => stockGroups(c, s, const [kindLibrary]),
      _ => booksList(c, s),
    },
  );
}

Item _loan(BuildContext context, SchoolCtx s, Map<String, Object?> l, {bool isLate = false}) => Item(
  icon: RIcons.book,
  leading: l['kind'] == 0 ? studentFace(l['borrower'], l['who']) : userFace(l['borrower'], l['who']),
  tint: isLate ? Tint.red : Tint.ink,
  title: '${l['title']} · ${l['who'] ?? 'Someone'}',
  meta: '${l['code'] ?? ''} · due ${dayLabel(l['due'] as int)}${(l['renewals'] as int) > 0 ? ' · renewed ${l['renewals']}' : ''}',
  tag: isLate ? 'Overdue' : null,
  tagTint: Tint.red,
  onTap: s.access.anywhere('loans', 'return') ? () => loanActions(context, l) : null,
);

/// The books, with how many copies are on the shelf.
List<Widget> booksList(BuildContext context, SchoolCtx s) {
  final books = s.db.select('SELECT b.* FROM books b ORDER BY b.title');
  if (books.isEmpty) {
    return [
      EmptyPage(
        icon: RIcons.book,
        title: 'No books yet',
        body: 'Add a book, then its copies. Each copy has its own code and can be lent once at a time.',
        addIcon: Icons.add,
        addLabel: 'Add a book',
        make: const Make('books'),
        onAdd: s.access.anywhere('books', 'add') ? () => addBookWithCopies(context) : null,
      ),
    ];
  }
  final a = s.access;
  final counts = {for (final b in books) hexOf(b['id']): copyCounts(s.db, b['id']!)};
  return [
    ManagedList<Map<String, Object?>>(
      id: 'books',
      what: 'books',
      specs: [
        FilterSpec('subject', 'Subject', [for (final w in used(s.db, 'books', 'subject')) (w, w)]),
        FilterSpec('category', 'Category', [for (final w in used(s.db, 'books', 'category')) (w, w)]),
        FilterSpec('shelf', 'Shelf', [for (final w in used(s.db, 'books', 'shelf')) (w, w)]),
        const FilterSpec('avail', 'Availability', [('in', 'A copy on the shelf'), ('none', 'None on the shelf'), ('out', 'Some on loan')]),
      ],
      rowsFor: (f) => [
        for (final b in books)
          if ((f['subject'] == null || b['subject'] == f['subject']) &&
              (f['category'] == null || b['category'] == f['category']) &&
              (f['shelf'] == null || b['shelf'] == f['shelf']) &&
              (f['avail'] == null || (f['avail'] == 'in' ? counts[hexOf(b['id'])]!.shelf > 0 : (f['avail'] == 'none' ? counts[hexOf(b['id'])]!.shelf == 0 : counts[hexOf(b['id'])]!.out > 0))))
            b,
      ],
      keyOf: (b) => hexOf(b['id']),
      actions: [
        if (a.anywhere('books', 'edit')) ...[
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.libraryBig,
            label: 'Set the shelf',
            done: 'moved',
            batch: (rows) async {
              final r = await askSheet(context, title: 'Shelf for ${rows.length == 1 ? 'this book' : '${rows.length} books'}', fields: [Ask('shelf', 'Shelf', words: const [], used: used(s.db, 'books', 'shelf'))], action: 'Set');
              if (r == null) return 'cancelled';
              for (final b in rows) {
                s.sync.act('books', 'edit', BooksEdit(id: b['id'] as List<int>, shelf: r['shelf']), what: 'Put ${b['title']} on shelf ${r['shelf']}', local: (l) => l.put('books', {'id': b['id'], 'shelf': r['shelf']}));
              }
              return null;
            },
          ),
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.tag,
            label: 'Set the category',
            done: 'changed',
            batch: (rows) async {
              final r = await askSheet(context, title: 'Category for ${rows.length == 1 ? 'this book' : '${rows.length} books'}', fields: [Ask('category', 'Category', words: bookCategories, used: used(s.db, 'books', 'category'))], action: 'Set');
              if (r == null) return 'cancelled';
              for (final b in rows) {
                s.sync.act('books', 'edit', BooksEdit(id: b['id'] as List<int>, category: r['category']), what: 'Set the category of ${b['title']}', local: (l) => l.put('books', {'id': b['id'], 'category': r['category']}));
              }
              return null;
            },
          ),
        ],
        if (a.anywhere('copies', 'make'))
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.copyPlus,
            label: 'Add copies',
            done: 'given copies',
            batch: (rows) async {
              final r = await askSheet(context, title: 'How many copies of each', fields: [const Ask('n', 'Copies of each (up to 500)', number: true, initial: '1', min: 1, max: 500)], action: 'Add');
              if (r == null) return 'cancelled';
              for (final b in rows) {
                s.sync.act('copies', 'make', CopiesMake(book: b['id'] as List<int>, count: Int64(int.parse(r['n']!))), what: 'Made ${r['n']} copies of ${b['title']}');
              }
              return null;
            },
          ),
      ],
      builder: (context, rows, sel) => Group(
        title: 'Books',
        count: rows.length,
        empty: 'No book matches.',
        children: [
          for (final b in rows)
            SelectableItem(
              id: hexOf(b['id']),
              item: () {
                // Total, Available and Loaned; lost or damaged only when there are some
                final n = counts[hexOf(b['id'])]!;
                return Item(
                  icon: RIcons.book,
                  title: b['title'] as String,
                  meta: [
                    if (b['author'] != null) b['author'],
                    if (b['subject'] != null) b['subject'],
                    if (b['shelf'] != null) 'Shelf ${b['shelf']}',
                    'Total ${n.total} · Available ${n.shelf} · Loaned ${n.out}${n.lost + n.damaged > 0 ? ' · Lost or damaged ${n.lost + n.damaged}' : ''}',
                  ].join(' · '),
                  onTap: () => go(context, BookPage(book: hexOf(b['id']))),
                );
              }(),
            ),
        ],
      ),
    ),
  ];
}

/// Loans still out as a list with filters and bulk Return and Renew; [overdueOnly] is the Overdue tab.
Widget _outList(BuildContext context, SchoolCtx s, {required String id, required String title, required String empty, bool overdueOnly = false}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final all = overdueOnly ? overdueLoans(s.db, now) : openLoans(s.db);
  final a = s.access;
  return ManagedList<Map<String, Object?>>(
    id: id,
    what: 'loans',
    specs: [
      if (!overdueOnly) const FilterSpec('late', 'Due', [('late', 'Overdue'), ('ontime', 'Not yet due')]),
      const FilterSpec('who', 'Borrower', [('0', 'Students'), ('1', 'Staff')]),
    ],
    rowsFor: (f) => [
      for (final l in all)
        if ((f['late'] == null || (f['late'] == 'late') == ((l['due'] as int) < now)) && (f['who'] == null || '${l['kind']}' == f['who'])) l,
    ],
    keyOf: (l) => hexOf(l['id']),
    actions: [
      if (a.anywhere('loans', 'return'))
        BulkAction<Map<String, Object?>>(
          icon: LucideIcons.undo2,
          label: 'Return',
          done: 'taken back',
          run: (l) async {
            returnLoanNow(s, l);
            return null;
          },
        ),
      if (a.anywhere('loans', 'renew'))
        BulkAction<Map<String, Object?>>(
          icon: LucideIcons.repeat,
          label: 'Renew',
          done: 'renewed',
          reason: (l) => (l['due'] as int) < now ? 'overdue: return it first' : ((l['renewals'] as int) >= 2 ? 'renewed twice already' : null),
          run: (l) async {
            renewLoanNow(s, l);
            return null;
          },
        ),
    ],
    builder: (context, rows, sel) => Group(
      title: title,
      count: rows.isEmpty ? null : rows.length,
      empty: empty,
      children: [for (final l in rows) SelectableItem(id: hexOf(l['id']), item: _loan(context, s, l, isLate: (l['due'] as int) < now))],
    ),
  );
}

/// Books out now, soonest due first, and the last ones that came back.
List<Widget> loansList(BuildContext context, SchoolCtx s) {
  final back = s.db.select(
    'SELECT l.*, b.title, CASE l.kind WHEN 0 THEN st.name ELSE u.name END AS who, c.code FROM loans l JOIN books b ON b.id = l.book LEFT JOIN copies c ON c.id = l.copy '
    'LEFT JOIN students st ON st.id = l.borrower AND l.kind = 0 LEFT JOIN users u ON u.id = l.borrower AND l.kind = 1 WHERE l.state != 0 ORDER BY l.returned DESC LIMIT 15',
  );
  return [
    _outList(context, s, id: 'loans-out', title: 'Out now', empty: 'Nothing is out.'),
    Group(
      title: 'Back lately',
      empty: 'Nothing has come back yet.',
      children: [
        for (final l in back)
          Item(
            icon: RIcons.book,
            leading: l['kind'] == 0 ? studentFace(l['borrower'], l['who']) : userFace(l['borrower'], l['who']),
            tint: l['state'] == 1 ? Tint.muted : Tint.amber,
            title: '${l['title']} · ${l['who'] ?? 'Someone'}',
            meta: '${loanStates[(l['state'] as int).clamp(0, 3)]} ${dayLabel((l['returned'] as int?) ?? (l['lent'] as int))}',
          ),
      ],
    ),
  ];
}

List<Widget> overdueList(BuildContext context, SchoolCtx s) => [_outList(context, s, id: 'loans-overdue', title: 'Overdue', empty: 'Nothing is overdue.', overdueOnly: true)];

/// How many books a person may hold and for how long: the school's rule for lending.
List<Widget> limitsList(BuildContext context, SchoolCtx s) {
  final lim = loanLimits(s.db), may = s.access.anywhere('keeping', 'library');
  return [
    Group(
      title: 'Borrowing limits',
      children: [
        Item(icon: RIcons.book, title: 'Books at a time', meta: 'Most one person may hold', right: '${lim.max}', onTap: may ? () => editBookLimits(context) : null),
        Item(icon: Icons.schedule, title: 'Days to keep a book', meta: 'Before it is due back', right: '${lim.days}', onTap: may ? () => editBookLimits(context) : null),
        if (may) Item(icon: Icons.edit_outlined, title: 'Change the limits', onTap: () => editBookLimits(context)),
      ],
    ),
  ];
}

/// How many books a person may hold at once and for how many days (the school's rule for lending).
Future<void> editBookLimits(BuildContext context) async {
  final s = School.of(context);
  final lim = loanLimits(s.db), on = boardingOn(s.db);
  final r = await askSheet(context, title: 'Book limits', fields: [Ask('max', 'Books at a time', number: true, initial: '${lim.max}', min: 1, max: 50), Ask('days', 'Days to keep a book', number: true, initial: '${lim.days}', min: 1, max: 365)], action: 'Save');
  if (r == null) return;
  final max = int.parse(r['max']!), days = int.parse(r['days']!);
  s.sync.act('keeping', 'library', KeepingLibrary(max: Int64(max), days: Int64(days)), what: 'Set the book limits', local: (l) => l.put('keeping', {'id': bytesOf(s.id), 'boarding': on ? 1 : 0, 'loanmax': max, 'loandays': days, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done('Saved.', offline: !s.sync.online);
}

/// Lends a book: choose one with a copy on the shelf, then who has it.
Future<void> lendABook(BuildContext context) async {
  final s = School.of(context);
  final rows = s.db.select('SELECT b.id, b.title, b.author, (SELECT count(*) FROM copies c WHERE c.book = b.id AND c.status = 0) AS free FROM books b ORDER BY b.title');
  final free = [for (final b in rows) if ((b['free'] as int) > 0) b];
  if (free.isEmpty) return toast(rows.isEmpty ? 'Add a book first.' : 'No copy is on the shelf to lend.');
  final pick = await pickFrom(context, title: 'Which book', items: [for (final b in free) (hexOf(b['id']), b['title'] as String, [if (b['author'] != null) b['author'], '${b['free']} in'].join(' · '))]);
  if (pick == null || !context.mounted) return;
  final copy = s.db.first('SELECT * FROM copies WHERE book = ? AND status = 0 ORDER BY code LIMIT 1', [bytesOf(pick)]);
  if (copy == null) return;
  return lend(context, copy);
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
      final copies = s.db.select('SELECT * FROM copies WHERE book = ? AND status != 4 ORDER BY code', [b['id']]);
      return DrillPage(
        title: b['title'] as String,
        subtitle: [if (b['author'] != null) b['author'], if (b['shelf'] != null) 'Shelf ${b['shelf']}'].join(' · '),
        actions: [
          if (s.access.anywhere('books', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Edit book', onPressed: () => editBook(context, b)),
          if (s.access.anywhere('copies', 'make')) Tip(icon: LucideIcons.hash, label: 'Edit quantity', onPressed: () => editQuantity(context, b)),
        ],
        action: s.access.anywhere('copies', 'add') ? 'Add a copy' : null,
        onAction: () => addCopy(context, b),
        children: [
          ManagedList<Map<String, Object?>>(
            id: 'copies-$book',
            what: 'copies',
            specs: [FilterSpec('status', 'State', [for (var i = 0; i < copyStates.length; i++) ('$i', copyStates[i])])],
            rowsFor: (f) => [for (final c in copies) if (f['status'] == null || '${c['status']}' == f['status']) c],
            keyOf: (c) => hexOf(c['id']),
            actions: [
              if (s.access.anywhere('copies', 'mend'))
                BulkAction<Map<String, Object?>>(
                  icon: LucideIcons.wrench,
                  label: 'Mend',
                  done: 'back on the shelf',
                  reason: (c) => c['status'] == 2 || c['status'] == 3 ? null : 'not lost or damaged',
                  run: (c) async {
                    mendNow(s, c);
                    return null;
                  },
                ),
              if (s.access.anywhere('copies', 'shelve'))
                BulkAction<Map<String, Object?>>(
                  icon: LucideIcons.libraryBig,
                  label: 'Set the shelf',
                  done: 'moved',
                  batch: (rows) async {
                    final r = await askSheet(context, title: 'Shelf for ${rows.length == 1 ? 'this copy' : '${rows.length} copies'}', fields: [Ask('shelf', 'Shelf', words: const [], used: used(s.db, 'books', 'shelf'))], action: 'Set');
                    if (r == null) return 'cancelled';
                    for (final c in rows) {
                      s.sync.act('copies', 'shelve', CopiesShelve(id: c['id'] as List<int>, shelf: r['shelf']), what: 'Put ${c['code']} on shelf ${r['shelf']}', local: (l) => l.put('copies', {'id': c['id'], 'shelf': r['shelf'], 'updated': _now()}));
                    }
                    return null;
                  },
                ),
            ],
            builder: (context, rows, sel) => Group(
              title: 'Copies',
              count: rows.length,
              empty: 'No copies yet.',
              children: [
                for (final c in rows)
                  SelectableItem(
                    id: hexOf(c['id']),
                    item: Item(
                      icon: RIcons.book,
                      title: c['code'] as String,
                      meta: copyStates[(c['status'] as int).clamp(0, 3)],
                      tag: c['status'] == 0 ? 'In' : null,
                      action: c['status'] == 0 && s.access.anywhere('loans', 'lend') ? 'Lend' : (c['status'] == 2 || c['status'] == 3) && s.access.anywhere('copies', 'mend') ? 'Mend' : null,
                      onAction: c['status'] == 0 ? () => lend(context, c) : () => mend(context, c),
                    ),
                  ),
              ],
            ),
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

/// copies.mend with its local change.
void mendNow(SchoolCtx s, Map<String, Object?> c) => s.sync.act('copies', 'mend', CopiesMend(id: c['id'] as List<int>), what: 'Put ${c['code']} back on the shelf', local: (l) => l.put('copies', {'id': c['id'], 'status': 0, 'updated': _now()}));

Future<void> mend(BuildContext context, Map<String, Object?> c) async {
  final s = School.of(context);
  mendNow(s, c);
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

/// loans.return with its local change (the caller asked first when it needs to).
void returnLoanNow(SchoolCtx s, Map<String, Object?> loan) {
  final now = _now();
  s.sync.act('loans', 'return', LoansReturn(id: loan['id'] as List<int>), what: 'Took back ${loan['title']}', local: (l) {
    l.put('loans', {'id': loan['id'], 'returned': now, 'state': 1});
    l.put('copies', {'id': loan['copy'], 'status': 0, 'updated': now});
  });
}

/// loans.renew with its local change.
void renewLoanNow(SchoolCtx s, Map<String, Object?> loan) => s.sync.act('loans', 'renew', LoansRenew(id: loan['id'] as List<int>), what: 'Renewed ${loan['title']}', local: (l) => l.put('loans', {'id': loan['id'], 'due': (loan['due'] as int) + loanLimits(s.db).days * day, 'renewals': (loan['renewals'] as int) + 1}));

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

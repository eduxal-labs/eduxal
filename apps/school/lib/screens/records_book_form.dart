// The library's book form (new book, edit book) and its quantity: subject, category and shelf are selects (the school's subjects and General;
// the usual categories; the shelves in use, or a new one), a new book asks how many copies there are, and "Edit quantity" makes or withdraws copies
// in one action each (the server makes the codes, up to 500 at once; withdrawing takes only copies on the shelf).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/select_field.dart';
import 'specialties.dart' show subjectNames;

/// The usual kinds of book. A school may add its own word.
const bookCategories = ['Textbook', 'Set book', 'Novel', 'Storybook', 'Reference', 'Revision', "Teacher's guide", 'Magazine', 'Religious', 'Other'];

/// What a book is called in the form: every part optional but the title.
class BookDraft {
  BookDraft({this.title = '', this.author, this.subject, this.category, this.shelf, this.isbn, this.copies = 0, this.prefix});
  String title;
  String? author, subject, category, shelf, isbn, prefix;
  int copies;
}

/// Words already used in a column of a table (so a form offers them first).
List<String> usedWords(Db db, String table, String column) => [
  for (final r in db.select('SELECT DISTINCT $column AS w FROM $table WHERE $column IS NOT NULL AND $column != \'\' ORDER BY $column')) r['w'] as String,
];

/// The book form in a sheet. With [askCopies] (a new book) it also asks how many copies there are. Null when closed without saving.
Future<BookDraft?> bookSheet(BuildContext context, {BookDraft? initial, bool askCopies = false, String action = 'Save'}) {
  final s = School.of(context);
  final d = initial ?? BookDraft();
  final subjects = {...subjectNames(s.db), 'General'}.toList()..sort();
  return openSheet<BookDraft>(
    context,
    title: askCopies ? 'New book' : 'Edit book',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(initialValue: d.title, decoration: const InputDecoration(labelText: 'Title'), onChanged: (v) => d.title = v),
          const SizedBox(height: 12),
          TextFormField(initialValue: d.author ?? '', decoration: const InputDecoration(labelText: 'Author (optional)'), onChanged: (v) => d.author = v.trim().isEmpty ? null : v.trim()),
          const SizedBox(height: 12),
          WordSelect(label: 'Subject', value: d.subject, options: subjects, used: usedWords(s.db, 'books', 'subject'), clearLabel: 'None', onChanged: (v) => set(() => d.subject = v)),
          const SizedBox(height: 12),
          WordSelect(label: 'Category', value: d.category, options: bookCategories, used: usedWords(s.db, 'books', 'category'), clearLabel: 'None', onChanged: (v) => set(() => d.category = v)),
          const SizedBox(height: 12),
          WordSelect(label: 'Shelf', value: d.shelf, used: usedWords(s.db, 'books', 'shelf'), clearLabel: 'None', otherTitle: 'A new shelf', onChanged: (v) => set(() => d.shelf = v)),
          const SizedBox(height: 12),
          TextFormField(initialValue: d.isbn ?? '', keyboardType: TextInputType.number, maxLength: 20, decoration: const InputDecoration(labelText: 'ISBN (optional)'), onChanged: (v) => d.isbn = v.trim().isEmpty ? null : v.trim()),
          if (askCopies) ...[
            const SizedBox(height: 4),
            TextFormField(
              initialValue: d.copies == 0 ? '' : '${d.copies}',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'How many copies (up to 500)', hintText: '0 to add them later'),
              onChanged: (v) => d.copies = int.tryParse(v.trim()) ?? 0,
            ),
            const SizedBox(height: 12),
            TextFormField(initialValue: d.prefix ?? '', maxLength: 12, decoration: const InputDecoration(labelText: 'Code starts with (optional)', hintText: 'Made from the title when empty'), onChanged: (v) => d.prefix = v.trim().isEmpty ? null : v.trim()),
          ],
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () {
              if (d.title.trim().isEmpty) return toast('The title is needed.', bad: true);
              if (d.copies < 0 || d.copies > 500) return toast('Copies: 0 to 500 at a time.', bad: true);
              Navigator.of(c).pop(d);
            },
            child: Text(action),
          ),
        ],
      ),
    ),
  );
}

/// A new book, and its copies when the form says how many.
Future<void> addBookWithCopies(BuildContext context) async {
  final s = School.of(context);
  final d = await bookSheet(context, askCopies: true, action: 'Add');
  if (d == null) return;
  final id = newId(), now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'books',
    'add',
    BooksAdd(id: id, title: d.title.trim(), author: d.author, subject: d.subject, category: d.category, shelf: d.shelf, isbn: d.isbn),
    what: 'Added the book ${d.title.trim()}',
    local: (l) => l.put('books', {'id': id, 'title': d.title.trim(), 'author': d.author, 'subject': d.subject, 'category': d.category, 'shelf': d.shelf, 'isbn': d.isbn, 'created': now}),
  );
  if (d.copies > 0) {
    // the school makes the codes; the copies appear on this device when it answers
    s.sync.act('copies', 'make', CopiesMake(book: id, count: Int64(d.copies), prefix: d.prefix, shelf: d.shelf), what: 'Made ${d.copies} copies of ${d.title.trim()}');
  }
  done(d.copies > 0 ? 'Book added with ${d.copies} copies.' : 'Book added.', offline: !s.sync.online);
}

/// Changes a book's details.
Future<void> editBook(BuildContext context, Map<String, Object?> b) async {
  final s = School.of(context);
  final d = await bookSheet(
    context,
    initial: BookDraft(title: b['title'] as String, author: b['author'] as String?, subject: b['subject'] as String?, category: b['category'] as String?, shelf: b['shelf'] as String?, isbn: b['isbn'] as String?),
  );
  if (d == null) return;
  s.sync.act(
    'books',
    'edit',
    BooksEdit(id: b['id'] as List<int>, title: d.title.trim(), author: d.author ?? '', subject: d.subject ?? '', category: d.category ?? '', shelf: d.shelf ?? '', isbn: d.isbn ?? ''),
    what: 'Changed the book ${d.title.trim()}',
    local: (l) => l.put('books', {'id': b['id'], 'title': d.title.trim(), 'author': d.author, 'subject': d.subject, 'category': d.category, 'shelf': d.shelf, 'isbn': d.isbn}),
  );
  done('Book saved.', offline: !s.sync.online);
}

/// How many copies of a book there are, by shelf state: on the shelf, out, lost or damaged. Withdrawn copies are not counted.
({int total, int shelf, int out, int lost, int damaged}) copyCounts(Db db, Object book) {
  int n(int status) => db.count('SELECT count(*) FROM copies WHERE book = ? AND status = ?', [book, status]);
  final shelf = n(0), out = n(1), lost = n(2), damaged = n(3);
  return (total: shelf + out + lost + damaged, shelf: shelf, out: out, lost: lost, damaged: damaged);
}

/// Edit quantity: make more copies (codes made by the school, up to 500 at once) or withdraw some (only copies on the shelf; the others stay).
Future<void> editQuantity(BuildContext context, Map<String, Object?> b) async {
  final s = School.of(context);
  final c0 = copyCounts(s.db, b['id']!);
  final go = await openSheet<({int diff, String prefix})>(context, title: 'Quantity · ${b['title']}', builder: (c) => _QuantitySheet(counts: c0));
  if (go == null || !context.mounted) return;
  if (go.diff > 0) {
    s.sync.act('copies', 'make', CopiesMake(book: b['id'] as List<int>, count: Int64(go.diff), prefix: go.prefix.isEmpty ? null : go.prefix), what: 'Made ${go.diff} copies of ${b['title']}');
    done('Adding ${go.diff} ${go.diff == 1 ? 'copy' : 'copies'}.', offline: !s.sync.online);
  } else {
    final take = -go.diff < c0.shelf ? -go.diff : c0.shelf;
    s.sync.act('copies', 'withdraw', CopiesWithdraw(book: b['id'] as List<int>, count: Int64(take)), what: 'Withdrew $take copies of ${b['title']}');
    final stay = -go.diff - take;
    done('Withdrew $take ${take == 1 ? 'copy' : 'copies'}.${stay > 0 ? ' $stay more ${stay == 1 ? 'is' : 'are'} out, lost or damaged and stay${stay == 1 ? 's' : ''}.' : ''}', offline: !s.sync.online);
  }
}

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({required this.counts});
  final ({int total, int shelf, int out, int lost, int damaged}) counts;
  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  late final _want = TextEditingController(text: '${widget.counts.total}');
  final _prefix = TextEditingController();

  @override
  void dispose() {
    _want.dispose();
    _prefix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c0 = widget.counts;
    final to = int.tryParse(_want.text.trim());
    final diff = to == null ? 0 : to - c0.total;
    String say;
    if (to == null || to < 0 || to > 5000) {
      say = 'Enter how many copies the school has.';
    } else if (diff == 0) {
      say = 'No change.';
    } else if (diff > 0) {
      say = diff > 500 ? 'Up to 500 copies can be added at once.' : 'Adds $diff ${diff == 1 ? 'copy' : 'copies'}, each with its own code.';
    } else {
      final take = -diff < c0.shelf ? -diff : c0.shelf, stay = -diff - take;
      say = stay > 0
          ? 'Only ${c0.shelf} ${c0.shelf == 1 ? 'copy is' : 'copies are'} on the shelf: $take will be withdrawn. $stay more ${stay == 1 ? 'is' : 'are'} out, lost or damaged and stay${stay == 1 ? 's' : ''}.'
          : 'Withdraws $take ${take == 1 ? 'copy' : 'copies'} from the shelf. Copies that are out stay.';
    }
    final ok = !(diff == 0 || to == null || to < 0 || diff > 500 || (diff < 0 && c0.shelf == 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Total ${c0.total} · On the shelf ${c0.shelf} · Out ${c0.out}${c0.lost + c0.damaged > 0 ? ' · Lost or damaged ${c0.lost + c0.damaged}' : ''}', style: Ex.text(size: 14, color: kMuted)),
        const SizedBox(height: 12),
        TextField(controller: _want, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total copies'), onChanged: (_) => setState(() {})),
        if (diff > 0) ...[
          const SizedBox(height: 12),
          TextField(controller: _prefix, maxLength: 12, decoration: const InputDecoration(labelText: 'Code starts with (optional)', hintText: 'Made from the title when empty')),
        ],
        const SizedBox(height: 8),
        Text(say, style: Ex.text(size: 13.5, color: kMuted)),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: ok ? () => Navigator.of(context).pop((diff: diff, prefix: _prefix.text.trim())) : null,
          child: Text(diff > 0 ? 'Add copies' : 'Withdraw copies'),
        ),
      ],
    );
  }
}

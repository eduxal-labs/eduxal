// Long lists draw a page of rows at a time (lib/ui/paging.dart), also the books, copies, equipment and unpaid students; the filters and
// "All" in a selection still cover every row, not only the page.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/office_fees.dart';
import 'package:eduxal_school/screens/records_equipment.dart';
import 'package:eduxal_school/screens/records_library.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/selection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'records_pages_test.dart' show b, hid, now, pump, roles, school;
import 'support/harness.dart' show idOf, insertRow, memorySchool, pumpPage;

int rows(WidgetTester t) => find.byType(SelectableItem).evaluate().length + find.byType(SelectableBox).evaluate().length;

void main() {
  setUp(FilterState.forgetAll);

  testWidgets('450 books: a page is drawn, Show more adds another, the filter reaches the ones past the page, All selects every book', (t) async {
    final s = await school(roles['owner']!());
    s.db.execute('BEGIN');
    for (var i = 0; i < 450; i++) {
      s.db.execute('INSERT INTO books (id, title, author, subject, category, shelf, isbn, created) VALUES (?, ?, NULL, NULL, NULL, ?, NULL, ?)', [b(1000 + i), 'Book ${i.toString().padLeft(3, '0')}', i >= 440 ? 'C' : (i >= 20 ? 'B' : 'A'), now]);
    }
    s.db.execute('COMMIT');
    s.db.touch({'books'});
    await pump(t, s, const LibraryPage(), size: const Size(390, 40000));
    expect(rows(t), 100, reason: 'a page, not 450 rows built at once');
    expect(find.text('Book 099'), findsOneWidget);
    expect(find.text('Book 100'), findsNothing);
    expect(find.textContaining('350 left'), findsOneWidget);
    await t.tap(find.textContaining('Show more'));
    await t.pumpAndSettle();
    expect(rows(t), 200);
    // a filter works on every book
    FilterState.of('books').set('shelf', 'C');
    await t.pumpAndSettle();
    expect(rows(t), 10);
    expect(find.text('Book 449'), findsOneWidget, reason: 'a book far past the first page is found by the filter');
    FilterState.of('books').clear();
    await t.pumpAndSettle();
    // All covers the 450, not the 100 drawn
    await t.longPress(find.text('Book 000'));
    await t.pumpAndSettle();
    await t.tap(find.text('All'));
    await t.pumpAndSettle();
    expect(find.text('450 selected'), findsOneWidget);
  });

  testWidgets('250 copies of a book are paged, and filtered over all of them', (t) async {
    final s = await school(roles['owner']!());
    s.db.execute("INSERT INTO books (id, title, created) VALUES (?, 'Big book', ?)", [b(2000), now]);
    s.db.execute('BEGIN');
    for (var i = 0; i < 250; i++) {
      s.db.execute('INSERT INTO copies (id, book, code, status, created, updated) VALUES (?, ?, ?, ?, ?, ?)', [b(3000 + i), b(2000), 'BB-${i.toString().padLeft(3, '0')}', i == 249 ? 2 : 0, now, now]);
    }
    s.db.execute('COMMIT');
    s.db.touch({'books', 'copies'});
    await pump(t, s, BookPage(book: hid(2000)), size: const Size(390, 30000));
    expect(rows(t), 100);
    FilterState.of('copies-${hid(2000)}').set('status', '2');
    await t.pumpAndSettle();
    expect(rows(t), 1);
    expect(find.text('BB-249'), findsOneWidget);
  });

  testWidgets('350 pieces of equipment are paged', (t) async {
    final s = await school(roles['owner']!());
    s.db.execute('BEGIN');
    for (var i = 0; i < 350; i++) {
      s.db.execute('INSERT INTO assets (id, name, tag, category, place, condition, status, created, updated) VALUES (?, ?, ?, ?, NULL, 1, 0, ?, ?)', [b(4000 + i), 'Item ${i.toString().padLeft(3, '0')}', 'T-${i.toString().padLeft(3, '0')}', 'Desk', now, now]);
    }
    s.db.execute('COMMIT');
    s.db.touch({'assets'});
    await pump(t, s, const EquipmentPage(), size: const Size(390, 40000));
    expect(rows(t), 100);
    expect(find.textContaining('250 left'), findsOneWidget);
    await t.longPress(find.textContaining('Item 000'));
    await t.pumpAndSettle();
    await t.tap(find.text('All'));
    await t.pumpAndSettle();
    expect(find.text('350 selected'), findsOneWidget);
  });

  testWidgets('300 unpaid students are paged, and All selects every one', (t) async {
    final s = await memorySchool(test: false);
    final n = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
    insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
    insertRow(s.db, 'grades', {'id': idOf(10), 'curriculum': idOf(1), 'name': 'Grade 1', 'position': 0});
    insertRow(s.db, 'streams', {'id': idOf(20), 'grade': idOf(10), 'name': 'Blue', 'year': year, 'created': n, 'updated': n});
    insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': n - 86400000, 'ends': n + 60 * 86400000});
    insertRow(s.db, 'structures', {'id': idOf(80), 'name': 'Tuition', 'term': idOf(30), 'resource': 0, 'due': n, 'status': 1, 'staff': idOf(90), 'created': n, 'updated': n});
    s.db.execute('BEGIN');
    for (var i = 0; i < 300; i++) {
      final id = [0, 0, 0, 0, 0, 0, 0, 0, 0, 1 + (i >> 8), i & 255, 5];
      insertRow(s.db, 'students', {'id': id, 'name': 'Student ${i.toString().padLeft(3, '0')}', 'number': 1 + i, 'gender': 1, 'status': 0, 'created': n, 'updated': n});
      insertRow(s.db, 'placements', {'stream': idOf(20), 'student': id, 'joined': n});
      insertRow(s.db, 'invoices', {'id': [0, 0, 0, 0, 0, 0, 0, 0, 0, 5 + (i >> 8), i & 255, 6], 'student': id, 'structure': idOf(80), 'number': 1 + i, 'total': 500000, 'waived': 0, 'settled': 0, 'due': n, 'status': 0, 'created': n, 'updated': n});
    }
    s.db.execute('COMMIT');
    s.db.touch({'students', 'placements', 'invoices'});
    await pumpPage(t, s, const FeesArea(only: true, tab: 'owing'), size: const Size(390, 40000));
    expect(rows(t), 100, reason: 'a page of the 300');
    expect(find.textContaining('200 left'), findsOneWidget);
    await t.longPress(find.text('Student 000'));
    await t.pumpAndSettle();
    await t.tap(find.text('All'));
    await t.pumpAndSettle();
    expect(find.text('300 selected'), findsOneWidget);
  });
}

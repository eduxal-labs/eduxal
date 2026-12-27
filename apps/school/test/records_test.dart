import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/ui/icons.dart';
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/office.dart';
import 'package:eduxal_school/screens/records.dart';
import 'package:eduxal_school/screens/records_data.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

String id(int n) => n.toRadixString(16).padLeft(24, '0');
final day0 = DateTime.utc(2027, 1, 5).millisecondsSinceEpoch;

void main() {
  group('sums', () {
    final moves = <Map<String, Object?>>[
      {'kind': 2, 'delta': -10, 'cost': 100, 'time': day0 + 10 * 3600000},
      {'kind': 1, 'delta': -5, 'cost': 50, 'time': day0 + day},
      {'kind': 0, 'delta': 99, 'cost': 9, 'time': day0 + day},
      {'kind': 2, 'delta': -1, 'cost': 7, 'time': day0 + 28 * day},
    ];
    final terms = <Map<String, Object?>>[
      {'year': 2027, 'number': 1, 'starts': day0 - day, 'ends': day0 + 26 * day},
    ];
    test('only what went out is counted, by day, week, month, term and year', () {
      expect(totals(moves, 'day').map((t) => '${t.key}:${t.qty}:${t.cost}'), ['2027-01-05:10:100', '2027-01-06:5:50', '2027-02-02:1:7']);
      expect(totals(moves, 'week').map((t) => t.qty), [15, 1]);
      expect(totals(moves, 'week').first.key, '2027-01-04', reason: 'weeks start on Monday');
      expect(totals(moves, 'month').map((t) => '${t.key}:${t.cost}'), ['2027-01:150', '2027-02:7']);
      expect(totals(moves, 'term', terms).map((t) => t.key), ['2027 term 1', 'no term']);
      expect(totals(moves, 'year').single.qty, 16);
    });
  });

  group('on a device', () {
    late Db db;
    setUp(() {
      final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
      db = Db.memory();
      Schema.from(raw).apply(db);
    });

    test('boarding is off until the school switches it on; loan limits have defaults', () {
      expect(boardingOn(db), isFalse);
      expect(loanLimits(db), (max: 3, days: 14));
      final now = DateTime.now().millisecondsSinceEpoch;
      db.execute('INSERT INTO keeping (id, boarding, loanmax, loandays, updated) VALUES (?, 1, 2, 7, ?)', [bytesOf(id(1)), now]);
      expect(boardingOn(db), isTrue);
      expect(loanLimits(db), (max: 2, days: 7));
    });

    test('overdue loans list the longest overdue first, and only those still out', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      db.execute('INSERT INTO books (id, title, created) VALUES (?, ?, ?)', [bytesOf(id(10)), 'Atlas', now]);
      db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, 1, 0, 0, ?, ?)', [bytesOf(id(20)), 'Brian', now, now]);
      void loan(int n, int due, int state) => db.execute(
        'INSERT INTO loans (id, copy, book, kind, borrower, lent, due, renewals, state, user) VALUES (?, ?, ?, 0, ?, ?, ?, 0, ?, ?)',
        [bytesOf(id(n)), bytesOf(id(n + 50)), bytesOf(id(10)), bytesOf(id(20)), now - 30 * day, due, state, bytesOf(id(2))],
      );
      loan(30, now - 5 * day, 0);
      loan(31, now - 9 * day, 0);
      loan(32, now + 3 * day, 0);
      loan(33, now - 20 * day, 1);
      final late = overdueLoans(db, now);
      expect(late.map((l) => hexOf(l['id'])), [id(31), id(30)]);
      expect(late.first['who'], 'Brian');
    });

    test('a reference names an item, an asset or a book copy', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      db.execute('INSERT INTO stores (id, name, kind, created) VALUES (?, ?, 3, ?)', [bytesOf(id(1)), 'Lab store', now]);
      db.execute('INSERT INTO stock (id, store, name, unit, low, balance, archived, created, updated) VALUES (?, ?, ?, ?, 0, 5, 0, ?, ?)', [bytesOf(id(2)), bytesOf(id(1)), 'Beaker', 'pcs', now, now]);
      db.execute('INSERT INTO assets (id, name, tag, category, condition, status, created, updated) VALUES (?, ?, ?, ?, 1, 0, ?, ?)', [bytesOf(id(3)), 'Projector', 'EQ-1', 'Teaching', now, now]);
      db.execute('INSERT INTO books (id, title, created) VALUES (?, ?, ?)', [bytesOf(id(4)), 'Atlas', now]);
      db.execute('INSERT INTO copies (id, book, code, status, created, updated) VALUES (?, ?, ?, 0, ?, ?)', [bytesOf(id(5)), bytesOf(id(4)), 'AT-1', now, now]);
      expect(RecordRef(RecordRef.item, id(2)).name(db), 'Beaker');
      expect(RecordRef(RecordRef.asset, id(3)).name(db), 'Projector EQ-1');
      expect(RecordRef(RecordRef.copy, id(5)).name(db), 'Atlas AT-1');
      expect(RecordRef(RecordRef.copy, id(99)).name(db), isNull);
    });
  });

  group('screens', () {
    late SchoolCtx ctx;
    Future<void> build({Map<String, dynamic>? ready}) async {
      SharedPreferences.setMockInitialValues({});
      final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
      final cat = Catalogue.parse(raw);
      final schema = Schema.from(raw);
      final tokens = await TokenStore.open('t');
      final sync = SchoolSync.memory(id(900), tokens, UserStore(Db.memory()));
      ctx = SchoolCtx(
        id: id(900),
        name: 'Test School',
        sync: sync,
        access: Access.compute(sync.db, id(1), cat, ready ?? {'owner': true, 'can': []}),
        currency: 'KES',
        openSection: (_) {},
      );
      expect(schema.tables.containsKey('movements'), isTrue);
    }

    Future<void> show(WidgetTester t, Widget page, Size size) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(theme: schoolTheme(), home: Scaffold(body: School(ctx: ctx, child: page))));
      await t.pump();
    }

    const phone = Size(390, 844), desktop = Size(1280, 800);

    testWidgets('an empty school shows an empty state with a + on phone and desktop; boarding is hidden', (t) async {
      await build();
      for (final size in [phone, desktop]) {
        await show(t, const RecordsArea(), size);
        expect(find.text('No stores yet'), findsOneWidget);
        expect(find.text('Boarding'), findsNothing, reason: 'boarding is off');
        expect(find.byIcon(Icons.add), findsWidgets);
      }
    });

    testWidgets('boarding shows only while it is on, and switching it off hides it without deleting', (t) async {
      await build();
      final db = ctx.db, now = DateTime.now().millisecondsSinceEpoch;
      await show(t, const RecordsArea(), phone);
      expect(find.text('Boarding'), findsNothing);
      db.execute('INSERT INTO keeping (id, boarding, loanmax, loandays, updated) VALUES (?, 1, 3, 14, ?)', [bytesOf(id(900)), now]);
      db.touch({'keeping'});
      await t.pump();
      expect(find.text('Boarding'), findsOneWidget);
      db.execute('INSERT INTO houses (id, name, gender, created) VALUES (?, ?, 1, ?)', [bytesOf(id(5)), 'Kilimanjaro', now]);
      db.execute('UPDATE keeping SET boarding = 0');
      db.touch({'keeping'});
      await t.pump();
      expect(find.text('Boarding'), findsNothing);
      expect(db.count('SELECT count(*) FROM houses'), 1, reason: 'hidden, never deleted');
    });

    testWidgets('a change shows at once, is queued with what undoes it, and survives going offline', (t) async {
      await build();
      await show(t, const RecordsArea(), phone);
      final sent = ctx.sync.act('stores', 'add', StoresAdd(id: bytesOf(id(7)), name: 'Kitchen store', kind: Int64(1)), what: 'Added the store Kitchen store', local: (l) => l.put('stores', {'id': bytesOf(id(7)), 'name': 'Kitchen store', 'kind': 1, 'created': 1}));
      await t.pump();
      expect(sent, isFalse, reason: 'offline: it waits for the connection');
      expect(find.text('KITCHEN STORE · KITCHEN'), findsOneWidget);
      final queued = ctx.db.select('SELECT "values" FROM changes WHERE status = 0');
      expect(queued.length, 1);
      final undo = (jsonDecode(queued.single['values'] as String) as Map)['undo'] as List;
      expect(undo.length, 1, reason: 'the row can be taken back if the school refuses');
    });

    testWidgets('stock shows low items, and the library lists overdue books', (t) async {
      await build();
      final db = ctx.db, now = DateTime.now().millisecondsSinceEpoch;
      db.execute('INSERT INTO stores (id, name, kind, created) VALUES (?, ?, 1, ?)', [bytesOf(id(1)), 'Kitchen', now]);
      db.execute('INSERT INTO stock (id, store, name, unit, low, balance, archived, created, updated) VALUES (?, ?, ?, ?, 20, 8, 0, ?, ?)', [bytesOf(id(2)), bytesOf(id(1)), 'Rice', 'kg', now, now]);
      await show(t, const RecordsArea(), phone);
      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Low'), findsOneWidget);
      expect(find.textContaining('running low'), findsOneWidget);
      db.execute('INSERT INTO books (id, title, created) VALUES (?, ?, ?)', [bytesOf(id(10)), 'Atlas', now]);
      db.execute('INSERT INTO copies (id, book, code, status, created, updated) VALUES (?, ?, ?, 1, ?, ?)', [bytesOf(id(11)), bytesOf(id(10)), 'AT-1', now, now]);
      db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, 1, 0, 0, ?, ?)', [bytesOf(id(20)), 'Brian Bett', now, now]);
      db.execute('INSERT INTO loans (id, copy, book, kind, borrower, lent, due, renewals, state, user) VALUES (?, ?, ?, 0, ?, ?, ?, 0, 0, ?)', [bytesOf(id(30)), bytesOf(id(11)), bytesOf(id(10)), bytesOf(id(20)), now - 20 * day, now - 6 * day, bytesOf(id(2))]);
      await t.tap(find.text('Library'));
      await t.pump();
      expect(find.text('Overdue'), findsWidgets);
      expect(find.textContaining('Atlas · Brian Bett'), findsOneWidget);
    });

    testWidgets("a student's page shows their loans and cube, only for those who may read them", (t) async {
      await build();
      final db = ctx.db, now = DateTime.now().millisecondsSinceEpoch;
      db.execute('INSERT INTO books (id, title, created) VALUES (?, ?, ?)', [bytesOf(id(10)), 'Atlas', now]);
      db.execute('INSERT INTO loans (id, copy, book, kind, borrower, lent, due, renewals, state, user) VALUES (?, ?, ?, 0, ?, ?, ?, 0, 0, ?)', [bytesOf(id(30)), bytesOf(id(11)), bytesOf(id(10)), bytesOf(id(20)), now, now + 5 * day, bytesOf(id(2))]);
      db.execute('INSERT INTO keeping (id, boarding, loanmax, loandays, updated) VALUES (?, 1, 3, 14, ?)', [bytesOf(id(900)), now]);
      db.execute('INSERT INTO houses (id, name, gender, created) VALUES (?, ?, 1, ?)', [bytesOf(id(5)), 'Kilimanjaro', now]);
      db.execute('INSERT INTO cubes (id, house, name, capacity, created) VALUES (?, ?, ?, 4, ?)', [bytesOf(id(6)), bytesOf(id(5)), 'Cube A', now]);
      db.execute('INSERT INTO beds (id, student, cube, term, joined, user) VALUES (?, ?, ?, ?, ?, ?)', [bytesOf(id(7)), bytesOf(id(20)), bytesOf(id(6)), bytesOf(id(8)), now, bytesOf(id(2))]);
      await show(t, Builder(builder: (c) => recordsOfStudent(c, id(20))), phone);
      expect(find.text('LIBRARY BOOKS'), findsOneWidget);
      expect(find.text('Atlas'), findsOneWidget);
      expect(find.text('Kilimanjaro · Cube A'), findsOneWidget);
      // Someone who may read neither sees nothing.
      await build(ready: {'owner': false, 'can': []});
      ctx.db.execute('INSERT INTO books (id, title, created) VALUES (?, ?, ?)', [bytesOf(id(10)), 'Atlas', now]);
      await show(t, Builder(builder: (c) => recordsOfStudent(c, id(20))), phone);
      expect(find.text('LIBRARY BOOKS'), findsNothing);
      expect(find.text('BOARDING'), findsNothing);
    });

    testWidgets('someone who holds nothing in Records gets no Records area', (t) async {
      await build(ready: {'owner': false, 'can': []});
      expect(ctx.access.officeAreas.where((a) => a.key == 'records'), isEmpty);
      await show(t, const RecordsArea(), phone);
      expect(find.textContaining('Nothing here is shared'), findsOneWidget);
      await build();
      expect(ctx.access.officeAreas.where((a) => a.key == 'records'), isNotEmpty);
      expect(areaSummary(ctx, 'records').meta, isNotEmpty);
    });
  });
}

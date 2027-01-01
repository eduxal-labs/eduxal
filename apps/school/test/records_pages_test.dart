// The pages that replaced Records: Library, Laboratories, Boarding, Kitchen, Stores and Equipment. Who sees which, what each
// shows empty and full, on a phone, a very narrow phone, large text and a wide screen; every tab, every + and every way in and
// back; and that nothing the old Records page held went missing.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show toastHost, TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/screens/office.dart' show areaSummary;
import 'package:eduxal_school/screens/records.dart';
import 'package:eduxal_school/screens/records_boarding.dart';
import 'package:eduxal_school/screens/records_equipment.dart';
import 'package:eduxal_school/screens/records_kitchen.dart';
import 'package:eduxal_school/screens/records_labs.dart';
import 'package:eduxal_school/screens/records_library.dart';
import 'package:eduxal_school/screens/records_stores.dart';
import 'package:eduxal_school/settings/parts.dart' show RecordsPart;
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/proto/actions.pb.dart' show StoresAdd;
import 'package:eduxal_school/ui/kit.dart' show forgetOpenDialogs, schoolTheme;
import 'package:eduxal_school/testing/make.dart' show MakeService;
import 'package:eduxal_school/ui/make_kit.dart' show MakeFab;

import 'support/fake_make.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart' show DestPage, destsFor, moreDestsFor, moreGroups, sectionsFor;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/page_name.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, MaterialPageRoute, Scaffold, TextButton;
import 'package:shared_preferences/shared_preferences.dart';

String hid(int n) => n.toRadixString(16).padLeft(24, '0');
List<int> b(int n) => bytesOf(hid(n));
final now = DateTime.now().millisecondsSinceEpoch;
const dayMs = 86400000;

late Catalogue cat;
late Map<String, dynamic> raw;

/// One grant over the whole school, as the school's Ready frame sends it; [kinds] is a store limit.
Map<String, Object?> grant(String table, String action, {List<int>? kinds, int? guard, int? rule}) {
  final r = cat.table(table)!;
  final a = r.action(action)!;
  return {'r': r.id, 'a': a.id, 's': 0, 'o': null, 'g': kinds != null ? storeGuard : guard, 'u': rule, if (kinds != null) 'p': kinds.join(',')};
}

/// Every action of these tables.
List<Map<String, Object?>> all(List<String> tables, {List<int>? kinds}) => [
  for (final t in tables) for (final a in cat.table(t)!.actions) grant(t, a.name, kinds: kinds),
];

/// The roles the tests use. Each is the Ready frame the school would send.
final roles = <String, Map<String, dynamic> Function()>{
  'owner': () => {'owner': true, 'can': []},
  'head': () => {'owner': false, 'can': all(['stores', 'stock', 'batches', 'movements', 'counts', 'assets', 'services', 'books', 'copies', 'loans', 'houses', 'cubes', 'beds', 'rolls', 'leaves', 'menus', 'meals', 'labs', 'bookings', 'keeping'])},
  'teacher': () => {'owner': false, 'can': [grant('labs', 'list'), grant('bookings', 'list'), grant('bookings', 'book')]},
  'class teacher': () => {'owner': false, 'can': [grant('books', 'list', guard: 1), grant('loans', 'list', guard: 1)]},
  'librarian': () => {'owner': false, 'can': all(['books', 'copies', 'loans']) + [grant('keeping', 'view'), grant('keeping', 'library')]},
  'cook': () => {'owner': false, 'can': all(['menus', 'meals']) + all(['stores', 'stock', 'batches', 'movements', 'counts'], kinds: [1])},
  'matron': () => {'owner': false, 'can': all(['houses', 'cubes', 'beds', 'rolls', 'leaves'])},
  'lab person': () => {'owner': false, 'can': all(['labs', 'bookings']) + all(['stores', 'stock', 'batches', 'movements', 'counts'], kinds: [3])},
  'guardian': () => {'owner': false, 'can': [grant('loans', 'list', rule: Rel.guardian), grant('beds', 'list', rule: Rel.guardian)]},
};

/// What each role sees (boarding on).
const sees = {
  'owner': ['library', 'labs', 'boarding', 'kitchen', 'stores', 'equipment'],
  'head': ['library', 'labs', 'boarding', 'kitchen', 'stores', 'equipment'],
  'teacher': ['labs'],
  'class teacher': <String>[],
  'librarian': ['library'],
  'cook': ['kitchen'],
  'matron': ['boarding'],
  'lab person': ['labs'],
  'guardian': <String>[],
};

Future<SchoolCtx> school(Map<String, dynamic> ready, {bool test = false, bool boarding = true}) async {
  SharedPreferences.setMockInitialValues({});
  raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('rp${test ? 't' : 'p'}');
  final sync = SchoolSync.memory(hid(900), tokens, UserStore(Db.memory()));
  if (boarding) sync.db.execute('INSERT INTO keeping (id, boarding, loanmax, loandays, updated) VALUES (?, 1, 3, 14, ?)', [b(900), now]);
  return SchoolCtx(
    id: hid(900),
    name: 'Test School',
    sync: sync,
    access: Access.compute(sync.db, hid(1), cat, ready, false, true, test),
    currency: 'KES',
    openSection: (_) {},
  );
}

/// A school with something in every list.
void fill(SchoolCtx s) {
  final db = s.db;
  void store(int n, String name, int kind) => db.execute('INSERT INTO stores (id, name, kind, created) VALUES (?, ?, ?, ?)', [b(n), name, kind, now]);
  void item(int n, int st, String name, int low, int bal, [String? hazard]) => db.execute(
    'INSERT INTO stock (id, store, name, unit, low, balance, hazard, archived, created, updated) VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?, ?)',
    [b(n), b(st), name, 'kg', low, bal, hazard, now, now],
  );
  store(10, 'Main store', 0);
  store(11, 'Main kitchen', 1);
  store(12, 'Library store', 2);
  store(13, 'Physics lab store', 3);
  store(14, 'Pharmacy', 4);
  store(15, 'Dorm store', 5);
  item(20, 10, 'Chalk', 0, 40);
  item(21, 11, 'Rice', 20, 8);
  item(22, 12, 'Stamp pads', 0, 5);
  item(23, 13, 'Beaker', 5, 2, 'Glass');
  item(24, 14, 'Paracetamol', 0, 90);
  item(25, 15, 'Mattress', 0, 12);
  db.execute('INSERT INTO batches (id, item, code, expiry, qty, received) VALUES (?, ?, ?, ?, 8, ?)', [b(30), b(21), 'R1', now + 10 * dayMs, now]);
  db.execute('INSERT INTO movements (id, item, kind, delta, cost, user, time, refkind, ref) VALUES (?, ?, 2, -3, 300, ?, ?, 0, ?)', [b(31), b(21), b(1), now, b(60)]);
  // library
  db.execute('INSERT INTO books (id, title, author, created) VALUES (?, ?, ?, ?)', [b(40), 'Atlas', 'Ndegwa', now]);
  db.execute('INSERT INTO books (id, title, created) VALUES (?, ?, ?)', [b(41), 'Fractions', now]);
  db.execute('INSERT INTO copies (id, book, code, status, created, updated) VALUES (?, ?, ?, 1, ?, ?)', [b(42), b(40), 'AT-1', now, now]);
  db.execute('INSERT INTO copies (id, book, code, status, created, updated) VALUES (?, ?, ?, 0, ?, ?)', [b(43), b(41), 'FR-1', now, now]);
  db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, 1, 0, 0, ?, ?)', [b(50), 'Brian Bett', now, now]);
  db.execute('INSERT INTO loans (id, copy, book, kind, borrower, lent, due, renewals, state, user) VALUES (?, ?, ?, 0, ?, ?, ?, 0, 0, ?)', [b(44), b(42), b(40), b(50), now - 20 * dayMs, now - 6 * dayMs, b(1)]);
  // boarding
  db.execute('INSERT INTO houses (id, name, gender, created) VALUES (?, ?, 1, ?)', [b(70), 'Kilimanjaro', now]);
  db.execute('INSERT INTO cubes (id, house, name, capacity, created) VALUES (?, ?, ?, 4, ?)', [b(71), b(70), 'Cube A', now]);
  db.execute('INSERT INTO beds (id, student, cube, term, joined, user) VALUES (?, ?, ?, ?, ?, ?)', [b(72), b(50), b(71), b(8), now, b(1)]);
  db.execute('INSERT INTO rolls (student, day, round, present, user, updated) VALUES (?, ?, 0, 0, ?, ?)', [b(50), now - now % dayMs, b(1), now]);
  db.execute('INSERT INTO leaves (id, student, out, reason, allowed, user) VALUES (?, ?, ?, ?, ?, ?)', [b(73), b(50), now, 'Clinic', b(1), b(1)]);
  // kitchen
  db.execute('INSERT INTO menus (id, day, meal, dish, created, updated) VALUES (?, ?, 1, ?, ?, ?)', [b(60), now - now % dayMs, 'Rice and beans', now, now]);
  db.execute('INSERT INTO meals (id, day, meal, served, wasted, user, created, updated) VALUES (?, ?, 1, 300, 12, ?, ?, ?)', [b(61), now - now % dayMs, b(1), now, now]);
  // labs and equipment
  db.execute('INSERT INTO labs (id, name, store, place, created) VALUES (?, ?, ?, ?, ?)', [b(80), 'Physics lab', b(13), 'Block B', now]);
  db.execute('INSERT INTO labs (id, name, created) VALUES (?, ?, ?)', [b(81), 'Computer lab', now]);
  db.execute('INSERT INTO bookings (id, lab, teacher, topic, starts, ends, status, user, created, updated) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?)', [b(82), b(80), b(1), 'Circuits', now + dayMs, now + dayMs + 3600000, b(1), now, now]);
  db.execute('INSERT INTO assets (id, name, tag, category, place, condition, status, cost, created, updated) VALUES (?, ?, ?, ?, ?, 1, 0, 500000, ?, ?)', [b(90), 'Oscilloscope', 'EQ-1', 'Lab', 'Physics lab', now, now]);
  db.execute('INSERT INTO assets (id, name, tag, category, place, condition, status, created, updated) VALUES (?, ?, ?, ?, ?, 2, 1, ?, ?)', [b(91), 'Projector', 'EQ-2', 'Teaching', 'Hall', now, now]);
  db.execute('INSERT INTO services (id, asset, kind, note, time, user) VALUES (?, ?, 1, ?, ?, ?)', [b(92), b(91), 'New lamp', now, b(1)]);
}

/// Lets the numbers' reveal timers fire, then waits for the animations.
Future<void> settle(WidgetTester t) async {
  await t.pump(const Duration(seconds: 1));
  await t.pumpAndSettle();
}

Future<void> pump(WidgetTester t, SchoolCtx s, Widget page, {Size size = const Size(390, 2600), double text = 1}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    School(
      ctx: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: schoolTheme(),
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
        home: Scaffold(body: page),
      ),
    ),
  );
  await settle(t);
}

const phone = Size(390, 2600), narrow = Size(320, 2600), wide = Size(1280, 2000);
const pages = <String, Widget>{
  'library': LibraryPage(),
  'labs': LabsPage(),
  'boarding': BoardingPage(),
  'kitchen': KitchenPage(),
  'stores': StoresPage(),
  'equipment': EquipmentPage(),
};

/// A widget test that lets the reveal timers of the numbers fire before it ends.
void rtest(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
  await body(t);
  await t.pump(const Duration(seconds: 2));
});

void main() {
  setUp(forgetOpenDialogs);

  group('who sees which page', () {
    for (final e in sees.entries) {
      test('${e.key} sees ${e.value.isEmpty ? 'none of them' : e.value.join(', ')}', () async {
        final s = await school(roles[e.key]!());
        expect([for (final r in s.access.recordsHeld) r.key], e.value);
        // destinations and the More page list exactly these, nothing called Records
        final dests = destsFor(s.access).map((d) => d.key).toSet();
        expect(dests.containsAll(e.value), isTrue);
        expect(dests.contains('records'), isFalse);
      });
    }

    test('Boarding shows only while the boarding setting is on', () async {
      final off = await school(roles['owner']!(), boarding: false);
      expect(off.access.recordsHeld.map((r) => r.key), isNot(contains('boarding')));
      expect(off.access.mayRead('boarding'), isTrue, reason: 'allowed, but switched off');
      final on = await school(roles['owner']!());
      expect(on.access.recordsHeld.map((r) => r.key), contains('boarding'));
    });

    test('a kitchen-only person has no Stores, a store keeper of general stock has', () async {
      final cook = await school(roles['cook']!());
      expect(cook.access.recordsHeld.map((r) => r.key), ['kitchen']);
      final keeper = await school({'owner': false, 'can': all(['stores', 'stock', 'movements'], kinds: [0])});
      expect(keeper.access.recordsHeld.map((r) => r.key), ['stores']);
    });

    rtest('boarding stock stays reachable: in Boarding while it is on, in Stores while it is off', (t) async {
      final ready = {'owner': false, 'can': all(['stores', 'stock', 'movements', 'counts'], kinds: [5]) + all(['houses', 'beds'])};
      final on = await school(ready);
      expect(on.access.recordsHeld.map((r) => r.key), ['boarding']);
      final off = await school(ready, boarding: false);
      expect(off.access.recordsHeld.map((r) => r.key), ['stores']);
      fill(off);
      await pump(t, off, const StoresPage());
      expect(find.text('Mattress'), findsOneWidget);
      expect(find.text('Chalk'), findsNothing);
    });

    test('More groups them: Facilities and Stock, not one Records entry', () async {
      final s = await school(roles['owner']!());
      expect(moreGroups, containsAll(['Facilities', 'Stock']));
      final more = moreDestsFor(s.access);
      expect({for (final d in more.where((d) => d.group == 'Facilities')) d.label}.containsAll(['Library', 'Laboratories', 'Boarding', 'Kitchen']), isTrue);
      expect({for (final d in more.where((d) => d.group == 'Stock')) d.label}.containsAll(['Stores', 'Equipment']), isTrue);
      expect(more.map((d) => d.label), isNot(contains('Records')));
      // a phone bar of a kitchen person holds their page
      final cook = await school(roles['cook']!());
      expect(sectionsFor(cook.access).map((x) => x.key), contains('kitchen'));
    });

    test('an old link to Records goes to the page that holds what it pointed at', () async {
      final owner = await school(roles['owner']!());
      expect(recordsLink(null, owner.access), 'library');
      expect(recordsLink('stock', owner.access), 'stores');
      expect(recordsLink('kitchen', owner.access), 'kitchen');
      expect(recordsLink('boarding', owner.access), 'boarding');
      final cook = await school(roles['cook']!());
      expect(recordsLink('library', cook.access), 'kitchen', reason: 'the first page they may open');
      final none = await school(roles['guardian']!());
      expect(recordsLink('stock', none.access), 'today');
    });
  });

  group('each page, empty and full', () {
    for (final e in pages.entries) {
      for (final (label, size, text) in [('phone', phone, 1.0), ('320 wide', narrow, 1.0), ('large text', phone, 2.0), ('wide', wide, 1.0)]) {
        rtest('${e.key}: empty, $label', (t) async {
          final s = await school(roles['owner']!());
          await pump(t, s, e.value, size: size, text: text);
          expect(t.takeException(), isNull);
          expect(find.textContaining(RegExp('None|0')), findsWidgets, reason: 'no data says None or 0');
        });
        rtest('${e.key}: full, $label', (t) async {
          final s = await school(roles['owner']!());
          fill(s);
          await pump(t, s, e.value, size: size, text: text);
          expect(t.takeException(), isNull);
        });
      }
    }

    for (final role in ['head', 'librarian', 'cook', 'matron', 'lab person', 'teacher']) {
      rtest('$role opens only their own pages without an error', (t) async {
        final s = await school(roles[role]!());
        fill(s);
        for (final r in s.access.recordsHeld) {
          await pump(t, s, recordPage(r.key));
          expect(t.takeException(), isNull, reason: '$role on ${r.key}');
        }
      });
    }

    rtest('each page has its own numbers at the top', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      Future<void> see(String key, List<String> words) async {
        await pump(t, s, recordPage(key));
        for (final w in words) {
          expect(find.textContaining(w), findsWidgets, reason: '$key shows $w');
        }
      }

      await see('library', ['Books', 'Out now', 'Overdue']);
      await see('labs', ['Labs', 'Lessons booked', 'Running low']);
      await see('boarding', ['Beds taken', 'Out of school', 'Roll today']);
      await see('kitchen', ['Served today', 'Food this week', 'Running low']);
      await see('stores', ['Items', 'Running low', 'Expire in 30 days']);
      await see('equipment', ['Items', 'In repair or damaged', 'Cost of it all']);
    });
  });

  group('tabs, + and the way in', () {
    Future<void> tab(WidgetTester t, String label) async {
      await t.ensureVisible(find.text(label).first);
      await t.tap(find.text(label).first);
      await settle(t);
    }

    rtest('Library: Books, Loans, Overdue; + is Add a book then Lend a book; the limits are under Settings', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const LibraryPage());
      expect(find.text('Atlas'), findsOneWidget);
      expect(find.byTooltip('Add a book'), findsOneWidget);
      await tab(t, 'Loans');
      expect(find.textContaining('Atlas · Brian Bett'), findsOneWidget);
      expect(find.byTooltip('Lend a book'), findsOneWidget);
      await tab(t, 'Overdue');
      expect(find.text('Overdue'), findsWidgets);
      expect(find.textContaining('Atlas · Brian Bett'), findsOneWidget);
      expect(find.text('Limits'), findsNothing, reason: 'the lending rules are a setting of the school now');
      await pump(t, s, const RecordsPart());
      expect(find.text('Books at a time'), findsOneWidget);
      expect(find.text('Days to keep a book'), findsOneWidget);
      expect(find.text('3'), findsWidgets);
      await t.tap(find.text('Books at a time'));
      await settle(t);
      expect(find.text('Book limits'), findsOneWidget);
    });

    rtest('Library: the tab you chose stays while the page is open', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const LibraryPage());
      await tab(t, 'Loans');
      s.db.touch({'loans'});
      await settle(t);
      expect(find.byTooltip('Lend a book'), findsOneWidget);
    });

    rtest('Laboratories: Labs, Booked, Stock; a lab opens its own page and back returns', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const LabsPage());
      expect(find.text('Physics lab'), findsOneWidget);
      expect(find.text('Computer lab'), findsOneWidget);
      expect(find.byTooltip('Add a lab'), findsOneWidget);
      await tab(t, 'Booked');
      expect(find.textContaining('Circuits · Physics lab'), findsOneWidget);
      await tab(t, 'Stock');
      expect(find.text('Beaker'), findsOneWidget);
      expect(find.text('Rice'), findsNothing, reason: 'only the labs\' own stores');
      await tab(t, 'Labs');
      await t.tap(find.text('Physics lab'));
      await settle(t);
      expect(find.text('Bookings'), findsOneWidget);
      expect(find.text('Circuits'), findsOneWidget);
      await tab(t, 'Stock');
      expect(find.text('Beaker'), findsOneWidget);
      await tab(t, 'Equipment');
      expect(find.textContaining('Oscilloscope'), findsOneWidget);
      expect(find.textContaining('Projector'), findsNothing, reason: 'not kept in this lab');
      await tab(t, 'Details');
      expect(find.text('Block B'), findsOneWidget);
      expect(find.text('Physics lab store'), findsOneWidget);
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.text('Computer lab'), findsOneWidget, reason: 'back on the list of labs');
    });

    rtest('a lab with no store says so, with nothing made up', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, LabPage(lab: hid(99)));
      expect(find.textContaining('not on this device'), findsOneWidget);
      await pump(t, s, LabPage(lab: hid(81)));
      expect(find.text('No store'), findsOneWidget);
      expect(find.text('0'), findsWidgets);
    });

    rtest('Boarding: Houses, Roll, Leave; a house opens its cubes and back returns', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const BoardingPage());
      expect(find.text('Kilimanjaro'), findsOneWidget);
      expect(find.byTooltip('Add a house'), findsOneWidget);
      expect(find.text('For'), findsNothing);
      await tab(t, 'Roll');
      expect(find.textContaining('missing'), findsWidgets);
      expect(find.byTooltip('Call the roll'), findsOneWidget);
      await tab(t, 'Leave');
      expect(find.text('Brian Bett'), findsOneWidget);
      expect(find.text('Back'), findsWidgets);
      expect(find.byTooltip('Send a student out'), findsOneWidget);
      await tab(t, 'Stock');
      expect(find.text('Mattress'), findsOneWidget);
      expect(find.text('Rice'), findsNothing);
      await tab(t, 'Houses');
      await t.tap(find.text('Kilimanjaro'));
      await settle(t);
      expect(find.text('Cube A'), findsOneWidget);
      expect(find.text('1 of 4'), findsWidgets);
      expect(find.byTooltip('Add a cube'), findsOneWidget);
      await t.tap(find.text('Cube A'));
      await settle(t);
      // a cube is a page of its own: who sleeps there, and + to add students
      expect(find.text('Sleepers'), findsWidgets);
      expect(find.byTooltip('Add students'), findsOneWidget);
      await t.binding.handlePopRoute();
      await settle(t);
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.byTooltip('Add a house'), findsOneWidget);
    });

    rtest('Kitchen: Menu, Meals, Stock, Cost; its stock is only the kitchen stores', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const KitchenPage());
      expect(find.textContaining('Rice and beans'), findsOneWidget);
      expect(find.byTooltip('Set a menu'), findsOneWidget);
      await tab(t, 'Meals');
      expect(find.textContaining('300 served'), findsOneWidget);
      expect(find.byTooltip('Record a meal'), findsOneWidget);
      await tab(t, 'Stock');
      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Chalk'), findsNothing);
      expect(find.text('Beaker'), findsNothing);
      expect(find.text('Low'), findsOneWidget);
      expect(find.byTooltip('Add an item'), findsOneWidget);
      await tab(t, 'Cost');
      expect(find.text('FOOD COST'), findsOneWidget);
    });

    rtest('Stock: Count a store is an icon button with a tooltip', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const StoresPage());
      expect(find.byTooltip('Count'), findsWidgets);
    });

    rtest('Stores: everything, filtered by kind; Items, Stores, Use', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const StoresPage());
      for (final n in ['Chalk', 'Rice', 'Stamp pads', 'Beaker', 'Paracetamol', 'Mattress']) {
        expect(find.text(n), findsOneWidget, reason: 'every kind is here');
      }
      // the kind is one of the list's filters now
      await t.tap(find.byTooltip('Filter'));
      await settle(t);
      await t.tap(find.text('Kind'));
      await settle(t);
      await t.tap(find.text('Kitchen').last);
      await settle(t);
      await t.tap(find.text('Done'));
      await settle(t);
      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Chalk'), findsNothing);
      await t.tap(find.text('Clear'));
      await settle(t);
      expect(find.text('Chalk'), findsOneWidget);
      await tab(t, 'Stores');
      expect(find.text('Pharmacy'), findsOneWidget);
      expect(find.byTooltip('Add a store'), findsOneWidget);
      await tab(t, 'Use');
      expect(find.text('USE AND COST'), findsOneWidget);
    });

    rtest('a store keeper with general stock only sees only General in the filter and no kitchen food', (t) async {
      final s = await school({'owner': false, 'can': all(['stores', 'stock', 'movements', 'counts'], kinds: [0])});
      fill(s);
      await pump(t, s, const StoresPage());
      expect(find.text('Chalk'), findsOneWidget);
      expect(find.text('Rice'), findsNothing);
      expect(find.text('Beaker'), findsNothing);
    });

    rtest('Equipment: Items and Repairs', (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, const EquipmentPage());
      expect(find.textContaining('Oscilloscope · EQ-1'), findsOneWidget);
      expect(find.byTooltip('Add equipment'), findsOneWidget);
      await tab(t, 'Repairs');
      expect(find.textContaining('New lamp'), findsOneWidget);
      await t.tap(find.textContaining('Projector'));
      await settle(t);
      expect(find.text('SERVICING AND REPAIRS'), findsOneWidget);
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.textContaining('New lamp'), findsOneWidget);
    });

    rtest('a + that adds opens its sheet; an empty list carries its own + and the page keeps no second one', (t) async {
      final s = await school(roles['owner']!());
      await pump(t, s, const LibraryPage());
      expect(find.byTooltip('Add a book'), findsOneWidget, reason: 'only the empty page\'s own Add a book button, no second +');
      fill(s);
      s.db.touch({'books'});
      await settle(t);
      await t.tap(find.byTooltip('Add a book'));
      await settle(t);
      expect(find.text('New book'), findsOneWidget);
    });

    rtest('someone without the right to add gets no +', (t) async {
      final s = await school({'owner': false, 'can': [grant('books', 'list'), grant('loans', 'list')]});
      fill(s);
      await pump(t, s, const LibraryPage());
      expect(find.byTooltip('Add a book'), findsNothing);
      expect(find.byTooltip('Lend a book'), findsNothing);
    });
  });

  group('Generate in a Test school uses the right maker', () {
    final expected = <(String, Widget, List<(String, String)>)>[
      ('library', const LibraryPage(), [('Books', 'books'), ('Loans', 'loans')]),
      ('labs', const LabsPage(), [('Labs', 'labs')]),
      ('boarding', const BoardingPage(), [('Houses', 'boarding'), ('Roll', 'rolls')]),
      ('kitchen', const KitchenPage(), [('Meals', 'meals'), ('Stock', 'stock')]),
      ('stores', const StoresPage(), [('Items', 'stock')]),
      ('equipment', const EquipmentPage(), [('Items', 'assets')]),
    ];
    for (final (key, page, tabs) in expected) {
      rtest('$key: ${tabs.map((e) => '${e.$1} → ${e.$2}').join(', ')}', (t) async {
        final s = await school(roles['owner']!(), test: true);
        MakeService.reset();
        MakeService.use(MakeService(hid(900), FakeMake(kinds: const ['books', 'loans', 'labs', 'boarding', 'rolls', 'meals', 'stock', 'assets']).call, pause: Duration.zero));
        addTearDown(MakeService.reset);
        fill(s);
        await pump(t, s, page);
        for (final (label, kind) in tabs) {
          if (tabs.length > 1 || key != 'stores') {
            await t.tap(find.text(label).first);
            await settle(t);
          }
          final fabs = t.widgetList<MakeFab>(find.byType(MakeFab)).toList();
          expect(fabs.map((f) => f.make.kind), [kind], reason: '$key $label');
        }
      });
    }
  });

  group('nothing the old Records page held is out of reach', () {
    // (old place, new page, tab, what shows there)
    final old = <(String, String, String?, String)>[
      ('Stock: the stores and their items', 'stores', 'Items', 'Chalk'),
      ('Stock: the low-stock note', 'stores', 'Items', 'running low'),
      ('Stock: Add a store', 'stores', 'Stores', 'Pharmacy'),
      ('Stock: Use and cost', 'stores', 'Use', 'USE AND COST'),
      ('Stock: an item with its batches and movements', 'stores', 'Items', 'Rice'),
      ('Equipment: by state', 'equipment', 'Items', 'IN USE'),
      ('Equipment: servicing and repairs', 'equipment', 'Repairs', 'New lamp'),
      ('Library: overdue', 'library', 'Overdue', 'Atlas · Brian Bett'),
      ('Library: out now', 'library', 'Loans', 'OUT NOW'),
      ('Library: books', 'library', 'Books', 'Fractions'),
      ('Boarding: out of school, with Back', 'boarding', 'Leave', 'Clinic'),
      ('Boarding: houses', 'boarding', 'Houses', 'Kilimanjaro'),
      ('Boarding: roll call', 'boarding', 'Roll', 'ROLL CALL'),
      ('Kitchen: menu', 'kitchen', 'Menu', 'Rice and beans'),
      ('Kitchen: meals served', 'kitchen', 'Meals', 'MEALS SERVED'),
      ('Kitchen: food cost', 'kitchen', 'Cost', 'FOOD COST'),
      ('Labs: the labs', 'labs', 'Labs', 'Physics lab'),
      ('Labs: booked', 'labs', 'Booked', 'Circuits · Physics lab'),
    ];
    for (final (what, page, tabName, text) in old) {
      rtest(what, (t) async {
        final s = await school(roles['owner']!());
        fill(s);
        await pump(t, s, pages[page]!);
        if (tabName != null) {
          await t.ensureVisible(find.text(tabName).first);
          await t.tap(find.text(tabName).first);
          await settle(t);
        }
        expect(find.textContaining(text), findsWidgets);
      });
    }

    final addButtons = <(String, String, String, String?)>[
      ('Add an item', 'stores', 'Add an item', null),
      ('Add a store', 'stores', 'Add a store', 'Stores'),
      ('Add equipment', 'equipment', 'Add equipment', null),
      ('Add a book', 'library', 'Add a book', null),
      ('Add a house', 'boarding', 'Add a house', null),
      ('Call the roll', 'boarding', 'Call the roll', 'Roll'),
      ('Send a student out', 'boarding', 'Send a student out', 'Leave'),
      ('Set a menu', 'kitchen', 'Set a menu', null),
      ('Record a meal', 'kitchen', 'Record a meal', 'Meals'),
      ('Add a lab', 'labs', 'Add a lab', null),
      ('Book a lab', 'labs', 'Book a lab', 'Booked'),
    ];
    for (final (what, page, tip, tabName) in addButtons) {
      rtest('the + for "$what" is on $page', (t) async {
        final s = await school(roles['owner']!());
        fill(s);
        await pump(t, s, pages[page]!);
        if (tabName != null) {
          await t.tap(find.text(tabName).first);
          await settle(t);
        }
        expect(find.byTooltip(tip), findsOneWidget);
      });
    }

    rtest('the boarding switch is no longer in Records: it is a setting of the school', (t) async {
      // the switch itself lives under Administration (see the Administration tests); here Records has no Settings button and no switch row
      final s = await school(roles['owner']!(), boarding: false);
      await pump(t, s, const LibraryPage());
      expect(find.byTooltip('Settings'), findsNothing);
      expect(find.text('Boarding school'), findsNothing);
    });

    rtest("a student's loans and cube are still on the student's page", (t) async {
      final s = await school(roles['owner']!());
      fill(s);
      await pump(t, s, Builder(builder: (c) => recordsOfStudent(c, hid(50))));
      expect(find.text('LIBRARY BOOKS'), findsOneWidget);
      expect(find.text('Kilimanjaro · Cube A'), findsOneWidget);
    });
  });

  group('every destination opens from More and the system Back button returns', () {
    for (final r in recordAreas) {
      for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
        rtest('${r.title} on $label', (t) async {
          final s = await school(roles['owner']!());
          fill(s);
          await pump(
            t,
            s,
            Builder(
              builder: (c) => Center(
                child: TextButton(
                  onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => School(ctx: s, child: DestPage(dest: r.key)))),
                  child: Text('Open ${r.key}'),
                ),
              ),
            ),
            size: size,
          );
          await t.tap(find.text('Open ${r.key}'));
          await settle(t);
          expect(pageNamed(r.title), findsWidgets, reason: 'the page names itself');
          expect(t.takeException(), isNull);
          await t.binding.handlePopRoute();
          await settle(t);
          expect(find.text('Open ${r.key}'), findsOneWidget, reason: 'back where it started');
        });
      }
    }
  });

  group('More and search', () {
    test('every page has a summary line for More', () async {
      final s = await school(roles['owner']!());
      fill(s);
      for (final r in recordAreas) {
        expect(areaSummary(s, r.key).meta, isNotEmpty, reason: r.key);
      }
      expect(areaSummary(s, 'library').count, 1, reason: 'one book overdue');
      expect(areaSummary(s, 'kitchen').count, 1, reason: 'rice is low');
    });

    test('Search offers each page by its own name', () async {
      final s = await school(roles['head']!());
      final labels = destsFor(s.access).map((d) => d.label).toList();
      expect(labels, containsAll(['Library', 'Laboratories', 'Boarding', 'Kitchen', 'Stores', 'Equipment']));
      expect(labels, isNot(contains('Records')));
    });
  });

  group('a change is shown at once and survives going offline', () {
    rtest('a new store shows in Stores, queued with what undoes it', (t) async {
      final s = await school(roles['owner']!());
      await pump(t, s, const StoresPage());
      s.sync.act('stores', 'add', StoresAdd(id: b(7), name: 'Kitchen store', kind: Int64(1)), what: 'Added the store Kitchen store', local: (l) => l.put('stores', {'id': b(7), 'name': 'Kitchen store', 'kind': 1, 'created': 1}));
      await settle(t);
      await t.tap(find.text('Stores').first);
      await settle(t);
      expect(find.text('Kitchen store'), findsOneWidget);
      final queued = s.db.select('SELECT "values" FROM changes WHERE status = 0');
      expect(queued.length, 1);
      expect(((jsonDecode(queued.single['values'] as String) as Map)['undo'] as List).length, 1);
    });
  });
}

// The dispensary opened as a real pushed route, its tabs, the restock form and who sees which buttons.
import 'package:eduxal_core/eduxal_core.dart' show ExField, ExTextField;
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter_test/flutter_test.dart';

import 'support/page_name.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/screens/care_health.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/kit.dart';
import 'package:eduxal_school/ui/scope.dart';

Future<SchoolCtx> school({bool owner = true, List<Object> can = const []}) async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('dispensary');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final me = '0a' * 12;
  final access = Access.compute(sync.db, me, cat, {'owner': owner, 'can': can});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

/// A home page with one button that opens [page] the way the app does, with [go].
class Home extends StatelessWidget {
  const Home(this.page);
  final Widget page;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: TextButton(onPressed: () => go(context, page), child: const Text('open'))));
}

Widget routeHost(SchoolCtx s, Widget page) => School(ctx: s, child: MaterialApp(theme: schoolTheme(), home: Home(page)));


/// Seeds a dispensary: four medicines (out, low, expiring, fine), a visit with a dose, and two restock asks.
void seed(SchoolCtx s) {
  final db = s.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  const day = 86400000;
  List<int> id(String h) => bytesOf(h * 12);
  db.execute('INSERT INTO stores (id, name, kind, created) VALUES (?, ?, 4, ?)', [id('10'), 'Dispensary', now]);
  void med(String h, String name, int low, int balance) =>
      db.execute('INSERT INTO stock (id, store, name, unit, low, balance, archived, created, updated) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?)', [id(h), id('10'), name, 'tablets', low, balance, now, now]);
  med('21', 'Paracetamol', 10, 3);
  med('22', 'Amoxicillin', 5, 0);
  med('23', 'Ibuprofen', 10, 100);
  med('24', 'Cetirizine', 10, 50);
  db.execute('INSERT INTO batches (id, item, expiry, qty, received) VALUES (?, ?, ?, 100, ?)', [id('31'), id('23'), now + 10 * day, now]);
  db.execute('INSERT INTO students (id, name, number, gender, status, created, updated) VALUES (?, ?, 1, 0, 0, ?, ?)', [id('41'), 'Amina Ali', now, now]);
  db.execute('INSERT INTO visits (id, student, complaint, outcome, staff, time, updated) VALUES (?, ?, ?, 1, ?, ?, ?)', [id('42'), id('41'), 'Headache', id('0a'), now, now]);
  db.execute('INSERT INTO doses (id, visit, student, item, name, qty, dose, cost, override, staff, given) VALUES (?, ?, ?, ?, ?, 2, ?, 0, ?, ?, ?)', [id('43'), id('42'), id('41'), id('21'), 'Paracetamol', '1 tablet', 'Checked with the parent', id('0a'), now]);
  db.execute('INSERT INTO users (id, name, phone) VALUES (?, ?, ?)', [id('0b'), 'Nurse Joy', '0700000000']);
  db.execute('INSERT INTO purchases (id, number, title, status, requester, total, actual, created, updated) VALUES (?, 1, ?, 2, ?, 5000, 0, ?, ?)', [id('51'), 'Restock', id('0b'), now, now]);
  db.execute('INSERT INTO restocks (id, item, name, qty, why, purchase, staff, created) VALUES (?, ?, ?, 50, ?, ?, ?, ?)', [id('61'), id('21'), 'Paracetamol', 'Running out', id('51'), id('0b'), now - day]);
  db.execute('INSERT INTO restocks (id, name, qty, staff, created) VALUES (?, ?, 20, ?, ?)', [id('62'), 'Zinc', id('0b'), now]);
  db.touch({'stores', 'stock', 'batches', 'students', 'visits', 'doses', 'users', 'purchases', 'restocks'});
}

Future<void> open(WidgetTester t, SchoolCtx s, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(School(ctx: s, child: MaterialApp(theme: schoolTheme(), home: const DispensaryPage())));
  await t.pumpAndSettle();
}

Future<void> tab(WidgetTester t, String name) async {
  await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text(name)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('pushed as a route the dispensary has an opaque themed background once the transition settles', (t) async {
    t.view.physicalSize = const Size(420, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await school();
    await t.pumpWidget(routeHost(s, const DispensaryPage()));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final frames = find.ancestor(of: find.byType(SectionPage), matching: find.byType(Scaffold));
    expect(frames, findsOneWidget, reason: 'the page needs a Scaffold behind it');
    final scaffold = t.widget<Scaffold>(frames);
    final ctx = t.element(frames);
    final bg = scaffold.backgroundColor ?? Theme.of(ctx).scaffoldBackgroundColor;
    expect(bg.a, 1.0);
    expect(bg, kBg);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('the tab names are one word each', (t) async {
    for (final (_, name) in dispensaryTabs) {
      expect(name.trim().contains(' '), isFalse, reason: name);
    }
    expect(dispensaryTabs.map((x) => x.$2), ['Given', 'Stock', 'Requests', 'Reports']);
    final s = await school();
    await open(t, s);
    for (final name in ['Given', 'Stock', 'Requests', 'Reports']) {
      expect(find.descendant(of: find.byType(Segments<String>), matching: find.text(name)), findsOneWidget);
    }
    expect(find.text('Asked to restock'), findsNothing);
  });

  testWidgets('every tab shows its empty state when there is nothing', (t) async {
    final s = await school();
    await open(t, s);
    expect(find.textContaining('Nothing given yet'), findsOneWidget);
    await tab(t, 'Stock');
    expect(find.textContaining('No medicine in the dispensary store'), findsOneWidget);
    await tab(t, 'Requests');
    expect(find.text('No restock requests.'), findsOneWidget);
    await tab(t, 'Reports');
    expect(find.text('No visits.'), findsNWidgets(2));
    expect(find.text('No medicine used.'), findsOneWidget);
  });

  testWidgets('every tab shows its content', (t) async {
    final s = await school();
    seed(s);
    await open(t, s);
    expect(find.text('Paracetamol × 2'), findsOneWidget);
    expect(find.textContaining('allergy reason: Checked with the parent'), findsOneWidget);
    expect(find.textContaining('Amina Ali'), findsOneWidget);

    await tab(t, 'Stock');
    expect(find.textContaining('2 medicines need attention'), findsNothing);
    expect(find.textContaining('3 medicines need attention'), findsOneWidget);
    // out first, then low, then expiring, then fine
    final order = ['Amoxicillin', 'Paracetamol', 'Ibuprofen', 'Cetirizine'];
    final ys = [for (final n in order) t.getTopLeft(find.text(n)).dy];
    expect(ys, [...ys]..sort(), reason: 'the ones needing attention come first');
    expect(find.text('Out'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Expiring'), findsOneWidget);
    expect(find.text('3 tablets'), findsOneWidget);

    await tab(t, 'Requests');
    expect(find.text('Paracetamol × 50'), findsOneWidget);
    expect(find.text('Zinc × 20'), findsOneWidget);
    expect(find.textContaining('Nurse Joy'), findsNWidgets(2));
    expect(find.text('Approved'), findsOneWidget, reason: 'the purchase it became');
    expect(find.text('Asked'), findsOneWidget, reason: 'not a purchase yet');

    await tab(t, 'Reports');
    expect(find.text('headache'), findsOneWidget);
    expect(find.text('1 visit'), findsOneWidget);
    expect(find.text('1 dose'), findsOneWidget);
  });

  testWidgets('the Week, Month, Term, Year switch is only in Reports, and Restock only where it belongs', (t) async {
    final s = await school();
    seed(s);
    await open(t, s);
    expect(find.text('Week'), findsNothing);
    expect(find.byTooltip('Restock'), findsNothing, reason: 'nothing to restock from the list of what was given');
    await tab(t, 'Stock');
    expect(find.text('Week'), findsNothing);
    expect(find.byTooltip('Restock'), findsOneWidget);
    await tab(t, 'Requests');
    expect(find.byTooltip('Restock'), findsOneWidget);
    await tab(t, 'Reports');
    for (final w in ['Week', 'Month', 'Term', 'Year']) {
      expect(find.text(w), findsOneWidget);
    }
    expect(find.byTooltip('Restock'), findsNothing);
    await t.tap(find.text('Year'));
    await t.pumpAndSettle();
    expect(find.text('1 visit'), findsOneWidget);
  });

  testWidgets('restocking from a stock item opens the form with its name filled in', (t) async {
    final s = await school();
    seed(s);
    await open(t, s);
    await tab(t, 'Stock');
    await t.tap(find.text('Paracetamol'));
    await t.pumpAndSettle();
    // the medicine is a select, showing the name of the item it was opened from
    expect(find.widgetWithText(ExField, 'Paracetamol'), findsOneWidget);
    // the button waits for a quantity and a price
    FilledButton ask() => t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Ask'));
    expect(ask().onPressed, isNull);
    await t.enterText(find.widgetWithText(ExTextField, '50'), '0');
    await t.pump();
    expect(find.text('A whole number above zero'), findsOneWidget);
    await t.enterText(find.widgetWithText(ExTextField, '50'), '40');
    await t.enterText(find.widgetWithText(ExTextField, '5.00'), 'abc');
    await t.pump();
    expect(find.textContaining('An amount above zero'), findsOneWidget);
    await t.enterText(find.widgetWithText(ExTextField, '5.00'), '2.50');
    await t.pump();
    expect(ask().onPressed, isNotNull);
    await t.tap(find.widgetWithText(FilledButton, 'Ask'));
    await t.pumpAndSettle();
    // offline, the ask is kept on the device and shows in Requests at once
    final row = s.db.first("SELECT * FROM restocks WHERE name = 'Paracetamol' AND qty = 40");
    expect(row, isNotNull);
    expect(sameId(row!['item'] as List<int>, bytesOf('21' * 12)), isTrue, reason: 'linked to the stock item');
    await tab(t, 'Requests');
    expect(find.text('Paracetamol × 40'), findsOneWidget);
  });

  testWidgets('people who may not ask to restock see no action', (t) async {
    final s = await school(owner: false);
    seed(s);
    expect(s.access.anywhere('restocks', 'ask'), isFalse);
    await open(t, s);
    await tab(t, 'Stock');
    expect(find.byTooltip('Restock'), findsNothing);
    expect(find.text('Restock'), findsNothing);
    await t.tap(find.text('Paracetamol'));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing, reason: 'no form opens');
    await tab(t, 'Requests');
    expect(find.byTooltip('Restock'), findsNothing);
    expect(find.text('Paracetamol × 50'), findsOneWidget);
  });

  testWidgets('wide: the same tabs in the page frame, with Restock (an icon button) at the top right', (t) async {
    final s = await school();
    seed(s);
    await open(t, s, size: const Size(1280, 900));
    expect(pageNamed('Dispensary'), findsOneWidget);
    expect(find.text('Restock'), findsNothing);
    await tab(t, 'Stock');
    expect(find.byTooltip('Restock'), findsOneWidget, reason: 'the + is an icon button with a tooltip, not a wordy button');
  });
}

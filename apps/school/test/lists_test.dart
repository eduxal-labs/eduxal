// Real lists with their filters and actions on several rows at once: cases (close), charges (approve, with the total) and the fees tabs.
// The shared pieces are in ui_pieces_test.dart; here they are checked on pages of the app, on a phone and on a wide screen.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/screens/care_cases.dart';
import 'package:eduxal_school/screens/care_charges.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';
import 'package:eduxal_school/screens/home_board.dart' show MiniRow;

Future<SchoolCtx> school() async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('lists');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final access = Access.compute(sync.db, '0a' * 12, cat, {'owner': true, 'can': const []});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

Widget host(SchoolCtx s, Widget page) => School(ctx: s, child: MaterialApp(home: page));

int pending(SchoolCtx s, String resource) => [
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0'))
    if ((jsonDecode(r['values'] as String) as Map)['resource'] == resource) 1,
].length;

void withCases(SchoolCtx s) {
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(s.db, 'cases', {'id': idOf(1), 'what': 'Fight at the gate', 'category': 0, 'severity': 2, 'status': 0, 'decision': 1, 'happened': now, 'created': now, 'updated': now});
  insertRow(s.db, 'cases', {'id': idOf(2), 'what': 'Late to class', 'category': 2, 'severity': 0, 'status': 0, 'happened': now, 'created': now, 'updated': now});
  insertRow(s.db, 'cases', {'id': idOf(3), 'what': 'Broken window', 'category': 3, 'severity': 1, 'status': 1, 'decision': 1, 'happened': now, 'created': now, 'updated': now});
  s.db.touch({'cases'});
}

void main() {
  setUp(FilterState.forgetAll);
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    group('Cases ($label)', () {
      testWidgets('open and closed together, each filter alone and with another, and Clear', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final s = await school();
        withCases(s);
        await t.pumpWidget(host(s, const CasesPage()));
        await t.pumpAndSettle();
        for (final n in ['Fight at the gate', 'Late to class', 'Broken window']) {
          expect(find.text(n), findsOneWidget, reason: n);
        }
        FilterState.of('cases').set('state', 'closed');
        await t.pumpAndSettle();
        expect(find.text('Broken window'), findsOneWidget);
        expect(find.text('Late to class'), findsNothing);
        FilterState.of('cases').set('state', 'open');
        FilterState.of('cases').set('severity', '2');
        await t.pumpAndSettle();
        expect(find.text('Fight at the gate'), findsOneWidget);
        expect(find.text('Late to class'), findsNothing, reason: 'two filters together narrow it');
        FilterState.of('cases').clear();
        await t.pumpAndSettle();
        expect(find.text('Late to class'), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      testWidgets('closing several says how many will change, and does the same as closing one', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final s = await school();
        withCases(s);
        await t.pumpWidget(host(s, const CasesPage()));
        await t.pumpAndSettle();
        await t.longPress(find.text('Fight at the gate'));
        await t.pump();
        await t.tap(find.text('Late to class'));
        await t.pump();
        expect(find.text('2 selected'), findsOneWidget);
        await t.tap(find.byTooltip('Close'));
        await t.pumpAndSettle();
        expect(find.textContaining('1 of 2 will be changed'), findsOneWidget);
        expect(find.textContaining('no decision recorded yet'), findsOneWidget);
        await t.tap(find.text('Close').last);
        await t.pumpAndSettle();
        expect(pending(s, 'cases'), 1, reason: 'one case closed, the other had no decision');
        expect(s.db.value('SELECT status FROM cases WHERE id = ?', [idOf(1)]), 1);
        expect(s.db.value('SELECT status FROM cases WHERE id = ?', [idOf(2)]), 0);
        expect(find.text('2 selected'), findsNothing, reason: 'the selection ends when it is done');
      });

      testWidgets('selecting then backing out leaves nothing changed', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final s = await school();
        withCases(s);
        await t.pumpWidget(host(s, const CasesPage()));
        await t.pumpAndSettle();
        await t.longPress(find.text('Late to class'));
        await t.pump();
        expect(find.text('1 selected'), findsOneWidget);
        await t.tap(find.text('Late to class'));
        await t.pump();
        expect(find.text('1 selected'), findsNothing, reason: 'a tap on the only chosen row unselects it');
        await t.longPress(find.text('Late to class'));
        await t.pump();
        if (label == 'wide') {
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await t.tap(find.byTooltip('Done').first);
        }
        await t.pump();
        expect(find.text('1 selected'), findsNothing);
        expect(pending(s, 'cases'), 0);
      });
    });
  }

  testWidgets('Cases (wide): ctrl + click adds a row, shift + click takes the rows between, Escape ends it', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await school();
    withCases(s);
    await t.pumpWidget(host(s, const CasesPage()));
    await t.pumpAndSettle();
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.tap(find.text('Fight at the gate'));
    await t.pump();
    await t.tap(find.text('Broken window'));
    await t.pump();
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(find.text('2 selected'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(find.text('2 selected'), findsNothing);
    await t.longPress(find.text('Fight at the gate'));
    await t.pump();
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.tap(find.text('Broken window'));
    await t.pump();
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(find.text('3 selected'), findsOneWidget, reason: 'the three rows between the two clicks');
  });

  testWidgets('Charges: approving several asks with the total, skips the ones already approved', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await school();
    final now = DateTime.now().millisecondsSinceEpoch;
    final other = idOf(77);
    insertRow(s.db, 'damages', {'id': idOf(10), 'label': 'Microscope', 'kind': 0, 'state': 0, 'cost': 150000, 'staff': other, 'created': now, 'updated': now});
    insertRow(s.db, 'damages', {'id': idOf(11), 'label': 'Chair', 'kind': 4, 'state': 0, 'cost': 50000, 'staff': other, 'created': now, 'updated': now});
    insertRow(s.db, 'damages', {'id': idOf(12), 'label': 'Desk', 'kind': 4, 'state': 1, 'cost': 70000, 'staff': other, 'created': now, 'updated': now});
    s.db.touch({'damages'});
    await t.pumpWidget(host(s, const ChargesArea()));
    await t.pumpAndSettle();
    FilterState.of('charges').set('kind', '4');
    await t.pumpAndSettle();
    expect(find.text('Microscope'), findsNothing);
    expect(find.text('Chair'), findsOneWidget);
    FilterState.of('charges').clear();
    await t.pumpAndSettle();
    await t.longPress(find.text('Microscope'));
    await t.pump();
    await t.tap(find.text('Chair'));
    await t.pump();
    await t.tap(find.text('Desk'));
    await t.pump();
    await t.tap(find.byTooltip('Approve'));
    await t.pumpAndSettle();
    expect(find.textContaining('2 of 3 will be changed'), findsOneWidget);
    expect(find.textContaining('Total:'), findsOneWidget);
    expect(find.textContaining('2,000'), findsOneWidget, reason: 'the two that change come to KES 2,000');
    await t.tap(find.text('Approve').last);
    await t.pumpAndSettle();
    expect(pending(s, 'damages'), 2);
    expect(s.db.value('SELECT state FROM damages WHERE id = ?', [idOf(10)]), 1);
    expect(s.db.value('SELECT state FROM damages WHERE id = ?', [idOf(11)]), 1);
  });

  // The number strips of the facilities pages are low, so the tabs and the first rows show without scrolling (E).
  for (final (label, size, high) in [('wide 1280x720', const Size(1280, 720), 88.0), ('phone 390x844', const Size(390, 844), 120.0), ('phone 320, text size 2', const Size(320, 640), 150.0)]) {
    for (final key in ['library', 'labs', 'boarding', 'kitchen', 'stores', 'equipment']) {
      shellTest('the number strip of $key is low, $label', (t) async {
        const who = Who('owner', owner: true, me: {'staff'}, boarding: true, dests: [], people: [], admin: [], finance: [], academics: []);
        await pumpShell(t, schoolOf(who, full: true).id, size: size, text: size.width == 320 ? 2 : 1);
        School.of(t.element(find.byType(Scaffold).first)).openSection(key);
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        final strip = t.getRect(find.byType(MiniRow));
        expect(strip.height, lessThanOrEqualTo(high), reason: 'a low strip');
        expect(strip.bottom, lessThan(size.height * 0.5));
        expect(t.takeException(), isNull);
      });
    }
  }

  shellTest('students (wide): a filter alone, with the search, and Clear; the filter button is where the tabs are', (t) async {
    const who = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);
    await pumpShell(t, schoolOf(who, full: true).id, size: const Size(1280, 800));
    School.of(t.element(find.byType(Scaffold).first)).openSection('people.students');
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Student 5'), findsOneWidget);
    final f = FilterState.of('students');
    f.set('app', 'none');
    await t.pumpAndSettle();
    expect(find.text('Student 1'), findsNothing, reason: 'those with a guardian in the app are filtered out');
    expect(find.text('Student 5'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '6');
    await t.pumpAndSettle();
    expect(find.text('Student 6'), findsOneWidget);
    expect(find.text('Student 5'), findsNothing, reason: 'the filter and the search both hold');
    f.clear();
    await t.pumpAndSettle();
    expect(find.text('Student 6'), findsOneWidget);
    expect(find.text('Student 5'), findsNothing, reason: 'the search stays when the filter is cleared');
    expect(t.takeException(), isNull);
  });
}

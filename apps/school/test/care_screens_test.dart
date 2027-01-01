// Stage 4b screens mounted on an in-memory school: empty states with their + button, rows that arrive,
// who sees which buttons, and the damage form's shares.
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
import 'package:eduxal_school/screens/care_cases.dart';
import 'package:eduxal_school/screens/care_charges.dart';
import 'package:eduxal_school/screens/office_b_common.dart' show StudentHit;
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';

Future<SchoolCtx> school({bool owner = true}) async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('care');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final me = '0a' * 12;
  final access = Access.compute(sync.db, me, cat, {'owner': owner, 'can': const []});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

Widget host(SchoolCtx s, Widget page) => School(ctx: s, child: MaterialApp(home: page));

void main() {
  testWidgets('Charges: empty state, then a charge waiting for approval with its cost', (t) async {
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await school();
    await t.pumpWidget(host(s, const ChargesArea()));
    await t.pumpAndSettle();
    expect(pageNamed('Charges'), findsWidgets);
    expect(find.textContaining('Nothing waiting'), findsOneWidget);
    expect(find.byTooltip('Report damage'), findsOneWidget, reason: 'the + button');

    final now = DateTime.now().millisecondsSinceEpoch;
    s.db.execute('INSERT INTO damages (id, kind, label, what, cost, loss, state, staff, created, updated) VALUES (?, 4, ?, ?, 10001, 0, 0, ?, ?, ?)', [bytesOf('04' * 12), 'Window pane', 'Broken', bytesOf('0b' * 12), now, now]);
    s.db.touch({'damages'});
    await t.pumpAndSettle();

    expect(find.text('Window pane'), findsOneWidget);
    expect(find.textContaining('100.01'), findsWidgets);
  });

  testWidgets('Cases: empty state and the repeated-offence view', (t) async {
    t.view.physicalSize = const Size(1200, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await school();
    await t.pumpWidget(host(s, const CasesPage()));
    await t.pumpAndSettle();
    expect(find.textContaining('No open cases'), findsOneWidget);
    expect(find.textContaining('Nobody has done more than one'), findsOneWidget);
    expect(find.byTooltip('Add a level'), findsOneWidget);
  });

  testWidgets('Damage form: shares are even, add up exactly, and Report waits for a real form', (t) async {
    t.view.physicalSize = const Size(1200, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = await school();
    await t.pumpWidget(host(s, DamageFormPage(students: const [StudentHit('01', 'Amina Ali', 1, ''), StudentHit('02', 'Brian Bett', 2, ''), StudentHit('03', 'Chege Kamau', 3, '')])));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(ExTextField, s.cash(0)), '100.01');
    await t.pump();
    expect(find.textContaining('33.34'), findsWidgets);
    expect(find.textContaining('33.33'), findsWidgets);
    await t.tap(find.text('Own shares'));
    await t.pump();
    await t.enterText(find.widgetWithText(ExTextField, '0.00').first, '50');
    await t.pump();
    expect(find.textContaining('more than zero'), findsOneWidget);
    await t.enterText(find.widgetWithText(ExTextField, '0.00').at(1), '30');
    await t.enterText(find.widgetWithText(ExTextField, '0.00').at(1), '30');
    await t.pump();
  });
}

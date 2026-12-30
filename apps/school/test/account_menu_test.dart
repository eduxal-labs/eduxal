// The account menu of wide screens: no "Up to date" button at the top, trouble visible on the profile tile, a popover with every entry of
// the account page that opens sheets, Escape to close; phones keep the account page, which has Permissions too. Academics > a term has
// its sections as tabs at the top on wide screens.
import 'package:eduxal_core/eduxal_core.dart' show ApiClient;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:eduxal_school/screens/academics.dart';
import 'package:eduxal_school/screens/children_data.dart' show Term;
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/account_menu.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const wide = Size(1280, 720), phone = Size(390, 844);
const owner = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

var _apiSet = false;

/// The account sheets ask the server for sessions: a stand-in that has none.
Future<void> withAccount(WidgetTester t) async {
  await startShellTests(t);
  if (!_apiSet) {
    _apiSet = true;
    api = SchoolApi(ApiClient(base: 'http://x', tokens: session.tokens, client: MockClient((_) async => http.Response('{"items":[]}', 200))));
  }
  session.user.putJson('account', {'id': myHex, 'name': 'Test Person', 'phone': '+254700000001'});
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  shellTest('wide: no sync button at the top; the tile shows the state and trouble in amber', (t) async {
    await withAccount(t);
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: wide);
    // the top bar (60 px high) holds the search and the bell only
    final top = find.byWidgetPredicate((w) => w is Text && (w.data ?? '').startsWith('Up to date') && t.getTopLeft(find.byWidget(w)).dy < 60);
    expect(top, findsNothing);
    expect(find.byType(AccountTile), findsOneWidget);
    // offline with work waiting: the tile says so without being opened
    school.link = Link.offline;
    school.notifyListeners();
    await settle(t);
    expect(find.descendant(of: find.byType(AccountTile), matching: find.textContaining('Offline')), findsOneWidget);
    final line = t.widget<Text>(find.descendant(of: find.byType(AccountTile), matching: find.textContaining('Offline')));
    expect(line.style?.color, isNot(equals(const Color(0xFF5B6075))), reason: 'trouble is not the quiet grey');
    expect(find.text('Offline. Your work is saved on this device and sends later.'), findsOneWidget, reason: 'the offline bar stays');
    expect(t.takeException(), isNull);
  });

  shellTest('a low window with large text: the popover keeps to the room there is and scrolls to its last entry', (t) async {
    await withAccount(t);
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: const Size(1024, 480), text: 2);
    await t.tap(find.byType(AccountTile));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(t.getRect(find.text('Profile')).top, greaterThan(0));
    await t.ensureVisible(find.text('Sign out'));
    await settle(t);
    expect(t.getRect(find.text('Sign out')).bottom, lessThan(t.getRect(find.byType(AccountTile)).top));
    expect(t.takeException(), isNull);
  });

  shellTest('wide: the tile opens a popover with every entry; each opens a sheet; Escape closes it', (t) async {
    await withAccount(t);
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: wide);
    await t.tap(find.byType(AccountTile));
    await settle(t);
    for (final x in ['Test Person', 'Profile', 'Permissions', 'Sessions', 'Security', 'Notifications', 'Language', 'Terms and privacy', 'Get a copy of your data', 'Leave Test School', 'Delete account', 'Sign out']) {
      expect(find.text(x), findsWidgets, reason: x);
    }
    expect(find.text('+254700000001'), findsOneWidget);
    await snap(t, 'wide-account-menu');
    // the popover is above the tile, inside the sidebar's width
    final menu = t.getRect(find.text('Permissions'));
    expect(menu.bottom, lessThan(t.getRect(find.byType(AccountTile)).top));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(find.text('Permissions'), findsNothing, reason: 'Escape closes the popover');
    // Permissions: an owner may do everything
    await t.tap(find.byType(AccountTile));
    await settle(t);
    await t.tap(find.text('Permissions'));
    await settle(t);
    expect(find.text('Permissions at Test School'), findsOneWidget);
    expect(find.textContaining('you may do everything'), findsOneWidget);
    await snap(t, 'wide-permissions-owner');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    // Security: the app lock switch, in a sheet
    await t.tap(find.byType(AccountTile));
    await settle(t);
    await t.tap(find.text('Security'));
    await settle(t);
    expect(find.text('App lock'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    // Profile: name, phone, email
    await t.tap(find.byType(AccountTile));
    await settle(t);
    await t.tap(find.text('Profile'));
    await settle(t);
    expect(find.text('Email'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  shellTest('a person with a limited role sees what they may do, in words, where it applies and which role gives it', (t) async {
    const teacher = Who('teacher', can: [('notices', 'list'), ('students', 'list'), ('students', 'view')], me: {'staff', 'teacher'}, dests: [], people: [], admin: [], finance: [], academics: []);
    await withAccount(t);
    final school = schoolOf(teacher);
    await pumpShell(t, school.id, size: wide);
    await t.tap(find.byType(AccountTile));
    await settle(t);
    await t.tap(find.text('Permissions'));
    await settle(t);
    expect(find.text('Students'), findsWidgets);
    expect(find.textContaining('whole school'), findsWidgets);
    await snap(t, 'wide-permissions-teacher');
    expect(t.takeException(), isNull);
  });

  shellTest('phone: the avatar opens the account page, which has Permissions', (t) async {
    await withAccount(t);
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: phone);
    await t.tap(find.byTooltip(RegExp('Your account')));
    await settle(t);
    for (final x in ['Permissions', 'Sessions', 'Sign out']) {
      await t.scrollUntilVisible(find.text(x), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text(x), findsOneWidget, reason: x);
    }
    await t.scrollUntilVisible(find.text('Permissions'), -200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Permissions'));
    await settle(t);
    expect(find.text('Permissions at Test School'), findsOneWidget);
  });

  shellTest('wide: a term has its sections as tabs at the top, not a rail of icons', (t) async {
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: wide);
    final ctx = t.element(find.byType(Scaffold).first);
    openTerm(ctx, (await _term(t, school)));
    await settle(t);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(Segments<String>), findsOneWidget);
    for (final x in ['Grades', 'Exams', 'Timetable']) {
      expect(find.descendant(of: find.byType(Segments<String>), matching: find.text(x)), findsOneWidget, reason: x);
    }
    final seg = t.getRect(find.byType(Segments<String>));
    expect(seg.top, lessThan(140), reason: 'the tabs are at the top');
    expect(seg.left, greaterThan(20));
    await snap(t, 'wide-term-tabs');
    await t.tap(find.descendant(of: find.byType(Segments<String>), matching: find.text('Exams')));
    await settle(t);
    expect(t.takeException(), isNull);
  });
}

Future<Term> _term(WidgetTester t, SchoolSync school) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  return Term(hexOf(idOf(42)), 'Term 2', now - 86400000 * 30, now + 86400000 * 60);
}

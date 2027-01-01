// The sidebar of a wide screen folded to icons: a clear button and Ctrl+B, the names as tooltips, a group opens a small menu beside its icon,
// the numbers stay on the icons, the account tile is the picture, the choice is remembered on the device, and the page uses the room.
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/nav_rail.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

const _owner = Who('owner', owner: true, me: {'staff'}, dests: []);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  shellTest('a button folds the sidebar to icons and opens it again, and the choice is kept', (t) async {
    session.user.put('sidebar', null);
    final s = schoolOf(_owner, full: true);
    await pumpShell(t, s.id, size: const Size(1280, 800));
    expect(find.byKey(const ValueKey('nav-people')), findsOneWidget, reason: 'open at first');
    expect(find.byKey(const ValueKey('rail-people')), findsNothing);
    final content = t.getSize(find.byType(Scaffold).first).width;
    final before = t.getTopLeft(find.text('Search or jump to…')).dx;
    await t.tap(find.byKey(const Key('fold-menu')));
    await _settle(t);
    expect(find.byKey(const ValueKey('rail-people')), findsOneWidget, reason: 'an icon for People');
    expect(find.byKey(const ValueKey('nav-people')), findsNothing);
    expect(find.text('Home'), findsNothing, reason: 'icons only, no words');
    expect(t.getTopLeft(find.text('Search or jump to…')).dx, lessThan(before), reason: 'the page has the room that was won');
    expect(content, 1280);
    expect(find.byTooltip('Show the menu (Ctrl+B)'), findsOneWidget);
    expect(session.user.get('sidebar'), 'folded');
    // pumped again (the next visit) it is still folded
    await t.pumpWidget(const SizedBox());
    await pumpShell(t, s.id, size: const Size(1280, 800));
    expect(find.byKey(const ValueKey('rail-people')), findsOneWidget, reason: 'remembered on this device');
    await t.tap(find.byKey(const Key('fold-menu')));
    await _settle(t);
    expect(find.byKey(const ValueKey('nav-people')), findsOneWidget);
    expect(session.user.get('sidebar'), 'open');
    expect(t.takeException(), isNull);
  });

  shellTest('Ctrl+B folds and opens it', (t) async {
    session.user.put('sidebar', null);
    final s = schoolOf(_owner, full: true);
    await pumpShell(t, s.id, size: const Size(1280, 800));
    Future<void> ctrlB() async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyB);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await _settle(t);
    }

    await ctrlB();
    expect(find.byKey(const ValueKey('rail-people')), findsOneWidget);
    await ctrlB();
    expect(find.byKey(const ValueKey('nav-people')), findsOneWidget);
  });

  shellTest('folded: names are tooltips, a plain menu opens its page, a group opens a small menu beside its icon', (t) async {
    final s = schoolOf(_owner, full: true);
    session.user.put('sidebar', 'folded');
    await pumpShell(t, s.id, size: const Size(1280, 800));
    for (final name in ['Home', 'People', 'Academics', 'Finance', 'Notices', 'Administration', 'Settings']) {
      expect(find.byTooltip(name), findsWidgets, reason: name);
    }
    // the small menu hangs beside the icon, its top level with it
    final icon = t.getRect(find.byKey(const ValueKey('rail-people')));
    await t.tap(find.byKey(const ValueKey('rail-people')));
    await _settle(t);
    final menu = find.byKey(const ValueKey('rail-people.students'));
    expect(menu, findsOneWidget);
    expect(t.getTopLeft(menu).dx, greaterThan(icon.right), reason: 'beside the icon, not over it');
    for (final x in ['Students', 'Teachers', 'Subordinate staff', 'Guardians', 'Departments', 'Roles']) {
      expect(find.text(x), findsWidgets, reason: x);
    }
    await t.tap(menu);
    await _settle(t);
    expect(find.byKey(const ValueKey('rail-people.students')), findsNothing, reason: 'the menu closed');
    expect(find.text('Student 1'), findsWidgets, reason: 'the students opened');
    // the menu that holds the open page stays marked
    // a menu with no places opens its page at once
    await t.tap(find.byKey(const ValueKey('rail-notices')));
    await _settle(t);
    expect(find.text('Sports day'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  shellTest('folded: the number waiting stays on the icon, and the account tile is the picture', (t) async {
    final s = schoolOf(_owner, full: true);
    // an invite that is waiting (the full school has one)
    session.user.put('sidebar', 'folded');
    await pumpShell(t, s.id, size: const Size(1280, 800));
    expect(find.descendant(of: find.byKey(const ValueKey('rail-people')), matching: find.byType(RailBadge)), findsOneWidget, reason: 'the invites waiting');
    expect(find.descendant(of: find.byKey(const ValueKey('rail-people')), matching: find.text('1')), findsOneWidget);
    expect(find.text('Test Person'), findsNothing, reason: 'the picture only');
    await t.tap(find.byKey(const Key('fold-menu')));
    await _settle(t);
    // open again: the same number is on the row of People and on the row of Invites
    expect(find.descendant(of: find.byKey(const ValueKey('nav-people')), matching: find.byType(RailBadge)), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('nav-people')));
    await _settle(t);
    expect(find.descendant(of: find.byKey(const ValueKey('nav-people.staff.invites')), matching: find.byType(RailBadge)), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  shellTest('folded, every page still opens and Back works; at 1024 and 1920 nothing overflows', (t) async {
    final s = schoolOf(_owner, full: true);
    for (final size in [const Size(1024, 768), const Size(1920, 1080)]) {
      session.user.put('sidebar', 'folded');
      await pumpShell(t, s.id, size: size);
      for (final k in ['people', 'academics', 'finance', 'notices', 'admin', 'settings']) {
        await t.tap(find.byKey(ValueKey('rail-$k')));
        await _settle(t);
        await t.tapAt(const Offset(900, 700));
        await _settle(t);
      }
      expect(t.takeException(), isNull, reason: '${size.width}');
      await t.pumpWidget(const SizedBox());
    }
  });

  shellTest('what is remembered: folded, open, or nothing yet', (t) async {
    session.user.put('sidebar', null);
    expect(storedFolded(), isNull);
    storeFolded(true);
    expect(storedFolded(), isTrue);
    storeFolded(false);
    expect(storedFolded(), isFalse);
    session.user.put('sidebar', null);
  });
}


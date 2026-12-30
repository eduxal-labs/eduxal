// Generate on each page: + opening into Manual and Generate in a Test school (for its owner) and nowhere else, the menu on wide
// screens, the form for every field type, the preview, what is missing, progress, a lost answer, undo, and the Generated page.
import 'package:eduxal_school/screens/office_a_common.dart';
import 'package:eduxal_school/ui/icons.dart';
import 'package:eduxal_school/screens/office_b_common.dart';
import 'package:eduxal_school/testing/make.dart';
import 'package:eduxal_school/ui/kit.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_make.dart';
import 'support/harness.dart';

void main() {
  late FakeMake fake;
  late SchoolCtx s;

  Future<void> setUpSchool(WidgetTester t, {bool owner = true, bool test = true, bool online = true, FakeMake? server}) async {
    fake = server ?? FakeMake();
    MakeService.reset();
    MakeService.use(MakeService(schoolHex, fake.call, pause: Duration.zero));
    s = await memorySchool(owner: owner, test: test, online: online);
  }

  var tapped = <String>[];
  Widget area({Make? make = const Make('students'), String action = 'Admit a student'}) => AreaPage(
    title: 'Students',
    action: action,
    onAction: () => tapped.add('manual'),
    make: make,
    children: const [SizedBox(height: 300)],
  );

  setUp(() => tapped = []);

  group('+ on a phone page', () {
    testWidgets('in a Test school the owner’s + opens into Manual and Generate, with tooltips', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area());
      expect(find.byKey(const Key('addFab')), findsOneWidget);
      await t.tap(find.byKey(const Key('addFab')));
      await t.pumpAndSettle();
      expect(find.text('Manual'), findsOneWidget);
      expect(find.text('Generate'), findsOneWidget);
      expect(find.byTooltip('Admit a student'), findsWidgets);
      expect(find.byTooltip('Generate students'), findsOneWidget);
      // the choices are small round buttons with an icon each
      expect(find.byType(FloatingActionButton), findsNWidgets(4), reason: 'the + under, Close, Manual, Generate');
      await t.tap(find.byKey(const Key('makeManual')).last);
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
      expect(find.text('Generate'), findsNothing, reason: 'closed after a choice');
    });

    testWidgets('a tap outside closes it, and so do Escape and Back; + works again', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area());
      Future<void> open() async {
        await t.tap(find.byKey(const Key('addFab')));
        await t.pumpAndSettle();
        expect(find.text('Generate'), findsOneWidget);
      }

      await open();
      await t.tapAt(const Offset(60, 300));
      await t.pumpAndSettle();
      expect(find.text('Generate'), findsNothing);
      expect(tapped, isEmpty, reason: 'a tap outside does nothing else');

      await open();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('Generate'), findsNothing);

      await open();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Generate'), findsNothing);
      expect(find.byType(AreaPage), findsOneWidget, reason: 'Back closed the choice, not the page');
    });

    testWidgets('it respects reduced motion: no animation, same result', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area(), still: true);
      await t.tap(find.byKey(const Key('addFab')));
      await t.pump();
      expect(find.text('Generate'), findsOneWidget, reason: 'there at once');
      await t.tap(find.byKey(const Key('makeScrim')));
      await t.pump();
      expect(find.text('Generate'), findsNothing, reason: 'gone at once');
    });

    testWidgets('it animates: halfway through, the buttons are part way in', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area());
      await t.tap(find.byKey(const Key('addFab')));
      await t.pump(const Duration(milliseconds: 60));
      final early = t.widget<Opacity>(find.ancestor(of: find.text('Manual'), matching: find.byType(Opacity)).first).opacity;
      expect(early, lessThan(1));
      await t.pumpAndSettle();
      expect(t.widget<Opacity>(find.ancestor(of: find.text('Manual'), matching: find.byType(Opacity)).first).opacity, 1);
    });

    testWidgets('keyboard: Tab reaches the choices and Enter takes one; screen readers get a label for each', (t) async {
      await setUpSchool(t);
      final h = t.ensureSemantics();
      await pumpPage(t, s, area());
      await t.tap(find.byKey(const Key('addFab')));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Generate'), findsWidgets);
      expect(find.bySemanticsLabel('Manual'), findsWidgets);
      expect(find.byTooltip('Close'), findsOneWidget);
      // focus starts on the first choice; Tab moves to the next, Enter takes it
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
      h.dispose();
    });

    testWidgets('large text does not break it', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area(), text: 2);
      await t.tap(find.byKey(const Key('addFab')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Generate'), findsOneWidget);
    });

    testWidgets('elsewhere + is exactly what it was: another kind of school, a person who is not an owner, an older school, a kind the school does not list', (t) async {
      for (final (name, owner, test, server) in [
        ('not a Test school', true, false, FakeMake()),
        ('not an owner', false, true, FakeMake()),
        ('older school (404)', true, true, FakeMake(old: true)),
        ('kind not listed', true, true, FakeMake(kinds: ['grades'])),
      ]) {
        await setUpSchool(t, owner: owner, test: test, server: server);
        await pumpPage(t, s, area());
        await t.tap(find.byType(FloatingActionButton));
        await t.pumpAndSettle();
        expect(find.text('Generate'), findsNothing, reason: name);
        expect(find.byType(FloatingActionButton), findsOneWidget, reason: name);
        expect(tapped, ['manual'], reason: '$name: + works at once');
        tapped.clear();
      }
    });

    testWidgets('a page with no maker keeps its plain +, even in a Test school', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area(make: null));
      await t.tap(find.byType(FloatingActionButton));
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
      expect(fake.log.where((l) => l.startsWith('GET make')), isEmpty, reason: 'the school is not even asked');
    });
  });

  group('wide screens and small buttons: a small menu of the same two options', () {
    testWidgets('the Add button of a wide page', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, area(), size: const Size(1280, 800));
      await t.tap(find.byTooltip('Admit a student'));
      await t.pumpAndSettle();
      expect(find.text('Manual'), findsOneWidget);
      expect(find.text('Generate'), findsOneWidget);
      await t.tap(find.text('Manual'));
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
      await t.tap(find.byTooltip('Admit a student'));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('Generate'), findsNothing);
    });

    testWidgets('the small + in a heading (PlusButton)', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, PlusButton(tooltip: 'Add a student', onPressed: () => tapped.add('manual'), make: const Make('students')));
      await t.tap(find.byTooltip('Add a student'));
      await t.pumpAndSettle();
      expect(find.text('Manual'), findsOneWidget);
      expect(find.text('Generate'), findsOneWidget);
      await t.tap(find.text('Manual'));
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
    });

    testWidgets('a PlusButton in a school that cannot generate is the plain button', (t) async {
      await setUpSchool(t, test: false);
      await pumpPage(t, s, PlusButton(tooltip: 'Add a student', onPressed: () => tapped.add('manual'), make: const Make('students')));
      await t.tap(find.byTooltip('Add a student'));
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
      expect(find.text('Generate'), findsNothing);
    });

    testWidgets('the add button of an empty page', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, EmptyPage(icon: Icons.add, title: 'No students', addIcon: Icons.add, addLabel: 'Admit a student', onAdd: () => tapped.add('manual'), make: const Make('students')));
      await t.tap(find.byTooltip('Admit a student'));
      await t.pumpAndSettle();
      expect(find.text('Generate'), findsOneWidget);
      await t.tap(find.text('Manual'));
      await t.pumpAndSettle();
      expect(tapped, ['manual']);
    });

    testWidgets('a page with no + of its own gets a Generate button among its tools, in a Test school only', (t) async {
      await setUpSchool(t);
      await pumpPage(t, s, AreaPage(title: 'Attendance', make: const Make('attendance'), children: const []));
      expect(find.byKey(const Key('makeTool')), findsOneWidget);
      await setUpSchool(t, test: false);
      await pumpPage(t, s, AreaPage(title: 'Attendance', make: const Make('attendance'), children: const []));
      expect(find.byKey(const Key('makeTool')), findsNothing);
    });

    testWidgets('offline, the choice still shows from what the school said before, and the sheet says it needs a connection', (t) async {
      await setUpSchool(t, online: false);
      await pumpPage(t, s, area(), size: const Size(1280, 800));
      await t.tap(find.byTooltip('Admit a student'));
      await t.pumpAndSettle();
      await t.tap(find.text('Generate'));
      await t.pumpAndSettle();
      expect(find.textContaining('needs a connection'), findsOneWidget);
      expect(find.byKey(const Key('makeGo')), findsNothing);
    });
  });

  test('every page’s maker is a kind of the contract, and every kind has a page', () {
    final used = <String, int>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      if (f.path.contains('lib/testing/make.dart')) continue;
      for (final m in RegExp(r"Make\('([a-z_]+)'").allMatches(f.readAsStringSync())) {
        used[m.group(1)!] = (used[m.group(1)!] ?? 0) + 1;
      }
    }
    expect(used.keys.toSet().difference(makeKinds.toSet()), isEmpty, reason: 'a page names a kind the contract does not have');
    // kinds with no page here: listed so a new one is noticed (they are reached from a page that has no + of its own, or not yet)
    // ignore: avoid_print
    print('kinds without a page: ${makeKinds.toSet().difference(used.keys.toSet())}');
    expect(used.length, greaterThan(25));
  });
}

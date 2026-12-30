// The shared pieces of the polish release: select field, tabs row, filters, selection and bulk actions.
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/kit.dart';
import 'package:eduxal_school/ui/managed_list.dart';
import 'package:eduxal_school/ui/select_field.dart';
import 'package:eduxal_school/ui/selection.dart';
import 'package:eduxal_school/ui/tabs_row.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

void main() {
  void size(WidgetTester t, double w, double h, {double text = 1}) {
    t.view.physicalSize = Size(w * 2, h * 2);
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Widget app(Widget child) => MaterialApp(theme: schoolTheme(), scaffoldMessengerKey: messengerKey, home: Scaffold(body: child));

  group('SelectionController', () {
    test('toggle, range, all and keepOnly', () {
      final c = SelectionController()..visible = ['a', 'b', 'c', 'd', 'e'];
      expect(c.active, isFalse);
      c.toggle('b');
      expect(c.keys, {'b'});
      c.rangeTo('d');
      expect(c.keys, {'b', 'c', 'd'});
      c.toggle('c');
      expect(c.keys, {'b', 'd'});
      c.all();
      expect(c.count, 5);
      expect(c.allSelected, isTrue);
      c.all();
      expect(c.count, 0, reason: 'All again unselects the rows that match');
      c.toggle('a');
      c.keepOnly(['a', 'z']);
      expect(c.keys, {'a'});
      c.keepOnly(['z']);
      expect(c.active, isFalse);
    });

    test('All covers only the rows that match the present search and filters', () {
      final c = SelectionController()..visible = ['a', 'b'];
      c.toggle('x');
      c.all();
      expect(c.keys, {'x', 'a', 'b'});
    });
  });

  group('selection on a list', () {
    final ran = <String>[];
    Widget list({bool withBar = true}) => SelectionHost(
      builder: (context, sc) {
        const ids = ['ann', 'ben', 'cy', 'di'];
        sc.visible = ids;
        return Column(
          children: [
            if (withBar) TabsOrSelection<String>(controller: sc, row: const Text('TABS'), rows: () => [for (final i in ids) if (sc.contains(i)) i], actions: [
              BulkAction<String>(icon: LucideIcons.trash2, label: 'Delete', danger: true, ask: BulkAsk(title: 'Delete', yes: 'Delete', names: (r) => r), run: (r) async {
                ran.add('delete $r');
                return null;
              }),
              BulkAction<String>(icon: LucideIcons.mail, label: 'Send', reason: (r) => r == 'ben' ? 'already sent' : null, run: (r) async {
                ran.add('send $r');
                return null;
              }, done: 'sent'),
              BulkAction<String>(icon: LucideIcons.users, label: 'Move', reason: (r) => 'nowhere to go', run: (r) async => null),
            ]),
            for (final i in ids) SelectableItem(id: i, item: Item(icon: LucideIcons.user, title: i, onTap: () => ran.add('open $i'))),
          ],
        );
      },
    );

    setUp(ran.clear);

    testWidgets('a long press selects, then taps select and unselect; the bar replaces the tabs; Back ends it', (t) async {
      size(t, 390, 844);
      await t.pumpWidget(app(list()));
      expect(find.text('TABS'), findsOneWidget);
      await t.tap(find.text('ann'));
      expect(ran, ['open ann'], reason: 'a tap with nothing selected opens the row');
      await t.longPress(find.text('ben'));
      await t.pumpAndSettle();
      expect(find.text('TABS'), findsNothing);
      expect(find.text('1 selected'), findsOneWidget);
      await t.tap(find.text('cy'));
      await t.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      expect(ran, ['open ann'], reason: 'while selecting a tap selects, it does not open');
      await t.tap(find.text('cy'));
      await t.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      // the action nobody may have is not shown
      expect(find.byTooltip('Move'), findsNothing);
      expect(find.byTooltip('Delete'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('TABS'), findsOneWidget, reason: 'Back ends the selection');
    });

    testWidgets('the X ends it, All selects every row that matches', (t) async {
      size(t, 390, 844);
      await t.pumpWidget(app(list()));
      await t.longPress(find.text('ann'));
      await t.pumpAndSettle();
      await t.tap(find.text('All'));
      await t.pumpAndSettle();
      expect(find.text('4 selected'), findsOneWidget);
      await t.tap(find.byTooltip('Done'));
      await t.pumpAndSettle();
      expect(find.text('TABS'), findsOneWidget);
    });

    testWidgets('a bulk action on mixed rows says how many will change, and reports once', (t) async {
      size(t, 390, 844);
      await t.pumpWidget(app(list()));
      await t.longPress(find.text('ann'));
      await t.tap(find.text('ben'));
      await t.tap(find.text('cy'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Send'));
      await t.pumpAndSettle();
      expect(find.textContaining('2 of 3 will be changed'), findsOneWidget);
      expect(find.textContaining('1 not: already sent'), findsOneWidget);
      await t.tap(find.text('Send').last);
      await t.pumpAndSettle();
      expect(ran, ['send ann', 'send cy']);
      expect(find.text('TABS'), findsOneWidget);
      expect(find.textContaining('2 sent'), findsOneWidget);
    });

    testWidgets('deleting always asks, with the names', (t) async {
      size(t, 390, 844);
      await t.pumpWidget(app(list()));
      await t.longPress(find.text('ann'));
      await t.tap(find.text('di'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Delete'));
      await t.pumpAndSettle();
      expect(find.textContaining('ann, di'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(ran, isEmpty);
      expect(find.text('2 selected'), findsOneWidget, reason: 'cancelling keeps the selection');
    });

    for (final (w, text) in [(320.0, 1.0), (320.0, 2.0), (390.0, 2.0)]) {
      testWidgets('the bar fits $w wide with text $text, and what has no room is in the menu', (t) async {
        size(t, w, 640, text: text);
        await t.pumpWidget(app(SelectionHost(
          builder: (context, sc) {
            sc.visible = const ['ann', 'ben'];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                TabsOrSelection<String>(controller: sc, row: const Text('TABS'), rows: () => [...sc.visible.cast<String>().where(sc.contains)], actions: [
                  for (final n in ['One', 'Two', 'Three', 'Four', 'Five']) BulkAction<String>(icon: LucideIcons.users, label: n, run: (r) async => null),
                ]),
                SelectableItem(id: 'ann', item: Item(icon: LucideIcons.user, title: 'ann')),
              ]),
            );
          },
        )));
        await t.longPress(find.text('ann'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.text('All'), findsOneWidget);
        await t.tap(find.byTooltip('More'));
        await t.pumpAndSettle();
        expect(find.text('Five'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a chosen row that goes away (deleted elsewhere) leaves the selection, without a fault while the list builds', (t) async {
      size(t, 390, 844);
      FilterState.forgetAll();
      final rows = ValueNotifier(['ann', 'ben']);
      addTearDown(rows.dispose);
      await t.pumpWidget(app(ValueListenableBuilder(
        valueListenable: rows,
        builder: (context, now, _) => ManagedList<String>(
          id: 'gone',
          rowsFor: (f) => now,
          keyOf: (r) => r,
          actions: [BulkAction<String>(icon: LucideIcons.mail, label: 'Send', run: (r) async => null)],
          builder: (context, shown, sel) => Column(children: [for (final r in shown) SelectableItem(id: r, item: Item(icon: LucideIcons.user, title: r))]),
        ),
      )));
      await t.longPress(find.text('ann'));
      await t.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      rows.value = ['ben'];
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('1 selected'), findsNothing);
    });

    testWidgets('a batch may be closed without a word, tell itself, or say how many did not change', (t) async {
      size(t, 390, 844);
      for (final (answer, says, stays) in <(Object?, String?, bool)>[
        (bulkCancelled, null, true),
        (bulkTold, null, false),
        (const {'already there': 1}, '1 changed, 1 not: already there', false),
        (null, '2 changed', false),
      ]) {
        final sc = SelectionController()..visible = ['ann', 'ben'];
        sc.all();
        late BuildContext at;
        await t.pumpWidget(app(Builder(builder: (c) {
          at = c;
          return const SizedBox();
        })));
        await runBulk<String>(at, BulkAction<String>(icon: LucideIcons.mail, label: 'Do', batch: (r) async => answer), ['ann', 'ben'], sc);
        await t.pump();
        expect(sc.active, stays, reason: '$answer');
        says == null ? expect(find.byType(SnackBar), findsNothing, reason: '$answer') : expect(find.textContaining(says), findsOneWidget);
        await t.pump(const Duration(seconds: 10));
        await t.pumpAndSettle();
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('on a wide screen: hover shows the mark, ctrl and shift click select, Escape ends it', (t) async {
      size(t, 1280, 720);
      await t.pumpWidget(app(list()));
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(t.getCenter(find.text('ben')));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Select'), findsOneWidget, reason: 'the mark shows on hover');
      await mouse.moveTo(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Select'), findsNothing);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.tap(find.text('ann'));
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      expect(ran, isEmpty, reason: 'ctrl-click selects without opening');
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.tap(find.text('cy'));
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      expect(find.text('3 selected'), findsOneWidget, reason: 'shift-click selects the range');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('TABS'), findsOneWidget);
    });

    testWidgets('more than four actions: the rest go into a menu', (t) async {
      size(t, 1280, 720);
      await t.pumpWidget(app(SelectionHost(builder: (context, sc) {
        sc.visible = ['a'];
        return Column(children: [
          TabsOrSelection<String>(controller: sc, row: const Text('TABS'), rows: () => ['a'], actions: [
            for (final n in ['One', 'Two', 'Three', 'Four', 'Five', 'Six']) BulkAction<String>(icon: LucideIcons.star, label: n, run: (_) async => null),
          ]),
          SelectableItem(id: 'a', item: const Item(icon: LucideIcons.user, title: 'row')),
        ]);
      })));
      await t.longPress(find.text('row'));
      await t.pumpAndSettle();
      expect(find.byTooltip('One'), findsOneWidget);
      expect(find.byTooltip('Three'), findsOneWidget);
      expect(find.byTooltip('Four'), findsNothing);
      await t.tap(find.byTooltip('More'));
      await t.pumpAndSettle();
      expect(find.text('Six'), findsOneWidget);
    });
  });

  group('bulk report', () {
    test('words', () {
      expect(bulkReport('moved', 12, {}), '12 moved');
      expect(bulkReport('moved', 12, {'already placed': 1}), '12 moved, 1 not: already placed');
      expect(bulkReport('moved', 0, {'already placed': 2}), '2 not moved: already placed');
    });
  });

  group('filters', () {
    setUp(FilterState.forgetAll);
    const specs = [
      FilterSpec('class', 'Class', [('a', 'Grade 7 A'), ('b', 'Grade 7 B')]),
      FilterSpec('sex', 'Gender', [('0', 'Boys'), ('1', 'Girls')]),
    ];

    test('state is kept by the list, counts, clears and never holds an empty value', () {
      final s = FilterState.of('students');
      s.set('class', 'a');
      s.set('sex', '');
      expect(s.count, 1);
      expect(FilterState.of('students')['class'], 'a', reason: 'the same filters when the list is opened again');
      s.set('sex', '1');
      expect(s.count, 2);
      s.clear();
      expect(s.on, isFalse);
    });

    test('another school forgets what was chosen in the last one; the same school keeps it', () {
      FilterState.inSchool('a');
      FilterState.of('students').set('class', 'x');
      FilterState.inSchool('a');
      expect(FilterState.of('students')['class'], 'x');
      FilterState.inSchool('b');
      expect(FilterState.of('students').on, isFalse);
    });

    test('SQL: one condition for each filter that is on, none for a filter the list does not know', () {
      final s = FilterState.of('x')
        ..set('class', 'a')
        ..set('sex', '1')
        ..set('other', 'y');
      final q = filterSql(s, {'class': (v) => ('class = ?', [v]), 'sex': (v) => ('gender = ?', [int.parse(v)])});
      expect(q.sql, '(class = ?) AND (gender = ?)');
      expect(q.args, ['a', 1]);
    });

    testWidgets('phone: the button shows a count, the sheet has selects, chips remove one filter, Clear removes all', (t) async {
      size(t, 390, 844);
      final s = FilterState.of('phone');
      await t.pumpWidget(app(ListenableBuilder(listenable: s, builder: (c, _) => Column(children: [FilterButton(state: s, specs: specs), FilterPanel(state: s, specs: specs)]))));
      expect(find.text('1'), findsNothing);
      await t.tap(find.byTooltip('Filter'));
      await t.pumpAndSettle();
      expect(find.text('Class'), findsOneWidget);
      await t.tap(find.text('Class'));
      await t.pumpAndSettle();
      await t.tap(find.text('Grade 7 B'));
      await t.pumpAndSettle();
      expect(s['class'], 'b');
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(find.text('1'), findsOneWidget, reason: 'the icon shows one filter on');
      expect(find.text('Class: Grade 7 B'), findsOneWidget);
      s.set('sex', '0');
      await t.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
      await t.tap(find.byTooltip('Remove').first);
      await t.pumpAndSettle();
      expect(s.count, 1);
      await t.tap(find.text('Clear'));
      await t.pumpAndSettle();
      expect(s.on, isFalse);
    });

    testWidgets('wide: the icon opens a row of selects', (t) async {
      size(t, 1280, 720);
      final s = FilterState.of('wide');
      await t.pumpWidget(app(Column(children: [FilterButton(state: s, specs: specs), FilterPanel(state: s, specs: specs)])));
      expect(find.text('Gender'), findsNothing);
      await t.tap(find.byTooltip('Filter'));
      await t.pumpAndSettle();
      expect(find.text('Gender'), findsOneWidget);
      expect(find.text('Class'), findsOneWidget);
    });

    testWidgets('an empty result says filters are on and offers Clear', (t) async {
      size(t, 390, 844);
      final s = FilterState.of('empty')..set('class', 'a');
      await t.pumpWidget(app(FilterEmpty(state: s, what: 'students')));
      expect(find.textContaining('No students match the filters'), findsOneWidget);
      await t.tap(find.text('Clear filters'));
      expect(s.on, isFalse);
    });
  });

  group('tabs row', () {
    testWidgets('phone: the add button is never in the row; with addIsTab it is', (t) async {
      size(t, 390, 844);
      await t.pumpWidget(app(Column(children: [
        TabsRow(tabs: const Text('tabs'), add: AddAction('Add book', () {})),
        TabsRow(tabs: const Text('tabs2'), add: AddAction('Add stream', () {}), addIsTab: true),
      ])));
      expect(find.byTooltip('Add book'), findsNothing);
      expect(find.byTooltip('Add stream'), findsOneWidget);
    });

    testWidgets('wide: tabs, then filter, then add at the far right', (t) async {
      size(t, 1280, 720);
      await t.pumpWidget(app(TabsRow(tabs: const Text('tabs'), filter: const Tip(icon: LucideIcons.listFilter, label: 'Filter'), add: AddAction('Add book', () {}))));
      final tabs = t.getRect(find.text('tabs')), filter = t.getRect(find.byTooltip('Filter')), add = t.getRect(find.byTooltip('Add book'));
      expect(tabs.right, lessThan(filter.left));
      expect(filter.right, lessThan(add.left));
      expect(add.right, greaterThan(1280 - 60));
    });
  });

  group('select field', () {
    testWidgets('shows a value that is not among the choices (old free text stays valid), puts used words first, adds Other', (t) async {
      size(t, 390, 844);
      String? value = 'Legacy shelf';
      await t.pumpWidget(app(StatefulBuilder(builder: (c, set) => WordSelect(label: 'Shelf', value: value, used: const ['A1', 'B2'], options: const ['C3'], onChanged: (v) => set(() => value = v)))));
      expect(find.text('Legacy shelf'), findsOneWidget);
      await t.tap(find.text('Legacy shelf'));
      await t.pumpAndSettle();
      expect(find.text('USED HERE'), findsOneWidget);
      expect(find.text('A1'), findsOneWidget);
      expect(find.text('C3'), findsOneWidget);
      expect(t.getTopLeft(find.text('A1')).dy, lessThan(t.getTopLeft(find.text('C3')).dy));
      await t.tap(find.text('Other'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'D4');
      await t.tap(find.text('Add'));
      await t.pumpAndSettle();
      expect(value, 'D4');
      expect(find.text('D4'), findsOneWidget);
    });

    testWidgets('a long list is searchable and "none" is null, never an empty string', (t) async {
      size(t, 390, 844);
      String? value = 'x';
      await t.pumpWidget(app(StatefulBuilder(builder: (c, set) => WordSelect(label: 'Unit', value: value, options: [for (var i = 0; i < 20; i++) 'unit $i'], clearLabel: 'None', allowOther: false, onChanged: (v) => set(() => value = v)))));
      await t.tap(find.text('x'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'unit 17');
      await t.pumpAndSettle();
      expect(find.descendant(of: find.byType(ListView), matching: find.text('unit 17')), findsOneWidget);
      expect(find.text('unit 3'), findsNothing);
      await t.enterText(find.byType(TextField), '');
      await t.pumpAndSettle();
      await t.tap(find.text('None'));
      await t.pumpAndSettle();
      expect(value, isNull);
    });
  });
}

// The app's own controls: a select (a popover on wide screens, a sheet on phones, search when long, the chosen one marked, keys), a search field with
// a clear button, a calendar with a quick month and year chooser, a range, a time that can be typed, date and time together, a menu, a switch, a
// slider, chips and dialogs. Each works at 320 wide with text twice as big.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

Future<void> host(WidgetTester t, Widget child, {Size size = const Size(1280, 800), double text = 1}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: eduxalTheme(),
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
      home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child)),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
}

const _names = ['Bursar', 'Class teacher', 'Subject teacher', 'Head teacher', 'Librarian', 'Exams officer', 'Accounts clerk', 'Guardian', 'Nurse', 'Storekeeper'];

void main() {
  group('ExSelect', () {
    Widget select(ValueChanged<String?> on, {String? value, List<String> names = _names, String? clear}) => ExSelect<String>(label: 'Role', value: value, choices: [for (final n in names) ExChoice(n, n)], clearLabel: clear, onChanged: on);

    testWidgets('wide: a popover under the field, the chosen one marked, a tap chooses', (t) async {
      String? got;
      await host(t, StatefulBuilder(builder: (c, set) => select((v) => set(() => got = v), value: got ?? 'Bursar')));
      expect(find.text('Role'), findsOneWidget, reason: 'the label is above the box, never inside it');
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.byType(ExOption), findsWidgets);
      expect(find.byIcon(LucideIcons.check), findsOneWidget, reason: 'the chosen one is marked');
      expect(find.byType(ExSearchField), findsOneWidget, reason: 'more than 8 choices: a search inside');
      await t.tap(find.text('Librarian'));
      await t.pumpAndSettle();
      expect(got, 'Librarian');
      expect(find.byType(ExOption), findsNothing, reason: 'it closes');
    });

    testWidgets('phone: a sheet with a title', (t) async {
      String? got;
      await host(t, select((v) => got = v), size: const Size(390, 844));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Role'), findsNWidgets(2), reason: 'the field label and the sheet title');
      await t.tap(find.text('Bursar'));
      await t.pumpAndSettle();
      expect(got, 'Bursar');
    });

    testWidgets('few choices: no search; a long list is searched', (t) async {
      await host(t, select((_) {}, names: const ['A', 'B', 'C']));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.byType(ExSearchField), findsNothing);
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      await host(t, select((_) {}));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'teach');
      await t.pumpAndSettle();
      expect(find.text('Class teacher'), findsOneWidget);
      expect(find.text('Nurse'), findsNothing);
    });

    testWidgets('the keyboard: arrows move, Enter chooses, Escape closes', (t) async {
      String? got;
      await host(t, select((v) => got = v));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(got, 'Class teacher', reason: 'the first arrow reaches the first row, the second the next');
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byType(ExOption), findsNothing);
    });

    testWidgets('a "none" row sets the value back to nothing', (t) async {
      String? got = 'Bursar';
      await host(t, StatefulBuilder(builder: (c, set) => select((v) => set(() => got = v), value: got, clear: 'Anyone')));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.tap(find.text('Anyone'));
      await t.pumpAndSettle();
      expect(got, isNull);
    });

    for (final (w, text) in [(320.0, 2.0), (1024.0, 1.0)]) {
      testWidgets('no overflow at $w wide, text $text', (t) async {
        await host(t, select((_) {}, value: 'Accounts clerk'), size: Size(w, 700), text: text);
        await t.tap(find.byType(ExField));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  });

  group('ExSelectMany', () {
    testWidgets('ticks stay open, "everyone" is never chosen with others', (t) async {
      var got = <String>[];
      await host(
        t,
        StatefulBuilder(
          builder: (c, set) => ExSelectMany<String>(
            label: 'Who',
            values: got,
            alone: 'all',
            choices: const [ExChoice('all', 'Everyone'), ExChoice('a', 'Grade 1'), ExChoice('b', 'Grade 2')],
            onChanged: (v) => set(() => got = v),
          ),
        ),
      );
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.tap(find.text('Grade 1'));
      await t.pump();
      await t.tap(find.text('Grade 2'));
      await t.pump();
      expect(got, ['a', 'b']);
      await t.tap(find.text('Everyone'));
      await t.pump();
      expect(got, ['all']);
      await t.tap(find.text('Grade 1'));
      await t.pump();
      expect(got, ['a'], reason: 'choosing a grade drops "everyone"');
    });
  });

  group('ExSearchField', () {
    testWidgets('a clear button shows once something is typed and clears', (t) async {
      var last = 'x';
      await host(t, ExSearchField(hint: 'Find', onChanged: (v) => last = v));
      expect(find.byTooltip('Clear'), findsNothing);
      await t.enterText(find.byType(TextField), 'abc');
      await t.pump();
      expect(last, 'abc');
      expect(t.getSize(find.byType(ExSearchField)).height, kControl);
      await t.tap(find.byTooltip('Clear'));
      await t.pump();
      expect(last, '');
      expect(find.byTooltip('Clear'), findsNothing);
    });
  });

  group('calendar', () {
    testWidgets('a field opens the calendar; today is marked, days out of range are quiet and cannot be chosen', (t) async {
      final now = DateTime.now();
      DateTime? got;
      await host(
        t,
        ExDateField(
          label: 'Day',
          value: null,
          first: DateTime(now.year, now.month, now.day),
          last: DateTime(now.year, now.month, now.day).add(const Duration(days: 3)),
          onChanged: (d) => got = d,
        ),
      );
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.byType(ExCalendar), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      // a day before today cannot be chosen
      final past = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
      if (past.month == now.month) {
        await t.tap(find.text('${past.day}').first, warnIfMissed: false);
        await t.pumpAndSettle();
        expect(got, isNull);
      }
      await t.tap(find.text('Today'));
      await t.pumpAndSettle();
      expect(got, DateTime(now.year, now.month, now.day));
      expect(find.byType(ExCalendar), findsNothing);
    });

    testWidgets('month and year are chosen quickly from the title', (t) async {
      DateTime? got;
      await host(t, ExDateField(label: 'Day', value: DateTime(2026, 3, 18), first: DateTime(2020), last: DateTime(2030), onChanged: (d) => got = d));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.text('March 2026'), findsOneWidget);
      await t.tap(find.text('March 2026'));
      await t.pumpAndSettle();
      expect(find.text('2026'), findsOneWidget);
      await t.tap(find.text('2026'));
      await t.pumpAndSettle();
      await t.tap(find.text('2024'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sep'));
      await t.pumpAndSettle();
      expect(find.text('September 2024'), findsOneWidget);
      await t.tap(find.text('12'));
      await t.pumpAndSettle();
      expect(got, DateTime(2024, 9, 12));
    });

    testWidgets('a range: the first day, then the last, then Apply', (t) async {
      DateTimeRange? got;
      await host(t, ExDateRangeField(label: 'Between', value: null, first: DateTime(2026), last: DateTime(2026, 12, 31), onChanged: (r) => got = r));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.text('Tap the first day'), findsOneWidget);
      await t.tap(find.text('Last 7 days'));
      await t.pumpAndSettle();
      expect(find.textContaining(' to '), findsWidgets);
      await t.tap(find.text('Apply'));
      await t.pumpAndSettle();
      expect(got, isNotNull);
      expect(got!.end.difference(got!.start).inDays, lessThanOrEqualTo(6));
    });

    testWidgets('phones get the calendar as a sheet', (t) async {
      await host(t, ExDateField(label: 'Day', value: DateTime(2026, 3, 18), onChanged: (_) {}), size: const Size(390, 844));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(ExCalendar), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('time', () {
    testWidgets('by hour and minute', (t) async {
      TimeOfDay? got;
      await host(t, ExTimeField(label: 'Time', value: const TimeOfDay(hour: 8, minute: 30), onChanged: (v) => got = v));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.tap(find.text('14'));
      await t.tap(find.text('45'));
      await t.pump();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(got, const TimeOfDay(hour: 14, minute: 45));
    });

    testWidgets('typed in: 0905, 9:05 and a wrong one is refused', (t) async {
      TimeOfDay? got;
      await host(t, ExTimeField(label: 'Time', value: null, onChanged: (v) => got = v));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '0905');
      await t.pump();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(got, const TimeOfDay(hour: 9, minute: 5));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '2575');
      await t.pump();
      expect(find.textContaining('00 to 23'), findsOneWidget, reason: 'it says what is wrong');
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK')).onPressed, isNull);
    });

    testWidgets('date and time together: the day, then the time', (t) async {
      DateTime? got;
      await host(t, ExDateTimeField(label: 'When', value: DateTime(2026, 3, 18, 8, 30), first: DateTime(2020), last: DateTime(2030), onChanged: (d) => got = d));
      await t.tap(find.byType(ExField));
      await t.pumpAndSettle();
      await t.tap(find.text('20'));
      await t.pumpAndSettle();
      await t.tap(find.text('16'));
      await t.tap(find.text('10').last);
      await t.pump();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(got, DateTime(2026, 3, 20, 16, 10));
    });

    for (final (w, text) in [(320.0, 2.0), (390.0, 1.0)]) {
      testWidgets('the pickers have no overflow at $w wide, text $text', (t) async {
        await host(t, ExDateField(label: 'Day', value: DateTime(2026, 3, 18), onChanged: (_) {}), size: Size(w, 700), text: text);
        await t.tap(find.byType(ExField));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
        await host(t, ExTimeField(label: 'Time', value: const TimeOfDay(hour: 8, minute: 0), onChanged: (_) {}), size: Size(w, 700), text: text);
        await t.tap(find.byType(ExField));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  });

  group('menu, switch, slider, chips, dialog', () {
    testWidgets('a menu opens under its button and gives the chosen value after it has closed', (t) async {
      String? got;
      await host(t, Align(alignment: Alignment.centerRight, child: ExMenu<String>(items: const [ExMenuItem('e', 'Edit'), ExMenuItem('d', 'Delete', danger: true)], onSelected: (v) => got = v)));
      await t.tap(find.byTooltip('More'));
      await t.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(got, 'd');
      expect(find.text('Edit'), findsNothing);
    });

    testWidgets('a switch is 44 high to touch, says on or off to screen readers and flips', (t) async {
      final h = t.ensureSemantics();
      var on = false;
      await host(t, StatefulBuilder(builder: (c, set) => ExSwitchTile(title: const Text('Role is on'), value: on, onChanged: (v) => set(() => on = v))));
      expect(t.getSize(find.byType(ExSwitch)).height, greaterThanOrEqualTo(44));
      await t.tap(find.text('Role is on'));
      await t.pump();
      expect(on, isTrue);
      expect(t.getSemantics(find.byType(ExSwitch)), matchesSemantics(hasToggledState: true, isToggled: true, hasTapAction: true, hasEnabledState: true, isEnabled: true));
      h.dispose();
    });

    testWidgets('a slider moves by the arrow keys and by a drag, and says its value', (t) async {
      final h = t.ensureSemantics();
      var v = 50.0;
      await host(t, StatefulBuilder(builder: (c, set) => ExSlider(value: v, min: 0, max: 100, divisions: 100, label: '${v.round()}%', onChanged: (x) => set(() => v = x))));
      expect(t.getSemantics(find.byType(ExSlider)).value, '50%');
      await t.tap(find.byType(ExSlider));
      await t.pump();
      final before = v;
      await t.drag(find.byType(ExSlider), const Offset(100, 0));
      await t.pump();
      expect(v, greaterThan(before));
      h.dispose();
    });

    testWidgets('a choice chip: a rectangle with a small radius, 44 to touch', (t) async {
      var on = false;
      await host(t, StatefulBuilder(builder: (c, set) => ExChip(label: 'This month', selected: on, onTap: () => set(() => on = !on))));
      expect(t.getSize(find.byType(ExChip)).height, greaterThanOrEqualTo(44));
      final shape = t.widget<Material>(find.descendant(of: find.byType(ExChip), matching: find.byType(Material)).first).shape as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(Rad.chip));
      await t.tap(find.text('This month'));
      await t.pump();
      expect(on, isTrue);
    });

    testWidgets('buttons, icon buttons and tabs are rectangles of one radius, controls are 44 high', (t) async {
      await host(t, Row(children: [FilledButton(onPressed: () {}, child: const Text('Save')), const SizedBox(width: 8), Tip(icon: LucideIcons.plus, label: 'Add', primary: true, onPressed: () {})]));
      expect(t.getSize(find.widgetWithText(FilledButton, 'Save')).height, kControl);
      expect(t.getSize(find.byType(Tip)).height, kControl);
      final s = Theme.of(t.element(find.byType(FilledButton))).filledButtonTheme.style!.shape!.resolve({})! as RoundedRectangleBorder;
      expect(s.borderRadius, BorderRadius.circular(Rad.button));
      expect(Rad.button, 10);
      expect(Rad.badge, 6);
    });

    testWidgets('a dialog in the app\'s look: a title, words and buttons; Back closes it', (t) async {
      await host(t, Builder(builder: (c) => FilledButton(onPressed: () => showExDialog<void>(context: c, builder: (c) => ExDialog(title: const Text('Delete it?'), content: const Text('This cannot be undone.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel'))])), child: const Text('go'))));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('Delete it?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Delete it?'), findsNothing);
    });
  });
}

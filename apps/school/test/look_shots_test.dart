// Pictures of the app as one designed product, for LOOKING at (never committed): the main page of every section, every Finance place, Roles and a
// role's page, and every own control opened (select, search, date, range, time, date and time, menu, dialog, switch, slider, chips), on a phone
// (390) and a wide screen (1280), with the real fonts and the app's own theme, reached through the menu like a person does.
//   SHOTS=/some/folder flutter test test/look_shots_test.dart
// Without SHOTS the file does nothing.
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments, confirm, done, openSheet, schoolTheme;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final l = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await l.load();
}

Future<void> goTo(WidgetTester t, String key) async {
  School.of(t.element(find.byType(Scaffold).first)).openSection(key);
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  if (Platform.environment['SHOTS'] == null) {
    test('pictures are only made when SHOTS is set', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    await loadFont('packages/eduxal_core/Inter', '../../packages/eduxal_core/fonts/Inter.ttf');
    await loadFont('packages/eduxal_core/PlusJakartaSans', '../../packages/eduxal_core/fonts/PlusJakartaSans.ttf');
    final lucide = '${Platform.environment['HOME'] ?? '/root'}/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets';
    await loadFont('packages/lucide_icons_flutter/Lucide', '$lucide/lucide.ttf');
    for (final w in [100, 200, 300, 400, 500, 600]) {
      await loadFont('packages/lucide_icons_flutter/Lucide$w', '$lucide/build_font/LucideVariable-w$w.ttf');
    }
    await loadFont('Roboto', '../../packages/eduxal_core/fonts/Inter.ttf');
  });

  const sizes = [('phone', Size(390, 844)), ('wide', Size(1280, 800))];
  final owner = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

  const sections = <(String, String)>[
    ('home', 'today'),
    ('people-students', 'people.students'),
    ('people-staff', 'people.staff.subordinate'),
    ('people-teachers', 'people.staff.teachers'),
    ('people-guardians', 'people.guardians'),
    ('roles', 'people.roles'),
    ('admin-settings', 'admin.settings'),
    ('admin-health', 'admin.health'),
    ('admin-discipline', 'admin.discipline'),
    ('academics', 'academics'),
    ('timetable', 'timetable'),
    ('notices', 'notices'),
    ('notices-sent', 'notices.sent'),
  ];
  const finance = <String>[
    'dashboard',
    'fees',
    'payments',
    'receipts',
    'expenditure',
    'budgets',
    'accounting',
    'bank',
    'payroll',
    'scholarships',
    'procurement',
    'reports',
    'periods',
    'settings',
  ];

  for (final (label, size) in sizes) {
    shellTest('sections ($label)', (t) async {
      await pumpShell(t, schoolOf(owner, full: true).id, size: size);
      for (final (name, key) in sections) {
        if (key != 'today') await goTo(t, key);
        expect(t.takeException(), isNull, reason: name);
        await snap(t, 'sec-$name-$label');
      }
    });

    shellTest('finance ($label)', (t) async {
      await pumpShell(t, schoolOf(owner, full: true).id, size: size);
      for (final tab in finance) {
        await goTo(t, 'finance.$tab');
        expect(t.takeException(), isNull, reason: tab);
        await snap(t, 'fin-$tab-$label');
        debugPrint('FAB $tab $label: ${find.byType(ExFab).evaluate().length}');
        // the inner tabs, one by one
        final subs = find.byType(Segments<String>);
        if (subs.evaluate().isNotEmpty) {
          final seg = t.widget<Segments<String>>(subs.last);
          for (final (k, w) in seg.items.skip(1)) {
            final f = find.descendant(of: subs.last, matching: find.text(w));
            if (f.evaluate().isEmpty) continue;
            await t.tap(f.first, warnIfMissed: false);
            for (var i = 0; i < 4; i++) {
              await t.pump(const Duration(milliseconds: 400));
            }
            expect(t.takeException(), isNull, reason: '$tab/$k');
            await snap(t, 'fin-$tab-$k-$label');
          }
        }
      }
    });

    shellTest('roles ($label)', (t) async {
      await pumpShell(t, schoolOf(owner, full: true).id, size: size);
      await goTo(t, 'people.roles');
      await snap(t, 'roles-list-$label');
      await t.tap(find.text('Class teacher').first);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      await snap(t, 'role-permissions-$label');
      await t.tap(find.text('Assignments').first);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      await snap(t, 'role-assignments-$label');
      expect(t.takeException(), isNull);
    });

    testWidgets('dialogs, forms, sheets and toasts ($label)', (t) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
        key: shellBoundary,
        child: MaterialApp(
          theme: schoolTheme(),
          debugShowCheckedModeBanner: false,
          builder: toastHost,
          home: Scaffold(
            body: Builder(
              builder: (c) => Wrap(
                spacing: 8,
                children: [
                  FilledButton(key: const Key('confirm'), onPressed: () => confirm(c, title: 'Delete Bursar?', body: 'Everyone holding it loses what it allows at once. This cannot be undone.', yes: 'Delete', danger: true), child: const Text('confirm')),
                  FilledButton(
                    key: const Key('form'),
                    onPressed: () => openForm(
                      c,
                      title: 'New expense',
                      submit: 'Save',
                      fields: [
                        const FieldSpec('payee', 'Paid to', required: true),
                        const FieldSpec('how', 'How', type: FieldType.select, options: [('0', 'Cash'), ('1', 'M-Pesa'), ('2', 'Bank')], value: '0'),
                        FieldSpec('day', 'Day', type: FieldType.date, value: DateTime(2026, 3, 18).millisecondsSinceEpoch),
                        FieldSpec('at', 'When', type: FieldType.dateTime),
                        const FieldSpec('who', 'For', type: FieldType.multi, options: [('a', 'Grade 1'), ('b', 'Grade 2')], placeholder: 'Choose'),
                        const FieldSpec('paid', 'Paid', type: FieldType.checkbox, hint: 'Money has left the account.'),
                        const FieldSpec('note', 'Note', type: FieldType.textarea),
                      ],
                      onSubmit: (v) async {},
                    ),
                    child: const Text('form'),
                  ),
                  FilledButton(key: const Key('sheet'), onPressed: () => openSheet<void>(c, title: 'Choose', builder: (c) => const Text('Anything a sheet holds.')), child: const Text('sheet')),
                  FilledButton(key: const Key('toast'), onPressed: () => done('Saved. Safaricom accepted the details.'), child: const Text('toast')),
                  FilledButton(key: const Key('bad'), onPressed: () => toast('Could not save.', bad: true), child: const Text('bad')),
                ],
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 400));
      for (final k in ['confirm', 'form', 'sheet', 'toast', 'bad']) {
        await t.tap(find.byKey(Key(k)));
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await snap(t, 'dialog-$k-$label');
        expect(t.takeException(), isNull, reason: k);
        if (k == 'form') {
          await t.tap(find.widgetWithText(ExField, 'Cash'), warnIfMissed: false);
          for (var i = 0; i < 3; i++) {
            await t.pump(const Duration(milliseconds: 300));
          }
          await snap(t, 'dialog-form-select-$label');
          await systemBack(t);
        }
        if (k != 'toast' && k != 'bad') await systemBack(t);
        await t.pump(const Duration(seconds: 7));
      }
    });

    testWidgets('own controls opened ($label)', (t) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var choice = 'Class teacher';
      DateTime? day = DateTime(2026, 3, 18);
      TimeOfDay? time = const TimeOfDay(hour: 8, minute: 30);
      var on = true;
      var slide = 40.0;
      var chip = 1;
      final q = TextEditingController();
      final field = GlobalKey();
      await t.pumpWidget(RepaintBoundary(
        key: shellBoundary,
        child: MaterialApp(
          theme: schoolTheme(),
          debugShowCheckedModeBanner: false,
          builder: toastHost,
          home: StatefulBuilder(
            builder: (c, set) => Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ExSearchField(controller: q, hint: 'Search'),
                        const SizedBox(height: 12),
                        ExSelect<String>(
                          key: field,
                          label: 'Role',
                          value: choice,
                          choices: [for (final n in ['Bursar', 'Class teacher', 'Subject teacher', 'Head teacher', 'Librarian', 'Exams officer', 'Accounts clerk', 'Guardian', 'Nurse', 'Storekeeper']) ExChoice(n, n)],
                          onChanged: (v) => set(() => choice = v ?? choice),
                        ),
                        const SizedBox(height: 12),
                        ExDateField(label: 'Date', value: day, onChanged: (d) => set(() => day = d)),
                        const SizedBox(height: 12),
                        ExTimeField(label: 'Time', value: time, onChanged: (v) => set(() => time = v)),
                        const SizedBox(height: 12),
                        ExDateTimeField(label: 'Date and time', value: day, onChanged: (d) => set(() => day = d)),
                        const SizedBox(height: 12),
                        ExDateRangeField(label: 'Between', value: null, first: DateTime(2024), last: DateTime(2027), onChanged: (_) {}),
                        const SizedBox(height: 12),
                        const ExTextField(decoration: InputDecoration(labelText: 'Name', hintText: 'A few words')),
                        const SizedBox(height: 12),
                        ExSwitchTile(title: const Text('Role is on'), subtitle: const Text('Holders get what it allows.'), value: on, onChanged: (v) => set(() => on = v)),
                        ExSlider(value: slide, min: 0, max: 100, divisions: 100, label: '${slide.round()}%', onChanged: (v) => set(() => slide = v)),
                        Wrap(spacing: 8, children: [for (var i = 0; i < 4; i++) ExChip(label: ['This month', 'Last month', 'Term 1', 'This year'][i], selected: chip == i, onTap: () => set(() => chip = i))]),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(onPressed: () {}, child: const Text('Save')),
                            OutlinedButton(onPressed: () {}, child: const Text('Cancel')),
                            Tip(icon: LucideIcons.plus, label: 'Add', primary: true, onPressed: () {}),
                            Tip(icon: LucideIcons.pencil, label: 'Rename', onPressed: () {}),
                            Tip(icon: LucideIcons.trash2, label: 'Delete', danger: true, onPressed: () {}),
                            ExMenu<String>(items: const [ExMenuItem('a', 'Edit', icon: LucideIcons.pencil), ExMenuItem('b', 'Delete', icon: LucideIcons.trash2, danger: true)], onSelected: (_) {}),
                            const ExSpinner(size: 24),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const ExBar(value: 0.4),
                        const SizedBox(height: 12),
                        Segments<int>(items: const [(0, 'Permissions'), (1, 'Assignments')], value: 0, onChanged: (_) {}),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 600));
      await snap(t, 'controls-closed-$label');
      Future<void> open(Finder f, String name) async {
        await t.tap(f, warnIfMissed: false);
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await snap(t, 'controls-$name-$label');
        expect(t.takeException(), isNull, reason: name);
        await systemBack(t);
      }

      await open(find.widgetWithText(ExField, 'Role'), 'select');
      await open(find.widgetWithText(ExField, 'Date').first, 'date');
      await open(find.widgetWithText(ExField, 'Time'), 'time');
      await open(find.widgetWithText(ExField, 'Date and time'), 'datetime');
      await open(find.widgetWithText(ExField, 'Between'), 'range');
      await open(find.byTooltip('More'), 'menu');
      // the month and year choosers
      await t.tap(find.widgetWithText(ExField, 'Date').first, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.textContaining('March 2026'), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      await snap(t, 'controls-months-$label');
      await t.tap(find.text('2026').first, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      await snap(t, 'controls-years-$label');
      await systemBack(t);
      await t.pump(const Duration(seconds: 12));
    });
  }
}

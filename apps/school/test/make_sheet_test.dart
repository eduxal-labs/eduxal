// The Generate sheet: the form for every field type, the live preview, progress (and leaving), a lost answer, Undo, what is
// missing and coming back, offline, and the Generated page.
import 'package:eduxal_core/eduxal_core.dart' show ApiError;
import 'package:eduxal_school/testing/generated_page.dart';
import 'package:eduxal_school/testing/make.dart';
import 'package:eduxal_school/ui/kit.dart' show Item, forgetOpenDialogs;
import 'package:eduxal_school/ui/make_sheet.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_make.dart';
import 'support/harness.dart';

/// A widget test that lets the messages (toasts) run out at the end, so no timer is left pending.
void tw(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
  await body(t);
  await t.pump(const Duration(seconds: 12));
});

void main() {
  late FakeMake fake;
  late SchoolCtx s;

  Future<void> setUpSchool(WidgetTester t, {FakeMake? server, bool online = true}) async {
    forgetOpenDialogs();
    fake = server ?? FakeMake();
    MakeService.reset();
    MakeService.use(MakeService(schoolHex, fake.call, pause: Duration.zero));
    s = await memorySchool(online: online);
  }

  /// A page with one button that opens the sheet for [make].
  Widget opener(Make make) => Builder(builder: (c) => Center(child: FilledButton(onPressed: () => openMake(c, make), child: const Text('Open'))));

  Future<void> open(WidgetTester t, Make make, {Size size = const Size(390, 844), double text = 1}) async {
    await pumpPage(t, s, opener(make), size: size, text: text);
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
  }

  group('the form is drawn from the fields', () {
    final fields = [
      MakeField(key: 'n', label: 'How many', type: 'int', def: 30, min: 1, max: 40),
      MakeField(key: 'p', label: 'Paid share', type: 'percent', def: 40),
      MakeField(key: 'g', label: 'Gender', type: 'split', def: 60, left: 'Boys', right: 'Girls', hint: 'Percent of girls'),
      MakeField(key: 'c', label: 'Structure', type: 'choice', def: 'x', choices: [MakeChoice('x', 'Term 1', 'Day'), MakeChoice('y', 'Term 2', null)]),
      MakeField(key: 'm', label: 'Grades', type: 'multi', def: ['a'], choices: [MakeChoice('a', 'Grade 7', null), MakeChoice('b', 'Grade 8', null)]),
      MakeField(key: 't', label: 'Boarding', type: 'toggle', def: false),
      MakeField(key: 'f', label: 'Fee', type: 'money', def: 150000),
      MakeField(key: 'd', label: 'Due', type: 'date', def: 1767225600000),
      MakeField(key: 'z', label: 'From the future', type: 'hologram', def: 1),
    ];

    tw('every type has a control, an unknown type is left out, and each change reaches the values', (t) async {
      await setUpSchool(t);
      var values = <String, dynamic>{for (final f in fields) f.key: f.def};
      await pumpPage(
        t,
        s,
        StatefulBuilder(
          builder: (c, set) => SingleChildScrollView(child: MakeForm(fields: fields, values: values, onChanged: (v) => set(() => values = v), cash: s.cash)),
        ),
      );
      expect(find.text('From the future'), findsNothing, reason: 'unknown types are ignored politely');
      for (final label in ['How many', 'Paid share', 'Gender', 'Structure', 'Grades', 'Boarding', 'Fee', 'Due']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // int
      await t.tap(find.byKey(const Key('more_n')));
      await t.pump();
      expect(values['n'], 31);
      await t.enterText(find.byKey(const Key('int_n')), '99');
      await t.pump();
      expect(values['n'], 40, reason: 'kept within the school’s own maximum');
      await t.tap(find.byKey(const Key('less_n')));
      await t.pump();
      expect(values['n'], 39);
      // percent: a slider
      expect(find.byKey(const Key('value_p')), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      await t.drag(find.byKey(const Key('slider_p')), const Offset(120, 0));
      await t.pump();
      expect(values['p'] as int, greaterThan(40));
      // split: both sides show their percent
      expect(find.text('Boys 40%'), findsOneWidget);
      expect(find.text('Girls 60%'), findsOneWidget);
      expect(find.text('Percent of girls'), findsOneWidget);
      await t.drag(find.byKey(const Key('slider_g')), const Offset(-100, 0));
      await t.pump();
      final girls = values['g'] as int;
      expect(girls, lessThan(60));
      expect(find.text('Girls $girls%'), findsOneWidget);
      expect(find.text('Boys ${100 - girls}%'), findsOneWidget);
      // choice
      await t.tap(find.byKey(const Key('choice_c')));
      await t.pumpAndSettle();
      expect(find.text('Term 1 · Day'), findsWidgets);
      await t.tap(find.text('Term 2').last);
      await t.pumpAndSettle();
      expect(values['c'], 'y');
      // multi
      await t.tap(find.byKey(const Key('multi_m_b')));
      await t.pump();
      expect(values['m'], ['a', 'b']);
      await t.tap(find.byKey(const Key('multi_m_a')));
      await t.pump();
      expect(values['m'], ['b']);
      // toggle
      await t.tap(find.byKey(const Key('toggle_t')));
      await t.pump();
      expect(values['t'], true);
      // money is in cents everywhere
      expect(find.text('1500'), findsOneWidget);
      await t.enterText(find.byKey(const Key('money_f')), '2,500.50');
      await t.pump();
      expect(values['f'], 250050);
      // date
      await t.tap(find.byKey(const Key('date_d')));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(values['d'], isA<int>());
      expect(values.containsKey('z'), isTrue, reason: 'the school’s default for what the app does not draw stays');
    });

    test('the defaults of every field are what the school says, including fields this app does not draw', () {
      final m = Maker.from({'kind': 'students', 'label': 'Students', 'ready': true, 'fields': [{'key': 'a', 'label': 'A', 'type': 'int', 'default': 3}, {'key': 'b', 'label': 'B', 'type': 'nope', 'default': 'x'}, {'key': 'c', 'label': 'C', 'type': 'toggle'}]});
      expect(m.defaults(), {'a': 3, 'b': 'x'});
      expect(m.fields.where((f) => f.drawn).map((f) => f.key), ['a', 'c']);
    });
  });

  group('the sheet', () {
    tw('shows the fields the school describes, a live preview with sample names, and one button', (t) async {
      await setUpSchool(t);
      await open(t, const Make('students'));
      expect(find.text('Generate students'), findsOneWidget, reason: 'the title');
      expect(find.text('How many'), findsOneWidget);
      expect(find.text('Names'), findsOneWidget);
      expect(find.text('General 100%'), findsOneWidget);
      expect(find.text('Islamic 0%'), findsOneWidget);
      expect(find.text('Something new'), findsNothing);
      expect(t.widget<Text>(find.byKey(const Key('makeHeadline'))).data, '30 students: 15 girls, 15 boys');
      expect(find.textContaining('For example Amina Wanjiru'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Generate'), findsOneWidget);
      // a change updates the preview (after a short wait)
      await t.drag(find.byKey(const Key('slider_girls')), const Offset(60, 0));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      final girlsSaid = fake.bodies.last['options']['girls'] as int;
      expect(girlsSaid, greaterThan(50));
      expect(t.widget<Text>(find.byKey(const Key('makeHeadline'))).data, startsWith('30 students: '));
      expect(fake.bodies.last['context'], isEmpty);
      expect(fake.log.where((l) => l.startsWith('POST make/students/preview')).length, 2);
    });

    tw('sends the page’s context with the preview and the run', (t) async {
      await setUpSchool(t);
      await open(t, Make('students', context: {'stream': 'cc' * 12}));
      expect(fake.log, contains('GET make?stream=${'cc' * 12}'));
      expect(fake.bodies.last['context'], {'stream': 'cc' * 12});
    });

    tw('Generate shows progress, the sheet can be left, and a message says what was made with Undo', (t) async {
      await setUpSchool(t, server: FakeMake(stepDelay: const Duration(milliseconds: 200)));
      await open(t, const Make('students'));
      await t.tap(find.byKey(const Key('makeGo')));
      await t.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('makeProgress')), findsOneWidget);
      expect(find.text('Making students…'), findsOneWidget);
      expect(find.textContaining('Step 1 of 3'), findsOneWidget);
      expect(find.byKey(const Key('makeGo')), findsNothing);
      // leave it
      await t.tap(find.byKey(const Key('makeLeave')));
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('makeProgress')), findsNothing);
      expect(MakeService.of(schoolHex).running.value, isNull, reason: 'it finished by itself');
      expect(fake.have['students'], 30);
      expect(find.text('Made 30 students: 15 girls, 15 boys'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(fake.have['students'], 0, reason: 'taken back, in steps');
      expect(fake.log.where((l) => l.endsWith('/undo')).length, greaterThan(1), reason: 'in steps');
      expect(find.text('Taken back'), findsOneWidget);
    });

    tw('a lost answer repeats the very same call', (t) async {
      await setUpSchool(t);
      fake.dropAnswers = 2;
      await open(t, const Make('students'));
      await t.tap(find.byKey(const Key('makeGo')));
      await t.pumpAndSettle();
      final calls = [for (final b in fake.bodies) if (b['run'] != null) b];
      expect(fake.dropAnswers, 0, reason: 'two answers were lost');
      expect(calls.length, greaterThanOrEqualTo(3));
      expect({for (final b in calls) b['run']}.length, 1, reason: 'one run id, made by the app: 24 hex');
      expect(RegExp(r'^[0-9a-f]{24}$').hasMatch(calls.first['run'] as String), isTrue);
      expect(find.text('Made 30 students: 15 girls, 15 boys'), findsOneWidget);
      expect(fake.have['students'], 30, reason: 'nothing made twice');
    });

    tw('a refusal stops the run and says why, plainly', (t) async {
      await setUpSchool(t);
      await open(t, const Make('students'));
      fake.failNext = ApiError(403, 'forbidden', 'Only the owner of a Test school can do this.');
      await t.tap(find.byKey(const Key('makeGo')));
      await t.pumpAndSettle();
      expect(find.text('Only the owner of a Test school can do this.'), findsWidgets);
      expect(find.byKey(const Key('makeGo')), findsOneWidget, reason: 'the form stays, to try again');
    });

    tw('when something is missing the sheet says so instead of the form, and a button makes it first, then comes back', (t) async {
      await setUpSchool(t);
      await open(t, const Make('invoices'));
      expect(find.text('There are no fee structures yet. Make them first.'), findsOneWidget);
      expect(find.byKey(const Key('makeGo')), findsNothing, reason: 'no form');
      expect(find.text('Already paid'), findsNothing);
      await t.tap(find.byKey(const Key('first_structures')));
      await t.pumpAndSettle();
      expect(find.text('Generate fee structures'), findsWidgets);
      expect(find.text('Fee per term'), findsOneWidget);
      await t.tap(find.byKey(const Key('makeGo')));
      await t.pumpAndSettle();
      expect(fake.have['structures'], greaterThan(0));
      // back in the invoices sheet, now with its form
      expect(find.text('Generate invoices'), findsOneWidget);
      expect(find.text('Already paid'), findsOneWidget);
      expect(find.text('There are no fee structures yet. Make them first.'), findsNothing);
      await t.pump(const Duration(seconds: 10)); // the message about the structures covers the button until it goes
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('makeGo')));
      await t.tap(find.byKey(const Key('makeGo')));
      await t.pumpAndSettle();
      expect(fake.have['invoices'], greaterThan(0));
    });

    tw('students and classes before placing them: both are named', (t) async {
      await setUpSchool(t);
      await open(t, const Make('placements'));
      expect(find.text('There are no students to place.'), findsOneWidget);
      expect(find.text('There are no classes to place them in.'), findsOneWidget);
      expect(find.byKey(const Key('first_students')), findsOneWidget);
      // 'streams' is not a kind this school lists here: its message shows, with no button
      fake.kinds = ['students', 'placements'];
      MakeService.of(schoolHex).refresh();
      await t.pumpAndSettle();
    });

    tw('a missing thing the school cannot make has its message and no button', (t) async {
      await setUpSchool(t, server: FakeMake(kinds: ['placements', 'students']));
      await open(t, const Make('placements'));
      expect(find.text('There are no classes to place them in.'), findsOneWidget);
      expect(find.byKey(const Key('first_streams')), findsNothing);
      expect(find.byKey(const Key('first_students')), findsOneWidget);
    });

    tw('offline it says so, and loads when the connection comes back', (t) async {
      await setUpSchool(t, online: false);
      await open(t, const Make('students'));
      expect(find.textContaining('needs a connection'), findsOneWidget);
      expect(fake.log.where((l) => l.startsWith('GET make?')), isEmpty);
      s.sync.onlineNow.value = true;
      await t.pumpAndSettle();
      expect(find.text('How many'), findsOneWidget);
    });

    tw('a school that cannot be reached says so with Retry', (t) async {
      await setUpSchool(t);
      await MakeService.of(schoolHex).ensure();
      fake.failNext = ApiError(503, 'unavailable', 'The school cannot be reached right now.');
      await open(t, const Make('students'));
      expect(find.text('The school cannot be reached right now.'), findsOneWidget);
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(find.text('How many'), findsOneWidget);
    });

    tw('the desktop panel', (t) async {
      await setUpSchool(t);
      await open(t, const Make('students'), size: const Size(1280, 800));
      expect(find.byKey(const Key('makeGo')), findsOneWidget);
    });

    for (final (name, make, size, text) in [
      ('needs on a phone, large text', const Make('invoices'), const Size(390, 844), 2.0),
      ('the form on a phone, large text', const Make('students'), const Size(390, 844), 2.0),
      ('the form on a small phone, larger text', const Make('students'), const Size(320, 640), 1.5),
    ]) {
      tw('no overflow: $name', (t) async {
        await setUpSchool(t);
        await open(t, make, size: size, text: text);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('Generated', () {
    tw('lists what was made with Undo for each, says why when something depends on it, and Clear all takes everything back', (t) async {
      await setUpSchool(t);
      final svc = MakeService.of(schoolHex);
      for (final k in ['structures', 'invoices']) {
        await svc.run(Make(k), {'count': 6}, summary: '6 $k');
      }
      await pumpPage(t, s, GeneratedPage(service: svc));
      expect(find.text('Fee structures'), findsOneWidget);
      expect(find.text('Invoices'), findsOneWidget);
      Finder undoOf(String row) => find.descendant(of: find.ancestor(of: find.text(row), matching: find.byType(Item)), matching: find.text('Undo'));
      // the structures cannot go while invoices were made from them
      await t.tap(undoOf('Fee structures'));
      await t.pumpAndSettle();
      expect(find.text('Invoices were made from these fee structures. Take back the invoices first.'), findsWidgets);
      expect(find.text('Fee structures'), findsOneWidget, reason: 'still there');
      // invoices first
      await t.tap(undoOf('Invoices'));
      await t.pumpAndSettle();
      expect(fake.have['invoices'], 0);
      expect(find.text('Invoices'), findsNothing);
      // Clear all (asks first)
      await t.tap(find.byKey(const Key('clearAll')));
      await t.pumpAndSettle();
      await t.tap(find.text('Clear').last);
      await t.pumpAndSettle();
      expect(fake.have['structures'], 0);
      expect(find.text('Nothing generated yet'), findsOneWidget);
      expect(fake.log.where((l) => l == 'POST made/clear').length, greaterThan(1), reason: 'repeated until done');
    });

    tw('large text and the desktop', (t) async {
      await setUpSchool(t);
      final svc = MakeService.of(schoolHex);
      await svc.run(const Make('students'), {'count': 12});
      await pumpPage(t, s, GeneratedPage(service: svc), text: 2);
      expect(t.takeException(), isNull);
      await pumpPage(t, s, GeneratedPage(service: svc), size: const Size(1280, 800));
      expect(t.takeException(), isNull);
    });
  });

  group('MakeService', () {
    test('an older school (404) offers nothing; one that lists kinds offers exactly those; the list is kept for offline', () async {
      final kept = <String, String>{};
      var f = FakeMake(old: true);
      var svc = MakeService('aa', f.call, read: (k) => kept[k], write: (k, v) => kept[k] = v);
      await svc.ensure();
      expect(svc.unsupported, isTrue);
      expect(svc.offers('students'), isFalse);

      f = FakeMake(kinds: ['students', 'terms']);
      svc = MakeService('aa', f.call, read: (k) => kept[k], write: (k, v) => kept[k] = v);
      await svc.ensure();
      expect(svc.offers('students'), isTrue);
      expect(svc.offers('invoices'), isFalse);
      expect(svc.noun('students'), 'students');
      // a new service with no connection still knows what the school said last time
      final off = MakeService('aa', (m, p, [b]) async => throw StateError('no network'), read: (k) => kept[k], write: (k, v) => kept[k] = v);
      await off.ensure();
      expect(off.offers('students'), isTrue);
      expect(off.offers('invoices'), isFalse);
    });

    test('the contract’s calls: paths, the run id, the context', () async {
      final f = FakeMake();
      final svc = MakeService('aa', f.call, pause: Duration.zero);
      await svc.makers({'student': '11' * 12, 'term': ''});
      expect(f.log.last, 'GET make?student=${'11' * 12}', reason: 'empty context values are left out');
      await svc.preview(Make('students', context: {'stream': '22' * 12}), {'count': 5});
      expect(f.log.last, 'POST make/students/preview');
      expect(f.bodies.last, {'options': {'count': 5}, 'context': {'stream': '22' * 12}});
      final r = await svc.run(const Make('students'), {'count': 6});
      expect(r.done, isTrue);
      expect(r.made, 6);
      expect(f.log.where((l) => l == 'POST make/students').length, 3);
      expect((await svc.made()).single.made, 6);
      expect(await svc.undo(r.id), isNull);
      expect((await svc.made()), isEmpty);
    });

    test('Make: the same maker for another row', () {
      const m = Make('guardians');
      final w = m.within({'student': 'ab' * 12, 'stream': null, 'term': ''});
      expect(w.context, {'student': 'ab' * 12});
      expect(w, Make('guardians', context: {'student': 'ab' * 12}));
      expect(w.hashCode, Make('guardians', context: {'student': 'ab' * 12}).hashCode);
    });
  });
}

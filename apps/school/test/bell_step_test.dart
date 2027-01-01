// The first step of making a timetable: days and bell times, grade by grade (lib/timetable/bell_step.dart,
// bell_state.dart): a school from nothing, a short Friday, a class with its own times, going back, reorder, Copy,
// leaving half way, read only, offline, odd data, and a timetable made from what was set.
import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'dart:ui' show PointerDeviceKind;

import 'package:eduxal_core/eduxal_core.dart' show LucideIcons;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/academics.dart' show TermScope;
import 'package:eduxal_school/screens/children_data.dart' show Term;
import 'package:eduxal_school/testing/make.dart' show MakeService;
import 'package:eduxal_school/timetable/bell_plan.dart';
import 'package:eduxal_school/timetable/bell_store.dart';
import 'package:eduxal_school/timetable/generate_page.dart' show loadGenData;
import 'package:eduxal_school/timetable/setup_page.dart';
import 'package:eduxal_school/timetable/solver.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_core/eduxal_core.dart' show ExDialog;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/clash.dart';
import 'support/fake_make.dart';
import 'support/harness.dart';

/// A school with [grades] grades "Grade 1" …, one class each (Blue), and the classes of [more] (grade number -> names) instead.
Future<SchoolCtx> bellSchool({int grades = 9, Map<int, List<String>> more = const {}, bool owner = true, bool test = false}) async {
  final s = await memorySchool(owner: owner, test: test);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  var n = 0;
  for (var g = 1; g <= grades; g++) {
    insertRow(s.db, 'grades', {'id': idOf(10 + g), 'curriculum': idOf(1), 'name': 'Grade $g', 'position': g});
    for (final name in more[g] ?? const ['Blue']) {
      insertRow(s.db, 'streams', {'id': idOf(100 + n++), 'grade': idOf(10 + g), 'name': name, 'year': year, 'created': now, 'updated': now});
    }
  }
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 86400000 * 60});
  return s;
}

Finder get next => find.byTooltip(RegExp(r'^(Save and c|C)ontinue$'));
Finder get previous => find.byTooltip('Previous');

/// A slot's name in the list (not a button with the same word).
Finder inSlots(String name) => find.descendant(of: find.byKey(const ValueKey('bell-slots')), matching: find.text(name));

/// Scrolls to it, and taps it.
Future<void> tapOn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> add(WidgetTester t, String key, [int? minutes]) async {
  await tapOn(t, find.byKey(ValueKey(key)));
  if (minutes != null) await tapOn(t, find.byKey(ValueKey('length-$minutes')));
  await tapOn(t, find.byKey(const ValueKey('length-done')));
}

/// 08:00 Lesson 1, Lesson 2, Break, Lesson 3, Lunch, Lesson 4.
Future<void> makeDay(WidgetTester t) async {
  await add(t, 'bell-add-lesson', 40);
  await add(t, 'bell-add-lesson', 40);
  await add(t, 'bell-add-break', 10);
  await add(t, 'bell-add-lesson', 40);
  await add(t, 'bell-add-lunch', 40);
  await add(t, 'bell-add-lesson', 40);
}

Future<void> go(WidgetTester t) async {
  await t.ensureVisible(next);
  await t.pumpAndSettle();
  await t.tap(next);
  await t.pumpAndSettle();
}

Future<void> rest(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

int count(SchoolCtx s, String sql, [List<Object?> args = const []]) => s.db.count(sql, args);

/// The names of the actions waiting to be sent, in order.
List<String> sent(SchoolCtx s) => [
  for (final r in s.db.select('SELECT "values" FROM changes ORDER BY created, id')) RegExp(r'"resource":"(\w+)","name":"(\w+)"').firstMatch(r['values'] as String)!.let((m) => '${m.group(1)}.${m.group(2)}'),
];

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

BWeek storedWeek(SchoolCtx s, int stream) {
  final t = readBells(s.db);
  return t.weekOf(t.streams[hexOf(idOf(100 + stream))]!.schedule)!;
}

void main() {
  for (final (label, size, text) in [('phone', const Size(390, 844), 1.0), ('small phone, large text', const Size(320, 640), 2.0), ('wide', const Size(1280, 900), 1.0)]) {
    testWidgets('a school from nothing: nine grades, each Continue ($label)', (t) async {
      final s = await bellSchool();
      await pumpPage(t, s, const SetupPage(), size: size, text: text);
      expect(find.text('Grade 1 of 9'), findsOneWidget);
      expect(find.text('Step 1 of 6 · Days and bell times'), findsOneWidget);
      expect(find.text('No slots yet'), findsOneWidget);
      expect(find.byTooltip('Previous'), findsNothing, reason: 'nothing before the first grade');
      // without a lesson nothing is saved
      await go(t);
      expect(find.text('Add at least one lesson before you go on.'), findsWidgets);
      expect(find.text('Grade 1 of 9'), findsOneWidget);
      await t.pump(const Duration(seconds: 8));
      await t.pumpAndSettle();
      await makeDay(t);
      expect(find.text('Lesson 1'), findsOneWidget);
      expect(find.text('08:00 to 08:40'), findsOneWidget);
      expect(find.text('08:40 to 09:20'), findsOneWidget);
      expect(find.text('09:20 to 09:30'), findsOneWidget, reason: 'the break');
      expect(find.text('4 lessons · 08:00 to 11:30'), findsOneWidget);
      expect(t.takeException(), isNull);
      await go(t);
      // grade 1 is saved: a schedule, its periods in order, then the class
      expect(count(s, 'SELECT count(*) FROM schedules'), 1);
      expect(count(s, 'SELECT count(*) FROM periods'), 6);
      expect(sent(s).first, 'schedules.create');
      expect(sent(s).last, 'streams.schedule');
      expect(sent(s).sublist(1, 7), everyElement('periods.create'));
      expect(find.text('Grade 2 of 9'), findsOneWidget);
      expect(find.text('Copied from Grade 1. Press Save and continue if it is the same.'), findsOneWidget);
      expect(find.text('Lesson 4'), findsOneWidget, reason: 'the copy is already filled in');
      for (var g = 2; g <= 9; g++) {
        expect(find.text('Grade $g of 9'), findsOneWidget);
        await go(t);
      }
      expect(t.takeException(), isNull);
      expect(find.text('Step 2 of 6 · Who teaches what'), findsOneWidget);
      // every class follows the one schedule: only the class was set from grade 2 on
      expect(count(s, 'SELECT count(*) FROM schedules'), 1);
      expect(count(s, 'SELECT count(*) FROM periods'), 6);
      expect(count(s, 'SELECT count(*) FROM streams WHERE schedule IS NOT NULL'), 9);
      expect(sent(s).where((x) => x == 'streams.schedule').length, 9);
      expect(sent(s).where((x) => x == 'schedules.create').length, 1);
      await rest(t);
    });
  }

  for (final (label, size, text) in [('320 wide, text 2', const Size(320, 640), 2.0), ('390 wide', const Size(390, 844), 1.0), ('1280 wide', const Size(1280, 900), 1.0)]) {
    testWidgets('every part of the step fits, without exceptions or overflow ($label)', (t) async {
      final s = await bellSchool(grades: 3, more: {2: ['East', 'West']});
      await pumpPage(t, s, const SetupPage(), size: size, text: text);
      await makeDay(t);
      expect(t.takeException(), isNull, reason: 'the day');
      // a short Friday so that Copy has something to offer
      await tapOn(t, find.text('Fri'));
      await tapOn(t, inSlots('Lesson 4'));
      await tapOn(t, find.byKey(const ValueKey('slot-remove')));
      expect(t.takeException(), isNull, reason: 'a slot taken away');
      await tapOn(t, find.text('Mon'));
      await tapOn(t, find.byKey(const ValueKey('bell-copy')));
      expect(find.text('Copy a day to Monday'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'Copy');
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      // the wheels, the length sheet and the slot sheet
      await tapOn(t, find.byKey(const ValueKey('bell-starts')));
      expect(t.takeException(), isNull, reason: 'the wheels');
      await tapOn(t, find.byKey(const ValueKey('bell-add-break')));
      expect(t.takeException(), isNull, reason: 'the length sheet');
      await tapOn(t, find.byKey(const ValueKey('length-done')));
      await tapOn(t, inSlots('Lesson 1'));
      expect(t.takeException(), isNull, reason: 'the slot sheet');
      await tapOn(t, find.byKey(const ValueKey('slot-save')));
      // the grades and the classes
      await t.drag(find.byType(Scrollable).first, const Offset(0, 4000));
      await t.pumpAndSettle();
      await tapOn(t, find.byKey(const ValueKey('bell-heading')));
      expect(find.text('Go to a grade'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'the jump');
      await tapOn(t, find.text('Grade 2').last);
      await t.drag(find.byType(Scrollable).first, const Offset(0, 4000));
      await t.pumpAndSettle();
      await tapOn(t, find.text('2 West'));
      expect(t.takeException(), isNull, reason: 'the classes');
      await rest(t);
    });
  }

  testWidgets('who follows whom, and the grades can be jumped to', (t) async {
    final s = await bellSchool(grades: 6);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    for (var i = 0; i < 6; i++) {
      await go(t);
      if (i < 5) expect(find.text('Grade ${i + 2} of 6'), findsOneWidget);
    }
    // back into the setup at the first step
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, const SetupPage());
    expect(find.text('Grades 2 to 6 follow these times.'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('bell-heading')));
    await t.pumpAndSettle();
    expect(find.text('Go to a grade'), findsOneWidget);
    await t.tap(find.text('Grade 4'));
    await t.pumpAndSettle();
    expect(find.text('Grade 4 of 6'), findsOneWidget);
    expect(find.text('Follows Grade 1. Change it to give Grade 4 its own times.'), findsOneWidget);
    await rest(t);
  });

  testWidgets('a short Friday: its own day, saved as a stand-in', (t) async {
    final s = await bellSchool(grades: 2);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    await t.tap(find.text('Fri'));
    await t.pumpAndSettle();
    expect(find.text('Lesson 4'), findsOneWidget, reason: 'Friday was equal to Monday');
    // take the last lesson and the lunch off Friday
    await tapOn(t, inSlots('Lesson 4'));
    await tapOn(t, find.byKey(const ValueKey('slot-remove')));
    await tapOn(t, inSlots('Lunch'));
    await tapOn(t, find.byKey(const ValueKey('slot-remove')));
    expect(find.text('3 lessons · 08:00 to 10:10'), findsOneWidget);
    // Monday is still the long day
    await t.tap(find.text('Mon'));
    await t.pumpAndSettle();
    expect(find.text('4 lessons · 08:00 to 11:30'), findsOneWidget);
    await go(t);
    expect(count(s, 'SELECT count(*) FROM schedules'), 2);
    final v = s.db.first('SELECT days, base FROM schedules WHERE base IS NOT NULL')!;
    expect(v['days'], 16);
    expect(count(s, 'SELECT count(*) FROM periods'), 6 + 4);
    expect(sent(s).where((x) => x == 'schedules.create').length, 2);
    // the copy for grade 2 has the short Friday too
    expect(find.text('Grade 2 of 2'), findsOneWidget);
    await t.tap(find.text('Fri'));
    await t.pumpAndSettle();
    expect(find.text('3 lessons · 08:00 to 10:10'), findsOneWidget);
    expect(find.text('Lesson 4'), findsNothing);
    await go(t);
    expect(count(s, 'SELECT count(*) FROM schedules'), 2, reason: 'grade 2 shares the week');
    await rest(t);
  });

  testWidgets('one class has its own times; Reset puts it back', (t) async {
    final s = await bellSchool(grades: 3, more: {2: ['East', 'West']});
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    await go(t); // grade 2
    expect(find.text('Grade 2 of 3'), findsOneWidget);
    expect(find.text('All classes'), findsOneWidget);
    expect(find.text('2 East'), findsOneWidget);
    await tapOn(t, find.text('2 West'));
    expect(find.textContaining('Same as the other classes of Grade 2'), findsOneWidget);
    await add(t, 'bell-add-lesson', 60);
    expect(find.text('5 lessons · 08:00 to 12:30'), findsOneWidget);
    expect(find.byTooltip('Reset'), findsOneWidget);
    await tapOn(t, find.text('All classes'));
    expect(find.text('4 lessons · 08:00 to 11:30'), findsOneWidget, reason: 'the other class is not changed');
    await go(t);
    // 2 East follows the first grade's times, 2 West has its own, named after it
    expect(count(s, 'SELECT count(*) FROM schedules'), 2);
    expect(s.db.first("SELECT name FROM schedules WHERE name = '2 West'"), isNotNull);
    expect(find.text('Grade 3 of 3'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('bell-heading')));
    await t.pumpAndSettle();
    await t.tap(find.text('Grade 2').last);
    await t.pumpAndSettle();
    await tapOn(t, find.text('2 West'));
    expect(find.text('2 West has its own times. Reset puts it back to Grade 2\'s.'), findsOneWidget);
    await t.tap(find.byTooltip('Reset'));
    await t.pumpAndSettle();
    expect(find.text('4 lessons · 08:00 to 11:30'), findsOneWidget);
    await go(t);
    expect(count(s, 'SELECT count(*) FROM schedules'), 1, reason: 'the class\'s own schedule is gone, it follows its grade again');
    expect(count(s, 'SELECT count(*) FROM streams WHERE schedule IS NOT NULL'), 3, reason: 'grade 3 was not gone through');
    await rest(t);
  });

  testWidgets('going back and changing the first grade changes the grades that follow it', (t) async {
    final s = await bellSchool(grades: 4);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    for (var i = 0; i < 3; i++) {
      await go(t);
    }
    expect(find.text('Grade 4 of 4'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await t.tap(previous);
      await t.pumpAndSettle();
    }
    expect(find.text('Grade 1 of 4'), findsOneWidget);
    // start an hour later, on the wheels
    await t.tap(find.byKey(const ValueKey('bell-starts')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('Start-hour')));
    await t.drag(find.byKey(const ValueKey('Start-hour')), const Offset(0, -56), kind: PointerDeviceKind.touch);
    await t.pumpAndSettle();
    expect(find.text('09:00 to 09:40'), findsOneWidget);
    await go(t);
    expect(count(s, 'SELECT count(*) FROM schedules'), 1, reason: 'changed in place');
    expect(count(s, 'SELECT count(*) FROM periods WHERE starts >= 540'), 6);
    for (var i = 0; i < 3; i++) {
      expect(storedWeek(s, i).on(1).start, 540, reason: 'grade ${i + 1} follows');
    }
    expect(find.text('Grade 2 of 4'), findsOneWidget);
    expect(find.text('09:00 to 09:40'), findsOneWidget);
    await rest(t);
  });

  testWidgets('a slot: change its length, give it a name, drag it, remove it; every later time moves', (t) async {
    final s = await bellSchool(grades: 1);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    await tapOn(t, inSlots('Lesson 2'));
    await t.tap(find.byKey(const ValueKey('length-60')));
    await t.enterText(find.byKey(const ValueKey('slot-name')), 'Maths');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('slot-save')));
    await t.pumpAndSettle();
    expect(find.text('Maths'), findsOneWidget);
    expect(find.text('08:40 to 09:40'), findsOneWidget);
    expect(find.text('09:40 to 09:50'), findsOneWidget, reason: 'the break moved');
    expect(find.text('4 lessons · 08:00 to 11:50'), findsOneWidget);
    // any number of minutes from 5 to 240
    await tapOn(t, inSlots('Maths'));
    await t.enterText(find.byKey(const ValueKey('length-minutes')), '4');
    await t.pumpAndSettle();
    expect(find.text('A slot lasts from 5 to 240 minutes.'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const ValueKey('slot-save'))).onPressed, isNull);
    await t.enterText(find.byKey(const ValueKey('length-minutes')), '241');
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byKey(const ValueKey('slot-save'))).onPressed, isNull);
    await t.enterText(find.byKey(const ValueKey('length-minutes')), '5');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('slot-save')));
    await t.pumpAndSettle();
    expect(find.text('08:40 to 08:45'), findsOneWidget);
    await rest(t);
  });

  testWidgets('drag a slot to another place: the times and the app\'s names follow', (t) async {
    final s = await bellSchool(grades: 1);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    final handles = find.byIcon(LucideIcons.gripVertical);
    expect(handles, findsNWidgets(6));
    await t.ensureVisible(handles.at(4));
    await t.pumpAndSettle();
    final g = await t.startGesture(t.getCenter(handles.at(4)));
    await t.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, -16));
      await t.pump(const Duration(milliseconds: 30));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(inSlots('Lunch'), findsOneWidget);
    expect(find.text('08:00 to 08:40'), findsNWidgets(1));
    // the first row is now the lunch; the lessons after it are renumbered
    final rows = [
      for (final w in t.widgetList<Text>(find.descendant(of: find.byKey(const ValueKey('bell-slots')), matching: find.byType(Text))))
        if (RegExp(r'^(Lesson \d|Lunch|Break)$').hasMatch(w.data ?? '')) w.data,
    ];
    expect(rows, ['Lunch', 'Lesson 1', 'Lesson 2', 'Break', 'Lesson 3', 'Lesson 4']);
    expect(find.text('08:40 to 09:20'), findsOneWidget);
    expect(t.takeException(), isNull);
    await rest(t);
  });

  testWidgets('Copy: a day takes another day', (t) async {
    final s = await bellSchool(grades: 1);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    await t.tap(find.text('Fri'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('bell-copy')), findsNothing, reason: 'every day is the same: nothing to copy');
    await tapOn(t, inSlots('Lesson 4'));
    await tapOn(t, find.byKey(const ValueKey('slot-remove')));
    await t.tap(find.text('Wed'));
    await t.pumpAndSettle();
    await tapOn(t, inSlots('Lesson 4'));
    await tapOn(t, find.byKey(const ValueKey('slot-remove')));
    await tapOn(t, inSlots('Lunch'));
    await tapOn(t, find.byKey(const ValueKey('slot-remove')));
    expect(find.text('3 lessons · 08:00 to 10:10'), findsOneWidget);
    await t.tap(find.text('Thu'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('bell-copy')));
    await t.pumpAndSettle();
    expect(find.text('Copy a day to Thursday'), findsOneWidget);
    expect(find.text('Wednesday'), findsOneWidget);
    expect(find.text('Friday'), findsOneWidget);
    await t.tap(find.text('Wednesday'));
    await t.pumpAndSettle();
    expect(find.text('3 lessons · 08:00 to 10:10'), findsOneWidget);
    expect(inSlots('Lunch'), findsNothing);
    await rest(t);
  });

  testWidgets('leaving with changes asks: Stay, Don\'t save, Save; nothing is saved by leaving', (t) async {
    final s = await bellSchool(grades: 3);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    expect(find.byKey(const ValueKey('bell-save-bar')), findsOneWidget);
    expect(find.textContaining('Changed, not saved yet'), findsOneWidget);
    Future<void> toSecondStep() async {
      await t.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Who teaches what'));
      await t.pumpAndSettle();
    }

    Finder answer(String w) => find.descendant(of: find.byType(ExDialog), matching: find.text(w));
    // Stay
    await toSecondStep();
    expect(find.text('Keep your changes?'), findsOneWidget);
    await t.tap(answer('Stay'));
    await t.pumpAndSettle();
    expect(find.text('Step 1 of 6 · Days and bell times'), findsOneWidget);
    expect(count(s, 'SELECT count(*) FROM periods'), 0, reason: 'nothing saved by leaving');
    // Don't save
    await toSecondStep();
    await t.tap(answer("Don't save"));
    await t.pumpAndSettle();
    expect(find.text('Step 2 of 6 · Who teaches what'), findsOneWidget);
    expect(count(s, 'SELECT count(*) FROM periods'), 0);
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, const SetupPage());
    expect(find.textContaining('Changed, not saved yet'), findsNothing, reason: 'dropped on purpose');
    // Save
    await makeDay(t);
    await toSecondStep();
    await t.tap(answer('Save'));
    await t.pumpAndSettle();
    expect(find.text('Step 2 of 6 · Who teaches what'), findsOneWidget);
    expect(count(s, 'SELECT count(*) FROM periods'), 6);
    expect(count(s, 'SELECT count(*) FROM streams WHERE schedule IS NOT NULL'), 1, reason: 'only the grade that was changed');
    await rest(t);
  });

  testWidgets('Undo, Redo and Save on the bar; Save keeps the changes and stays', (t) async {
    final s = await bellSchool(grades: 3);
    await pumpPage(t, s, const SetupPage());
    expect(find.byKey(const ValueKey('bell-save-bar')), findsNothing, reason: 'nothing changed yet');
    await makeDay(t);
    expect(find.byTooltip('Undo'), findsOneWidget);
    // every change is a step: undo them all, the bar says nothing is changed, redo brings them back
    var guard = 0;
    while (t.widget<FilledButton>(find.descendant(of: find.byKey(const ValueKey('bell-save-bar')), matching: find.byType(FilledButton))).onPressed != null && guard++ < 40) {
      await tapOn(t, find.byTooltip('Undo'));
    }
    expect(find.text('Nothing to save.'), findsOneWidget);
    await tapOn(t, find.byTooltip('Redo'));
    expect(find.textContaining('Changed, not saved yet'), findsOneWidget);
    expect(count(s, 'SELECT count(*) FROM periods'), 0);
    await tapOn(t, find.descendant(of: find.byKey(const ValueKey('bell-save-bar')), matching: find.text('Save')));
    expect(find.text('Step 1 of 6 · Days and bell times'), findsOneWidget, reason: 'Save stays');
    expect(count(s, 'SELECT count(*) FROM streams WHERE schedule IS NOT NULL'), greaterThan(0));
    expect(find.textContaining('Changed, not saved yet'), findsNothing);
    await rest(t);
  });

  testWidgets('the app going to the background keeps the changes as a draft, never as saved times; they are there when the step opens again', (t) async {
    final s = await bellSchool(grades: 3);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(count(s, 'SELECT count(*) FROM periods'), 0, reason: 'not saved');
    expect(count(s, 'SELECT count(*) FROM changes'), 0, reason: 'nothing sent');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, const SetupPage());
    expect(find.textContaining('Changed, not saved yet'), findsOneWidget, reason: 'the draft came back');
    expect(count(s, 'SELECT count(*) FROM periods'), 0);
    // (the page opens scrolled to the times; the button is pressed as it stands)
    t.widget<FilledButton>(find.descendant(of: find.byKey(const ValueKey('bell-save-bar')), matching: find.byType(FilledButton))).onPressed!();
    await t.pumpAndSettle();
    expect(count(s, 'SELECT count(*) FROM periods'), 6, reason: 'Save keeps what came back');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, const SetupPage());
    expect(find.textContaining('Changed, not saved yet'), findsNothing, reason: 'the draft is gone once saved');
    await rest(t);
  });

  testWidgets('read only: others see the times and cannot change them', (t) async {
    final s = await bellSchool(grades: 2, owner: false);
    final t0 = BTables();
    expect(t0.streams, isEmpty);
    // a week stored by someone allowed
    final tables = readBells(s.db);
    final p = planBells(tables, [ClassWant(hexOf(idOf(100)), BWeek.same(BDay(480, [const BSlot(kLesson, 40), const BSlot(kLesson, 40)])), 'Grade 1')], teaching: 31, newId: () => hexOf(newId()));
    for (final a in p.actions) {
      switch (a) {
        case ScheduleCreate():
          insertRow(s.db, 'schedules', {'id': bytesOf(a.id), 'name': a.name});
        case PeriodCreate():
          insertRow(s.db, 'periods', {'id': bytesOf(a.id), 'schedule': bytesOf(a.schedule), 'name': a.name, 'starts': a.starts, 'ends': a.ends, 'kind': a.kind, 'position': a.position});
        case ClassSchedule():
          s.db.execute('UPDATE streams SET schedule = ? WHERE id = ?', [bytesOf(a.schedule), bytesOf(a.stream)]);
        default:
      }
    }
    await pumpPage(t, s, const SetupPage());
    expect(find.textContaining('You can look at the bell times here'), findsOneWidget);
    expect(find.text('Lesson 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('bell-add-lesson')), findsNothing);
    expect(find.byKey(const ValueKey('bell-copy')), findsNothing);
    await tapOn(t, inSlots('Lesson 2'));
    expect(find.byKey(const ValueKey('slot-save')), findsNothing);
    await go(t);
    expect(find.text('Grade 2 of 2'), findsOneWidget);
    await go(t);
    expect(find.text('Step 2 of 6 · Who teaches what'), findsOneWidget);
    expect(count(s, 'SELECT count(*) FROM changes'), 0);
    await rest(t);
  });

  testWidgets('offline: saved on the device, said once, nothing is lost', (t) async {
    final s = await bellSchool(grades: 2, owner: true);
    s.sync.onlineNow.value = false;
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    await go(t);
    expect(find.textContaining('saved on this device'), findsNothing, reason: 'said when the step is left, not on every Continue');
    await go(t);
    expect(find.text('Step 2 of 6 · Who teaches what'), findsOneWidget);
    expect(find.textContaining('saved on this device'), findsOneWidget);
    expect(count(s, 'SELECT count(*) FROM changes WHERE status = 0'), 9);
    expect(count(s, 'SELECT count(*) FROM periods'), 6);
    await t.pump(const Duration(seconds: 6));
    await rest(t);
  });

  testWidgets('one grade has times of its own: a schedule named after it, the others keep theirs', (t) async {
    final s = await bellSchool(grades: 3);
    await pumpPage(t, s, const SetupPage());
    await makeDay(t);
    await go(t);
    await go(t);
    expect(find.text('Grade 3 of 3'), findsOneWidget);
    await add(t, 'bell-add-lesson', 60);
    await go(t);
    expect(count(s, 'SELECT count(*) FROM schedules'), 2);
    expect(s.db.first("SELECT name FROM schedules WHERE name = 'Grade 3'"), isNotNull);
    expect(storedWeek(s, 0).on(1).lessons, 4);
    expect(storedWeek(s, 1).on(1).lessons, 4);
    expect(storedWeek(s, 2).on(1).lessons, 5);
    await rest(t);
  });

  group('Generate for bell times, in Test schools', () {
    for (final test in [true, false]) {
      testWidgets(test ? 'a Test school\'s owner can generate them' : 'another school has no Generate', (t) async {
        MakeService.reset();
        MakeService.use(MakeService(schoolHex, FakeMake(kinds: const ['bells']).call, pause: Duration.zero));
        final s = await bellSchool(grades: 2, test: test);
        await pumpPage(t, s, const SetupPage());
        await t.pumpAndSettle();
        expect(find.byTooltip('Generate'), test ? findsOneWidget : findsNothing);
        if (test) {
          await t.tap(find.byTooltip('Generate'));
          await t.pumpAndSettle();
          expect(find.textContaining('Generate'), findsWidgets);
          expect(t.takeException(), isNull);
        }
        await rest(t);
      });
    }
  });

  group('the review: the term, the draft and the published lessons', () {
    testWidgets('opened inside a term, the term is not asked again', (t) async {
      final s = await bellSchool(grades: 1);
      final term = Term(hexOf(idOf(30)), 'Term 1', 0, 1);
      await pumpPage(t, s, TermScope(term: term, child: const SetupPage(start: 5)));
      await t.scrollUntilVisible(find.text('Term 1'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Term 1'), findsOneWidget);
      expect(find.text('Term 1 timetable'), findsOneWidget);
      expect(find.text('Term'), findsOneWidget);
      expect(find.byTooltip('Create a term'), findsNothing);
      expect(find.text('Teaching days'), findsOneWidget);
      await rest(t);
    });

    testWidgets('opened on its own, the term is chosen here, with the draft\'s name and keeping the published lessons', (t) async {
      final s = await bellSchool(grades: 1);
      final year = DateTime.now().year;
      insertRow(s.db, 'terms', {'id': idOf(31), 'year': year, 'number': 2, 'name': 'Term 2', 'starts': DateTime.now().millisecondsSinceEpoch + 86400000 * 70, 'ends': DateTime.now().millisecondsSinceEpoch + 86400000 * 130});
      insertRow(s.db, 'timetables', {'id': idOf(80), 'term': idOf(30), 'name': 'Term 1 timetable', 'status': 1});
      await pumpPage(t, s, const SetupPage(start: 5));
      await t.scrollUntilVisible(find.text('Term 1'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Term 1'), findsOneWidget);
      expect(find.text('Term · tap to choose another'), findsOneWidget);
      await t.tap(find.text('Term 1'));
      await t.pumpAndSettle();
      await t.tap(find.text('Term 2'));
      await t.pumpAndSettle();
      expect(find.text('Term 2'), findsOneWidget);
      expect(find.text('Term 2 timetable'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Keep the published lessons'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Keep the published lessons'), findsOneWidget);
      expect(t.widget<ExSwitch>(find.byKey(const ValueKey('keep-published'))).value, isFalse);
      await t.tap(find.byKey(const ValueKey('keep-published')));
      await t.pumpAndSettle();
      expect(t.widget<ExSwitch>(find.byKey(const ValueKey('keep-published'))).value, isTrue);
      expect(t.takeException(), isNull);
      await rest(t);
    });
  });

  testWidgets('a school that already has odd bell times opens them as they are, then a timetable is made from them', (t) async {
    final s = await bellSchool(grades: 3, more: {2: ['East', 'West']});
    // one schedule with an assembly, a gap, a custom name and a short Friday; grade 3 has others
    void sch(int n, String name, {int? base, int? days}) => insertRow(s.db, 'schedules', {'id': idOf(n), 'name': name, if (base != null) 'base': idOf(base), if (days != null) 'days': days});
    void per(int id, int sc, String name, int kind, int a, int b, int pos) =>
        insertRow(s.db, 'periods', {'id': idOf(id), 'schedule': idOf(sc), 'name': name, 'starts': a, 'ends': b, 'kind': kind, 'position': pos});
    sch(70, 'Main');
    per(71, 70, 'Assembly', 3, 450, 470, 1);
    per(72, 70, 'Period 1', 0, 480, 520, 2);
    per(73, 70, 'Lesson 2', 0, 530, 570, 3); // a gap of ten minutes
    per(74, 70, 'Break', 1, 570, 590, 4);
    per(75, 70, 'Lesson 3', 0, 590, 630, 5);
    per(76, 70, 'Lesson 4', 0, 630, 670, 6);
    sch(80, 'Main · Friday', base: 70, days: 16);
    per(81, 80, 'Assembly', 3, 450, 470, 1);
    per(82, 80, 'Lesson 1', 0, 480, 520, 2);
    per(83, 80, 'Lesson 2', 0, 520, 560, 3);
    sch(90, 'Late');
    for (var i = 0; i < 4; i++) {
      per(91 + i, 90, 'Lesson ${i + 1}', 0, 540 + i * 40, 580 + i * 40, 1 + i);
    }
    s.db.execute('UPDATE streams SET schedule = ? WHERE grade IN (?, ?)', [idOf(70), idOf(11), idOf(12)]);
    s.db.execute('UPDATE streams SET schedule = ? WHERE name = ?', [idOf(90), 'West']);
    final before = dump2(s);
    await pumpPage(t, s, const SetupPage());
    expect(find.text('Grade 1 of 3'), findsOneWidget);
    expect(find.text('Assembly'), findsOneWidget);
    expect(find.text('Period 1'), findsOneWidget, reason: 'a custom name stays');
    expect(find.text('07:30 to 07:50'), findsOneWidget);
    expect(find.textContaining('08:50 to 09:30'), findsOneWidget);
    expect(find.textContaining('10 min after the one before'), findsNWidgets(2), reason: 'the gaps are kept: after the assembly, and in the middle');
    expect(find.text('4 lessons · 07:30 to 11:10'), findsOneWidget);
    await t.tap(find.text('Fri'));
    await t.pumpAndSettle();
    expect(find.text('2 lessons · 07:30 to 09:20'), findsOneWidget);
    // looking at the grades that have times and going on changes nothing
    await go(t);
    expect(find.text('Grade 2 of 3'), findsOneWidget);
    expect(find.text('Copied from Grade 1. Press Save and continue if it is the same.'), findsNothing, reason: 'it has times of its own');
    expect(find.text('2 West'), findsOneWidget);
    await go(t);
    expect(find.text('Grade 3 of 3'), findsOneWidget);
    expect(find.text('Copied from Grade 2. Press Save and continue if it is the same.'), findsOneWidget, reason: 'grade 3 had none');
    expect(dump2(s), before);
    expect(count(s, 'SELECT count(*) FROM changes'), 0);
    // Continue on the copy only gives its class the times
    await go(t);
    expect(sent(s), ['streams.schedule']);
    expect(s.db.first('SELECT schedule FROM streams WHERE grade = ?', [idOf(13)])!['schedule'], idOf(70));
    expect(count(s, 'SELECT count(*) FROM schedules'), 3);

    // make a timetable from it: one teacher takes every class, each class with its own times
    insertRow(s.db, 'users', {'id': idOf(5), 'name': 'Grace Achieng'});
    for (var g = 1; g <= 3; g++) {
      insertRow(s.db, 'subjects', {'id': idOf(60 + g), 'grade': idOf(10 + g), 'name': 'Mathematics', 'position': 1});
    }
    var k = 0;
    for (final r in s.db.select('SELECT id, grade FROM streams')) {
      insertRow(s.db, 'allocations', {'id': idOf(200 + k), 'stream': r['id'], 'subject': idOf(61 + k % 3), 'teacher': idOf(5), 'weekly': 8, 'doubles': 1});
      k++;
    }
    final data = loadGenData(s.db);
    expect(data.input.streams.length, 4);
    expect({for (final x in data.input.streams) x.periods.map((p) => p.starts).join(',')}.length, 2, reason: 'two different bell times: Main (with its short Friday) and Late');
    final r = solve(TtInput(streams: data.input.streams, allocations: data.input.allocations, days: data.input.days, budgetMs: 4000, restarts: 3));
    expect(r.placed, greaterThan(0));
    expectNoClash(data.input, r);
    await rest(t);
  });
}

String dump2(SchoolCtx s) => [
  for (final r in s.db.select('SELECT id, name, base, days FROM schedules ORDER BY id')) '${hexOf(r['id'])} ${r['name']} ${r['base'] == null ? '' : hexOf(r['base'])} ${r['days']}',
  for (final r in s.db.select('SELECT id, schedule, name, kind, starts, ends, position FROM periods ORDER BY id')) '${hexOf(r['id'])} ${hexOf(r['schedule'])} ${r['name']} ${r['kind']} ${r['starts']} ${r['ends']} ${r['position']}',
  for (final r in s.db.select('SELECT id, schedule FROM streams ORDER BY id')) '${hexOf(r['id'])} ${r['schedule'] == null ? '' : hexOf(r['schedule'])}',
].join('\n');

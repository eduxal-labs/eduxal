// Where bell times show once they are made in one step: the Timetable page's one row, what a new class starts with, and
// the grids of timetables that are built from the bell times the lessons sit in (a class whose times changed later).
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/children_data.dart' show Kid, weekOf;
import 'package:eduxal_school/screens/office_terms.dart' show TermsArea;
import 'package:eduxal_school/screens/school_timetable.dart' as published;
import 'package:eduxal_school/timetable/bell_plan.dart';
import 'package:eduxal_school/timetable/bell_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'bell_step_test.dart' show bellSchool;
import 'support/bells.dart';
import 'support/harness.dart';

BWeek morning(int start) => BWeek.same(BDay(start, [const BSlot(kLesson, 40), const BSlot(kLesson, 40), const BSlot(kBreak, 10), const BSlot(kLesson, 40), const BSlot(kLunch, 40), const BSlot(kLesson, 40)]));

/// A class with a published timetable whose lessons are in the old bell times, and bell times it follows now.
Future<(dynamic, String)> moved() async {
  final s = await bellSchool(grades: 1);
  final stream = hexOf(idOf(100));
  giveBells(s.db, {stream: morning(480)});
  final old = hexOf(s.db.value('SELECT schedule FROM streams WHERE id = ?', [idOf(100)]));
  insertRow(s.db, 'users', {'id': idOf(5), 'name': 'Grace Achieng'});
  insertRow(s.db, 'subjects', {'id': idOf(61), 'grade': idOf(11), 'name': 'Mathematics', 'position': 1});
  insertRow(s.db, 'allocations', {'id': idOf(70), 'stream': idOf(100), 'subject': idOf(61), 'teacher': idOf(5), 'weekly': 2, 'doubles': 0});
  insertRow(s.db, 'timetables', {'id': idOf(80), 'term': idOf(30), 'name': 'Term 1 timetable', 'status': 1});
  final first = s.db.first('SELECT id FROM periods WHERE schedule = ? AND position = 1', [bytesOf(old)])!['id'];
  insertRow(s.db, 'slots', {'id': idOf(81), 'timetable': idOf(80), 'day': DateTime.now().weekday > 5 ? 1 : DateTime.now().weekday, 'period': first, 'span': 1, 'week': 0, 'allocation': idOf(70)});
  // later the class gets other times (a break first, from 07:00), which cannot be made in the old periods: it follows new ones, and
  // the lessons stay where they are
  giveBells(s.db, {stream: BWeek.same(BDay(420, [const BSlot(kBreak, 10), const BSlot(kLesson, 40), const BSlot(kLesson, 40), const BSlot(kLunch, 40), const BSlot(kLesson, 40)]))});
  expect(hexOf(s.db.value('SELECT schedule FROM streams WHERE id = ?', [idOf(100)])), isNot(old));
  return (s, old);
}


void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('the Timetable page has one row for the bell times and no list of bell schedules ($label)', (t) async {
      final s = await bellSchool(grades: 2);
      giveBells(s.db, {hexOf(idOf(100)): morning(480)});
      await pumpPage(t, s, const TermsArea(), size: size);
      expect(find.text('Bell times'), findsOneWidget);
      expect(find.text('4 lessons, 08:00 to 11:30'), findsOneWidget);
      expect(find.text('Bell schedules'), findsNothing);
      expect(find.byTooltip('Add a bell schedule'), findsNothing);
      expect(find.text('Teaching days'), findsOneWidget);
      await t.tap(find.text('Bell times'));
      await t.pumpAndSettle();
      expect(find.text('Step 1 of 6 · Days and bell times'), findsOneWidget);
      expect(find.text('Grade 1 of 2'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }

  testWidgets('a school with no bell times says so on that row', (t) async {
    final s = await bellSchool(grades: 1);
    await pumpPage(t, s, const TermsArea());
    expect(find.text('Not set yet'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  test('a new class takes its grade\'s bell times, or the first grade\'s', () async {
    final s = await bellSchool(grades: 3, more: {2: ['East', 'West']});
    expect(bellsForNewClass(s.db, hexOf(idOf(11))), isNull, reason: 'nobody has any yet');
    giveBells(s.db, {hexOf(idOf(102)): morning(480)}); // Grade 2 East
    final g2 = hexOf(s.db.value('SELECT schedule FROM streams WHERE id = ?', [idOf(102)]));
    expect(bellsForNewClass(s.db, hexOf(idOf(12))), g2, reason: 'a class of the grade');
    expect(bellsForNewClass(s.db, hexOf(idOf(11))), g2, reason: 'the first class that has some');
    expect(bellsForNewClass(s.db, hexOf(idOf(13))), g2);
    giveBells(s.db, {hexOf(idOf(100)): morning(450)});
    final g1 = hexOf(s.db.value('SELECT schedule FROM streams WHERE id = ?', [idOf(100)]));
    expect(bellsForNewClass(s.db, hexOf(idOf(13))), g1, reason: 'the first grade\'s');
    expect(bellsForNewClass(s.db, hexOf(idOf(12))), g2);
  });

  testWidgets('the timetable of the office is drawn from the bell times its lessons sit in', (t) async {
    final (s, _) = await moved();
    // opened from the list of those who keep the timetables: the same page as everybody's
    await pumpPage(t, s, const TermsArea(), size: const Size(1280, 900));
    await t.tap(find.text('Term 1 timetable'));
    await t.pumpAndSettle();
    expect(find.byType(published.TimetablePage), findsOneWidget);
    expect(find.textContaining('8:00'), findsWidgets);
    expect(find.textContaining('7:00'), findsNothing);
    expect(find.text('Mathematics'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('the published timetable is drawn from the bell times its lessons sit in', (t) async {
    final (s, _) = await moved();
    await pumpPage(t, s, published.TimetablePage(id: hexOf(idOf(80)), stream: hexOf(idOf(100))), size: const Size(1280, 900));
    expect(find.textContaining('8:00'), findsWidgets);
    expect(find.textContaining('7:00'), findsNothing);
    expect(find.text('Mathematics'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  test('a child\'s week is drawn from the bell times the lessons sit in', () async {
    final (s, old) = await moved();
    final k = Kid('kid', 'Amina', 1, hexOf(idOf(100)), hexOf(idOf(11)), 'Grade 1', 'Blue', 'CBC', hexOf(s.db.value('SELECT schedule FROM streams WHERE id = ?', [idOf(100)])));
    final w = weekOf(s.db, k);
    expect(w.periods.first.starts, 480, reason: 'the old times, where the lesson is');
    expect(w.periods.map((p) => p.id), contains(hexOf(s.db.first('SELECT id FROM periods WHERE schedule = ? AND position = 1', [bytesOf(old)])!['id'])));
    expect(w.slots.single.starts, 480);
  });
}

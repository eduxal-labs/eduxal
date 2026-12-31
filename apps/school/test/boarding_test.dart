// Boarding: houses for Boys, Girls or Both (made with their cubes in one step), a house's cubes, a cube's own page with a + that adds
// several students at once (only those who can go there), and day scholars and boarders in the students' list.
import 'package:eduxal_core/eduxal_core.dart' show ExTextField;
import 'dart:convert';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, boarding: true, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

/// Two houses (boys, girls) and a mixed one with a cube of its own for girls; boarders with and without a bed, a day scholar.
dynamic withHouses(dynamic school) {
  final db = school.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'houses', {'id': idOf(300), 'name': 'Kilimanjaro', 'gender': 1, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(301), 'house': idOf(300), 'name': 'Cube A', 'capacity': 3, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(302), 'house': idOf(300), 'name': 'Cube B', 'capacity': 2, 'created': now});
  insertRow(db, 'houses', {'id': idOf(310), 'name': 'Victoria', 'gender': 2, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(311), 'house': idOf(310), 'name': 'Cube G', 'capacity': 2, 'created': now});
  insertRow(db, 'houses', {'id': idOf(320), 'name': 'Mara', 'gender': 0, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(321), 'house': idOf(320), 'name': 'Cube M', 'capacity': 4, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(322), 'house': idOf(320), 'name': 'Cube MG', 'capacity': 2, 'gender': 2, 'created': now});
  void kid(int n, String name, int gender, int? lodging) => insertRow(db, 'students', {'id': idOf(n), 'name': name, 'number': 50 + n - 330, 'gender': gender, 'status': 0, 'lodging': lodging, 'created': now, 'updated': now});
  kid(330, 'Ben Boarder', 0, 1);
  kid(331, 'Dan Day', 0, 0);
  kid(332, 'Gina Girl', 1, 1);
  kid(333, 'Sam Sleeper', 0, 1);
  kid(334, 'Carl Boarder', 0, 1);
  insertRow(db, 'beds', {'id': idOf(340), 'student': idOf(333), 'cube': idOf(301), 'term': idOf(42), 'joined': now, 'user': bytesOf(myHex)});
  db.touch({'houses', 'cubes', 'students', 'beds'});
  return school;
}

List<(String, String, List<int>)> pending(dynamic school) => [
  for (final r in school.db.select('SELECT "values" FROM changes WHERE status = 0'))
    (
      ((jsonDecode(r['values'] as String)) as Map)['resource'] as String,
      ((jsonDecode(r['values'] as String)) as Map)['name'] as String,
      base64.decode(((jsonDecode(r['values'] as String)) as Map)['args'] as String),
    ),
];

Future<void> openBoarding(WidgetTester t, dynamic school, {Size size = const Size(1280, 800)}) async {
  await pumpShell(t, school.id, size: size);
  School.of(t.element(find.byType(Scaffold).first)).openSection('boarding');
  await settle(t);
}

void main() {
  setUp(FilterState.forgetAll);
  phones();
  bulk();
  shellTest('the list of houses says for whom, how many cubes, beds taken, and Free, Partial and Full cubes', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    expect(find.text('Kilimanjaro'), findsOneWidget);
    expect(find.text('Boys'), findsWidgets);
    expect(find.text('Girls'), findsWidgets);
    expect(find.text('Both'), findsWidgets);
    expect(find.text('2 cubes · 1 of 5 beds'), findsOneWidget);
    // Kilimanjaro: one cube partial (1 of 3), one free
    expect(find.text('Free 1'), findsWidgets);
    expect(find.text('Partial 1'), findsWidgets);
    expect(find.text('Full 0'), findsWidgets);
    await snap(t, 'boarding-houses-wide');
    expect(t.takeException(), isNull);
  });

  shellTest('a new house asks Boys, Girls or Both and makes its cubes in one action; Both asks again for each cube', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.byTooltip('Add a house'));
    await settle(t);
    for (final w in ['Boys', 'Girls', 'Both']) {
      expect(find.text(w), findsWidgets);
    }
    await t.enterText(find.widgetWithText(ExTextField, '').first, 'Serengeti');
    await t.tap(find.text('Both').last);
    await t.pump();
    final fields = find.byType(TextField);
    // Cubes count (second field) and beds (third)
    await t.enterText(fields.at(1), '3');
    await t.pump();
    await t.enterText(fields.at(2), '6');
    await t.pump();
    expect(find.text('Cube 1'), findsOneWidget);
    expect(find.text('Cube 3'), findsOneWidget);
    await t.tap(find.text('Add house'));
    await settle(t);
    final p = pending(school);
    expect(p.length, 1, reason: 'the house and its cubes are ONE action');
    expect(p.single.$1, 'houses');
    final a = HousesAdd.fromBuffer(p.single.$3);
    expect(a.name, 'Serengeti');
    expect(a.gender.toInt(), 0);
    expect(a.cubes.map((c) => c.name), ['Cube 1', 'Cube 2', 'Cube 3']);
    expect(a.cubes.every((c) => c.capacity.toInt() == 6 && c.hasGender()), isTrue);
    expect(school.db.count('SELECT count(*) FROM cubes WHERE house = ?', [a.id]), 3);
    expect(t.takeException(), isNull);
  });

  shellTest('a house opens its cubes: for whom, sleepers of capacity with a bar, and the state', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Kilimanjaro'));
    await settle(t);
    expect(find.text('Cube A'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('Partial'), findsWidgets);
    expect(find.text('Free'), findsWidgets);
    // a house for boys needs no For on each cube
    expect(t.takeException(), isNull);
  });

  shellTest('a cube page: sleepers with their names, and + opens a sheet of students who can go there, several at once', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Kilimanjaro'));
    await settle(t);
    await t.tap(find.text('Cube A'));
    await settle(t);
    expect(find.text('Sam Sleeper'), findsOneWidget);
    await t.tap(find.byTooltip('Add students'));
    await settle(t);
    // boys who are boarders without a place: not the girl, not the day scholar, not the one who sleeps already
    expect(find.text('Ben Boarder'), findsOneWidget);
    expect(find.text('Carl Boarder'), findsOneWidget);
    expect(find.text('Gina Girl'), findsNothing);
    expect(find.text('Dan Day'), findsNothing);
    expect(find.text('Sam Sleeper'), findsOneWidget, reason: 'only on the cube page behind');
    expect(find.text('0 of 2 beds'), findsOneWidget);
    await snap(t, 'boarding-add-wide');
    await t.tap(find.text('Ben Boarder'));
    await t.pump();
    await t.tap(find.text('Carl Boarder'));
    await t.pump();
    expect(find.text('2 of 2 beds'), findsOneWidget);
    await t.tap(find.text('Add 2'));
    await settle(t);
    final p = pending(school);
    expect(p.length, 1, reason: 'both students in ONE action');
    expect(p.single.$1, 'beds');
    expect(p.single.$2, 'fill');
    final f = BedsFill.fromBuffer(p.single.$3);
    expect(f.students.length, 2);
    expect(f.move, isFalse);
    // the beds shown at once are the very rows the school will make: its answer replaces them, nobody is counted twice
    for (final x in f.students) {
      expect(school.db.count('SELECT count(*) FROM beds WHERE id = ? AND student = ? AND "left" IS NULL', [x.id, x.student]), 1);
    }
    expect(school.db.count('SELECT count(*) FROM beds WHERE cube = ? AND "left" IS NULL', [idOf(301)]), 3);
    expect(t.takeException(), isNull);
  });

  shellTest('only the beds that are free can be chosen, and a girls\' cube lists girls only', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Victoria'));
    await settle(t);
    await t.tap(find.text('Cube G'));
    await settle(t);
    await t.tap(find.byTooltip('Add students'));
    await settle(t);
    expect(find.text('Gina Girl'), findsOneWidget);
    expect(find.text('Ben Boarder'), findsNothing);
    expect(find.text('0 of 2 beds'), findsOneWidget);
  });

  shellTest('Move here lists those who sleep elsewhere and moves them with the same action', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Kilimanjaro'));
    await settle(t);
    await t.tap(find.text('Cube B'));
    await settle(t);
    await t.tap(find.byTooltip('Add students'));
    await settle(t);
    await t.tap(find.text('Move here'));
    await settle(t);
    expect(find.text('Sam Sleeper'), findsOneWidget);
    expect(find.textContaining('now in Kilimanjaro · Cube A'), findsOneWidget);
    expect(find.text('Ben Boarder'), findsNothing);
    await t.tap(find.text('Sam Sleeper'));
    await t.pump();
    await t.tap(find.text('Add 1'));
    await settle(t);
    final f = BedsFill.fromBuffer(pending(school).single.$3);
    expect(f.move, isTrue);
    expect(school.db.count('SELECT count(*) FROM beds WHERE id = ? AND "left" IS NULL', [f.students.single.id]), 1, reason: 'the same row the school will make');
    expect(school.db.count('SELECT count(*) FROM beds WHERE cube = ? AND "left" IS NULL', [idOf(302)]), 1);
    expect(school.db.count('SELECT count(*) FROM beds WHERE cube = ? AND "left" IS NULL', [idOf(301)]), 0);
  });

  shellTest('a house cannot become for girls while boys sleep there, and the sheet says why', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Kilimanjaro'));
    await settle(t);
    await t.tap(find.byTooltip('Edit the house'));
    await settle(t);
    await t.tap(find.text('Girls').last);
    await t.pump();
    expect(find.text('Students of the other sex sleep in Cube A now. Move them first.'), findsOneWidget);
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);
  });

  shellTest('a cube of a mixed house asks who it is for; of a boys\' house it does not', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Mara'));
    await settle(t);
    expect(find.text('Cube MG'), findsOneWidget);
    expect(find.text('Girls'), findsWidgets);
    await t.tap(find.byTooltip('Add a cube'));
    await settle(t);
    expect(find.text('Add cube'), findsOneWidget);
    await t.tap(find.text('Boys').last);
    await t.pump();
    await t.tap(find.text('Add cube'));
    await settle(t);
    final c = CubesAdd.fromBuffer(pending(school).single.$3);
    expect(c.gender.toInt(), 1);
  });

  shellTest('a student of a school with boarding is a Day scholar or a Boarder, and the list can be filtered by it', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await pumpShell(t, school.id, size: const Size(1280, 800));
    School.of(t.element(find.byType(Scaffold).first)).openSection('people');
    await settle(t);
    await t.tap(find.text('Students').first);
    await settle(t);
    await snap(t, 'students-wide');
    expect(find.text('Boarder'), findsWidgets);
    expect(find.text('Day'), findsWidgets);
    expect(find.text('Boarder · no bed'), findsWidgets);
    await t.tap(find.byTooltip('Filter'));
    await settle(t);
    await t.tap(find.text('Day or boarding'));
    await settle(t);
    await t.tap(find.text('Day scholars').last);
    await settle(t);
    expect(find.text('Dan Day'), findsOneWidget);
    expect(find.text('Ben Boarder'), findsNothing);
    expect(t.takeException(), isNull);
  });


  shellTest('the count of boarders with no bed opens the students already filtered to them', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    expect(find.text('Boarders with no bed'), findsWidgets);
    await t.tap(find.text('Boarders with no bed').first);
    await settle(t);
    expect(find.text('Ben Boarder'), findsOneWidget);
    expect(find.text('Carl Boarder'), findsOneWidget);
    expect(find.text('Gina Girl'), findsOneWidget);
    expect(find.text('Sam Sleeper'), findsNothing, reason: 'has a bed');
    expect(find.text('Dan Day'), findsNothing);
    expect(find.text('Day or boarding: Boarders'), findsOneWidget);
    expect(find.text('Bed: Boarders with no bed'), findsOneWidget);
  });

  shellTest('changing several students to day scholars is ONE action, and asks before freeing beds', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await pumpShell(t, school.id, size: const Size(1280, 800));
    School.of(t.element(find.byType(Scaffold).first)).openSection('people');
    await settle(t);
    await t.tap(find.text('Students').first);
    await settle(t);
    await t.longPress(find.text('Ben Boarder'));
    await t.pump();
    await t.tap(find.text('Sam Sleeper'));
    await t.pump();
    expect(find.text('2 selected'), findsOneWidget);
    await t.tap(find.byTooltip('Day or boarding'));
    await settle(t);
    await t.tap(find.text('Day scholars').last);
    await settle(t);
    expect(find.text('Free 1 bed?'), findsOneWidget);
    expect(find.textContaining('Sam Sleeper will no longer sleep in their cube'), findsOneWidget);
    await t.tap(find.text('Free the beds'));
    await settle(t);
    final p = pending(school);
    expect(p.length, 1, reason: 'both in one action');
    expect(p.single.$2, 'lodging');
    final a = StudentsLodging.fromBuffer(p.single.$3);
    expect(a.students.length, 2);
    expect(a.lodging.toInt(), 0);
    expect(a.free, isTrue);
    expect(school.db.count('SELECT count(*) FROM beds WHERE student = ? AND "left" IS NULL', [idOf(333)]), 0, reason: 'the bed is free on this device at once');
    expect(school.db.value('SELECT lodging FROM students WHERE id = ?', [idOf(330)]), 0);
    expect(find.text('2 selected'), findsNothing);
  });

  shellTest('in a school without boarding nothing of day or boarding shows', (t) async {
    final school = schoolOf(const Who('owner', owner: true, me: {'staff'}, dests: []), full: true);
    await pumpShell(t, school.id, size: const Size(1280, 800));
    School.of(t.element(find.byType(Scaffold).first)).openSection('people');
    await settle(t);
    await t.tap(find.text('Students').first);
    await settle(t);
    expect(find.text('Boarder'), findsNothing);
    expect(find.text('Day'), findsNothing);
    await t.tap(find.byTooltip('Filter'));
    await settle(t);
    expect(find.text('Day or boarding'), findsNothing);
  });
}

/// Several sleepers moved from a cube's page, and several houses changed at once.
void bulk() {
  shellTest('sleepers moved together to another cube: the rows shown are the rows the school makes', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.tap(find.text('Kilimanjaro'));
    await settle(t);
    await t.tap(find.text('Cube A'));
    await settle(t);
    await t.longPress(find.text('Sam Sleeper'));
    await settle(t);
    await t.tap(find.byTooltip('Move to another cube'));
    await settle(t);
    await t.tap(find.text('Kilimanjaro · Cube B'));
    await settle(t);
    final f = BedsFill.fromBuffer(pending(school).single.$3);
    expect(school.db.count('SELECT count(*) FROM beds WHERE id = ? AND cube = ? AND "left" IS NULL', [f.students.single.id, idOf(302)]), 1);
    expect(school.db.count('SELECT count(*) FROM beds WHERE student = ? AND "left" IS NULL', [idOf(333)]), 1);
    expect(t.takeException(), isNull);
  });

  shellTest('houses changed together: the report counts only those that changed, and closing the question changes and says nothing', (t) async {
    final school = withHouses(schoolOf(owner, full: true));
    await openBoarding(t, school);
    await t.longPress(find.text('Kilimanjaro'));
    await settle(t);
    await t.tap(find.text('Mara'));
    await settle(t);
    await t.tap(find.byTooltip('Who it is for'));
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(pending(school), isEmpty);
    expect(find.textContaining('cancelled'), findsNothing);
    expect(find.text('2 selected'), findsOneWidget, reason: 'the rows stay selected');
    await t.tap(find.byTooltip('Who it is for'));
    await settle(t);
    // boys sleep in Kilimanjaro, so it stays; Mara is empty
    await t.tap(find.text('Girls').last);
    await settle(t);
    expect(pending(school).length, 1);
    expect(find.textContaining('1 changed, 1 not: Students of the other sex'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
  });
}

/// The same pages on a phone and at large text: nothing overflows.
void phones() {
  for (final (label, size, text) in [('phone', const Size(390, 844), 1.0), ('narrow', const Size(320, 640), 1.0), ('large text', const Size(390, 844), 2.0), ('narrow, large text', const Size(320, 640), 2.0)]) {
    shellTest('a new house for both with cubes on a $label: every cube has room for its name and the three choices', (t) async {
      final school = withHouses(schoolOf(owner, full: true));
      await pumpShell(t, school.id, size: size, text: text);
      School.of(t.element(find.byType(Scaffold).first)).openSection('boarding');
      await settle(t);
      await t.tap(find.byTooltip('Add a house'));
      await settle(t);
      await t.tap(find.text('Both').last);
      await settle(t);
      await t.enterText(find.widgetWithText(ExTextField, '0'), '2');
      await settle(t);
      await t.ensureVisible(find.widgetWithText(ExTextField, 'Cube 2'));
      await settle(t);
      await snap(t, 'boarding-newhouse-$label');
      expect(t.getSize(find.widgetWithText(ExTextField, 'Cube 2')).width, greaterThan(110));
      expect(t.takeException(), isNull);
    });
    shellTest('boarding on a $label: houses, cubes, a cube and the add sheet fit', (t) async {
      final school = withHouses(schoolOf(owner, full: true));
      await pumpShell(t, school.id, size: size, text: text);
      School.of(t.element(find.byType(Scaffold).first)).openSection('boarding');
      await settle(t);
      await snap(t, 'boarding-houses-$label');
      await t.tap(find.text('Kilimanjaro'));
      await settle(t);
      await snap(t, 'boarding-cubes-$label');
      await t.tap(find.text('Cube A'));
      await settle(t);
      await snap(t, 'boarding-cube-$label');
      await t.tap(find.byTooltip('Add students'));
      await settle(t);
      await snap(t, 'boarding-add-$label');
      expect(t.takeException(), isNull);
    });
  }
}

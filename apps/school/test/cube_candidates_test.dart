// "Add students" on a cube's page reads every boarder (searched and paged in SQL), never only the first 400 by name.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/boarding_data.dart';
import 'package:eduxal_school/screens/boarding_house.dart' show addToCube;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, boarding: true, dests: [], people: [], admin: [], finance: [], academics: []);

/// 900 boarders by name: the first 500 already sleep in a big cube of another house, the last 400 have no place. A cube with 5 beds is free.
dynamic nine(dynamic school) {
  final db = school.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'houses', {'id': idOf(300), 'name': 'Mara', 'gender': 0, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(301), 'house': idOf(300), 'name': 'Big', 'capacity': 1000, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(302), 'house': idOf(300), 'name': 'Small', 'capacity': 5, 'created': now});
  db.execute('BEGIN');
  for (var i = 0; i < 900; i++) {
    final id = [0, 0, 0, 0, 0, 0, 0, 0, 0, 1 + (i >> 8), i & 255, 7];
    final girl = i % 2;
    insertRow(db, 'students', {'id': id, 'name': 'Boarder ${i.toString().padLeft(3, '0')}', 'number': 1000 + i, 'gender': girl, 'status': 0, 'lodging': 1, 'created': now, 'updated': now});
    if (i < 500) insertRow(db, 'beds', {'id': [0, 0, 0, 0, 0, 0, 0, 0, 0, 20 + (i >> 8), i & 255, 9], 'student': id, 'cube': idOf(301), 'term': idOf(42), 'joined': now, 'user': bytesOf(myHex)});
  }
  db.execute('COMMIT');
  db.touch({'houses', 'cubes', 'students', 'beds'});
  return school;
}

void main() {
  shellTest('900 boarders: those without a place are found though they come after the first 400 by name', (t) async {
    final school = nine(schoolOf(owner, full: true));
    final cube = cubesOf(school.db, cube: hexOf(idOf(302))).single;
    final free = candidatesFor(school.db, cube, moving: false, limit: 1000);
    expect(free, hasLength(400), reason: 'every boarder without a place, not the first 400 by name (all of whom have one)');
    expect(candidateCount(school.db, cube, moving: false), 400);
    expect(free.first.name, 'Boarder 500');
    expect(candidatesFor(school.db, cube, moving: false, limit: 100, offset: 100).first.name, 'Boarder 600', reason: 'paged');
    expect(candidatesFor(school.db, cube, moving: false, q: 'Boarder 899').map((c) => c.name), ['Boarder 899'], reason: 'search reaches the last of them');
    expect(candidatesFor(school.db, cube, moving: false, q: '1899').map((c) => c.name), ['Boarder 899'], reason: 'and finds by admission number');
    expect(candidateCount(school.db, cube, moving: true), 500, reason: 'Move here: all who sleep elsewhere');
  });

  shellTest('a cube for girls is offered girls only, and Move here leaves out those who sleep in it already', (t) async {
    final school = nine(schoolOf(owner, full: true));
    final db = school.db;
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(db, 'houses', {'id': idOf(310), 'name': 'Victoria', 'gender': 2, 'created': now});
    insertRow(db, 'cubes', {'id': idOf(311), 'house': idOf(310), 'name': 'Cube G', 'capacity': 4, 'created': now});
    db.touch({'houses', 'cubes'});
    final cube = cubesOf(db, cube: hexOf(idOf(311))).single;
    final free = candidatesFor(db, cube, moving: false, limit: 1000);
    expect(free, hasLength(200), reason: 'the girls without a place');
    final big = cubesOf(db, cube: hexOf(idOf(301))).single;
    expect(candidateCount(db, big, moving: true), 0, reason: 'the 500 sleep here already, the 400 sleep nowhere: nobody is moved from elsewhere');
    expect(candidateCount(db, cube, moving: true), 250, reason: 'girls who sleep in another cube');
  });

  shellTest('the sheet shows a page of them with Show more, and does not say everyone has a place', (t) async {
    final school = nine(schoolOf(owner, full: true));
    final db = school.db;
    final now = DateTime.now().millisecondsSinceEpoch;
    insertRow(db, 'terms', {'id': idOf(42), 'year': DateTime.now().year, 'number': 1, 'name': 'Term 1', 'starts': now - 100000, 'ends': now + 86400000 * 60, 'created': now});
    db.touch({'terms'});
    await pumpShell(t, school.id, size: const Size(390, 2400));
    final ctx = t.element(find.byType(Scaffold).first);
    // ignore: unawaited_futures
    addToCube(ctx, hexOf(idOf(302)));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.textContaining('has a place already'), findsNothing);
    expect(find.text('Boarder 500'), findsOneWidget);
    expect(find.textContaining('Show more'), findsOneWidget);
    expect(find.textContaining('300 left'), findsOneWidget);
    expect(find.text('Boarder 899'), findsNothing, reason: 'a page at a time');
  });
}

// A class or grade the school deleted (closed) must not stay on anyone's list of classes, and the Grades list must not show it.
// The school keeps closed classes for its records (students' marks, attendance, fees), so the lists have to leave them out.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/screens/classes.dart';
import 'package:eduxal_school/screens/grades.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';

const me = '0a0a0a0a0a0a0a0a0a0a0a0a';
Uint8List id(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n : 0]);
final now = DateTime.now().millisecondsSinceEpoch;
final year = DateTime.now().year;

void ins(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? id(0) : t.contains('TEXT') ? '' : 0;
    }
  }
  db.execute('INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

/// A school where the user teaches in four classes: 7 Blue (open), 8 Red (deleted), 9 Green (open, in a grade with a deleted class too)
/// and 9 Gold (deleted).
Future<SchoolCtx> school() async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('deleted');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  ins(db, 'users', {'id': bytesOf(me), 'name': 'Tom Teacher', 'phone': '+254700000001'});
  ins(db, 'curriculums', {'id': id(1), 'name': 'CBC'});
  for (final g in [(10, 'Grade 7', 7), (11, 'Grade 8', 8), (12, 'Grade 9', 9)]) {
    ins(db, 'grades', {'id': id(g.$1), 'curriculum': id(1), 'name': g.$2, 'position': g.$3});
  }
  ins(db, 'terms', {'id': id(2), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 30 * 86400000, 'ends': now + 60 * 86400000, 'created': now});
  for (final s in [(20, 10, 'Blue', null), (21, 11, 'Red', now), (22, 12, 'Green', null), (23, 12, 'Gold', now)]) {
    ins(db, 'streams', {'id': id(s.$1), 'grade': id(s.$2), 'name': s.$3, 'year': year, 'created': now, 'updated': now, 'closed': s.$4});
    ins(db, 'subjects', {'id': id(s.$1 + 10), 'grade': id(s.$2), 'name': 'Mathematics', 'position': 1});
    ins(db, 'allocations', {'id': id(s.$1 + 20), 'stream': id(s.$1), 'subject': id(s.$1 + 10), 'teacher': bytesOf(me), 'weekly': 4, 'doubles': 0});
  }
  final access = Access.compute(db, me, cat, {'owner': false, 'can': <Object>[]});
  db.touch({'users', 'curriculums', 'grades', 'terms', 'streams', 'subjects', 'allocations'});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

Future<void> show(WidgetTester t, SchoolCtx s, Widget page) async {
  t.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(School(ctx: s, child: MaterialApp(debugShowCheckedModeBanner: false, home: page)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Classes lists only the classes that are not deleted', (t) async {
    final s = await school();
    expect(s.access.streams, {hexOf(id(20)), hexOf(id(22))});
    await show(t, s, const ClassesScreen());
    expect(find.text('7 Blue'), findsOneWidget);
    expect(find.text('9 Green'), findsOneWidget);
    expect(find.text('8 Red'), findsNothing);
    expect(find.text('9 Gold'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a teacher whose only classes were deleted has no Classes at all', (t) async {
    final s = await school();
    s.db.execute('UPDATE streams SET closed = ?', [now]);
    final access = Access.compute(s.db, me, Catalogue.current!, {'owner': false, 'can': <Object>[]});
    expect(access.hasClasses, isFalse);
    expect(access.liveTeaching, isEmpty);
  });

  testWidgets('Grades lists a grade only while it has a class that is not deleted', (t) async {
    final s = await school();
    await show(t, s, const GradesArea());
    expect(find.text('Grade 7'), findsOneWidget);
    expect(find.text('Grade 9'), findsOneWidget);
    expect(find.textContaining('Green'), findsOneWidget);
    expect(find.textContaining('Gold'), findsNothing);
    expect(find.text('Grade 8'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}

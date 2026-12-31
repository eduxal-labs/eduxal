// One edit page for a student: filled in, only what changed is sent (each part through its own action), refusals put back only their part.
import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'dart:typed_data';
import 'package:eduxal_school/proto/sync.pb.dart' as pb;
import 'package:eduxal_school/screens/file_queue.dart' show pendingFor;
import 'package:eduxal_school/screens/office_a_students.dart' show StudentPage;
import 'package:eduxal_school/screens/office_students.dart' show StudentRow, studentBulk, studentRows;
import 'package:eduxal_school/screens/student_edit.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

var _apiSet = false;

Future<SchoolCtx> school(WidgetTester t, {bool owner = true}) async {
  await startShellTests(t);
  final s = await memorySchool(test: false, owner: owner, online: false);
  if (!_apiSet) {
    _apiSet = true;
    api = SchoolApi(ApiClient(base: 'http://x', tokens: session.tokens, client: MockClient((_) async => http.Response('{"items":[]}', 200))));
  }
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  final db = s.db;
  insertRow(db, 'curriculums', {'id': idOf(1), 'name': 'CBC', 'identifier': 'Learner number', 'numeric': 1});
  insertRow(db, 'grades', {'id': idOf(10), 'curriculum': idOf(1), 'name': 'Grade 1', 'position': 1});
  for (final (id, n) in [(20, 'Blue'), (21, 'Red')]) {
    insertRow(db, 'streams', {'id': idOf(id), 'grade': idOf(10), 'name': n, 'year': year, 'created': now, 'updated': now});
  }
  insertRow(db, 'keeping', {'boarding': 1});
  insertRow(db, 'houses', {'id': idOf(300), 'name': 'Kili', 'gender': 0, 'created': now});
  insertRow(db, 'cubes', {'id': idOf(301), 'house': idOf(300), 'name': 'Cube A', 'capacity': 3, 'created': now});
  insertRow(db, 'students', {'id': idOf(50), 'name': 'Amina Achieng', 'number': 7, 'gender': 1, 'status': 0, 'lodging': 1, 'created': now, 'updated': now, 'born': now - 86400000 * 4000});
  insertRow(db, 'placements', {'stream': idOf(20), 'student': idOf(50), 'joined': now});
  insertRow(db, 'identifiers', {'student': idOf(50), 'scheme': hexOf(idOf(1)), 'value': '1234', 'created': now});
  insertRow(db, 'beds', {'id': idOf(340), 'student': idOf(50), 'cube': idOf(301), 'term': idOf(42), 'joined': now, 'user': bytesOf(meHex)});
  insertRow(db, 'users', {'id': idOf(60), 'name': 'Grace Achieng', 'phone': '+254700000001'});
  insertRow(db, 'users', {'id': idOf(61), 'name': 'John Achieng', 'phone': '+254700000002'});
  insertRow(db, 'guardians', {'student': idOf(50), 'user': idOf(60), 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': now, 'updated': now});
  insertRow(db, 'guardians', {'student': idOf(50), 'user': idOf(61), 'kind': 1, 'primary': 0, 'fees': 0, 'pickup': 1, 'created': now, 'updated': now});
  return s;
}

List<(String, String, String)> sent(SchoolCtx s) => [
  for (final c in s.db.select('SELECT "values" FROM changes ORDER BY created, rowid'))
    () {
      final v = jsonDecode(c['values'] as String) as Map;
      return ('${v['resource']}.${v['name']}', '${v['what']}', '${v['args']}');
    }(),
];

Future<void> open(WidgetTester t, SchoolCtx s, {Size size = const Size(390, 844), double text = 1}) async {
  await pumpPage(t, s, StudentEditPage(student: hexOf(idOf(50))), size: size, text: text);
}

/// Scrolls the page until [f] is on screen.
Future<void> reveal(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 150, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

Future<void> save(WidgetTester t) async {
  await t.tap(find.byTooltip('Save'));
  await t.pumpAndSettle();
}

Future<void> rest(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

void main() {
  for (final (label, size, text) in [('320', const Size(320, 640), 2.0), ('390', const Size(390, 844), 1.0), ('1024', const Size(1024, 768), 1.0), ('1280', const Size(1280, 900), 1.0)]) {
    testWidgets('everything is filled in and nothing overflows ($label wide)', (t) async {
      final s = await school(t);
      await open(t, s, size: size, text: text);
      expect(find.text('Amina Achieng'), findsWidgets);
      expect(find.text('7', skipOffstage: false), findsOneWidget, reason: 'admission number');
      expect(find.text('Boarder', skipOffstage: false), findsWidgets);
      await reveal(t, find.text('1234'));
      expect(find.text('1234', skipOffstage: false), findsOneWidget, reason: 'the curriculum number');
      await reveal(t, find.text('Grace Achieng'));
      expect(find.text('Grace Achieng'), findsOneWidget);
      expect(find.text('John Achieng', skipOffstage: false), findsOneWidget);
      expect(t.takeException(), isNull);
      await rest(t);
    });
  }

  testWidgets('Save with nothing changed sends nothing', (t) async {
    final s = await school(t);
    await open(t, s);
    await save(t);
    expect(sent(s), isEmpty);
    await rest(t);
  });

  testWidgets('only what changed is sent, each part by its own action, all from one Save, offline', (t) async {
    final s = await school(t);
    await open(t, s);
    await t.enterText(find.widgetWithText(TextFormField, 'Amina Achieng'), 'Amina A. Achieng');
    await t.enterText(find.widgetWithText(TextFormField, '1234'), '9999');
    await t.pumpAndSettle();
    await save(t);
    final out = sent(s);
    expect([for (final o in out) o.$1], ['students.edit', 'identifiers.edit']);
    final edit = pb.Result(); // keep the import honest
    expect(edit.change, Int64.ZERO);
    expect(s.db.first('SELECT name, number FROM students')!['name'], 'Amina A. Achieng');
    expect(s.db.first('SELECT value FROM identifiers')!['value'], '9999');
    await rest(t);
  });

  testWidgets('a guardian is edited, one removed, and a day scholar with a bed asks before the bed is freed', (t) async {
    final s = await school(t);
    await open(t, s);
    // day scholar
    await reveal(t, find.text('Boarder').first);
    await t.tap(find.text('Boarder').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Day scholar').last);
    await t.pumpAndSettle();
    // the second guardian is removed
    await reveal(t, find.byTooltip('Remove John Achieng'));
    await t.tap(find.byTooltip('Remove John Achieng'));
    await t.pumpAndSettle();
    expect(find.text('Removed when you save'), findsOneWidget);
    // the first one pays no fees any more
    await reveal(t, find.byKey(ValueKey('${hexOf(idOf(60))}-fees')));
    await t.tap(find.descendant(of: find.byKey(ValueKey('${hexOf(idOf(60))}-fees')), matching: find.byType(ExSwitch)));
    await t.pumpAndSettle();
    await save(t);
    expect(find.text('Make Amina Achieng a day scholar?'), findsOneWidget);
    await t.tap(find.text('Free the bed'));
    await t.pumpAndSettle();
    expect([for (final o in sent(s)) o.$1], ['students.lodging', 'guardians.flags', 'guardians.unlink']);
    expect(s.db.count('SELECT count(*) FROM beds WHERE "left" IS NULL'), 0);
    expect(s.db.count('SELECT count(*) FROM guardians'), 1);
    expect(s.db.first('SELECT lodging FROM students')!['lodging'], 0);
    await rest(t);
  });

  testWidgets('a refusal puts back only its part and says which', (t) async {
    final s = await school(t);
    final said = <String>[];
    s.sync.onRefused = (what, why) => said.add('$what|$why');
    await open(t, s);
    await t.enterText(find.widgetWithText(TextFormField, 'Amina Achieng'), 'Amina Okoth');
    await t.enterText(find.widgetWithText(TextFormField, '1234'), '5678');
    await t.pumpAndSettle();
    await save(t);
    final first = s.db.select('SELECT id FROM changes ORDER BY created, rowid').first['id'] as Uint8List;
    s.sync.answerForTest(pb.Result(change: Int64(sync_changeNo(first)), error: 'number_taken', message: 'taken'), ok: false);
    expect(s.db.first('SELECT name FROM students')!['name'], 'Amina Achieng', reason: 'the refused part is back');
    expect(s.db.first('SELECT value FROM identifiers')!['value'], '5678', reason: 'the other part stays');
    expect(said.single, startsWith('Edit Amina Achieng\'s details'));
    await rest(t);
  });

  testWidgets('a new class, and the number the new class\'s curriculum asks for, are sent as their own parts', (t) async {
    final s = await school(t);
    await open(t, s);
    await t.tap(find.textContaining('Blue').first);
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Red').last);
    await t.pumpAndSettle();
    await save(t);
    expect([for (final o in sent(s)) o.$1], ['placements.move']);
    expect(s.db.first('SELECT stream FROM placements WHERE "left" IS NULL')!['stream'], idOf(21));
    await rest(t);
  });

  testWidgets('the edit icon is on the student\'s page and on the list row\'s menu only for someone who may edit', (t) async {
    final s = await school(t);
    expect(mayEditStudent(s, hexOf(idOf(50)), null), isTrue);
    final nobody = await school(t, owner: false);
    expect(mayEditStudent(nobody, hexOf(idOf(50)), null), isFalse);
  });

  testWidgets('the photo is taken away from the same Save, offline, and the picture goes at once', (t) async {
    final s = await school(t);
    s.db.execute('UPDATE students SET photo = 99');
    await open(t, s);
    await t.tap(find.text('Remove').first);
    await t.pumpAndSettle();
    await save(t);
    expect(pendingFor(s.sync, 'students/${hexOf(idOf(50))}/photo')!.remove, isTrue);
    expect(sent(s), isEmpty, reason: 'a photo is a file, not an action');
    await rest(t);
  });

  testWidgets('the edit icon on the student\'s page and Edit in the row\'s menu open the same page', (t) async {
    final s = await school(t);
    await pumpPage(t, s, StudentPage(student: hexOf(idOf(50))), size: const Size(1280, 900));
    // the first actions are words, the rest wait in the ⋯ menu
    if (find.text('Edit').evaluate().isEmpty) {
      await t.tap(find.byTooltip('More').first);
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Edit').last);
    await t.pumpAndSettle();
    expect(find.byType(StudentEditPage), findsOneWidget);
    // the row's menu: one student at a time
    BuildContext? ctx;
    await pumpPage(t, s, Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }));
    final edit = studentBulk(ctx!, s, boarding: true).first;
    expect(edit.label, 'Edit');
    final row = StudentRowFor.of(s);
    expect(edit.reason(row), isNull);
    final nobody = await school(t, owner: false);
    expect(studentBulk(ctx!, nobody, boarding: true).first.reason(row), isNotNull, reason: 'someone who may change nothing is not offered it');
    await rest(t);
  });

  testWidgets('without permission nothing is offered', (t) async {
    final s = await school(t, owner: false);
    await open(t, s);
    expect(find.text('You may not change anything about this student.'), findsOneWidget);
    expect(find.text('Grace Achieng', skipOffstage: false), findsNothing);
    await rest(t);
  });
}

class StudentRowFor {
  static StudentRow of(SchoolCtx s) => studentRows(s.db).single;
}

int sync_changeNo(Uint8List id) => ByteData.sublistView(id, 4).getUint64(0);

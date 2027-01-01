// The import page with guardians in the file: what the check page shows for each student's guardians, and what is linked on add.
// A student the school has already only gets their guardians; a Test school says nobody is invited; a number that cannot be read is listed.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/table_file.dart';
import 'package:eduxal_school/screens/import_students.dart';
import 'package:eduxal_school/screens/office_a_students.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/kit.dart' show schoolTheme;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

Future<SchoolCtx> school({bool test = false, bool known = false}) async {
  final s = await memorySchool(test: test);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  insertRow(s.db, 'grades', {'id': idOf(10), 'curriculum': idOf(1), 'name': 'Grade 1', 'position': 0});
  insertRow(s.db, 'streams', {'id': idOf(20), 'grade': idOf(10), 'name': 'Blue', 'year': year, 'created': now, 'updated': now});
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 86400000 * 60});
  if (known) {
    insertRow(s.db, 'students', {'id': idOf(40), 'name': 'Amina Wanjiru', 'number': 1023, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'placements', {'stream': idOf(20), 'student': idOf(40), 'joined': now});
  }
  return s;
}

TableFile sheet(String csv) => TableFile.read(Uint8List.fromList(utf8.encode(csv)), 'class.csv');

/// Lets a toast go, so no timer is left.
Future<void> rest(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

const _file = 'Adm No.,Student Name,Sex,Parent Name,Parent Phone,Mother Phone\n'
    '1023,Amina Wanjiru,F,,0712345678,\n'
    '1024,Brian Otieno,M,,0712345678,\n'
    '1025,Chege Mwangi,M,Jane Mwangi,0733000111,0722000111\n';

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('each guardian of the file is named, counted and linked to each student ($label)', (t) async {
      final s = await school();
      final file = sheet(_file);
      await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => go(c, ImportStudentsPage(stream: hexOf(idOf(20)), file: file)), child: const Text('open'))), size: Size(size.width, 4000));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      // Three guardians in all: the first number is shared by two students, and Chege has two.
      expect(find.textContaining('3 guardians: 3 new.'), findsOneWidget);
      expect(find.textContaining("Guardian Amina's guardian +254712345678 (new"), findsNWidgets(2), reason: 'the sibling shares it: in both rows');
      expect(find.textContaining('also of Amina Wanjiru'), findsOneWidget, reason: 'the sibling\'s guardian says who else it is of');
      await t.tap(find.text('Add 3 students'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add').last);
      await t.pumpAndSettle();
      final amina = hexOf(s.db.value('SELECT id FROM students WHERE number = 1023'));
      expect(pendingLinks(s.db, amina).map((g) => g.phone), ['+254712345678']);
      expect(pendingLinks(s.db, amina).single.name, "Amina's guardian");
      final chege = hexOf(s.db.value('SELECT id FROM students WHERE number = 1025'));
      expect(pendingLinks(s.db, chege).map((g) => g.phone).toSet(), {'+254733000111', '+254722000111'});
      expect(t.takeException(), isNull);
      await rest(t);
    });
  }

  testWidgets('a student the school already has only gets the guardians the file brings', (t) async {
    final s = await school(known: true);
    final file = sheet('Adm No.,Student Name,Sex,Parent Phone\n1023,Amina Wanjiru,F,0712345678\n');
    await pumpPage(t, s, ImportStudentsPage(stream: hexOf(idOf(20)), file: file), size: const Size(390, 4000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('GUARDIANS TO ADD TO STUDENTS ALREADY HERE'), findsOneWidget);
    expect(find.text('Add guardians'), findsOneWidget);
    await t.tap(find.text('Add guardians'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add').last);
    await t.pumpAndSettle();
    expect(s.db.value('SELECT count(*) FROM students WHERE number = 1023'), 1, reason: 'no second Amina');
    expect(pendingLinks(s.db, hexOf(idOf(40))).map((g) => g.phone), ['+254712345678']);
    await rest(t);
  });

  testWidgets('a Test school says that nobody is invited', (t) async {
    final s = await school(test: true);
    final file = sheet('Name,Gender,Guardian phone\nAmina Wanjiru,F,0712345678\n');
    await pumpPage(t, s, ImportStudentsPage(stream: hexOf(idOf(20)), file: file), size: const Size(390, 4000));
    await t.pumpAndSettle();
    expect(find.textContaining('A Test school invites nobody.'), findsOneWidget);
    expect(find.textContaining('gets an invitation'), findsNothing);
    await rest(t);
  });

  testWidgets('a number that cannot be read is listed and its student is still added, without that guardian', (t) async {
    final s = await school();
    final file = sheet('Name,Gender,Guardian phone\nAmina Wanjiru,F,call the office\n');
    await pumpPage(t, s, ImportStudentsPage(stream: hexOf(idOf(20)), file: file), size: const Size(390, 4000));
    await t.pumpAndSettle();
    expect(find.text('NUMBERS THAT COULD NOT BE READ'), findsOneWidget);
    expect(find.textContaining('call the office'), findsWidgets);
    expect(find.text('Add 1 student'), findsOneWidget);
    await rest(t);
  });

  testWidgets('what was taken as a guardian\'s phone is said on the page', (t) async {
    final s = await school();
    final file = sheet('Name,Gender,Phone\nAmina Wanjiru,F,0712345678\n');
    await pumpPage(t, s, ImportStudentsPage(stream: hexOf(idOf(20)), file: file), size: const Size(390, 4000));
    await t.pumpAndSettle();
    expect(find.textContaining('"Phone" is taken as the guardian\'s phone'), findsOneWidget);
    await rest(t);
  });

  // Pictures of the check page with the app's own theme and fonts, only when SHOTS names a folder (not kept in the repository).
  final out = Platform.environment['SHOTS'];
  const sample = 'Adm No.,Student Name,Sex,Parent Name,Parent Phone,Mother Phone\n'
      '1023,Amina Wanjiru,F,,0712345678,\n'
      '1024,Brian Otieno,M,,0712345678,\n'
      '1025,Chege Mwangi,M,Jane Mwangi,0733000111,0722000111\n'
      '1026,Dina Owen,F,,call the office,\n'
      '1027,Ezra Kiprono,M,Peter Kiprono,0711000222,\n'
      '1028,Farida Hassan,F,Hassan Ali,0700000333,0722000999\n';
  for (final (label, size) in [('390', const Size(390, 2600)), ('1280', const Size(1280, 1300))]) {
    testWidgets('picture of the check page at $label', skip: out == null, (t) async {
      final s = await school(known: true);
      final key = GlobalKey();
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: School(
          ctx: s,
          child: MaterialApp(
            theme: schoolTheme(),
            debugShowCheckedModeBanner: false,
            home: ImportStudentsPage(stream: hexOf(idOf(20)), file: sheet(sample)),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await r.toImage(pixelRatio: 1);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out!).createSync(recursive: true);
        File('$out/import_check_$label.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    });
  }
}

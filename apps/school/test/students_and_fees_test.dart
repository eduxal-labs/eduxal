// The fee structure form with several grades, a photo and a file when adding students, on the screens themselves.
import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/table_file.dart';
import 'package:eduxal_school/screens/fees_edit.dart';
import 'package:eduxal_school/screens/fees_optional.dart';
import 'package:eduxal_school/screens/grades_class.dart';
import 'package:eduxal_school/screens/import_students.dart';
import 'package:eduxal_school/screens/office_a_students.dart';
import 'package:eduxal_school/screens/office_b_fees.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

Future<SchoolCtx> school() async {
  final s = await memorySchool(test: false);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  for (final (i, g) in ['Grade 1', 'Grade 2', 'Grade 3', 'Grade 4'].indexed) {
    insertRow(s.db, 'grades', {'id': idOf(10 + i), 'curriculum': idOf(1), 'name': g, 'position': i});
  }
  // Grade 4 is in the curriculum, but the school has no class in it; Grade 1 has two.
  for (final (id, grade, name) in [(20, 10, 'Blue'), (21, 10, 'Red'), (22, 11, 'Blue'), (23, 12, 'Blue')]) {
    insertRow(s.db, 'streams', {'id': idOf(id), 'grade': idOf(grade), 'name': name, 'year': year, 'created': now, 'updated': now});
  }
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 86400000 * 60});
  return s;
}

/// Lets a toast go, so no timer is left.
Future<void> rest(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('a fee structure takes several of the school\'s own grades, and no classes ($label)', (t) async {
      final s = await school();
      expect([for (final o in structureTargets(s.db)) o.$2], ['Whole school', 'Grade 1', 'Grade 2', 'Grade 3']);
      await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => newStructure(c), child: const Text('open'))), size: size);
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Whole school'), findsOneWidget);
      await t.enterText(find.byType(TextFormField).first, 'Lower primary');
      await t.enterText(find.byType(TextFormField).at(1), '4500');
      expect(find.byType(Checkbox), findsNothing, reason: 'switches, not tick boxes');
      expect(t.widget<ExSwitch>(find.byType(ExSwitch).first).value, isTrue, reason: 'required unless switched off');
      if (label == 'wide') {
        await t.tap(find.byType(ExSwitch).first);
        await t.pumpAndSettle();
      }
      await t.ensureVisible(find.byKey(const Key('multi_to')));
      await t.tap(find.byKey(const Key('multi_to')));
      await t.pumpAndSettle();
      expect(find.text('Grade 4'), findsNothing);
      expect(find.textContaining('Blue'), findsNothing);
      for (final g in [12, 10]) {
        await t.tap(find.byKey(Key('multi_to_${hexOf(idOf(g))}')).first);
        await t.pumpAndSettle();
      }
      expect(find.text('Grade 1, Grade 3'), findsOneWidget, reason: 'the whole school is unticked, and the list stays in order');
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Create'));
      await t.tap(find.text('Create'));
      await t.pumpAndSettle();
      final st = s.db.first('SELECT * FROM structures')!;
      expect((st['resource'], st['grades']), (1, '${hexOf(idOf(10))},${hexOf(idOf(12))}'));
      expect(appliesTo(s.db, st), 'Grade 1 and Grade 3');
      final line = s.db.select('SELECT * FROM fees').single;
      expect((line['name'], line['amount'], line['optional']), ('Lower primary', 450000, label == 'wide' ? 1 : 0));
      expect((perStudent(s.db, st['id']), chosenOnly(s.db, st['id'])), (450000, label == 'wide'));
      expect(find.text('LINES'), findsNothing);
      expect(t.takeException(), isNull);
      await rest(t);
    });

    testWidgets('a file of students: columns are matched, then every student is added ($label)', (t) async {
      final s = await school();
      final file = TableFile.read(File('test/support/class_list.xlsx').readAsBytesSync(), 'class_list.xlsx');
      await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => go(c, ImportStudentsPage(stream: hexOf(idOf(20)), file: file)), child: const Text('open'))), size: size);
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.textContaining('Adm No.'), findsWidgets);
      await t.tap(find.text('Add 3 students'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add').last);
      await t.pumpAndSettle();
      expect([for (final r in s.db.select('SELECT t.name, t.number, t.gender FROM students t JOIN placements p ON p.student = t.id ORDER BY t.number')) (r['name'], r['number'], r['gender'])], [
        ('Amina Wanjiru', 1023, 1), ('Brian Otieno', 1024, 0), ('Chege Mwangi', 1025, 0), //
      ]);
      expect(pendingLinks(s.db, hexOf(s.db.value('SELECT id FROM students WHERE number = 1023'))).single.phone, '+254712345678');
      await rest(t);
    });
  }

  testWidgets('a file whose columns are not known asks for them before anything can be added', (t) async {
    final s = await school();
    final file = TableFile.read(File('test/support/class_list.xlsx').readAsBytesSync(), 'x.xlsx')..headed = false;
    await pumpPage(t, s, ImportStudentsPage(stream: hexOf(idOf(20)), file: file));
    await t.scrollUntilVisible(find.textContaining('Choose the column for full name and gender'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Choose the column for full name and gender'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the class page offers a file', (t) async {
    final s = await school();
    await pumpPage(t, s, AddStudentsPage(stream: hexOf(idOf(20))));
    expect(find.text('Add from a file'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a photo can be chosen, changed and removed while admitting', (t) async {
    final s = await school();
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
    var picked = 0, removed = 0;
    await pumpPage(t, s, PhotoChoice(photo: null, onPick: () => picked++, onRemove: () => removed++), size: const Size(320, 568), text: 2);
    expect(find.textContaining('Photo'), findsOneWidget);
    await t.tap(find.text('Choose'));
    expect(find.text('Remove'), findsNothing);
    await pumpPage(t, s, PhotoChoice(photo: png, onPick: () => picked++, onRemove: () => removed++));
    await t.tap(find.text('Change'));
    await t.tap(find.text('Remove'));
    expect((picked, removed), (2, 1));
    expect(t.takeException(), isNull);
  });
}

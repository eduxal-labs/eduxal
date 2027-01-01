// Four quick fixes: the subjects of one student (always there, edit all of the grade, a subject of everybody becomes optional when taken off
// one student, a joint choice), money only in Finance (no amounts under People), the class teacher of a class, and the soft plain timetable.
import 'dart:convert';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/takes.dart';
import 'package:eduxal_school/screens/class_teacher.dart';
import 'package:eduxal_school/screens/office_students.dart';
import 'package:eduxal_school/screens/student_page.dart' show StudentPage;
import 'package:eduxal_school/screens/office_terms.dart' show TermsArea;
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/screens/subjects.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_grid.dart';
import 'package:eduxal_school/ui/kit.dart' show forgetOpenDialogs;
import 'package:eduxal_school/ui/scope.dart';
import 'package:material_ui/material_ui.dart' show Ink;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

/// The same school, seen by someone who may do only these things (table, action) anywhere in the school.
SchoolCtx holding(SchoolCtx base, List<(String, String)> can) {
  final cat = Catalogue.parse(catalogueRaw);
  Map<String, Object?> g(String t, String a) => {'r': cat.table(t)!.id, 'a': cat.table(t)!.action(a)!.id, 's': 0, 'o': null, 'g': null, 'u': null};
  final access = Access.compute(base.db, meHex, cat, {'owner': false, 'can': [for (final (t, a) in can) g(t, a)]});
  return SchoolCtx(id: base.id, name: base.name, sync: base.sync, access: access, currency: 'KES', openSection: (_) {});
}

Future<SchoolCtx> school({bool owner = true}) async {
  final s = await timetableSchool(owner: owner);
  var n = 0;
  for (final (id, name, stream) in [(idOf(301), 'Amina', Ids.blue), (idOf(302), 'Brian', Ids.blue), (idOf(303), 'Carol', Ids.blue), (idOf(304), 'Dan', Ids.red)]) {
    insertRow(s.db, 'students', {'id': id, 'name': name, 'number': ++n, 'gender': 0, 'created': now0, 'updated': now0});
    insertRow(s.db, 'placements', {'stream': stream, 'student': id, 'joined': now0, 'left': null});
  }
  insertRow(s.db, 'users', {'id': idOf(900), 'name': 'Guardian Gina', 'phone': '+254700000900'});
  insertRow(s.db, 'guardians', {'student': idOf(301), 'user': idOf(900), 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': now0, 'updated': now0});
  // Amina owes 5,000
  insertRow(s.db, 'invoices', {'id': idOf(910), 'student': idOf(301), 'total': 500000, 'status': 0, 'created': now0});
  s.db.touch({'students', 'placements', 'users', 'guardians', 'invoices'});
  return s;
}

List<Map<String, Object?>> queued(SchoolCtx s) => [for (final r in s.db.select('SELECT "table", action, "values" FROM changes WHERE status = 0 ORDER BY created, rowid')) r];

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('a student\'s subjects are always there, with an Edit button for those who may ($label)', (t) async {
      await startShellTests(t);
      final s = await school();
      final amina = hexOf(idOf(301));
      // nothing is optional in this school: the part is there all the same
      await pumpPage(t, s, StudentSubjects(student: amina), size: size);
      expect(find.text('SUBJECTS'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.textContaining('Everybody in Form 4 takes it'), findsWidgets);
      expect(find.byTooltip('Edit subjects'), findsOneWidget);
      expect(find.textContaining('No choice yet in ABC'), findsOneWidget, reason: 'a joint subject offers its choice');
      // the student's own page has it too
      await pumpPage(t, s, StudentPage(student: amina, tab: 'subjects'), size: size);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.byTooltip('Edit subjects'), findsOneWidget);
      // someone who may not change subjects has no Edit
      await pumpPage(t, holding(s, [('students', 'view')]), StudentSubjects(student: amina), size: size);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.byTooltip('Edit subjects'), findsNothing);
      // a student in no class has nothing here
      insertRow(s.db, 'students', {'id': idOf(310), 'name': 'Eve', 'number': 9, 'gender': 1, 'created': now0, 'updated': now0});
      await pumpPage(t, s, StudentSubjects(student: hexOf(idOf(310))), size: size);
      expect(find.text('SUBJECTS'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('editing: an optional subject is added and taken off, saved once', (t) async {
    await startShellTests(t);
    final s = await school();
    final amina = hexOf(idOf(301)), english = hexOf(Ids.english);
    setOptional(s.sync, [(english, true, null)], what: 'English is optional');
    chooseSubjects(s.sync, [amina], remove: [english]);
    final before = queued(s).length;
    await pumpPage(t, s, StudentSubjects(student: amina));
    expect(find.text('English'), findsNothing, reason: 'she does not take it');
    await t.tap(find.byTooltip('Edit subjects'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_subjects')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('multi_subjects_$english')).first);
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(Takes.of(s.db).takes(amina, english), isTrue);
    expect(queued(s).length, before + 1, reason: 'one change, saved once');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('a subject of everybody taken off one student asks, becomes optional, and the others keep it', (t) async {
    await startShellTests(t);
    final s = await school();
    final amina = hexOf(idOf(301)), brian = hexOf(idOf(302)), dan = hexOf(idOf(304)), english = hexOf(Ids.english);
    insertRow(s.db, 'results', {'student': idOf(301), 'item': idOf(250), 'kind': 2, 'score': 40, 'status': 1, 'updated': now0});
    await pumpPage(t, s, StudentSubjects(student: amina));
    await t.tap(find.byTooltip('Edit subjects'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_subjects')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('multi_subjects_$english')).first);
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Make English optional in Form 4?'), findsOneWidget);
    expect(find.textContaining('All the other students keep it'), findsOneWidget);
    expect(Takes.of(s.db).takes(amina, english), isTrue, reason: 'nothing happens before the answer');
    await t.tap(find.text('Make optional'));
    await t.pumpAndSettle();
    expect(Takes.of(s.db).takes(amina, english), isFalse);
    expect(Takes.of(s.db).takes(brian, english), isTrue, reason: 'the others keep it');
    expect(s.db.count('SELECT count(*) FROM subjects WHERE id = ? AND optional = 1', [bytesOf(english)]), 1);
    expect(s.db.count('SELECT count(*) FROM results WHERE student = ?', [idOf(301)]), 1, reason: 'marks stay');
    expect(Takes.of(s.db).takes(dan, hexOf(Ids.maths3)), isTrue);
    // in this order: the subject becomes optional first, then it is taken off her
    final q = queued(s);
    expect(q.length, 2);
    expect(jsonEncode(q.first), contains('optional'));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('someone who may not set up subjects cannot take a subject of everybody off one student, and is told why', (t) async {
    await startShellTests(t);
    final s = holding(await school(), [('students', 'view'), ('takes', 'choose')]);
    final amina = hexOf(idOf(301)), english = hexOf(Ids.english);
    await pumpPage(t, s, StudentSubjects(student: amina));
    await t.tap(find.byTooltip('Edit subjects'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_subjects')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('multi_subjects_$english')).first);
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('everybody in Form 4 takes it'), findsOneWidget);
    expect(Takes.of(s.db).takes(amina, english), isTrue, reason: 'nothing changed');
    expect(s.db.count('SELECT count(*) FROM subjects WHERE id = ? AND optional = 1', [bytesOf(english)]), 0);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('a joint subject offers its choice on the student\'s page', (t) async {
    await startShellTests(t);
    final s = await school();
    final amina = hexOf(idOf(301));
    await pumpPage(t, s, StudentSubjects(student: amina));
    await t.tap(find.textContaining('No choice yet in ABC'));
    await t.pumpAndSettle();
    expect(find.text('Which one?'), findsOneWidget);
    await t.tap(find.text('Arabic'));
    await t.pumpAndSettle();
    expect(Takes.of(s.db).takes(amina, hexOf(Ids.arabic)), isTrue);
    expect(s.db.count('SELECT count(*) FROM joint_students WHERE student = ?', [idOf(301)]), 1);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('no amounts under People: the students, one student and a transfer show no money ($label)', (t) async {
      await startShellTests(t);
      final s = await school();
      final amina = hexOf(idOf(301));
      await pumpPage(t, s, const StudentsArea(), size: size);
      expect(find.textContaining('Amina'), findsWidgets);
      expect(find.textContaining('KES'), findsNothing);
      expect(find.textContaining('5,000'), findsNothing);
      expect(find.textContaining('Owe'), findsNothing);
      await pumpPage(t, s, StudentPage(student: amina), size: size);
      expect(find.text('Amina'), findsWidgets);
      for (final w in ['KES', '5,000', 'Balance', 'owed to', 'owes', 'Invoice']) {
        expect(find.textContaining(w), findsNothing, reason: w);
      }
      expect(find.byTooltip('Invoice'), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }

  test('the students of the school are read without any balance', () async {
    final s = await school();
    expect(studentRows(s.db).length, 4);
    // the query has no money in it: nothing named balance is read
    expect(studentRows(s.db).first.toString(), isNot(contains('balance')));
  });

  testWidgets('the class teacher is shown on the class page and in the list of classes, and set, changed and taken away there', (t) async {
    await startShellTests(t);
    final s = await school();
    final blue = hexOf(Ids.blue), tina = hexOf(Ids.tina), tom = hexOf(Ids.tom), ben = hexOf(Ids.ben);
    insertRow(s.db, 'roles', {'id': bytesOf(classTeacherRoleId), 'name': 'Form tutor', 'locked': 0, 'enabled': 1, 'source': 0, 'created': now0});
    s.db.touch({'roles'});
    expect(classTeacherRole(s.db), classTeacherRoleId, reason: 'found by its fixed identity, not its name');
    await pumpPage(t, s, const TermsArea(), size: const Size(390, 1200));
    expect(find.textContaining('No class teacher · 0 students'), findsWidgets);
    // set: Tom teaches Blue, so he is first
    expect(teacherChoices(s.db, hexOf(Ids.red)).first.name, 'Ben Kiprop', reason: 'the one who teaches the class comes first, not the first by name');
    expect(teacherChoices(s.db, hexOf(Ids.red)).map((x) => x.teaches).toList(), [true, false, false, false]);
    setClassTeacher(s, stream: blue, streamName: 'Blue', teacher: tom, teacherName: 'Tom Odhiambo');
    expect(classTeachersOf(s.db, blue).map((h) => h.id), [tom]);
    // change: the old one goes and the new one comes in one step
    final before = queued(s).length;
    setClassTeacher(s, stream: blue, streamName: 'Blue', teacher: tina, teacherName: 'Tina Wanjiru');
    expect(classTeachersOf(s.db, blue).map((h) => h.id), [tina]);
    expect(queued(s).length, before + 2, reason: 'one takes away, one gives, in this order');
    // the same one again changes nothing
    setClassTeacher(s, stream: blue, streamName: 'Blue', teacher: tina, teacherName: 'Tina Wanjiru');
    expect(queued(s).length, before + 2);
    // two class teachers (given by hand elsewhere) are both shown, and a change leaves one
    insertRow(s.db, 'relations', {'role': bytesOf(classTeacherRoleId), 'resource': 2, 'object': Ids.blue, 'kind': 0, 'holder': Ids.ben, 'created': now0});
    expect(classTeachersOf(s.db, blue).length, 2);
    expect(classTeacherWords(classTeachersOf(s.db, blue)), 'Ben Kiprop and Tina Wanjiru');
    setClassTeacher(s, stream: blue, streamName: 'Blue', teacher: ben, teacherName: 'Ben Kiprop');
    expect(classTeachersOf(s.db, blue).map((h) => h.id), [ben]);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('the class teacher can be chosen with one tap on the list of classes, and only by those who may give the role', (t) async {
    await startShellTests(t);
    final s = await school();
    insertRow(s.db, 'roles', {'id': bytesOf(classTeacherRoleId), 'name': 'Class teacher', 'locked': 0, 'enabled': 1, 'source': 0, 'created': now0});
    s.db.touch({'roles'});
    await pumpPage(t, s, const TermsArea(), size: const Size(390, 1400));
    await t.tap(find.byTooltip('Class teacher').first);
    await t.pumpAndSettle();
    expect(find.text('Search teachers'), findsOneWidget);
    await t.tap(find.text('Tom Odhiambo'));
    await t.pumpAndSettle();
    expect(classTeachersOf(s.db, hexOf(Ids.red)).map((h) => h.name), ['Tom Odhiambo'], reason: 'the first class of the list');
    expect(find.textContaining('Tom Odhiambo'), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
    // someone who may not give roles sees who it is, with no button
    final plain = holding(s, [('streams', 'create')]);
    expect(mayGiveClassTeacher(plain), isFalse);
    await pumpPage(t, plain, const TermsArea(), size: const Size(390, 1400));
    expect(find.byTooltip('Class teacher'), findsNothing);
    expect(find.textContaining('Tom Odhiambo'), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('the plain timetable is soft: light fill, thin pale lines, the same corners as the coloured look', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    for (final colour in [true, false]) {
      await t.pumpWidget(const SizedBox());
      session.user.put('tt:colour${s.id}', colour ? null : 'plain');
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 900));
      expect(t.widget<TtGrid>(find.byType(TtGrid)).colour, colour);
      final boxes = [for (final i in t.widgetList<Ink>(find.descendant(of: find.byType(TtGrid), matching: find.byType(Ink)))) i.decoration as BoxDecoration];
      expect(boxes, isNotEmpty);
      final radii = {for (final b in boxes) (b.borderRadius as BorderRadius).topLeft.x};
      expect(radii, {9.0}, reason: 'the same corners in both looks');
      if (!colour) {
        for (final b in boxes) {
          final c = b.color!;
          expect(c.computeLuminance(), greaterThan(0.85), reason: 'a very light fill');
          final line = (b.border as Border).top.color;
          expect(line.computeLuminance(), greaterThan(0.45), reason: 'no hard dark border (it was 0.29)');
        }
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  for (final (label, size, text) in [('320, text 2', const Size(320, 640), 2.0), ('390, text 2', const Size(390, 844), 2.0), ('1024', const Size(1024, 768), 1.0)]) {
    testWidgets('the new parts do not overflow, and their buttons are at least 44 tall ($label)', (t) async {
      await startShellTests(t);
      forgetOpenDialogs();
      final s = await school();
      insertRow(s.db, 'roles', {'id': bytesOf(classTeacherRoleId), 'name': 'Class teacher', 'locked': 0, 'enabled': 1, 'source': 0, 'created': now0});
      s.db.touch({'roles'});
      await pumpPage(t, s, SingleChildScrollView(child: Column(children: [StudentSubjects(student: hexOf(idOf(301))), SizedBox(height: 84, child: ClassTeacherCell(stream: hexOf(Ids.blue)))])), size: size, text: text);
      for (final tip in ['Edit subjects']) {
        expect(t.getSize(find.byTooltip(tip)).height, greaterThanOrEqualTo(44), reason: tip);
      }
      await t.ensureVisible(find.byKey(const Key('class-teacher')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('class-teacher')));
      await t.pumpAndSettle();
      expect(find.text('Search teachers'), findsOneWidget, reason: 'with none yet, one tap goes straight to choosing');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }
}

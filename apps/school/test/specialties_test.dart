// Specialties: the subjects a teacher is trained to teach. Rows of teachers show them (not their classes), the teacher's page edits them,
// and where a teacher is chosen for a subject the trained ones come first and are marked; another teacher gets a plain warning but is allowed.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/specialties.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/people_school.dart' show openPersonTab;
import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void withSpecialties(dynamic school) {
  final db = school.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'subjects', {'id': idOf(13), 'grade': idOf(10), 'name': 'English', 'position': 2});
  insertRow(db, 'subjects', {'id': idOf(14), 'grade': idOf(10), 'name': 'Physics', 'position': 3});
  // Teacher 1 is trained for Mathematics and English; Teacher 2 for Physics only; the third teacher row (Cook) is not a teacher
  insertRow(db, 'specialties', {'teacher': idOf(130), 'name': 'Mathematics', 'created': now});
  insertRow(db, 'specialties', {'teacher': idOf(130), 'name': 'English', 'created': now});
  insertRow(db, 'specialties', {'teacher': idOf(131), 'name': 'Physics', 'created': now});
  db.touch({'specialties', 'subjects'});
}

void main() {
  test('words: the first few, then +2', () {
    expect(specialtyWords(['A', 'B']), 'A, B');
    expect(specialtyWords(['A', 'B', 'C']), 'A, B, C');
    expect(specialtyWords(['A', 'B', 'C', 'D', 'E']), 'A, B, C +2');
  });

  for (final (label, size) in [('wide', const Size(1280, 720)), ('phone', const Size(390, 844))]) {
    shellTest('$label: the Staff list has no title, and a teacher shows specialties instead of classes', (t) async {
      final school = schoolOf(owner, full: true);
      withSpecialties(school);
      await pumpShell(t, school.id, size: size);
      School.of(t.element(find.byType(Scaffold).first)).openSection('teachers');
      await settle(t);
      await snap(t, 'teachers-$label');
      expect(find.text('Teacher 1'), findsWidgets);
      expect(find.textContaining('English, Mathematics'), findsWidgets, reason: 'what they are trained to teach');
      expect(find.textContaining('Physics'), findsWidgets);
      expect(find.textContaining('No classes yet'), findsNothing, reason: 'rows no longer say what classes they teach');
      // the name of the tab on a phone; on a wide screen the tabs are rows of the sidebar. Either way no title above the list
      expect(find.text('Staff'), size.width > 1000 ? findsNothing : findsOneWidget, reason: 'only the name of the tab: no title above the list');
      expect(t.takeException(), isNull);
    });
  }

  shellTest('a teacher with no specialties set says so, and is never blocked', (t) async {
    final school = schoolOf(owner, full: true);
    withSpecialties(school);
    await pumpShell(t, school.id, size: const Size(390, 844));
    final ctx = t.element(find.byType(Scaffold).first);
    expect(untrained(School.of(ctx).db, idOf(130), 'Physics'), isTrue);
    expect(untrained(School.of(ctx).db, idOf(130), 'Mathematics'), isFalse);
    expect(untrained(School.of(ctx).db, idOf(132), 'Physics'), isFalse, reason: 'none set: no limit');
    expect(specialtiesOf(School.of(ctx).db, idOf(130)), ['English', 'Mathematics']);
    expect(subjectNames(School.of(ctx).db), containsAll(['English', 'Mathematics', 'Physics']));
  });

  shellTest('choosing a teacher for a subject: trained ones first and marked; another gets a warning but is allowed', (t) async {
    final school = schoolOf(owner, full: true);
    withSpecialties(school);
    await pumpShell(t, school.id, size: const Size(390, 844));
    final ctx = t.element(find.byType(Scaffold).first);
    String? chosen;
    var done = false;
    chooseTeacher(ctx, subject: 'Mathematics').then((v) {
      chosen = v;
      done = true;
    });
    await settle(t);
    expect(find.text('TRAINED FOR MATHEMATICS'), findsOneWidget);
    expect(find.text('Trained'), findsOneWidget, reason: 'the trained teacher is marked');
    final order = [for (final n in ['Teacher 1', 'Teacher 2']) t.getTopLeft(find.text(n)).dy];
    expect(order[0], lessThan(order[1]), reason: 'Teacher 1 is trained for Mathematics, so comes first');
    expect(find.text('TRAINED FOR OTHER SUBJECTS'), findsOneWidget);
    // choosing the one trained for something else asks first
    await t.tap(find.text('Teacher 2'));
    await settle(t);
    expect(find.text('Not trained for Mathematics'), findsOneWidget);
    expect(find.textContaining('trained for Physics, not Mathematics'), findsOneWidget);
    await t.tap(find.text('Choose anyway'));
    await settle(t);
    expect(done, isTrue);
    expect(chosen, hexOf(idOf(131)), reason: 'allowed after the warning');
  });

  shellTest('the online school picker leaves out the teacher already asked, and counts one known to teach it as trained', (t) async {
    final school = schoolOf(owner, full: true);
    withSpecialties(school);
    await pumpShell(t, school.id, size: const Size(390, 844));
    final ctx = t.element(find.byType(Scaffold).first);
    String? chosen;
    chooseTeacher(ctx, subject: 'Mathematics', except: hexOf(idOf(130)), fits: {hexOf(idOf(131))}).then((v) => chosen = v);
    await settle(t);
    expect(find.text('Teacher 1'), findsNothing, reason: 'the one already asked is left out');
    expect(find.text('Teacher 2'), findsOneWidget);
    await t.tap(find.text('Teacher 2'));
    await settle(t);
    expect(chosen, hexOf(idOf(131)), reason: 'known to teach it, so chosen with no question');
    expect(find.textContaining('Not trained for'), findsNothing);
  });

  shellTest('a teacher trained for the subject is chosen with no question', (t) async {
    final school = schoolOf(owner, full: true);
    withSpecialties(school);
    await pumpShell(t, school.id, size: const Size(390, 844));
    final ctx = t.element(find.byType(Scaffold).first);
    String? chosen;
    chooseTeacher(ctx, subject: 'Mathematics').then((v) => chosen = v);
    await settle(t);
    await t.tap(find.text('Teacher 1'));
    await settle(t);
    expect(chosen, hexOf(idOf(130)));
    expect(find.text('Not trained for Mathematics'), findsNothing);
  });

  shellTest('the teacher page has Specialties, edited by those who may edit staff', (t) async {
    final school = schoolOf(owner, full: true);
    withSpecialties(school);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('teachers');
    await settle(t);
    await t.tap(find.text('Teacher 1').first);
    await settle(t);
    await openPersonTab(t, 'Departments and specialties');
    expect(find.text('SPECIALTIES'), findsWidgets);
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.byTooltip('Set specialties'), findsOneWidget);
    await t.tap(find.byTooltip('Set specialties'));
    await settle(t);
    expect(find.textContaining('Specialties · Teacher 1'), findsOneWidget);
    await t.tap(find.text('English, Mathematics').last);
    await settle(t);
    expect(find.textContaining('Physics'), findsWidgets, reason: 'chosen from the names of the school\'s subjects');
    expect(t.takeException(), isNull);
  });
}

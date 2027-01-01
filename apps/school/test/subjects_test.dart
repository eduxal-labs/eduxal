// The subjects of the school: who takes what (compulsory for all, optional for those who chose, a member of a joint subject for those who were
// given it), a subject dropped keeping its marks, the school's own subjects with and without exams, a copy by name to other grades with the
// report of what had no match, and the page itself on every size, offline first.
import 'dart:convert';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/takes.dart';
import 'package:eduxal_school/exams/fill_results.dart' show FillResultsPage;
import 'package:eduxal_school/screens/subjects.dart';
import 'package:eduxal_school/settings/subjects_grades.dart' show SubjectsGradesPage;
import 'package:flutter/painting.dart' show Size;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

Future<dynamic> school() async {
  final s = await timetableSchool();
  // three students in Blue (Form 4) and one in Red (Form 3)
  var n = 0;
  for (final (id, name, stream) in [
    (idOf(301), 'Amina', Ids.blue),
    (idOf(302), 'Brian', Ids.blue),
    (idOf(303), 'Carol', Ids.blue),
    (idOf(304), 'Dan', Ids.red),
  ]) {
    insertRow(s.db, 'students', {'id': id, 'name': name, 'number': ++n, 'gender': 0, 'created': now0, 'updated': now0});
    insertRow(s.db, 'placements', {'stream': stream, 'student': id, 'joined': now0, 'left': null});
  }
  return s;
}

void main() {
  testWidgets('everyone takes a compulsory subject; an optional one only those who chose it; dropping it keeps the marks', (t) async {
    await startShellTests(t);
    final s = await school();
    final amina = hexOf(idOf(301)), brian = hexOf(idOf(302)), maths = hexOf(Ids.maths), english = hexOf(Ids.english);
    expect(Takes.of(s.db).takes(amina, maths), isTrue);
    expect(Takes.of(s.db).takes(amina, english), isTrue, reason: 'compulsory until it is made optional');
    // a mark in English for Brian, then English becomes optional: everybody keeps it until they drop it
    insertRow(s.db, 'results', {'student': idOf(302), 'item': idOf(250), 'kind': 2, 'score': 40, 'status': 1, 'updated': now0});
    setOptional(s.sync, [(english, true, null)], what: 'English is optional');
    await t.pump();
    expect(Takes.of(s.db).takes(amina, english), isTrue, reason: 'making a subject optional keeps everybody in it');
    chooseSubjects(s.sync, [brian], remove: [english]);
    expect(Takes.of(s.db).takes(brian, english), isFalse, reason: 'dropped');
    expect(Takes.of(s.db).takes(amina, english), isTrue);
    expect(Takes.of(s.db).takes(hexOf(idOf(304)), hexOf(Ids.maths3)), isTrue, reason: 'a student of another grade is not touched');
    expect(s.db.count('SELECT count(*) FROM results WHERE student = ?', [idOf(302)]), 1, reason: 'the old marks stay');
    // a student of a class in a joint subject takes the member they were given
    final computer = hexOf(Ids.computer), arabic = hexOf(Ids.arabic);
    expect(Takes.of(s.db).takes(amina, computer), isFalse, reason: 'the joint subject has several members and nothing is chosen yet');
    insertRow(s.db, 'joint_students', {'joint': Ids.joint, 'student': idOf(301), 'member': Ids.mArabic, 'created': now0});
    expect(Takes.of(s.db).takes(amina, arabic), isTrue);
    expect(Takes.of(s.db).takes(amina, computer), isFalse);
    expect(Takes.of(s.db).missingChoice(hexOf(Ids.joint), hexOf(idOf(303))), isTrue, reason: 'a student with no choice yet is flagged');
  });

  testWidgets('an own subject can have exams or none; it is made offline first and queued', (t) async {
    await startShellTests(t);
    final s = await school();
    final a = saveNewSubject(s.sync, grade: hexOf(Ids.form4), name: 'Chess', colour: 7, exams: true);
    final b = saveNewSubject(s.sync, grade: hexOf(Ids.form4), name: 'Clubs', colour: 9, exams: false);
    final d = loadGrade(s.db, hexOf(Ids.form4));
    final chess = d.subjects.firstWhere((x) => x.id == a), clubs = d.subjects.firstWhere((x) => x.id == b);
    expect(chess.own && chess.exams, isTrue);
    expect(clubs.own && !clubs.exams, isTrue, reason: 'no exam papers for a subject without exams');
    expect(chess.colour, 7);
    final queued = [for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0')) jsonDecode(r['values'] as String)];
    expect(queued.length, 2, reason: 'both wait to be sent');
    // a curriculum subject is not own
    expect(d.subjects.firstWhere((x) => x.name == 'Mathematics').own, isFalse);
  });

  testWidgets('a copy to other grades goes by name, and tells what had no match', (t) async {
    await startShellTests(t);
    final s = await school();
    setOptional(s.sync, [(hexOf(Ids.computer), true, null)], what: 'Computer is optional');
    saveNewSubject(s.sync, grade: hexOf(Ids.form4), name: 'Chess', colour: 7, exams: true);
    setOptional(s.sync, [(hexOf(s.db.first("SELECT id FROM subjects WHERE name = 'Chess'")!['id'] ?? Ids.maths), true, null)], what: 'Chess is optional');
    final p = copyPreview(s.db, hexOf(Ids.form4), hexOf(Ids.form3));
    expect(p.matched, ['Mathematics'], reason: 'Form 3 has only Mathematics');
    expect(p.unmatched.toSet(), {'Computer', 'Chess'}, reason: 'optional here, nothing of that name there');
  });

  testWidgets('the page draws on every size with large text, with and without subjects', (t) async {
    await startShellTests(t);
    final s = await school();
    for (final (size, text) in [(const Size(390, 844), 1.0), (const Size(320, 640), 2.0), (const Size(1280, 800), 1.0), (const Size(1024, 700), 2.0)]) {
      await pumpPage(t, s, SubjectsGradesPage(open: hexOf(Ids.form4)), size: size, text: text);
      expect(find.text('Mathematics'), findsWidgets);
      expect(t.takeException(), isNull, reason: '$size');
    }
    final empty = await memorySchool();
    await pumpPage(t, empty, const SubjectsGradesPage());
    expect(t.takeException(), isNull);
  });

  testWidgets('the marks of a paper are asked only of those who take the subject; a dropped subject with a mark still shows it', (t) async {
    await startShellTests(t);
    final s = await school();
    final english = hexOf(Ids.english);
    setOptional(s.sync, [(english, true, null)], what: 'English is optional');
    chooseSubjects(s.sync, [hexOf(idOf(302))], remove: [english]); // Brian dropped it
    insertRow(s.db, 'exams', {'id': idOf(260), 'name': 'End of term', 'term': Ids.term, 'starts': now0, 'ends': now0, 'status': 2, 'created': now0, 'updated': now0});
    insertRow(s.db, 'papers', {'id': idOf(261), 'exam': idOf(260), 'grade': Ids.form4, 'subject': Ids.english, 'marks': 100});
    await pumpPage(t, s, FillResultsPage(exam: hexOf(idOf(260)), stream: hexOf(Ids.blue), paper: hexOf(idOf(261)), view: 1));
    expect(find.text('Amina'), findsOneWidget);
    expect(find.text('Carol'), findsOneWidget);
    expect(find.text('Brian'), findsNothing, reason: 'Brian does not take English now');
    // with an old mark he is still there, so the mark is not hidden
    insertRow(s.db, 'results', {'student': idOf(302), 'item': idOf(261), 'kind': 2, 'score': 55, 'status': 1, 'updated': now0});
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, FillResultsPage(exam: hexOf(idOf(260)), stream: hexOf(Ids.blue), paper: hexOf(idOf(261)), view: 1));
    expect(find.text('Brian'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

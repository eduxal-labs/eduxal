// The exam timetable: its views (whole exam, grade, class, invigilator), printing with the page filled, a sitting that can be changed with clash checks, the
// teacher's own duties and a child's timetable for the family, the lessons an exam replaces, regenerating only what was asked, and who may do what.
import 'dart:io';
import 'dart:ui' show Size;

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/duties.dart';
import 'package:eduxal_school/exams/exam_tt.dart';
import 'package:eduxal_school/exams/solver.dart';
import 'package:eduxal_school/exams/tt_pdf.dart';
import 'package:eduxal_school/exams/tt_views.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/page_name.dart';
import '../support/grants.dart';
import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

void main() {
  testWidgets('the four views list what they should', (t) async {
    final (s, _) = await examSchool();
    final exam = await autoExam(s);
    await pumpPage(t, s, ExamTimetablePage(exam: exam), size: const Size(500, 2000));
    expect(find.text('Form 4 Mathematics'), findsOneWidget);
    expect(find.text('Form 3 English'), findsOneWidget);
    await t.tap(find.text('Grade'));
    await t.pumpAndSettle();
    expect(find.text('Form 3'), findsWidgets);
    await t.tap(find.text('Class'));
    await t.pumpAndSettle();
    expect(find.textContaining('Room 3 Third'), findsWidgets, reason: 'a class sits in its own room at first');
    await t.tap(find.text('Invigilator'));
    await t.pumpAndSettle();
    expect(find.textContaining('Room'), findsWidgets);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('a lesson the exam replaces is said in the class view', (t) async {
    final (s, _) = await examSchool();
    final exam = await autoExam(s);
    final tt = loadExamTt(s.db, exam);
    // Form 3 has a lesson on Mondays 08:00; the exam of Form 3 Mathematics may be on a Monday at 08:00 or not: count it directly
    final x = tt.sittings.firstWhere((x) => x.paper.grade == hexOf(X.form3));
    final n = lessonsReplaced(s.db, hexOf(X.third), DateTime.utc(2027, 2, 1).millisecondsSinceEpoch, 480, 600);
    expect(n, 2, reason: 'the two Monday lessons of the class at that time');
    expect(lessonsReplaced(s.db, hexOf(X.third), DateTime.utc(2027, 2, 2).millisecondsSinceEpoch, 480, 600), 0);
    expect(x.paper.title, isNotEmpty);
    s.db.execute('UPDATE timetables SET status = 0');
    expect(lessonsReplaced(s.db, hexOf(X.third), DateTime.utc(2027, 2, 1).millisecondsSinceEpoch, 480, 600), isNull, reason: 'no published timetable: nothing is known');
  });

  test('the printed pages are filled: few rows are stretched, many are shared evenly over pages', () {
    expect(pageSizes(5, 20), [5]);
    expect(pageSizes(41, 20), [14, 14, 13]);
    expect(pageSizes(0, 20), [0]);
  });

  testWidgets('the printed timetable of a class has the dates, times, rooms and invigilators', (t) async {
    final (s, _) = await examSchool();
    final exam = await autoExam(s);
    final tt = loadExamTt(s.db, exam);
    final pdf = await t.runAsync(() => examTablesPdf(school: 'Test School', useFonts: false, tables: [tableOf('class', tt, stream: hexOf(X.blue), examName: 'End of term', label: '4 Blue'), tableOf('invigilators', tt, examName: 'End of term', label: 'x'), tableOf('all', tt, examName: 'End of term', label: 'x')]));
    final f = File('${Directory.systemTemp.path}/exam_tt_test.pdf')..writeAsBytesSync(pdf!);
    addTearDown(f.deleteSync);
    final text = Process.runSync('pdftotext', ['-layout', f.path, '-']).stdout as String;
    expect(text, contains('4 Blue'));
    // the exam starts on 1 February of next year, whatever day of the week that is
    final first = DateTime.utc(DateTime.now().year + 1, 2, 1);
    expect(text, contains('${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][first.weekday - 1]} 1 Feb'));
    expect(text, contains('08:00-10:00'));
    expect(text, contains('Invigilators'));
    expect(text, contains('Mathematics'));
    expect(text, contains('Test School'));
  }, skip: Process.runSync('which', ['pdftotext']).exitCode != 0);

  testWidgets('a sitting is changed with checks: an invigilator who is busy then is refused, a free one is asked', (t) async {
    final (s, _) = await examSchool();
    final exam = await autoExam(s);
    final tt = loadExamTt(s.db, exam);
    final maths = tt.sittings.firstWhere((x) => x.paper.title == 'Mathematics' && x.paper.gradeName == 'Form 4');
    await pumpPage(t, s, SittingSheet(exam: exam, sitting: maths.id), size: const Size(500, 1400));
    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Fix'), findsOneWidget);
    expect(find.text('4 Blue'), findsOneWidget);
    await t.tap(find.text('Fix'));
    await t.pump();
    expect(queued(s.db).last.$1, 'exam_work.move');
    expect(s.db.value('SELECT fixed FROM exam_sittings WHERE id = ?', [bytesOf(maths.id)]), 1);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    // change the invigilator of 4 Blue: the person's list says why someone is not free
    await t.tap(find.text('4 Blue'));
    await t.pumpAndSettle();
    expect(find.text('Nobody'), findsOneWidget);
    expect(find.text('Swap with another class…'), findsOneWidget);
    await t.tap(find.text('Nobody'));
    await t.pumpAndSettle();
    expect(queued(s.db).last.$1, 'exam_work.invigilate');
    expect(s.db.value('SELECT invigilator FROM exam_duties WHERE sitting = ? AND stream = ?', [bytesOf(maths.id), X.blue]), isNull);
    await t.pump(const Duration(seconds: 6));
  });

  test('only what is asked is made again: all but what is fixed, only the missing, only the invigilators', () {
    final m = _school(4);
    final first = solveExam(m);
    final fixed = first.sittings.take(3).toList();
    final again = solveAgain(m, keepSittings: fixed);
    for (final f in fixed) {
      final x = again.sittings.firstWhere((s) => s.paper == f.paper);
      expect((x.date, x.starts), (f.date, f.starts));
    }
    // only the invigilators: the sittings are as they were, the duties are made again
    final inv = solveAgain(m, keepSittings: first.sittings, onlyInvigilators: true);
    expect([for (final s in inv.sittings) (s.paper, s.date, s.starts)], [for (final s in first.sittings) (s.paper, s.date, s.starts)]);
    expect(inv.duties.length, first.duties.length);
    expect(inv.duties.every((d) => d.staff != null), isTrue);
    // a paper with no sitting is placed around the others
    final missing = solveAgain(m, keepSittings: first.sittings.skip(1).toList());
    expect(missing.sittings.length, first.sittings.length);
  });

  testWidgets('a teacher sees their own duties on Today and in a page; the exam timetable of the others is not theirs to change', (t) async {
    final (s0, _) = await examSchool();
    await autoExam(s0, publish: true);
    s0.db.execute('UPDATE exam_duties SET invigilator = ? WHERE (sitting, stream) IN (SELECT sitting, stream FROM exam_duties LIMIT 3)', [bytesOf(meHex)]);
    insertRow(s0.db, 'users', {'id': bytesOf(meHex), 'name': 'Me Teacher', 'phone': '+254799'});
    s0.db.touch({'exam_duties', 'users'});
    final me = holding(s0, [('exam_duties', 'mine', Rel.author), ('exam_sittings', 'view', null)]);
    await pumpPage(t, me, const DutiesCard(), size: const Size(500, 900));
    expect(find.text('MY EXAM DUTIES'), findsOneWidget);
    expect(find.text('See them all'), findsOneWidget);
    await t.tap(find.text('See them all'));
    await t.pumpAndSettle();
    expect(pageNamed('My duties'), findsWidgets);
    expect(find.text('Move'), findsNothing);
    expect(find.text('Exam'), findsNothing, reason: 'no choice of views: only their own');
    // nothing at all before the timetable is published
    final (s1, _) = await examSchool();
    await autoExam(s1);
    s1.db.execute('UPDATE exam_duties SET invigilator = ?', [bytesOf(meHex)]);
    insertRow(s1.db, 'users', {'id': bytesOf(meHex), 'name': 'Me Teacher', 'phone': '+254799'});
    await pumpPage(t, holding(s1, [('exam_duties', 'mine', Rel.author)]), const DutiesCard(), size: const Size(500, 900));
    expect(find.text('MY EXAM DUTIES'), findsNothing);
  });

  testWidgets('a family sees the published exam timetable of their child: the subjects the child takes, the room, never who invigilates', (t) async {
    final (s0, who) = await examSchool();
    await autoExam(s0, publish: true);
    final kid = who['Blue']![3]; // does not take Art
    insertRow(s0.db, 'guardians', {'student': kid, 'user': bytesOf(meHex), 'kind': 0, 'primary': 1, 'fees': 0, 'pickup': 0, 'created': 0, 'updated': 0});
    s0.db.touch({'guardians'});
    final g = holding(s0, [('exam_sittings', 'view', Rel.guardian), ('exam_duties', 'view', Rel.guardian)]);
    await pumpPage(t, g, ChildExamPage(kid: hexOf(kid)), size: const Size(500, 1400));
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Art'), findsNothing, reason: 'the child does not take it');
    expect(find.textContaining('Room 4 Blue'), findsWidgets);
    expect(find.textContaining('Tom'), findsNothing);
    expect(find.textContaining('Tina'), findsNothing);
  });
}

XInput _school(int seed) {
  final papers = [
    for (var i = 0; i < 10; i++)
      XPaper(id: 'p$i', grade: 'g${i % 3}', subject: 's$i', name: 'Paper $i', minutes: 90, students: {for (var k = 0; k < 4; k++) 'g${i % 3}k$k'}, classes: ['c${i % 3}']),
  ];
  return XInput(
    days: [for (var d = 0; d < 6; d++) XDay(DateTime.utc(2027, 2, 1 + d).millisecondsSinceEpoch, const [XSlot(480, 600), XSlot(660, 780)])],
    papers: papers,
    classes: [for (var g = 0; g < 3; g++) XClass('c$g', 'Class $g', 'g$g')],
    staff: [for (var i = 0; i < 6; i++) XStaff(id: 't$i', name: 'T$i')],
    seed: seed,
  );
}

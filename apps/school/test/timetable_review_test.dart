// Found in the review of the timetable work: lists hold only the students taught (each of two teachers of a joint subject has their own), a
// teacher of an older school and a guardian see only what is theirs, a joint lesson is one lesson on Today, "Only" says what it does to the
// other days, a kept joint lesson that is no longer whole is placed again, and a subject of the school can be copied and removed.
import 'package:eduxal_core/eduxal_core.dart' show ExSelect;
import 'dart:convert';

import 'package:eduxal_school/content/pins.dart' show classPicks;
import 'package:eduxal_school/data/access.dart' show Rel;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/takes.dart';
import 'package:eduxal_school/screens/children_data.dart' show Kid, weekOf;
import 'package:eduxal_school/screens/classes_data.dart' show pupils, streamSize, subjectHasExams;
import 'package:eduxal_school/screens/exam_marks.dart' show addPaper;
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/screens/subjects.dart';
import 'package:eduxal_school/settings/subjects_grades.dart' show SubjectsGradesPage;
import 'package:eduxal_school/screens/today.dart' show myDay;
import 'package:eduxal_school/timetable/joint_solver.dart';
import 'package:eduxal_school/timetable/rules_page.dart';
import 'package:eduxal_school/timetable/solver.dart';
import 'package:eduxal_school/timetable/tt_data.dart' as tt;
import 'package:eduxal_school/ui/scope.dart';
import 'package:material_ui/material_ui.dart' show Builder, Key, Size, SizedBox, Text, TextButton;
import 'package:flutter_test/flutter_test.dart';

import 'solver_test.dart' show bells;
import 'support/grants.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

final amina = idOf(301), brian = idOf(302), carol = idOf(303);

/// Three students in Blue: Amina has Computer with Ben, Brian Computer with Beth, Carol has not chosen.
Future<SchoolCtx> withStudents({bool owner = true}) async {
  final s = await timetableSchool(owner: owner);
  var n = 0;
  for (final (id, name) in [(amina, 'Amina'), (brian, 'Brian'), (carol, 'Carol')]) {
    insertRow(s.db, 'students', {'id': id, 'name': name, 'number': ++n, 'gender': 0, 'created': now0, 'updated': now0});
    insertRow(s.db, 'placements', {'stream': Ids.blue, 'student': id, 'joined': now0, 'left': null});
  }
  insertRow(s.db, 'joint_students', {'joint': Ids.joint, 'student': amina, 'member': Ids.mComputer1, 'created': now0});
  insertRow(s.db, 'joint_students', {'joint': Ids.joint, 'student': brian, 'member': Ids.mComputer2, 'created': now0});
  return s;
}

String alloc(SchoolCtx s, List<int> stream, List<int> member) =>
    hexOf(s.db.value('SELECT id FROM allocations WHERE stream = ? AND member = ?', [stream, member]));

void main() {
  testWidgets('work lists hold only who is taught: two teachers of one subject each have their own students', (t) async {
    await startShellTests(t);
    final s = await withStudents();
    final blue = hexOf(Ids.blue), ben = alloc(s, Ids.blue, Ids.mComputer1), beth = alloc(s, Ids.blue, Ids.mComputer2);
    List<String> names(String a, {String? item}) => [for (final p in pupils(s.db, s.access, blue, allocation: a, item: item)) p.name];
    expect(names(ben), ['Amina']);
    expect(names(beth), ['Brian']);
    expect(streamSize(s.db, blue, allocation: ben), 1);
    expect(streamSize(s.db, blue), 3);
    final maths = hexOf(s.db.value('SELECT id FROM allocations WHERE stream = ? AND subject = ?', [Ids.blue, Ids.maths]));
    expect(names(maths), ['Amina', 'Brian', 'Carol'], reason: 'a compulsory subject: the whole class');
    // printed papers are for the same students
    insertRow(s.db, 'assessments', {'id': idOf(320), 'allocation': bytesOf(ben), 'item': idOf(321), 'title': 'Quiz', 'marks': 10, 'created': now0});
    expect([for (final p in classPicks(s.db, blue, '4 Blue', item: hexOf(idOf(320)))) p.name], ['Amina']);
    // a mark from before is never hidden
    insertRow(s.db, 'results', {'student': carol, 'item': idOf(320), 'kind': 0, 'score': 7, 'status': 1, 'updated': now0});
    expect(names(ben, item: hexOf(idOf(320))), ['Amina', 'Carol']);
  });

  testWidgets('a subject without exams is not offered for exams or work', (t) async {
    await startShellTests(t);
    final s = await withStudents();
    expect(subjectHasExams(s.db, hexOf(Ids.swim)), isFalse);
    expect(subjectHasExams(s.db, hexOf(Ids.maths)), isTrue);
    insertRow(s.db, 'exams', {'id': idOf(260), 'name': 'End', 'term': Ids.term, 'starts': now0, 'ends': now0, 'status': 0, 'created': now0, 'updated': now0});
    final exam = s.db.first('SELECT * FROM exams')!;
    await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => addPaper(c, exam: exam), child: const Text('go'))), size: const Size(1280, 900));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.byType(ExSelect<String>));
    await t.pumpAndSettle();
    expect(find.textContaining('English'), findsWidgets, reason: 'the list of papers is open');
    expect(find.textContaining('Swimming'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a line that comes with being a teacher does not open the whole timetable; a real permission does', (t) async {
    await startShellTests(t);
    final s = await timetableSchool(owner: false);
    insertRow(s.db, 'teachers', {'user': bytesOf(meHex), 'created': now0});
    insertRow(s.db, 'staff', {'user': bytesOf(meHex), 'title': 'Teacher', 'status': 0, 'created': now0, 'updated': now0});
    s.db.execute('UPDATE allocations SET teacher = ? WHERE teacher = ? AND member IS NULL', [bytesOf(meHex), Ids.tina]);
    final teacher = holding(s, [('slots', 'view', Rel.teacher)]);
    expect(mayReadWholeTimetable(teacher), isFalse, reason: 'schools made before this give every teacher that line');
    expect(mayReadWholeTimetable(holding(s, [('slots', 'view', null)])), isTrue);
    expect(mayReadWholeTimetable(holding(s, [('slots', 'view', Rel.guardian)])), isFalse);
    await pumpPage(t, teacher, TimetablePage(id: hexOf(Ids.tt)), size: const Size(1280, 800));
    expect(find.text('Grades'), findsNothing);
    expect(find.text('English'), findsOneWidget, reason: 'their own lesson');
    expect(find.text('Mathematics'), findsNothing, reason: 'nobody else\'s');
    expect(t.takeException(), isNull);
  });

  for (final (size, text) in [(const Size(1280, 800), 1.0), (const Size(320, 640), 2.0)]) {
    testWidgets('a guardian sees the week of their child with only the subjects taken (${size.width.round()})', (t) async {
      await startShellTests(t);
      final s0 = await withStudents(owner: false);
      insertRow(s0.db, 'guardians', {'student': amina, 'user': bytesOf(meHex), 'kind': 0, 'created': now0});
      s0.db.execute('UPDATE subjects SET optional = 1 WHERE id = ?', [Ids.english]);
      final s = holding(s0, [('slots', 'view', Rel.guardian)]);
      final book = tt.TtBook.load(s.db, hexOf(Ids.tt), weekdays: const [1, 2, 3, 4, 5], student: hexOf(amina));
      final blue = [for (final l in book.lessons) if (l.streams.contains(hexOf(Ids.blue))) l];
      expect({for (final l in blue) for (final x in l.subjects) book.subjectName(x)}, {'Mathematics', 'Swimming', 'Computer'}, reason: 'no English (optional, not chosen), and of ABC only Computer');
      expect({for (final l in blue) if (l.isJoint) for (final x in l.teachers) book.teacherName(x)}, {'Ben Kiprop'}, reason: 'her teacher of it, not the other one');
      await pumpPage(t, s, TimetablePage(id: hexOf(Ids.tt)), size: size, text: text);
      expect(find.text('Full'), findsNothing);
      expect(find.text('Amina'), findsWidgets);
      expect(find.text('English'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the child\'s week shows a joint lesson once, with the member they take', (t) async {
    await startShellTests(t);
    final s = await withStudents();
    final kid = Kid(hexOf(amina), 'Amina', 1, hexOf(Ids.blue), hexOf(Ids.form4), 'Form 4', '4 Blue', null, hexOf(Ids.upper));
    final joint = weekOf(s.db, kid).slots.where((x) => x.day == 3 && x.starts == 480).toList();
    expect(joint.length, 1);
    expect(Takes.of(s.db).attends(hexOf(amina), hexOf(Ids.computer), hexOf(Ids.mComputer1)), isTrue);
    expect(Takes.of(s.db).attends(hexOf(amina), hexOf(Ids.computer), hexOf(Ids.mComputer2)), isFalse, reason: 'the other teacher\'s lesson is not hers');
  });

  testWidgets('on Today a joint lesson of three classes is one lesson', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    s.db.execute('UPDATE slots SET day = ? WHERE day = 1', [DateTime.now().weekday == 1 ? 1 : DateTime.now().weekday + 100]);
    s.db.execute('UPDATE slots SET day = 0 WHERE day < 100 AND ? <> 1', [DateTime.now().weekday]);
    s.db.execute('UPDATE slots SET day = day - 100 WHERE day > 100');
    final mine = {for (final r in s.db.select('SELECT id FROM allocations WHERE member = ?', [Ids.mArabic])) hexOf(r['id'])};
    final day = myDay(s.db, mine);
    expect(day.length, 1);
    for (final c in ['Blue', 'Green', 'Yellow']) {
      expect(day.single.title, contains(c));
    }
  });

  testWidgets('when another day says Only, a free day says that nothing goes on it, and can be allowed', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    await pumpPage(t, s, RulesPage(teacher: hexOf(Ids.tom)), size: const Size(1280, 800));
    await t.tap(find.text('Only'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tue'));
    await t.pumpAndSettle();
    expect(find.text('No rule for this day: lessons can go at any time.'), findsNothing);
    expect(find.textContaining('nothing goes on this day'), findsOneWidget);
    await t.tap(find.text('Allow the whole day'));
    await t.pumpAndSettle();
    expect(find.text('Tue •'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  test('a kept joint lesson that a new class is missing from is placed again, whole', () {
    final p = bells('p');
    final j = TtJoint(
      id: 'abc',
      name: 'ABC',
      weekly: 2,
      doubles: 0,
      allocations: [
        for (final c in ['a', 'b', 'c'])
          for (final m in ['x', 'y']) TtAllocation(id: '$c-$m', stream: c, subject: m, teacher: 't$m', weekly: 0),
      ],
    );
    final first = p.firstWhere((x) => x.kind == 0).id;
    TtPlacement kept(String c, String m, int day) => TtPlacement(stream: c, day: day, period: first, span: 1, allocation: '$c-$m');
    final input = TtInput(
      streams: [for (final c in ['a', 'b', 'c']) TtStream(c, p)],
      allocations: j.allocations,
      // Monday is from before class c joined; Tuesday is whole
      keep: [
        for (final c in ['a', 'b'])
          for (final m in ['x', 'y']) kept(c, m, 1),
        for (final c in ['a', 'b', 'c'])
          for (final m in ['x', 'y']) kept(c, m, 2),
      ],
      budgetMs: 5000,
    );
    final r = solveWithJoints(input, [j]);
    final at = <String, Set<String>>{};
    for (final x in r.placements) {
      (at['${x.day}|${x.period}'] ??= {}).add(x.allocation);
    }
    expect(at.length, 2, reason: 'two lessons a week');
    expect(at.values.every((v) => v.length == 6), isTrue, reason: 'each with every class and member');
    expect(at.keys.any((k) => k == '2|$first'), isTrue, reason: 'the whole one stayed where it was');
    expect(r.unplaced, isEmpty);
  });

  testWidgets('a subject of the school is copied to other grades and removed, from its row', (t) async {
    await startShellTests(t);
    final s = await withStudents();
    await pumpPage(t, s, SubjectsGradesPage(open: hexOf(Ids.form4)), size: const Size(1280, 1400));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('More about Swimming'));
    await t.pumpAndSettle();
    for (final x in ['Copy to other grades', 'Remove']) {
      expect(find.text(x), findsOneWidget, reason: x);
    }
    await t.tap(find.text('Copy to other grades'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_to')));
    await t.pumpAndSettle();
    await t.tap(find.text('Form 3').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_to')));
    await t.pumpAndSettle();
    await t.tap(find.text('Copy').last);
    await t.pumpAndSettle();
    final there = s.db.first("SELECT own, exams, colour FROM subjects WHERE name = 'Swimming' AND grade = ?", [Ids.form3]);
    expect(there?['own'], 1);
    expect(there?['exams'], 0);
    // still taught in Blue: it says so and stays
    await t.tap(find.byTooltip('More about Swimming'));
    await t.pumpAndSettle();
    await t.tap(find.text('Remove'));
    await t.pumpAndSettle();
    expect(s.db.count('SELECT count(*) FROM subjects WHERE id = ?', [Ids.swim]), 1);
    s.db.execute('DELETE FROM allocations WHERE subject = ?', [Ids.swim]);
    await t.pump(const Duration(seconds: 8));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('More about Swimming'));
    await t.pumpAndSettle();
    await t.tap(find.text('Remove'));
    await t.pumpAndSettle();
    await t.tap(find.text('Remove').last);
    await t.pumpAndSettle();
    expect(s.db.count('SELECT count(*) FROM subjects WHERE id = ?', [Ids.swim]), 0);
    final queued = [for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0')) jsonDecode(r['values'] as String)];
    expect(queued.length, 2, reason: 'the copy and the removal wait to be sent');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('a student in no class shows no subjects; one with no choice in a joint subject says so', (t) async {
    await startShellTests(t);
    final s = await withStudents();
    await pumpPage(t, s, StudentSubjects(student: hexOf(carol)), size: const Size(390, 1600));
    expect(find.text('No choice yet in ABC'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    s.db.execute('UPDATE placements SET "left" = ? WHERE student = ?', [now0, carol]);
    await pumpPage(t, s, StudentSubjects(student: hexOf(carol)));
    expect(find.text('Mathematics'), findsNothing, reason: 'not the subjects of whatever grade comes first');
    expect(t.takeException(), isNull);
  });
}

// The work pages and the subjects each student takes, together: a piece of work is for the students who TAKE the subject (an optional one, or the
// member of a joint subject they have), counted, listed, printed, scanned and marked as such; someone who stopped taking it but has a paper, a page
// or a mark of it is still shown; a subject the school made without exams has no work.
import 'package:eduxal_school/content/pins.dart' show classPicks;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/takes.dart';
import 'package:eduxal_school/screens/classes_data.dart';

import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/state.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

final item = hexOf(cid(70));
final alloc = hexOf(cid(40));
final maths = hexOf(cid(30));
const _all = [('assessments', 'list'), ('assessments', 'view'), ('assessments', 'create'), ('homeworks', 'set'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'absent'), ('results', 'accept')];

/// Five students in Blue; Mathematics is optional and students 1, 2 and 3 take it; a quiz that is the same for everyone.
Future<SchoolCtx> optionalSchool({bool online = true}) async {
  final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 5, boys: 0, history: false);
  s.sync.onlineNow.value = online;
  final now = DateTime.now().millisecondsSinceEpoch;
  s.db.execute('UPDATE subjects SET optional = 1 WHERE id = ?', [cid(30)]);
  for (final i in [0, 1, 2]) {
    ins(s.db, 'takes', {'student': cid(100 + i), 'subject': cid(30), 'created': now});
  }
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': 20, 'due': now + day, 'created': now, 'updated': now, 'shared': 1, 'accepted': now, 'list': '[["aa","bb"]]'});
  return s;
}

List<String> names(Iterable<dynamic> xs) => [for (final x in xs) x.name as String];

void main() {
  test('the takers of a piece of work are those who take its subject; the whole class when it is compulsory', () async {
    final s = await optionalSchool();
    final takes = takersOfWork(s.db, item)!;
    expect([for (var i = 0; i < 5; i++) takes(hexOf(cid(100 + i)))], [true, true, true, false, false]);
    expect(streamSize(s.db, stream), 5, reason: 'the class is five');
    expect(streamSize(s.db, stream, allocation: alloc), 3, reason: 'its subject is taken by three');
    s.db.execute('UPDATE subjects SET optional = NULL WHERE id = ?', [cid(30)]);
    expect(takersOfWork(s.db, item), isNull, reason: 'compulsory: everyone');
    expect(streamSize(s.db, stream, allocation: alloc), 5);
  });

  test('counts, lists, print and scan list the three; a fourth who starts later is added; one who stops is still shown with what they have', () async {
    final s = await optionalSchool();
    expect(names(pupils(s.db, s.access, stream, allocation: alloc, item: item)), ['Student 1', 'Student 2', 'Student 3']);
    expect(names(classPicks(s.db, stream, 'Blue', item: item)), ['Student 1', 'Student 2', 'Student 3'], reason: 'printing and composing');
    final w = workById(s.db, s.access, item)!;
    expect(workState(s.db, w).rows.length, 3, reason: 'the work page');
    expect(workState(s.db, w).progress.present, 3);
    // a fourth starts taking it
    ins(s.db, 'takes', {'student': cid(103), 'subject': cid(30), 'created': 1});
    expect(workState(s.db, w).rows.length, 4);
    // the first stops, and has a paper and a mark: still shown. The fifth never took it and has nothing.
    s.db.execute('DELETE FROM takes WHERE student = ?', [cid(100)]);
    expect(workState(s.db, w).rows.length, 3, reason: 'stopped, nothing of it: gone from the list');
    ins(s.db, 'picks', {'student': cid(100), 'item': cid(70), 'list': '[["aa","bb"]]', 'created': 1, 'accepted': 1, 'updated': 1});
    expect(names(workState(s.db, w).rows.map((r) => (name: r.name))), contains('Student 1'), reason: 'a paper keeps them');
    s.db.execute('DELETE FROM picks WHERE student = ?', [cid(100)]);
    ins(s.db, 'results', {'student': cid(100), 'item': cid(70), 'kind': 0, 'score': 14, 'status': 1, 'updated': 1});
    final rows = workState(s.db, w).rows;
    expect(rows.length, 4);
    expect(rows.firstWhere((r) => r.name == 'Student 1').score, 14, reason: 'the mark stays and shows');
    expect(rows.any((r) => r.name == 'Student 5'), isFalse);
    expect(rows.firstWhere((r) => r.name == 'Student 1').stopped, isTrue, reason: 'and is said to have stopped');
    expect(rows.where((r) => r.stopped).length, 1);
    // whole-class print leaves out who stopped; choosing them prints theirs
    expect(names(classPicks(s.db, stream, 'Blue', item: item, kept: false)), ['Student 2', 'Student 3', 'Student 4']);
    // a page of the one who stopped keeps them in the scan lists too
    expect(names(pupils(s.db, s.access, stream, allocation: alloc, item: item)), ['Student 1', 'Student 2', 'Student 3', 'Student 4']);
  });

  test('one who stopped with only a paper is not waited for; what they handed in counts', () async {
    final s = await optionalSchool();
    final w = workById(s.db, s.access, item)!;
    // Student 4 does not take it (any more) but has a paper; the three who do have their marks.
    ins(s.db, 'picks', {'student': cid(103), 'item': cid(70), 'list': '[["aa","bb"]]', 'created': 1, 'accepted': 1, 'updated': 1});
    for (final i in [0, 1, 2]) {
      ins(s.db, 'results', {'student': cid(100 + i), 'item': cid(70), 'kind': 0, 'score': 10, 'status': 1, 'updated': 1});
    }
    var st = workState(s.db, w);
    expect(st.rows.length, 4, reason: 'still shown');
    expect(st.progress.present, 3);
    expect(st.status, WorkStatus.done, reason: 'nobody else is waited for');
    expect(st.rows.where((r) => Show.matches(Show.notScanned, r)), isEmpty);
    ins(s.db, 'results', {'student': cid(103), 'item': cid(70), 'kind': 0, 'score': 20, 'status': 1, 'updated': 1});
    st = workState(s.db, w);
    expect(st.progress.present, 4);
    expect(st.progress.average, 12.5, reason: 'a mark they have counts');
  });

  test('every class of the school is offered with how many take the subject there', () async {
    final s = await optionalSchool();
    ins(s.db, 'subjects', {'id': cid(33), 'grade': cid(10), 'name': 'English', 'position': 2});
    ins(s.db, 'allocations', {'id': cid(41), 'stream': cid(20), 'subject': cid(33), 'teacher': bytesOf(me), 'weekly': 4, 'doubles': 0});
    expect({for (final t in makeable(s.db, s.access)) t.subjectName: t.size}, {'Mathematics': 3, 'English': 5});
  });

  testWidgets('the work page shows the three, "x of 3", and an absent mark for a taker only', (t) async {
    final s = await optionalSchool();
    ins(s.db, 'absences', {'student': cid(101), 'item': cid(70), 'staff': cid(3), 'created': 1});
    await pumpPage(t, s, WorkPage(item: item), size: const Size(390, 1200), settle: false);
    await t.pump(const Duration(milliseconds: 400));
    for (final n in ['Student 1', 'Student 2', 'Student 3']) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.text('Student 4'), findsNothing);
    expect(find.text('Student 5'), findsNothing);
    expect(find.textContaining('of 2 complete'), findsOneWidget, reason: 'three takers, one absent: two sat it');
    expect(t.takeException(), isNull);
  });

  test('a joint subject: two members of one subject divide the students; the one with no choice yet is in none', () async {
    final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: 5, boys: 0, history: false);
    final now = DateTime.now().millisecondsSinceEpoch;
    ins(s.db, 'subjects', {'id': cid(31 + 100), 'grade': cid(10), 'name': 'Arabic', 'position': 2});
    ins(s.db, 'subjects', {'id': cid(132), 'grade': cid(10), 'name': 'Business', 'position': 3});
    ins(s.db, 'joints', {'id': cid(150), 'grade': cid(10), 'name': 'ABC', 'weekly': 3, 'doubles': 0, 'created': now, 'updated': now});
    ins(s.db, 'joint_classes', {'joint': cid(150), 'stream': cid(20), 'created': now});
    ins(s.db, 'joint_members', {'id': cid(151), 'joint': cid(150), 'subject': cid(131), 'teacher': cid(3), 'created': now});
    ins(s.db, 'joint_members', {'id': cid(152), 'joint': cid(150), 'subject': cid(131), 'teacher': bytesOf(me), 'created': now});
    ins(s.db, 'joint_members', {'id': cid(153), 'joint': cid(150), 'subject': cid(132), 'teacher': cid(3), 'created': now});
    for (final (a, m) in [(160, 151), (161, 152), (162, 153)]) {
      ins(s.db, 'allocations', {'id': cid(a), 'stream': cid(20), 'subject': cid(m == 153 ? 132 : 131), 'teacher': m == 152 ? bytesOf(me) : cid(3), 'weekly': 0, 'doubles': 0, 'member': cid(m)});
    }
    for (final (st, m) in [(0, 151), (1, 152), (2, 153), (3, 151)]) {
      ins(s.db, 'joint_students', {'joint': cid(150), 'student': cid(100 + st), 'member': cid(m), 'created': now});
    }
    // student 5 (index 4) has no choice yet
    final a1 = takersOf(s.db, hexOf(cid(160)))!, a2 = takersOf(s.db, hexOf(cid(161)))!, bu = takersOf(s.db, hexOf(cid(162)))!;
    List<int> who(bool Function(String) f) => [for (var i = 0; i < 5; i++) if (f(hexOf(cid(100 + i)))) i];
    expect(who(a1), [0, 3], reason: 'the first Arabic teacher has two');
    expect(who(a2), [1], reason: 'the second has one, though it is the same subject');
    expect(who(bu), [2]);
    expect(streamSize(s.db, stream, allocation: hexOf(cid(160))), 2);
    // work for the second member is for student 2 only
    ins(s.db, 'assessments', {'id': cid(71), 'allocation': cid(161), 'item': cid(31), 'kind': 0, 'title': 'Arabic quiz', 'marks': 10, 'created': now, 'updated': now, 'shared': 0, 'accepted': now});
    expect(names(pupils(s.db, s.access, stream, allocation: hexOf(cid(161)), item: hexOf(cid(71)))), ['Student 2']);
    // a member of the same subject for another student changes nothing for them
    s.db.execute('UPDATE joint_students SET member = ? WHERE student = ?', [cid(152), cid(103)]);
    expect(who(takersOf(s.db, hexOf(cid(161)))!), [1, 3]);
    expect(who(takersOf(s.db, hexOf(cid(160)))!), [0]);
  });

  test('a subject the school made without exams has no work to make; one with exams is offered', () async {
    final s = await optionalSchool();
    expect(makeable(s.db, s.access), isNotEmpty);
    expect(mayMakeAny(s.db, s.access), isTrue);
    s.db.execute('UPDATE subjects SET own = 1, exams = 0 WHERE id = ?', [cid(30)]);
    expect(makeable(s.db, s.access), isEmpty, reason: 'clubs and the like have no assessments');
    expect(mayMakeAny(s.db, s.access), isFalse);
    s.db.execute('UPDATE subjects SET exams = 1 WHERE id = ?', [cid(30)]);
    expect(makeable(s.db, s.access).single.size, 3, reason: 'and the class shows the three who take it');
  });
}

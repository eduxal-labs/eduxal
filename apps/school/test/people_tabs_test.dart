// The tabs of a person's page: which tabs a teacher, other staff, a guardian and somebody who is several have, and which of them a viewer may
// see; and what each tab holds (classes, work and marks to give, departments, attendance and leave, pay, documents, roles and access, children,
// fees, notices).
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/people/family_tabs.dart';
import 'package:eduxal_school/people/person_facts.dart';
import 'package:eduxal_school/people/staff_tabs.dart';
import 'package:eduxal_school/people/teacher_tabs.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m hide Icons;

import 'support/harness.dart' show pumpPage;
import 'support/people_school.dart';

List<String> keysOf(SchoolCtx s, String user) => [for (final t in personTabs(s, readFacts(s.db, user))) t.key];

Future<void> show(WidgetTester t, SchoolCtx s, Widget tab, {Size size = const Size(390, 844), double text = 1}) async {
  await pumpPage(t, s, m.Material(child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: tab)), size: size, text: text);
  await t.pump(const Duration(seconds: 5));
}

void main() {
  group('which tabs', () {
    testWidgets('a teacher has the teaching tabs, each once, for the owner', (t) async {
      final s = await peopleSchool(viewer: 'owner');
      expect(keysOf(s, teacher), ['overview', 'classes', 'timetable', 'work', 'departments', 'leave', 'pay', 'docs', 'access']);
      expect(personTabLabel('departments', facts: readFacts(s.db, teacher)), 'Departments and specialties');
    });

    testWidgets('other staff have no teaching tabs, and their duties instead', (t) async {
      final s = await peopleSchool(viewer: 'owner');
      expect(keysOf(s, bursar), ['overview', 'departments', 'duties', 'leave', 'pay', 'access']);
      expect(personTabLabel('departments', facts: readFacts(s.db, bursar)), 'Departments');
    });

    testWidgets('a guardian has the family tabs only', (t) async {
      final s = await peopleSchool(viewer: 'owner');
      expect(keysOf(s, guardian), ['overview', 'children', 'fees', 'notices', 'access']);
      expect(personTabLabel('access', facts: readFacts(s.db, guardian)), 'Access', reason: 'a guardian has no roles to speak of');
    });

    testWidgets('somebody who is a teacher and a guardian has the tabs of both, each once', (t) async {
      final s = await peopleSchool(viewer: 'owner');
      final keys = keysOf(s, both);
      expect(keys.toSet().length, keys.length, reason: 'no tab twice');
      expect(keys, containsAll(['overview', 'classes', 'timetable', 'work', 'departments', 'children', 'fees', 'notices', 'leave', 'pay', 'docs', 'access']));
      expect(personTabLabel('access', facts: readFacts(s.db, both)), 'Roles and access');
    });

    testWidgets('a head sees the person but not their pay', (t) async {
      final s = await peopleSchool(viewer: 'head');
      expect(keysOf(s, teacher), isNot(contains('pay')));
      expect(keysOf(s, teacher), containsAll(['classes', 'work', 'leave', 'access']));
    });

    testWidgets('a bursar sees pay, and not the teacher\'s work or timetable', (t) async {
      final s = await peopleSchool(viewer: 'bursar');
      final keys = keysOf(s, teacher);
      expect(keys, contains('pay'));
      expect(keys, isNot(contains('work')));
      expect(keys, isNot(contains('timetable')));
    });

    testWidgets('a teacher looking at a colleague sees the colleague\'s classes, and neither pay nor work', (t) async {
      final s = await peopleSchool(viewer: 'teacher');
      expect(keysOf(s, both), isNot(anyOf(contains('pay'), contains('work'))));
      expect(keysOf(s, both), contains('classes'));
    });

    testWidgets('a teacher\'s own page has their pay, their work and their timetable', (t) async {
      final s = await peopleSchool(viewer: 'teacher');
      expect(keysOf(s, teacher), containsAll(['timetable', 'work', 'pay', 'docs', 'access']));
    });

    testWidgets('fees and notices of a guardian need the right to see them', (t) async {
      final s = await peopleSchool(viewer: 'teacher');
      expect(keysOf(s, guardian), ['overview', 'children']);
      expect(keysOf(s, guardian), isNot(anyOf(contains('fees'), contains('notices'))));
    });
  });

  group('a teacher', () {
    testWidgets('Classes and subjects: what they teach and the class they lead', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonClasses(user: teacher, name: 'Mary Teacher'));
      expect(find.text('CLASS TEACHER OF'), findsOneWidget);
      expect(find.textContaining('Mathematics · 7 Blue'), findsOneWidget);
      expect(find.textContaining('English · 7 Red'), findsOneWidget);
      expect(find.text('7 lessons a week in all'), findsOneWidget);
      expect(find.textContaining('4 lessons a week'), findsOneWidget);
    });

    testWidgets('Classes and subjects: a person who teaches nothing is told so', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonClasses(user: bursar, name: 'Peter Bursar'));
      expect(find.text('Teaches no class yet.'), findsOneWidget);
    });

    testWidgets('Work: marks still to give, and the topics their work covers', (t) async {
      final s = await peopleSchool(kidsInClass: 6);
      await show(t, s, PersonWork(user: teacher));
      // the midterm paper of Mathematics in 7 Blue: 6 students, 2 marks in
      expect(find.text('EXAM MARKS TO GIVE'), findsOneWidget);
      expect(find.text('4 to give'), findsOneWidget);
      expect(find.textContaining('Midterm'), findsOneWidget);
      // the test: 4 of 6 marked; the homework: nobody has a mark
      expect(find.text('2 to mark'), findsOneWidget);
      expect(find.text('6 to mark'), findsOneWidget);
      // one topic of four is covered
      expect(find.textContaining('1 of 4 topics covered'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
    });

    testWidgets('Work: nothing owed is said as done, and a person with no work has one line', (t) async {
      final s = await peopleSchool(kidsInClass: 2);
      await show(t, s, PersonWork(user: teacher));
      expect(find.text('Done'), findsOneWidget, reason: 'both students have a midterm mark');
      expect(find.text('STILL TO MARK'), findsOneWidget, reason: 'the homework has no marks');
      await show(t, s, PersonWork(user: bursar));
      expect(find.text('No work set and no exam marks to give.'), findsOneWidget);
    });

    testWidgets('Work: the live lessons an online teacher has taught', (t) async {
      final s = await peopleSchool(kidsInClass: 2);
      final now = DateTime.now().millisecondsSinceEpoch;
      for (var i = 0; i < 7; i++) {
        put(s.sync.db, 'meetings', {'id': pid(300 + i), 'stream': pid(20), 'teacher': bytesOf(teacher), 'kind': 0, 'starts': now - (i + 1) * dayMs, 'ends': now - (i + 1) * dayMs + 3600000, 'status': 2, 'began': now - (i + 1) * dayMs, 'ended': i < 6 ? now - (i + 1) * dayMs + 3000000 : null, 'created': now, 'updated': now});
      }
      s.db.touch({'meetings'});
      await show(t, s, PersonWork(user: teacher));
      expect(find.text('LESSONS TAUGHT'), findsOneWidget);
      expect(find.text('6'), findsWidgets, reason: 'six were held, the seventh has not ended');
    });

    testWidgets('Departments and specialties', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonDepartments(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)));
      expect(find.text('Sciences'), findsOneWidget);
      expect(find.text('Head of the department'), findsOneWidget);
      expect(find.text('SPECIALTIES'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
      await show(t, s, PersonDepartments(user: bursar, name: 'Peter Bursar', facts: readFacts(s.db, bursar)));
      expect(find.text('Not in a department.'), findsOneWidget);
      expect(find.text('SPECIALTIES'), findsNothing, reason: 'only a teacher has specialties');
    });
  });

  group('staff', () {
    testWidgets('Attendance and leave: status, registers taken', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonLeave(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)));
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('REGISTERS TAKEN'), findsOneWidget);
      expect(find.textContaining('Blue'), findsWidgets);
      await show(t, s, PersonLeave(user: bursar, name: 'Peter Bursar', facts: readFacts(s.db, bursar)));
      expect(find.text('On leave'), findsOneWidget);
      expect(find.text('REGISTERS TAKEN'), findsNothing, reason: 'they take none and are not a teacher');
      expect(find.text('Change'), findsOneWidget, reason: 'the owner may change the status');
    });

    testWidgets('Pay of somebody else: the pay the school set, for those who keep it', (t) async {
      final s = await peopleSchool(viewer: 'bursar');
      await show(t, s, PersonPay(user: teacher, name: 'Mary Teacher'));
      expect(find.text('Basic pay'), findsOneWidget);
      expect(find.text('Not set'), findsOneWidget);
      expect(find.text('Set pay'), findsOneWidget);
    });

    testWidgets('Documents and ID: the licence of a teacher; nothing for others', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonDocs(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)));
      expect(find.text('TSC-4471'), findsOneWidget);
      expect(find.text('Change the licence'), findsOneWidget);
      await show(t, s, PersonDocs(user: bursar, name: 'Peter Bursar', facts: readFacts(s.db, bursar)));
      expect(find.text('Nothing is kept here for them.'), findsOneWidget);
    });

    testWidgets('Roles and access: in the app, and the roles they hold', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonAccess(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)));
      expect(find.text('Uses the app'), findsOneWidget);
      expect(find.text('Class teacher'), findsOneWidget);
      expect(find.text('Send again'), findsNothing);
      await show(t, s, PersonAccess(user: newcomer, name: 'Nia Newcomer', facts: readFacts(s.db, newcomer)));
      expect(find.text('Invited, not in yet'), findsOneWidget);
      expect(find.text('Send again'), findsOneWidget);
      expect(find.text('No role yet.'), findsOneWidget);
    });

    testWidgets('Duties of other staff with none given', (t) async {
      final s = await peopleSchool();
      await show(t, s, const PersonDuties(user: '000000000000000000000004'));
      expect(find.text('No duties are given to them.'), findsOneWidget);
    });
  });

  group('a guardian', () {
    testWidgets('Children: each with how they are related and what the guardian does for them', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonChildren(user: guardian));
      expect(find.text('Student 1'), findsOneWidget);
      expect(find.text('Student 2'), findsOneWidget);
      expect(find.text('First contact'), findsOneWidget);
      expect(find.text('Pays fees'), findsOneWidget);
      expect(find.text('Picks up'), findsOneWidget);
      expect(find.textContaining('Mother'), findsWidgets);
    });

    testWidgets('Fees and payments: what is owed for their children and what was paid', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonFees(user: guardian));
      // 50,000 billed, 5,000 waived, 10,000 settled: 35,000 owed for Student 1
      expect(find.textContaining('35,000'), findsWidgets);
      expect(find.text('Paid up'), findsOneWidget, reason: 'Student 2 owes nothing');
      expect(find.text('LATEST PAYMENTS'), findsOneWidget);
      expect(find.textContaining('10,000'), findsWidgets);
    });

    testWidgets('Notices: what was sent to guardians, read or not', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonNotices(user: guardian));
      expect(find.text('Sports day'), findsOneWidget);
      expect(find.text('Fees reminder'), findsOneWidget);
      expect(find.text('Staff meeting'), findsNothing, reason: 'it was for staff');
      expect(find.text('Not read'), findsOneWidget);
      expect(find.textContaining('Read '), findsOneWidget);
      expect(find.textContaining('1 NOT READ'), findsOneWidget);
    });

    testWidgets('a person with no child gets one line on each family tab', (t) async {
      final s = await peopleSchool();
      await show(t, s, PersonChildren(user: bursar));
      expect(find.text('No child is linked to them.'), findsOneWidget);
    });
  });

  group('looks right', () {
    for (final (w, h, text) in [(320.0, 640.0, 1.0), (390.0, 844.0, 2.0), (1280.0, 800.0, 1.0)]) {
      testWidgets('every tab at ${w.toInt()} wide, text $text: no overflow', (t) async {
        final s = await peopleSchool();
        for (final tab in [
          PersonClasses(user: teacher, name: 'Mary Teacher'),
          PersonWork(user: teacher),
          PersonDepartments(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)),
          PersonLeave(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)),
          PersonDocs(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)),
          PersonAccess(user: teacher, name: 'Mary Teacher', facts: readFacts(s.db, teacher)),
          PersonChildren(user: guardian),
          PersonFees(user: guardian),
          PersonNotices(user: guardian),
        ]) {
          await show(t, s, tab, size: Size(w, h), text: text);
          expect(t.takeException(), isNull, reason: '${tab.runtimeType}');
        }
      });
    }
  });
}

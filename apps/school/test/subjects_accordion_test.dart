// Settings > Academics > Subjects: the grades of the school listed and closed, a tap opens one to its subjects (changed right there) and closes
// the one that was open; no tabs of grades; a line on a closed grade says what it has; a + adds to the open grade; nobody sees a button they may not use.
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/subjects.dart' show GradeSubjects;
import 'package:eduxal_school/settings/subjects_grades.dart';
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:flutter/painting.dart' show Size;
import 'package:flutter/widgets.dart' show Key, SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/grants.dart';
import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/tt_school.dart';

String _id(dynamic b) => hexOf(b);

void main() {
  for (final (label, size, text) in [('phone 390', const Size(390, 844), 1.0), ('narrow 320, big text', const Size(320, 640), 2.0), ('wide 1280', const Size(1280, 800), 1.0)]) {
    testWidgets('the grades are closed; one opens at a time; no tabs ($label)', (t) async {
      await startShellTests(t);
      final s = await timetableSchool();
      await pumpPage(t, s, const SubjectsGradesPage(), size: size, text: text);
      expect(find.byType(GradeCard), findsNWidgets(2));
      expect(find.byType(GradeSubjects), findsNothing, reason: 'all closed at first');
      expect(find.text('Swimming'), findsNothing);
      expect(find.byType(Segments<String>), findsNothing, reason: 'no tabs of grades');
      expect(find.textContaining('6 subjects'), findsOneWidget, reason: 'Form 4: what it has, in a line');
      expect(find.textContaining('1 of the school\'s own'), findsOneWidget);
      await t.tap(find.byKey(Key('grade-${_id(Ids.form4)}')));
      await t.pumpAndSettle();
      expect(find.byType(GradeSubjects), findsOneWidget);
      expect(find.text('Swimming'), findsOneWidget);
      expect(find.text('Own'), findsOneWidget, reason: 'the school\'s own subject is marked');
      // another grade: the first closes
      await t.tap(find.byKey(Key('grade-${_id(Ids.form3)}')));
      await t.pumpAndSettle();
      expect(find.byType(GradeSubjects), findsOneWidget, reason: 'only one open');
      expect(find.text('Swimming'), findsNothing, reason: 'Form 4 closed');
      expect(find.text('Mathematics'), findsOneWidget, reason: 'Form 3 is open');
      // the same again closes it
      await t.tap(find.byKey(Key('grade-${_id(Ids.form3)}')));
      await t.pumpAndSettle();
      expect(find.byType(GradeSubjects), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a subject is changed right in its grade, and the + adds to that grade', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    await pumpPage(t, s, SubjectsGradesPage(open: _id(Ids.form3)), size: const Size(1280, 900));
    expect(find.text('Mathematics'), findsOneWidget);
    await t.tap(find.text('Mathematics'));
    await t.pumpAndSettle();
    expect(find.text('Students choose this subject'), findsOneWidget, reason: 'its form opens on the spot');
    await t.pumpWidget(const SizedBox());
    await pumpPage(t, s, SubjectsGradesPage(open: _id(Ids.form3)), size: const Size(1280, 900));
    await t.tap(find.byTooltip('Add a subject to Form 3'));
    await t.pumpAndSettle();
    expect(find.text('A subject of the school'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('no grades: it says so; someone who may not add or change sees no + and no edit', (t) async {
    await startShellTests(t);
    final empty = await memorySchool();
    await pumpPage(t, empty, const SubjectsGradesPage());
    expect(find.text('The school has no grades yet.'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    final s = await timetableSchool();
    final reader = holding(s, [('notices', 'list', null)]);
    await pumpPage(t, reader, SubjectsGradesPage(open: _id(Ids.form4)));
    expect(find.text('Swimming'), findsOneWidget);
    expect(find.byTooltip('Add'), findsNothing);
    expect(find.byTooltip('Add a subject to Form 4'), findsNothing);
    expect(find.byTooltip('More about Swimming'), findsNothing);
    expect(find.text('Copy compulsory and optional to other grades'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}

// The analysis opened as a person opens it, from the menu: the office from the list of exams, a teacher from their classes, a guardian from their child.
import 'package:eduxal_school/analytics/ui/analysis_page.dart';
import 'package:eduxal_school/analytics/ui/family_page.dart';
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/duties.dart';
import 'package:eduxal_school/session.dart' show session;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../exams/exam_school.dart';
import '../exams/kit.dart' show keptExam;
import '../support/shell_kit.dart';

Future<void> calm(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first);
  await calm(t);
}

void main() {
  var n = 0;
  String id() => (++n + 0xd0).toRadixString(16) * 12;
  final me = bytesOf(myHex);

  void marks(dynamic db, Map<String, List<dynamic>> who) {
    keptExam(db);
    for (var k = 0; k < 5; k++) {
      insertRow(db, 'results', {'student': who['Blue']![k], 'item': eid(910), 'kind': 2, 'score': 40 + 10 * k, 'marker': 1, 'status': 1, 'updated': 1});
    }
    db.touch({'results'});
  }

  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    shellTest('the office: Exams, the exam, Analysis ($label)', (t) async {
      final s = id(), sync = makeSchool(s, owner: true, me: {'staff'});
      marks(sync.db, fillExamSchool(sync.db));
      await pumpShell(t, s, size: size);
      if (find.text('Exams').evaluate().isEmpty) {
        await tap(t, find.text('Academics'));
        if (find.text('Exams').evaluate().isEmpty) await tap(t, find.text('Term I'));
      }
      await tap(t, find.text('Exams'));
      await tap(t, find.text('Mid term'));
      await tap(t, find.text('Analysis'));
      expect(find.byType(AnalysisPage), findsOneWidget);
      expect(find.text('60.0%'), findsWidgets);
    });

    shellTest('a teacher: Classes, the class, Analysis: their own subject ($label)', (t) async {
      final s = id(), sync = makeSchool(s, can: const [('exams', 'list')], me: {'staff', 'teacher'});
      final who = fillExamSchool(sync.db);
      sync.db.execute('UPDATE allocations SET teacher = ? WHERE stream = ? AND subject = ?', [me, X.blue, X.maths4]);
      insertRow(sync.db, 'teachers', {'user': me, 'created': 1});
      marks(sync.db, who);
      sync.db.touch({'allocations', 'teachers'});
      session.user.putJson('ready:$s', {
        'owner': false,
        'can': [for (final (tb, a) in const [('results', 'view'), ('results', 'score')]) Grant(shellCat.table(tb)!.id, shellCat.table(tb)!.action(a)!.id, Scope.school, null, null, Rel.teaches).toJson()],
      });
      await pumpShell(t, s, size: size);
      await tap(t, find.text('Classes'));
      if (find.textContaining('Blue').evaluate().isNotEmpty) await tap(t, find.textContaining('Blue'));
      // on a phone the class's actions are a line that is swiped; on a wide screen the last may be behind More
      if (find.text('Analysis').evaluate().isEmpty) {
        if (size.width < 600) {
          await t.drag(find.text('Lessons and questions'), const Offset(-300, 0));
          await calm(t);
        } else {
          await tap(t, find.byTooltip('More'));
        }
      }
      await tap(t, find.text('Analysis'));
      expect(find.byType(AnalysisPage), findsOneWidget);
      expect(find.textContaining('Mathematics'), findsWidgets);
      expect(find.text('English'), findsNothing);
    });

    shellTest('a guardian: the child, the report card, Progress; and the exam timetable ($label)', (t) async {
      final s = id(), sync = makeSchool(s, me: {'guardian'});
      final db = sync.db;
      final who = fillExamSchool(db);
      final kid = who['Blue']!.first;
      insertRow(db, 'guardians', {'student': kid, 'user': me, 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': 1, 'updated': 1});
      marks(db, who);
      insertRow(db, 'reports', {'id': eid(990), 'student': kid, 'term': X.term, 'exam': eid(900), 'stream': X.blue, 'mean': 4000, 'status': 1, 'published': 1, 'updated': 1});
      insertRow(db, 'lines', {'report': eid(990), 'subject': X.maths4, 'score': 4000});
      insertRow(db, 'exam_sittings', {'id': eid(991), 'exam': eid(900), 'paper': eid(910), 'day': DateTime.utc(DateTime.now().year + 1, 2, 1).millisecondsSinceEpoch, 'starts': 480, 'ends': 600, 'fixed': 0, 'created': 1, 'updated': 1});
      insertRow(db, 'exam_duties', {'sitting': eid(991), 'stream': X.blue, 'room': 'Hall', 'updated': 1});
      db.execute('UPDATE exams SET timetable = 1 WHERE id = ?', [eid(900)]);
      db.touch({'guardians', 'reports', 'lines', 'exam_sittings', 'exam_duties', 'exams'});
      await pumpShell(t, s, size: size);
      if (find.text('Exam timetable').evaluate().isEmpty) await tap(t, find.textContaining('Blue Kid 1'));
      await tap(t, find.text('Exam timetable'));
      expect(find.byType(ChildExamPage), findsOneWidget);
      expect(find.textContaining('Hall'), findsOneWidget);
      await systemBack(t);
      await tap(t, find.textContaining('Mid term'));
      await tap(t, find.text('Progress'));
      expect(find.byType(ChildProgressPage), findsOneWidget);
      expect(find.text('40.0%'), findsWidgets);
      expect(find.textContaining('Class mean'), findsNothing);
      expect(find.textContaining('Kid 2'), findsNothing);
    });
  }
}

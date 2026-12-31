// What the exam page tests share: a school with the exam rows, the actions the device has queued, and ways to look at them.
import 'dart:convert';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/exam_tt.dart';
import 'package:eduxal_school/exams/generate_exam.dart';
import 'package:eduxal_school/exams/plan.dart';
import 'package:eduxal_school/exams/solver.dart';
import 'package:eduxal_school/ui/scope.dart';

import '../support/harness.dart';
import 'exam_school.dart';

/// An open school with the exam school filled in and its owner looking.
Future<(SchoolCtx, Map<String, List<dynamic>>)> examSchool({bool owner = true, int kids = 6}) async {
  final s = await memorySchool(owner: owner, test: false);
  final who = fillExamSchool(s.db, kids: kids);
  return (s, who);
}

/// The actions waiting to go to the school, in order: (resource.name, what).
List<(String, String)> queued(Db db) => [
  for (final r in db.select('SELECT "values" FROM changes ORDER BY created, rowid'))
    () {
      final v = jsonDecode(r['values'] as String) as Map;
      return ('${v['resource']}.${v['name']}', '${v['what']}');
    }(),
];

/// An exam made the kept way, as the school holds it: with its papers and nothing typed yet.
String keptExam(Db db, {String name = 'Mid term', List<(String, dynamic, dynamic, int, String)> papers = const []}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final id = eid(900);
  insertRow(db, 'exams', {'id': id, 'name': name, 'term': X.term, 'starts': now - 5 * day, 'ends': now - 3 * day, 'status': 3, 'staff': X.office, 'created': now, 'updated': now, 'kind': 2});
  insertRow(db, 'exam_setups', {'exam': id, 'kind': 2, 'step': 0, 'staff': X.office, 'created': now, 'updated': now});
  final list = papers.isEmpty
      ? [('Mathematics', X.form4, X.maths4, 100, ''), ('English', X.form4, X.english4, 60, ''), ('Science', X.form4, X.science4, 60, 'Paper 1'), ('Science', X.form4, X.science4, 40, 'Practical'), ('Art', X.form4, X.art4, 50, '')]
      : papers;
  for (final (i, p) in list.indexed) {
    insertRow(db, 'papers', {'id': eid(910 + i), 'exam': id, 'grade': p.$2, 'subject': p.$3, 'marks': p.$4, 'name': p.$5.isEmpty ? null : p.$5, 'position': i});
  }
  db.touch({'exams', 'exam_setups', 'papers'});
  return hexOf(id);
}

String paperId(int i) => hexOf(eid(910 + i));

/// An automatic exam with its steps done, its exam timetable made and saved on the device (as it is after "Save as a draft").
Future<String> autoExam(SchoolCtx s, {bool publish = false, int weeks = 2}) async {
  final db = s.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final d0 = DateTime.utc(DateTime.now().year + 1, 2, 1).millisecondsSinceEpoch;
  final id = eid(800);
  final plan = startingPlan(db, termNumber: 1);
  plan.invigilators = [for (final x in staffPool(db)) x.$1];
  final starts = d0, ends = d0 + (weeks * 7 - 3) * day;
  insertRow(db, 'exams', {'id': id, 'name': 'End of term', 'term': X.term, 'starts': starts, 'ends': ends + day - 1, 'status': 0, 'staff': X.office, 'created': now, 'updated': now, 'kind': 1});
  insertRow(db, 'exam_setups', {'exam': id, 'kind': 1, 'step': 7, 'plan': plan.encode(), 'staff': X.office, 'created': now, 'updated': now});
  db.touch({'exams', 'exam_setups'});
  final input = buildInput(db, plan, starts: starts, ends: ends);
  final r = solveExam(input);
  saveExamTimetable(s, hexOf(id), plan, input, r, before: loadExamTt(db, hexOf(id)));
  if (publish) db.execute('UPDATE exams SET timetable = ?, status = 1 WHERE id = ?', [now, id]);
  db.touch({'exams', 'exam_sittings', 'exam_duties', 'papers'});
  return hexOf(id);
}

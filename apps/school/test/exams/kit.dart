// What the exam page tests share: a school with the exam rows, the actions the device has queued, and ways to look at them.
import 'dart:convert';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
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

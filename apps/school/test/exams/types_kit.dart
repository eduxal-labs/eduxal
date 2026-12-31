// What the tests of the exam types share: a school with written exams that have marks (as the school derives them), worked out by hand in types_sums_test.dart.
import 'dart:typed_data';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

int _n = 5000;
Uint8List nextId() => eid(_n++);

/// A written exam as the school derives it: a report for each student with a line for each subject given. [marks] is the Blue student (0 to 5) to subject to mark.
Uint8List writtenExam(Db db, String name, Map<int, Map<String, int>> marks, Map<String, List<dynamic>> who, {int status = 3, Uint8List? term, int type = 1, int kind = 2, int starts = 1}) {
  final id = nextId();
  insertRow(db, 'exams', {'id': id, 'name': name, 'term': term ?? X.term, 'starts': starts, 'ends': starts + 1, 'status': status, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': kind, if (type != 1) 'type': type});
  for (final e in marks.entries) {
    final r = nextId();
    insertRow(db, 'reports', {'id': r, 'student': who['Blue']![e.key], 'term': term ?? X.term, 'exam': id, 'stream': X.blue, 'status': 0, 'updated': 1});
    for (final s in e.value.entries) {
      insertRow(db, 'lines', {'report': r, 'subject': s.key == 'maths' ? X.maths4 : X.english4, 'score': s.value});
    }
  }
  db.touch({'exams', 'reports', 'lines'});
  return id;
}

class TypesSchool {
  TypesSchool(this.s, this.who, this.opener, this.mid, this.end);
  final SchoolCtx s;
  final Map<String, List<dynamic>> who;
  final Uint8List opener, mid, end;
  Uint8List kid(int i) => who['Blue']![i] as Uint8List;
  String get openerHex => hexOf(opener);
  String get midHex => hexOf(mid);
  String get endHex => hexOf(end);
}

/// The exam school with Opener, Mid term and End term (Term 1): the marks of the hand-worked examples (maths of Blue 1 to 4: opener 8000, 5000; mid 7000, 6000, 8000; end 7500, 5000, 9000, 2500).
Future<TypesSchool> typesSchool({bool owner = true}) async {
  final (s, who) = await examSchool(owner: owner);
  final opener = writtenExam(s.db, 'Opener', {0: {'maths': 8000, 'english': 6000}, 1: {'maths': 5000, 'english': 5000}}, who, starts: 10);
  final mid = writtenExam(s.db, 'Mid term', {0: {'maths': 7000, 'english': 7000}, 1: {'maths': 6000, 'english': 6000}, 2: {'maths': 8000}}, who, starts: 20);
  final end = writtenExam(s.db, 'End term', {0: {'maths': 7500, 'english': 8000}, 1: {'maths': 5000, 'english': 7000}, 2: {'maths': 9000, 'english': 6000}, 3: {'maths': 2500}}, who, starts: 30);
  return TypesSchool(s, who, opener, mid, end);
}

/// A consolidated exam as the school keeps it, made of the three exams with these weights.
Uint8List blendExam(TypesSchool t, String name, {int kind = 1, int type = 2, List<int> weights = const [2000, 3000, 5000], int status = 3, int missing = 1, int least = 50, bool marks = true}) {
  final db = t.s.db;
  final id = nextId();
  insertRow(db, 'exams', {'id': id, 'name': name, 'term': X.term, 'starts': 1, 'ends': 2, 'status': status, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': kind, 'type': type});
  insertRow(db, 'exam_setups', {'exam': id, 'kind': kind, 'step': 0, 'staff': X.office, 'created': 1, 'updated': 1});
  insertRow(db, 'exam_rules', {'exam': id, 'type': type, 'missing': missing, 'least': least, 'staff': X.office, 'created': 1, 'updated': 1});
  for (final (i, src) in [t.opener, t.mid, t.end].indexed) {
    insertRow(db, 'exam_sources', {'exam': id, 'source': src, 'weight': weights[i], 'position': i});
  }
  db.touch({'exams', 'exam_setups', 'exam_rules', 'exam_sources'});
  return id;
}

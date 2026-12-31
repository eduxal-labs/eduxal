// A school in memory for the exam tests: Form 4 (Blue, Green) and Form 3 (Third) of one curriculum with Mathematics, English, Science and an optional Art,
// topics with lessons, teachers with allocations, students, a term, and a published lesson timetable for the lower grade.
import 'dart:typed_data';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';

import '../support/harness.dart';

const day = 86400000;
Uint8List eid(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n & 255 : (i == 10 ? (n >> 8) & 255 : (i == 9 ? n >> 16 : 0))]);

class X {
  static final curriculum = eid(1), form3 = eid(2), form4 = eid(3), term = eid(4);
  static final maths4 = eid(10), english4 = eid(11), science4 = eid(12), art4 = eid(13), maths3 = eid(14), english3 = eid(15);
  static final blue = eid(20), green = eid(21), third = eid(22);
  static final tom = eid(30), tina = eid(31), ben = eid(32), eve = eid(33), office = eid(34);
  static final algebra = eid(40), geometry = eid(41), fractions = eid(42), grammar = eid(43), forces = eid(44);
  static final lessonA1 = eid(50), lessonA2 = eid(51), lessonG1 = eid(52);
  static final upper = eid(60);
}

int _n = 500;
Uint8List _next() => eid(_n++);

/// Fills the school. [kids] students in each Form 4 class, [third] in the Form 3 class. Returns the ids of the students by class.
Map<String, List<Uint8List>> fillExamSchool(Db db, {int kids = 6, int third = 4, bool published = true}) {
  _n = 500;
  final now = DateTime.now().millisecondsSinceEpoch;
  insertRow(db, 'curriculums', {'id': X.curriculum, 'name': 'Form', 'ranking': 1});
  insertRow(db, 'grades', {'id': X.form3, 'curriculum': X.curriculum, 'name': 'Form 3', 'position': 3});
  insertRow(db, 'grades', {'id': X.form4, 'curriculum': X.curriculum, 'name': 'Form 4', 'position': 4});
  insertRow(db, 'terms', {'id': X.term, 'year': DateTime.now().year, 'number': 1, 'name': 'Term 1', 'starts': now - 30 * day, 'ends': now + 90 * day, 'created': now});
  for (final (id, grade, name, pos, optional) in [(X.maths4, X.form4, 'Mathematics', 0, 0), (X.english4, X.form4, 'English', 1, 0), (X.science4, X.form4, 'Science', 2, 0), (X.art4, X.form4, 'Art', 3, 1), (X.maths3, X.form3, 'Mathematics', 0, 0), (X.english3, X.form3, 'English', 1, 0)]) {
    insertRow(db, 'subjects', {'id': id, 'grade': grade, 'name': name, 'position': pos, 'optional': optional});
  }
  for (final (id, subject, name, pos) in [(X.algebra, X.maths4, 'Algebra', 0), (X.geometry, X.maths4, 'Geometry', 1), (X.fractions, X.maths3, 'Fractions', 0), (X.grammar, X.english4, 'Grammar', 0), (X.forces, X.science4, 'Forces', 0)]) {
    insertRow(db, 'topics', {'id': id, 'subject': subject, 'name': name, 'position': pos});
  }
  insertRow(db, 'lessons', {'id': X.lessonA1, 'topic': X.algebra, 'name': 'Equations', 'position': 0});
  insertRow(db, 'lessons', {'id': X.lessonA2, 'topic': X.algebra, 'name': 'Inequalities', 'position': 1});
  insertRow(db, 'lessons', {'id': X.lessonG1, 'topic': X.geometry, 'name': 'Angles', 'position': 0});
  for (final (id, name) in [(X.tom, 'Tom Odhiambo'), (X.tina, 'Tina Wanjiru'), (X.ben, 'Ben Kiprop'), (X.eve, 'Eve Achieng'), (X.office, 'Olive Office')]) {
    insertRow(db, 'users', {'id': id, 'name': name, 'phone': '+25470000${id[11].toString().padLeft(4, '0')}'});
    insertRow(db, 'staff', {'user': id, 'title': 'Teacher', 'status': 0, 'created': now, 'updated': now});
    if (id != X.office) insertRow(db, 'teachers', {'user': id, 'created': now});
  }
  insertRow(db, 'schedules', {'id': X.upper, 'name': 'Upper'});
  final periods = <Uint8List>[];
  for (final (i, (s, e)) in [(480, 520), (520, 560), (580, 620), (620, 660)].indexed) {
    final p = _next();
    periods.add(p);
    insertRow(db, 'periods', {'id': p, 'schedule': X.upper, 'name': 'Lesson ${i + 1}', 'starts': s, 'ends': e, 'kind': 0, 'position': i + 1});
  }
  final year = DateTime.now().year;
  for (final (id, grade, name) in [(X.blue, X.form4, 'Blue'), (X.green, X.form4, 'Green'), (X.third, X.form3, 'Third')]) {
    insertRow(db, 'streams', {'id': id, 'grade': grade, 'name': name, 'year': year, 'schedule': X.upper, 'created': now, 'updated': now});
  }
  final out = <String, List<Uint8List>>{'Blue': [], 'Green': [], 'Third': []};
  var number = 1000;
  for (final (id, key, count) in [(X.blue, 'Blue', kids), (X.green, 'Green', kids), (X.third, 'Third', third)]) {
    for (var k = 0; k < count; k++) {
      final st = _next();
      out[key]!.add(st);
      insertRow(db, 'students', {'id': st, 'name': '$key Kid ${k + 1}', 'number': number++, 'gender': k % 2, 'status': 0, 'created': now, 'updated': now});
      insertRow(db, 'placements', {'stream': id, 'student': st, 'joined': now - 20 * day});
    }
  }
  void allocate(Uint8List stream, Uint8List subject, Uint8List teacher) => insertRow(db, 'allocations', {'id': _next(), 'stream': stream, 'subject': subject, 'teacher': teacher, 'weekly': 3, 'doubles': 0, 'created': now});
  allocate(X.blue, X.maths4, X.tom);
  allocate(X.green, X.maths4, X.ben);
  allocate(X.blue, X.english4, X.tina);
  allocate(X.green, X.english4, X.tina);
  allocate(X.blue, X.science4, X.eve);
  allocate(X.green, X.science4, X.eve);
  allocate(X.blue, X.art4, X.ben);
  allocate(X.third, X.maths3, X.tom);
  allocate(X.third, X.english3, X.tina);
  // two of Blue and one of Green take Art
  for (final st in [out['Blue']![0], out['Blue']![1], out['Green']![0]]) {
    insertRow(db, 'takes', {'student': st, 'subject': X.art4, 'created': now});
  }
  // a published lesson timetable: Form 3 has lessons Mondays first thing, Tom and Tina teach them
  if (published) {
    final tt = _next();
    insertRow(db, 'timetables', {'id': tt, 'term': X.term, 'name': 'Term 1', 'status': 1, 'created': now, 'updated': now});
    final al = db.select('SELECT id, teacher FROM allocations WHERE stream = ?', [X.third]);
    for (final (i, a) in al.indexed) {
      insertRow(db, 'slots', {'id': _next(), 'timetable': tt, 'day': 1, 'period': periods[i], 'span': 1, 'week': 0, 'allocation': a['id']});
    }
  }
  db.touch({'curriculums', 'grades', 'terms', 'subjects', 'topics', 'lessons', 'users', 'staff', 'teachers', 'streams', 'students', 'placements', 'allocations', 'takes'});
  return out;
}

String hx(Uint8List b) => hexOf(b);

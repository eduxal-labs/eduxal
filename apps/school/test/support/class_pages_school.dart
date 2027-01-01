// A believable school for the class and student pages: one class of 30 with real names, a class teacher, guardians (joined and invited),
// health notes, absences, exams with marks and report cards, and assessments, assignments and homework with marks.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';

import 'class_school.dart';

const firstNames = [
  'Amina', 'Brian', 'Carol', 'Daniel', 'Esther', 'Felix', 'Grace', 'Hassan', 'Irene', 'James', 'Kevin', 'Lucy', 'Moses', 'Naomi', 'Omar',
  'Purity', 'Quincy', 'Rose', 'Samuel', 'Teresa', 'Umar', 'Violet', 'Wanjiru', 'Xavier', 'Yusuf', 'Zawadi', 'Abel', 'Beatrice', 'Collins', 'Dorcas',
];
const lastNames = ['Achieng', 'Mwangi', 'Otieno', 'Kamau', 'Njeri', 'Odhiambo', 'Wafula', 'Hussein', 'Chebet', 'Mutua'];

/// The student with this number in the class (0 is the first).
Uint8List kid(int i) => cid(100 + i);
String kidHex(int i) => hexOf(kid(i));

/// [role] as in classSchool. The class teacher is [other teacher] (cid 3) unless the person is the class teacher.
Future<SchoolCtx> richSchool({String role = 'owner', List<(String, String)> grants = const [], bool guardians = true}) async {
  final s = await classSchool(role: role, grants: grants);
  final db = s.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (var i = 0; i < 30; i++) {
    db.execute('UPDATE students SET name = ?, number = ? WHERE id = ?', ['${firstNames[i]} ${lastNames[(i * 7) % 10]}', 2040 + i, kid(i)]);
  }
  db.execute("UPDATE users SET name = 'Tabitha Wanjiku' WHERE id = ?", [cid(3)]);
  // a second subject, and the class teacher (Tabitha), unless the person holds the class
  ins(db, 'subjects', {'id': cid(32), 'grade': cid(10), 'name': 'English', 'position': 2});
  ins(db, 'allocations', {'id': cid(41), 'stream': cid(20), 'subject': cid(32), 'teacher': cid(3), 'weekly': 4, 'doubles': 0});
  ins(db, 'teachers', {'user': cid(3), 'created': now});
  ins(db, 'teachers', {'user': bytesOf(me), 'created': now});
  if (role != 'classTeacher') {
    ins(db, 'roles', {'id': cid(70), 'name': 'Class teacher', 'locked': 0, 'enabled': 1, 'source': 0, 'created': now});
    ins(db, 'relations', {'role': cid(70), 'resource': 2, 'object': cid(20), 'kind': 0, 'holder': cid(3), 'created': now});
  }
  if (guardians) {
    for (var i = 0; i < 6; i++) {
      final u = cid(300 + i);
      ins(db, 'users', {'id': u, 'name': ['Jane', 'Peter', 'Mary', 'John', 'Agnes', 'Paul'][i] + ' ${lastNames[(i * 7) % 10]}', 'phone': '+2547123400${10 + i}'});
      if (i != 1) ins(db, 'memberships', {'user': u, 'owner': 0, 'status': 1, 'created': now, 'updated': now});
      ins(db, 'guardians', {'student': kid(i), 'user': u, 'kind': i % 2, 'primary': 1, 'fees': 1, 'pickup': i % 2, 'created': now, 'updated': now});
    }
    // the first student has a second guardian who has not joined yet
    ins(db, 'guardians', {'student': kid(0), 'user': cid(301), 'kind': 1, 'primary': 0, 'fees': 0, 'pickup': 1, 'created': now, 'updated': now});
    db.touch({'guardians', 'memberships'});
  }
  ins(db, 'conditions', {'id': cid(400), 'student': kid(0), 'kind': 0, 'name': 'Asthma', 'severity': 2, 'notes': 'Inhaler in her bag; call the guardian first.', 'staff': cid(3), 'created': now, 'updated': now});
  for (var k = 1; k <= 4; k++) {
    ins(db, 'attendance', {'student': kid(0), 'day': dayStartOf(now) - k * day * 2, 'status': k == 2 ? 1 : 0, 'reason': k == 1 ? 'Fever' : null, 'staff': cid(3), 'updated': now});
  }
  // an exam with two papers and marks, and its reports
  ins(db, 'exams', {'id': cid(52), 'name': 'End of term', 'term': cid(2), 'starts': now + 20 * day, 'ends': now + 24 * day, 'status': 1, 'staff': cid(3), 'created': now, 'updated': now});
  for (final p in [(53, 30, 'Mathematics'), (54, 32, 'English')]) {
    ins(db, 'papers', {'id': cid(p.$1), 'exam': cid(51), 'grade': cid(10), 'subject': cid(p.$2), 'marks': 100, 'date': now - 19 * day});
  }
  for (var i = 0; i < 30; i++) {
    for (final p in [53, 54]) {
      if (i % 9 == 8) continue;
      ins(db, 'results', {'student': kid(i), 'item': cid(p), 'kind': 2, 'score': 35 + (i * 13 + p * 7) % 60, 'marker': 1, 'status': 1, 'updated': now});
    }
  }
  // assessments, an assignment (one paper for all) and homework (each their own), with marks for some
  final pieces = [
    (60 + 20, 'assessments', 'Fractions check', 20, null),
    (60 + 21, 'assessments', 'Decimals quiz', 10, null),
    (60 + 22, 'homeworks', 'Ratio assignment', 30, 1),
    (60 + 23, 'homeworks', 'Revision homework', 15, 0),
    (60 + 24, 'homeworks', 'Reading homework', 20, 0),
  ];
  for (final (n, table, title, marks, shared) in pieces) {
    ins(db, table, {
      'id': cid(n),
      if (table == 'assessments') 'item': cid(n + 100),
      if (table == 'assessments') 'kind': 0,
      'allocation': cid(40),
      'title': title,
      'marks': marks,
      'due': now - (n % 5 - 1) * day * 2,
      'created': now - 12 * day,
      'updated': now,
      if (shared != null) 'shared': shared,
      if (shared != null) 'accepted': now - 11 * day,
    });
    for (var i = 0; i < 30; i++) {
      if ((i + n) % 4 == 0) continue;
      ins(db, 'results', {'student': kid(i), 'item': cid(n), 'kind': table == 'assessments' ? 1 : 0, 'score': (marks * (40 + (i * 11 + n) % 55) / 100).round(), 'marker': 1, 'status': 1, 'updated': now});
    }
  }
  db.touch({for (final t in ['teachers', 'users', 'subjects', 'allocations', 'students', 'conditions', 'attendance', 'exams', 'papers', 'results', 'assessments', 'homeworks', 'roles', 'relations']) t});
  return s;
}

int dayStartOf(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
}

/// The same school seen by someone who holds only these lines (table, action), anywhere in the school.
SchoolCtx holdingOnly(SchoolCtx base, List<(String, String)> can) {
  final cat = Catalogue.parse(jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>);
  Map<String, Object?> g(String t, String a) => {'r': cat.table(t)!.id, 'a': cat.table(t)!.action(a)!.id, 's': 0, 'o': null, 'g': null, 'u': null};
  final access = Access.compute(base.db, me, cat, {'owner': false, 'can': [for (final (t, a) in can) g(t, a)]});
  return SchoolCtx(id: base.id, name: base.name, sync: base.sync, access: access, currency: 'KES', openSection: (_) {});
}

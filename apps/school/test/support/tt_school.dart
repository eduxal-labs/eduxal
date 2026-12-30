// A school in memory with a timetable to look at: Form 4 with three classes that share a joint subject (ABC: Arabic, Business and Computer
// for all three classes, four teachers), a Form 3 class on other bell times, a short Friday, an own subject without exams, optional subjects,
// and a published timetable. Shared by the timetable, subjects and menus tests.
import 'dart:typed_data';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/ui/scope.dart';

import 'harness.dart';

final now0 = DateTime.now().millisecondsSinceEpoch;

class Ids {
  static final form4 = idOf(11), form3 = idOf(12);
  static final maths = idOf(21), arabic = idOf(22), business = idOf(23), computer = idOf(24), english = idOf(25), swim = idOf(26), maths3 = idOf(27);
  static final tom = idOf(41), tina = idOf(42), ben = idOf(43), beth = idOf(44);
  static final blue = idOf(100), green = idOf(101), yellow = idOf(102), red = idOf(103);
  static final upper = idOf(50), shortFriday = idOf(51), lower = idOf(52);
  static final joint = idOf(60);
  static final mArabic = idOf(61), mBusiness = idOf(62), mComputer1 = idOf(63), mComputer2 = idOf(64);
  static final tt = idOf(70);
  static final term = idOf(30);
}

int _n = 200;
Uint8List _next() => idOf(_n++);

/// Fills a school (from [memorySchool]) with the Form 4 timetable. Returns the ids of the periods by name.
Map<String, dynamic> fillTimetable(Db db, {bool published = true}) {
  _n = 200;
  insertRow(db, 'curriculums', {'id': idOf(1), 'name': 'Form'});
  for (final (id, name, pos) in [(Ids.form4, 'Form 4', 4), (Ids.form3, 'Form 3', 3)]) {
    insertRow(db, 'grades', {'id': id, 'curriculum': idOf(1), 'name': name, 'position': pos});
  }
  for (final (id, grade, name, pos) in [(Ids.maths, Ids.form4, 'Mathematics', 0), (Ids.arabic, Ids.form4, 'Arabic', 1), (Ids.business, Ids.form4, 'Business', 2), (Ids.computer, Ids.form4, 'Computer', 3), (Ids.english, Ids.form4, 'English', 4), (Ids.maths3, Ids.form3, 'Mathematics', 0)]) {
    insertRow(db, 'subjects', {'id': id, 'grade': grade, 'name': name, 'position': pos});
  }
  insertRow(db, 'subjects', {'id': Ids.swim, 'grade': Ids.form4, 'name': 'Swimming', 'position': 5, 'own': 1, 'exams': 0, 'colour': 20});
  for (final (id, name) in [(Ids.tom, 'Tom Odhiambo'), (Ids.tina, 'Tina Wanjiru'), (Ids.ben, 'Ben Kiprop'), (Ids.beth, 'Beth Achieng')]) {
    insertRow(db, 'users', {'id': id, 'name': name, 'phone': '+2547000000${id[11]}'});
    insertRow(db, 'staff', {'user': id, 'title': 'Teacher', 'status': 0, 'created': now0, 'updated': now0});
    insertRow(db, 'teachers', {'user': id, 'created': now0 + id[11]});
  }
  insertRow(db, 'schedules', {'id': Ids.upper, 'name': 'Upper'});
  insertRow(db, 'schedules', {'id': Ids.shortFriday, 'name': 'Short Friday', 'base': Ids.upper, 'days': 16});
  insertRow(db, 'schedules', {'id': Ids.lower, 'name': 'Lower'});
  final periods = <String, dynamic>{};
  void period(String key, dynamic schedule, String name, int s, int e, int kind, int pos) {
    final id = _next();
    periods[key] = id;
    insertRow(db, 'periods', {'id': id, 'schedule': schedule, 'name': name, 'starts': s, 'ends': e, 'kind': kind, 'position': pos});
  }

  for (final (i, (s, e, kind, name)) in [(480, 520, 0, 'Lesson 1'), (520, 560, 0, 'Lesson 2'), (560, 580, 1, 'Break'), (580, 620, 0, 'Lesson 3'), (620, 660, 0, 'Lesson 4'), (660, 700, 2, 'Lunch'), (700, 740, 0, 'Lesson 5')].indexed) {
    period('u$i', Ids.upper, name, s, e, kind, i + 1);
  }
  for (final (i, (s, e, kind, name)) in [(480, 515, 0, 'Lesson 1'), (515, 550, 0, 'Lesson 2'), (550, 565, 1, 'Break'), (565, 600, 0, 'Lesson 3')].indexed) {
    period('f$i', Ids.shortFriday, name, s, e, kind, i + 1);
  }
  for (final (i, (s, e, kind, name)) in [(510, 545, 0, 'Lesson 1'), (545, 580, 0, 'Lesson 2'), (580, 600, 1, 'Break'), (600, 635, 0, 'Lesson 3')].indexed) {
    period('l$i', Ids.lower, name, s, e, kind, i + 1);
  }
  final year = DateTime.now().year;
  for (final (id, grade, name, schedule, colour) in [(Ids.blue, Ids.form4, 'Blue', Ids.upper, 12), (Ids.green, Ids.form4, 'Green', Ids.upper, null), (Ids.yellow, Ids.form4, 'Yellow', Ids.upper, null), (Ids.red, Ids.form3, 'Red', Ids.lower, null)]) {
    insertRow(db, 'streams', {'id': id, 'grade': grade, 'name': name, 'year': year, 'schedule': schedule, 'created': now0 + id[11], 'updated': now0, 'colour': colour});
  }
  insertRow(db, 'terms', {'id': Ids.term, 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now0 - 86400000, 'ends': now0 + 86400000 * 60, 'created': now0});
  final alloc = <String, dynamic>{};
  void allocate(String key, dynamic stream, dynamic subject, dynamic teacher, int weekly, {dynamic member}) {
    final id = _next();
    alloc[key] = id;
    insertRow(db, 'allocations', {'id': id, 'stream': stream, 'subject': subject, 'teacher': teacher, 'weekly': weekly, 'doubles': 0, 'created': now0, 'member': member});
  }

  allocate('blueMaths', Ids.blue, Ids.maths, Ids.tom, 4);
  allocate('greenMaths', Ids.green, Ids.maths, Ids.tom, 4);
  allocate('yellowMaths', Ids.yellow, Ids.maths, Ids.tom, 4);
  allocate('blueEnglish', Ids.blue, Ids.english, Ids.tina, 3);
  allocate('blueSwim', Ids.blue, Ids.swim, Ids.beth, 1);
  allocate('redMaths', Ids.red, Ids.maths3, Ids.ben, 3);
  insertRow(db, 'joints', {'id': Ids.joint, 'grade': Ids.form4, 'name': 'ABC', 'weekly': 3, 'doubles': 1, 'created': now0, 'updated': now0});
  final members = [(Ids.mArabic, Ids.arabic, Ids.tom), (Ids.mBusiness, Ids.business, Ids.tina), (Ids.mComputer1, Ids.computer, Ids.ben), (Ids.mComputer2, Ids.computer, Ids.beth)];
  for (final (m, subject, teacher) in members) {
    insertRow(db, 'joint_members', {'id': m, 'joint': Ids.joint, 'subject': subject, 'teacher': teacher, 'created': now0});
  }
  for (final st in [Ids.blue, Ids.green, Ids.yellow]) {
    insertRow(db, 'joint_classes', {'joint': Ids.joint, 'stream': st, 'created': now0});
    for (final (m, subject, teacher) in members) {
      allocate('j${st[11]}${m[11]}', st, subject, teacher, 0, member: m);
    }
  }
  insertRow(db, 'timetables', {'id': Ids.tt, 'term': Ids.term, 'name': 'Term 1 timetable', 'status': published ? 1 : 0, 'created': now0, 'updated': now0});
  void slot(int day, dynamic period, String a, {int span = 1}) {
    insertRow(db, 'slots', {'id': _next(), 'timetable': Ids.tt, 'day': day, 'period': period, 'span': span, 'week': 0, 'allocation': alloc[a]});
  }

  for (final (day, p) in [(1, 'u0'), (2, 'u1'), (4, 'u3')]) {
    slot(day, periods[p], 'blueMaths');
    slot(day, periods[p], 'greenMaths');
  }
  slot(2, periods['u0'], 'yellowMaths');
  slot(3, periods['u3'], 'blueEnglish');
  slot(5, periods['f0'], 'blueMaths');
  slot(5, periods['f1'], 'blueSwim');
  slot(1, periods['l0'], 'redMaths');
  // the joint lesson: Monday lesson 3 (580), and a double on Wednesday at 08:00
  for (final k in alloc.keys.where((k) => k.startsWith('j'))) {
    slot(1, periods['u3'], k);
    slot(3, periods['u0'], k, span: 2);
  }
  return {'periods': periods, 'alloc': alloc};
}

Future<SchoolCtx> timetableSchool({bool owner = true, bool published = true}) async {
  final s = await memorySchool(owner: owner, test: false, online: true);
  fillTimetable(s.db, published: published);
  return s;
}

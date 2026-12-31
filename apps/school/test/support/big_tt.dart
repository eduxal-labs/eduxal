// A school of any size with a full timetable, for looking at the grid and the paper: [grades] grades of [perGrade] classes each, eight lessons
// and two breaks a day, five (or six) days, every lesson filled, each class with teachers of its own so nothing clashes.
import 'dart:typed_data';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';

import 'harness.dart';

Uint8List bid(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n & 255 : (i == 10 ? n >> 8 : 0)]);

const subjectNames = ['Mathematics', 'English', 'Kiswahili', 'Biology', 'Chemistry', 'Physics', 'Geography', 'History', 'Computer Studies', 'Business Studies'];

class BigTt {
  BigTt(this.school, this.id, this.classes);
  final SchoolCtx school;
  final String id;
  final List<String> classes;
}

/// [days] is the school days to fill (1 = Monday). The timetable is published unless [published] is false.
Future<BigTt> bigSchool({int grades = 3, int perGrade = 4, int days = 5, bool published = true, int lessons = 8}) async {
  final s = await memorySchool(owner: true, test: false, online: true);
  final db = s.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  var n = 0x1000;
  Uint8List next() => bid(n++);
  insertRow(db, 'curriculums', {'id': bid(1), 'name': 'Form'});
  final sched = bid(2);
  insertRow(db, 'schedules', {'id': sched, 'name': 'Day'});
  final periods = <Uint8List>[];
  var t = 8 * 60, pos = 1;
  for (var i = 0; i < lessons; i++) {
    final id = next();
    periods.add(id);
    insertRow(db, 'periods', {'id': id, 'schedule': sched, 'name': 'Lesson ${i + 1}', 'starts': t, 'ends': t + 40, 'kind': 0, 'position': pos++});
    t += 40;
    if (i == 1 || i == 4) {
      insertRow(db, 'periods', {'id': next(), 'schedule': sched, 'name': i == 1 ? 'Break' : 'Lunch', 'starts': t, 'ends': t + (i == 1 ? 20 : 50), 'kind': i == 1 ? 1 : 2, 'position': pos++});
      t += i == 1 ? 20 : 50;
    }
  }
  final year = DateTime.now().year;
  final subj = <List<Uint8List>>[];
  final classes = <String>[];
  final streamIds = <Uint8List>[];
  for (var g = 0; g < grades; g++) {
    final gid = bid(10 + g);
    insertRow(db, 'grades', {'id': gid, 'curriculum': bid(1), 'name': 'Form ${g + 1}', 'position': g + 1});
    final subs = <Uint8List>[];
    for (var k = 0; k < subjectNames.length; k++) {
      final sid = next();
      subs.add(sid);
      insertRow(db, 'subjects', {'id': sid, 'grade': gid, 'name': subjectNames[k], 'position': k});
    }
    subj.add(subs);
    for (var c = 0; c < perGrade; c++) {
      final id = next();
      streamIds.add(id);
      final name = ['Blue', 'Green', 'Yellow', 'Red', 'Orange', 'Purple', 'White', 'Black', 'Pink', 'Brown'][c % 10] + (c >= 10 ? ' ${c ~/ 10 + 1}' : '');
      classes.add('${g + 1} $name');
      insertRow(db, 'streams', {'id': id, 'grade': gid, 'name': name, 'year': year, 'schedule': sched, 'created': now + n, 'updated': now});
    }
  }
  final term = bid(3);
  insertRow(db, 'terms', {'id': term, 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 86400000, 'ends': now + 86400000 * 60, 'created': now});
  final tt = bid(4);
  insertRow(db, 'timetables', {'id': tt, 'term': term, 'name': 'Term 1 timetable', 'status': published ? 1 : 0, 'created': now, 'updated': now});
  for (var ci = 0; ci < streamIds.length; ci++) {
    final g = ci ~/ perGrade;
    final allocs = <Uint8List>[];
    for (var k = 0; k < subjectNames.length; k++) {
      final tid = next();
      insertRow(db, 'users', {'id': tid, 'name': '${['Tom', 'Tina', 'Ben', 'Beth', 'Amos', 'Zawadi', 'Juma', 'Neema', 'Otieno', 'Wanjiku'][k]} ${['Odhiambo', 'Wanjiru', 'Kiprop', 'Achieng', 'Mwangi', 'Hassan'][(ci + k) % 6]}', 'phone': '+254700${ci.toString().padLeft(3, '0')}${k.toString().padLeft(3, '0')}'});
      insertRow(db, 'staff', {'user': tid, 'title': 'Teacher', 'status': 0, 'created': now, 'updated': now});
      insertRow(db, 'teachers', {'user': tid, 'created': now + n});
      final a = next();
      allocs.add(a);
      insertRow(db, 'allocations', {'id': a, 'stream': streamIds[ci], 'subject': subj[g][k], 'teacher': tid, 'weekly': 4, 'doubles': 0, 'created': now});
    }
    for (var d = 1; d <= days; d++) {
      for (var p = 0; p < periods.length; p++) {
        insertRow(db, 'slots', {'id': next(), 'timetable': tt, 'day': d, 'period': periods[p], 'span': 1, 'week': 0, 'allocation': allocs[(ci + p + d * 3) % allocs.length]});
      }
    }
  }
  return BigTt(s, hexOf(tt), classes);
}

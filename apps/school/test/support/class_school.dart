// A school in memory with one class (7 Blue) for the class page tests: who looks (owner, head, teacher, class teacher,
// guardian), and what the class holds (students, registers, exams, mastery, work).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show TokenStore;
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/data/user_store.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/today_items.dart' show dayStart;
import 'package:shared_preferences/shared_preferences.dart';

const me = '0a0a0a0a0a0a0a0a0a0a0a0a';
Uint8List cid(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i == 11 ? n & 255 : (i == 10 ? (n >> 8) & 255 : (i == 9 ? n >> 16 : 0))]);
final stream = hexOf(cid(20));
const day = 86400000;

void ins(Db db, String table, Map<String, Object?> row) {
  final all = <String, Object?>{};
  for (final c in db.select('PRAGMA table_info("$table")')) {
    final n = c['name'] as String;
    if (row.containsKey(n)) {
      all[n] = row[n];
    } else if (c['notnull'] == 1 && c['dflt_value'] == null) {
      final t = (c['type'] as String).toUpperCase();
      all[n] = t.contains('BLOB') ? cid(0) : t.contains('TEXT') ? '' : 0;
    }
  }
  db.execute('INSERT INTO "$table" (${all.keys.map((k) => '"$k"').join(',')}) VALUES (${all.keys.map((_) => '?').join(',')})', all.values.toList());
}

/// [role]: owner, head (no classes of their own), teacher (teaches the class), classTeacher (holds it, teaches it).
Future<SchoolCtx> classSchool({
  String role = 'teacher',
  int girls = 14,
  int boys = 16,
  int other = 0,
  bool register = true,
  bool history = true,
  bool exams = true,
  bool mastery = true,
  bool work = true,
  bool reports = true,
  List<(String, String)> grants = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final raw = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
  Schema.current = Schema.from(raw);
  final cat = Catalogue.parse(raw);
  final tokens = await TokenStore.open('class$role');
  final sync = SchoolSync.memory('aa' * 12, tokens, UserStore(Db.memory()));
  final db = sync.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final year = DateTime.now().year;
  ins(db, 'users', {'id': bytesOf(me), 'name': 'Tom Teacher', 'phone': '+254700000001'});
  ins(db, 'users', {'id': cid(3), 'name': 'Other Teacher', 'phone': '+254700000002'});
  ins(db, 'curriculums', {'id': cid(1), 'name': 'CBC'});
  ins(db, 'grades', {'id': cid(10), 'curriculum': cid(1), 'name': 'Grade 7', 'position': 7});
  ins(db, 'terms', {'id': cid(2), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - 60 * day, 'ends': now + 60 * day, 'created': now});
  ins(db, 'streams', {'id': cid(20), 'grade': cid(10), 'name': 'Blue', 'year': year, 'created': now, 'updated': now});
  ins(db, 'subjects', {'id': cid(30), 'grade': cid(10), 'name': 'Mathematics', 'position': 1});
  ins(db, 'topics', {'id': cid(31), 'subject': cid(30), 'name': 'Fractions', 'position': 1});
  final teaches = role == 'teacher' || role == 'classTeacher';
  ins(db, 'allocations', {'id': cid(40), 'stream': cid(20), 'subject': cid(30), 'teacher': teaches ? bytesOf(me) : cid(3), 'weekly': 4, 'doubles': 0});
  final kids = [for (var i = 0; i < girls + boys + other; i++) i];
  for (final i in kids) {
    final g = i < girls ? 1 : i < girls + boys ? 0 : 2;
    ins(db, 'students', {'id': cid(100 + i), 'name': 'Student ${i + 1}', 'number': 1000 + i, 'gender': g, 'status': 0, 'created': now, 'updated': now});
    ins(db, 'placements', {'stream': cid(20), 'student': cid(100 + i), 'joined': now - 50 * day});
    if (mastery) ins(db, 'progress', {'student': cid(100 + i), 'item': cid(31), 'kind': 0, 'status': 1, 'mastery': g == 1 ? 72 : 61, 'updated': now});
  }
  final today = dayStart();
  if (register) {
    ins(db, 'registers', {'stream': cid(20), 'day': today, 'staff': bytesOf(me), 'created': now});
    if (kids.length > 2) ins(db, 'attendance', {'student': cid(100), 'day': today, 'status': 0, 'staff': bytesOf(me), 'updated': now});
  }
  if (history) {
    for (var k = 1; k <= 3; k++) {
      ins(db, 'registers', {'stream': cid(20), 'day': today - k * day, 'staff': bytesOf(me), 'created': now});
      if (kids.length > 3) ins(db, 'attendance', {'student': cid(101), 'day': today - k * day, 'status': 0, 'staff': bytesOf(me), 'updated': now});
    }
  }
  if (exams) {
    for (final e in [(50, 'Opener', 60), (51, 'Midterm', 20)]) {
      ins(db, 'exams', {'id': cid(e.$1), 'name': e.$2, 'term': cid(2), 'starts': now - e.$3 * day, 'ends': now - (e.$3 - 3) * day, 'status': 1, 'staff': bytesOf(me), 'created': now, 'updated': now});
      for (final i in kids) {
        final g = i < girls ? 1 : 0;
        final mean = (e.$1 == 50 ? 5200 : 5800) + (g == 1 ? 600 : 0);
        ins(db, 'reports', {'id': cid(1000 + e.$1 * 100 + i), 'student': cid(100 + i), 'term': cid(2), 'exam': cid(e.$1), 'stream': cid(20), 'mean': mean, 'status': 1, 'updated': now + e.$1});
        // the marks the report comes from: one paper of 100 in Mathematics (the class page's means are worked out from marks by the analysis engine)
        ins(db, 'results', {'student': cid(100 + i), 'item': cid(800 + e.$1), 'kind': 2, 'score': mean ~/ 100, 'marker': bytesOf(me), 'status': 1, 'updated': now});
      }
      ins(db, 'papers', {'id': cid(800 + e.$1), 'exam': cid(e.$1), 'grade': cid(10), 'subject': cid(30), 'marks': 100});
    }
  } else if (reports) {
    // no exam: nothing to comment on
  }
  if (work && teaches) {
    ins(db, 'assessments', {'id': cid(60), 'allocation': cid(40), 'item': cid(61), 'kind': 0, 'title': 'Fractions test', 'marks': 20, 'due': now + 2 * day, 'created': now, 'updated': now});
    ins(db, 'answers', {'student': cid(100), 'item': cid(60), 'question': cid(62), 'score': 3, 'marks': 5, 'unsure': 1, 'updated': now});
  }
  if (role == 'classTeacher') {
    ins(db, 'roles', {'id': cid(70), 'name': 'Class teacher', 'locked': 0, 'enabled': 1, 'source': 0, 'created': now});
    ins(db, 'relations', {'role': cid(70), 'resource': 2, 'object': cid(20), 'kind': 0, 'holder': bytesOf(me), 'created': now});
  }
  if (role == 'guardian') {
    ins(db, 'guardians', {'student': cid(100), 'user': bytesOf(me), 'kind': 0, 'primary': 1, 'fees': 0, 'pickup': 0, 'created': now, 'updated': now});
  }
  Map<String, Object?> g(String table, String action) => {'r': cat.table(table)!.id, 'a': cat.table(table)!.action(action)!.id, 's': 0, 'o': null, 'g': null, 'u': null};
  // a guardian's lines count for their own child only (rule 1), as the school sends them
  final can = role == 'owner' ? <Object>[] : role == 'guardian' ? [for (final x in grants) {...g(x.$1, x.$2), 'u': 1}] : [g('registers', 'take'), for (final x in grants) g(x.$1, x.$2)];
  final access = Access.compute(db, me, cat, {'owner': role == 'owner', 'can': can});
  db.touch({for (final t in ['users', 'grades', 'terms', 'streams', 'subjects', 'allocations', 'students', 'placements', 'registers', 'attendance', 'exams', 'reports', 'papers', 'results', 'progress', 'assessments', 'answers']) t});
  return SchoolCtx(id: 'aa' * 12, name: 'Test', sync: sync, access: access, currency: 'KES', openSection: (_) {});
}

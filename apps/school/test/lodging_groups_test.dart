// Day or boarding for many students: the school takes at most 500 in one change, so more are sent in groups of 500, and how it went is said
// once, truthfully: a group the school refuses is put back and counted, never reported as done.
import 'dart:convert';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/proto/sync.pb.dart' as pb;
import 'package:eduxal_school/screens/students_actions.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

Future<dynamic> school(int n, {bool boarders = false}) async {
  final s = await memorySchool(owner: true, online: false);
  final now = DateTime.now().millisecondsSinceEpoch;
  s.db.execute('BEGIN');
  for (var i = 0; i < n; i++) {
    insertRow(s.db, 'students', {'id': [0, 0, 0, 0, 0, 0, 0, 0, 0, 1 + (i >> 8), i & 255, 5], 'name': 'Student $i', 'number': 100 + i, 'gender': i % 2, 'status': 0, 'lodging': boarders ? 1 : 0, 'created': now, 'updated': now});
  }
  s.db.execute('COMMIT');
  s.db.touch({'students'});
  return s;
}

List<String> ids(dynamic s) => [for (final r in s.db.select('SELECT id FROM students ORDER BY number')) hexOf(r['id'])];
int lodgingOf(dynamic s, int i) => s.db.first('SELECT lodging FROM students WHERE number = ?', [100 + i])!['lodging'] as int;

List<int> sizes(dynamic s) => [
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created, rowid'))
    StudentsLodging.fromBuffer(base64.decode((jsonDecode(r['values'] as String) as Map)['args'] as String)).students.length,
];

void main() {
  test('1200 students go in groups of 500, 500 and 200, each as one action', () async {
    final s = await school(1200);
    final sent = sendLodging(s, ids(s), 1);
    expect(sent.map((x) => x.$2), [500, 500, 200]);
    expect(sizes(s), [500, 500, 200]);
    expect(lodgingOf(s, 0), 1);
    expect(lodgingOf(s, 1199), 1, reason: 'shown at once on this device');
    final r = lodgingReport(s, sent);
    expect(r.waiting, 1200, reason: 'offline: they wait to be sent, and it says so');
    expect(r.changed, 0);
    expect(r.refused, 0);
  });

  test('500 or fewer is still one action', () async {
    final s = await school(500);
    expect(sendLodging(s, ids(s), 1).map((x) => x.$2), [500]);
    final t = await school(3);
    expect(sendLodging(t, ids(t), 1).map((x) => x.$2), [3]);
    expect(sendLodging(t, <String>[], 1), isEmpty);
  });

  test('a group the school refuses is put back and counted, the others are counted as done; nothing is announced twice', () async {
    final s = await school(1200);
    var announced = 0;
    s.sync.onRefused = (what, why) => announced++;
    final sent = sendLodging(s, ids(s), 1);
    final all = [for (final r in s.db.select('SELECT id FROM changes WHERE status = 0 ORDER BY created, rowid')) r['id']];
    expect(all, hasLength(3));
    s.sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(all[0]))), ok: true);
    s.sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(all[1])), error: 'too_many', message: 'at most 500'), ok: false);
    s.sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(all[2]))), ok: true);
    final r = lodgingReport(s, sent);
    expect(r.changed, 700);
    expect(r.refused, 500);
    expect(r.why, isNotNull);
    expect(r.waiting, 0);
    expect(lodgingOf(s, 100), 1, reason: 'the first group stays');
    expect(lodgingOf(s, 700), 0, reason: 'the group the school refused is back as it was');
    expect(lodgingOf(s, 1100), 1);
    expect(announced, 0, reason: 'one report at the end, not one message for each group');
  });

  test('setLodgingMany online waits for the answers and reports them', () async {
    final s = await school(1000);
    final report = await setLodgingMany(s, ids(s), 1, wait: const Duration(milliseconds: 50));
    expect(report.waiting, 1000, reason: 'with no connection nothing is claimed as done');
  });

  test('a group refused after the report was given is put back and said then, never silently', () async {
    final s = await school(600);
    final said = <String>[];
    s.sync.onRefused = (what, why) => said.add('$what: $why');
    final r = await setLodgingMany(s, ids(s), 1, wait: const Duration(milliseconds: 50));
    expect(r.waiting, 600);
    final all = [for (final c in s.db.select('SELECT id FROM changes WHERE status = 0 ORDER BY created, rowid')) c['id']];
    s.sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(all[0])), error: 'forbidden', message: 'you may not'), ok: false);
    s.sync.answerForTest(pb.Result(change: Int64(SchoolSync.changeNo(all[1]))), ok: true);
    expect(said, hasLength(1));
    expect(lodgingOf(s, 0), 0, reason: 'put back');
    expect(lodgingOf(s, 599), 1);
  });
}

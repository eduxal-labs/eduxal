// What can be done to a student, as plain functions the student's own page AND the bulk actions on the list both call, so the same action,
// the same local change and the same history happen whichever way it is done. No asking here: the caller asks first.

import 'dart:convert';

import 'package:fixnum/fixnum.dart';

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/scope.dart';
import 'boarding_data.dart';
import 'office_a_students.dart' show studentStatus;

int _now() => DateTime.now().millisecondsSinceEpoch;

/// Where a person may act on a student: the student, and their class.
List<Place> studentChain(String student, String? stream) => [(scope: Scope.student, object: student), if (stream != null) (scope: Scope.stream, object: stream)];

/// The class a student is in now, or null.
String? streamOf(SchoolCtx s, String student) {
  final r = s.db.value('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL LIMIT 1', [bytesOf(student)]);
  return r == null ? null : hexOf(r);
}

void setStatus(SchoolCtx s, String student, String name, int to) => s.sync.act(
  'students',
  'status',
  StudentsStatus(id: bytesOf(student), status: Int64(to)),
  what: 'Mark $name as ${studentStatus[to]!.toLowerCase()}',
  local: (l) => l.put('students', {'id': bytesOf(student), 'status': to, 'updated': _now()}),
);

/// Places a student in a class, or moves them from the one they are in.
void placeInClass(SchoolCtx s, String student, String name, String? from, String to) {
  final now = _now();
  final where = s.db.value('SELECT name FROM streams WHERE id = ?', [bytesOf(to)]);
  if (from == null) {
    s.sync.act('placements', 'place', PlacementsPlace(stream: bytesOf(to), student: bytesOf(student)), what: 'Place $name in $where', local: (l) => l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now}));
  } else {
    s.sync.act(
      'placements',
      'move',
      PlacementsMove(student: bytesOf(student), from: bytesOf(from), to: bytesOf(to)),
      what: 'Move $name to $where',
      local: (l) {
        l.put('placements', {'stream': bytesOf(from), 'student': bytesOf(student), 'left': now});
        l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now, 'left': null});
      },
    );
  }
}

/// Day scholar (0) or boarder (1) for these students, in ONE action. [free]: a boarder with a bed who becomes a day scholar gives the bed up
/// (the caller asked first). Returns how many beds were freed.
int setLodging(SchoolCtx s, List<String> students, int lodging, {bool free = false, bool quiet = false}) {
  final now = _now();
  final beds = <String, List<int>>{};
  for (final id in students) {
    final b = s.db.first('SELECT id FROM beds WHERE student = ? AND "left" IS NULL', [bytesOf(id)]);
    if (b != null) beds[id] = b['id'] as List<int>;
  }
  s.sync.act(
    'students',
    'lodging',
    StudentsLodging(students: [for (final id in students) StudentsLodging_StudentsItem(id: bytesOf(id))], lodging: Int64(lodging), free: free),
    what: students.length == 1 ? 'Made a student a ${lodgingWords[lodging].toLowerCase()}' : 'Made ${students.length} students ${lodging == 1 ? 'boarders' : 'day scholars'}',
    local: (l) {
      for (final id in students) {
        l.put('students', {'id': bytesOf(id), 'lodging': lodging, 'updated': now});
        if (lodging == 0 && free && beds[id] != null) l.put('beds', {'id': beds[id], 'left': now});
      }
    },
    quiet: quiet,
  );
  return lodging == 0 && free ? beds.length : 0;
}

/// The most students the school takes in one day-or-boarding change.
const lodgingGroup = 500;

/// How a change of many students went: how many the school took, how many it refused (and the first reason), and how many wait for a connection.
class LodgingReport {
  const LodgingReport({required this.changed, required this.refused, this.why, required this.waiting});
  final int changed;
  final int refused;
  final String? why;
  final int waiting;
}

/// A change on its way to the school: its id here, and how many students it holds.
typedef LodgingSent = (List<int>, int);

/// Sends day scholar or boarder for any number of students in groups of at most [lodgingGroup] (the school refuses more at once). A refusal
/// of a group puts its students back on this device and is not announced by itself: [lodgingReport] says how it all went, once.
List<LodgingSent> sendLodging(SchoolCtx s, List<String> students, int lodging, {bool free = false}) {
  final sent = <LodgingSent>[];
  for (var i = 0; i < students.length; i += lodgingGroup) {
    final group = students.sublist(i, i + lodgingGroup > students.length ? students.length : i + lodgingGroup);
    setLodging(s, group, lodging, free: free, quiet: true);
    final r = s.db.first('SELECT id FROM changes WHERE "table" = ? ORDER BY created DESC, rowid DESC LIMIT 1', [Catalogue.current?.table('students')?.id ?? -1]);
    if (r != null) sent.add((r['id'] as List<int>, group.length));
  }
  return sent;
}

/// How the groups went: the students the school took, those it refused (with the first reason), and those still waiting for a connection.
LodgingReport lodgingReport(SchoolCtx s, List<LodgingSent> sent) {
  var changed = 0, refused = 0, waiting = 0;
  String? why;
  for (final (id, n) in sent) {
    final c = s.db.first('SELECT status, error FROM changes WHERE id = ?', [id]);
    switch (c?['status']) {
      case 3:
        refused += n;
        why ??= (c?['error'] as String?) ?? 'the school did not take it';
      case 0 || 1:
        waiting += n;
      default:
        changed += n;
    }
  }
  return LodgingReport(changed: changed, refused: refused, why: why, waiting: waiting);
}

/// [sendLodging], then waits (while online) for the school's answers, and says how it went.
Future<LodgingReport> setLodgingMany(SchoolCtx s, List<String> students, int lodging, {bool free = false, Duration wait = const Duration(seconds: 20)}) async {
  final sent = sendLodging(s, students, lodging, free: free);
  final end = DateTime.now().add(wait);
  while (s.sync.online && DateTime.now().isBefore(end)) {
    final open = [for (final (id, _) in sent) if (s.db.first('SELECT status FROM changes WHERE id = ?', [id])?['status'] case final int st when st < 2) id];
    if (open.isEmpty) break;
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
  // A group that is still on its way is not in this report: if the school refuses it later, that is said then, like any other change.
  for (final (id, _) in sent) {
    final c = s.db.first('SELECT "values" FROM changes WHERE id = ? AND status < 2', [id]);
    if (c != null) s.db.execute('UPDATE changes SET "values" = ? WHERE id = ?', [jsonEncode((jsonDecode(c['values'] as String) as Map)..remove('quiet')), id]);
  }
  return lodgingReport(s, sent);
}

/// Deletes a wrong admission (the caller checked that it has no records) with what hangs on it, shown on this device at once.
void deleteStudent(SchoolCtx s, String student, String name) {
  final id = bytesOf(student);
  final places = s.db.select('SELECT stream FROM placements WHERE student = ?', [id]);
  final guardians = s.db.select('SELECT user FROM guardians WHERE student = ?', [id]);
  final ids = s.db.select('SELECT scheme FROM identifiers WHERE student = ?', [id]);
  s.sync.act(
    'students',
    'delete',
    StudentsDelete(id: id),
    what: 'Delete $name',
    local: (l) {
      for (final p in places) {
        l.remove('placements', {'stream': p['stream'], 'student': id});
      }
      for (final g in guardians) {
        l.remove('guardians', {'student': id, 'user': g['user']});
      }
      for (final i in ids) {
        l.remove('identifiers', {'student': id, 'scheme': i['scheme']});
      }
      l.remove('students', {'id': id});
    },
  );
}

/// placements.end: the student leaves this class and is placed in none.
void endPlacement(SchoolCtx s, String stream, String student, String name) {
  final where = s.db.value('SELECT name FROM streams WHERE id = ?', [bytesOf(stream)]);
  s.sync.act(
    'placements',
    'end',
    PlacementsEnd(stream: bytesOf(stream), student: bytesOf(student)),
    what: 'Take $name out of $where',
    local: (l) => l.put('placements', {'stream': bytesOf(stream), 'student': bytesOf(student), 'left': _now()}),
  );
}

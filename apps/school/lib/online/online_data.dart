// The online school's rows as its screens need them (services school/docs/protocol.md, "The online
// school"). A class there is a stream with one subject.

import 'package:eduxal_core/eduxal_core.dart' show SchoolKind, hasOnline, readSchoolKind;

import '../data/db.dart';
import '../data/ids.dart';
import '../session.dart';
import 'pay.dart' show Bill, billOf;
import 'times.dart';

/// The school's type (0 Offline, 1 Online) and Test flag: what the school itself last said in Ready (so a change reaches
/// an open app at once), else System's list. An older server says nothing, or says kind 2 for Test: readSchoolKind handles both.
/// A number this app does not know has kind as it is, so nothing crashes and the ordinary features show.
SchoolKind schoolKindOf(String school, [Map<String, dynamic>? ready]) =>
    ready != null && ready['kind'] != null ? readSchoolKind(ready) : readSchoolKind(session.user.school(school));
int? schoolKind(String school, [Map<String, dynamic>? ready]) => schoolKindOf(school, ready).kind;
bool isTestSchool(String school, [Map<String, dynamic>? ready]) => schoolKindOf(school, ready).test;
bool isOnline(String school, [Map<String, dynamic>? ready]) => hasOnline(schoolKind(school, ready));

const onlineTables = {
  'hours', 'enrolments', 'offers', 'meetings', 'presence', 'prices', 'rates', 'skills', 'streams', 'placements',
  'allocations', 'subjects', 'grades', 'topics', 'lessons', 'users', 'students', 'guardians', 'settings', 'staff', 'teachers',
  'invoices', 'payouts',
};

abstract final class Enrolled {
  static const waiting = 0, forming = 1, active = 2, paused = 3, stopped = 4;
}

abstract final class Meeting {
  static const planned = 0, live = 1, done = 2, cancelled = 3, uncovered = 4, missed = 5;
}

/// The door opens this long before a lesson and closes this long after it.
const early = Duration(minutes: 15), over = Duration(minutes: 30);

class Subject {
  Subject(this.id, this.name, this.grade, this.gradeName);
  final String id;
  final String name;
  final String grade;
  final String gradeName;
  String get full => gradeName.isEmpty ? name : '$name · $gradeName';
}

List<Subject> subjectsOf(Db db) => [
  for (final r in db.select('SELECT s.id, s.name, s.grade, g.name AS gname FROM subjects s LEFT JOIN grades g ON g.id = s.grade ORDER BY g.position, g.name, s.name'))
    Subject(hexOf(r['id']), (r['name'] as String?) ?? 'Subject', hexOf(r['grade']), (r['gname'] as String?) ?? ''),
];

Subject subjectOf(Db db, Object? id) {
  final r = db.first('SELECT s.id, s.name, s.grade, g.name AS gname FROM subjects s LEFT JOIN grades g ON g.id = s.grade WHERE s.id = ?', [id]);
  return Subject(hexOf(id), (r?['name'] as String?) ?? 'Subject', hexOf(r?['grade']), (r?['gname'] as String?) ?? '');
}

String personOf(Db db, Object? user) => (db.value('SELECT name FROM users WHERE id = ?', [user]) as String?) ?? '';

List<Span> spansOf(Db db, Object? holder) => onMyClock(db.select('SELECT day, starts, ends, zone FROM hours WHERE holder = ?', [holder]));

/// A subject a student takes.
class Taking {
  Taking(this.subject, this.kind, this.status, this.stream, this.streamName, this.teacher, this.times, this.until, this.bill);
  final Subject subject;
  final int kind;
  final int status;
  final String? stream;
  final String streamName;
  final String teacher;
  final List<Span> times;

  /// End of the month that is billed; null when there is nothing to pay.
  final int? until;

  /// The bill for it while it is not paid.
  final Bill? bill;
}

List<Taking> takingOf(Db db, String student) => [
  for (final e in db.select('SELECT subject, kind, status, until FROM enrolments WHERE student = ? AND status <> ${Enrolled.stopped} ORDER BY created', [bytesOf(student)]))
    () {
      // while they move, a student keeps the class they have until the new one has a teacher
      final st = db.first(
        '''SELECT s.id, s.name, a.teacher FROM placements p JOIN streams s ON s.id = p.stream LEFT JOIN allocations a ON a.stream = s.id AND a.subject = s.subject
           WHERE p.student = ? AND p."left" IS NULL AND s.subject = ? AND s.closed IS NULL ORDER BY a.teacher IS NULL, p.joined DESC LIMIT 1''',
        [bytesOf(student), e['subject']],
      );
      return Taking(
        subjectOf(db, e['subject']),
        (e['kind'] as int?) ?? 0,
        (e['status'] as int?) ?? 0,
        st == null ? null : hexOf(st['id']),
        (st?['name'] as String?) ?? '',
        personOf(db, st?['teacher']),
        st == null ? const [] : spansOf(db, st['id']),
        e['until'] as int?,
        billOf(db, student, hexOf(e['subject'])),
      );
    }(),
];

class Lesson {
  Lesson(this.id, this.stream, this.streamName, this.subject, this.teacher, this.teacherName, this.topic, this.starts, this.ends, this.status);
  final String id;
  final String stream;
  final String streamName;
  final Subject subject;
  final String teacher;
  final String teacherName;
  final String topic;
  final int starts;
  final int ends;
  final int status;

  bool get live => status == Meeting.live;

  /// The classroom can be entered now.
  bool open([int? at]) {
    final now = at ?? DateTime.now().millisecondsSinceEpoch;
    return (status == Meeting.planned || live) && now >= starts - early.inMilliseconds && now <= ends + over.inMilliseconds;
  }
}

/// Lessons that are not over, soonest first. `where` narrows them (columns of meetings m, streams s).
List<Lesson> lessonsOf(Db db, {String where = '1', List<Object?> args = const [], int limit = 200}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return [
    for (final m in db.select(
      '''SELECT m.id, m.stream, m.teacher, m.item, m.kind, m.starts, m.ends, m.status, s.name, s.subject FROM meetings m JOIN streams s ON s.id = m.stream
         WHERE m.status IN (0, 1, 4) AND m.ends > ? AND ($where) ORDER BY m.starts LIMIT $limit''',
      [now - over.inMilliseconds, ...args],
    ))
      Lesson(
        hexOf(m['id']),
        hexOf(m['stream']),
        (m['name'] as String?) ?? '',
        subjectOf(db, m['subject']),
        hexOf(m['teacher']),
        personOf(db, m['teacher']),
        m['item'] == null ? '' : (db.value('SELECT name FROM ${m['kind'] == 1 ? 'lessons' : 'topics'} WHERE id = ?', [m['item']]) as String?) ?? '',
        m['starts'] as int,
        m['ends'] as int,
        m['status'] as int,
      ),
  ];
}

List<Lesson> studentLessons(Db db, String student, {int limit = 200}) => lessonsOf(
  db,
  where: 'EXISTS (SELECT 1 FROM placements p WHERE p.stream = m.stream AND p.student = ? AND p."left" IS NULL)',
  args: [bytesOf(student)],
  limit: limit,
);

class Offer {
  Offer(this.id, this.stream, this.streamName, this.subject, this.students, this.amount, this.expires, this.times, this.meeting, this.starts);
  final String id;
  final String stream;
  final String streamName;
  final Subject subject;
  final int students;
  final int? amount;
  final int expires;
  final List<Span> times;

  /// Set when it is about one lesson that needs a substitute, with its start.
  final String? meeting;
  final int? starts;
}

/// Offers a teacher can still answer.
List<Offer> offersFor(Db db, Object? teacher) => [
  for (final o in db.select(
    '''SELECT o.id, o.stream, o.meeting, o.amount, o.expires, s.name, s.subject, m.starts,
         (SELECT count(*) FROM placements p WHERE p.stream = o.stream AND p."left" IS NULL) AS size
       FROM offers o LEFT JOIN streams s ON s.id = o.stream LEFT JOIN meetings m ON m.id = o.meeting
       WHERE o.teacher = ? AND o.status = 0 AND o.expires > ? ORDER BY o.expires''',
    [teacher, DateTime.now().millisecondsSinceEpoch],
  ))
    Offer(
      hexOf(o['id']),
      hexOf(o['stream']),
      (o['name'] as String?) ?? 'A new class',
      subjectOf(db, o['subject']),
      (o['size'] as int?) ?? 0,
      o['amount'] as int?,
      o['expires'] as int,
      o['meeting'] == null ? spansOf(db, o['stream']) : const [],
      o['meeting'] == null ? null : hexOf(o['meeting']),
      o['starts'] as int?,
    ),
];

/// "Today 18:00", "Tomorrow 09:30", "Mon 28 Dec 18:00".
String whenWords(int ms, [DateTime? today]) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms), n = today ?? DateTime.now();
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final day = days == 0 ? 'Today' : days == 1 ? 'Tomorrow' : '${week[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
  return '$day ${hm(d.hour * 60 + d.minute)}';
}

/// "Live", "18:00" today, else the day: "Fri 18:00".
String whenShort(Lesson? l) {
  if (l == null) return '—';
  if (l.live) return 'Live';
  final w = whenWords(l.starts).split(' ');
  return switch (w.first) { 'Today' => w.last, 'Tomorrow' => 'Tomorrow', _ => '${w.first} ${w.last}' };
}

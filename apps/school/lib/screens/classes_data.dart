// Classes: what the teacher screens read from the school's tables on this device. Streams come
// from access (allocations taught, class teacher or register cover with its end date); everything
// else is plain queries on registers, attendance, assessments, homeworks, results, reports, lines
// and progress. Nothing here writes.

import '../data/takes.dart';
import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../sync/school.dart' show Local;
import '../ui/today_items.dart' show dayStart;

/// Tables the Classes screens read, so they refresh when any of them change.
const classTables = {
  'streams', 'grades', 'placements', 'students', 'allocations', 'subjects', 'registers', 'attendance', 'assessments', 'homeworks',
  'results', 'answers', 'sheets', 'picks', 'coverage', 'reports', 'lines', 'progress', 'topics', 'lessons', 'terms', 'bands', 'guardians', 'users', 'conditions', 'changes', 'papers', 'exams',
};

/// Attendance statuses (attendance stores only exceptions; no row means present).
abstract final class Att {
  static const absent = 0;
  static const late = 1;
  static const excused = 2;
  static const sick = 3;
  static const leftEarly = 4;
}

/// "7 Blue": the grade's number and the stream name.
String streamName(Db db, String hex) {
  final r = db.first('SELECT s.name, g.name AS grade FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.id = ?', [bytesOf(hex)]);
  if (r == null) return 'Class';
  final g = (r['grade'] as String?) ?? '';
  final digits = RegExp(r'\d+').firstMatch(g)?.group(0);
  return '${digits ?? g} ${r['name']}'.trim();
}

/// How many students a class has; with an [allocation], how many of them are taught in it (optional and joint subjects).
int streamSize(Db db, String hex, {String? allocation, Takes Function()? all}) {
  final takes = allocation == null ? null : takersOf(db, allocation, all: all);
  if (takes == null) return db.count('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(hex)]);
  return db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(hex)]).where((r) => takes(hexOf(r['student']))).length;
}

/// Short subject name for lines like "Maths · 40 students".
String shortSubject(String name) => switch (name) {
  'Mathematics' => 'Maths',
  'Integrated Science' => 'Science',
  'Social Studies' => 'Social',
  _ => name,
};

class Pupil {
  Pupil(this.id, this.name, this.number, this.gender, {this.mine = false});
  final String id;
  final String name;
  final int number;
  final int gender;

  /// The teacher is also a guardian of this student.
  final bool mine;
}

/// The students of a class; with an [allocation], those taught in it; with a piece of work too ([item]), also whoever has a paper, a page, a mark or an absence of it, so nothing is hidden.
List<Pupil> pupils(Db db, Access a, String stream, {String? allocation, String? item}) {
  final takes = item != null ? workStudentsOf(db, item) : (allocation == null ? null : takersOf(db, allocation));
  if (takes == null) return _pupils(db, a, stream);
  return [
    for (final p in _pupils(db, a, stream))
      if (takes(p.id)) p,
  ];
}

/// May this subject have marks? (A subject the school made without exams never has.)
bool subjectHasExams(Db db, String subject) => db.count('SELECT count(*) FROM subjects s WHERE s.id = ? AND NOT ${withExams('s')}', [bytesOf(subject)]) == 0;

List<Pupil> _pupils(Db db, Access a, String stream) => [
  for (final r in db.select(
    'SELECT st.id, st.name, st.number, st.gender FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name',
    [bytesOf(stream)],
  ))
    Pupil(hexOf(r['id']), (r['name'] as String?) ?? '', (r['number'] as int?) ?? 0, (r['gender'] as int?) ?? 0, mine: a.children.contains(hexOf(r['id']))),
];

/// One subject the user teaches in a stream.
class Taught {
  Taught(this.allocation, this.stream, this.subject, this.subjectName, this.streamName, this.size);
  final String allocation;
  final String stream;
  final String subject;
  final String subjectName;
  final String streamName;
  final int size;
  String get label => '$streamName · ${shortSubject(subjectName)}';
}

List<Taught> taught(Db db, Access a, {String? stream}) {
  final out = <Taught>[];
  Takes? choices;
  Takes all() => choices ??= Takes.of(db);
  for (final t in a.liveTeaching) {
    if (stream != null && t.stream != stream) continue;
    final sub = (db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(t.subject)]) as String?) ?? 'Subject';
    out.add(Taught(t.allocation, t.stream, t.subject, sub, streamName(db, t.stream), streamSize(db, t.stream, allocation: t.allocation, all: all)));
  }
  out.sort((x, y) => x.label.compareTo(y.label));
  return out;
}

/// The classes and subjects this user may make work for: whatever the school lets them, not only what they teach.
List<Taught> makeable(Db db, Access a, {bool? homework}) {
  final out = <Taught>[];
  Takes? choices;
  Takes all() => choices ??= Takes.of(db);
  if (!_makesAnywhere(a)) return out;
  for (final r in db.select('SELECT id, stream, subject FROM allocations')) {
    final stream = hexOf(r['stream']), subject = hexOf(r['subject']);
    if (a.shut.contains(stream) || !subjectHasExams(db, subject) || !mayMakeWork(a, slotChain(db, stream, subject), homework: homework)) continue;
    final sub = (db.value('SELECT name FROM subjects WHERE id = ?', [r['subject']]) as String?) ?? 'Subject';
    out.add(Taught(hexOf(r['id']), stream, subject, sub, streamName(db, stream), streamSize(db, stream, allocation: hexOf(r['id']), all: all)));
  }
  out.sort((x, y) => x.label.compareTo(y.label));
  return out;
}

bool _makesAnywhere(Access a) => a.anywhere('assessments', 'create') || a.anywhere('homeworks', 'set');

/// Is there any class and subject this user may make work for? Stops at the first, so a big school's front page does not go through them all.
bool mayMakeAny(Db db, Access a) =>
    _makesAnywhere(a) &&
    db.select('SELECT stream, subject FROM allocations').any((r) {
      final stream = hexOf(r['stream']);
      final subject = hexOf(r['subject']);
      return !a.shut.contains(stream) && subjectHasExams(db, subject) && mayMakeWork(a, slotChain(db, stream, subject));
    });

/// One piece of work (assessment or homework) for an allocation the user teaches.
class Work {
  Work({
    required this.id,
    required this.homework,
    required this.title,
    required this.marks,
    required this.due,
    this.minutes,
    required this.created,
    required this.allocation,
    required this.stream,
    required this.streamName,
    required this.subjectName,
    this.subject = '',
    this.grade,
    this.shared = false,
    this.accepted,
    this.draft = false,
    this.list,
    this.pages,
    this.absent = 0,
    required this.got,
    required this.unsure,
    required this.problems,
    required this.reading,
    required this.aiMarked,
    required this.released,
    required this.mean,
  });
  final String id;
  final bool homework;
  final String title;
  final int marks;
  final int? due;

  /// How long it is given; none = no time limit.
  final int? minutes;
  final int created;
  final String allocation;
  final String stream;
  final String streamName;
  final String subjectName;

  /// The subject and grade of the class, for asking the school what the user may do with this work.
  final String subject;
  final String? grade;

  /// The same questions for every student (false: each student has their own).
  final bool shared;

  /// When the questions were accepted; none while it is a draft. A draft is only for its teachers.
  final int? accepted;
  final bool draft;

  /// The one list of questions of work that is the same for everyone (JSON), and how many pages its paper has.
  final String? list;
  final int? pages;

  /// Students marked absent.
  final int absent;

  /// Students with a mark; answers the AI was unsure about; students whose marks are all the AI's; released ones.
  final int got;
  final int unsure;

  /// Scanned pages that need a person (not readable, whose is it), and pages still being read and marked.
  final int problems;
  final int reading;
  final int aiMarked;
  final int released;
  final double? mean;

  int get kind => homework ? 1 : 0;

  /// Where this work sits, for the school's permissions.
  List<Place> get chain => [(scope: Scope.subject, object: subject), (scope: Scope.stream, object: stream), if (grade != null) (scope: Scope.grade, object: grade!)];
  bool get waitingForScans => !draft && got == 0 && problems == 0 && reading == 0;
  bool get scansDue => waitingForScans && due != null && due! <= DateTime.now().millisecondsSinceEpoch + 86400000;

  /// What state it is in, in plain words.
  String get state {
    if (draft) return 'Draft · questions not accepted yet';
    if (unsure > 0) return '$got marked · $unsure to review';
    if (problems > 0) return '$problems scanned ${problems == 1 ? 'page needs' : 'pages need'} you';
    if (reading > 0) return 'marking $reading scanned ${reading == 1 ? 'page' : 'pages'}';
    if (got == 0) return due != null && due! < DateTime.now().millisecondsSinceEpoch + 86400000 ? 'due ${dueWords(due!)} · waiting for scans' : 'due ${dueWords(due ?? created)}';
    if (released > 0 && released >= got) return 'released to guardians';
    return 'all marked${mean == null ? '' : ' · mean ${mean!.toStringAsFixed(1)} of $marks'}';
  }
}

String dueWords(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'today';
  if (diff == 1) return 'tomorrow';
  if (diff == -1) return 'yesterday';
  return dayMonth(ms);
}

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// "13 January".
String dayMonth(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${_months[d.month - 1]}';
}

/// "Tuesday 13 January".
String longDay(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

/// "13 Jan".
String shortDay(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${_months[d.month - 1].substring(0, 3)}';
}

String ordinal(int x) {
  final t = x % 100;
  if (t >= 11 && t <= 13) return '${x}th';
  return '$x${switch (x % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' }}';
}

/// A class's subject: one allocation.
typedef Slot = ({String allocation, String stream, String subject});

/// May this user see work of this class and subject? The school's own permission, the same everywhere work is listed or opened. Guardians and
/// students see their own results on their own pages; the work itself, with its questions, answers and papers, is for the school's staff.
bool mayListWork(Access a, List<Place> chain) =>
    a.canAsStaff('assessments', 'list', chain) || a.canAsStaff('homeworks', 'list', chain) || a.canAsStaff('assessments', 'view', chain) || a.canAsStaff('homeworks', 'view', chain);

/// May this user make work for this class and subject?
bool mayMakeWork(Access a, List<Place> chain, {bool? homework}) =>
    homework == null ? a.can('assessments', 'create', chain) || a.can('homeworks', 'set', chain) : homework ? a.can('homeworks', 'set', chain) : a.can('assessments', 'create', chain);

/// The places a class's subject sits in, for the school's permissions: its subject, class and grade.
List<Place> slotChain(Db db, String stream, String subject) {
  final grade = db.value('SELECT grade FROM streams WHERE id = ?', [bytesOf(stream)]);
  return [(scope: Scope.subject, object: subject), (scope: Scope.stream, object: stream), if (grade != null) (scope: Scope.grade, object: hexOf(grade))];
}

/// The classes and subjects whose work this user may see, by the school's permissions (one rule for listing, making and opening):
/// with [everywhere] any class of the school; otherwise those of the user's own classes (taught, or held as class teacher or cover), or one
/// [stream]. A class the school has deleted is left out.
List<Slot> workSlots(Db db, Access a, {String? stream, bool everywhere = false}) {
  final mine = {for (final t in a.liveTeaching) t.allocation};
  final out = <Slot>[];
  final rows = everywhere || stream != null
      ? db.select(stream == null ? 'SELECT id, stream, subject FROM allocations' : 'SELECT id, stream, subject FROM allocations WHERE stream = ?', [if (stream != null) bytesOf(stream)])
      : [
          for (final st in a.streams) ...db.select('SELECT id, stream, subject FROM allocations WHERE stream = ?', [bytesOf(st)]),
        ];
  final seen = <String>{};
  for (final r in rows) {
    final slot = (allocation: hexOf(r['id']), stream: hexOf(r['stream']), subject: hexOf(r['subject']));
    if (a.shut.contains(slot.stream) || !seen.add(slot.allocation)) continue;
    final yours = mine.contains(slot.allocation);
    final chain = slotChain(db, slot.stream, slot.subject);
    // What the school lets this user see; the user's own classes unless a class or the whole school is asked for.
    if ((yours || mayListWork(a, chain) || (a.streams.contains(slot.stream) && mayMakeWork(a, chain))) && (everywhere || stream != null || yours || a.streams.contains(slot.stream))) out.add(slot);
  }
  return out;
}

List<Work> works(Db db, Access a, {String? stream, String? only, bool everywhere = false}) {
  final out = <Work>[];
  for (final t in workSlots(db, a, stream: stream, everywhere: everywhere)) {
    final alloc = bytesOf(t.allocation);
    final sname = streamName(db, t.stream);
    final sub = (db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(t.subject)]) as String?) ?? 'Subject';
    final grade = db.value('SELECT grade FROM streams WHERE id = ?', [bytesOf(t.stream)]);
    for (final w in db.select(
      '''SELECT x.id, x.hw, x.title, x.marks, x.due, x.minutes, x.created, x.shared, x.accepted, x.list, x.pages,
                (SELECT count(*) FROM results r WHERE r.item = x.id AND r.status > 0) AS got,
                (SELECT count(*) FROM answers a WHERE a.item = x.id AND a.unsure IS NOT NULL) AS unsure,
                (SELECT count(*) FROM sheets h WHERE h.item = x.id AND h.status = 3) AS problems,
                (SELECT count(*) FROM sheets h WHERE h.item = x.id AND h.status IN (0, 1)) AS reading,
                (SELECT count(*) FROM results r WHERE r.item = x.id AND r.marker = 0 AND r.status > 0) AS ai,
                (SELECT count(*) FROM results r WHERE r.item = x.id AND r.released IS NOT NULL) AS released,
                (SELECT count(*) FROM absences b WHERE b.item = x.id AND NOT EXISTS (SELECT 1 FROM sheets h WHERE h.item = x.id AND h.student = b.student)) AS absent,
                (SELECT avg(score) FROM results r WHERE r.item = x.id AND r.status > 0) AS mean
         FROM (SELECT id, 0 AS hw, title, marks, due, minutes, created, shared, accepted, list, pages FROM assessments WHERE allocation = ?
               UNION ALL SELECT id, 1 AS hw, title, marks, due, minutes, created, shared, accepted, list, pages FROM homeworks WHERE allocation = ?) x
         ${only == null ? '' : 'WHERE x.id = ?'}
         ORDER BY coalesce(x.due, x.created) DESC''',
      [alloc, alloc, if (only != null) bytesOf(only)],
    )) {
      final id = hexOf(w['id']);
      // A draft is a row whose mode was said and whose questions are not accepted; work from before drafts has neither and is accepted.
      final draft = w['accepted'] == null && w['shared'] != null;
      out.add(Work(
        id: id,
        homework: w['hw'] == 1,
        title: (w['title'] as String?) ?? 'Work',
        marks: (w['marks'] as int?) ?? 0,
        due: w['due'] as int?,
        minutes: w['minutes'] as int?,
        created: (w['created'] as int?) ?? 0,
        allocation: t.allocation,
        stream: t.stream,
        streamName: sname,
        subjectName: sub,
        subject: t.subject,
        grade: grade == null ? null : hexOf(grade),
        shared: w['shared'] == 1,
        accepted: w['accepted'] as int?,
        draft: draft,
        list: w['list'] as String?,
        pages: w['pages'] as int?,
        absent: (w['absent'] as int?) ?? 0,
        got: w['got'] as int,
        unsure: w['unsure'] as int,
        problems: w['problems'] as int,
        reading: w['reading'] as int,
        aiMarked: w['ai'] as int,
        released: w['released'] as int,
        mean: (w['mean'] as num?)?.toDouble(),
      ));
    }
  }
  out.sort((x, y) => (y.due ?? y.created).compareTo(x.due ?? x.created));
  return out;
}

/// One piece of work by id, if the school lets this user see it (whoever teaches it, the head of the department, the principal, the owner ...).
Work? workById(Db db, Access a, String id) {
  final al = db.value('SELECT allocation FROM assessments WHERE id = ? UNION ALL SELECT allocation FROM homeworks WHERE id = ?', [bytesOf(id), bytesOf(id)]);
  if (al == null) return null;
  final slot = db.first('SELECT stream, subject FROM allocations WHERE id = ?', [al]);
  if (slot == null) return null;
  final stream = hexOf(slot['stream']), subject = hexOf(slot['subject']);
  if (!mayListWork(a, slotChain(db, stream, subject)) && !a.liveTeaching.any((t) => t.allocation == hexOf(al))) return null;
  // The row itself, whatever class it is in: the school only sent what this user may see.
  return works(db, a, stream: stream, only: id, everywhere: true).firstOrNull;
}

/// What this user may do with one piece of work, action by action (the school decides again when it is done).
class WorkRights {
  WorkRights(Access a, Work w)
    : scan = a.can('results', 'scan', w.chain),
      score = a.can('results', 'score', w.chain),
      review = a.can('answers', 'mark', w.chain),
      release = a.can('results', 'release', w.chain),
      edit = a.can(w.homework ? 'homeworks' : 'assessments', 'edit', w.chain),
      delete = a.can(w.homework ? 'homeworks' : 'assessments', 'delete', w.chain),
      questions = a.can('results', w.shared ? 'list' : 'repin', w.chain),
      pin = a.can('results', 'pin', w.chain),
      papers = a.canAsStaff('results', 'view', w.chain),
      sort = a.can('results', 'place', w.chain) || a.can('results', 'discard', w.chain),
      accept = a.can('results', 'accept', w.chain),
      absent = a.can('results', 'absent', w.chain),
      see = mayListWork(a, w.chain);
  final bool scan, score, review, release, edit, delete, questions, accept, absent, see;

  /// May keep the questions of a paper that has none yet; may see the students' papers and scores; may sort out scanned pages.
  final bool pin, papers, sort;
  bool get any => scan || score || review || release || edit || delete || questions || accept || absent;
}

/// Today's register for a stream: null when not taken.
({int created, String staff, int late, int absent})? registerToday(Db db, String stream) {
  final day = dayStart();
  final r = db.first('SELECT r.created, u.name FROM registers r LEFT JOIN users u ON u.id = r.staff WHERE r.stream = ? AND r.day = ?', [bytesOf(stream), day]);
  if (r == null) return null;
  final counts = db.first(
    '''SELECT sum(CASE WHEN a.status = 1 THEN 1 ELSE 0 END) AS late, sum(CASE WHEN a.status IN (0, 2, 3) THEN 1 ELSE 0 END) AS absent
       FROM attendance a JOIN placements p ON p.student = a.student AND p.stream = ? WHERE a.day = ?''',
    [bytesOf(stream), day],
  );
  return (created: (r['created'] as int?) ?? 0, staff: (r['name'] as String?) ?? '', late: (counts?['late'] as int?) ?? 0, absent: (counts?['absent'] as int?) ?? 0);
}

/// The current term (or the latest one).
Rec? currentTerm(Db db) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return db.first('SELECT * FROM terms WHERE starts <= ? AND ends >= ? ORDER BY starts DESC LIMIT 1', [now, now]) ?? db.first('SELECT * FROM terms ORDER BY starts DESC LIMIT 1');
}

/// Share of register days a student was in school this term, or null when no register was taken.
double? attendanceRate(Db db, String stream, String student) {
  final from = (currentTerm(db)?['starts'] as int?) ?? 0;
  final days = db.count('SELECT count(*) FROM registers WHERE stream = ? AND day >= ?', [bytesOf(stream), from]);
  if (days == 0) return null;
  final away = db.count('SELECT count(*) FROM attendance WHERE student = ? AND day >= ? AND status IN (0, 2, 3)', [bytesOf(student), from]);
  return ((days - away) / days).clamp(0, 1).toDouble();
}

/// Mean mastery (0 to 100) of a student over a subject's topics, or of the class when student is null.
double? mastery(Db db, String subject, {String? student, String? stream}) {
  if (student != null) {
    return (db.value('SELECT avg(mastery) FROM progress WHERE student = ? AND item IN (SELECT id FROM topics WHERE subject = ?)', [bytesOf(student), bytesOf(subject)]) as num?)?.toDouble();
  }
  return (db.value(
    '''SELECT avg(mastery) FROM progress WHERE item IN (SELECT id FROM topics WHERE subject = ?)
       AND student IN (SELECT student FROM placements WHERE stream = ? AND "left" IS NULL)''',
    [bytesOf(subject), bytesOf(stream ?? '')],
  ) as num?)?.toDouble();
}

/// The weakest topic of a student in a subject, other than `except`.
String? weakestTopic(Db db, String subject, String student, {String? except}) {
  final r = db.first(
    'SELECT t.name FROM progress p JOIN topics t ON t.id = p.item WHERE p.student = ? AND t.subject = ? AND t.id != ? ORDER BY p.mastery LIMIT 1',
    [bytesOf(student), bytesOf(subject), bytesOf(except ?? '')],
  );
  return r?['name'] as String?;
}

String pct(double? x) => x == null ? '—' : '${(x * 100).round()}%';

/// Band label for a percentage (0 to 100) from the curriculum's bands.
String? bandFor(Db db, num? percent) {
  if (percent == null) return null;
  final p = percent.round();
  return db.value('SELECT label FROM bands WHERE subject IS NULL AND min <= ? AND max >= ? ORDER BY position LIMIT 1', [p, p]) as String?;
}

/// Reports for a stream this term (the latest set), with what the user still has to write.
class ReportSet {
  ReportSet(this.title, this.total, this.classWritten, this.subject, this.lineTotal, this.lineWritten);
  final String title;
  final int total;
  final int classWritten;

  /// The subject the user writes line comments for here (if they teach one).
  final ({String id, String name})? subject;
  final int lineTotal;
  final int lineWritten;
}

ReportSet? reportSet(Db db, Access a, String stream) {
  final st = bytesOf(stream);
  final latest = db.first('SELECT term, exam FROM reports WHERE stream = ? ORDER BY updated DESC LIMIT 1', [st]);
  if (latest == null) return null;
  final term = latest['term'];
  // one set at a time: the exam's reports, or the term report (a student has one of each)
  final total = db.count('SELECT count(*) FROM reports WHERE stream = ? AND term = ? AND exam IS ?', [st, term, latest['exam']]);
  final written = db.count("SELECT count(*) FROM reports WHERE stream = ? AND term = ? AND exam IS ? AND coalesce(comment, '') != ''", [st, term, latest['exam']]);
  final termName = (db.value('SELECT name FROM terms WHERE id = ?', [term]) as String?) ?? 'Term';
  final exam = latest['exam'] == null ? null : db.value('SELECT name FROM exams WHERE id = ?', [latest['exam']]) as String?;
  final mine = a.teaching.where((t) => t.stream == stream).firstOrNull;
  ({String id, String name})? subject;
  var lt = 0, lw = 0;
  if (mine != null) {
    final name = (db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(mine.subject)]) as String?) ?? 'Subject';
    subject = (id: mine.subject, name: name);
    lt = total;
    lw = db.count(
      "SELECT count(*) FROM lines l JOIN reports r ON r.id = l.report WHERE r.stream = ? AND r.term = ? AND r.exam IS ? AND l.subject = ? AND coalesce(l.comment, '') != ''",
      [st, term, latest['exam'], bytesOf(mine.subject)],
    );
  }
  return ReportSet(exam == null ? '$termName reports' : '$exam reports', total, written, subject, lt, lw);
}

/// The user writes the class teacher comment here (class teacher, not register cover).
bool isClassTeacher(Access a, String stream) => a.classStreams.containsKey(stream) && a.classStreams[stream] == null;

/// Register cover with an end date.
int? coverUntil(Access a, String stream) => a.classStreams[stream];

/// Changes some columns of a row through `Local.put`, keeping the others (put inserts the whole
/// row, so NOT NULL columns must be present even when the row exists).
void patch(Local l, Db db, String table, Map<String, Object?> pk, Map<String, Object?> changes) {
  final where = pk.keys.map((k) => '"$k" = ?').join(' AND ');
  final before = db.first('SELECT * FROM "$table" WHERE $where', pk.values.toList());
  l.put(table, {...?before, ...pk, ...changes});
}

// The plan of an automatic exam: what the steps collect (which grades and classes, the subjects with their papers, what each paper covers, the days and
// times, rooms and invigilators, the rules). It is kept as a draft in the school (exam_setups.plan, a JSON text) so that the steps go on later, on another
// device too. This file is the plan itself, its good starting values read from the school, and the making of the solver's input from it.

import 'dart:convert';

import '../data/db.dart';
import '../data/days.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../screens/classes_data.dart' show streamName;
import 'exam_data.dart';
import 'solver.dart';
import 'types_data.dart';

const _day = 86400000;
final _heavy = RegExp(r'math|science|physics|chemistry|biology', caseSensitive: false);
final _practical = RegExp(r'practical|oral|project|coursework|viva', caseSensitive: false);

/// How long a paper out of [marks] usually lasts.
int minutesFor(int marks) => marks <= 30 ? 45 : (marks <= 50 ? 60 : (marks <= 80 ? 90 : (marks <= 100 ? 120 : 150)));

class PlanPaper {
  PlanPaper({required this.id, this.name = '', this.format, required this.marks, required this.minutes, this.practical = false});
  final String id;
  String name;
  String? format;
  int marks;
  int minutes;
  bool practical;

  PlanPaper copy({String? id}) => PlanPaper(id: id ?? this.id, name: name, format: format, marks: marks, minutes: minutes, practical: practical);
  Map<String, Object?> toJson() => {'i': id, if (name.isNotEmpty) 'n': name, if (format != null) 'f': format, 'm': marks, 't': minutes, if (practical) 'p': 1};
  static PlanPaper from(Map j) => PlanPaper(id: '${j['i']}', name: (j['n'] as String?) ?? '', format: j['f'] as String?, marks: (j['m'] as num?)?.toInt() ?? 100, minutes: (j['t'] as num?)?.toInt() ?? 120, practical: j['p'] == 1);
}

class PlanSubject {
  PlanSubject({required this.subject, required this.name, this.on = true, List<PlanPaper>? papers}) : papers = papers ?? [];
  final String subject;
  String name;
  bool on;
  final List<PlanPaper> papers;
  Map<String, Object?> toJson() => {'s': subject, 'n': name, if (!on) 'x': 1, 'p': [for (final p in papers) p.toJson()]};
  static PlanSubject from(Map j) => PlanSubject(subject: '${j['s']}', name: (j['n'] as String?) ?? '', on: j['x'] != 1, papers: [for (final p in (j['p'] as List? ?? const [])) PlanPaper.from(p as Map)]);
}

/// What a paper covers: whole topics and single lessons, from its own subject and from lower grades.
class Cover {
  Cover({Set<String>? topics, Set<String>? lessons}) : topics = topics ?? {}, lessons = lessons ?? {};
  final Set<String> topics;
  final Set<String> lessons;
  bool get isEmpty => topics.isEmpty && lessons.isEmpty;
  Cover copy() => Cover(topics: {...topics}, lessons: {...lessons});
  Map<String, Object?> toJson() => {'t': topics.toList()..sort(), 'l': lessons.toList()..sort()};
  static Cover from(Map j) => Cover(topics: {for (final t in (j['t'] as List? ?? const [])) '$t'}, lessons: {for (final t in (j['l'] as List? ?? const [])) '$t'});
}

class Slot {
  const Slot(this.start, this.end);
  final int start;
  final int end;
  int get length => end - start;
  List<int> toJson() => [start, end];
  static Slot from(Object? j) => Slot((j as List)[0] as int, j[1] as int);
  @override
  bool operator ==(Object other) => other is Slot && other.start == start && other.end == end;
  @override
  int get hashCode => Object.hash(start, end);
}

const defaultSlots = [Slot(480, 630), Slot(660, 810), Slot(840, 960)];

class ExamPlan {
  ExamPlan();
  List<String> grades = [];

  /// Classes that do not sit this exam.
  final Set<String> leftOut = {};

  /// Grade to its subjects with their papers.
  final Map<String, List<PlanSubject>> subjects = {};

  /// Paper to what it covers.
  final Map<String, Cover> cover = {};

  /// Dates (00:00 UTC) off although the weekday is a school day, and on although it is not.
  final Set<int> daysOff = {};
  final Set<int> daysOn = {};

  /// The sessions of a day, and those of a date that differ.
  List<Slot> slots = [...defaultSlots];
  final Map<int, List<Slot>> slotsOf = {};

  /// Class to the room it sits in (its own to begin with).
  final Map<String, String> rooms = {};

  /// Who may invigilate (null: nobody was chosen yet, all teachers are), at most how many times, and the dates each is away.
  List<String>? invigilators;
  int? maxTimes;
  final Map<String, Set<int>> away = {};
  var rules = const XRules();

  /// Papers kept where they are on making the timetable again: paper to (date, start).
  final Map<String, (int, int)> fixed = {};

  /// How far the person has been (the steps before it are complete).
  var reached = 0;

  /// A supplementary exam: only the students on its list sit it (the exam, whose list is read from the school). Its grades are those of the exam it is a second chance for.
  String? suppExam;

  Iterable<PlanPaper> get allPapers sync* {
    for (final g in grades) {
      for (final s in subjects[g] ?? const <PlanSubject>[]) {
        if (!s.on) continue;
        yield* s.papers;
      }
    }
  }

  PlanSubject? subjectOfPaper(String paper) {
    for (final g in subjects.values) {
      for (final s in g) {
        if (s.papers.any((p) => p.id == paper)) return s;
      }
    }
    return null;
  }

  String? gradeOfPaper(String paper) {
    for (final e in subjects.entries) {
      if (e.value.any((s) => s.papers.any((p) => p.id == paper))) return e.key;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'v': 1,
    'g': grades,
    if (leftOut.isNotEmpty) 'lo': leftOut.toList()..sort(),
    's': {for (final e in subjects.entries) e.key: [for (final s in e.value) s.toJson()]},
    'c': {for (final e in cover.entries) e.key: e.value.toJson()},
    if (daysOff.isNotEmpty) 'off': daysOff.toList()..sort(),
    if (daysOn.isNotEmpty) 'on': daysOn.toList()..sort(),
    'sl': [for (final s in slots) s.toJson()],
    if (slotsOf.isNotEmpty) 'so': {for (final e in slotsOf.entries) '${e.key}': [for (final s in e.value) s.toJson()]},
    if (rooms.isNotEmpty) 'r': rooms,
    if (invigilators != null) 'iv': invigilators,
    if (maxTimes != null) 'mx': maxTimes,
    if (away.isNotEmpty) 'aw': {for (final e in away.entries) e.key: e.value.toList()..sort()},
    'ru': [rules.maxPerDay, rules.restMinutes, rules.heavyApart ? 1 : 0, rules.subjectApart ? 1 : 0, rules.practicalAlone ? 1 : 0],
    if (fixed.isNotEmpty) 'fx': {for (final e in fixed.entries) e.key: [e.value.$1, e.value.$2]},
    'rc': reached,
    if (suppExam != null) 'sx': suppExam,
  };

  String encode() => jsonEncode(toJson());

  static ExamPlan decode(String? text) {
    final p = ExamPlan();
    if (text == null || text.isEmpty) return p;
    try {
      final j = jsonDecode(text) as Map;
      p.grades = [for (final g in (j['g'] as List? ?? const [])) '$g'];
      p.leftOut.addAll([for (final s in (j['lo'] as List? ?? const [])) '$s']);
      for (final e in ((j['s'] as Map?) ?? const {}).entries) {
        p.subjects['${e.key}'] = [for (final s in e.value as List) PlanSubject.from(s as Map)];
      }
      for (final e in ((j['c'] as Map?) ?? const {}).entries) {
        p.cover['${e.key}'] = Cover.from(e.value as Map);
      }
      p.daysOff.addAll([for (final d in (j['off'] as List? ?? const [])) d as int]);
      p.daysOn.addAll([for (final d in (j['on'] as List? ?? const [])) d as int]);
      if (j['sl'] != null) p.slots = [for (final s in j['sl'] as List) Slot.from(s)];
      for (final e in ((j['so'] as Map?) ?? const {}).entries) {
        p.slotsOf[int.parse('${e.key}')] = [for (final s in e.value as List) Slot.from(s)];
      }
      for (final e in ((j['r'] as Map?) ?? const {}).entries) {
        p.rooms['${e.key}'] = '${e.value}';
      }
      if (j['iv'] != null) p.invigilators = [for (final s in j['iv'] as List) '$s'];
      p.maxTimes = (j['mx'] as num?)?.toInt();
      for (final e in ((j['aw'] as Map?) ?? const {}).entries) {
        p.away['${e.key}'] = {for (final d in e.value as List) d as int};
      }
      final r = (j['ru'] as List?)?.cast<int>();
      if (r != null && r.length >= 5) p.rules = XRules(maxPerDay: r[0], restMinutes: r[1], heavyApart: r[2] == 1, subjectApart: r[3] == 1, practicalAlone: r[4] == 1);
      for (final e in ((j['fx'] as Map?) ?? const {}).entries) {
        final v = e.value as List;
        p.fixed['${e.key}'] = (v[0] as int, v[1] as int);
      }
      p.reached = (j['rc'] as num?)?.toInt() ?? 0;
      p.suppExam = j['sx'] as String?;
    } catch (_) {
      return ExamPlan();
    }
    return p;
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// What the school offers (the starting values)

/// The grades the school has classes with students in, in school order (never every grade of the curriculum).
List<(String, String)> gradesWithClasses(Db db) {
  final seen = <String>{};
  return [
    for (final c in classesWithStudents(db))
      if (seen.add(c.grade)) (c.grade, c.gradeName),
  ];
}

/// The classes of a grade that have students.
List<XmClass> classesOfGrade(Db db, String grade) => [for (final c in classesWithStudents(db)) if (c.grade == grade) c];

/// The subjects the school teaches in a grade (a class has a teacher for it) that may have exams, in school order, each with the papers the
/// curriculum has for it in this term, else one paper whose marks and minutes are what is usual.
List<PlanSubject> subjectsTaught(Db db, String grade, int termNumber) {
  final out = <PlanSubject>[];
  for (final s in db.select(
    '''SELECT DISTINCT s.id, s.name, s.position FROM subjects s JOIN allocations a ON a.subject = s.id JOIN streams st ON st.id = a.stream
       WHERE s.grade = ? AND st.closed IS NULL AND ${withExams('s')} ORDER BY s.position, s.name''',
    [bytesOf(grade)],
  )) {
    final name = (s['name'] as String?) ?? 'Subject';
    final formats = db.select('SELECT id, name, marks FROM formats WHERE subject = ? AND (term IS NULL OR term <= ?) ORDER BY code, name', [s['id'], termNumber]);
    PlanPaper make(String paperName, String? format, int marks) => PlanPaper(id: hexOf(newId()), name: paperName, format: format, marks: marks, minutes: minutesFor(marks), practical: _practical.hasMatch(paperName));
    out.add(
      PlanSubject(
        subject: hexOf(s['id']),
        name: name,
        papers: formats.length > 1
            ? [for (final f in formats) make((f['name'] as String?) ?? '', hexOf(f['id']), (((f['marks'] as int?) ?? 100)).clamp(1, 1000))]
            : [make('', formats.isEmpty ? null : hexOf(formats.first['id']), formats.isEmpty ? 100 : (((formats.first['marks'] as int?) ?? 100)).clamp(1, 1000))],
      ),
    );
  }
  return out;
}

/// The lower grades of the same curriculum with a subject of the same name: (grade id, grade name, subject id).
List<(String, String, String)> lowerGradesOf(Db db, String grade, String subjectName) => [
  for (final r in db.select(
    '''SELECT g.id, g.name, s.id AS sid FROM grades g JOIN subjects s ON s.grade = g.id
       WHERE g.curriculum = (SELECT curriculum FROM grades WHERE id = ?) AND g.position < (SELECT position FROM grades WHERE id = ?) AND lower(s.name) = lower(?)
       ORDER BY g.position DESC''',
    [bytesOf(grade), bytesOf(grade), subjectName],
  ))
    (hexOf(r['id']), (r['name'] as String?) ?? '', hexOf(r['sid'])),
];

/// What the school has taught of a subject up to now, as far as it is known: the topics and lessons its classes have had work or progress on.
/// Empty when nothing is known.
Cover taughtSoFar(Db db, String subject) {
  final topics = <String>{}, lessons = <String>{};
  final s = bytesOf(subject);
  for (final r in db.select(
    '''SELECT a.item, a.kind FROM assessments a JOIN allocations al ON al.id = a.allocation WHERE al.subject = ?
       UNION SELECT c.item, c.kind FROM coverage c JOIN homeworks h ON h.id = c.homework JOIN allocations al ON al.id = h.allocation WHERE al.subject = ?''',
    [s, s],
  )) {
    (r['kind'] == 1 ? lessons : topics).add(hexOf(r['item']));
  }
  for (final r in db.select('SELECT DISTINCT p.item FROM progress p JOIN topics t ON t.id = p.item WHERE t.subject = ? AND p.status > 0', [s])) {
    topics.add(hexOf(r['item']));
  }
  // a lesson taught means its topic has been begun
  for (final l in lessons.toList()) {
    final t = db.value('SELECT topic FROM lessons WHERE id = ?', [bytesOf(l)]);
    if (t != null) topics.add(hexOf(t));
  }
  return Cover(topics: topics, lessons: {});
}

/// Everything of a subject: all its topics.
Cover allTopics(Db db, String subject) => Cover(topics: {for (final t in db.select('SELECT id FROM topics WHERE subject = ?', [bytesOf(subject)])) hexOf(t['id'])});

/// A starting plan for an exam: every grade the school has classes in, all of their classes, the subjects taught with their papers, and what was taught.
ExamPlan startingPlan(Db db, {required int termNumber}) {
  final p = ExamPlan();
  p.grades = [for (final g in gradesWithClasses(db)) g.$1];
  for (final g in p.grades) {
    p.subjects[g] = subjectsTaught(db, g, termNumber);
    for (final s in p.subjects[g]!) {
      final known = taughtSoFar(db, s.subject);
      final base = known.isEmpty ? allTopics(db, s.subject) : known;
      for (final pp in s.papers) {
        p.cover[pp.id] = base.copy();
      }
    }
    for (final c in classesOfGrade(db, g)) {
      p.rooms[c.id] = c.name;
    }
  }
  return p;
}

/// The plan of a supplementary exam: the grades and classes of the students on its list, and only the subjects somebody sits.
ExamPlan suppPlan(Db db, String exam, {required int termNumber}) {
  final p = startingPlan(db, termNumber: termNumber);
  final takers = examTakers(db, exam);
  final subjects = {for (final t in takers) t.subject};
  final inClass = <String>{};
  for (final t in takers) {
    final c = db.value('SELECT s.id FROM placements p JOIN streams s ON s.id = p.stream WHERE p.student = ? AND p."left" IS NULL AND s.closed IS NULL LIMIT 1', [bytesOf(t.student)]);
    if (c != null) inClass.add(hexOf(c));
  }
  p.suppExam = exam;
  for (final g in [...p.grades]) {
    final list = [for (final s in p.subjects[g] ?? const <PlanSubject>[]) if (subjects.contains(s.subject)) s];
    final classes = classesOfGrade(db, g).where((c) => inClass.contains(c.id)).toList();
    if (list.isEmpty || classes.isEmpty) {
      p.grades.remove(g);
      p.subjects.remove(g);
      continue;
    }
    p.subjects[g] = list;
    for (final c in classesOfGrade(db, g)) {
      if (!inClass.contains(c.id)) p.leftOut.add(c.id);
    }
  }
  p.cover.removeWhere((k, _) => p.subjectOfPaper(k) == null);
  return p;
}

/// Subjects of a grade that came later (the school added a class or subject since the draft): the plan keeps its own and adds the new ones switched off.
void refreshPlan(Db db, ExamPlan p, int termNumber) {
  for (final g in p.grades) {
    final have = {for (final s in p.subjects[g] ?? const <PlanSubject>[]) s.subject};
    final now = subjectsTaught(db, g, termNumber);
    final list = p.subjects.putIfAbsent(g, () => []);
    for (final s in now) {
      if (have.contains(s.subject)) continue;
      s.on = p.subjects[g]!.isEmpty;
      list.add(s);
      for (final pp in s.papers) {
        p.cover[pp.id] = allTopics(db, s.subject);
      }
    }
    for (final c in classesOfGrade(db, g)) {
      p.rooms.putIfAbsent(c.id, () => c.name);
    }
  }
}

/// Give the subjects of other grades the papers (names, marks, minutes) this grade has for the same subjects, matched by name. Returns how many subjects changed.
int copyPapers(Db db, ExamPlan p, String from, List<String> to) {
  var n = 0;
  for (final g in to) {
    if (g == from) continue;
    for (final target in p.subjects[g] ?? const <PlanSubject>[]) {
      final source = (p.subjects[from] ?? const <PlanSubject>[]).where((x) => x.name.toLowerCase() == target.name.toLowerCase()).firstOrNull;
      if (source == null) continue;
      for (final old in target.papers) {
        p.cover.remove(old.id);
      }
      target
        ..on = source.on
        ..papers.clear();
      final known = taughtSoFar(db, target.subject);
      for (final pp in source.papers) {
        final copy = pp.copy(id: hexOf(newId()));
        target.papers.add(copy);
        p.cover[copy.id] = (known.isEmpty ? allTopics(db, target.subject) : known).copy();
      }
      n++;
    }
  }
  return n;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Days

/// The dates the exam sits on: from its first to its last day, the school's days, with the ones switched off left out and the ones switched on put in.
List<int> examDates(ExamPlan p, int starts, int ends, {int? mask}) {
  final days = mask ?? schoolDays;
  final out = <int>[];
  for (var d = _dayOf(starts); d <= _dayOf(ends); d += _day) {
    final wd = DateTime.fromMillisecondsSinceEpoch(d, isUtc: true).weekday;
    final normally = teachesOn(wd, days);
    if (p.daysOn.contains(d) || (normally && !p.daysOff.contains(d))) out.add(d);
  }
  return out;
}

int _dayOf(int ms) => ms - (ms % _day);

List<Slot> slotsOn(ExamPlan p, int date) => p.slotsOf[date] ?? p.slots;

// ---------------------------------------------------------------------------------------------------------------------------------
// Making the solver's input

/// The people who may invigilate: teachers and staff who are not stopped, with their names.
List<(String, String)> staffPool(Db db) => [
  for (final r in db.select('SELECT u.id, u.name FROM staff s JOIN users u ON u.id = s.user WHERE s.status <> 2 ORDER BY u.name'))
    (hexOf(r['id']), (r['name'] as String?) ?? 'Staff'),
];

/// Normal lessons by teacher and weekday, in minutes: from the published timetable, for classes that do not sit the exam (their lessons go on).
Map<String, Map<int, List<(int, int)>>> lessonsByTeacher(Db db, Set<String> inExam) {
  final out = <String, Map<int, List<(int, int)>>>{};
  for (final r in db.select(
    '''SELECT al.teacher, al.stream, sl.day, sl.span, p.starts, p.ends, p.position, p.schedule
       FROM slots sl JOIN timetables t ON t.id = sl.timetable AND t.status = 1 JOIN allocations al ON al.id = sl.allocation JOIN periods p ON p.id = sl.period WHERE sl.week = 0''',
  )) {
    if (inExam.contains(hexOf(r['stream']))) continue;
    var end = (r['ends'] as int?) ?? 0;
    if (((r['span'] as int?) ?? 1) > 1) {
      final next = db.value('SELECT ends FROM periods WHERE schedule = ? AND position = ?', [r['schedule'], ((r['position'] as int?) ?? 0) + 1]) as int?;
      if (next != null) end = next;
    }
    (out.putIfAbsent(hexOf(r['teacher']), () => {}).putIfAbsent((r['day'] as int?) ?? 1, () => [])).add(((r['starts'] as int?) ?? 0, end));
  }
  return out;
}

/// The sittings of other exams whose exam timetable is out and that are not finished, between two dates: who sits and who invigilates them.
List<XBusy> otherExams(Db db, String? exam, int from, int to) {
  if (!db.hasTable('exam_sittings')) return const [];
  final rows = db.select(
    '''SELECT x.id, x.day, x.starts, x.ends, e.id AS exam, e.name, p.grade, p.subject FROM exam_sittings x JOIN exams e ON e.id = x.exam JOIN papers p ON p.id = x.paper
       WHERE e.timetable IS NOT NULL AND e.status < 4 AND x.day >= ? AND x.day <= ?${exam == null ? '' : ' AND e.id <> ?'}''',
    [from, to, if (exam != null) bytesOf(exam)],
  );
  if (rows.isEmpty) return const [];
  final takes = Takes.of(db);
  final kids = <String, List<String>>{};
  List<String> of(String grade) => kids[grade] ??= [for (final c in classesOfGrade(db, grade)) for (final k in classStudents(db, c.id)) k.id];
  final lists = <String, Map<String, Set<String>>?>{};
  return [
    for (final r in rows)
      () {
        final id = hexOf(r['exam']), subject = hexOf(r['subject']);
        final list = lists.putIfAbsent(id, () => suppListOf(db, id));
        return XBusy(
          exam: (r['name'] as String?) ?? 'another exam',
          date: (r['day'] as int?) ?? 0,
          starts: (r['starts'] as int?) ?? 0,
          ends: (r['ends'] as int?) ?? 0,
          students: {for (final k in of(hexOf(r['grade']))) if (takes.takes(k, subject) && onList(list, k, subject)) k},
          staff: {for (final d in db.select('SELECT invigilator FROM exam_duties WHERE sitting = ? AND invigilator IS NOT NULL', [r['id']])) hexOf(d['invigilator'])},
        );
      }(),
  ];
}

/// The input of the solver, read from the plan and the school. [starts] and [ends] are the exam's first and last day.
XInput buildInput(Db db, ExamPlan p, {required int starts, required int ends, String? exam, int seed = 1, Map<String, XTime> keep = const {}, int effort = 1}) {
  final takes = Takes.of(db);
  // A supplementary exam: a student sits a subject only when on its list.
  final listed = <String, Set<String>>{};
  if (p.suppExam != null) {
    for (final t in examTakers(db, p.suppExam!)) {
      (listed[t.subject] ??= {}).add(t.student);
    }
  }
  bool sits(String student, String subject) => p.suppExam == null || (listed[subject]?.contains(student) ?? false);
  final dates = examDates(p, starts, ends);
  final days = [for (final d in dates) XDay(d, [for (final s in slotsOn(p, d)) XSlot(s.start, s.end)])];
  final papers = <XPaper>[];
  final classes = <XClass>[];
  final inExam = <String>{};
  for (final g in p.grades) {
    final gradeName = (db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(g)]) as String?) ?? '';
    final cs = [for (final c in classesOfGrade(db, g)) if (!p.leftOut.contains(c.id)) c];
    if (cs.isEmpty) continue;
    for (final c in cs) {
      classes.add(XClass(c.id, c.name, g, room: p.rooms[c.id]));
      inExam.add(c.id);
    }
    final kids = {for (final c in cs) c.id: classStudents(db, c.id)};
    for (final s in p.subjects[g] ?? const <PlanSubject>[]) {
      if (!s.on) continue;
      for (final (i, pp) in s.papers.indexed) {
        final students = <String>{};
        final inClasses = <String>[];
        for (final c in cs) {
          final mine = [for (final k in kids[c.id]!) if (takes.takes(k.id, s.subject) && sits(k.id, s.subject)) k.id];
          if (mine.isNotEmpty) inClasses.add(c.id);
          students.addAll(mine);
        }
        if (students.isEmpty) continue;
        papers.add(
          XPaper(
            id: pp.id,
            grade: g,
            subject: s.subject,
            name: '$gradeName ${s.name}${pp.name.isEmpty ? '' : ' ${pp.name}'}'.trim(),
            minutes: pp.minutes,
            students: students,
            classes: inClasses,
            heavy: _heavy.hasMatch(s.name),
            practical: pp.practical,
            order: i,
          ),
        );
      }
    }
  }
  final pool = p.invigilators ?? [for (final t in db.select('SELECT user FROM teachers')) hexOf(t['user'])];
  final names = {for (final x in staffPool(db)) x.$1: x.$2};
  final lessons = lessonsByTeacher(db, inExam);
  final teaches = <String, Set<String>>{};
  for (final a in db.select('SELECT teacher, stream, subject FROM allocations')) {
    (teaches[hexOf(a['teacher'])] ??= {}).add('${hexOf(a['stream'])}|${hexOf(a['subject'])}');
  }
  final staff = [
    for (final id in pool)
      if (names.containsKey(id)) XStaff(id: id, name: names[id]!, max: p.maxTimes, away: p.away[id] ?? const {}, lessons: lessons[id] ?? const {}, teaches: teaches[id] ?? const {}),
  ];
  return XInput(days: days, papers: papers, classes: classes, staff: staff, rules: p.rules, busy: otherExams(db, exam ?? p.suppExam, _dayOf(starts), ends), keep: keep, seed: seed, effort: effort);
}

String roomOf(ExamPlan p, Db db, String stream) => p.rooms[stream] ?? streamName(db, stream);

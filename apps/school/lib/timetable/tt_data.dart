// A timetable as the views and the printout read it: lessons (a joint lesson is one lesson, with all its classes, subjects and teachers),
// the times that run along the top (by the clock, never by "Lesson 1"), and rows of days, classes, teachers or subjects.
// Classes with other bell times (a short Friday, the lower grades) keep their own times: a lesson is always put under the time it
// starts at, so it can never sit under a wrong one.

import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../screens/class_teacher.dart' show classTeachersOf;
import '../ui/swatches.dart';

class TtStream {
  const TtStream(this.id, this.name, this.grade, this.gradeName, this.gradePosition, this.schedule, this.colour);
  final String id;
  final String name;
  final String grade;
  final String gradeName;
  final int gradePosition;
  final String? schedule;
  final int colour;

  /// "7 Blue": the grade's number and the class, as it is written elsewhere in the app.
  String get label {
    final digits = RegExp(r'\d+').firstMatch(gradeName)?.group(0);
    return '${digits ?? gradeName} $name'.trim();
  }
}

class TtPeriod {
  const TtPeriod(this.id, this.schedule, this.name, this.starts, this.ends, this.kind, this.position);
  final String id;
  final String schedule;
  final String name;
  final int starts;
  final int ends;

  /// 0 a lesson, anything else a break or another period that keeps its name.
  final int kind;
  final int position;
}

/// One class's share of a lesson: its subject and the teacher who takes it.
typedef TtPart = ({String stream, String subject, String teacher});

/// One lesson, in one class's row or (a joint lesson) in all of its classes' rows.
class TtLesson {
  TtLesson({
    required this.slots,
    required this.day,
    required this.week,
    required this.starts,
    required this.ends,
    required this.firstEnds,
    required this.streams,
    required this.subjects,
    required this.teachers,
    this.joint,
    this.room,
    this.allocations = const [],
    this.span = 1,
    Set<String>? schedules,
    List<TtPart>? parts,
  }) : schedules = schedules ?? {},
       parts = parts ?? [];
  final List<String> slots;
  final List<String> allocations;

  /// Who takes part, one for each allocation: which class has which subject with which teacher (a joint lesson has several).
  final List<TtPart> parts;

  /// How many periods the lesson takes (a double is 2).
  final int span;
  final int day;

  /// 0 every week, 1 and 2 the weeks that alternate.
  final int week;
  final int starts;
  final int ends;

  /// When the first period of the lesson ends (a double is two periods).
  final int firstEnds;
  final List<String> streams;
  final List<String> subjects;
  final List<String> teachers;

  /// The bell times (schedules) the lesson sits in.
  final Set<String> schedules;
  final String? joint;
  final String? room;
  bool get isJoint => joint != null;
}

/// A column of the time row: from [starts] to [ends]; [name] is kept for a break or another period that is not a lesson.
class TtCol {
  const TtCol(this.starts, this.ends, this.lesson, this.name, [this.numbers = const []]);
  final int starts;
  final int ends;
  final bool lesson;
  final String? name;

  /// The number of the lesson in the day of the classes that use this time (1, 2, 3 ...). A break has none. When two bell times that share
  /// this time count it differently, both numbers are here.
  final List<int> numbers;

  /// What the head shows above the times: the number only ("3", or "2/3" where bell times disagree), nothing for a break.
  String get number => lesson ? numbers.join('/') : '';
}

class TtBook {
  TtBook({
    required this.id,
    required this.name,
    required this.status,
    required this.termName,
    required this.streams,
    required this.periods,
    required this.lessons,
    required this.teacherNames,
    required this.subjectNames,
    required this.jointNames,
    required this.colours,
    required this.days,
    required this.subjectGrades,
    this.variants = const {},
    this.mainSchedule = const {},
    this.classTeachers = const {},
  });
  final String id;
  final String name;
  final int status;
  final String? termName;
  final Map<String, TtStream> streams;
  final Map<String, TtPeriod> periods;
  final List<TtLesson> lessons;
  final Map<String, String> teacherNames;
  final Map<String, String> subjectNames;
  final Map<String, String> jointNames;
  final Colours colours;
  final List<int> days;

  /// subject -> the grade it belongs to
  final Map<String, String> subjectGrades;

  /// A full schedule -> the schedules that stand in for it on some days: (schedule, weekday bitmask).
  final Map<String, List<(String, int)>> variants;

  /// A class -> the bell times its lessons here sit in (not those it follows now, when they were changed since).
  final Map<String, String> mainSchedule;

  /// A class -> the names of its class teachers (empty when the book is only one teacher's own lessons).
  final Map<String, List<String>> classTeachers;

  static String _s(Object? v) => hexOf(v);

  /// Loads one timetable; with a [student], only the lessons of the subjects they take. [unsaved] gives the lessons of one that was just
  /// made and is not saved yet (rows as in the table slots).
  static TtBook load(Db db, String id, {List<int>? weekdays, String? student, List<Map<String, Object?>>? unsaved}) {
    final tt = db.first('SELECT t.name, t.status, tm.name AS term FROM timetables t LEFT JOIN terms tm ON tm.id = t.term WHERE t.id = ?', [bytesOf(id)]);
    final streams = <String, TtStream>{
      for (final r in db.select(
        'SELECT s.id, s.name, s.grade, s.schedule, g.name AS gname, g.position AS gpos FROM streams s LEFT JOIN grades g ON g.id = s.grade',
      ))
        _s(r['id']): TtStream(
          _s(r['id']),
          (r['name'] as String?) ?? '',
          r['grade'] == null ? '' : _s(r['grade']),
          (r['gname'] as String?) ?? '',
          (r['gpos'] as int?) ?? 0,
          r['schedule'] == null ? null : _s(r['schedule']),
          0,
        ),
    };
    final colours = Colours.of(db);
    final coloured = {
      for (final e in streams.entries)
        e.key: TtStream(e.value.id, e.value.name, e.value.grade, e.value.gradeName, e.value.gradePosition, e.value.schedule, colours.stream[e.key] ?? 0),
    };
    final periods = {
      for (final r in db.select('SELECT id, schedule, name, starts, ends, kind, position FROM periods'))
        _s(r['id']): TtPeriod(
          _s(r['id']),
          _s(r['schedule']),
          (r['name'] as String?) ?? '',
          (r['starts'] as int?) ?? 0,
          (r['ends'] as int?) ?? 0,
          (r['kind'] as int?) ?? 0,
          (r['position'] as int?) ?? 0,
        ),
    };
    final alloc = {
      for (final r in db.select('SELECT id, stream, subject, teacher, member FROM allocations'))
        _s(r['id']): (stream: _s(r['stream']), subject: _s(r['subject']), teacher: _s(r['teacher']), member: r['member'] == null ? null : _s(r['member'])),
    };
    final jointOf = <String, String>{};
    final jointNames = <String, String>{};
    if (db.hasTable('joints')) {
      for (final r in db.select('SELECT id, joint FROM joint_members')) {
        jointOf[_s(r['id'])] = _s(r['joint']);
      }
      for (final r in db.select('SELECT id, name FROM joints')) {
        jointNames[_s(r['id'])] = (r['name'] as String?) ?? '';
      }
    }
    final takes = student == null ? null : Takes.of(db);
    final slots = unsaved ?? db.select('SELECT id, day, period, span, week, allocation, room FROM slots WHERE timetable = ? ORDER BY day, period', [bytesOf(id)]);
    // the last period of a lesson ends the lesson: a double covers the next period of the same bell times
    final bySchedule = <String, List<TtPeriod>>{};
    for (final p in periods.values) {
      (bySchedule[p.schedule] ??= []).add(p);
    }
    for (final l in bySchedule.values) {
      l.sort((a, b) => a.position.compareTo(b.position));
    }
    final groups = <String, TtLesson>{};
    final out = <TtLesson>[];
    for (final r in slots) {
      final a = alloc[_s(r['allocation'])];
      final p = periods[_s(r['period'])];
      if (a == null || p == null) continue;
      if (student != null && !takes!.attends(student, a.subject, a.member)) continue;
      final span = (r['span'] as int?) ?? 1;
      var end = p.ends;
      final list = bySchedule[p.schedule] ?? const [];
      final at = list.indexWhere((x) => x.id == p.id);
      if (at >= 0 && at + span - 1 < list.length) end = list[at + span - 1].ends;
      final joint = a.member == null ? null : jointOf[a.member];
      final day = (r['day'] as int?) ?? 0, week = (r['week'] as int?) ?? 0;
      final key = joint == null ? _s(r['id']) : '$joint|$day|$week|${p.starts}';
      final room = r['room'] as String?;
      final existing = groups[key];
      if (existing == null) {
        final l = TtLesson(
          slots: [_s(r['id'])],
          allocations: [_s(r['allocation'])],
          span: span,
          day: day,
          week: week,
          starts: p.starts,
          ends: end,
          firstEnds: p.ends,
          streams: [a.stream],
          subjects: [a.subject],
          teachers: [a.teacher],
          joint: joint,
          room: room,
          schedules: {p.schedule},
          parts: [(stream: a.stream, subject: a.subject, teacher: a.teacher)],
        );
        groups[key] = l;
        out.add(l);
      } else {
        existing.slots.add(_s(r['id']));
        existing.allocations.add(_s(r['allocation']));
        existing.schedules.add(p.schedule);
        existing.parts.add((stream: a.stream, subject: a.subject, teacher: a.teacher));
        if (!existing.streams.contains(a.stream)) existing.streams.add(a.stream);
        if (!existing.subjects.contains(a.subject)) existing.subjects.add(a.subject);
        if (!existing.teachers.contains(a.teacher)) existing.teachers.add(a.teacher);
      }
    }
    final variants = <String, List<(String, int)>>{};
    for (final r in db.select('SELECT id, base, days FROM schedules WHERE base IS NOT NULL')) {
      (variants[_s(r['base'])] ??= []).add((_s(r['id']), (r['days'] as int?) ?? 0));
    }
    // the bell times a class's lessons sit in: the full schedule, whether a lesson is in it or in one that stands in for it
    final baseOf = {for (final e in variants.entries) for (final v in e.value) v.$1: e.key};
    final mainSchedule = <String, String>{};
    for (final l in out) {
      for (final st in l.streams) {
        for (final sch in l.schedules) {
          mainSchedule.putIfAbsent(st, () => baseOf[sch] ?? sch);
        }
      }
    }
    final teacherNames = {
      for (final r in db.select('SELECT id, name FROM users WHERE id IN (SELECT user FROM teachers) OR id IN (SELECT teacher FROM allocations)')) _s(r['id']): (r['name'] as String?) ?? '',
    };
    final subjects = db.select('SELECT id, name, grade FROM subjects');
    return TtBook(
      id: id,
      name: (tt?['name'] as String?) ?? 'Timetable',
      status: (tt?['status'] as int?) ?? 1,
      termName: tt?['term'] as String?,
      streams: coloured,
      periods: periods,
      lessons: out,
      teacherNames: teacherNames,
      subjectNames: {for (final r in subjects) _s(r['id']): (r['name'] as String?) ?? ''},
      jointNames: jointNames,
      colours: colours,
      days: weekdays ?? const [1, 2, 3, 4, 5],
      subjectGrades: {for (final r in subjects) _s(r['id']): _s(r['grade'])},
      variants: variants,
      mainSchedule: mainSchedule,
      classTeachers: _classTeachers(db, {for (final l in out) ...l.streams}),
    );
  }

  static Map<String, List<String>> _classTeachers(Db db, Set<String> ids) {
    final out = <String, List<String>>{};
    try {
      for (final id in ids) {
        final names = [for (final h in classTeachersOf(db, id)) h.name];
        if (names.isNotEmpty) out[id] = names;
      }
    } catch (_) {
      // a school that has no roles yet
    }
    return out;
  }

  /// Only the lessons a teacher takes part in.
  TtBook only({required String teacher}) => TtBook(
    id: id,
    name: name,
    status: status,
    termName: termName,
    streams: streams,
    periods: periods,
    lessons: [
      for (final l in lessons)
        if (l.teachers.contains(teacher)) l,
    ],
    teacherNames: teacherNames,
    subjectNames: subjectNames,
    jointNames: jointNames,
    colours: colours,
    days: days,
    subjectGrades: subjectGrades,
    variants: variants,
    mainSchedule: mainSchedule,
  );

  /// The periods of the bell times a class follows on a day (the stand-in of a short day), in order.
  List<TtPeriod> periodsOf(String stream, int day) {
    final base = mainSchedule[stream] ?? streams[stream]?.schedule;
    if (base == null) return const [];
    var schedule = base;
    for (final v in variants[base] ?? const <(String, int)>[]) {
      if (v.$2 & (1 << (day - 1)) != 0) schedule = v.$1;
    }
    return [
      for (final p in periods.values)
        if (p.schedule == schedule) p,
    ]..sort((a, b) => a.position != b.position ? a.position.compareTo(b.position) : a.starts.compareTo(b.starts));
  }

  /// The times (start, end) a class has on a day: the bell times it follows, or those that stand in for them that day (a short Friday).
  Set<(int, int)> intervalsOf(String stream, int day) {
    final base = mainSchedule[stream] ?? streams[stream]?.schedule;
    if (base == null) return const {};
    var schedule = base;
    for (final v in variants[base] ?? const <(String, int)>[]) {
      if (v.$2 & (1 << (day - 1)) != 0) schedule = v.$1;
    }
    return {
      for (final p in periods.values)
        if (p.schedule == schedule) (p.starts, p.ends),
    };
  }

  String teacherName(String id) => teacherNames[id] ?? 'A teacher';
  String subjectName(String id) => subjectNames[id] ?? 'A subject';
  String streamLabel(String id) => streams[id]?.label ?? 'A class';

  /// The grades that have lessons here, in order.
  List<({String id, String name})> get grades {
    final seen = <String, ({String id, String name, int pos})>{};
    for (final l in lessons) {
      for (final s in l.streams) {
        final st = streams[s];
        if (st != null) seen[st.grade] = (id: st.grade, name: st.gradeName, pos: st.gradePosition);
      }
    }
    final list = seen.values.toList()..sort((a, b) => a.pos.compareTo(b.pos));
    return [for (final g in list) (id: g.id, name: g.name)];
  }

  /// Classes with lessons here (for [grade] when given), by grade then name.
  List<TtStream> classes({String? grade}) {
    final ids = {for (final l in lessons) ...l.streams};
    final list = [
      for (final id in ids)
        if (streams[id] != null && (grade == null || streams[id]!.grade == grade)) streams[id]!,
    ];
    list.sort((a, b) => a.gradePosition != b.gradePosition ? a.gradePosition.compareTo(b.gradePosition) : a.name.compareTo(b.name));
    return list;
  }

  /// Teachers and subjects that have lessons here, by name.
  List<String> get teachersWithLessons => ({for (final l in lessons) ...l.teachers}.toList()..sort((a, b) => teacherName(a).compareTo(teacherName(b))));
  List<String> get subjectsWithLessons => ({for (final l in lessons) ...l.subjects}.toList()..sort((a, b) => subjectName(a).compareTo(subjectName(b))));

  /// The times for a set of lessons and classes: every interval the classes in play use, in the order of the day. A lesson period is a
  /// lesson column unless every class that has that time has a break or another named period there.
  List<TtCol> columns(Iterable<TtLesson> shown, Iterable<String> streamIds) {
    final cols = <(int, int), (bool, String?)>{};
    final numbers = <(int, int), List<int>>{};
    // the number of a lesson period in its own bell times: breaks do not count
    final numberOf = <String, int>{};
    final bySch = <String, List<TtPeriod>>{};
    for (final p in periods.values) {
      if (p.kind == 0) (bySch[p.schedule] ??= []).add(p);
    }
    for (final l in bySch.values) {
      l.sort((a, b) => a.position != b.position ? a.position.compareTo(b.position) : a.starts.compareTo(b.starts));
      for (var i = 0; i < l.length; i++) {
        numberOf[l[i].id] = i + 1;
      }
    }
    void add(TtPeriod p) {
      final k = (p.starts, p.ends);
      final old = cols[k];
      final lesson = p.kind == 0;
      cols[k] = (lesson || (old?.$1 ?? false), lesson ? null : (old?.$2 ?? p.name));
      final n = numberOf[p.id];
      if (n != null) {
        final list = numbers[k] ??= [];
        if (!list.contains(n)) list.add(n);
      }
    }

    // the bell times each class has lessons in (a short Friday has its own), and what it follows besides
    final used = <String>{};
    for (final l in shown) {
      used.addAll(l.schedules);
    }
    for (final id in streamIds) {
      final sch = mainSchedule[id] ?? streams[id]?.schedule;
      if (sch != null) used.add(sch);
    }
    if (used.isEmpty) used.addAll({for (final p in periods.values) p.schedule});
    for (final p in periods.values) {
      if (used.contains(p.schedule)) add(p);
    }
    final keys = cols.keys.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    return [for (final k in keys) TtCol(k.$1, k.$2, cols[k]!.$1, cols[k]!.$2, [...?numbers[k]]..sort())];
  }
}

/// A row of a view: its labels (day, grade, class), and the lessons that go in it.
class TtRow {
  TtRow({required this.labels, required this.lessons, this.day = 0, this.stream, this.firstOfDay = false, this.firstOfGroup = false, this.has, this.dayBand, this.gradeBand});
  final List<String> labels;
  final List<TtLesson> lessons;
  final int day;
  final String? stream;
  final bool firstOfDay;
  final bool firstOfGroup;

  /// The times this row's class has on its day (a column not in it is not part of its bell times); null when the row is not one class.
  final Set<(int, int)>? has;

  /// The words of the day band that stands above this row (the first row of a day), and of the grade band (the first of a grade in it).
  final String? dayBand;
  final String? gradeBand;
}

/// The columns a lesson sits under: the one with its own first period's times, and on to the last that is over by the time the lesson
/// ends (a double covers two). Another class's bell times that overlap are never the lesson's column, so a lesson is never under a wrong time.
(int, int)? columnsOf(List<TtCol> cols, TtLesson l) {
  var first = cols.indexWhere((c) => c.starts == l.starts && c.ends == l.firstEnds);
  if (first < 0) first = cols.indexWhere((c) => c.lesson && c.starts >= l.starts && c.starts < l.ends);
  if (first < 0) return null;
  var last = first;
  for (var i = first + 1; i < cols.length; i++) {
    final c = cols[i];
    if (c.starts >= l.firstEnds && c.starts < l.ends && c.ends <= l.ends) last = i;
  }
  return (first, last);
}

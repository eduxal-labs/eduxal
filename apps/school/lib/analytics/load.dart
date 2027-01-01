// Reads the rows the analysis needs from the school's tables on the device, in a few plain queries (ids as hex text made by SQLite), and
// keeps the result until a table it was made from changes. Offline always: nothing here asks the network.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../data/db.dart';
import '../data/takes.dart';
import '../exams/types_data.dart' show decodeParts;
import 'dataset.dart';
import 'model.dart';
import 'school_grading.dart';
import 'series.dart';

/// The tables whose change makes what was kept out of date.
const analysisTables = {
  'results', 'papers', 'exams', 'placements', 'students', 'streams', 'grades', 'subjects', 'formats', 'bands', 'curriculums', 'absences',
  'reports', 'lines', 'allocations', 'takes', 'terms', 'topics', 'progress', 'joints', 'joint_members', 'joint_classes', 'joint_students', 'users',
  'exam_marks', 'exam_entries', 'exam_takers', 'exam_rules', 'exam_sources', 'answers', 'picks', 'school_bands',
};

String _s(Object? v) => v is String ? v : '';
int _i(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);
bool _b(Object? v) => v == 1 || v == true;

String _h(String col) => 'lower(hex($col))';

/// The same for a column that may be empty: SQLite's hex of nothing is an empty text, not nothing.
String _hn(String col) => 'CASE WHEN $col IS NULL THEN NULL ELSE lower(hex($col)) END';

/// Loads everything in one go.
Dataset loadDataset(Db db) {
  final has = db.hasTable;
  List<List<Object?>> rows(String sql, [List<Object?> args = const []]) => db.raw.select(sql, args).rows;
  final students = [for (final r in rows('SELECT ${_h('id')}, name, number, gender FROM students')) AStudent(_s(r[0]), _s(r[1]), _i(r[2]), _i(r[3]))];
  final grades = [for (final r in rows('SELECT ${_h('id')}, name, position, ${_h('curriculum')} FROM grades')) AGrade(_s(r[0]), _s(r[1]), _i(r[2]), _s(r[3]))];
  final classes = [
    for (final r in rows('SELECT ${_h('id')}, name, ${_h('grade')}, year, closed, subject FROM streams'))
      AClass(_s(r[0]), _s(r[1]), _s(r[2]), _i(r[3]), closed: r[4] != null, group: r[5] != null),
  ];
  final subjects = [
    for (final r in rows('SELECT ${_h('id')}, name, ${_h('grade')}, position, optional, own, exams FROM subjects'))
      ASubject(_s(r[0]), _s(r[1]), _s(r[2]), _i(r[3]), optional: _b(r[4]), exams: !_b(r[5]) || r[6] == null || _b(r[6])),
  ];
  final terms = [for (final r in rows('SELECT ${_h('id')}, name, year, number, starts, ends FROM terms')) ATerm(_s(r[0]), _s(r[1]), _i(r[2]), _i(r[3]), _i(r[4]), _i(r[5]))];
  // what the exam types are made of: the sources of a consolidated exam or a year average, the exam a supplementary exam is a second chance for
  final sources = <String, List<(String, int)>>{};
  if (has('exam_sources')) {
    for (final r in rows('SELECT ${_h('exam')}, ${_h('source')}, weight FROM exam_sources ORDER BY position, source')) {
      (sources[_s(r[0])] ??= []).add((_s(r[1]), _i(r[2])));
    }
  }
  if (has('exam_rules')) {
    for (final r in rows('SELECT ${_h('exam')}, ${_h('base')} FROM exam_rules WHERE type = 3 AND base IS NOT NULL')) {
      sources[_s(r[0])] = [(_s(r[1]), 0)];
    }
  }
  final markSubjects = <String, Set<String>>{};
  if (has('exam_marks')) {
    for (final r in rows('SELECT DISTINCT ${_h('exam')}, ${_h('subject')} FROM exam_marks WHERE mark IS NOT NULL')) {
      (markSubjects[_s(r[0])] ??= {}).add(_s(r[1]));
    }
    // a family has no list of sources, but the parts written beside its child's marks name them
    for (final r in rows('SELECT ${_h('exam')}, max(parts) FROM exam_marks WHERE parts IS NOT NULL GROUP BY exam')) {
      if (sources.containsKey(_s(r[0]))) continue;
      sources[_s(r[0])] = [for (final p in decodeParts(r[1])) (p.source, p.weight)];
    }
  }
  final takers = <String, Set<String>>{};
  if (has('exam_takers')) {
    for (final r in rows('SELECT ${_h('exam')}, ${_h('student')}, ${_h('subject')} FROM exam_takers')) {
      (takers[_s(r[0])] ??= {}).add('${_s(r[1])}|${_s(r[2])}');
    }
  }
  final exams = [
    for (final r in rows('SELECT ${_h('id')}, name, ${_h('term')}, starts, status, type FROM exams'))
      AExam(_s(r[0]), _s(r[1]), _s(r[2]), _i(r[3]), _i(r[4]),
          type: r[5] == null ? 1 : _i(r[5]), sources: [for (final x in sources[_s(r[0])] ?? const <(String, int)>[]) x.$1], weights: [for (final x in sources[_s(r[0])] ?? const <(String, int)>[]) x.$2]),
  ];
  final papers = [
    for (final r in rows(
      'SELECT ${_h('p.id')}, ${_h('p.exam')}, ${_h('p.grade')}, ${_h('p.subject')}, p.marks, ${_hn('p.format')}, coalesce(p.name, f.name), coalesce(f.weight, 0) FROM papers p LEFT JOIN formats f ON f.id = p.format',
    ))
      APaper(_s(r[0]), _s(r[1]), _s(r[2]), _s(r[3]), _i(r[4]), format: r[5] == null ? null : _s(r[5]), formatName: r[6] as String?, weight: _i(r[7])),
  ];
  final absences = has('absences') ? {for (final r in rows('SELECT ${_h('student')}, ${_h('item')} FROM absences')) '${_s(r[0])}|${_s(r[1])}'} : <String>{};
  // an exam the school keeps itself writes its absences beside the results
  if (has('exam_entries')) {
    for (final r in rows('SELECT ${_h('student')}, ${_h('paper')} FROM exam_entries WHERE absent = 1')) {
      absences.add('${_s(r[0])}|${_s(r[1])}');
    }
  }
  final placements = [for (final r in rows('SELECT ${_h('stream')}, ${_h('student')}, joined, "left" FROM placements')) APlacement(_s(r[0]), _s(r[1]), _i(r[2]), r[3] as int?)];

  final allocations = [
    for (final r in rows('SELECT ${_h('stream')}, ${_h('subject')}, ${_h('teacher')}, ${_hn('member')} FROM allocations'))
      AAllocation(_s(r[0]), _s(r[1]), _s(r[2]), r[3] == null ? null : _s(r[3])),
  ];
  final teachers = {for (final r in rows('SELECT ${_h('id')}, name FROM users')) _s(r[0]): _s(r[1])};

  // the scales: bands by curriculum
  final bandsBy = <String, List<Band>>{};
  for (final r in rows('SELECT ${_h('id')}, ${_h('curriculum')}, ${_hn('subject')}, label, min, max, points, position, colour FROM bands ORDER BY position')) {
    (bandsBy[_s(r[1])] ??= []).add(Band(_s(r[0]), _s(r[3]), _i(r[4]), _i(r[5]), _i(r[6]), _i(r[7]), r[2] == null ? null : _s(r[2]), r[8] as int?));
  }
  final scales = <String, Scale>{};
  for (final r in rows('SELECT ${_h('id')}, ranking FROM curriculums')) {
    scales[_s(r[0])] = Scale(bandsBy[_s(r[0])] ?? const [], ranks: _b(r[1]));
  }
  // a grade the school has its own grading for is graded by it
  if (has('school_bands')) {
    scales.addAll(schoolScales(
      rows('SELECT ${_h('grade')}, ${_hn('subject')}, ${_h('id')}, label, min, max, points, position, colour FROM school_bands WHERE retired IS NULL ORDER BY position'),
      scales,
      {for (final g in grades) g.id: g.curriculum},
    ));
  }
  final topics = [for (final r in rows('SELECT ${_h('id')}, ${_h('subject')}, name, position FROM topics')) ATopic(_s(r[0]), _s(r[1]), _s(r[2]), _i(r[3]))];
  // marks, cards and mastery are read when first needed
  final t = Takes.of(db);
  final optional = {for (final s in subjects) if (s.optional) s.id};
  final joint = db.hasTable('joint_members') ? {for (final r in rows('SELECT ${_h('subject')} FROM joint_members')) _s(r[0])} : <String>{};
  final cache = <String, bool>{};
  bool takes(String student, String subject) {
    if (!optional.contains(subject) && !joint.contains(subject)) return true;
    return cache.putIfAbsent('$student|$subject', () => t.takes(student, subject));
  }

  return Dataset(
    students: students,
    grades: grades,
    classes: classes,
    subjects: subjects,
    terms: terms,
    exams: exams,
    papers: papers,
    absences: absences,
    placements: placements,
    markSubjects: markSubjects,
    takers: takers,
    markSource: (exam) => _marksOfExam(db, exam),
    sittingSource: (exam) => _sittingsOfExam(db, exam),
    reportsOfExamSource: (exam) => _reports(db, 'r.exam = ?', _hexToBytes(exam)),
    reportsOfStudentSource: (student) => _reports(db, 'r.student = ? AND r.exam IS NOT NULL', _hexToBytes(student)),
    masterySource: (student) => _mastery(db, student),
    allocations: allocations,
    teachers: teachers,
    scales: scales,
    topics: topics,
    takes: takes,
  );
}

/// The worked out marks of a consolidated, supplementary or year exam.
List<AMark> _marksOfExam(Db db, String exam) => !db.hasTable('exam_marks')
    ? const []
    : [
        for (final r in db.raw.select('SELECT ${_h('student')}, ${_h('subject')}, mark, first, second FROM exam_marks WHERE exam = ?', [_hexToBytes(exam)]).rows)
          AMark(_s(r[0]), _s(r[1]), r[2] as int?, first: r[3] as int?, second: r[4] as int?),
      ];

/// The marks of the papers of one exam, read in one pass.
List<ASitting> _sittingsOfExam(Db db, String exam) {
  final out = <ASitting>[];
  final stmt = db.raw.prepare(
    'SELECT ${_h('r.student')}, ${_h('r.item')}, r.score, r.status, r.released IS NOT NULL FROM papers p JOIN results r ON r.item = p.id AND r.kind = 2 WHERE p.exam = ?',
  );
  try {
    final cur = stmt.selectCursor([_hexToBytes(exam)]);
    while (cur.moveNext()) {
      final r = cur.current;
      out.add(ASitting(r.columnAt(0) as String, r.columnAt(1) as String, r.columnAt(2) as int, status: r.columnAt(3) as int, released: r.columnAt(4) == 1));
    }
  } finally {
    stmt.close();
  }
  return out;
}

/// Report cards (with their subject lines) matching a condition.
List<AReport> _reports(Db db, String where, Object arg) {
  final lines = <String, Map<String, (int?, String?)>>{};
  for (final r in db.raw.select('SELECT ${_h('l.report')}, ${_h('l.subject')}, l.score, ${_hn('l.band')} FROM lines l JOIN reports r ON r.id = l.report WHERE $where', [arg]).rows) {
    (lines[_s(r[0])] ??= {})[_s(r[1])] = (r[2] as int?, r[3] == null ? null : _s(r[3]));
  }
  return [
    for (final r in db.raw.select('SELECT ${_h('r.id')}, ${_h('r.student')}, ${_h('r.exam')}, ${_h('r.stream')}, r.mean, ${_hn('r.band')}, r.rank, r.cohort, r.status FROM reports r WHERE $where', [arg]).rows)
      AReport(_s(r[0]), _s(r[1]), _s(r[2]), _s(r[3]), r[4] as int?, r[5] == null ? null : _s(r[5]), r[6] as int?, r[7] as int?, _i(r[8]) == 1, lines[_s(r[0])] ?? const {}),
  ];
}

Map<String, int> _mastery(Db db, String student) => {
  for (final r in db.raw.select('SELECT ${_h('item')}, mastery FROM progress WHERE student = ? AND kind = 0', [_hexToBytes(student)]).rows) _s(r[0]): _i(r[1]),
};

/// The answers to single questions of one exam, when the school has them: one row per question per student.
List<AAnswer> loadAnswers(Db db, String exam) {
  if (!db.hasTable('answers')) return const [];
  final e = _hexToBytes(exam);
  final out = <AAnswer>[];
  // what each student's paper pinned, for a question whose answer does not name its lesson
  final lessonOf = <String, String>{};
  final numberOf = <String, int>{};
  if (db.hasTable('picks')) {
    for (final r in db.raw.select('SELECT ${_h('k.student')}, ${_h('k.item')}, k.list FROM picks k JOIN papers p ON p.id = k.item WHERE p.exam = ?', [e]).rows) {
      try {
        final list = jsonDecode(_s(r[2])) as List;
        for (var i = 0; i < list.length; i++) {
          final q = list[i];
          if (q is! List || q.isEmpty || q[0] is! String) continue;
          numberOf['${_s(r[0])}|${_s(r[1])}|${q[0]}'] = i + 1;
          if (q.length > 2 && q[2] is String) lessonOf['${_s(r[0])}|${_s(r[1])}|${q[0]}'] = q[2] as String;
        }
      } catch (_) {
        // a list this app cannot read says nothing about topics
      }
    }
  }
  final topicOf = {for (final r in db.raw.select('SELECT ${_h('id')}, ${_h('topic')} FROM lessons').rows) _s(r[0]): _s(r[1])};
  for (final r in db.raw.select(
    'SELECT ${_h('a.student')}, ${_h('a.item')}, ${_h('a.question')}, a.score, a.marks, ${_hn('a.lesson')} FROM answers a JOIN papers p ON p.id = a.item WHERE p.exam = ? AND a.unsure IS NULL',
    [e],
  ).rows) {
    final student = _s(r[0]), item = _s(r[1]), q = _s(r[2]);
    final lesson = r[5] == null ? lessonOf['$student|$item|$q'] : _s(r[5]);
    out.add(AAnswer(student, item, q, _i(r[3]), _i(r[4]), lesson == null ? null : (topicOf[lesson] ?? lesson), numberOf['$student|$item|$q'] ?? 0));
  }
  return out;
}

List<int> _hexToBytes(String hex) => Uint8List.fromList([for (var i = 0; i + 1 < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)]);

/// What was worked out from this school's rows, kept until a table it came from changes.
class Analytics {
  Analytics._(this.db) {
    _sub = db.changes.listen((t) {
      if (t.any(analysisTables.contains)) _forget();
    });
  }

  final Db db;
  late final StreamSubscription<Set<String>> _sub;
  Dataset? _ds;
  Lens? _lens;
  Future<Dataset>? _loading;
  int version = 0;
  final Map<String, Object> _kept = {};

  static final _all = Expando<Analytics>('analytics');

  /// The kept analysis of this database (made at the first call).
  static Analytics of(Db db) => _all[db] ??= Analytics._(db);

  void _forget() {
    _ds = null;
    _lens = null;
    _loading = null;
    _kept.clear();
    version++;
  }

  /// The rows, read on the device. The first call after a change reads them; the next ones are free.
  Dataset get dataset => _ds ??= loadDataset(db);

  /// The sums over those rows: each exam of each grade is worked out once, when first asked for.
  Lens get lens => _lens ??= Lens(dataset);

  /// The same, but gives the screen a turn first, so a large school does not freeze it.
  Future<Dataset> datasetLater() {
    final have = _ds;
    if (have != null) return Future.value(have);
    return _loading ??= () async {
      await Future<void>.delayed(Duration.zero);
      final v = version;
      final ds = loadDataset(db);
      if (v == version) _ds = ds;
      return ds;
    }();
  }

  /// Keeps something worked out from the rows until they change.
  T keep<T extends Object>(String key, T Function() make) => (_kept[key] ??= make()) as T;

  void close() => _sub.cancel();
}

// Exam types, on the device: the four types with the words that explain them, what a consolidated exam, a supplementary exam or a year average is made of, the marks
// worked out for them, who a supplementary exam proposes, and the checks that say what cannot be put together. The sums are the school's (services/school/src/exam_types.ts)
// worked out here too, so a page shows them at once and offline; the school's own figures replace them when they arrive. Marks are hundredths of a percent, as the lines of a report.

import 'dart:convert';

import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../sync/school.dart' show Local;
import 'exam_data.dart';

const typeWritten = 1;
const typeConsolidated = 2;
const typeSupplementary = 3;
const typeYear = 4;

/// How a supplementary mark counts.
const countReplace = 1;
const countBetter = 2;
const countCapped = 3;

/// What is done with a student who has no mark in one of the exams.
const missingScale = 1;
const missingAll = 2;

/// Bits of exam_marks.flags.
const flagScaled = 1;
const flagLittle = 2;
const flagSecond = 4;

/// Why a student is on the list of a supplementary exam.
const whyAbsent = 1;
const whyLow = 2;
const whyAdded = 3;

const whole = 10000;

/// The type of an exam row (an exam made before the types is a written test).
int examTypeOf(Map<String, Object?>? e) => (e?['type'] as int?) ?? typeWritten;

/// Types in which nothing is sat: the marks are worked out from other exams.
bool isBlendType(int type) => type == typeConsolidated || type == typeYear;

String typeName(int type) => switch (type) {
  typeConsolidated => 'Consolidated exam',
  typeSupplementary => 'Supplementary exam',
  typeYear => 'Year average',
  _ => 'Written test',
};

/// One short line that says what the type is (shown when it is chosen, and on its page).
String typeLine(int type) => switch (type) {
  typeConsolidated => 'One result out of several exams, for example opener, mid term and end term. Nothing is sat.',
  typeSupplementary => 'A second chance, linked to an earlier exam, for students who missed a paper or did badly.',
  typeYear => 'The average of a year, worked out from the exam of each term that counts. Nothing is sat.',
  _ => 'The ordinary exam: papers are sat and marked, and the results are the exam.',
};

/// The same in a short line, under the name of the exam.
String keepingShort(int type, int kind) {
  if (isBlendType(type)) {
    return kind == kindAutomatic ? 'The app works out the marks and follows the exams until you finish.' : 'You keep the marks. The app starts you off with the worked out ones.';
  }
  if (type == typeSupplementary) return kind == kindAutomatic ? 'The app makes the papers, for the students on the list.' : 'You set and mark it yourselves, for the students on the list.';
  return kind == kindAutomatic ? 'The app makes the questions, the papers and the exam timetable.' : 'You set and mark it yourselves. The app keeps the results.';
}

/// What the choice of automatic or record keeping means for the type, in plain words.
String keepingWords(int type, int kind) {
  if (isBlendType(type)) {
    return kind == kindAutomatic
        ? 'The app works out every mark from the exams you choose, and works it out again when a mark in one of them changes, until you publish.'
        : 'The app starts you off with the marks worked out from the exams you choose (none, if the school has not got them here). You type or import your own marks: where you change one, the page shows both and who changed it.';
  }
  if (type == typeSupplementary) {
    return kind == kindAutomatic
        ? 'The app makes the question papers and the exam timetable, but only for the students on the list. You print, scan and mark as for any exam.'
        : 'You set and mark it yourselves. You only fill in the results of the students on the list.';
  }
  return kind == kindAutomatic
      ? 'The app makes the questions, the papers and the exam timetable. You print the papers, scan them, and the app marks them.'
      : 'You set and mark the exam yourselves. You only fill in the results, and the app works out the means, grades and positions.';
}

String countWords(int count, {int? cap}) => switch (count) {
  countBetter => 'The better of the two marks counts',
  countCapped => 'The second mark replaces the first, up to ${markText(cap ?? 5000)} at most (and never makes it lower)',
  _ => 'The second mark replaces the first',
};

/// "74.5%" (whole when it is whole).
String markText(int? m) {
  if (m == null) return '—';
  final v = (m / 100);
  return v == v.roundToDouble() ? '${v.round()}%' : '${v.toStringAsFixed(1)}%';
}

/// A weight in percent as typed ("33.34") to hundredths of a percent; null when it is not a number.
int? parseWeight(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.').replaceAll('%', ''));
  if (v == null || v.isNaN || v < 0 || v > 100) return null;
  return (v * 100).round();
}

String weightText(int w) {
  final v = w / 100;
  return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

/// Equal weights that add up to a whole: the rest goes to the first ones (3334, 3333, 3333).
List<int> equalWeights(int n) {
  if (n <= 0) return const [];
  final base = whole ~/ n, rest = whole - base * n;
  return [for (var i = 0; i < n; i++) base + (i < rest ? 1 : 0)];
}

// ---------------------------------------------------------------------------------------------------------------------------------
// What is kept

class ExamRule {
  const ExamRule({required this.type, this.base, this.count = countReplace, this.below = 5000, this.cap = 5000, this.missing = missingScale, this.least = 50, this.agreed = false});
  final int type;
  final String? base;
  final int count;
  final int below;
  final int cap;
  final int missing;
  final int least;
  final bool agreed;
}

ExamRule? ruleOf(Db db, String exam) {
  if (!db.hasTable('exam_rules')) return null;
  final r = db.first('SELECT * FROM exam_rules WHERE exam = ?', [bytesOf(exam)]);
  if (r == null) return null;
  return ExamRule(
    type: (r['type'] as int?) ?? typeWritten,
    base: r['base'] == null ? null : hexOf(r['base']),
    count: (r['count'] as int?) ?? countReplace,
    below: (r['below'] as int?) ?? 5000,
    cap: (r['cap'] as int?) ?? 5000,
    missing: (r['missing'] as int?) ?? missingScale,
    least: (r['least'] as int?) ?? 50,
    agreed: r['agreed'] == 1 || r['agreed'] == true,
  );
}

class Source {
  const Source(this.exam, this.weight);
  final String exam;
  final int weight;
}

List<Source> sourcesOf(Db db, String exam) {
  if (!db.hasTable('exam_sources')) return const [];
  return [for (final r in db.select('SELECT source, weight FROM exam_sources WHERE exam = ? ORDER BY position, source', [bytesOf(exam)])) Source(hexOf(r['source']), (r['weight'] as int?) ?? 0)];
}

/// A student and subject on the list of a supplementary exam.
class Taker {
  const Taker(this.student, this.subject, this.why);
  final String student;
  final String subject;
  final int why;
  String get key => '$student|$subject';
}

List<Taker> examTakers(Db db, String exam) {
  if (!db.hasTable('exam_takers')) return const [];
  return [for (final r in db.select('SELECT student, subject, why FROM exam_takers WHERE exam = ?', [bytesOf(exam)])) Taker(hexOf(r['student']), hexOf(r['subject']), (r['why'] as int?) ?? whyAdded)];
}

/// The mark of one student and subject in a consolidated, supplementary or year exam.
class MarkRow {
  const MarkRow({required this.student, required this.subject, this.mark, this.worked, this.first, this.second, this.parts = const [], this.flags = 0, this.changed = false, this.staff, this.at, this.changes = 0});
  final String student;
  final String subject;
  final int? mark;
  final int? worked;
  final int? first;
  final int? second;
  final List<Part> parts;
  final int flags;
  final bool changed;
  final String? staff;
  final int? at;
  final int changes;
  bool get scaled => flags & flagScaled != 0;
  bool get little => flags & flagLittle != 0;
  bool get fromSecond => flags & flagSecond != 0;

  /// What the sources give now is not what counts.
  bool get differs => worked != mark && !(worked == null && mark == null);
}

class Part {
  const Part(this.source, this.mark, this.weight, this.via);
  final String source;
  final int? mark;
  final int weight;
  final String? via;
}

List<Part> decodeParts(Object? text) {
  if (text is! String || text.isEmpty) return const [];
  try {
    return [
      for (final p in jsonDecode(text) as List) Part('${(p as List)[0]}', p[1] as int?, (p[2] as int?) ?? 0, p.length > 3 ? p[3] as String? : null),
    ];
  } catch (_) {
    return const [];
  }
}

Map<String, MarkRow> marksOf(Db db, String exam) {
  final out = <String, MarkRow>{};
  if (!db.hasTable('exam_marks')) return out;
  for (final r in db.select('SELECT * FROM exam_marks WHERE exam = ?', [bytesOf(exam)])) {
    final m = MarkRow(
      student: hexOf(r['student']),
      subject: hexOf(r['subject']),
      mark: r['mark'] as int?,
      worked: r['worked'] as int?,
      first: r['first'] as int?,
      second: r['second'] as int?,
      parts: decodeParts(r['parts']),
      flags: (r['flags'] as int?) ?? 0,
      changed: r['changed'] == 1 || r['changed'] == true,
      staff: r['staff'] == null ? null : hexOf(r['staff']),
      at: r['at'] as int?,
      changes: (r['changes'] as int?) ?? 0,
    );
    out['${m.student}|${m.subject}'] = m;
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// The marks an exam gives, and the exams built on it

/// The marks an exam gives on its own, by `student|subject`: the lines of its reports, or its worked out marks.
Map<String, int> ownMarks(Db db, String exam, int type) {
  final out = <String, int>{};
  if (type != typeWritten) {
    for (final m in marksOf(db, exam).values) {
      if (m.mark != null) out['${m.student}|${m.subject}'] = m.mark!;
    }
  } else {
    for (final r in db.select('SELECT r.student, l.subject, l.score FROM reports r JOIN lines l ON l.report = r.id WHERE r.exam = ? AND l.score IS NOT NULL', [bytesOf(exam)])) {
      out['${hexOf(r['student'])}|${hexOf(r['subject'])}'] = r['score'] as int;
    }
  }
  return out;
}

/// The supplementary exam of an exam: the latest one that has marks.
String? supplementOf(Db db, String exam) {
  if (!db.hasTable('exam_rules')) return null;
  for (final r in db.select('SELECT exam FROM exam_rules WHERE base = ? AND type = ? ORDER BY created DESC', [bytesOf(exam), typeSupplementary])) {
    if (db.count('SELECT count(*) FROM exam_marks WHERE exam = ?', [r['exam']]) > 0) return hexOf(r['exam']);
  }
  return null;
}

/// The marks other exams build on: those after the supplementary exams of the exam, and the supplementary exam they came from.
({Map<String, int> marks, String? via}) finalMarks(Db db, String exam, [int depth = 0]) {
  final s = depth < 12 ? supplementOf(db, exam) : null;
  if (s != null) {
    final next = finalMarks(db, s, depth + 1);
    return (marks: next.marks, via: next.via ?? s);
  }
  return (marks: ownMarks(db, exam, examTypeOf(db.first('SELECT type FROM exams WHERE id = ?', [bytesOf(exam)]))), via: null);
}

/// The result of working marks out of several exams for one student and subject.
class Worked {
  const Worked(this.worked, this.flags, this.parts);
  final int? worked;
  final int flags;
  final List<Part> parts;
}

/// Weights, missing marks and the least that must be there: the mark of one pair from the marks each source gives (null = none).
Worked blendOne(List<Source> sources, List<int?> marks, {int missing = missingScale, int least = 50, List<String?>? via}) {
  final parts = [for (var i = 0; i < sources.length; i++) Part(sources[i].exam, marks[i], sources[i].weight, marks[i] == null ? null : via?[i])];
  final total = sources.fold<int>(0, (t, s) => t + s.weight);
  final present = [for (final p in parts) if (p.mark != null) p];
  final have = present.fold<int>(0, (t, p) => t + p.weight);
  final little = present.isEmpty || (missing == missingAll ? present.length < parts.length : have * 100 < least * total);
  if (little) return Worked(null, flagLittle, parts);
  final sum = present.fold<int>(0, (t, p) => t + p.mark! * p.weight);
  return Worked((sum / have).round(), have < total ? flagScaled : 0, parts);
}

/// What a consolidated or year exam gives, by `student|subject`.
Map<String, Worked> blendMarks(Db db, List<Source> sources, {int missing = missingScale, int least = 50}) {
  final finals = [for (final s in sources) finalMarks(db, s.exam)];
  final keys = {for (final f in finals) ...f.marks.keys};
  return {
    for (final k in keys) k: blendOne(sources, [for (final f in finals) f.marks[k]], missing: missing, least: least, via: [for (final f in finals) f.marks.containsKey(k) ? f.via : null]),
  };
}

/// The mark that counts when a second mark comes: [first] and [second] may be null.
int? supplementOne(int? first, int? second, int count, int cap) {
  if (second == null) return first;
  return switch (count) {
    countBetter => first == null ? second : (second > first ? second : first),
    countCapped => () {
      final c = second < cap ? second : cap;
      return first == null ? c : (c > first ? c : first);
    }(),
    _ => second,
  };
}

/// The marks of a paper-sat exam by `student|subject`, as the school works a report line out: papers of weighted formats by weight, the others by total marks.
Map<String, int> resultMarks(Db db, String exam) {
  int pct(int score, int marks) => marks > 0 ? ((score * 10000) / marks).round() : 0;
  final by = <String, List<Map<String, Object?>>>{};
  for (final r in db.select(
    '''SELECT r.student, p.subject, r.score, p.marks, coalesce(f.weight, 0) AS weight FROM results r JOIN papers p ON p.id = r.item LEFT JOIN formats f ON f.id = p.format
       WHERE p.exam = ? AND r.kind = 2 AND r.status >= 1''',
    [bytesOf(exam)],
  )) {
    (by['${hexOf(r['student'])}|${hexOf(r['subject'])}'] ??= []).add(r);
  }
  return {
    for (final e in by.entries)
      e.key: e.value.every((p) => ((p['weight'] as int?) ?? 0) > 0)
          ? (e.value.fold<int>(0, (t, p) => t + pct(p['score'] as int, p['marks'] as int) * (p['weight'] as int)) / e.value.fold<int>(0, (t, p) => t + (p['weight'] as int))).round()
          : pct(e.value.fold<int>(0, (t, p) => t + (p['score'] as int)), e.value.fold<int>(0, (t, p) => t + (p['marks'] as int))),
  };
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Proposing the students of a supplementary exam

/// The students and subjects of an exam that a second chance is proposed for: absent in a paper, or with a mark under [below]. Only students who take the subject now.
List<Taker> proposeTakers(Db db, String base, {required int below}) {
  final baseType = examTypeOf(db.first('SELECT type FROM exams WHERE id = ?', [bytesOf(base)]));
  final marks = ownMarks(db, base, baseType);
  final takes = Takes.of(db);
  final grades = gradesOfExam(db, base);
  final gradesOfStudent = <String, Set<String>>{};
  for (final r in db.select('SELECT DISTINCT p.student, s.grade FROM placements p JOIN streams s ON s.id = p.stream WHERE s.closed IS NULL AND p."left" IS NULL')) {
    (gradesOfStudent[hexOf(r['student'])] ??= {}).add(hexOf(r['grade']));
  }
  final inClass = gradesOfStudent.keys.toSet();
  final subjects = <String, String>{};
  for (final s in db.select('SELECT id, grade FROM subjects')) {
    subjects[hexOf(s['id'])] = hexOf(s['grade']);
  }
  final absent = <String>{};
  if (db.hasTable('exam_entries')) {
    for (final r in db.select('SELECT e.student, p.subject FROM exam_entries e JOIN papers p ON p.id = e.paper WHERE p.exam = ? AND e.absent = 1', [bytesOf(base)])) {
      absent.add('${hexOf(r['student'])}|${hexOf(r['subject'])}');
    }
  }
  for (final r in db.select('SELECT a.student, p.subject FROM absences a JOIN papers p ON p.id = a.item WHERE p.exam = ?', [bytesOf(base)])) {
    absent.add('${hexOf(r['student'])}|${hexOf(r['subject'])}');
  }
  final out = <String, Taker>{};
  void add(String student, String subject, int why) {
    if (!inClass.contains(student) || !takes.takes(student, subject)) return;
    if (grades.isNotEmpty && !grades.contains(subjects[subject])) return;
    if (!(gradesOfStudent[student]?.contains(subjects[subject]) ?? false)) return;
    out.putIfAbsent('$student|$subject', () => Taker(student, subject, why));
  }

  for (final k in absent) {
    final p = k.split('|');
    add(p[0], p[1], whyAbsent);
  }
  for (final e in marks.entries) {
    if (e.value < below) {
      final p = e.key.split('|');
      add(p[0], p[1], whyLow);
    }
  }
  // A student who takes a subject of the exam and has no mark in it at all (a blend that had too little to count) is proposed as absent.
  final papers = baseType == typeWritten ? db.select('SELECT DISTINCT subject FROM papers WHERE exam = ?', [bytesOf(base)]) : const <Map<String, Object?>>[];
  final status = (db.value('SELECT status FROM exams WHERE id = ?', [bytesOf(base)]) as int?) ?? 0;
  if (status >= 4) {
    for (final p in papers) {
      final subject = hexOf(p['subject']);
      for (final student in inClass) {
        if (!marks.containsKey('$student|$subject')) add(student, subject, whyAbsent);
      }
    }
  }
  return out.values.toList();
}

// ---------------------------------------------------------------------------------------------------------------------------------
// What can be put together

/// The grades an exam is for: those of its papers, of its sources, or of the exam it is a second chance for.
Set<String> gradesOfExam(Db db, String exam, [Set<String>? seen]) {
  seen ??= {};
  if (!seen.add(exam)) return {};
  final out = <String>{for (final p in db.select('SELECT DISTINCT grade FROM papers WHERE exam = ?', [bytesOf(exam)])) hexOf(p['grade'])};
  for (final id in _uses(db, exam)) {
    out.addAll(gradesOfExam(db, id, seen));
  }
  return out;
}

/// The exams an exam is worked out from: its sources with their second chances, or the exam it is a second chance for.
List<String> _uses(Db db, String exam) {
  final out = <String>[];
  final r = ruleOf(db, exam);
  if (r == null) return out;
  if (isBlendType(r.type)) {
    for (final s in sourcesOf(db, exam)) {
      out.add(s.exam);
      for (final x in db.select('SELECT exam FROM exam_rules WHERE base = ? AND type = ?', [bytesOf(s.exam), typeSupplementary])) {
        out.add(hexOf(x['exam']));
      }
    }
  } else if (r.type == typeSupplementary && r.base != null) {
    out.add(r.base!);
  }
  return out;
}

/// Does [from] (through its sources and bases) reach [target]?
bool reaches(Db db, String from, String target) {
  final seen = <String>{}, todo = [from];
  while (todo.isNotEmpty) {
    final x = todo.removeLast();
    if (x == target) return true;
    if (!seen.add(x)) continue;
    todo.addAll(_uses(db, x));
  }
  return false;
}

/// Every exam a source counts: itself, what it is made of and its second chances.
Set<String> covers(Db db, String exam) {
  final out = <String>{}, todo = [exam];
  while (todo.isNotEmpty && out.length < 400) {
    final x = todo.removeLast();
    if (!out.add(x)) continue;
    todo.addAll(_uses(db, x));
    for (final r in db.hasTable('exam_rules') ? db.select('SELECT exam FROM exam_rules WHERE base = ? AND type = ?', [bytesOf(x), typeSupplementary]) : const <Map<String, Object?>>[]) {
      todo.add(hexOf(r['exam']));
    }
  }
  return out;
}

String examNameOf(Db db, String id) => (db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(id)]) as String?) ?? 'An exam';

String _list(List<String> names) => names.length < 3 ? names.join(' and ') : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

/// What is wrong with putting these exams together under [exam] (null while it has none yet): a circle, another year, curriculum or grade. Null when nothing is.
String? sourceProblem(Db db, {String? exam, required String term, required List<String> sources}) {
  final year = db.value('SELECT year FROM terms WHERE id = ?', [bytesOf(term)]) as int?;
  final names = {for (final s in sources) s: examNameOf(db, s)};
  for (final s in sources) {
    if (exam != null && (s == exam || reaches(db, s, exam))) return '${names[s]} is made out of this exam: that would go round in a circle.';
    final sy = db.value('SELECT t.year FROM exams e JOIN terms t ON t.id = e.term WHERE e.id = ?', [bytesOf(s)]) as int?;
    if (year != null && sy != null && sy != year) return '${names[s]} is of another year.';
  }
  final grades = [for (final s in sources) gradesOfExam(db, s)];
  String? curriculum(String grade) {
    final v = db.value('SELECT curriculum FROM grades WHERE id = ?', [bytesOf(grade)]);
    return v == null ? null : hexOf(v);
  }

  Set<String> curricula(Set<String> g) => {for (final x in g) ?curriculum(x)};
  bool meets(Set<String> a, Set<String> b) => a.isEmpty || b.isEmpty || a.any(b.contains);
  for (var i = 1; i < sources.length; i++) {
    if (!meets(curricula(grades[0]), curricula(grades[i]))) return '${names[sources[i]]} and ${names[sources[0]]} follow different curricula.';
    if (!meets(grades[0], grades[i])) return '${names[sources[i]]} and ${names[sources[0]]} are not for the same grades.';
  }
  return null;
}

/// The warning for a source counted twice by way of another one (null when none): the school may count it so, after saying so.
String? twiceWarning(Db db, List<String> sources) {
  final cover = [for (final s in sources) covers(db, s)];
  for (var i = 0; i < sources.length; i++) {
    for (var j = i + 1; j < sources.length; j++) {
      final twice = cover[i].where(cover[j].contains).toList();
      if (twice.isNotEmpty) return '${_list([for (final x in twice) examNameOf(db, x)])} would be counted twice, by way of ${examNameOf(db, sources[i])} and ${examNameOf(db, sources[j])}.';
    }
  }
  return null;
}

/// An exam that depends on another one.
class Dependent {
  const Dependent(this.exam, this.name, this.type, this.published, this.how);
  final String exam;
  final String name;
  final int type;
  final bool published;

  /// 'source' (built on it), 'second' (a second chance for it).
  final String how;
  String get words => '$name (${typeName(type).toLowerCase()}${published ? ', published' : ''})';
}

/// The exams that need working out again when [exam] changes: built on it (or on the exam it is a second chance for), and its second chances.
List<Dependent> dependentsOf(Db db, String exam) {
  final out = <String, Dependent>{};
  if (!db.hasTable('exam_rules')) return const [];
  final chain = <String>[];
  String? x = exam;
  for (var i = 0; x != null && i < 12; i++) {
    chain.add(x);
    final r = ruleOf(db, x);
    x = r != null && r.type == typeSupplementary ? r.base : null;
  }
  void add(Object? id, String how) {
    final e = db.first('SELECT id, name, type, status FROM exams WHERE id = ?', [id]);
    if (e != null) out[hexOf(e['id'])] = Dependent(hexOf(e['id']), (e['name'] as String?) ?? 'Exam', examTypeOf(e), ((e['status'] as int?) ?? 0) >= 4, how);
  }

  for (final y in chain) {
    for (final s in db.select('SELECT exam FROM exam_sources WHERE source = ?', [bytesOf(y)])) {
      add(s['exam'], 'source');
    }
  }
  for (final r in db.select('SELECT exam FROM exam_rules WHERE base = ? AND type = ?', [bytesOf(exam), typeSupplementary])) {
    add(r['exam'], 'second');
  }
  return out.values.toList();
}

/// Everything that depends on an exam, however far.
List<Dependent> allDependentsOf(Db db, String exam) {
  final seen = <String, Dependent>{}, todo = [exam];
  while (todo.isNotEmpty && seen.length < 200) {
    for (final d in dependentsOf(db, todo.removeLast())) {
      if (d.exam != exam && !seen.containsKey(d.exam)) {
        seen[d.exam] = d;
        todo.add(d.exam);
      }
    }
  }
  return seen.values.toList();
}

/// What a person is told before changing an exam others depend on, or null when nothing depends on it.
String? dependentsWords(Db db, String exam) {
  final deps = allDependentsOf(db, exam);
  if (deps.isEmpty) return null;
  final open = [for (final d in deps) if (!d.published) d.name], shut = [for (final d in deps) if (d.published) d.name];
  return [
    'It is used by ${_list([for (final d in deps) d.words])}.',
    if (open.isNotEmpty) 'What they work out follows this change${shut.isEmpty ? '' : ' (not the published ones)'}.',
    if (shut.isNotEmpty) (shut.length == 1 ? '${shut.first} is published and stays as it is until you work it out again.' : '${_list(shut)} are published and stay as they are until you work them out again.'),
  ].join(' ');
}

/// The exams a consolidated exam or year average of this term may be made of: written tests, consolidated exams and year averages of the same year (and
/// supplementary exams, which count their first exam's marks too), not this exam and not an exam built on it.
List<({String id, String name, int type, int term, String termName, int status})> sourceChoices(Db db, {required String term, String? exam}) {
  final year = db.value('SELECT year FROM terms WHERE id = ?', [bytesOf(term)]) as int?;
  final out = <({String id, String name, int type, int term, String termName, int status})>[];
  for (final e in db.select('SELECT e.id, e.name, e.type, e.status, e.starts, t.number AS tn, t.name AS tname FROM exams e JOIN terms t ON t.id = e.term WHERE t.year = ? ORDER BY t.number, e.starts, e.name', [year])) {
    final id = hexOf(e['id']);
    if (exam != null && (id == exam || reaches(db, id, exam))) continue;
    if (examTypeOf(e) == typeSupplementary) continue;
    if ((e['status'] as int? ?? 0) == 0 && e['type'] == null && db.count('SELECT count(*) FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ?', [e['id']]) == 0) continue;
    out.add((id: id, name: (e['name'] as String?) ?? 'Exam', type: examTypeOf(e), term: (e['tn'] as int?) ?? 0, termName: (e['tname'] as String?) ?? '', status: (e['status'] as int?) ?? 0));
  }
  return out;
}

/// For a year average: the exam of each term that counts, to begin with: the consolidated exam of the term if it has one, else the last exam of it.
List<String> defaultYearSources(Db db, {required String term, String? exam}) {
  final choices = sourceChoices(db, term: term, exam: exam);
  final byTerm = <int, List<({String id, String name, int type, int term, String termName, int status})>>{};
  for (final c in choices) {
    byTerm.putIfAbsent(c.term, () => []).add(c);
  }
  final out = <String>[];
  for (final t in byTerm.keys.toList()..sort()) {
    final list = byTerm[t]!;
    final blend = list.where((c) => c.type == typeConsolidated).toList();
    out.add((blend.isNotEmpty ? blend.last : list.last).id);
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Working marks out here, at once (the school's figures replace them when they come)

/// Write the marks of a consolidated or year exam on this device, from its sources and rule as they are here.
void localBlend(Local l, Db db, String exam, {required bool kept}) {
  final r = ruleOf(db, exam);
  final sources = sourcesOf(db, exam);
  if (r == null || sources.isEmpty) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  final old = marksOf(db, exam);
  for (final e in blendMarks(db, sources, missing: r.missing, least: r.least).entries) {
    final was = old[e.key];
    final p = e.key.split('|');
    final follows = was == null || (!kept ? true : (!was.changed && was.mark == null));
    l.put('exam_marks', {
      'exam': bytesOf(exam),
      'student': bytesOf(p[0]),
      'subject': bytesOf(p[1]),
      if (follows) 'mark': e.value.worked,
      'worked': e.value.worked,
      if (follows) 'parts': jsonEncode([for (final x in e.value.parts) [x.source, x.mark, x.weight, x.via]]),
      if (follows) 'flags': e.value.flags,
      if (was == null) 'changed': 0,
      if (was == null) 'changes': 0,
      'updated': now,
    });
  }
}

/// The exams that may be given a second chance in the year of this term: those that have marks and no second chance yet (and not the exam itself).
List<({String id, String name, String term, int type})> supplementBases(Db db, {required String term, String? exam}) {
  final year = db.value('SELECT year FROM terms WHERE id = ?', [bytesOf(term)]) as int?;
  final out = <({String id, String name, String term, int type})>[];
  for (final e in db.select('SELECT e.id, e.name, e.type, t.name AS tname FROM exams e JOIN terms t ON t.id = e.term WHERE t.year = ? ORDER BY e.starts, e.name', [year])) {
    final id = hexOf(e['id']);
    if (id == exam) continue;
    if (exam != null && reaches(db, id, exam)) continue;
    if (db.count('SELECT count(*) FROM reports WHERE exam = ?', [e['id']]) == 0) continue;
    final taken = db.hasTable('exam_rules') ? db.count('SELECT count(*) FROM exam_rules WHERE base = ? AND type = ? AND exam IS NOT ?', [e['id'], typeSupplementary, exam == null ? null : bytesOf(exam)]) : 0;
    if (taken > 0) continue;
    out.add((id: id, name: (e['name'] as String?) ?? 'Exam', term: (e['tname'] as String?) ?? '', type: examTypeOf(e)));
  }
  return out;
}

/// "Mathematics · absent" for a line of the list of a supplementary exam.
String takerWhy(int why, {int? below}) => switch (why) {
  whyAbsent => 'Was absent',
  whyLow => below == null ? 'Below the mark' : 'Below ${markText(below)}',
  _ => 'Added by the school',
};

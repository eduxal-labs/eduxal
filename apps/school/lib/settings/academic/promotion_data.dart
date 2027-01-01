// What the promotion pages read: the school's promotion settings, the runs made for its years and terms, and what each run does with each student. The words for the reasons are here
// too, so that a line of the preview says why a student goes up, stays or waits for a person.

import '../../data/db.dart';
import '../../data/ids.dart';
import 'years_data.dart';

/// The kinds of what a run does with a student.
const kPromote = 0, kRetain = 1, kUndecided = 2, kFinish = 3;

/// The states of a run.
const sPrepared = 0, sDone = 1, sUndone = 2, sRunning = 3, sAside = 4;

/// What decides, in words, for the three bases.
const basisWords = {0: 'The average of the year', 1: 'The last exam', 2: 'Exams of one type'};
const examTypeWords = {1: 'Written test', 2: 'Consolidated exam', 3: 'Supplementary exam', 4: 'Year average'};

class PromotionSettings {
  const PromotionSettings({
    this.enabled = false,
    this.since,
    this.each = 0,
    this.timing = 0,
    this.after = 14,
    this.month = 1,
    this.day = 5,
    this.basis = 0,
    this.etype,
    this.rule = 0,
    this.pass = 5000,
    this.points,
    this.enough = 50,
    this.auto = false,
  });
  final bool enabled;
  final int? since;

  /// 0 each year, 1 each term.
  final int each;

  /// 0 so many days after the period ends, 1 on a date.
  final int timing;
  final int after;
  final int month;
  final int day;

  /// 0 the average of the period, 1 its last exam, 2 the exams of type [etype].
  final int basis;
  final int? etype;

  /// 0 a pass mark ([pass], hundredths of a percent), 1 a pass grade (at least [points]).
  final int rule;
  final int pass;
  final int? points;

  /// The share (percent) of a student's subjects that need a mark.
  final int enough;
  final bool auto;

  PromotionSettings copy({bool? enabled, int? each, int? timing, int? after, int? month, int? day, int? basis, int? etype, int? rule, int? pass, int? points, int? enough, bool? auto}) => PromotionSettings(
    enabled: enabled ?? this.enabled,
    since: since,
    each: each ?? this.each,
    timing: timing ?? this.timing,
    after: after ?? this.after,
    month: month ?? this.month,
    day: day ?? this.day,
    basis: basis ?? this.basis,
    etype: etype ?? this.etype,
    rule: rule ?? this.rule,
    pass: pass ?? this.pass,
    points: points ?? this.points,
    enough: enough ?? this.enough,
    auto: auto ?? this.auto,
  );

  @override
  bool operator ==(Object other) =>
      other is PromotionSettings && other.enabled == enabled && other.each == each && other.timing == timing && other.after == after && other.month == month && other.day == day && other.basis == basis && other.etype == etype && other.rule == rule && other.pass == pass && other.points == points && other.enough == enough && other.auto == auto;
  @override
  int get hashCode => Object.hash(enabled, each, timing, after, month, day, basis, etype, rule, pass, points, enough, auto);
}

PromotionSettings readPromotion(Db db) {
  final r = db.first('SELECT * FROM promotion LIMIT 1');
  if (r == null) return const PromotionSettings();
  return PromotionSettings(
    enabled: (r['enabled'] as int?) == 1,
    since: r['since'] as int?,
    each: (r['each'] as int?) ?? 0,
    timing: (r['timing'] as int?) ?? 0,
    after: (r['after'] as int?) ?? 14,
    month: (r['month'] as int?) ?? 1,
    day: (r['day'] as int?) ?? 5,
    basis: (r['basis'] as int?) ?? 0,
    etype: r['etype'] as int?,
    rule: (r['rule'] as int?) ?? 0,
    pass: (r['pass'] as int?) ?? 5000,
    points: r['points'] as int?,
    enough: (r['enough'] as int?) ?? 50,
    auto: (r['auto'] as int?) == 1,
  );
}

/// A grade's own way: another pass mark or pass grade, or nothing at all done for its students.
class GradeRule {
  const GradeRule(this.grade, this.rule, this.pass, this.points, this.skip);
  final String grade;
  final int? rule;
  final int? pass;
  final int? points;
  final bool skip;
}

Map<String, GradeRule> readRules(Db db) => {
  for (final r in db.select('SELECT grade, rule, pass, points, skip FROM promotion_rules'))
    hexOf(r['grade']): GradeRule(hexOf(r['grade']), r['rule'] as int?, r['pass'] as int?, r['points'] as int?, (r['skip'] as int?) == 1),
};

/// A mark in hundredths as people write it: 5000 is 50%, 6450 is 64.5%.
String pct(int hundredths) => '${hundredths % 100 == 0 ? hundredths ~/ 100 : (hundredths / 100).toStringAsFixed(1)}%';

/// One run: a year or a term, and what state it is in.
class Run {
  Run(this.id, this.key, this.kind, this.period, this.state, this.due, this.auto, this.ran, this.undone, this.name);
  final String id;
  final String key;

  /// 0 a year, 1 a term.
  final int kind;
  final String period;
  final int state;
  final int due;
  final bool auto;
  final int? ran;
  final int? undone;

  /// "2026" or "Term II 2026".
  final String name;
}

List<Run> readRuns(Db db, List<YearRow> years) {
  final terms = {for (final t in allTerms(years)) t.id: t};
  final byYear = {for (final y in years) y.id: y};
  return [
    for (final r in db.select('SELECT id, key, kind, period, state, due, auto, ran, undone FROM promotions ORDER BY due DESC'))
      Run(
        hexOf(r['id']),
        (r['key'] as String?) ?? '',
        (r['kind'] as int?) ?? 0,
        hexOf(r['period']),
        (r['state'] as int?) ?? 0,
        (r['due'] as int?) ?? 0,
        (r['auto'] as int?) == 1,
        r['ran'] as int?,
        r['undone'] as int?,
        (r['kind'] as int?) == 1 ? (terms[hexOf(r['period'])]?.title ?? 'A term') : (byYear[hexOf(r['period'])]?.name ?? 'A year'),
      ),
  ];
}

/// A year or term that has ended and has no run yet, to prepare by hand.
class Waiting {
  const Waiting(this.kind, this.id, this.name, this.ends);
  final int kind;
  final String id;
  final String name;
  final int ends;
}

List<Waiting> waitingPeriods(List<YearRow> years, List<Run> runs, int each, int now) {
  final have = {for (final r in runs) r.key};
  final out = <Waiting>[];
  if (each == 0) {
    for (final y in years) {
      if (y.real && y.ends < now && !have.contains('y:${y.id}')) out.add(Waiting(0, y.id, y.name, y.ends));
    }
  } else {
    for (final t in allTerms(years)) {
      if (t.ends < now && !have.contains('t:${t.id}') && t.year.real) out.add(Waiting(1, t.id, t.title, t.ends));
    }
  }
  out.sort((a, b) => b.ends.compareTo(a.ends));
  return out.take(6).toList();
}

/// One student in a run.
class RunItem {
  const RunItem({required this.student, required this.name, required this.number, required this.kind, required this.why, required this.was, required this.mean, required this.marks, required this.of, required this.hand, required this.done, this.grade, this.className, this.year, this.to});
  final String student;
  final String name;
  final int number;
  final int kind;
  final int why;
  final String was;
  final String? grade;
  final String? className;
  final int? year;
  final String? to;
  final int? mean;
  final int marks;
  final int of;
  final bool hand;
  final bool done;

  /// Why, in words.
  String get reason => switch (why) {
    0 => mean == null ? 'Passed' : 'Passed with ${pct(mean!)}',
    1 => mean == null ? 'Below the pass mark' : 'Below the pass mark: ${pct(mean!)}',
    2 => 'No marks for the period',
    3 => 'Marks in $marks of $of subjects',
    4 => mean == null ? 'In the last grade, passed' : 'In the last grade, passed with ${pct(mean!)}',
    5 => 'Decided by hand',
    7 => 'The grade has no grading to judge by',
    8 => 'The class it goes to is closed',
    9 => 'Moved or left since the run was made',
    _ => '',
  };
}

/// A class in a run, with how many of its students go each way.
class RunClass {
  const RunClass(this.id, this.name, this.up, this.stay, this.wait, this.finish);
  final String id;
  final String name;
  final int up;
  final int stay;
  final int wait;
  final int finish;
  int get total => up + stay + wait + finish;
}

List<RunClass> readRunClasses(Db db, String run) => [
  for (final r in db.select(
    '''SELECT i.was AS id, g.name AS grade, s.name AS name, s.year AS year,
              sum(i.kind = 0) AS up, sum(i.kind = 1) AS stay, sum(i.kind = 2) AS wait, sum(i.kind = 3) AS fin
       FROM promotion_items i JOIN streams s ON s.id = i.was LEFT JOIN grades g ON g.id = s.grade
       WHERE i.run = ? GROUP BY i.was ORDER BY g.position, s.name''',
    [bytesOf(run)],
  ))
    RunClass(hexOf(r['id']), '${r['grade'] ?? ''} ${r['name'] ?? ''}'.trim(), (r['up'] as int?) ?? 0, (r['stay'] as int?) ?? 0, (r['wait'] as int?) ?? 0, (r['fin'] as int?) ?? 0),
];

/// The students of one class in a run, those to decide first.
List<RunItem> readRunItems(Db db, String run, String stream) => [
  for (final r in db.select(
    '''SELECT i.*, st.name AS sname, st.number AS snumber FROM promotion_items i JOIN students st ON st.id = i.student
       WHERE i.run = ? AND i.was = ? ORDER BY (i.kind = 2) DESC, st.name''',
    [bytesOf(run), bytesOf(stream)],
  ))
    RunItem(
      student: hexOf(r['student']),
      name: (r['sname'] as String?) ?? '',
      number: (r['snumber'] as int?) ?? 0,
      kind: (r['kind'] as int?) ?? 2,
      why: (r['why'] as int?) ?? 0,
      was: hexOf(r['was']),
      grade: r['grade'] == null ? null : hexOf(r['grade']),
      className: r['name'] as String?,
      year: r['year'] as int?,
      to: r['to'] == null ? null : hexOf(r['to']),
      mean: r['mean'] as int?,
      marks: (r['marks'] as int?) ?? 0,
      of: (r['of'] as int?) ?? 0,
      hand: (r['hand'] as int?) == 1,
      done: (r['done'] as int?) == 1,
    ),
];

/// "Form 2 Blue 2027": where an item goes, by the grade and class it names.
String destination(Db db, RunItem i) {
  if (i.kind == kFinish) return 'Leaves the school';
  final g = i.grade == null ? null : db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(i.grade!)]) as String?;
  return '${g ?? ''} ${i.className ?? ''}'.trim();
}

/// The classes a run will make: those it sends students to that do not exist yet, each once.
List<String> classesToMake(Db db, String run) => [
  for (final r in db.select(
    '''SELECT DISTINCT g.name AS grade, i.name AS name, i.year AS year, g.position AS p FROM promotion_items i JOIN grades g ON g.id = i.grade
       WHERE i.run = ? AND i."to" IS NULL AND i.kind IN (0, 1) ORDER BY g.position, i.name''',
    [bytesOf(run)],
  ))
    '${r['grade']} ${r['name']} ${r['year']}',
];

/// How many students of a run go each way.
Map<int, int> runCounts(Db db, String run) => {
  0: 0,
  1: 0,
  2: 0,
  3: 0,
  for (final r in db.select('SELECT kind, count(*) AS n FROM promotion_items WHERE run = ? GROUP BY kind', [bytesOf(run)])) (r['kind'] as int?) ?? 0: (r['n'] as int?) ?? 0,
};

/// The grades a school may name as the lowest that passes: each label once with its points, best first (the curriculum's overall bands and the school's own).
List<(String label, int points)> passGrades(Db db) {
  final best = <String, int>{};
  for (final r in db.select('SELECT label, points FROM bands WHERE subject IS NULL UNION ALL SELECT label, points FROM school_bands WHERE subject IS NULL AND retired IS NULL')) {
    final l = (r['label'] as String?) ?? '', p = (r['points'] as int?) ?? 0;
    if (l.isNotEmpty && p > (best[l] ?? -1)) best[l] = p;
  }
  return [for (final e in best.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2));
}

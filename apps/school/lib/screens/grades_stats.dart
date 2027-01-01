// A grade's "All" tab (Geek, Dec 26): its numbers laid out like Home, not lists. Content follows the
// earlier Eduxal app's grade comparisons: students (girls and boys), attendance today and the last
// school days, the average of the latest exam with its trend, topic mastery, then the classes side
// by side, ranked (best class, most improved). No list of classes or subjects here: those live on
// each class's tab.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Stat, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../analytics/dataset.dart' show AExam;
import '../analytics/engine.dart' show GradeResult;
import '../analytics/load.dart' show Analytics;
import '../analytics/model.dart' show Stat;
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/charts.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'children_data.dart' show todayUtc;
import 'home_board.dart' show Tile, Mini, BoardTitle;
import 'stats_strip.dart';

const _amber = Color(0xFFE0A100);

/// One class of the grade, compared with the others.
class ClassStat {
  ClassStat(this.id, this.name, this.students, this.attendance, this.average, this.previous, this.mastery);
  final String id;
  final String name;
  final int students;

  /// Present share over the last school days with a register, 0 to 100, or null.
  final int? attendance;

  /// Mean of the latest exam with reports (percent), and of the one before it.
  final double? average;
  final double? previous;
  final double? mastery;
  double? get change => average == null || previous == null ? null : average! - previous!;
}

class GradeStats {
  GradeStats({
    required this.girls,
    required this.boys,
    required this.days,
    required this.good,
    required this.bad,
    required this.exams,
    required this.mastered,
    required this.started,
    required this.struggling,
    required this.mastery,
    required this.teachers,
    required this.untaught,
    required this.classes,
  });
  final int girls, boys;

  /// The last school days with a register, oldest first: present and away on each.
  final List<int> days, good, bad;

  /// Mean of each exam with reports in this grade, oldest first (percent).
  final List<(String, double)> exams;
  final int mastered, started, struggling;
  final double? mastery;
  final int teachers, untaught;
  final List<ClassStat> classes;
}

GradeStats gradeStats(Db db, String grade, List<(String, String)> streams) {
  final ids = [for (final s in streams) bytesOf(s.$1)];
  final inList = ids.isEmpty ? 'NULL' : ids.map((_) => '?').join(',');
  final placed = 'SELECT p.student FROM placements p WHERE p."left" IS NULL AND p.stream IN ($inList)';
  final girls = db.count('SELECT count(*) FROM students st WHERE st.gender = 1 AND st.id IN ($placed)', ids);
  final all = db.count('SELECT count(*) FROM ($placed)', ids);

  // attendance: registers keep only who was not present
  final dayList = [
    for (final r in db.select('SELECT DISTINCT day FROM registers WHERE stream IN ($inList) ORDER BY day DESC LIMIT 10', ids)) r['day'] as int,
  ].reversed.toList();
  final good = <int>[], bad = <int>[];
  for (final d in dayList) {
    final inReg = db.count('SELECT count(*) FROM placements p WHERE p."left" IS NULL AND p.stream IN ($inList) AND p.stream IN (SELECT stream FROM registers WHERE day = ?)', [...ids, d]);
    final away = db.count('SELECT count(*) FROM attendance a WHERE a.day = ? AND a.status IN (0, 2, 3) AND a.student IN ($placed)', [d, ...ids]);
    good.add(math.max(0, inReg - away));
    bad.add(away);
  }

  // the exams' means come from the analysis engine (lib/analytics), the one place that works marks out, not from a second sum here
  final gid = grade.isNotEmpty ? grade : (streams.isEmpty ? '' : (db.value('SELECT lower(hex(grade)) FROM streams WHERE id = ?', [bytesOf(streams.first.$1)]) as String? ?? ''));
  final lens = Analytics.of(db).lens;
  final mine = {for (final st in streams) st.$1};
  final results = <(AExam, GradeResult)>[
    if (gid.isNotEmpty)
      for (final e in lens.examsOfGrade(gid))
        if (lens.grade(e.id, gid) case final r? when r.students.any((x) => x.mean != null && mine.contains(x.cls))) (e, r),
  ];
  final exams = [
    for (final (e, r) in results) (e.name, Stat.of([for (final x in r.students) if (x.mean != null && mine.contains(x.cls)) x.mean!]).mean / 100),
  ];

  // mastery of topics and lessons by the grade's students
  final m = db.select('SELECT student, avg(mastery) AS m FROM progress WHERE student IN ($placed) GROUP BY student', ids);
  final per = [for (final r in m) ((r['m'] as num?) ?? 0).toDouble()];
  final mastery = per.isEmpty ? null : per.reduce((a, b) => a + b) / per.length;

  final teachers = db.count('SELECT count(DISTINCT teacher) FROM allocations WHERE stream IN ($inList) AND teacher IS NOT NULL', ids);
  final untaught = db.count('SELECT count(*) FROM allocations WHERE stream IN ($inList) AND teacher IS NULL', ids);

  final last2 = [for (final r in results.reversed.take(2)) r.$2];
  final classes = <ClassStat>[];
  for (final st in streams) {
    final sid = bytesOf(st.$1);
    final n = db.count('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [sid]);
    int? att;
    var inSum = 0, awaySum = 0;
    for (final d in dayList) {
      if (db.count('SELECT count(*) FROM registers WHERE stream = ? AND day = ?', [sid, d]) == 0) continue;
      inSum += n;
      awaySum += db.count('SELECT count(*) FROM attendance a JOIN placements p ON p.student = a.student AND p."left" IS NULL AND p.stream = ? WHERE a.day = ? AND a.status IN (0, 2, 3)', [sid, d]);
    }
    if (inSum > 0) att = ((inSum - awaySum) * 100 / inSum).round();
    double? avgOf(GradeResult? r) {
      final c = r?.classes[st.$1];
      return c == null || c.stat.n == 0 ? null : c.stat.mean / 100;
    }

    final ms = (db.value('SELECT avg(mastery) FROM progress WHERE student IN (SELECT student FROM placements WHERE stream = ? AND "left" IS NULL)', [sid]) as num?)?.toDouble();
    classes.add(ClassStat(st.$1, st.$2, n, att, avgOf(last2.firstOrNull), avgOf(last2.length > 1 ? last2[1] : null), ms));
  }
  return GradeStats(
    girls: girls,
    boys: all - girls,
    days: dayList,
    good: good,
    bad: bad,
    exams: exams,
    mastered: per.where((v) => v >= 80).length,
    started: per.where((v) => v >= 50 && v < 80).length,
    struggling: per.where((v) => v < 50).length,
    mastery: mastery,
    teachers: teachers,
    untaught: untaught,
    classes: classes,
  );
}

String _pct(double? v) => v == null ? '—' : '${v.round()}%';

/// The grade's numbers: a deck of tiles, small numbers, then its classes ranked.
class GradeStatsView extends StatelessWidget {
  const GradeStatsView({super.key, required this.grade, required this.streams, required this.onOpen, this.onAddClass});
  final String grade;
  final List<(String, String)> streams;
  final ValueChanged<String> onOpen;
  final VoidCallback? onAddClass;

  @override
  Widget build(BuildContext context) {
    if (streams.isEmpty) {
      return EmptyPage(
        icon: Icons.groups_outlined,
        title: 'No classes in this grade yet',
        body: onAddClass == null ? 'Classes show here once the school adds them.' : 'Add the first class, such as Blue or North, to put students in it.',
        addIcon: LucideIcons.layersPlus,
        addLabel: 'Add a class',
        onAdd: onAddClass,
        make: Make('streams', context: {'grade': grade}),
      );
    }
    return SchoolWatch<GradeStats>(
      tables: const {'placements', 'students', 'registers', 'attendance', 'reports', 'exams', 'progress', 'allocations', 'streams', 'results', 'papers', 'grades', 'subjects', 'bands'},
      query: (db, s) => gradeStats(db, grade, streams),
      builder: (context, g) {
        final students = g.girls + g.boys;
        final today = todayUtc();
        final ti = g.days.indexOf(today);
        final present = ti < 0 ? null : g.good[ti], away = ti < 0 ? null : g.bad[ti];
        final pctToday = present == null || present + away! == 0 ? null : (present * 100 / (present + away)).round();
        final latest = g.exams.isEmpty ? null : g.exams.last;
        final before = g.exams.length > 1 ? g.exams[g.exams.length - 2] : null;
        final ranked = [...g.classes]..sort((a, b) => (b.average ?? -1).compareTo(a.average ?? -1));
        final best = ranked.where((c) => c.average != null).firstOrNull;
        final improved = ([...g.classes.where((c) => c.change != null)]..sort((a, b) => b.change!.compareTo(a.change!))).firstOrNull;
        final tiles = [
          Tile(
            icon: LucideIcons.users,
            tint: Tint.teal,
            label: 'Students',
            value: '$students',
            sub: students == 0 ? 'Add students to its classes' : 'In ${plural(streams.length, 'class', 'classes')}',
            side: Donut(
              slices: [Slice(g.boys, Ex.ink2, 'Boys'), Slice(g.girls, Ex.teal, 'Girls')],
              center: Icon(LucideIcons.users, size: 16, color: Tint.teal.fg),
            ),
            picture: students == 0
                ? null
                : Wrap(spacing: 14, runSpacing: 2, children: [LegendDot(Ex.teal, '${g.girls} girls'), LegendDot(Ex.ink2, '${g.boys} boys')]),
          ),
          Tile(
            icon: LucideIcons.calendarCheck,
            tint: (away ?? 0) > 0 ? Tint.amber : Tint.ink,
            label: 'Attendance today',
            value: pctToday == null ? '—' : '$pctToday%',
            sub: pctToday == null ? (students == 0 ? 'Registers start once students are in classes' : 'No register taken yet today') : '${plural(away!, 'student')} not in today',
            side: pctToday == null
                ? null
                : Donut(
                    slices: [Slice(present!, Ex.teal, 'Present'), Slice(away!, _amber, 'Away')],
                    center: Text('$pctToday%', style: Ex.text(size: 11.5, weight: FontWeight.w700)),
                  ),
            picture: g.days.length < 2 ? null : DayBars(good: g.good, bad: g.bad, height: 34),
          ),
          Tile(
            icon: LucideIcons.chartLine,
            tint: Tint.ink,
            label: latest == null ? 'Exam average' : 'Average · ${latest.$1}',
            value: _pct(latest?.$2),
            sub: latest == null
                ? 'Shows once an exam has report cards'
                : before == null
                ? 'The first exam with report cards'
                : '${latest.$2 >= before.$2 ? 'Up' : 'Down'} ${(latest.$2 - before.$2).abs().round()} points from ${before.$1}',
            picture: g.exams.length < 2 ? null : Spark(values: [for (final e in g.exams) e.$2.round()], color: Ex.ink2, height: 34),
          ),
          Tile(
            icon: LucideIcons.target,
            tint: Tint.teal,
            label: 'Topic mastery',
            value: _pct(g.mastery),
            sub: g.mastery == null ? 'Grows as students do assessments and assignments' : '${g.mastered} at 80% or more · ${g.struggling} under 50%',
            side: g.mastery == null
                ? null
                : Donut(
                    slices: [Slice(g.mastered, Ex.teal, 'Mastered'), Slice(g.started, Ex.ink2, 'On the way'), Slice(g.struggling, Ex.red, 'Struggling')],
                    center: Icon(LucideIcons.target, size: 16, color: Tint.teal.fg),
                  ),
          ),
        ];
        // three small numbers: a row of three on a phone (never a lone one on its own line)
        final minis = [
          Mini(Icons.groups_outlined, Tint.ink, '${streams.length}', streams.length == 1 ? 'Class' : 'Classes', null),
          Mini(LucideIcons.graduationCap, Tint.ink, '${g.teachers}', g.teachers == 1 ? 'Teacher' : 'Teachers', null),
          if (improved != null && improved.change! > 0)
            Mini(LucideIcons.trendingUp, Tint.teal, improved.name, 'Most improved · +${improved.change!.round()}', () => onOpen(improved.id))
          else if (best != null)
            Mini(LucideIcons.trophy, Tint.teal, best.name, 'Best class · ${_pct(best.average)}', () => onOpen(best.id))
          else
            Mini(LucideIcons.userX, (away ?? 0) > 0 ? Tint.amber : Tint.muted, '${away ?? 0}', 'Away today', null),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            // every number, in one low strip; the full tiles and charts open from it
            StatsStrip(tiles: tiles, minis: minis, title: 'Numbers of this grade'),
            if (streams.length > 1) ...[
              const BoardTitle('Classes compared'),
              for (var i = 0; i < ranked.length; i++) _ClassCard(rank: ranked[i].average == null ? null : i + 1, c: ranked[i], onTap: () => onOpen(ranked[i].id)),
            ],
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }
}

/// One class in the comparison: its place, name and size, then attendance, average and mastery.
class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.rank, required this.c, required this.onTap});
  final int? rank;
  final ClassStat c;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final medal = switch (rank) { 1 => const Color(0xFFE0A100), 2 => const Color(0xFF9AA4B2), 3 => const Color(0xFFB87333), _ => kMuted };
    Widget fact(String label, String value, {Color? color}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Ex.text(size: 16, weight: FontWeight.w700, color: color ?? Ex.ink)),
          Text(label, style: Ex.text(size: 12, color: kMuted)),
        ],
      ),
    );
    final change = c.change;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Ex.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: kCardBorder)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: medal.withValues(alpha: 0.14), shape: BoxShape.circle),
                      child: Text(rank == null ? '–' : '$rank', style: Ex.text(size: 13, weight: FontWeight.w700, color: medal)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(c.name, style: Ex.text(size: 15, weight: FontWeight.w600))),
                    Text(plural(c.students, 'student'), style: Ex.text(size: 13, color: kMuted)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    fact('Attendance', c.attendance == null ? '—' : '${c.attendance}%', color: c.attendance != null && c.attendance! < 85 ? Tint.amber.fg : null),
                    fact('Average', _pct(c.average)),
                    fact(
                      'Change',
                      change == null ? '—' : '${change >= 0 ? '+' : '−'}${change.abs().round()}',
                      color: change == null ? null : (change >= 0 ? Tint.teal.fg : Ex.red),
                    ),
                    fact('Mastery', _pct(c.mastery)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


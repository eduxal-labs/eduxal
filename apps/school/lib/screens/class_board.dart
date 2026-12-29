// The board at the top of a class page, in the style of Home (picture tiles with a number, a ring and a trend),
// and the tabs under it. Shared by the teacher's class page (classes_stream.dart) and the class tab of a grade
// (grades.dart) so the two look alike. Every number comes from this device's tables; where there is nothing yet
// the tile says "None yet", and small classes show counts instead of percentages.

import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Stat, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart' show Db;
import '../data/ids.dart';
import '../ui/charts.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'children_data.dart' show todayUtc;
import 'classes_data.dart';
import 'grades_stats.dart' show gradeStats;
import 'home_board.dart' show Mini, MiniRow, Tile, TileDeck;

/// The tab each class was left on while the app is open (key: the class's id).
final Map<String, String> classTabMemory = {};

/// Under this many students a share is only a count ("3 of 4"), never a percentage.
const smallClass = 5;

/// Under this many in a group, comparing it with another group says nothing.
const _fewToCompare = 3;

class BoardGroup {
  const BoardGroup(this.n, this.mean);
  final int n;
  final double? mean;
  bool get usable => n >= _fewToCompare && mean != null;
}

/// What the board shows about one class.
class ClassBoardData {
  ClassBoardData({
    required this.size,
    required this.girls,
    required this.boys,
    required this.present,
    required this.away,
    required this.days,
    required this.good,
    required this.bad,
    required this.examName,
    required this.average,
    required this.before,
    required this.beforeName,
    required this.exams,
    required this.mastery,
    required this.mastered,
    required this.started,
    required this.struggling,
    required this.girlsGroup,
    required this.boysGroup,
    required this.compareWhat,
    required this.subjects,
    required this.teachers,
    required this.untaught,
  });

  final int size, girls, boys;
  int get other => math.max(0, size - girls - boys);

  /// Present and away today; null when no register was taken today.
  final int? present, away;
  final List<int> days, good, bad;
  final String? examName;
  final double? average, before;
  final String? beforeName;
  final List<double> exams;
  final double? mastery;
  final int mastered, started, struggling;
  final BoardGroup girlsGroup, boysGroup;

  /// What girls and boys are compared on: 'average' (latest exam), 'mastery' or null.
  final String? compareWhat;

  /// Subjects the class takes, and the teachers who teach them.
  final int subjects, teachers, untaught;

  bool get small => size < smallClass;

  /// Percent present on the days before today, when a register was taken on at least two of them.
  int? get usualAttendance {
    final ti = days.indexOf(todayUtc());
    final idx = [for (var i = 0; i < days.length; i++) if (i != ti) i];
    if (idx.length < 2 || small) return null;
    final p = idx.fold<int>(0, (a, i) => a + good[i]), q = idx.fold<int>(0, (a, i) => a + good[i] + bad[i]);
    return q == 0 ? null : (p * 100 / q).round();
  }

  static ClassBoardData load(SchoolCtx s, String stream, {String? subject}) {
    final db = s.db;
    final name = streamName(db, stream);
    final g = gradeStats(db, '', [(stream, name)]);
    final st = bytesOf(stream);
    const placed = 'SELECT student FROM placements WHERE stream = ? AND "left" IS NULL';
    final size = g.girls + g.boys;
    // other = neither of the two recorded genders
    final girls = db.count('SELECT count(*) FROM students WHERE gender = 1 AND id IN ($placed)', [st]);
    final boys = db.count('SELECT count(*) FROM students WHERE gender = 0 AND id IN ($placed)', [st]);
    final ti = g.days.indexOf(todayUtc());
    final exams = g.exams;
    final subjectMastery = subject == null ? null : _subjectMastery(db, subject, stream);
    // latest exam, split by gender
    final last = db.value('SELECT r.exam FROM reports r JOIN exams e ON e.id = r.exam WHERE r.stream = ? GROUP BY r.exam ORDER BY min(e.starts) DESC LIMIT 1', [st]);
    final byExam = <int, BoardGroup>{};
    if (last != null) {
      for (final r in db.select('SELECT st.gender AS g, count(*) AS n, avg(r.mean) AS m FROM reports r JOIN students st ON st.id = r.student WHERE r.stream = ? AND r.exam = ? AND r.mean IS NOT NULL GROUP BY st.gender', [st, last])) {
        byExam[(r['g'] as int?) ?? 0] = BoardGroup((r['n'] as int?) ?? 0, ((r['m'] as num?)?.toDouble() ?? 0) / 100);
      }
    }
    final byMastery = <int, BoardGroup>{};
    final topics = subject == null ? '' : ' AND p.item IN (SELECT id FROM topics WHERE subject = ?)';
    for (final r in db.select('SELECT st.gender AS g, count(DISTINCT st.id) AS n, avg(p.mastery) AS m FROM progress p JOIN students st ON st.id = p.student WHERE p.student IN ($placed)$topics GROUP BY st.gender', [st, if (subject != null) bytesOf(subject)])) {
      byMastery[(r['g'] as int?) ?? 0] = BoardGroup((r['n'] as int?) ?? 0, (r['m'] as num?)?.toDouble());
    }
    BoardGroup pick(Map<int, BoardGroup> m, int k) => m[k] ?? const BoardGroup(0, null);
    String? what;
    var gg = const BoardGroup(0, null), bb = const BoardGroup(0, null);
    if (pick(byExam, 1).usable && pick(byExam, 0).usable) {
      what = 'average';
      gg = pick(byExam, 1);
      bb = pick(byExam, 0);
    } else if (pick(byMastery, 1).usable && pick(byMastery, 0).usable) {
      what = 'mastery';
      gg = pick(byMastery, 1);
      bb = pick(byMastery, 0);
    }
    // mastered and struggling are counted per student; with a subject the class share is that subject's
    return ClassBoardData(
      size: size,
      girls: girls,
      boys: boys,
      present: ti < 0 ? null : g.good[ti],
      away: ti < 0 ? null : g.bad[ti],
      days: g.days,
      good: g.good,
      bad: g.bad,
      examName: g.exams.isEmpty ? null : last == null ? null : (db.value('SELECT name FROM exams WHERE id = ?', [last]) as String?),
      average: exams.isEmpty ? null : exams.last.$2,
      before: exams.length > 1 ? exams[exams.length - 2].$2 : null,
      beforeName: exams.length > 1 ? exams[exams.length - 2].$1 : null,
      exams: [for (final e in exams) e.$2],
      mastery: subjectMastery ?? g.mastery,
      mastered: g.mastered,
      started: g.started,
      struggling: g.struggling,
      girlsGroup: gg,
      boysGroup: bb,
      compareWhat: what,
      subjects: db.count('SELECT count(*) FROM allocations WHERE stream = ?', [st]),
      teachers: g.teachers,
      untaught: g.untaught,
    );
  }
}

/// What a tile does when pressed; null: it is only a number here.
class BoardGo {
  const BoardGo({this.students, this.attendance, this.average, this.mastery, this.compare, this.mark});
  final VoidCallback? students, attendance, average, mastery, compare, mark;
}

/// What the class's page adds to the board: what the person teaches, and the day's register.
class BoardExtra {
  const BoardExtra({
    this.teaches = false,
    this.subject,
    this.unsure = 0,
    this.problems = 0,
    this.scans = 0,
    this.registerTaken = false,
    this.registerDue = false,
    this.weekend = false,
    this.held = false,
    this.classTeacher,
    this.coverUntil,
    this.reportsWritten,
    this.reportsTotal,
  });

  /// Gives the To mark tile: they set and mark work for this class.
  final bool teaches;
  final String? subject;
  final int unsure, problems, scans;
  final bool registerTaken, registerDue, weekend, held;

  /// 'You', or the name of the class teacher when known.
  final String? classTeacher;
  final String? coverUntil;
  final int? reportsWritten, reportsTotal;
}

double? _subjectMastery(Db db, String subject, String stream) => mastery(db, subject, stream: stream);

String _pct(double? v) => v == null ? 'None yet' : '${v.round()}%';

/// The board: picture tiles (a carousel on phones, a grid on wide screens) and the small numbers.
class ClassBoard extends StatelessWidget {
  const ClassBoard({super.key, required this.data, this.extra = const BoardExtra(), this.go = const BoardGo()});
  final ClassBoardData data;
  final BoardExtra extra;
  final BoardGo go;

  @override
  Widget build(BuildContext context) {
    final d = data, x = extra;
    final wide = isWide(context);
    final side = wide ? 56.0 : 40.0;
    final n = d.size;

    // students
    final students = Tile(
      icon: LucideIcons.users,
      tint: Tint.teal,
      label: 'Students',
      value: n == 0 ? 'None yet' : '$n',
      sub: n == 0 ? 'Add students to this class' : '${d.girls} girls · ${d.boys} boys${d.other > 0 ? ' · ${d.other} other' : ''}',
      side: n == 0
          ? null
          : Donut(
              size: side,
              slices: [Slice(d.boys, Ex.ink2, 'Boys'), Slice(d.girls, Ex.teal, 'Girls'), if (d.other > 0) Slice(d.other, const Color(0xFFE0A100), 'Other')],
              center: Icon(LucideIcons.users, size: 14, color: Tint.teal.fg),
            ),
      onTap: go.students,
    );

    // attendance today
    final present = d.present, away = d.away;
    final registered = present != null && away != null && present + away > 0;
    final pctToday = registered && !d.small ? (present * 100 / (present + away)).round() : null;
    final usual = d.usualAttendance;
    final attendance = Tile(
      icon: LucideIcons.calendarCheck,
      tint: (away ?? 0) > 0 || x.registerDue ? Tint.amber : Tint.ink,
      label: 'Attendance today',
      value: n == 0
          ? 'None yet'
          : !registered
              ? (x.registerDue ? 'Not taken' : 'None yet')
              : d.small
                  ? '$present of ${present + away}'
                  : '$pctToday%',
      sub: n == 0
          ? 'No students to take a register for'
          : !registered
              ? (x.registerDue ? 'Today\'s register is not taken yet' : x.weekend ? 'No register due today' : x.held ? 'No register taken yet today' : 'The class teacher takes it')
              : '${away == 0 ? 'Everyone is in' : '$away not in today'}${usual == null ? '' : ' · usually $usual%'}',
      side: !registered
          ? null
          : Donut(size: side, slices: [Slice(present, Ex.teal, 'Present'), Slice(away, const Color(0xFFE0A100), 'Away')], center: Text(d.small ? '$present' : '$pctToday%', style: Ex.text(size: wide ? 11.5 : 10, weight: FontWeight.w700))),
      picture: d.days.length < 2 ? null : DayBars(good: d.good, bad: d.bad, height: 34),
      onTap: go.attendance,
    );

    // the latest exam's average and its trend
    final avg = d.average;
    final average = Tile(
      icon: LucideIcons.chartLine,
      tint: Tint.ink,
      label: d.examName == null ? 'Exam average' : 'Average · ${d.examName}',
      value: _pct(avg),
      sub: avg == null
          ? 'Shows once an exam has report cards'
          : d.before == null
              ? 'The first exam with report cards'
              : '${avg >= d.before! ? 'Up' : 'Down'} ${(avg - d.before!).abs().round()} points from ${d.beforeName}',
      picture: d.exams.length < 2 ? null : Spark(values: [for (final e in d.exams) e.round()], color: Ex.ink2, height: 34),
      onTap: go.average,
    );

    // mastery of topics
    final m = d.mastery;
    final mastery = Tile(
      icon: LucideIcons.target,
      tint: Tint.teal,
      label: x.subject == null ? 'Topic mastery' : '${x.subject} mastery',
      value: _pct(m),
      sub: m == null
          ? 'Grows as students practise'
          : [if (d.mastered > 0) '${d.mastered} at 80% or more', if (d.started > 0) '${d.started} on the way', if (d.struggling > 0) '${d.struggling} under 50%'].join(' · '),
      side: m == null || d.mastered + d.started + d.struggling == 0
          ? null
          : Donut(
              size: side,
              slices: [Slice(d.mastered, Ex.teal, 'Mastered'), Slice(d.started, Ex.ink2, 'On the way'), Slice(d.struggling, Ex.red, 'Struggling')],
              center: Icon(LucideIcons.target, size: 14, color: Tint.teal.fg),
            ),
      onTap: go.mastery,
    );

    // girls compared with boys
    final what = d.compareWhat;
    final gap = what == null ? null : (d.girlsGroup.mean! - d.boysGroup.mean!);
    final compare = Tile(
      icon: LucideIcons.chartNoAxesColumn,
      tint: Tint.ink,
      label: 'Girls and boys',
      value: gap == null ? 'None yet' : gap.abs().round() == 0 ? 'Level' : '${gap > 0 ? 'Girls' : 'Boys'} +${gap.abs().round()}',
      sub: gap == null
          ? (n == 0 ? 'Needs students with marks' : 'Needs $_fewToCompare girls and $_fewToCompare boys with marks')
          : (what == 'average' ? 'Average in the latest exam' : 'Topic mastery'),
      picture: gap == null
          ? null
          : Wrap(spacing: 14, children: [LegendDot(Ex.teal, '${d.girlsGroup.mean!.round()}% girls'), LegendDot(Ex.ink2, '${d.boysGroup.mean!.round()}% boys')]),
      onTap: go.compare,
    );

    // marking
    final toMark = x.unsure + x.problems;
    final mark = Tile(
      icon: LucideIcons.clipboardCheck,
      tint: toMark > 0 ? Tint.amber : Tint.muted,
      label: 'To mark',
      value: '$toMark',
      sub: toMark == 0 ? 'No marks waiting' : [if (x.unsure > 0) '${plural(x.unsure, 'AI mark')} to review', if (x.problems > 0) '${plural(x.problems, 'scan')} to sort'].join(' · '),
      onTap: go.mark,
    );

    final tiles = [students, attendance, average, mastery, compare, if (x.teaches) mark];

    final minis = [
      Mini(LucideIcons.user, Tint.teal, '${d.girls}', 'Girls', go.students),
      Mini(LucideIcons.user, Tint.ink, '${d.boys}', 'Boys', go.students),
      if (d.other > 0) Mini(LucideIcons.user, Tint.muted, '${d.other}', 'Other', go.students),
      Mini(LucideIcons.bookOpen, Tint.ink, '${d.subjects}', d.subjects == 1 ? 'Subject' : 'Subjects', null),
      if (x.classTeacher != null) Mini(LucideIcons.graduationCap, Tint.ink, x.classTeacher!, 'Class teacher', null),
      if (x.coverUntil != null) Mini(LucideIcons.calendarClock, Tint.amber, x.coverUntil!, 'Register cover until', null),
      if (x.reportsTotal != null) Mini(LucideIcons.fileText, Tint.ink, '${x.reportsWritten ?? 0} of ${x.reportsTotal}', 'Comments written', null),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TileDeck(tiles: tiles, compact: !wide),
        SizedBox(height: wide ? 14 : 6),
        if (wide) MiniRow(minis: minis) else _Chips(minis: minis),
        const SizedBox(height: 4),
      ],
    );
  }
}

/// The small numbers on a phone: one line of chips that scrolls sideways, so they take no height.
class _Chips extends StatelessWidget {
  const _Chips({required this.minis});
  final List<Mini> minis;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 36,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      itemCount: minis.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        final m = minis[i];
        return Semantics(
          label: '${m.label}: ${m.value}',
          button: m.onTap != null,
          excludeSemantics: true,
          child: Material(
            color: Ex.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999), side: const BorderSide(color: kCardBorder)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: m.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(m.icon, size: 14, color: m.tint == Tint.muted ? kMuted : m.tint.fg),
                    const SizedBox(width: 6),
                    Text(m.value, style: Ex.text(size: 13.5, weight: FontWeight.w700)),
                    const SizedBox(width: 5),
                    Text(m.label, style: Ex.text(size: 12.5, color: kMuted)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// What needs doing now, as short buttons above the tabs.
typedef NowItem = ({String text, Tone tone, VoidCallback onTap});

class NowStrip extends StatelessWidget {
  const NowStrip(this.items, {super.key});
  final List<NowItem> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final i in items)
            () {
              final t = i.tone == Tone.bad ? Tint.red : Tint.amber;
              return Material(
                color: t.bg,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: i.onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(i.text, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: t.fg))),
                        const SizedBox(width: 4),
                        Icon(LucideIcons.chevronRight, size: 16, color: t.fg),
                      ],
                    ),
                  ),
                ),
              );
            }(),
        ],
      ),
    );
  }
}

/// A page that scrolls: [top] first, then the [tabs] which stay in view, then the [body]. Phones use 16 px sides, wide
/// screens a centred column. The round add button (phone) floats over it.
class ClassScroll extends StatelessWidget {
  const ClassScroll({super.key, required this.top, this.tabs, required this.body, this.fab});
  final List<Widget> top;
  final Widget? tabs;
  final Widget body;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return LayoutBuilder(
      builder: (context, c) {
        final side = wide ? math.max(32.0, (c.maxWidth - 1240) / 2) : 16.0;
        final list = CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, wide ? 28 : 12, side, 0),
              sliver: SliverList(delegate: SliverChildListDelegate([...top])),
            ),
            if (tabs != null)
              SliverPersistentHeader(
                pinned: true,
                delegate: _Pinned(child: tabs!, side: side),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 0, side, fab == null || wide ? 40 : 96),
              sliver: SliverToBoxAdapter(child: body),
            ),
          ],
        );
        if (fab == null || wide) return list;
        return Stack(children: [Positioned.fill(child: list), Positioned(right: 16, bottom: 16, child: fab!)]);
      },
    );
  }
}

class _Pinned extends SliverPersistentHeaderDelegate {
  _Pinned({required this.child, required this.side});
  final Widget child;
  final double side;
  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 56;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) => Container(
    color: kBg,
    padding: EdgeInsets.fromLTRB(side, 6, side, 6),
    alignment: Alignment.centerLeft,
    child: overlaps
        ? DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 4))]), child: child)
        : child,
  );
  @override
  bool shouldRebuild(_Pinned old) => old.child != child || old.side != side;
}

/// The tabs: one word each; a single tab needs no bar.
class ClassTabs extends StatelessWidget {
  const ClassTabs({super.key, required this.tabs, required this.value, required this.onChanged});
  final List<(String, String)> tabs;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Segments<String>(items: tabs, value: value, onChanged: onChanged);
}

/// Phones: what needs doing now and the page's actions in one line that scrolls sideways (needs first), so the board
/// and the tabs stay in view. Wide screens show NowStrip and the action pills instead.
class ClassQuick extends StatelessWidget {
  const ClassQuick({super.key, required this.now, required this.actions});
  final List<NowItem> now;
  final List<Tip> actions;
  @override
  Widget build(BuildContext context) {
    if (now.isEmpty && actions.isEmpty) return const SizedBox.shrink();
    Widget pill({required String label, IconData? icon, required Color bg, required Color fg, Color? border, VoidCallback? onTap}) => Material(
      color: bg,
      shape: StadiumBorder(side: border == null ? BorderSide.none : BorderSide(color: border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
              Text(label, maxLines: 1, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
    final items = <Widget>[
      for (final n in now)
        pill(label: n.text, icon: LucideIcons.circleAlert, bg: (n.tone == Tone.bad ? Tint.red : Tint.amber).bg, fg: (n.tone == Tone.bad ? Tint.red : Tint.amber).fg, onTap: n.onTap),
      for (final a in actions)
        pill(label: a.label, icon: a.icon, bg: a.primary ? Ex.ink : Ex.white, fg: a.primary ? Colors.white : Ex.ink, border: a.primary ? null : kCardBorder, onTap: a.onPressed),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: 40,
        child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: items.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (_, i) => items[i]),
      ),
    );
  }
}

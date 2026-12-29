// A published timetable, one class at a time. Phone: one day as a list (today first). Desktop:
// the week as a grid of bell periods by weekdays.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../timetable/bell_store.dart' show scheduleOfLessons;
import 'office_a_terms.dart' show rowPeriod;
import 'office_b_common.dart';
import 'today.dart' show hm;

const _days = dayNames;

class _Cell {
  const _Cell(this.subject, this.teacher, this.room, this.span);
  final String subject;
  final String teacher;
  final String? room;
  final int span;
}

class _Grid {
  _Grid(this.name, this.streams, this.periods, this.cells);
  final String name;
  final List<(String, String)> streams;
  final List<Map<String, Object?>> periods;

  /// day (1..5) -> period id hex -> lesson
  final Map<int, Map<String, _Cell>> cells;
}

_Grid _load(Db db, String timetable, String? stream) {
  final t = db.first('SELECT t.name, tm.name AS term FROM timetables t LEFT JOIN terms tm ON tm.id = t.term WHERE t.id = ?', [bytesOf(timetable)]);
  final streams = [
    for (final r in db.select(
      '''SELECT DISTINCT a.stream FROM slots sl JOIN allocations a ON a.id = sl.allocation JOIN streams s ON s.id = a.stream JOIN grades g ON g.id = s.grade
         WHERE sl.timetable = ? ORDER BY g.position, s.name''',
      [bytesOf(timetable)],
    ))
      (hexOf(r['stream']), streamLabel(db, r['stream'])),
  ];
  final st = stream ?? (streams.isEmpty ? null : streams.first.$1);
  if (st == null) return _Grid((t?['name'] as String?) ?? 'Timetable', streams, const [], const {});
  final lessons = db.select(
    '''SELECT sl.day, sl.period, sl.span, sl.room, sub.name AS subject, u.name AS teacher
       FROM slots sl JOIN allocations a ON a.id = sl.allocation LEFT JOIN subjects sub ON sub.id = a.subject LEFT JOIN users u ON u.id = a.teacher
       WHERE sl.timetable = ? AND a.stream = ? AND sl.week = 0''',
    [bytesOf(timetable), bytesOf(st)],
  );
  // the grid is made from the bell times the lessons sit in (a class whose bell times changed since still has its lessons in
  // the old ones); a class with no lessons in this timetable shows the bell times it follows now
  final own = scheduleOfLessons(db, [for (final r in lessons) r['period']]);
  final schedule = own != null ? bytesOf(own) : db.value('SELECT schedule FROM streams WHERE id = ?', [bytesOf(st)]);
  final periods = schedule == null
      ? db.select('SELECT DISTINCT p.* FROM periods p JOIN slots sl ON sl.period = p.id WHERE sl.timetable = ? ORDER BY p.starts', [bytesOf(timetable)])
      : db.select('SELECT * FROM periods WHERE schedule = ? ORDER BY position', [schedule]);
  final cells = <int, Map<String, _Cell>>{};
  for (final r in lessons) {
    (cells[(r['day'] as int?) ?? 0] ??= {})[rowPeriod(db, r['period'], schedule)] = _Cell(
      (r['subject'] as String?) ?? 'Lesson',
      (r['teacher'] as String?) ?? '',
      r['room'] as String?,
      (r['span'] as int?) ?? 1,
    );
  }
  return _Grid((t?['name'] as String?) ?? 'Timetable', streams, periods, cells);
}

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key, required this.id, this.stream});
  final String id;
  final String? stream;
  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  String? stream;
  int day = nextSchoolDay(DateTime.now()).weekday;
  bool picked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (picked) return;
    picked = true;
    final s = School.of(context);
    stream = widget.stream;
    if (stream == null && s.access.children.isNotEmpty) {
      final p = s.db.first('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL', [bytesOf(s.access.children.first)]);
      if (p != null) stream = hexOf(p['stream']);
    }
    stream ??= s.access.classStreams.keys.firstOrNull ?? s.access.liveTeaching.map((t) => t.stream).firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return SchoolWatch<_Grid>(
      tables: const {'slots', 'periods', 'timetables', 'allocations'},
      query: (db, s) {
        final g = _load(db, widget.id, stream);
        if (stream != null && !g.streams.any((x) => x.$1 == stream)) return _load(db, widget.id, null);
        return g;
      },
      builder: (context, g) {
        final current = g.streams.where((x) => x.$1 == stream).firstOrNull ?? g.streams.firstOrNull;
        final chooser = Field(
          label: 'Class',
          child: PickField(
            value: current?.$2,
            onTap: () async {
              final v = await pickOne<String>(context, title: 'Choose a class', options: [for (final x in g.streams) (x.$1, x.$2, null)]);
              if (v != null) setState(() => stream = v);
            },
          ),
        );
        return DrillPage(
          title: current == null ? g.name : '${current.$2} timetable',
          subtitle: '${g.name} · published',
          children: [
            const SizedBox(height: 14),
            if (g.streams.isEmpty) const Note('This timetable has no lessons on this device.', tint: Tint.muted),
            if (g.streams.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(width: wide ? 320 : double.infinity, child: chooser),
              ),
            if (g.streams.isNotEmpty && wide) _week(g),
            if (g.streams.isNotEmpty && !wide) ..._day(g),
          ],
        );
      },
    );
  }

  List<Widget> _day(_Grid g) => [
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [for (final d in teachingWeekdays()) Toggle(_days[d - 1].substring(0, 3), on: day == d, onTap: () => setState(() => day = d))],
    ),
    Group(
      title: day == DateTime.now().weekday ? 'Today · ${_days[day - 1]}' : _days[day - 1],
      top: 16,
      children: [
        for (final p in g.periods)
          if (p['kind'] != 0)
            Item(
              icon: Icons.free_breakfast_outlined,
              tint: Tint.muted,
              title: (p['name'] as String?) ?? 'Break',
              meta: '${hm((p['starts'] as int?) ?? 0)} to ${hm((p['ends'] as int?) ?? 0)}',
            )
          else if (g.cells[day]?[hexOf(p['id'])] case final c?)
            Item(
              icon: Icons.schedule,
              tint: Tint.ink,
              title: c.subject,
              meta: [hm((p['starts'] as int?) ?? 0), if (c.teacher.isNotEmpty) c.teacher, if (c.room != null) c.room!].join(' · '),
            )
          else
            Item(icon: Icons.schedule, tint: Tint.muted, title: 'Free', meta: hm((p['starts'] as int?) ?? 0)),
      ],
    ),
  ];

  Widget _week(_Grid g) {
    final today = DateTime.now().weekday;
    Widget head(String t, {bool on = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        t,
        style: Ex.text(size: 12.5, weight: FontWeight.w700, color: on ? Ex.tealInk : kMuted),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Ex.white,
          border: Border.all(color: kCardBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Table(
          columnWidths: const {0: FixedColumnWidth(96)},
          border: const TableBorder(
            horizontalInside: BorderSide(color: kLine),
            verticalInside: BorderSide(color: kLine),
          ),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFF7F6F1)),
              children: [
                head('Time'),
                for (final d in teachingWeekdays()) head(_days[d - 1], on: d == today),
              ],
            ),
            for (final p in g.periods)
              TableRow(
                decoration: p['kind'] != 0 ? BoxDecoration(color: Tint.muted.bg) : null,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text('${hm((p['starts'] as int?) ?? 0)}\n${hm((p['ends'] as int?) ?? 0)}', style: Ex.text(size: 12.5, color: kMuted, height: 1.3)),
                  ),
                  for (final d in teachingWeekdays())
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: p['kind'] != 0
                          ? Text((p['name'] as String?) ?? '', style: Ex.text(size: 12.5, color: kMuted))
                          : switch (g.cells[d]?[hexOf(p['id'])]) {
                              final c? => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.subject,
                                    style: Ex.text(size: 13.5, weight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    [if (c.teacher.isNotEmpty) c.teacher, if (c.room != null) c.room!].join(' · '),
                                    style: Ex.text(size: 12, color: kMuted),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                              null => Text('—', style: Ex.text(size: 13, color: Ex.faint)),
                            },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

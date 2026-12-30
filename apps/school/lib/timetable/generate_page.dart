// Make a timetable draft automatically, on this device: after the steps (setup_page.dart: term,
// bell times, lessons a week, doubles, times and rules), the solver (solver.dart) runs off the UI isolate, then a
// review page shows how many lessons found a place, the ones that did not and why, each teacher's
// week, and the week grid by class or by teacher. "Try again" runs it with a new seed; "Save as
// draft" sends it to the school in one timetables.generate action (saveGenerated) and opens it like any other draft.

import 'dart:math';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_a_common.dart' show hm, narrow;
import '../screens/office_a_terms.dart';
import '../screens/office_b_common.dart' show Field, PickField;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'joint_solver.dart';
import 'limits.dart';
import 'solver.dart';

const _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

// ---------- what the solver needs, read from the device ----------

class GenAlloc {
  const GenAlloc(this.stream, this.subject, this.teacher, this.teacherName);
  final String stream;
  final String subject;
  final String teacher;
  final String teacherName;
}

class GenData {
  GenData(this.input, this.streams, this.allocs, this.teachers, [this.joints = const []]);
  final TtInput input;

  /// The joint subjects: placed first, once for all their classes and teachers (joint_solver.dart).
  final List<TtJoint> joints;

  /// Open classes in school order: id -> name.
  final Map<String, String> streams;
  final Map<String, GenAlloc> allocs;

  /// Teacher id -> name.
  final Map<String, String> teachers;

  late final Map<String, List<TtPeriod>> periods = {
    for (final s in input.streams) s.id: [...s.periods]..sort((a, b) => a.position.compareTo(b.position)),
  };

  /// Every period by id, short-day ones too.
  late final Map<String, TtPeriod> anyPeriod = {
    for (final s in input.streams) ...{
      for (final p in s.periods) p.id: p,
      for (final ps in s.byDay.values)
        for (final p in ps) p.id: p,
    },
  };

  /// The row of the full bell times a lesson shows in: its own period, or on a short day the one
  /// in the same place (position).
  String? rowOf(String stream, String period) {
    final ps = periods[stream] ?? const <TtPeriod>[];
    if (ps.any((p) => p.id == period)) return period;
    final p = anyPeriod[period];
    return p == null ? null : ps.where((x) => x.position == p.position).firstOrNull?.id;
  }
}

final _heavy = RegExp(r'math|science|physics|chemistry|biology', caseSensitive: false);

/// `loads` (allocation -> lessons a week and doubles) replaces what the device has, `away` adds the
/// times teachers are away (by clock time) and `limits` the school's timetable rules.
GenData loadGenData(Db db, {String? keepFrom, Map<String, (int, int)> loads = const {}, List<TtAway> away = const [], List<Limit> limits = const []}) {
  final streams = <String, String>{};
  final ttStreams = <TtStream>[];
  final bySchedule = <String, List<TtPeriod>>{};
  List<TtPeriod> periodsOf(Object sch) => [
    for (final p in db.select('SELECT id, kind, position, starts, ends FROM periods WHERE schedule = ? ORDER BY position, starts', [sch]))
      TtPeriod(
        hexOf(p['id']),
        kind: (p['kind'] as int?) ?? 0,
        position: (p['position'] as int?) ?? 0,
        starts: (p['starts'] as int?) ?? 0,
        ends: (p['ends'] as int?) ?? 0,
      ),
  ];
  // short-day bell times: full schedule -> weekday -> the stand-in's periods
  final shortDays = <String, Map<int, List<TtPeriod>>>{};
  for (final v in db.select('SELECT id, base, days FROM schedules WHERE base IS NOT NULL')) {
    final ps = periodsOf(v['id']!);
    final m = shortDays.putIfAbsent(hexOf(v['base']), () => {});
    for (var day = 1; day <= 7; day++) {
      if (((v['days'] as int?) ?? 0) & (1 << (day - 1)) != 0) m[day] = ps;
    }
  }
  for (final r in db.select('SELECT s.id, s.schedule FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name')) {
    final id = hexOf(r['id']);
    streams[id] = streamName(db, id);
    final sch = r['schedule'];
    final ps = sch == null ? const <TtPeriod>[] : bySchedule.putIfAbsent(hexOf(sch), () => periodsOf(sch));
    ttStreams.add(TtStream(id, ps, byDay: sch == null ? const {} : (shortDays[hexOf(sch)] ?? const {})));
  }
  final allocs = <String, GenAlloc>{};
  final teachers = <String, String>{};
  final ttAllocs = <TtAllocation>[];
  final ruleAllocs = <String, ({String stream, String? grade, String subject, String teacher})>{};
  for (final r in db.select(
    'SELECT a.id, a.stream, a.teacher, a.weekly, a.doubles, a.subject AS sid, s.grade, su.name AS subject, u.name AS teacher_name FROM allocations a JOIN streams s ON s.id = a.stream '
    'LEFT JOIN subjects su ON su.id = a.subject LEFT JOIN users u ON u.id = a.teacher WHERE s.closed IS NULL ORDER BY a.stream, su.position, su.name',
  )) {
    final id = hexOf(r['id']), stream = hexOf(r['stream']), teacher = hexOf(r['teacher']);
    final subject = (r['subject'] as String?) ?? 'Lesson';
    final tName = (r['teacher_name'] as String?) ?? 'A teacher';
    allocs[id] = GenAlloc(stream, subject, teacher, tName);
    ruleAllocs[id] = (stream: stream, grade: r['grade'] == null ? null : hexOf(r['grade']), subject: hexOf(r['sid']), teacher: teacher);
    teachers[teacher] = tName;
    final l = loads[id] ?? ((r['weekly'] as int?) ?? 0, (r['doubles'] as int?) ?? 0);
    ttAllocs.add(TtAllocation(id: id, stream: stream, subject: subject, teacher: teacher, weekly: l.$1, doubles: l.$2, heavy: _heavy.hasMatch(subject)));
  }
  final keep = keepFrom == null
      ? const <TtPlacement>[]
      : [
          for (final r in db.select(
            'SELECT sl.allocation, sl.day, sl.period, sl.span, a.stream FROM slots sl JOIN allocations a ON a.id = sl.allocation WHERE sl.timetable = ? AND sl.week = 0',
            [bytesOf(keepFrom)],
          ))
            TtPlacement(
              stream: hexOf(r['stream']),
              day: (r['day'] as int?) ?? 1,
              period: hexOf(r['period']),
              span: (r['span'] as int?) ?? 1,
              allocation: hexOf(r['allocation']),
            ),
        ];
  // joint subjects: one lesson for all their classes and teachers; the weekly lessons and doubles belong to the whole
  final joints = <TtJoint>[];
  if (db.hasTable('joints')) {
    final byMember = <String, List<TtAllocation>>{};
    for (final a in ttAllocs) {
      final m = db.value('SELECT member FROM allocations WHERE id = ?', [bytesOf(a.id)]);
      if (m != null) (byMember[hexOf(m)] ??= []).add(a);
    }
    for (final j in db.select('SELECT id, name, weekly, doubles FROM joints ORDER BY name')) {
      final members = [
        for (final m in db.select('SELECT id FROM joint_members WHERE joint = ?', [j['id']])) ...?byMember[hexOf(m['id'])],
      ];
      if (members.isEmpty) continue;
      joints.add(
        TtJoint(
          id: hexOf(j['id']),
          name: (j['name'] as String?) ?? 'Joint subject',
          weekly: (j['weekly'] as int?) ?? 0,
          doubles: (j['doubles'] as int?) ?? 0,
          allocations: members,
          classNames: streams,
          teacherNames: teachers,
        ),
      );
    }
  }
  return GenData(
    TtInput(
      streams: ttStreams,
      allocations: ttAllocs,
      days: teachingWeekdays(readDays(db)),
      keep: keep,
      away: away,
      limits: [for (final l in limits) l.toTt(ruleAllocs, limitWords(db, l))],
      load: (db.value('SELECT load FROM settings LIMIT 1') as int?) ?? 0,
      lessons: (db.value('SELECT lessons FROM settings LIMIT 1') as int?) ?? 0,
    ),
    streams,
    allocs,
    teachers,
    joints,
  );
}

TtInput _withSeed(TtInput i, int seed) => TtInput(
  streams: i.streams,
  allocations: i.allocations,
  days: i.days,
  keep: i.keep,
  away: i.away,
  limits: i.limits,
  load: i.load,
  lessons: i.lessons,
  seed: seed,
  budgetMs: i.budgetMs,
);

// ---------- saving ----------

/// Sends the generated week to the school as a new draft and writes it on this device now.
/// Returns the new timetable's id (hex).
String saveGenerated(SchoolCtx s, {required String term, required String name, required TtResult result}) {
  // One action: the school creates the draft with all its slots, or rejects the whole thing naming
  // the first clash (and the device rolls the local rows back).
  final id = newId();
  final now = DateTime.now().millisecondsSinceEpoch;
  final items = [for (final p in result.placements) (id: newId(), p: p)];
  s.sync.act(
    'timetables',
    'generate',
    TimetablesGenerate(
      id: id,
      term: bytesOf(term),
      name: name,
      slots: [
        for (final i in items)
          TimetablesGenerate_SlotsItem(
            id: i.id,
            day: Int64(i.p.day),
            period: bytesOf(i.p.period),
            span: Int64(i.p.span),
            week: Int64.ZERO,
            allocation: bytesOf(i.p.allocation),
          ),
      ],
    ),
    what: 'Save the timetable draft $name (${items.length} lessons)',
    local: (l) {
      l.put('timetables', {'id': id, 'term': bytesOf(term), 'name': name, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
      for (final i in items) {
        l.put('slots', {
          'id': i.id,
          'timetable': id,
          'day': i.p.day,
          'period': bytesOf(i.p.period),
          'span': i.p.span,
          'week': 0,
          'allocation': bytesOf(i.p.allocation),
        });
      }
    },
  );
  return hexOf(id);
}

// ---------- the page ----------

class GeneratePage extends StatefulWidget {
  const GeneratePage({super.key, required this.term, required this.termName, required this.name, this.keepFrom, this.loads = const {}, this.limits = const []});
  final String term;
  final String termName;
  final String name;
  final String? keepFrom;
  final Map<String, (int, int)> loads;
  final List<Limit> limits;
  @override
  State<GeneratePage> createState() => _GeneratePageState();
}

class _GeneratePageState extends State<GeneratePage> {
  GenData? data;
  TtResult? result;
  Object? error;
  bool running = false;
  bool saving = false;
  int seed = 1;
  bool byTeacher = false;
  String? stream;
  String? teacher;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (data != null) return;
    data = loadGenData(School.of(context).db, keepFrom: widget.keepFrom, loads: widget.loads, limits: widget.limits);
    _run();
  }

  Future<void> _run() async {
    final d = data!;
    setState(() {
      running = true;
      error = null;
    });
    try {
      final r = await solveJointsInBackground(_withSeed(d.input, seed), d.joints);
      if (!mounted) return;
      setState(() {
        result = r;
        running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e;
        running = false;
      });
    }
  }

  void _again() {
    seed = seed * 31 + 7 + Random().nextInt(1000);
    _run();
  }

  Future<void> _save() async {
    final r = result;
    if (r == null || saving) return;
    final s = School.of(context);
    setState(() => saving = true);
    final id = saveGenerated(s, term: widget.term, name: widget.name, result: r);
    done('Draft ${widget.name} saved with ${plural(r.placed, 'lesson')}.', offline: !s.sync.online);
    if (!mounted) return;
    final nav = Navigator.of(context, rootNavigator: !isWide(context));
    nav.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => School(
          ctx: s,
          child: TimetablePage(id: id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = data!;
    final r = result;
    if (running || r == null) {
      final lessons = d.input.allocations.fold<int>(0, (n, a) => n + max(0, a.weekly));
      return DrillPage(
        title: 'Making the timetable',
        subtitle: widget.name,
        children: [
          const SizedBox(height: 40),
          if (error != null)
            Note('Something went wrong while making it: $error. Nothing was saved.', tint: Tint.red, icon: Icons.error_outline)
          else
            Column(
              children: [
                const SizedBox(width: 44, height: 44, child: CircularProgressIndicator(strokeWidth: 3.5)),
                const SizedBox(height: 22),
                Text(
                  'Placing ${plural(lessons, 'lesson')} for ${plural(d.streams.length, 'class', 'classes')}…',
                  style: Ex.heading(size: 17),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'No teacher in two places, one lesson per class at a time. This takes a few seconds.',
                  style: Ex.text(size: 14, color: kMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
        ],
      );
    }
    return _review(context, d, r);
  }

  Widget _review(BuildContext context, GenData d, TtResult r) {
    final wide = isWide(context);
    final all = r.placed == r.lessons;
    final missing = r.lessons - r.placed;
    final summary = <Widget>[
      const SizedBox(height: 14),
      Tiles([
        TileData('Lessons placed', '${r.placed} of ${r.lessons}', tint: all ? Tint.teal : Tint.amber),
        TileData('Not placed', '$missing', tint: missing == 0 ? Tint.muted : Tint.amber, note: missing == 0 ? 'Every lesson has a place' : 'Listed below'),
        TileData('Classes', '${d.streams.length}', note: plural(d.teachers.length, 'teacher')),
        TileData('Subject twice a day', '${r.repeats}', note: r.repeats == 0 ? 'Every subject spread out' : 'Times a class has it twice'),
      ]),
      const SizedBox(height: 14),
      Note(
        all
            ? 'Every lesson has a place. No teacher is in two places at once and no class has two lessons at the same time. Nothing is saved until you save it as a draft.'
            : '${plural(missing, 'lesson')} found no place. You can still save the draft and place them by hand, or try again. Nothing is saved yet.',
        tint: all ? Tint.teal : Tint.amber,
        icon: all ? Icons.check_circle_outline : Icons.warning_amber_rounded,
      ),
    ];
    final unplaced = _unplacedGroup(d, r, wide);
    final load = _loadGroup(d, r, wide);
    final again = wide
        ? OutlinedButton.icon(onPressed: running ? null : _again, icon: const Icon(Icons.replay_outlined, size: 18), label: const Text('Retry'))
        : IconButton(tooltip: 'Retry', onPressed: running ? null : _again, icon: const Icon(Icons.replay_outlined, size: 22));
    return DrillPage(
      title: 'Generated timetable',
      subtitle: '${widget.name.contains(widget.termName) ? widget.name : '${widget.name} · ${widget.termName}'} · not saved yet',
      nav: StepNav(first: false, last: true, onPrevious: () => Navigator.of(context).maybePop(), onSave: _save, saving: saving),
      actions: [again],
      children: [
        ...summary,
        _gridSection(context, d, r, wide),
        if (!wide) ...[unplaced, load],
        // desktop: the grid takes the full width; lessons with no place and the teachers under it
        if (wide)
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (r.unplaced.isNotEmpty) ...[
                  Expanded(child: narrow([unplaced]).first),
                  const SizedBox(width: 24),
                ],
                Expanded(child: narrow([load]).first),
                if (r.unplaced.isEmpty) const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
      ],
    );
  }

  // ---------- unplaced lessons and teacher load ----------

  Widget _unplacedGroup(GenData d, TtResult r, bool wide) {
    final grouped = <String, (TtUnplaced, int)>{};
    for (final u in r.unplaced) {
      final k = '${u.allocation}:${u.reason.name}:${u.span}';
      final g = grouped[k];
      grouped[k] = (u, (g?.$2 ?? 0) + 1);
    }
    return Group(
      title: 'Lessons with no place',
      top: wide ? 0 : 22,
      children: [
        for (final (u, n) in grouped.values)
          Item(
            icon: Icons.warning_amber_rounded,
            tint: Tint.amber,
            title: '${d.allocs[u.allocation]?.subject ?? 'Lesson'} · ${d.streams[u.stream] ?? 'a class'}',
            meta:
                '${n == 1 ? (u.span == 2 ? 'A double lesson' : 'One lesson') : '$n ${u.span == 2 ? 'double lessons' : 'lessons'}'} · ${d.allocs[u.allocation]?.teacherName ?? ''} · ${u.words}',
          ),
      ],
    );
  }

  Widget _loadGroup(GenData d, TtResult r, bool wide) {
    final perDay = <String, Map<int, int>>{};
    for (final p in r.placements) {
      final t = d.allocs[p.allocation]?.teacher;
      if (t == null) continue;
      final m = perDay.putIfAbsent(t, () => {});
      m[p.day] = (m[p.day] ?? 0) + p.span;
    }
    final missing = <String, int>{};
    for (final u in r.unplaced) {
      final t = d.allocs[u.allocation]?.teacher;
      if (t != null) missing[t] = (missing[t] ?? 0) + u.span;
    }
    final rows = [
      for (final t in d.teachers.keys)
        (
          t,
          perDay[t]?.values.fold<int>(0, (a, b) => a + b) ?? 0,
          perDay[t]?.entries.fold<MapEntry<int, int>?>(null, (a, b) => a == null || b.value > a.value ? b : a),
        ),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return Group(
      title: 'Each teacher’s week',
      top: wide ? 0 : 22,
      children: [
        for (final (t, n, busiest) in rows)
          Item(
            icon: Icons.person_outline,
            tint: (missing[t] ?? 0) > 0 ? Tint.amber : Tint.ink,
            title: d.teachers[t] ?? 'A teacher',
            meta: [
              '${plural(n, 'lesson')} a week',
              if (busiest != null) 'most on ${_dayNames[busiest.key - 1]} (${busiest.value})',
              if ((missing[t] ?? 0) > 0) '${missing[t]} not placed',
            ].join(' · '),
            onTap: () => setState(() {
              byTeacher = true;
              teacher = t;
            }),
          ),
      ],
    );
  }

  // ---------- week grid ----------

  Widget _gridSection(BuildContext context, GenData d, TtResult r, bool wide) {
    final streamIds = d.streams.keys.toList();
    final teacherIds = d.teachers.keys.toList()..sort((a, b) => d.teachers[a]!.compareTo(d.teachers[b]!));
    final st = streamIds.contains(stream) ? stream : streamIds.firstOrNull;
    final te = teacherIds.contains(teacher) ? teacher : teacherIds.firstOrNull;
    final switcher = Segments<bool>(
      items: const [(false, 'By class'), (true, 'By teacher')],
      value: byTeacher,
      onChanged: (v) => setState(() => byTeacher = v),
    );
    final picker = Field(
      label: byTeacher ? 'Teacher' : 'Class',
      child: PickField(
        value: byTeacher ? d.teachers[te] : d.streams[st],
        onTap: () async {
          final v = await pickOne<String>(
            context,
            title: byTeacher ? 'Choose a teacher' : 'Choose a class',
            options: byTeacher ? [for (final t in teacherIds) (t, d.teachers[t]!, null)] : [for (final s in streamIds) (s, d.streams[s]!, null)],
          );
          if (v != null) setState(() => byTeacher ? teacher = v : stream = v);
        },
      ),
    );
    final grid = byTeacher ? _teacherGrid(d, r, te, wide) : _classGrid(d, r, st, wide);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GroupTitle('The week'),
          const SizedBox(height: 10),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(padding: const EdgeInsets.only(bottom: 16), child: switcher),
                const SizedBox(width: 16),
                SizedBox(width: 300, child: picker),
              ],
            )
          else ...[
            switcher,
            const SizedBox(height: 12),
            picker,
          ],
          grid,
        ],
      ),
    );
  }

  Widget _classGrid(GenData d, TtResult r, String? st, bool wide) {
    if (st == null) return const Note('No classes yet.', tint: Tint.muted);
    final periods = d.periods[st] ?? const <TtPeriod>[];
    if (periods.where((p) => p.kind == 0).isEmpty)
      return const Note('This class has no bell times with lessons yet. Set them in the first step of making a timetable.', tint: Tint.amber);
    final cells = <String, _Cell>{};
    for (final p in r.placements) {
      if (p.stream != st) continue;
      final a = d.allocs[p.allocation];
      final who = a?.teacherName ?? '';
      final row = d.rowOf(st, p.period);
      if (row == null) continue;
      cells['${p.day}:$row'] = _Cell(a?.subject ?? 'Lesson', wide ? who : who.split(' ').first, p.span, a?.subject ?? '', p.kept);
    }
    return _WeekGrid(periods: periods, days: d.input.days, cells: cells, wide: wide, colorOf: _colorFor);
  }

  Widget _teacherGrid(GenData d, TtResult r, String? te, bool wide) {
    if (te == null) return const Note('No teachers yet.', tint: Tint.muted);
    final mine = [
      for (final p in r.placements)
        if (d.allocs[p.allocation]?.teacher == te) p,
    ];
    // rows: the bell times most of this teacher's classes follow
    final counts = <List<TtPeriod>, int>{};
    for (final a in d.allocs.values.where((a) => a.teacher == te)) {
      final ps = d.periods[a.stream];
      if (ps != null && ps.isNotEmpty) counts[ps] = (counts[ps] ?? 0) + 1;
    }
    if (counts.isEmpty) return const Note('None of this teacher’s classes has bell times yet.', tint: Tint.muted);
    final rows = counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final cells = <String, _Cell>{};
    for (final p in mine) {
      final a = d.allocs[p.allocation]!;
      final first = d.anyPeriod[p.period];
      if (first == null) continue;
      // same period, or the row its time overlaps (another bell schedule)
      final row =
          rows.where((x) => x.id == p.period).firstOrNull ?? rows.where((x) => x.kind == 0 && x.starts < first.ends && first.starts < x.ends).firstOrNull;
      if (row == null) continue;
      // classes with their own times can put two of a teacher's lessons (one after the other) in one row of these: both show
      final key = '${p.day}:${row.id}', have = cells[key];
      final who = d.streams[p.stream] ?? '';
      cells[key] = have == null
          ? _Cell(a.subject, who, p.span, a.subject, p.kept)
          : _Cell('${have.title}, ${a.subject}', '${have.sub}, $who', max(have.span, p.span), have.subject, have.kept && p.kept);
    }
    return _WeekGrid(periods: rows, days: d.input.days, cells: cells, wide: wide, colorOf: _colorFor);
  }

  final _colors = <String, int>{};
  (Color, Color) _colorFor(String subject) => _palette[_colors.putIfAbsent(subject, () => _colors.length) % _palette.length];
}

const _palette = [
  (Color(0xFFE3F2EF), Color(0xFF00594F)),
  (Color(0xFFE8ECFA), Color(0xFF26338A)),
  (Color(0xFFFFF1DC), Color(0xFF7A4A00)),
  (Color(0xFFF7E6EF), Color(0xFF7D1F4E)),
  (Color(0xFFEAF4DF), Color(0xFF3C5E12)),
  (Color(0xFFEDE7F8), Color(0xFF4B2C86)),
  (Color(0xFFFCE9E4), Color(0xFF8A2C14)),
  (Color(0xFFE4F1FA), Color(0xFF0D4F78)),
  (Color(0xFFF3F0E2), Color(0xFF5C5212)),
  (Color(0xFFEFEFEF), Color(0xFF3D4366)),
];

class _Cell {
  const _Cell(this.title, this.sub, this.span, this.subject, this.kept);
  final String title;
  final String sub;
  final int span;
  final String subject;
  final bool kept;
}

/// "Integrated Science" -> "IS", "Mathematics" -> "Math.", "English" stays.
String _short(String s) {
  final words = s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length > 1) return words.map((w) => w[0].toUpperCase()).join();
  return s.length > 7 ? '${s.substring(0, 4)}.' : s;
}

/// Days across, bell periods down; a double is one cell two periods tall. Breaks are thin rows.
class _WeekGrid extends StatelessWidget {
  const _WeekGrid({required this.periods, required this.days, required this.cells, required this.wide, required this.colorOf});
  final List<TtPeriod> periods;
  final List<int> days;

  /// 'day:first period id' -> lesson
  final Map<String, _Cell> cells;
  final bool wide;
  final (Color, Color) Function(String subject) colorOf;

  @override
  Widget build(BuildContext context) {
    final lessonH = wide ? 58.0 : 50.0;
    const breakH = 24.0;
    final timeW = wide ? 92.0 : 40.0;
    double h(TtPeriod p) => p.kind == 0 ? lessonH : breakH;
    Widget head(String t) => SizedBox(
      height: 34,
      child: Center(
        child: Text(
          t,
          style: Ex.text(size: wide ? 12.5 : 11.5, weight: FontWeight.w700, color: kMuted),
        ),
      ),
    );
    final timeCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head(''),
        for (final p in periods)
          Container(
            height: h(p),
            alignment: Alignment.centerLeft,
            padding: EdgeInsets.only(left: wide ? 10 : 4),
            decoration: BoxDecoration(
              color: p.kind == 0 ? null : Tint.muted.bg,
              border: const Border(top: BorderSide(color: kLine)),
            ),
            child: Text(
              p.kind == 0 ? (wide ? '${hm(p.starts)}–${hm(p.ends)}' : hm(p.starts)) : (p.kind == 2 ? 'Lunch' : 'Break'),
              style: Ex.text(size: wide ? (p.kind == 0 ? 12 : 11) : (p.kind == 0 ? 10.5 : 9.5), color: kMuted),
            ),
          ),
      ],
    );
    Widget dayCol(int day) {
      final out = <Widget>[head(wide ? _dayNames[day - 1] : _dayNames[day - 1].substring(0, 3))];
      for (var i = 0; i < periods.length; i++) {
        final p = periods[i];
        if (p.kind != 0) {
          out.add(
            Container(
              height: breakH,
              decoration: BoxDecoration(
                color: Tint.muted.bg,
                border: const Border(top: BorderSide(color: kLine)),
              ),
            ),
          );
          continue;
        }
        final c = cells['$day:${p.id}'];
        final span = c == null ? 1 : min(c.span, periods.length - i);
        out.add(
          Container(
            height: lessonH * span,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: kLine)),
            ),
            padding: const EdgeInsets.all(2),
            child: c == null
                ? Center(
                    child: Text('—', style: Ex.text(size: 12, color: Ex.faint)),
                  )
                : _lesson(c, p),
          ),
        );
        i += span - 1;
      }
      return Expanded(
        child: Container(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: kLine)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out),
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Ex.white,
        border: Border.all(color: kCardBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: timeW, child: timeCol),
          for (final d in days) dayCol(d),
        ],
      ),
    );
  }

  Widget _lesson(_Cell c, TtPeriod p) {
    final (bg, fg) = colorOf(c.subject);
    return Material(
      color: bg,
      // kept from the published timetable: outlined
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: c.kept ? BorderSide(color: fg.withValues(alpha: 0.45)) : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () =>
            toast('${c.title} · ${c.sub} · ${hm(p.starts)}${c.span == 2 ? ' · double lesson' : ''}${c.kept ? ' · kept from the published timetable' : ''}'),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: wide ? 8 : 4, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                wide ? c.title : _short(c.title),
                style: Ex.text(size: wide ? 13 : 11.5, weight: FontWeight.w700, color: fg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                c.sub,
                style: Ex.text(size: wide ? 11.5 : 10, color: fg.withValues(alpha: 0.8)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

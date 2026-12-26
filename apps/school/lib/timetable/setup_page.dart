// Make a timetable, step by step (Geek, Dec 26: "refer from the previous system ... we had to fill
// out some steps, use that as a base and improve on it"). The earlier app's wizard had day and slot
// setup, teacher rules, subject rules, remainder slots (lessons a week worked out from the free
// periods) and review. Here, on the school's own data:
//   1 Term and days      the term, the draft's name, the teaching days, keep the published lessons
//   2 Bell times         every class follows a bell schedule with lesson periods
//   3 Who teaches what   every class has its subjects with a teacher
//   4 Lessons a week     worked out from each class's lesson periods (an even split, the extra
//                        periods to demanding subjects first); numbers already set are kept;
//                        + and − per subject, copy to the other classes of the grade
//   5 Double lessons     per subject, where the bell times have two lessons in a row
//   6 Teachers away      whole days or periods a teacher cannot teach (kept on this device)
//   7 Review             what is ready and what is missing, then make it
// Every step shows what is set and what is missing, and any step can be opened from the list, so
// a school that has filled them goes straight to Review. Making it saves changed lessons a week
// (allocations.load), then generate_page.dart solves on this device, reviews and saves the draft.

import 'dart:convert';
import 'dart:math';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/grades_class.dart' show addSubject;
import '../screens/office_a_common.dart' show hm, narrow, PlusButton;
import '../screens/office_a_terms.dart';
import '../screens/office_b_common.dart' show Field, PickField, Toggle;
import '../screens/office_days.dart';
import '../session.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'generate_page.dart';
import 'solver.dart';

const _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

const _steps = ['Term and days', 'Bell times', 'Who teaches what', 'Lessons a week', 'Double lessons', 'Teachers away', 'Review'];

final _heavy = RegExp(r'math|science|physics|chemistry|biology', caseSensitive: false);

/// Opens the steps, unless there is nothing to make a timetable from yet.
Future<void> startGenerate(BuildContext context) async {
  final s = School.of(context);
  if (s.db.count('SELECT count(*) FROM streams WHERE closed IS NULL') == 0) return toast('Add a class first.', bad: true);
  go(context, const SetupPage());
}

// ---------- what the steps read ----------

class _Alloc {
  _Alloc(this.id, this.stream, this.subject, this.subjectName, this.position, this.teacher, this.teacherName, this.weekly, this.doubles);
  final String id;
  final String stream;
  final String subject;
  final String subjectName;
  final int position;
  final String teacher;
  final String teacherName;
  final int weekly;
  final int doubles;
  bool get heavy => _heavy.hasMatch(subjectName);
}

class _Class {
  _Class(this.id, this.name, this.grade, this.gradeName, this.schedule, this.scheduleName, this.periods);
  final String id;
  final String name;
  final String? grade;
  final String gradeName;
  final String? schedule;
  final String? scheduleName;

  /// Bell periods in order (lessons, breaks, lunch).
  final List<TtPeriod> periods;
  late final int lessonsADay = periods.where((p) => p.kind == 0).length;
  late final bool doubleRoom = [
    for (var i = 0; i + 1 < periods.length; i++)
      if (periods[i].kind == 0 && periods[i + 1].kind == 0) i,
  ].isNotEmpty;
  final allocs = <_Alloc>[];

  /// Curriculum subjects of the grade this class has no teacher for.
  final untaught = <String>[];
}

class _Data {
  _Data(this.terms, this.days, this.hasPublished, this.classes, this.schedules);
  final List<(String, String)> terms;
  final int days;
  final bool hasPublished;
  final List<_Class> classes;

  /// Bell schedules: id -> (name, lesson periods a day).
  final Map<String, (String, int)> schedules;
  late final List<int> weekdays = teachingWeekdays(days);
  late final Map<String, _Alloc> allocs = {
    for (final c in classes)
      for (final a in c.allocs) a.id: a,
  };
  late final Map<String, String> teachers = {for (final a in allocs.values) a.teacher: a.teacherName};
  int capacity(_Class c) => c.lessonsADay * weekdays.length;
}

_Data _read(Db db) {
  final schedules = <String, (String, int)>{};
  final periods = <String, List<TtPeriod>>{};
  for (final r in db.select('SELECT sc.id, sc.name FROM schedules sc ORDER BY sc.name')) {
    final id = hexOf(r['id']);
    final ps = [
      for (final p in db.select('SELECT id, kind, position, starts, ends FROM periods WHERE schedule = ? ORDER BY position, starts', [r['id']]))
        TtPeriod(hexOf(p['id']), kind: (p['kind'] as int?) ?? 0, position: (p['position'] as int?) ?? 0, starts: (p['starts'] as int?) ?? 0, ends: (p['ends'] as int?) ?? 0),
    ];
    periods[id] = ps;
    schedules[id] = ((r['name'] as String?) ?? 'Bell times', ps.where((p) => p.kind == 0).length);
  }
  final classes = <String, _Class>{};
  for (final r in db.select(
    'SELECT s.id, s.grade, s.schedule, g.name AS grade_name FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name',
  )) {
    final id = hexOf(r['id']);
    final sch = r['schedule'] == null ? null : hexOf(r['schedule']);
    classes[id] = _Class(
      id,
      streamName(db, id),
      r['grade'] == null ? null : hexOf(r['grade']),
      (r['grade_name'] as String?) ?? '',
      sch,
      sch == null ? null : schedules[sch]?.$1,
      sch == null ? const [] : (periods[sch] ?? const []),
    );
  }
  for (final r in db.select(
    'SELECT a.id, a.stream, a.subject, a.teacher, a.weekly, a.doubles, su.name AS subject_name, su.position, u.name AS teacher_name FROM allocations a '
    'JOIN streams s ON s.id = a.stream LEFT JOIN subjects su ON su.id = a.subject LEFT JOIN users u ON u.id = a.teacher WHERE s.closed IS NULL ORDER BY su.position, su.name',
  )) {
    final c = classes[hexOf(r['stream'])];
    if (c == null) continue;
    c.allocs.add(
      _Alloc(
        hexOf(r['id']),
        c.id,
        hexOf(r['subject']),
        (r['subject_name'] as String?) ?? 'Lesson',
        (r['position'] as int?) ?? 0,
        hexOf(r['teacher']),
        (r['teacher_name'] as String?) ?? 'A teacher',
        (r['weekly'] as int?) ?? 0,
        (r['doubles'] as int?) ?? 0,
      ),
    );
  }
  for (final c in classes.values) {
    if (c.grade == null) continue;
    final have = {for (final a in c.allocs) a.subject};
    for (final r in db.select('SELECT id, name FROM subjects WHERE grade = ? ORDER BY position, name', [bytesOf(c.grade!)])) {
      if (!have.contains(hexOf(r['id']))) c.untaught.add((r['name'] as String?) ?? 'A subject');
    }
  }
  return _Data(
    [
      for (final t in db.select('SELECT id, name FROM terms WHERE ends > ? ORDER BY starts', [DateTime.now().millisecondsSinceEpoch])) (hexOf(t['id']), t['name'] as String),
    ],
    readDays(db),
    db.count('SELECT count(*) FROM timetables WHERE status = 1') > 0,
    classes.values.toList(),
    schedules,
  );
}

/// The earlier app's "remainder slots", improved: the class's lesson periods a week shared among
/// the subjects not set yet (numbers already set are kept), evenly; the periods left over go one each
/// to demanding subjects first, then in curriculum order.
Map<String, int> suggestWeekly(int capacity, List<({String id, int set, bool heavy, int position})> subjects) {
  final open = [
    for (final x in subjects)
      if (x.set <= 0) x,
  ];
  if (open.isEmpty) return const {};
  final free = max(0, capacity - subjects.fold<int>(0, (n, x) => n + max(0, x.set)));
  final base = free ~/ open.length;
  var extra = free % open.length;
  final order = [...open]..sort((a, b) => a.heavy != b.heavy ? (a.heavy ? -1 : 1) : a.position.compareTo(b.position));
  final out = {for (final x in open) x.id: base};
  for (final x in order) {
    if (extra == 0) break;
    out[x.id] = out[x.id]! + 1;
    extra--;
  }
  return out;
}

// ---------- teachers away, kept on this device ----------

String _awayKey(SchoolCtx s) => 'ttaway:${s.id}';

Map<String, List<TtAway>> _loadAway(SchoolCtx s) {
  final raw = session.user.get(_awayKey(s));
  if (raw == null) return {};
  try {
    final m = (jsonDecode(raw) as Map).cast<String, dynamic>();
    return {
      for (final e in m.entries) e.key: [for (final w in (e.value as List)) TtAway(teacher: e.key, day: (w as List)[0] as int, from: w[1] as int, to: w[2] as int)],
    };
  } catch (_) {
    return {};
  }
}

void _saveAway(SchoolCtx s, Map<String, List<TtAway>> away) {
  final m = {
    for (final e in away.entries)
      if (e.value.isNotEmpty)
        e.key: [
          for (final w in e.value) [w.day, w.from, w.to],
        ],
  };
  session.user.put(_awayKey(s), m.isEmpty ? null : jsonEncode(m));
}

/// "Away Monday, Wednesday 08:00 and 08:40" or "Available every teaching day".
String awayWords(List<TtAway> away) {
  if (away.isEmpty) return 'Available every teaching day';
  final byDay = <int, List<TtAway>>{};
  for (final w in away) {
    (byDay[w.day] ??= []).add(w);
  }
  final days = byDay.keys.toList()..sort();
  return 'Away ${[for (final d in days) byDay[d]!.any((w) => w.from == 0 && w.to >= 1440) ? _dayNames[d - 1] : '${_dayNames[d - 1].substring(0, 3)} ${(byDay[d]!..sort((a, b) => a.from.compareTo(b.from))).map((w) => hm(w.from)).join(', ')}'].join(' · ')}';
}

// ---------- the page ----------

class SetupPage extends StatefulWidget {
  const SetupPage({super.key, this.start = 0});
  final int start;
  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  late int step = widget.start;
  String? term;
  String? name;
  bool keep = false;
  String? klass;

  /// Lessons a week and doubles changed here: allocation -> (weekly, doubles). Saved when the timetable is made.
  final edits = <String, (int, int)>{};
  Map<String, List<TtAway>>? away;

  SchoolCtx get s => School.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    away ??= _loadAway(School.of(context));
  }

  // ---------- lessons a week ----------

  /// What each allocation of a class will have: (weekly, doubles), with suggestions for those not set.
  Map<String, (int, int)> _loads(_Data d, _Class c) {
    final set = {for (final a in c.allocs) a.id: edits[a.id]?.$1 ?? a.weekly};
    final sug = suggestWeekly(d.capacity(c), [for (final a in c.allocs) (id: a.id, set: set[a.id]!, heavy: a.heavy, position: a.position)]);
    return {
      for (final a in c.allocs)
        a.id: () {
          final w = set[a.id]! > 0 ? set[a.id]! : (sug[a.id] ?? 0);
          final dd = edits[a.id]?.$2 ?? a.doubles;
          return (w, min(dd, w ~/ 2));
        }(),
    };
  }

  Map<String, (int, int)> _allLoads(_Data d) => {for (final c in d.classes) ..._loads(d, c)};

  /// Subjects whose number comes from the suggestion (not set by anyone yet).
  int _suggested(_Data d) => d.allocs.values.where((a) => a.weekly <= 0 && (edits[a.id]?.$1 ?? 0) <= 0).length;

  void _setWeekly(_Data d, _Class c, _Alloc a, int w) {
    final now = _loads(d, c)[a.id]!;
    // fixing the suggestion of the others: every number shown in this class becomes set
    for (final o in c.allocs) {
      final l = _loads(d, c)[o.id]!;
      edits[o.id] = (o.id == a.id ? w : l.$1, o.id == a.id ? min(now.$2, w ~/ 2) : l.$2);
    }
  }

  // ---------- steps: what is missing ----------

  List<String> _missing(_Data d, int i) {
    switch (i) {
      case 0:
        return [if (d.terms.isEmpty) 'No term to make it for: create the term in Academics.', if (d.days == 0) 'No teaching days.'];
      case 1:
        final none = d.classes.where((c) => c.lessonsADay == 0).toList();
        return [
          if (none.isNotEmpty)
            '${plural(none.length, 'class', 'classes')} with no bell times with lessons: ${none.take(3).map((c) => c.name).join(', ')}${none.length > 3 ? '…' : ''}.',
        ];
      case 2:
        final none = d.classes.where((c) => c.allocs.isEmpty).toList();
        return [
          if (none.isNotEmpty)
            '${plural(none.length, 'class', 'classes')} with no subject and teacher yet: ${none.take(3).map((c) => c.name).join(', ')}${none.length > 3 ? '…' : ''}.',
        ];
      case 3:
        final over = [
          for (final c in d.classes)
            if (_loads(d, c).values.fold<int>(0, (n, l) => n + l.$1) > d.capacity(c)) c.name,
        ];
        final zero = [
          for (final c in d.classes)
            for (final e in _loads(d, c).entries)
              if (e.value.$1 == 0) e.key,
        ];
        return [
          if (over.isNotEmpty) 'More lessons than periods in ${over.take(3).join(', ')}${over.length > 3 ? '…' : ''}.',
          if (zero.isNotEmpty) '${plural(zero.length, 'subject')} with no lessons a week.',
        ];
      case 5:
        final loads = _allLoads(d);
        final full = <String>[];
        for (final t in d.teachers.keys) {
          final need = d.allocs.values.where((a) => a.teacher == t).fold<int>(0, (n, a) => n + (loads[a.id]?.$1 ?? 0));
          if (need > _teacherRoom(d, t)) full.add(d.teachers[t]!);
        }
        return [if (full.isNotEmpty) 'More lessons than free periods for ${full.take(3).join(', ')}${full.length > 3 ? '…' : ''}.'];
      case 6:
        return [for (var k = 0; k < 6; k++) ..._missing(d, k)];
    }
    return const [];
  }

  /// Lesson periods a teacher can still teach in a week, after the times they are away.
  int _teacherRoom(_Data d, String t) {
    final ps = _teacherPeriods(d, t);
    final aw = away![t] ?? const <TtAway>[];
    var n = 0;
    for (final day in d.weekdays) {
      for (final p in ps) {
        if (!aw.any((w) => w.day == day && w.from < p.ends && p.starts < w.to)) n++;
      }
    }
    return n;
  }

  /// The lesson periods of the bell times most of a teacher's classes follow.
  List<TtPeriod> _teacherPeriods(_Data d, String t) {
    final counts = <String, int>{};
    for (final a in d.allocs.values.where((a) => a.teacher == t)) {
      final c = d.classes.firstWhere((c) => c.id == a.stream);
      if (c.schedule != null && c.lessonsADay > 0) counts[c.schedule!] = (counts[c.schedule!] ?? 0) + 1;
    }
    if (counts.isEmpty) return const [];
    final sch = counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return d.classes.firstWhere((c) => c.schedule == sch).periods.where((p) => p.kind == 0).toList();
  }

  // ---------- making it ----------

  Future<void> _make(_Data d) async {
    final t = term ?? d.terms.firstOrNull?.$1;
    if (t == null) return toast('Create the term first, in Academics.', bad: true);
    if (d.days == 0) return toast('Pick the teaching days first.', bad: true);
    if (d.allocs.isEmpty) return toast('Say who teaches what first.', bad: true);
    final termName = d.terms.firstWhere((x) => x.$1 == t).$2;
    final loads = _allLoads(d);
    // lessons a week the school does not have yet are saved, so the school checks the draft against them
    if (s.access.anywhere('allocations', 'load')) {
      var n = 0;
      for (final a in d.allocs.values) {
        final l = loads[a.id]!;
        if (l.$1 == a.weekly && l.$2 == a.doubles) continue;
        n++;
        s.sync.act(
          'allocations',
          'load',
          AllocationsLoad(id: bytesOf(a.id), weekly: Int64(l.$1), doubles: Int64(l.$2)),
          what: '${a.subjectName} in ${d.classes.firstWhere((c) => c.id == a.stream).name}: ${plural(l.$1, 'lesson')} a week',
          local: (x) => x.put('allocations', {'id': bytesOf(a.id), 'weekly': l.$1, 'doubles': l.$2}),
        );
      }
      if (n > 0) edits.clear();
    }
    String? keepFrom;
    if (keep) {
      final r = s.db.first('SELECT id FROM timetables WHERE status = 1 ORDER BY (term = ?) DESC, updated DESC LIMIT 1', [bytesOf(t)]);
      if (r != null) keepFrom = hexOf(r['id']);
    }
    await go(context, GeneratePage(term: t, termName: termName, name: name ?? '$termName timetable', keepFrom: keepFrom, loads: loads, away: [for (final l in away!.values) ...l]));
  }

  @override
  Widget build(BuildContext context) {
    return SchoolWatch(
      tables: const {'settings', 'terms', 'streams', 'grades', 'schedules', 'periods', 'timetables', 'allocations', 'subjects', 'users', 'teachers'},
      query: (db, s) => _read(db),
      builder: (context, d) {
        final wide = isWide(context);
        final missing = [for (var i = 0; i < _steps.length; i++) _missing(d, i)];
        final last = step == _steps.length - 1;
        final body = switch (step) {
          0 => _termStep(context, d),
          1 => _bellStep(context, d),
          2 => _teachStep(context, d),
          3 => _lessonStep(context, d),
          4 => _doubleStep(context, d),
          5 => _awayStep(context, d),
          _ => _reviewStep(context, d, missing),
        };
        final steps = Group(
          title: 'Steps',
          top: wide ? 0 : 22,
          children: [
            for (var i = 0; i < _steps.length; i++)
              Item(
                icon: i == step ? Icons.radio_button_checked : (missing[i].isEmpty ? Icons.check_circle_outline : Icons.warning_amber_rounded),
                tint: i == step ? Tint.ink : (missing[i].isEmpty ? Tint.teal : Tint.amber),
                title: '${i + 1}. ${_steps[i]}',
                meta: missing[i].isEmpty ? (i == 6 ? 'Ready to make' : 'Set') : missing[i].first,
                onTap: () => setState(() => step = i),
              ),
          ],
        );
        return PopScope(
          canPop: step == 0,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) setState(() => step--);
          },
          child: DrillPage(
            title: 'Make a timetable',
            subtitle: 'Step ${step + 1} of ${_steps.length} · ${_steps[step]}',
            action: last ? 'Make the timetable' : 'Next',
            onAction: last ? () => _make(d) : () => setState(() => step++),
            rail: wide ? narrow([steps]) : const [],
            children: [
              if (!wide) _StepDots(step: step, missing: missing, onTap: (i) => setState(() => step = i)),
              const SizedBox(height: 14),
              if (step < 6)
                missing[step].isEmpty
                    ? Note(_setWords(d, step), tint: Tint.teal, icon: Icons.check_circle_outline)
                    : Note(missing[step].join(' '), tint: Tint.amber, icon: Icons.warning_amber_rounded),
              ...body,
            ],
          ),
        );
      },
    );
  }

  String _setWords(_Data d, int i) => switch (i) {
    0 => 'Set: ${d.terms.where((t) => t.$1 == (term ?? d.terms.first.$1)).first.$2}, ${daysWords(d.days)}.',
    1 => 'Set: every class has bell times with lessons.',
    2 => 'Set: every class has its subjects and teachers.',
    3 =>
      _suggested(d) == 0 ? 'Set: every subject has its lessons a week.' : '${plural(_suggested(d), 'subject')} use a suggested number. They are saved when you make the timetable.',
    4 => 'Optional. Doubles go only where the bell times have two lessons in a row.',
    5 => 'Optional. Teachers are placed only at times they are in school.',
    _ => '',
  };

  // ---------- 1 term and days ----------

  List<Widget> _termStep(BuildContext context, _Data d) {
    final t = term ?? d.terms.firstOrNull?.$1;
    final termName = d.terms.where((x) => x.$1 == t).firstOrNull?.$2;
    final shown = name ?? (termName == null ? 'Timetable' : '$termName timetable');
    return [
      Group(
        title: 'Term',
        trailing: s.access.anywhere('terms', 'create') ? PlusButton(tooltip: 'Create a term', onPressed: () => createTerm(context)) : null,
        empty: 'No term ahead yet.',
        children: [
          for (final x in d.terms)
            Item(
              icon: x.$1 == t ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              tint: x.$1 == t ? Tint.teal : Tint.muted,
              title: x.$2,
              onTap: () => setState(() => term = x.$1),
            ),
        ],
      ),
      Group(
        title: 'The draft',
        children: [
          Item(
            icon: Icons.calendar_view_week_outlined,
            title: shown,
            meta: 'Name of the draft',
            trailing: IconButton(tooltip: 'Rename', icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _rename(context, shown)),
          ),
          teachingDaysItem(context, d.days),
          if (d.hasPublished)
            Item(
              icon: keep ? Icons.toggle_on_outlined : Icons.toggle_off_outlined,
              tint: keep ? Tint.teal : Tint.muted,
              title: 'Keep the published lessons where they are',
              meta: keep ? 'Only new lessons are placed' : 'Every lesson is placed afresh',
              onTap: () => setState(() => keep = !keep),
            ),
        ],
      ),
    ];
  }

  Future<void> _rename(BuildContext context, String now) async {
    await openForm(
      context,
      title: 'Name of the draft',
      submit: 'Save',
      fields: [FieldSpec('name', 'Name', required: true, value: now, max: 60)],
      onSubmit: (v) async => setState(() => name = v.text('name')),
    );
  }

  // ---------- 2 bell times ----------

  List<Widget> _bellStep(BuildContext context, _Data d) {
    final a = s.access;
    return [
      Group(
        title: 'Classes',
        children: [
          for (final c in d.classes)
            Item(
              icon: Icons.groups_outlined,
              tint: c.lessonsADay == 0 ? Tint.amber : Tint.ink,
              title: c.name,
              meta: c.schedule == null
                  ? 'No bell times'
                  : c.lessonsADay == 0
                  ? '${c.scheduleName} · no lesson periods yet'
                  : '${c.scheduleName} · ${plural(c.lessonsADay, 'lesson')} a day · ${d.capacity(c)} a week',
              onTap: a.anywhere('streams', 'schedule') ? () => editClass(context, c.id, c.schedule) : null,
            ),
        ],
      ),
      Group(
        title: 'Bell schedules',
        empty: 'No bell schedule yet.',
        trailing: a.anywhere('schedules', 'create') ? PlusButton(tooltip: 'Add a bell schedule', onPressed: () => addSchedule(context)) : null,
        children: [
          for (final e in d.schedules.entries)
            Item(
              icon: Icons.notifications_active_outlined,
              tint: e.value.$2 == 0 ? Tint.amber : Tint.ink,
              title: e.value.$1,
              meta: '${plural(e.value.$2, 'lesson')} a day · ${plural(d.classes.where((c) => c.schedule == e.key).length, 'class', 'classes')}',
              onTap: () => openSchedule(context, e.key),
            ),
        ],
      ),
    ];
  }

  // ---------- 3 who teaches what ----------

  List<Widget> _teachStep(BuildContext context, _Data d) {
    final can = s.access.anywhere('allocations', 'allocate');
    return [
      Group(
        title: 'Classes',
        children: [
          for (final c in d.classes)
            Item(
              icon: Icons.groups_outlined,
              tint: c.allocs.isEmpty ? Tint.amber : Tint.ink,
              title: c.name,
              meta: [
                c.allocs.isEmpty ? 'No subjects yet' : plural(c.allocs.length, 'subject'),
                if (c.untaught.isNotEmpty) '${c.untaught.length} of the curriculum not taught: ${c.untaught.take(2).join(', ')}${c.untaught.length > 2 ? '…' : ''}',
              ].join(' · '),
              trailing: can && c.grade != null && c.untaught.isNotEmpty
                  ? PlusButton(
                      tooltip: 'Add a subject',
                      onPressed: () => addSubject(context, stream: c.id, grade: c.grade!),
                    )
                  : null,
            ),
        ],
      ),
    ];
  }

  // ---------- 4 lessons a week, 5 doubles ----------

  _Class? _picked(_Data d) => d.classes.where((c) => c.id == klass).firstOrNull ?? d.classes.where((c) => c.allocs.isNotEmpty).firstOrNull ?? d.classes.firstOrNull;

  Widget _classPicker(BuildContext context, _Data d, _Class c, List<Widget> tools) {
    final picker = Field(
      label: 'Class',
      child: PickField(
        value: c.name,
        onTap: () async {
          final v = await pickOne<String>(
            context,
            title: 'Choose a class',
            options: [for (final x in d.classes) (x.id, x.name, x.allocs.isEmpty ? 'No subjects yet' : plural(x.allocs.length, 'subject'))],
          );
          if (v != null) setState(() => klass = v);
        },
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: picker),
          for (final t in tools) Padding(padding: const EdgeInsets.only(left: 6, bottom: 20), child: t),
        ],
      ),
    );
  }

  List<Widget> _lessonStep(BuildContext context, _Data d) {
    final c = _picked(d);
    if (c == null) return const [];
    final loads = _loads(d, c);
    final total = loads.values.fold<int>(0, (n, l) => n + l.$1);
    final cap = d.capacity(c);
    final same = d.classes.where((x) => x.id != c.id && x.grade == c.grade && x.allocs.isNotEmpty).toList();
    return [
      _classPicker(context, d, c, [
        Tip(
          icon: Icons.refresh,
          label: 'Share the periods evenly again',
          onPressed: c.allocs.isEmpty
              ? null
              : () => setState(() {
                  final sug = suggestWeekly(cap, [for (final a in c.allocs) (id: a.id, set: 0, heavy: a.heavy, position: a.position)]);
                  for (final a in c.allocs) {
                    final w = sug[a.id] ?? 0;
                    edits[a.id] = (w, min(loads[a.id]!.$2, w ~/ 2));
                  }
                }),
        ),
        Tip(
          icon: Icons.copy_outlined,
          label: 'Same for the other classes of ${c.gradeName}',
          onPressed: same.isEmpty
              ? null
              : () {
                  setState(() {
                    final bySubject = {for (final a in c.allocs) a.subject: loads[a.id]!};
                    for (final x in same) {
                      for (final a in x.allocs) {
                        final l = bySubject[a.subject];
                        if (l != null) edits[a.id] = l;
                      }
                    }
                  });
                  toast('Copied to ${plural(same.length, 'class', 'classes')}.');
                },
        ),
      ]),
      KeyFacts([KeyFact('Lesson periods a week', '$cap'), KeyFact('Lessons set', '$total', tone: total > cap ? Tone.bad : (total == cap ? Tone.ok : null))]),
      Group(
        title: 'Subjects',
        empty: 'No subjects yet: add them in step 3.',
        children: [
          for (final a in c.allocs)
            Item(
              icon: Icons.menu_book_outlined,
              title: a.subjectName,
              meta: [a.teacherName, if (a.weekly <= 0 && (edits[a.id]?.$1 ?? 0) <= 0) 'suggested'].join(' · '),
              trailing: _Count(value: loads[a.id]!.$1, max: 40, onChanged: (v) => setState(() => _setWeekly(d, c, a, v))),
            ),
        ],
      ),
    ];
  }

  List<Widget> _doubleStep(BuildContext context, _Data d) {
    final c = _picked(d);
    if (c == null) return const [];
    final loads = _loads(d, c);
    return [
      _classPicker(context, d, c, [
        Tip(
          icon: Icons.refresh,
          label: 'One double for Maths and sciences',
          onPressed: !c.doubleRoom
              ? null
              : () => setState(() {
                  for (final a in c.allocs) {
                    final l = loads[a.id]!;
                    edits[a.id] = (l.$1, a.heavy && l.$1 >= 4 ? 1 : 0);
                  }
                }),
        ),
      ]),
      if (!c.doubleRoom) Note('${c.name}’s bell times have no two lessons in a row without a break, so it has no double lessons.', tint: Tint.muted),
      Group(
        title: 'Double lessons a week',
        empty: 'No subjects yet: add them in step 3.',
        children: [
          for (final a in c.allocs)
            Item(
              icon: Icons.menu_book_outlined,
              title: a.subjectName,
              meta: '${plural(loads[a.id]!.$1, 'lesson')} a week${loads[a.id]!.$2 > 0 ? ', ${loads[a.id]!.$2 * 2} of them in doubles' : ''}',
              trailing: _Count(
                value: loads[a.id]!.$2,
                max: c.doubleRoom ? loads[a.id]!.$1 ~/ 2 : 0,
                onChanged: (v) => setState(() {
                  for (final o in c.allocs) {
                    final l = loads[o.id]!;
                    edits[o.id] = (l.$1, o.id == a.id ? v : l.$2);
                  }
                }),
              ),
            ),
        ],
      ),
    ];
  }

  // ---------- 6 teachers away ----------

  List<Widget> _awayStep(BuildContext context, _Data d) {
    final loads = _allLoads(d);
    final ids = d.teachers.keys.toList()..sort((a, b) => d.teachers[a]!.compareTo(d.teachers[b]!));
    return [
      Group(
        title: 'Teachers',
        empty: 'No teacher has a class yet.',
        children: [
          for (final t in ids)
            () {
              final need = d.allocs.values.where((a) => a.teacher == t).fold<int>(0, (n, a) => n + (loads[a.id]?.$1 ?? 0));
              final room = _teacherRoom(d, t);
              return Item(
                icon: (away![t] ?? const []).isEmpty ? Icons.person_outline : Icons.event_busy_outlined,
                tint: need > room ? Tint.amber : Tint.ink,
                title: d.teachers[t]!,
                meta: '${plural(need, 'lesson')} a week · ${plural(room, 'period')} free · ${awayWords(away![t] ?? const [])}',
                onTap: () => _editAway(context, d, t),
              );
            }(),
        ],
      ),
    ];
  }

  Future<void> _editAway(BuildContext context, _Data d, String t) async {
    final ps = _teacherPeriods(d, t);
    final pick = [...?away![t]];
    bool whole(int day) => pick.any((w) => w.day == day && w.from == 0 && w.to >= 1440);
    bool at(int day, TtPeriod p) => pick.any((w) => w.day == day && w.from == p.starts && w.to == p.ends);
    await openSheet<void>(
      context,
      title: '${d.teachers[t]} away',
      action: 'Save',
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No lesson of theirs is placed at these times. Kept on this device for the next timetable.', style: Ex.text(size: 14, color: kMuted)),
            for (final day in d.weekdays) ...[
              const SizedBox(height: 16),
              Text(_dayNames[day - 1], style: Ex.text(size: 14, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Toggle(
                    'All day',
                    on: whole(day),
                    onTap: () => set(() {
                      final on = whole(day);
                      pick.removeWhere((w) => w.day == day);
                      if (!on) pick.add(TtAway(teacher: t, day: day));
                    }),
                  ),
                  if (!whole(day))
                    for (final p in ps)
                      Toggle(
                        hm(p.starts),
                        on: at(day, p),
                        onTap: () => set(() {
                          if (at(day, p)) {
                            pick.removeWhere((w) => w.day == day && w.from == p.starts && w.to == p.ends);
                          } else {
                            pick.add(TtAway(teacher: t, day: day, from: p.starts, to: p.ends));
                          }
                        }),
                      ),
                ],
              ),
            ],
          ],
        ),
      ),
      onAction: (c) async {
        setState(() => away![t] = pick);
        _saveAway(s, away!);
      },
    );
  }

  // ---------- 7 review ----------

  List<Widget> _reviewStep(BuildContext context, _Data d, List<List<String>> missing) {
    final loads = _allLoads(d);
    final lessons = loads.values.fold<int>(0, (n, l) => n + l.$1);
    final ready = d.classes.where((c) => c.lessonsADay > 0 && c.allocs.isNotEmpty).length;
    final doubles = loads.values.fold<int>(0, (n, l) => n + l.$2);
    final aways = away!.values.where((l) => l.isNotEmpty).length;
    final problems = [
      for (var i = 0; i < 6; i++)
        for (final m in missing[i]) (i, m),
    ];
    final t = term ?? d.terms.firstOrNull?.$1;
    return [
      KeyFacts([
        KeyFact('Classes ready', '$ready of ${d.classes.length}', tone: ready < d.classes.length ? Tone.wait : Tone.ok),
        KeyFact('Lessons to place', '$lessons'),
        KeyFact('Double lessons', '$doubles'),
        KeyFact('Teachers away', '$aways'),
      ]),
      const SizedBox(height: 14),
      problems.isEmpty
          ? const Note(
              'Everything is set. Eduxal places every lesson on this device: no teacher in two places, one lesson per class at a time, subjects spread over the week. You see it before anything is saved.',
              tint: Tint.teal,
              icon: Icons.check_circle_outline,
            )
          : Note(
              'You can still make it: classes with no bell times or subjects are left out, and lessons that find no place are listed so you can place them by hand.',
              tint: Tint.amber,
              icon: Icons.warning_amber_rounded,
            ),
      if (problems.isNotEmpty)
        Group(
          title: 'Missing',
          children: [
            for (final (i, m) in problems)
              Item(icon: Icons.warning_amber_rounded, tint: Tint.amber, title: m, meta: 'Step ${i + 1}: ${_steps[i]}', onTap: () => setState(() => step = i)),
          ],
        ),
      Group(
        title: 'The draft',
        children: [
          Item(
            icon: Icons.calendar_view_week_outlined,
            title: name ?? '${d.terms.where((x) => x.$1 == t).firstOrNull?.$2 ?? 'New'} timetable',
            meta: '${daysWords(d.days)}${keep ? ' · keeps the published lessons' : ''}',
            onTap: () => setState(() => step = 0),
          ),
          if (_suggested(d) > 0 && s.access.anywhere('allocations', 'load'))
            Item(
              icon: Icons.menu_book_outlined,
              title: '${plural(_suggested(d), 'subject')} get their suggested lessons a week',
              meta: 'Saved when you make the timetable',
              onTap: () => setState(() => step = 3),
            ),
        ],
      ),
    ];
  }
}

/// − n + : a small number with icon buttons.
class _Count extends StatelessWidget {
  const _Count({required this.value, required this.max, required this.onChanged});
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(tooltip: 'One less', icon: const Icon(Icons.remove_circle_outline, size: 22), onPressed: value > 0 ? () => onChanged(value - 1) : null),
      SizedBox(
        width: 26,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: Ex.text(size: 16, weight: FontWeight.w700),
        ),
      ),
      IconButton(tooltip: 'One more', icon: const Icon(Icons.add_circle_outline, size: 22), onPressed: value < max ? () => onChanged(value + 1) : null),
    ],
  );
}

/// Phones: the steps as numbered dots under the title; done ones ticked, missing ones amber.
class _StepDots extends StatelessWidget {
  const _StepDots({required this.step, required this.missing, required this.onTap});
  final int step;
  final List<List<String>> missing;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0) Expanded(child: Container(height: 2, color: kLine)),
          Tooltip(
            message: _steps[i],
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => onTap(i),
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == step ? Ex.ink : (missing[i].isEmpty ? Tint.teal.bg : Tint.amber.bg),
                  border: Border.all(color: i == step ? Ex.ink : (missing[i].isEmpty ? Tint.teal.fg : Tint.amber.fg), width: 1.2),
                ),
                child: i != step && missing[i].isEmpty && i < 6
                    ? Icon(Icons.check, size: 16, color: Tint.teal.fg)
                    : Text(
                        '${i + 1}',
                        style: Ex.text(size: 13, weight: FontWeight.w700, color: i == step ? Ex.white : (missing[i].isEmpty ? Tint.teal.fg : Tint.amber.fg)),
                      ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

// Terms and timetable: create and edit a term, timetable drafts (new, publish; generating one
// automatically is in lib/timetable/generate_page.dart), one timetable (a week grid on desktop, one
// day at a time on phones), classes (add, rename, bell times) and one bell schedule with its periods.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../timetable/setup_page.dart' show startGenerate;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'office_a_common.dart';
import 'office_b_common.dart' show Toggle;
import 'office_terms.dart';

const _day = 86400000;

/// The term after the latest one: (year, number), and suggested dates.
({int year, int number, int starts, int ends}) nextTermNumbers(Db db) {
  final last = db.first('SELECT year, number, ends FROM terms ORDER BY starts DESC LIMIT 1');
  final now = DateTime.now();
  if (last == null) {
    final st = DateTime(now.year, now.month, now.day).add(const Duration(days: 14));
    return (year: now.year, number: 1, starts: st.millisecondsSinceEpoch, ends: st.add(const Duration(days: 88)).millisecondsSinceEpoch);
  }
  final n = (last['number'] as int?) ?? 1;
  final y = (last['year'] as int?) ?? now.year;
  // three weeks' break, starting on a Monday; thirteen weeks long, ending on a Friday
  var st = DateTime.fromMillisecondsSinceEpoch(((last['ends'] as int?) ?? now.millisecondsSinceEpoch) + 21 * _day);
  st = DateTime(st.year, st.month, st.day).add(Duration(days: (8 - st.weekday) % 7));
  return (year: n >= 3 ? y + 1 : y, number: n >= 3 ? 1 : n + 1, starts: st.millisecondsSinceEpoch, ends: st.add(const Duration(days: 88)).millisecondsSinceEpoch);
}

Future<void> createTerm(BuildContext context, [SchoolCtx? ctx]) async {
  final s = ctx ?? School.of(context);
  final n = nextTermNumbers(s.db);
  var name = '';
  final ok = await openForm(
    context,
    title: 'Create Term ${n.number}',
    intro: 'Dates can be edited until the term is used by fees or a timetable.',
    submit: 'Create',
    fields: [
      FieldSpec('name', 'Name', required: true, value: 'Term ${n.number} ${n.year}', max: 40),
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: n.starts),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: n.ends),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!, ends = v.ms('ends')! + _day - 1;
      if (ends <= starts) throw ApiError(0, 'bad_args', 'The term must end after it starts.');
      name = v.text('name')!;
      final id = newId();
      s.sync.act(
        'terms',
        'create',
        TermsCreate(id: id, year: Int64(n.year), number: Int64(n.number), name: name, starts: Int64(starts), ends: Int64(ends)),
        what: 'Create $name',
        local: (l) =>
            l.put('terms', {'id': id, 'year': n.year, 'number': n.number, 'name': name, 'starts': starts, 'ends': ends, 'created': DateTime.now().millisecondsSinceEpoch}),
      );
    },
  );
  if (ok) done('$name created.', offline: !s.sync.online);
}

Future<void> editTerm(BuildContext context, Map<String, Object?> t) async {
  final s = School.of(context);
  final id = t['id'] as List<int>;
  await openForm(
    context,
    title: 'Edit ${t['name']}',
    intro: 'Dates can be changed until the term is used by fees or a timetable.',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, value: t['name'] as String, max: 40),
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: t['starts'] as int?),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: t['ends'] as int?),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!;
      var ends = v.ms('ends')!;
      if (ends != t['ends']) ends += _day - 1;
      if (ends <= starts) throw ApiError(0, 'bad_args', 'The term must end after it starts.');
      s.sync.act(
        'terms',
        'edit',
        TermsEdit(id: id, name: v.text('name'), starts: Int64(starts), ends: Int64(ends)),
        what: 'Edit ${t['name']}',
        local: (l) => l.put('terms', {'id': id, 'name': v.text('name'), 'starts': starts, 'ends': ends}),
      );
      done('${v.text('name')} saved.', offline: !s.sync.online);
    },
  );
}

/// An empty draft for a term, to fill by hand.
Future<void> newDraft(BuildContext context) async {
  final s = School.of(context);
  final terms = [
    for (final t in s.db.select('SELECT id, name FROM terms WHERE ends > ? ORDER BY starts', [DateTime.now().millisecondsSinceEpoch])) (hexOf(t['id']), t['name'] as String),
  ];
  if (terms.isEmpty) return toast('Create the term first.', bad: true);
  var name = '';
  final ok = await openForm(
    context,
    title: 'New timetable draft',
    intro: 'Teachers and guardians see it only after you publish it. The published timetable stays until then.',
    submit: 'Create',
    fields: [
      FieldSpec('term', 'Term', type: FieldType.select, required: true, options: terms, value: terms.first.$1),
      FieldSpec('name', 'Name', required: true, value: '${terms.first.$2} (draft)', max: 60),
    ],
    onSubmit: (v) async {
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      name = v.text('name')!;
      s.sync.act(
        'timetables',
        'create',
        TimetablesCreate(id: id, term: bytesOf(v.text('term')!), name: name),
        what: 'Start the timetable draft $name',
        local: (l) => l.put('timetables', {'id': id, 'term': bytesOf(v.text('term')!), 'name': name, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now}),
      );
    },
  );
  if (ok) done('Draft $name started.', offline: !s.sync.online);
}

Future<void> publishTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Publish $name?',
    body: 'Teachers and guardians see it at once, on every device. The timetable published now for the same term is archived.',
    yes: 'Publish',
  );
  if (!ok) return;
  final term = s.db.value('SELECT term FROM timetables WHERE id = ?', [bytesOf(id)]);
  s.sync.act(
    'timetables',
    'publish',
    TimetablesPublish(id: bytesOf(id)),
    what: 'Publish the timetable $name',
    local: (l) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final o in s.db.select('SELECT id FROM timetables WHERE term = ? AND status = 1 AND id != ?', [term, bytesOf(id)])) {
        l.put('timetables', {'id': o['id'], 'status': 2, 'updated': now});
      }
      l.put('timetables', {'id': bytesOf(id), 'status': 1, 'updated': now});
    },
  );
  done('$name published.', offline: !s.sync.online);
}

Future<void> renameTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  await openForm(
    context,
    title: 'Rename $name',
    submit: 'Save',
    fields: [FieldSpec('name', 'Name', required: true, value: name, max: 60)],
    onSubmit: (v) async {
      s.sync.act(
        'timetables',
        'edit',
        TimetablesEdit(id: bytesOf(id), name: v.text('name')),
        what: 'Rename the timetable draft $name',
        local: (l) => l.put('timetables', {'id': bytesOf(id), 'name': v.text('name'), 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
      done('Draft renamed.', offline: !s.sync.online);
    },
  );
}

/// Deletes a draft with its lessons. Returns true when deleted.
Future<bool> deleteTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Delete $name?',
    body: 'The draft and every lesson placed in it are deleted. The published timetable stays.',
    yes: 'Delete',
    danger: true,
  );
  if (!ok) return false;
  s.sync.act(
    'timetables',
    'delete',
    TimetablesDelete(id: bytesOf(id)),
    what: 'Delete the timetable draft $name',
    local: (l) {
      for (final r in s.db.select('SELECT id FROM slots WHERE timetable = ?', [bytesOf(id)])) {
        l.remove('slots', {'id': r['id']});
      }
      l.remove('timetables', {'id': bytesOf(id)});
    },
  );
  done('$name deleted.', offline: !s.sync.online);
  return true;
}

/// Takes the published timetable down: teachers and guardians no longer see it.
Future<void> archiveTimetable(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Archive $name?',
    body: 'Teachers and guardians no longer see it. Publish a draft to give them a timetable again.',
    yes: 'Archive',
    danger: true,
  );
  if (!ok) return;
  s.sync.act(
    'timetables',
    'archive',
    TimetablesArchive(id: bytesOf(id)),
    what: 'Archive the timetable $name',
    local: (l) => l.put('timetables', {'id': bytesOf(id), 'status': 2, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name archived.', offline: !s.sync.online);
}

/// Deletes a bell schedule no class follows, with its periods. Returns true when deleted.
Future<bool> deleteSchedule(BuildContext context, String id, String name) async {
  final s = School.of(context);
  final used = s.db.count('SELECT count(*) FROM streams WHERE schedule = ?', [bytesOf(id)]);
  if (used > 0) {
    toast('${plural(used, 'class', 'classes')} follow $name. Give them other bell times first.', bad: true);
    return false;
  }
  final shorts = s.db.count('SELECT count(*) FROM schedules WHERE base = ?', [bytesOf(id)]);
  if (shorts > 0) {
    toast('$name has ${plural(shorts, 'short-day version')}. Delete ${shorts == 1 ? 'it' : 'them'} first.', bad: true);
    return false;
  }
  final ok = await confirm(context, title: 'Delete $name?', body: 'The bell schedule and its periods are deleted.', yes: 'Delete', danger: true);
  if (!ok) return false;
  s.sync.act(
    'schedules',
    'delete',
    SchedulesDelete(id: bytesOf(id)),
    what: 'Delete the bell schedule $name',
    local: (l) {
      for (final r in s.db.select('SELECT id FROM periods WHERE schedule = ?', [bytesOf(id)])) {
        l.remove('periods', {'id': r['id']});
      }
      l.remove('schedules', {'id': bytesOf(id)});
    },
  );
  done('$name deleted.', offline: !s.sync.online);
  return true;
}

/// Makes a draft automatically on this device (solver in lib/timetable), then reviews and saves it.
Future<void> generateTimetable(BuildContext context) => startGenerate(context);

// ---------- classes ----------

Future<void> addClass(BuildContext context) async {
  final s = School.of(context);
  final grades = [for (final g in s.db.select('SELECT id, name FROM grades ORDER BY position')) (hexOf(g['id']), g['name'] as String)];
  final bells = [for (final b in s.db.select('SELECT id, name FROM schedules WHERE base IS NULL ORDER BY name')) (hexOf(b['id']), b['name'] as String)];
  var name = '';
  final ok = await openForm(
    context,
    title: 'Add a class',
    submit: 'Add',
    fields: [
      FieldSpec('grade', 'Grade', type: FieldType.select, required: true, options: grades),
      const FieldSpec('name', 'Name', required: true, placeholder: 'Blue, Red, A …', max: 30),
      FieldSpec('schedule', 'Bell times', type: FieldType.select, options: bells, value: bells.isEmpty ? null : bells.first.$1),
    ],
    onSubmit: (v) async {
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = DateTime.now().year;
      name = v.text('name')!;
      final sch = v.text('schedule');
      s.sync.act(
        'streams',
        'create',
        StreamsCreate(id: id, grade: bytesOf(v.text('grade')!), name: name, year: Int64(year), schedule: sch == null ? null : bytesOf(sch)),
        what: 'Add the class $name',
        local: (l) => l.put('streams', {
          'id': id,
          'grade': bytesOf(v.text('grade')!),
          'name': name,
          'year': year,
          'schedule': sch == null ? null : bytesOf(sch),
          'created': now,
          'updated': now,
        }),
      );
    },
  );
  if (ok) done('Class $name added.', offline: !s.sync.online);
}

Future<void> editClass(BuildContext context, String id, String? schedule) async {
  final s = School.of(context);
  final a = s.access;
  final label = streamName(s.db, id);
  final what = await pickOne<String>(
    context,
    title: label,
    options: [
      if (a.anywhere('streams', 'rename')) ('rename', 'Rename', null),
      if (a.anywhere('streams', 'schedule')) ('bells', 'Change bell times', 'Which bell schedule this class follows'),
    ],
  );
  if (what == null || !context.mounted) return;
  if (what == 'rename') {
    await openForm(
      context,
      title: 'Rename $label',
      submit: 'Save',
      fields: [
        FieldSpec('name', 'Name', required: true, value: (s.db.value('SELECT name FROM streams WHERE id = ?', [bytesOf(id)]) as String?) ?? '', max: 30),
      ],
      onSubmit: (v) async {
        s.sync.act(
          'streams',
          'rename',
          StreamsRename(id: bytesOf(id), name: v.text('name')),
          what: 'Rename $label',
          local: (l) => l.put('streams', {'id': bytesOf(id), 'name': v.text('name')}),
        );
        done('Class renamed.', offline: !s.sync.online);
      },
    );
    return;
  }
  final pick = await pickOne<String>(
    context,
    title: 'Bell times for $label',
    options: [
      for (final b in s.db.select('SELECT id, name FROM schedules WHERE base IS NULL ORDER BY name'))
        if (hexOf(b['id']) != schedule) (hexOf(b['id']), b['name'] as String, null),
    ],
  );
  if (pick == null) return;
  s.sync.act(
    'streams',
    'schedule',
    StreamsSchedule(id: bytesOf(id), schedule: bytesOf(pick)),
    what: 'Change the bell times of $label',
    local: (l) => l.put('streams', {'id': bytesOf(id), 'schedule': bytesOf(pick)}),
  );
  done('$label follows new bell times.', offline: !s.sync.online);
}

// ---------- bell schedules ----------

Future<void> addSchedule(BuildContext context) async {
  final s = School.of(context);
  String? made;
  await openForm(
    context,
    title: 'New bell schedule',
    intro: 'Then add its periods: lessons, breaks and lunch.',
    submit: 'Create',
    fields: const [FieldSpec('name', 'Name', required: true, placeholder: 'Upper primary', max: 40)],
    onSubmit: (v) async {
      final id = newId();
      s.sync.act(
        'schedules',
        'create',
        SchedulesCreate(id: id, name: v.text('name')),
        what: 'Create the bell schedule ${v.text('name')}',
        local: (l) => l.put('schedules', {'id': id, 'name': v.text('name'), 'created': DateTime.now().millisecondsSinceEpoch}),
      );
      made = hexOf(id);
    },
  );
  if (made != null && context.mounted) {
    done('Bell schedule created.', offline: !s.sync.online);
    openSchedule(context, made!);
  }
}

void openSchedule(BuildContext context, String id) => go(context, SchedulePage(id: id));

/// The row of the full bell times `schedule` a lesson shows in: its own period, or on a short day
/// the full schedule's period in the same place (position). Hex id.
String rowPeriod(Db db, Object? period, Object? schedule) {
  final p = db.first('SELECT schedule, position FROM periods WHERE id = ?', [period]);
  if (p == null || schedule == null || sameId(p['schedule'], schedule)) return hexOf(period);
  final row = db.value('SELECT id FROM periods WHERE schedule = ? AND position = ?', [schedule, p['position']]);
  return row == null ? hexOf(period) : hexOf(row);
}

/// Picks weekdays (a bitmask, Monday = 1); null when cancelled or none picked.
Future<int?> pickDays(BuildContext context, {required String title, String? intro, int initial = 0, int? only}) async {
  var pick = initial;
  int? out;
  final allowed = only ?? schoolDays;
  await openSheet<void>(
    context,
    title: title,
    action: 'Save',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (intro != null) ...[Text(intro, style: Ex.text(size: 14, color: kMuted)), const SizedBox(height: 14)],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var d = 1; d <= 7; d++)
                if (teachesOn(d, allowed)) Toggle(dayNames[d - 1].substring(0, 3), on: teachesOn(d, pick), onTap: () => set(() => pick ^= 1 << (d - 1))),
            ],
          ),
        ],
      ),
    ),
    onAction: (c) async {
      if (pick == 0) {
        toast('Pick at least one day.', bad: true);
        return null;
      }
      out = pick;
      return null;
    },
  );
  return out;
}

/// A short-day version of bell schedule `base` (like a short Friday): it stands in on the days
/// picked, starting as a copy of the full periods so only the changes need making.
Future<void> addShortDay(BuildContext context, String base) async {
  final s = School.of(context);
  final b = s.db.first('SELECT name FROM schedules WHERE id = ?', [bytesOf(base)]);
  if (b == null) return;
  final taken = s.db.select('SELECT days FROM schedules WHERE base = ?', [bytesOf(base)]).fold<int>(0, (m, r) => m | ((r['days'] as int?) ?? 0));
  final free = schoolDays & ~taken;
  if (free == 0) return toast('Every teaching day already has its own version of ${b['name']}.', bad: true);
  final days = await pickDays(context, title: 'Short days', intro: 'On these days classes on ${b['name']} follow the short bell times.', only: free);
  if (days == null || !context.mounted) return;
  final id = newId();
  final name = '${b['name']} · ${daysWords(days)}';
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'schedules',
    'create',
    SchedulesCreate(id: id, name: name, base: bytesOf(base), days: Int64(days)),
    what: 'Add short bell times $name',
    local: (l) => l.put('schedules', {'id': id, 'name': name, 'base': bytesOf(base), 'days': days, 'created': now}),
  );
  for (final p in s.db.select('SELECT * FROM periods WHERE schedule = ? ORDER BY position', [bytesOf(base)])) {
    final pid = newId();
    s.sync.act(
      'periods',
      'create',
      PeriodsCreate(
        id: pid,
        schedule: id,
        name: p['name'] as String,
        starts: Int64(p['starts'] as int),
        ends: Int64(p['ends'] as int),
        kind: Int64((p['kind'] as int?) ?? 0),
        position: Int64((p['position'] as int?) ?? 0),
      ),
      what: 'Copy the period ${p['name']} to $name',
      local: (l) => l.put('periods', {...p, 'id': pid, 'schedule': id}),
    );
  }
  done('Short bell times added. Remove or change the periods that differ.', offline: !s.sync.online);
  if (context.mounted) openSchedule(context, hexOf(id));
}

/// Changes the days a short-day version stands in on.
Future<void> editShortDays(BuildContext context, String id) async {
  final s = School.of(context);
  final v = s.db.first('SELECT name, base, days FROM schedules WHERE id = ?', [bytesOf(id)]);
  if (v == null || v['base'] == null) return;
  final others = s.db.select('SELECT days FROM schedules WHERE base = ? AND id != ?', [v['base'], bytesOf(id)]).fold<int>(0, (m, r) => m | ((r['days'] as int?) ?? 0));
  final days = await pickDays(context, title: 'Short days', initial: (v['days'] as int?) ?? 0, only: schoolDays & ~others);
  if (days == null || days == v['days']) return;
  s.sync.act(
    'schedules',
    'days',
    SchedulesDays(id: bytesOf(id), days: Int64(days)),
    what: 'Short bell times ${v['name']} on ${daysWords(days)}',
    local: (l) => l.put('schedules', {'id': bytesOf(id), 'days': days}),
  );
  done('Now on ${daysWords(days)}.', offline: !s.sync.online);
}

const periodKinds = {0: 'Lesson', 1: 'Break', 2: 'Lunch', 3: 'Other'};

int? _minutes(String? t) {
  final m = RegExp(r'^(\d{1,2})[:.](\d{2})$').firstMatch((t ?? '').trim());
  if (m == null) return null;
  final h = int.parse(m.group(1)!), mi = int.parse(m.group(2)!);
  return h < 24 && mi < 60 ? h * 60 + mi : null;
}

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final sid = bytesOf(id);
    return SchoolWatch(
      tables: termTables,
      query: (db, s) => (
        sc: db.first('SELECT sc.*, b.name AS base_name FROM schedules sc LEFT JOIN schedules b ON b.id = sc.base WHERE sc.id = ?', [sid]),
        shorts: db.select('SELECT id, name, days FROM schedules WHERE base = ? ORDER BY name', [sid]),
        periods: db.select('SELECT * FROM periods WHERE schedule = ? ORDER BY starts, position', [sid]),
        classes: [
          for (final r in db.select('SELECT id FROM streams WHERE schedule = ? AND closed IS NULL', [sid])) streamName(db, hexOf(r['id'])),
        ],
        waiting: waitingIds(db, 'periods'),
      ),
      builder: (context, d) {
        final sc = d.sc;
        if (sc == null)
          return const DrillPage(
            title: 'Bell schedule',
            children: [Note('This bell schedule was deleted.', tint: Tint.muted)],
          );
        final a = s.access;
        final wide = isWide(context);
        final canAdd = a.anywhere('periods', 'create');
        final variant = sc['base'] != null;
        final used = variant
            ? Group(
                title: 'Stands in for',
                top: wide ? 0 : 22,
                children: [
                  Item(
                    icon: Icons.notifications_active_outlined,
                    title: (sc['base_name'] as String?) ?? 'Full bell times',
                    meta: 'On ${daysWords((sc['days'] as int?) ?? 0)}',
                    onTap: () => openSchedule(context, hexOf(sc['base'])),
                  ),
                ],
              )
            : Group(
                title: 'Classes on these bell times',
                top: wide ? 0 : 22,
                empty: 'No class follows it yet. Pick it from a class under Timetable.',
                children: [for (final c in d.classes) Item(icon: Icons.groups_outlined, title: c)],
              );
        final shorts = variant
            ? null
            : Group(
                title: 'Short days',
                top: 22,
                empty: 'Same bell times every day.',
                trailing: a.anywhere('schedules', 'create') ? PlusButton(tooltip: 'Add short bell times for some days', onPressed: () => addShortDay(context, id), make: const Make('bells')) : null,
                children: [
                  for (final v in d.shorts)
                    Item(
                      icon: LucideIcons.clock3,
                      title: v['name'] as String,
                      meta: 'On ${daysWords((v['days'] as int?) ?? 0)}',
                      onTap: () => openSchedule(context, hexOf(v['id'])),
                    ),
                ],
              );
        return DrillPage(
          title: sc['name'] as String,
          subtitle: '${plural(d.periods.where((p) => p['kind'] == 0).length, 'lesson')} a day${variant ? ' · on ${daysWords((sc['days'] as int?) ?? 0)}' : ''}',
          action: canAdd ? 'Add' : null,
          make: const Make('bells'),
          onAction: () => _period(context, null, d.periods.isEmpty ? null : d.periods.last),
          actions: [
            if (a.anywhere('schedules', 'edit')) IconButton(tooltip: 'Rename', icon: const Icon(Icons.edit_outlined), onPressed: () => _rename(context, sc['name'] as String)),
            if (variant && a.anywhere('schedules', 'days')) IconButton(tooltip: 'Days', icon: const Icon(LucideIcons.calendarDays), onPressed: () => editShortDays(context, id)),
            if (a.anywhere('schedules', 'delete'))
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await deleteSchedule(context, id, sc['name'] as String) && context.mounted) Navigator.of(context).maybePop();
                },
              ),
          ],
          rail: wide ? narrow([used, ?shorts]) : const [],
          children: [
            Group(
              title: 'Periods',
              top: 18,
              empty: 'No periods yet. Add the first lesson.',
              children: [
                for (final p in d.periods)
                  Item(
                    icon: switch (p['kind']) {
                      1 => Icons.free_breakfast_outlined,
                      2 => Icons.restaurant_outlined,
                      3 => Icons.event_note_outlined,
                      _ => Icons.menu_book_outlined,
                    },
                    tint: p['kind'] == 0 ? Tint.ink : Tint.muted,
                    title: p['name'] as String,
                    waiting: d.waiting.contains(hexOf(p['id'])),
                    meta: '${hm(p['starts'] as int?)} to ${hm(p['ends'] as int?)} · ${periodKinds[p['kind']] ?? 'Lesson'}',
                    onTap: a.anywhere('periods', 'edit') || a.anywhere('periods', 'delete') ? () => _period(context, p, null) : null,
                  ),
              ],
            ),
            if (!wide) used,
            if (!wide && shorts != null) shorts,
          ],
        );
      },
    );
  }

  Future<void> _rename(BuildContext context, String name) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Rename $name',
      submit: 'Save',
      fields: [FieldSpec('name', 'Name', required: true, value: name, max: 40)],
      onSubmit: (v) async {
        s.sync.act(
          'schedules',
          'edit',
          SchedulesEdit(id: bytesOf(id), name: v.text('name')),
          what: 'Rename the bell schedule $name',
          local: (l) => l.put('schedules', {'id': bytesOf(id), 'name': v.text('name')}),
        );
        done('Bell schedule renamed.', offline: !s.sync.online);
      },
    );
  }

  /// Adds a period (after `last`) or edits `p`; editing also offers delete.
  Future<void> _period(BuildContext context, Map<String, Object?>? p, Map<String, Object?>? last) async {
    final s = School.of(context);
    final a = s.access;
    if (p != null && a.anywhere('periods', 'delete')) {
      final what = await pickOne<String>(
        context,
        title: p['name'] as String,
        options: [if (a.anywhere('periods', 'edit')) ('edit', 'Change name or times', null), ('delete', 'Delete this period', 'Lessons in it leave the timetable drafts')],
      );
      if (what == null || !context.mounted) return;
      if (what == 'delete') {
        final ok = await confirm(
          context,
          title: 'Delete ${p['name']}?',
          body: 'Draft timetables lose the lessons placed in it. Published timetables keep theirs until the next one.',
          yes: 'Delete',
          danger: true,
        );
        if (!ok) return;
        s.sync.act(
          'periods',
          'delete',
          PeriodsDelete(id: p['id'] as List<int>),
          what: 'Delete the period ${p['name']}',
          local: (l) => l.remove('periods', {'id': p['id']}),
        );
        done('${p['name']} deleted.', offline: !s.sync.online);
        return;
      }
    }
    if (!context.mounted) return;
    final start = p?['starts'] as int? ?? (last?['ends'] as int?) ?? 480;
    final end = p?['ends'] as int? ?? start + 40;
    final lessons = s.db.count('SELECT count(*) FROM periods WHERE schedule = ? AND kind = 0', [bytesOf(id)]);
    await openForm(
      context,
      title: p == null ? 'Add a period' : 'Edit ${p['name']}',
      submit: 'Save',
      fields: [
        FieldSpec('name', 'Name', required: true, value: p?['name'] as String? ?? 'Period ${lessons + 1}', max: 30),
        FieldSpec('kind', 'Kind', type: FieldType.select, required: true, value: '${p?['kind'] ?? 0}', options: [for (final e in periodKinds.entries) ('${e.key}', e.value)]),
        FieldSpec('starts', 'Starts', required: true, value: hm(start), hint: 'Like 08:00'),
        FieldSpec('ends', 'Ends', required: true, value: hm(end), hint: 'Like 08:40'),
      ],
      onSubmit: (v) async {
        final st = _minutes(v.text('starts')), en = _minutes(v.text('ends'));
        if (st == null || en == null) throw ApiError(0, 'bad_args', 'Write times like 08:40.');
        if (en <= st) throw ApiError(0, 'bad_args', 'The period must end after it starts.');
        final kind = int.parse(v.text('kind') ?? '0');
        if (p == null) {
          final pid = newId();
          // positions start at 1 (the school's timetable rules name lessons by position 1..30)
          final pos = ((s.db.value('SELECT max(position) FROM periods WHERE schedule = ?', [bytesOf(id)]) as int?) ?? 0) + 1;
          s.sync.act(
            'periods',
            'create',
            PeriodsCreate(id: pid, schedule: bytesOf(id), name: v.text('name'), starts: Int64(st), ends: Int64(en), kind: Int64(kind), position: Int64(pos)),
            what: 'Add the period ${v.text('name')}',
            local: (l) => l.put('periods', {'id': pid, 'schedule': bytesOf(id), 'name': v.text('name'), 'starts': st, 'ends': en, 'kind': kind, 'position': pos}),
          );
        } else {
          s.sync.act(
            'periods',
            'edit',
            PeriodsEdit(id: p['id'] as List<int>, name: v.text('name'), starts: Int64(st), ends: Int64(en), kind: Int64(kind)),
            what: 'Change the period ${p['name']}',
            local: (l) => l.put('periods', {'id': p['id'], 'name': v.text('name'), 'starts': st, 'ends': en, 'kind': kind}),
          );
        }
        done('${v.text('name')} saved.', offline: !s.sync.online);
      },
    );
  }
}

// ---------- one timetable ----------

void openTimetable(BuildContext context, String id) => go(context, TimetablePage(id: id));

String _short(int weekday) => dayNames[weekday - 1].substring(0, 3);

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key, required this.id});
  final String id;
  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  String? _stream;
  // the weekday shown on phones (1 = Monday), today when the school teaches today
  int _day = nextSchoolDay(DateTime.now()).weekday;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final tid = bytesOf(widget.id);
    return SchoolWatch(
      tables: termTables,
      query: (db, s) {
        final streams = [
          for (final r in db.select('SELECT s.id, s.schedule FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL ORDER BY g.position, s.name'))
            (hexOf(r['id']), streamName(db, hexOf(r['id'])), r['schedule'] == null ? null : hexOf(r['schedule'])),
        ];
        final stream = _stream ?? (streams.isEmpty ? null : streams.first.$1);
        final sched = streams.where((x) => x.$1 == stream).firstOrNull?.$3;
        return (
          tt: db.first('SELECT t.*, te.name AS term_name FROM timetables t LEFT JOIN terms te ON te.id = t.term WHERE t.id = ?', [tid]),
          streams: streams,
          stream: stream,
          periods: sched == null ? const <Map<String, Object?>>[] : db.select('SELECT * FROM periods WHERE schedule = ? ORDER BY starts', [bytesOf(sched)]),
          slots: stream == null
              ? const <Map<String, Object?>>[]
              : db.select(
                  'SELECT sl.day, sl.period, sl.span, sl.room, su.name AS subject, u.name AS teacher FROM slots sl JOIN allocations a ON a.id = sl.allocation '
                  'LEFT JOIN subjects su ON su.id = a.subject LEFT JOIN users u ON u.id = a.teacher WHERE sl.timetable = ? AND a.stream = ?',
                  [tid, bytesOf(stream)],
                ),
        );
      },
      builder: (context, d) {
        final tt = d.tt;
        if (tt == null)
          return const DrillPage(
            title: 'Timetable',
            children: [Note('This timetable was deleted.', tint: Tint.muted)],
          );
        final wide = isWide(context);
        final draft = tt['status'] == 0;
        final canPublish = draft && s.access.anywhere('timetables', 'publish');
        final full = d.periods.isEmpty ? null : d.periods.first['schedule'];
        final at = <String, Map<String, Object?>>{for (final sl in d.slots) '${sl['day']}:${rowPeriod(s.db, sl['period'], full)}': sl};
        // a double lesson also fills the next period
        for (final sl in d.slots) {
          final row = rowPeriod(s.db, sl['period'], full);
          final i = d.periods.indexWhere((p) => hexOf(p['id']) == row);
          if (((sl['span'] as int?) ?? 1) > 1 && i >= 0 && i + 1 < d.periods.length) at['${sl['day']}:${hexOf(d.periods[i + 1]['id'])}'] ??= sl;
        }
        String who(Map<String, Object?> sl, {bool first = false}) {
          final t = (sl['teacher'] as String?) ?? '';
          return [if (t.isNotEmpty) first ? t.split(' ').first : t, if (sl['room'] != null) sl['room']].join(' · ');
        }

        final chips = d.streams.isEmpty
            ? const SizedBox.shrink()
            : Segments<String?>(items: [for (final st in d.streams) (st.$1, st.$2)], value: d.stream, onChanged: (v) => setState(() => _stream = v), expand: false);
        Widget lessonCell(Map<String, Object?>? sl) => sl == null
            ? Text('—', style: Ex.text(size: 13, color: Ex.faint))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sl['subject'] as String? ?? 'Lesson',
                    style: Ex.text(size: 13, weight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    who(sl, first: true),
                    style: Ex.text(size: 12, color: kMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              );
        final Widget body;
        if (d.periods.isEmpty) {
          body = const Note('This class has no bell times yet. Pick a bell schedule for it under Timetable.', tint: Tint.amber);
        } else if (wide) {
          body = CardList([
            Table(
              columnWidths: const {0: FixedColumnWidth(130)},
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: const TableBorder(
                horizontalInside: BorderSide(color: kLine),
                verticalInside: BorderSide(color: kLine),
              ),
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFFFAF9F5)),
                  children: [
                    for (final h in ['', for (final w in teachingWeekdays()) _short(w)])
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          h.toUpperCase(),
                          style: Ex.text(size: 11.5, weight: FontWeight.w700, color: kMuted),
                        ),
                      ),
                  ],
                ),
                for (final p in d.periods)
                  TableRow(
                    decoration: BoxDecoration(color: p['kind'] == 0 ? null : const Color(0xFFF6F4EE)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p['name'] as String, style: Ex.text(size: 13, weight: FontWeight.w600)),
                            Text('${hm(p['starts'] as int?)}–${hm(p['ends'] as int?)}', style: Ex.text(size: 12, color: kMuted)),
                          ],
                        ),
                      ),
                      for (final dd in teachingWeekdays())
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: p['kind'] == 0 ? lessonCell(at['$dd:${hexOf(p['id'])}']) : Text(periodKinds[p['kind']] ?? '', style: Ex.text(size: 12.5, color: kMuted)),
                        ),
                    ],
                  ),
              ],
            ),
          ]);
        } else {
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Segments<int>(items: [for (final w in teachingWeekdays()) (w, _short(w))], value: _day, onChanged: (v) => setState(() => _day = v)),
              Group(
                title: dayNames[_day - 1],
                top: 12,
                children: [
                  for (final p in d.periods)
                    p['kind'] == 0
                        ? Item(
                            icon: Icons.menu_book_outlined,
                            title: (at['$_day:${hexOf(p['id'])}']?['subject'] as String?) ?? 'Free',
                            tint: at['$_day:${hexOf(p['id'])}'] == null ? Tint.muted : Tint.ink,
                            meta: '${hm(p['starts'] as int?)}–${hm(p['ends'] as int?)}${at['$_day:${hexOf(p['id'])}'] == null ? '' : ' · ${who(at['$_day:${hexOf(p['id'])}']!)}'}',
                          )
                        : Item(icon: Icons.free_breakfast_outlined, tint: Tint.muted, title: p['name'] as String, meta: '${hm(p['starts'] as int?)}–${hm(p['ends'] as int?)}'),
                ],
              ),
            ],
          );
        }
        return DrillPage(
          title: tt['name'] as String,
          subtitle: '${timetableStatus[tt['status']]} · ${tt['term_name'] ?? 'no term'}',
          action: canPublish ? 'Publish' : null,
          onAction: () => publishTimetable(context, widget.id, tt['name'] as String),
          actions: [
            if (draft && s.access.anywhere('timetables', 'edit'))
              IconButton(tooltip: 'Rename', icon: const Icon(Icons.edit_outlined), onPressed: () => renameTimetable(context, widget.id, tt['name'] as String)),
            if (draft && s.access.anywhere('timetables', 'delete'))
              IconButton(
                tooltip: 'Delete draft',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await deleteTimetable(context, widget.id, tt['name'] as String) && context.mounted) Navigator.of(context).maybePop();
                },
              ),
            if (tt['status'] == 1 && s.access.anywhere('timetables', 'archive'))
              IconButton(tooltip: 'Archive', icon: const Icon(Icons.archive_outlined), onPressed: () => archiveTimetable(context, widget.id, tt['name'] as String)),
          ],
          children: [
            if (draft) ...[
              const SizedBox(height: 8),
              const Note('Draft: only people who can publish timetables see it. Teachers and guardians keep the published one until you publish this.', tint: Tint.amber),
            ],
            const SizedBox(height: 16),
            chips,
            const SizedBox(height: 16),
            if (d.slots.isEmpty && d.periods.isNotEmpty) ...[const Note('No lessons placed for this class yet.', tint: Tint.muted), const SizedBox(height: 12)],
            body,
          ],
        );
      },
    );
  }
}

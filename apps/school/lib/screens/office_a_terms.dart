// Terms and timetable: create and edit a term, timetable drafts (new, publish; generating one
// automatically is in lib/timetable/generate_page.dart), one timetable (a week grid on desktop, one
// day at a time on phones) and classes (add, rename). Bell times are made in the first step of making a timetable.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../timetable/bell_store.dart' show bellsForNewClass, scheduleOfLessons;
import '../timetable/setup_page.dart' show startGenerate;
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'office_a_common.dart';
import 'office_terms.dart';
import '../ui/swatches.dart';
import 'records_kit.dart' show pickAction;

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
  deleteTimetableNow(s, id, name);
  done('$name deleted.', offline: !s.sync.online);
  return true;
}

/// Deletes a draft with its lessons, without asking (the page asked, or several were chosen).
void deleteTimetableNow(SchoolCtx s, String id, String name) => s.sync.act(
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

/// Archives the published timetable, without asking.
void archiveTimetableNow(SchoolCtx s, String id, String name) => s.sync.act(
  'timetables',
  'archive',
  TimetablesArchive(id: bytesOf(id)),
  what: 'Archive the timetable $name',
  local: (l) => l.put('timetables', {'id': bytesOf(id), 'status': 2, 'updated': DateTime.now().millisecondsSinceEpoch}),
);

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
  archiveTimetableNow(s, id, name);
  done('$name archived.', offline: !s.sync.online);
}

/// Makes a draft automatically on this device (solver in lib/timetable), then reviews and saves it.
Future<void> generateTimetable(BuildContext context) => startGenerate(context);

// ---------- classes ----------

Future<void> addClass(BuildContext context) async {
  final s = School.of(context);
  final grades = [for (final g in s.db.select('SELECT id, name FROM grades ORDER BY position')) (hexOf(g['id']), g['name'] as String)];
  var name = '';
  final ok = await openForm(
    context,
    title: 'Add a class',
    submit: 'Add',
    fields: [
      FieldSpec('grade', 'Grade', type: FieldType.select, required: true, options: grades),
      const FieldSpec('name', 'Name', required: true, placeholder: 'Blue, Red, A …', max: 30),
    ],
    onSubmit: (v) async {
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = DateTime.now().year;
      name = v.text('name')!;
      // a new class takes the bell times of its grade, or of the first grade that has some
      final sch = bellsForNewClass(s.db, v.text('grade')!);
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

/// Renames a class. (Its bell times are set in the first step of making a timetable.)
Future<void> editClass(BuildContext context, String id) async {
  final s = School.of(context);
  final label = streamName(s.db, id);
  final mayRename = s.access.anywhere('streams', 'rename');
  final mayColour = s.access.anywhere('streams', 'colour');
  if (mayColour) {
    var what = 'rename';
    if (mayRename) {
      final pick = await pickAction(context, title: label, actions: const [('rename', 'Rename'), ('colour', 'Change colour')]);
      if (pick == null || !context.mounted) return;
      what = pick;
    } else {
      what = 'colour';
    }
    if (what == 'colour') {
      final all = Colours.of(s.db).stream;
      final v = await pickColour(context, value: all[id], taken: {for (final e in all.entries) if (e.key != id) e.value}, title: 'Colour of $label');
      if (v == null) return;
      s.sync.act(
        'streams',
        'colour',
        StreamsColour(id: bytesOf(id), colour: Int64(v)),
        what: 'Change the colour of $label',
        local: (l) => l.put('streams', {'id': bytesOf(id), 'colour': v}),
      );
      done('Colour saved.', offline: !s.sync.online);
      return;
    }
  }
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
}

// ---------- bell times ----------
// Made and changed in the first step of making a timetable (lib/timetable/bell_step.dart).

/// The row of the full bell times `schedule` a lesson shows in: its own period, or on a short day
/// the full schedule's period in the same place (position). Hex id.
String rowPeriod(Db db, Object? period, Object? schedule) {
  final p = db.first('SELECT schedule, position FROM periods WHERE id = ?', [period]);
  if (p == null || schedule == null || sameId(p['schedule'], schedule)) return hexOf(period);
  final row = db.value('SELECT id FROM periods WHERE schedule = ? AND position = ?', [schedule, p['position']]);
  return row == null ? hexOf(period) : hexOf(row);
}

const periodKinds = {0: 'Lesson', 1: 'Break', 2: 'Lunch', 3: 'Other'};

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
        final slots = stream == null
            ? const <Map<String, Object?>>[]
            : db.select(
                'SELECT sl.day, sl.period, sl.span, sl.room, su.name AS subject, u.name AS teacher FROM slots sl JOIN allocations a ON a.id = sl.allocation '
                'LEFT JOIN subjects su ON su.id = a.subject LEFT JOIN users u ON u.id = a.teacher WHERE sl.timetable = ? AND a.stream = ?',
                [tid, bytesOf(stream)],
              );
        // the grid is the bell times the lessons themselves sit in: a class whose bell times changed since still has
        // its lessons in the old ones until the next timetable is made
        final full = scheduleOfLessons(db, [for (final sl in slots) sl['period']]) ?? sched;
        return (
          tt: db.first('SELECT t.*, te.name AS term_name FROM timetables t LEFT JOIN terms te ON te.id = t.term WHERE t.id = ?', [tid]),
          streams: streams,
          stream: stream,
          periods: full == null ? const <Map<String, Object?>>[] : db.select('SELECT * FROM periods WHERE schedule = ? ORDER BY starts', [bytesOf(full)]),
          slots: slots,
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
          body = const Note('This class has no bell times yet. Set them in the first step of making a timetable.', tint: Tint.amber);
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

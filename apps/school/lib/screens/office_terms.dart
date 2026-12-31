// Timetable (More > School): teaching days and bell times (one row that opens the first step of making a
// timetable), timetables (drafts to publish, the published one to view, a new empty draft, or one made
// automatically on this device), and on the side the classes. One timetable and the term dialogs are in
// office_a_terms.dart; the bell times are made in lib/timetable/bell_step.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'academics.dart' show scopedTerm;
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_terms.dart';
import 'class_teacher.dart';
import 'office_days.dart';
import 'school_timetable.dart' show TimetablePage;
import '../timetable/bell_store.dart';
import '../timetable/limits.dart';
import '../timetable/setup_page.dart' show SetupPage;
import '../ui/swatches.dart';
import 'grades_class.dart' show closeStreamNow;

const termTables = {'settings', 'terms', 'streams', 'schedules', 'periods', 'timetables', 'slots', 'placements', 'grades', 'changes'};

const timetableStatus = {0: 'Draft', 1: 'Published', 2: 'Archived'};

/// "5 Jan 2027 to 3 Apr 2027 · now, week 2"
String termWhen(Map<String, Object?> t) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final starts = (t['starts'] as int?) ?? 0, ends = (t['ends'] as int?) ?? 0;
  final range = '${date(starts)} to ${date(ends)}';
  if (starts <= now && now <= ends) return '$range · now, week ${(now - starts) ~/ (7 * 86400000) + 1}';
  if (starts > now) return '$range · starts in ${plural(((starts - now) / 86400000).ceil(), 'day')}';
  return '$range · ended';
}

class TermsArea extends StatelessWidget {
  const TermsArea({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final term = scopedTerm(context)?.id;
    return SchoolWatch(
      tables: {...termTables, 'relations', 'roles', 'users', 'teachers', 'staff', 'allocations'},
      query: (db, s) => (
        days: readDays(db),
        terms: db.select('SELECT * FROM terms ORDER BY starts DESC'),
        tts: db.select(
          'SELECT t.*, te.name AS term_name, (SELECT coalesce(sum(coalesce(sl.span, 1)), 0) FROM slots sl WHERE sl.timetable = t.id) AS n FROM timetables t LEFT JOIN terms te ON te.id = t.term '
          'WHERE t.status != 2 AND (? IS NULL OR t.term = ?) ORDER BY t.status, t.updated DESC',
          [term, term],
        ),
        streams: db.select(
          'SELECT s.id, s.schedule, sc.name AS bells, (SELECT count(*) FROM placements p WHERE p.stream = s.id AND p."left" IS NULL) AS n FROM streams s '
          'LEFT JOIN grades g ON g.id = s.grade LEFT JOIN schedules sc ON sc.id = s.schedule WHERE s.closed IS NULL ORDER BY g.position, s.name',
        ),
        bells: bellSummary(readBells(db), readDays(db)),
        waitTerms: waitingIds(db, 'terms'),
        waitTts: waitingIds(db, 'timetables'),
        waitStreams: waitingIds(db, 'streams'),
        waitBells: waitingIds(db, 'schedules').isNotEmpty || waitingIds(db, 'periods').isNotEmpty,
      ),
      builder: (context, d) {
        final wide = isWide(context);
        // terms themselves are created and changed in Academics
        final terms = Group(
          title: 'School week',
          children: [
            teachingDaysItem(context, d.days),
            Item(
              icon: Icons.notifications_active_outlined,
              title: 'Bell times',
              meta: d.bells,
              waiting: d.waitBells,
              chevron: true,
              onTap: () => go(context, const SetupPage()),
            ),
          ],
        );
        final tts = ManagedList<Map<String, Object?>>(
          id: 'timetables',
          what: 'timetables',
          specs: [
            const FilterSpec('state', 'State', [('0', 'Draft'), ('1', 'Published')]),
            FilterSpec('term', 'Term', [for (final n in {for (final t in d.tts) '${t['term_name'] ?? 'No term'}'}) (n, n)]),
          ],
          rowsFor: (f) => [
            for (final t in d.tts)
              if ((f['state'] == null || '${t['status']}' == f['state']) && (f['term'] == null || '${t['term_name'] ?? 'No term'}' == f['term'])) t,
          ],
          keyOf: (t) => hexOf(t['id']),
          actions: [
            if (a.anywhere('timetables', 'archive'))
              BulkAction<Map<String, Object?>>(
                icon: Icons.archive_outlined,
                label: 'Archive',
                danger: true,
                done: 'archived',
                reason: (t) => t['status'] == 1 ? null : 'only a published timetable is archived',
                ask: BulkAsk(title: 'Archive these timetables?', yes: 'Archive', names: (t) => t['name'] as String),
                run: (t) async {
                  archiveTimetableNow(s, hexOf(t['id']), t['name'] as String);
                  return null;
                },
              ),
            if (a.anywhere('timetables', 'delete'))
              BulkAction<Map<String, Object?>>(
                icon: Icons.delete_outline,
                label: 'Delete',
                danger: true,
                done: 'deleted',
                reason: (t) => t['status'] == 0 ? null : 'only a draft is deleted',
                ask: BulkAsk(title: 'Delete these drafts?', yes: 'Delete', names: (t) => t['name'] as String),
                run: (t) async {
                  deleteTimetableNow(s, hexOf(t['id']), t['name'] as String);
                  return null;
                },
              ),
          ],
          empty: Group(
            title: 'Timetables',
            trailing: a.anywhere('timetables', 'create') ? PlusButton(tooltip: 'Start an empty draft', onPressed: () => newDraft(context), make: const Make('timetable')) : null,
            empty: 'No timetable yet.',
            children: [
              if (a.anywhere('timetables', 'generate'))
                Item(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Make a timetable',
                  meta: 'Step by step: days and bell times, lessons a week, doubles, times and rules',
                  onTap: () => generateTimetable(context),
                  trailing: Tip(icon: Icons.arrow_forward, label: 'Make a timetable', primary: true, onPressed: () => generateTimetable(context)),
                ),
            ],
          ),
          builder: (context, rows, sel) => Group(
            title: 'Timetables',
            trailing: a.anywhere('timetables', 'create') ? PlusButton(tooltip: 'Start an empty draft', onPressed: () => newDraft(context), make: const Make('timetable')) : null,
            empty: 'No timetable yet.',
            children: [
              for (final t in rows)
                SelectableItem(
                  id: hexOf(t['id']),
                  item: Item(
                    icon: Icons.calendar_view_week_outlined,
                    tint: t['status'] == 1 ? Tint.teal : Tint.amber,
                    title: t['name'] as String,
                    tag: timetableStatus[t['status']],
                    tagTint: t['status'] == 1 ? Tint.teal : Tint.amber,
                    waiting: d.waitTts.contains(hexOf(t['id'])),
                    meta: '${t['term_name'] ?? 'No term'} · ${plural(t['n'] as int, 'lesson')} a week · ${t['status'] == 1 ? 'published' : 'changed'} ${ago(t['updated'] as int?)}',
                    onTap: () => openTimetable(context, hexOf(t['id'])),
                    trailing: _ttTools(context, t),
                  ),
                ),
              if (a.anywhere('timetables', 'generate'))
                Item(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Make a timetable',
                  meta: 'Step by step: days and bell times, lessons a week, doubles, times and rules',
                  onTap: () => generateTimetable(context),
                  trailing: Tip(icon: Icons.arrow_forward, label: 'Make a timetable', primary: true, onPressed: () => generateTimetable(context)),
                ),
            ],
          ),
        );
        final classes = ManagedList<Map<String, Object?>>(
          id: 'classes-list',
          what: 'classes',
          specs: [
            FilterSpec('bells', 'Bell times', [for (final b in {for (final c in d.streams) '${c['bells'] ?? 'none'}'}) (b, b == 'none' ? 'No bell times' : b)]),
            const FilterSpec('size', 'Students', [('empty', 'Nobody in it'), ('some', 'With students')]),
          ],
          rowsFor: (f) => [
            for (final c in d.streams)
              if ((f['bells'] == null || '${c['bells'] ?? 'none'}' == f['bells']) && (f['size'] == null || (f['size'] == 'empty') == ((c['n'] as int) == 0))) c,
          ],
          keyOf: (c) => hexOf(c['id']),
          actions: [
            if (a.anywhere('streams', 'close'))
              BulkAction<Map<String, Object?>>(
                icon: LucideIcons.trash2,
                label: 'Delete',
                danger: true,
                done: 'deleted',
                // a class with students asks for its name typed, one class at a time (its own page)
                reason: (c) => (c['n'] as int) > 0 ? 'has ${plural(c['n'] as int, 'student')}: move them first' : null,
                ask: BulkAsk(title: 'Delete these classes?', yes: 'Delete', names: (c) => streamName(s.db, hexOf(c['id']))),
                run: (c) async {
                  closeStreamNow(s, hexOf(c['id']), streamName(s.db, hexOf(c['id'])));
                  return null;
                },
              ),
          ],
          builder: (context, rows, sel) {
            final colours = Colours.of(s.db).stream;
            final mayTeacher = mayGiveClassTeacher(s);
            return Group(
            title: 'Classes',
            top: wide ? 0 : 22,
            empty: 'No classes yet.',
            trailing: a.anywhere('streams', 'create') ? PlusButton(tooltip: 'Add a class', onPressed: () => addClass(context), make: const Make('streams')) : null,
            children: [
              for (final c in rows)
                SelectableItem(id: hexOf(c['id']), item: Item(
                  icon: Icons.groups_outlined,
                  leading: SwatchDot(colours[hexOf(c['id'])], size: 26),
                  title: streamName(s.db, hexOf(c['id'])),
                  waiting: d.waitStreams.contains(hexOf(c['id'])),
                  meta: '${classTeacherWords(classTeachersOf(s.db, hexOf(c['id'])))} · ${plural(c['n'] as int, 'student')} · ${c['bells'] ?? 'no bell times'}',
                  trailing: mayTeacher
                      ? Tip(
                          icon: Icons.person_outline,
                          label: 'Class teacher',
                          hint: 'Class teacher of ${streamName(s.db, hexOf(c['id']))}',
                          onPressed: () => classTeachersOf(s.db, hexOf(c['id'])).isEmpty ? chooseClassTeacher(context, hexOf(c['id'])) : editClassTeacher(context, hexOf(c['id'])),
                        )
                      : null,
                  onTap: a.anywhere('streams', 'rename') || a.anywhere('streams', 'colour') ? () => editClass(context, hexOf(c['id'])) : null,
                )),
            ],
          );
          },
          empty: Group(
            title: 'Classes',
            top: wide ? 0 : 22,
            empty: 'No classes yet.',
            trailing: a.anywhere('streams', 'create') ? PlusButton(tooltip: 'Add a class', onPressed: () => addClass(context), make: const Make('streams')) : null,
            children: const [],
          ),
        );
        final current = d.terms.where((t) => termWhen(t).contains('now')).firstOrNull;
        return NoChrome(child: SectionPage(
          rail: wide ? narrow([classes]) : const [],
          children: [
            AreaHead('Timetable', quiet: true, subtitle: current == null ? null : '${current['name']} · ${termWhen(current).split(' · ').last}'),
            terms,
            tts,
            if (!wide) classes,
          ],
        ));
      },
    );
  }
}

/// Icon buttons on a timetable row: publish and delete a draft, archive the published one.
Widget? _ttTools(BuildContext context, Map<String, Object?> t) {
  final a = School.of(context).access;
  final id = hexOf(t['id']), name = t['name'] as String;
  final tools = [
    if (t['status'] == 0 && a.anywhere('timetables', 'publish'))
      Tip(icon: Icons.send_outlined, label: 'Publish', primary: true, onPressed: () => publishTimetable(context, id, name)),
    if (t['status'] == 0 && a.anywhere('timetables', 'delete'))
      Tip(icon: Icons.delete_outline, label: 'Delete draft', danger: true, onPressed: () => deleteTimetable(context, id, name)),
    if (t['status'] == 1 && a.anywhere('timetables', 'archive')) Tip(icon: Icons.archive_outlined, label: 'Archive', onPressed: () => archiveTimetable(context, id, name)),
  ];
  if (tools.isEmpty) return null;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < tools.length; i++) ...[if (i > 0) const SizedBox(width: 6), tools[i]],
    ],
  );
}

/// "Term 2 2027": the term after the latest one.
String nextTermName(Db db) {
  final n = nextTermNumbers(db);
  return 'Term ${n.number} ${n.year}';
}

AreaSummary termsSummary(SchoolCtx s) {
  final streams = s.db.count('SELECT count(*) FROM streams WHERE closed IS NULL');
  final drafts = s.access.anywhere('timetables', 'publish') ? s.db.count('SELECT count(*) FROM timetables WHERE status = 0') : 0;
  final published = s.db.count('SELECT count(*) FROM timetables WHERE status = 1') > 0;
  return AreaSummary('${published ? 'Timetable published' : 'No timetable yet'} · ${plural(streams, 'class', 'classes')}', drafts);
}

/// START screens for this area: term, bells (the first step: days and bell times), tt (a timetable), generate (the steps to make one;
/// generate-lessons, -away, -review open a step), short-day (the first step with a short Friday) and generate-short (the rules step with
/// it and daily limits).
void devTerms(BuildContext c, SchoolCtx s, String key) {
  switch (key) {
    case 'term':
      createTerm(c, s);
    case 'bells':
      devGo(c, s, const SetupPage());
    case 'tt':
      final r = s.db.first('SELECT id FROM timetables ORDER BY status DESC LIMIT 1');
      if (r != null) devGo(c, s, TimetablePage(id: hexOf(r['id'])));
    case 'generate':
      devGo(c, s, const SetupPage());
    case 'generate-lessons':
      devGo(c, s, const SetupPage(start: 2));
    case 'generate-away':
      devGo(c, s, const SetupPage(start: 4));
    case 'generate-review':
      devGo(c, s, const SetupPage(start: 5));
    case 'short-day' || 'generate-short':
      // a short Friday for screenshots: the main bell times without the afternoon after lunch
      final b = s.db.first('SELECT id, name FROM schedules WHERE base IS NULL ORDER BY name LIMIT 1');
      if (b == null) return;
      var v = s.db.first('SELECT id FROM schedules WHERE base = ?', [b['id']]);
      if (v == null) {
        final id = newId();
        s.db.execute('INSERT INTO schedules (id, name, base, days, created) VALUES (?, ?, ?, 16, 0)', [id, '${b['name']} · Friday', b['id']]);
        for (final p in s.db.select('SELECT * FROM periods WHERE schedule = ? AND kind != 2 AND starts < 760 ORDER BY position', [b['id']])) {
          s.db.execute('INSERT INTO periods (id, schedule, name, starts, ends, kind, position) VALUES (?, ?, ?, ?, ?, ?, ?)', [
            newId(),
            id,
            p['name'],
            p['starts'],
            p['ends'],
            p['kind'],
            p['position'],
          ]);
        }
        s.db.execute('INSERT INTO settings (id, days, load, lessons, updated) VALUES (?, 31, 6, 8, 0) ON CONFLICT(id) DO UPDATE SET load = 6, lessons = 8', [bytesOf(s.id)]);
        s.db.touch({'schedules', 'periods', 'settings'});
        v = {'id': id};
      }
      devGo(c, s, key == 'short-day' ? const SetupPage() : const SetupPage(start: 4));
    case 'generate-rules':
      // sample rules for screenshots: a teacher away on Friday, PE never first, Maths better in the morning
      final store = limitsOf(s);
      if (store.all().isEmpty) {
        final t = s.db.first('SELECT teacher FROM allocations LIMIT 1');
        final pe = s.db.first("SELECT a.subject FROM allocations a JOIN subjects su ON su.id = a.subject ORDER BY su.position DESC LIMIT 1");
        final m = s.db.first("SELECT a.subject FROM allocations a JOIN subjects su ON su.id = a.subject ORDER BY su.position LIMIT 1");
        if (t != null) store.add(Limit(id: hexOf(newId()), teacher: hexOf(t['teacher']), days: Limit.daysOf([5])));
        if (pe != null) store.add(Limit(id: hexOf(newId()), subject: hexOf(pe['subject']), days: Limit.daysOf([1, 2, 3, 4, 5]), periods: Limit.periodsOf([1])));
        if (m != null)
          store.add(Limit(id: hexOf(newId()), subject: hexOf(m['subject']), mode: 1, days: Limit.daysOf([1, 2, 3, 4, 5]), periods: Limit.periodsOf([1, 2, 4, 5]), strong: false));
      }
      devGo(c, s, const SetupPage(start: 4));
    case 'generate-clash':
      // a conflict for screenshots: a teacher may teach only on Mondays
      final store = limitsOf(s);
      if (store.all().isEmpty) {
        final t = s.db.first('SELECT teacher FROM allocations LIMIT 1');
        if (t != null) store.add(Limit(id: hexOf(newId()), teacher: hexOf(t['teacher']), mode: 1, days: Limit.daysOf([1])));
      }
      devGo(c, s, const SetupPage(start: 5));
  }
}

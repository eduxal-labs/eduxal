// Timetable (More > School): teaching days, timetables
// (drafts to publish, the published one to view, a new empty draft, or one made automatically on
// this device), and on the side the classes with their bell times and the bell schedules
// with their periods. Bell schedules, one timetable and the term dialogs are in office_a_terms.dart.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/summary.dart';
import 'academics.dart' show scopedTerm;
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_terms.dart';
import 'office_days.dart';
import '../timetable/limits.dart';
import '../timetable/setup_page.dart' show SetupPage;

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
      tables: termTables,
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
        schedules: db.select(
          'SELECT sc.id, sc.name, (SELECT count(*) FROM periods p WHERE p.schedule = sc.id AND p.kind = 0) AS lessons, (SELECT min(starts) FROM periods p WHERE p.schedule = sc.id) AS first, '
          '(SELECT max(ends) FROM periods p WHERE p.schedule = sc.id) AS last, (SELECT count(*) FROM streams s WHERE s.schedule = sc.id AND s.closed IS NULL) AS classes, (SELECT sum(v.days) FROM schedules v WHERE v.base = sc.id) AS shorts FROM schedules sc WHERE sc.base IS NULL ORDER BY sc.name',
        ),
        waitTerms: waitingIds(db, 'terms'),
        waitTts: waitingIds(db, 'timetables'),
        waitStreams: waitingIds(db, 'streams'),
        waitSchedules: waitingIds(db, 'schedules'),
      ),
      builder: (context, d) {
        final wide = isWide(context);
        // terms themselves are created and changed in Academics
        final terms = Group(title: 'School week', children: [teachingDaysItem(context, d.days)]);
        final tts = Group(
          title: 'Timetables',
          trailing: a.anywhere('timetables', 'create') ? PlusButton(tooltip: 'Start an empty draft', onPressed: () => newDraft(context), make: const Make('timetable')) : null,
          empty: 'No timetable yet.',
          children: [
            for (final t in d.tts)
              Item(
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
            if (a.anywhere('timetables', 'generate'))
              Item(
                icon: Icons.auto_awesome_outlined,
                title: 'Make a timetable',
                meta: 'Step by step: term and days, bell times, lessons a week, doubles, times and rules',
                onTap: () => generateTimetable(context),
                trailing: Tip(icon: Icons.arrow_forward, label: 'Make a timetable', primary: true, onPressed: () => generateTimetable(context)),
              ),
          ],
        );
        final classes = Group(
          title: 'Classes',
          top: wide ? 0 : 22,
          empty: 'No classes yet.',
          trailing: a.anywhere('streams', 'create') ? PlusButton(tooltip: 'Add a class', onPressed: () => addClass(context), make: const Make('streams')) : null,
          children: [
            for (final c in d.streams)
              Item(
                icon: Icons.groups_outlined,
                title: streamName(s.db, hexOf(c['id'])),
                waiting: d.waitStreams.contains(hexOf(c['id'])),
                meta: '${plural(c['n'] as int, 'student')} · ${c['bells'] ?? 'no bell times'}',
                onTap: a.anywhere('streams', 'rename') || a.anywhere('streams', 'schedule')
                    ? () => editClass(context, hexOf(c['id']), c['schedule'] == null ? null : hexOf(c['schedule']))
                    : null,
              ),
          ],
        );
        final bells = Group(
          title: 'Bell schedules',
          empty: 'No bell schedule yet.',
          trailing: a.anywhere('schedules', 'create') ? PlusButton(tooltip: 'Add a bell schedule', onPressed: () => addSchedule(context), make: const Make('bells')) : null,
          children: [
            for (final b in d.schedules)
              Item(
                icon: Icons.notifications_active_outlined,
                title: b['name'] as String,
                waiting: d.waitSchedules.contains(hexOf(b['id'])),
                meta:
                    '${plural(b['lessons'] as int, 'lesson')} · ${hm(b['first'] as int?)} to ${hm(b['last'] as int?)} · ${plural(b['classes'] as int, 'class', 'classes')}${b['shorts'] == null ? '' : ' · short on ${daysWords(b['shorts'] as int)}'}',
                onTap: () => openSchedule(context, hexOf(b['id'])),
              ),
          ],
        );
        final current = d.terms.where((t) => termWhen(t).contains('now')).firstOrNull;
        return SectionPage(
          rail: wide ? narrow([classes, bells]) : const [],
          children: [
            AreaHead('Timetable', subtitle: current == null ? null : '${current['name']} · ${termWhen(current).split(' · ').last}'),
            terms,
            tts,
            if (!wide) ...[classes, bells],
          ],
        );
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

/// START screens for this area: term, bells, tt (a timetable), generate (the steps to make one; generate-lessons, -away, -review open a step),
/// short-day (a short Friday's bell times) and generate-short (the rules step with it and daily limits).
void devTerms(BuildContext c, SchoolCtx s, String key) {
  switch (key) {
    case 'term':
      createTerm(c, s);
    case 'bells':
      final r = s.db.first('SELECT id FROM schedules WHERE base IS NULL ORDER BY name LIMIT 1');
      if (r != null) devGo(c, s, SchedulePage(id: hexOf(r['id'])));
    case 'tt':
      final r = s.db.first('SELECT id FROM timetables ORDER BY status DESC LIMIT 1');
      if (r != null) devGo(c, s, TimetablePage(id: hexOf(r['id'])));
    case 'generate':
      devGo(c, s, const SetupPage());
    case 'generate-lessons':
      devGo(c, s, const SetupPage(start: 3));
    case 'generate-away':
      devGo(c, s, const SetupPage(start: 5));
    case 'generate-review':
      devGo(c, s, const SetupPage(start: 6));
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
      devGo(c, s, key == 'short-day' ? SchedulePage(id: hexOf(b['id'])) : const SetupPage(start: 5));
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
      devGo(c, s, const SetupPage(start: 5));
    case 'generate-clash':
      // a conflict for screenshots: a teacher may teach only on Mondays
      final store = limitsOf(s);
      if (store.all().isEmpty) {
        final t = s.db.first('SELECT teacher FROM allocations LIMIT 1');
        if (t != null) store.add(Limit(id: hexOf(newId()), teacher: hexOf(t['teacher']), mode: 1, days: Limit.daysOf([1])));
      }
      devGo(c, s, const SetupPage(start: 6));
  }
}

// Office > Terms and timetable: the school calendar (terms, create the next one), timetables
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
import 'office.dart';
import 'office_a_common.dart';
import 'office_a_terms.dart';
import 'office_days.dart';
import '../timetable/generate_page.dart' show GeneratePage;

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
    return SchoolWatch(
      tables: termTables,
      query: (db, s) => (
        days: readDays(db),
        terms: db.select('SELECT * FROM terms ORDER BY starts DESC'),
        tts: db.select(
          'SELECT t.*, te.name AS term_name, (SELECT coalesce(sum(coalesce(sl.span, 1)), 0) FROM slots sl WHERE sl.timetable = t.id) AS n FROM timetables t LEFT JOIN terms te ON te.id = t.term '
          'WHERE t.status != 2 ORDER BY t.status, t.updated DESC',
        ),
        streams: db.select(
          'SELECT s.id, s.schedule, sc.name AS bells, (SELECT count(*) FROM placements p WHERE p.stream = s.id AND p."left" IS NULL) AS n FROM streams s '
          'LEFT JOIN grades g ON g.id = s.grade LEFT JOIN schedules sc ON sc.id = s.schedule WHERE s.closed IS NULL ORDER BY g.position, s.name',
        ),
        schedules: db.select(
          'SELECT sc.id, sc.name, (SELECT count(*) FROM periods p WHERE p.schedule = sc.id AND p.kind = 0) AS lessons, (SELECT min(starts) FROM periods p WHERE p.schedule = sc.id) AS first, '
          '(SELECT max(ends) FROM periods p WHERE p.schedule = sc.id) AS last, (SELECT count(*) FROM streams s WHERE s.schedule = sc.id AND s.closed IS NULL) AS classes FROM schedules sc ORDER BY sc.name',
        ),
        waitTerms: waitingIds(db, 'terms'),
        waitTts: waitingIds(db, 'timetables'),
        waitStreams: waitingIds(db, 'streams'),
        waitSchedules: waitingIds(db, 'schedules'),
      ),
      builder: (context, d) {
        final wide = isWide(context);
        final now = DateTime.now().millisecondsSinceEpoch;
        final hasNext = d.terms.any((t) => ((t['starts'] as int?) ?? 0) > now);
        final canTerm = a.anywhere('terms', 'create');
        final terms = Group(
          title: 'Terms',
          empty: 'No terms yet.',
          trailing: canTerm ? PlusButton(tooltip: 'Create a term', onPressed: () => createTerm(context)) : null,
          children: [
            teachingDaysItem(context, d.days),
            if (!hasNext)
              Item(
                icon: Icons.event_outlined,
                tint: Tint.amber,
                title: nextTermName(s.db),
                meta: 'Not created yet · fee structures and the timetable need it',
                action: canTerm ? 'Create' : null,
                primary: true,
                onAction: () => createTerm(context),
              ),
            for (final t in d.terms.take(6))
              Item(
                icon: Icons.calendar_month_outlined,
                tint: termWhen(t).endsWith('ended') ? Tint.muted : Tint.teal,
                title: t['name'] as String,
                waiting: d.waitTerms.contains(hexOf(t['id'])),
                meta: termWhen(t),
                onTap: a.anywhere('terms', 'edit') ? () => editTerm(context, t) : null,
              ),
          ],
        );
        final tts = Group(
          title: 'Timetables',
          trailing: a.anywhere('timetables', 'create') ? PlusButton(tooltip: 'Start an empty draft', onPressed: () => newDraft(context)) : null,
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
                action: t['status'] == 0 && a.anywhere('timetables', 'publish') ? 'Publish' : 'View',
                primary: t['status'] == 0,
                onAction: t['status'] == 0 && a.anywhere('timetables', 'publish') ? () => publishTimetable(context, hexOf(t['id']), t['name'] as String) : () => openTimetable(context, hexOf(t['id'])),
                onTap: () => openTimetable(context, hexOf(t['id'])),
              ),
            if (a.anywhere('timetables', 'generate'))
              Item(
                icon: Icons.auto_awesome_outlined,
                title: 'Make a draft automatically',
                meta: 'From who teaches what and the bell times',
                action: 'Generate',
                onAction: () => generateTimetable(context),
              ),
          ],
        );
        final classes = Group(
          title: 'Classes',
          top: wide ? 0 : 22,
          empty: 'No classes yet.',
          trailing: a.anywhere('streams', 'create') ? PlusButton(tooltip: 'Add a class', onPressed: () => addClass(context)) : null,
          children: [
            for (final c in d.streams)
              Item(
                icon: Icons.groups_outlined,
                title: streamName(s.db, hexOf(c['id'])),
                waiting: d.waitStreams.contains(hexOf(c['id'])),
                meta: '${plural(c['n'] as int, 'student')} · ${c['bells'] ?? 'no bell times'}',
                onTap: a.anywhere('streams', 'rename') || a.anywhere('streams', 'schedule') ? () => editClass(context, hexOf(c['id']), c['schedule'] == null ? null : hexOf(c['schedule'])) : null,
              ),
          ],
        );
        final bells = Group(
          title: 'Bell schedules',
          empty: 'No bell schedule yet.',
          trailing: a.anywhere('schedules', 'create') ? PlusButton(tooltip: 'Add a bell schedule', onPressed: () => addSchedule(context)) : null,
          children: [
            for (final b in d.schedules)
              Item(
                icon: Icons.notifications_active_outlined,
                title: b['name'] as String,
                waiting: d.waitSchedules.contains(hexOf(b['id'])),
                meta: '${plural(b['lessons'] as int, 'lesson')} · ${hm(b['first'] as int?)} to ${hm(b['last'] as int?)} · ${plural(b['classes'] as int, 'class', 'classes')}',
                onTap: () => openSchedule(context, hexOf(b['id'])),
              ),
          ],
        );
        final current = d.terms.where((t) => termWhen(t).contains('now')).firstOrNull;
        return SectionPage(
          rail: wide ? narrow([classes, bells]) : const [],
          children: [
            AreaHead('Terms and timetable', subtitle: current == null ? null : '${current['name']} · ${termWhen(current).split(' · ').last}'),
            terms,
            tts,
            if (!wide) ...[classes, bells],
          ],
        );
      },
    );
  }
}

/// "Term 2 2027": the term after the latest one.
String nextTermName(Db db) {
  final n = nextTermNumbers(db);
  return 'Term ${n.number} ${n.year}';
}

AreaSummary termsSummary(SchoolCtx s) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final cur = s.db.first('SELECT name FROM terms WHERE starts <= ? AND ends >= ? LIMIT 1', [now, now]);
  final streams = s.db.count('SELECT count(*) FROM streams WHERE closed IS NULL');
  final next = s.access.anywhere('terms', 'create') && s.db.count('SELECT count(*) FROM terms WHERE starts > ?', [now]) == 0 ? 1 : 0;
  final drafts = s.access.anywhere('timetables', 'publish') ? s.db.count('SELECT count(*) FROM timetables WHERE status = 0') : 0;
  return AreaSummary('${cur?['name'] ?? 'No term now'} · ${plural(streams, 'class', 'classes')}', next + drafts);
}

/// START screens for this area: term, bells, tt (a timetable), generate (make a draft automatically).
void devTerms(BuildContext c, SchoolCtx s, String key) {
  switch (key) {
    case 'term':
      createTerm(c, s);
    case 'bells':
      final r = s.db.first('SELECT id FROM schedules ORDER BY name LIMIT 1');
      if (r != null) devGo(c, s, SchedulePage(id: hexOf(r['id'])));
    case 'tt':
      final r = s.db.first('SELECT id FROM timetables ORDER BY status DESC LIMIT 1');
      if (r != null) devGo(c, s, TimetablePage(id: hexOf(r['id'])));
    case 'generate':
      final t = s.db.first('SELECT id, name FROM terms WHERE ends > ? ORDER BY starts LIMIT 1', [DateTime.now().millisecondsSinceEpoch]);
      if (t != null) devGo(c, s, GeneratePage(term: hexOf(t['id']), termName: t['name'] as String, name: '${t['name']} (generated)'));
  }
}

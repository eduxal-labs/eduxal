// Academics: the school's terms grouped by year (a line between years, a badge on the current term) or an empty state. Opening a
// term gives a page with a back button and its own bottom bar (a rail on desktop) holding the sections this person may open:
// Grades, Exams, Timetable; each shows that term only (TermScope). Someone who has nothing else here but may see a published
// timetable gets Academics opening straight on the published timetables.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/selection.dart';
import '../ui/managed_list.dart';
import '../ui/filters.dart';
import '../ui/scope.dart';
import '../ui/tab_icons.dart';
import '../ui/tabs_row.dart';
import 'children_data.dart' show Term, currentTerm;
import 'office_a_terms.dart' show createTerm, editTerm;
import 'office_terms.dart' show nextTermName;
import 'grades.dart';
import 'grades_class.dart' show deleteTerm, deleteTermNow, termUses;
import 'office_exams.dart';
import 'office_terms.dart' show TermsArea;
import 'places.dart' show termKeys;
import 'school_timetable.dart' show TimetablePage;
import '../data/db.dart';
import '../ui/nav.dart' show NavShows;

/// The term a section inside a term page shows.
class TermScope extends InheritedWidget {
  const TermScope({super.key, required this.term, required super.child});
  final Term term;
  static Term? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TermScope>()?.term;
  @override
  bool updateShouldNotify(TermScope old) => old.term.id != term.id || old.term.starts != term.starts || old.term.ends != term.ends;
}

/// The term open in a term page, in the shape the office areas use (id as bytes), or null outside one.
({Object? id, String name, int starts, int ends})? scopedTerm(BuildContext context) {
  final t = TermScope.maybeOf(context);
  return t == null ? null : (id: bytesOf(t.id), name: t.name, starts: t.starts, ends: t.ends);
}

/// A section of a term page.
class TermSection {
  const TermSection(this.key, this.label, this.icon);
  final String key;
  final String label;
  final IconData icon;
}

const _sections = [
  TermSection('grades', 'Grades', Icons.school_outlined),
  TermSection('exams', 'Exams', Icons.description_outlined),
  TermSection('timetable', 'Timetable', Icons.event_outlined),
];

/// The sections that sit inside a term.
const termAreas = termKeys;

/// Who keeps the timetables (the Terms area): they get all of them, and make them.
bool keepsTimetables(Access a) => a.officeAreas.any((x) => x.key == 'terms');

/// The sections this person may open inside a term.
List<TermSection> termSectionsFor(Access a) {
  final areas = {for (final x in a.officeAreas) x.key};
  return [
    for (final t in _sections)
      // Grades = the school's grades and classes: for teachers and whoever runs students or classes
      if (switch (t.key) {
        'grades' => a.teaching.isNotEmpty || areas.contains('students') || areas.contains('terms'),
        'timetable' => areas.contains('terms') || a.published,
        _ => areas.contains(t.key),
      })
        t,
  ];
}

bool hasAcademics(Access a) => termSectionsFor(a).isNotEmpty;

/// Nothing in Academics but the published timetables: it opens straight on them, with no list of terms.
bool onlyPublishedTimetables(Access a) {
  final sections = termSectionsFor(a);
  return sections.isNotEmpty && sections.every((t) => t.key == 'timetable') && !keepsTimetables(a);
}

Widget _sectionPage(String key, Access a) => switch (key) {
  'grades' => const GradesArea(),
  'exams' => const ExamsArea(),
  'timetable' => keepsTimetables(a) ? const TermsArea() : const PublishedTimetables(),
  _ => const SizedBox.shrink(),
};

/// Timetables that are published and have lessons this person may see (one with no lessons here would open empty), newest term
/// first. With a `term`, that term's only.
List<Map<String, Object?>> publishedTimetables(Db db, {Object? term}) => [
  for (final t in db.select(
    '''SELECT t.id, t.name, t.updated, tm.name AS term,
                    (SELECT count(DISTINCT a.stream) FROM slots sl JOIN allocations a ON a.id = sl.allocation WHERE sl.timetable = t.id) AS classes
             FROM timetables t LEFT JOIN terms tm ON tm.id = t.term WHERE t.status = 1 AND (? IS NULL OR t.term = ?) ORDER BY tm.starts DESC''',
    [term, term],
  ))
    if (((t['classes'] as int?) ?? 0) > 0) t,
];

/// Published timetables, for everyone who does not keep them: those of the term open, or all of them when none is open.
class PublishedTimetables extends StatelessWidget {
  const PublishedTimetables({super.key});
  @override
  Widget build(BuildContext context) {
    final scoped = scopedTerm(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'timetables', 'slots', 'streams', 'allocations', 'terms'},
      query: (db, s) => publishedTimetables(db, term: scoped?.id),
      builder: (context, tts) => SectionPage(
        children: [
          const Heading('Timetable', quiet: true),
          Group(
            title: 'Published',
            count: tts.length,
            top: 18,
            empty: 'No timetable has been published yet.',
            children: [
              for (final t in tts)
                Item(
                  icon: Icons.calendar_view_week_outlined,
                  tint: Tint.teal,
                  title: (t['name'] as String?) ?? 'Timetable',
                  meta: '${scoped == null && t['term'] != null ? '${t['term']} · ' : ''}Published · ${plural((t['classes'] as int?) ?? 0, 'class', 'classes')}',
                  action: 'View',
                  onTap: () => go(context, TimetablePage(id: hexOf(t['id']))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class AcademicsScreen extends StatelessWidget {
  const AcademicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (onlyPublishedTimetables(s.access)) return const PublishedTimetables();
    return SchoolWatch<List<(int, Term)>>(
      tables: const {'terms'},
      query: (db, s) => [
        for (final r in db.select('SELECT id, year, name, starts, ends FROM terms ORDER BY starts DESC'))
          (
            (r['year'] as int?) ?? DateTime.fromMillisecondsSinceEpoch((r['starts'] as int?) ?? 0).year,
            Term(hexOf(r['id']), (r['name'] as String?) ?? '', (r['starts'] as int?) ?? 0, (r['ends'] as int?) ?? 0),
          ),
      ],
      builder: (context, rows) {
        final terms = [for (final r in rows) r.$2];
        final cur = currentTerm(s.db)?.id;
        final now = DateTime.now().millisecondsSinceEpoch;
        final canCreate = s.access.anywhere('terms', 'create');
        final byYear = <int, List<Term>>{};
        for (final (y, t) in rows) {
          byYear.putIfAbsent(y, () => []).add(t);
        }
        return SectionPage(
          fab: canCreate && terms.isNotEmpty && isWide(context) == false ? AddFab(tooltip: 'Create a term', onPressed: () => createTerm(context), make: const Make('terms')) : null,
          children: [
            ListPage(
              add: canCreate && terms.isNotEmpty ? AddAction('Create a term', () => createTerm(context), make: const Make('terms'), icon: LucideIcons.calendarPlus) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            if (terms.isEmpty)
              EmptyPage(
                icon: Icons.calendar_month_outlined,
                title: 'No terms yet',
                body: canCreate ? 'Create the first term. Exams, grades, fees and the rest are kept by term.' : 'Exams, grades, fees and the rest show here once the school creates a term.',
                addIcon: LucideIcons.calendarPlus,
                addLabel: 'Create a term',
                onAdd: canCreate ? () => createTerm(context) : null,
                make: const Make('terms'),
              ),
            // before the first term, the classes, bell times and teaching days (kept on the Timetable page of each term) still have a way in
            if (terms.isEmpty && keepsTimetables(s.access))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: CardList([
                  Item(icon: Icons.event_outlined, title: 'Classes and bell times', meta: 'Classes, bell times and teaching days', chevron: true, onTap: () => go(context, const TermsArea())),
                ]),
              ),
            if (terms.isNotEmpty && canCreate && !terms.any((t) => t.starts > now))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: CardList([
                  Item(
                    icon: Icons.event_outlined,
                    tint: Tint.amber,
                    title: nextTermName(s.db),
                    meta: 'Not created yet · fee structures and the timetable need it',
                    action: 'Create',
                    primary: true,
                    onAction: () => createTerm(context),
                  ),
                ]),
              ),
            if (terms.isNotEmpty)
              ManagedList<(int, Term)>(
                id: 'terms',
                what: 'terms',
                specs: [
                  FilterSpec('year', 'Year', [for (final y in byYear.keys) ('$y', '$y')]),
                  const FilterSpec('when', 'When', [('now', 'Current'), ('next', 'Coming'), ('past', 'Over')]),
                ],
                rowsFor: (f) => [
                  for (final r in rows)
                    if ((f['year'] == null || '${r.$1}' == f['year']) &&
                        (f['when'] == null || (f['when'] == 'now' ? r.$2.id == cur : (f['when'] == 'next' ? r.$2.starts > now : (r.$2.ends < now && r.$2.id != cur)))))
                      r,
                ],
                keyOf: (r) => r.$2.id,
                actions: [
                  if (s.access.anywhere('terms', 'delete'))
                    BulkAction<(int, Term)>(
                      icon: LucideIcons.trash2,
                      label: 'Delete',
                      danger: true,
                      done: 'deleted',
                      reason: (r) {
                        final uses = termUses(s.db, r.$2.id);
                        return uses.isEmpty ? null : 'has ${uses.join(', ')}';
                      },
                      ask: BulkAsk(title: 'Delete these terms?', yes: 'Delete', names: (r) => r.$2.name),
                      run: (r) async {
                        deleteTermNow(s, r.$2);
                        return null;
                      },
                    ),
                ],
                builder: (context, shown, sel) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final y in {for (final r in shown) r.$1}) ...[
                      _YearDivider(y),
                      CardList([
                        for (final r in shown)
                          if (r.$1 == y)
                            SelectableItem(
                              id: r.$2.id,
                              item: Item(
                                icon: Icons.calendar_month_outlined,
                                tint: r.$2.id == cur ? Tint.teal : (r.$2.ends < now ? Tint.muted : Tint.ink),
                                title: r.$2.name,
                                tag: r.$2.id == cur ? 'Current' : (r.$2.starts > now ? 'Next' : null),
                                tagTint: r.$2.id == cur ? Tint.teal : Tint.amber,
                                meta: '${date(r.$2.starts)} to ${date(r.$2.ends)}',
                                onTap: () => openTerm(context, r.$2),
                              ),
                            ),
                      ]),
                    ],
                  ],
                ),
              ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _YearDivider extends StatelessWidget {
  const _YearDivider(this.year);
  final int year;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
    child: Row(
      children: [
        Text(
          '$year',
          style: Ex.text(size: 13, weight: FontWeight.w700, color: kMuted),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Divider(height: 1, color: kLine)),
      ],
    ),
  );
}

void openTerm(BuildContext context, Term t, {String? section}) => go(context, TermPage(term: t, section: section));

/// One term: back button, the term's name, and a bottom bar (rail on desktop) of its sections.
class TermPage extends StatefulWidget {
  const TermPage({super.key, required this.term, this.section});
  final Term term;
  final String? section;
  @override
  State<TermPage> createState() => _TermPageState();
}

class _TermPageState extends State<TermPage> {
  late String? _key = widget.section;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final sections = termSectionsFor(s.access);
    if (sections.isEmpty) {
      // access to every section here ended while the page was open: go back rather than show a dead end
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold();
    }
    final i = sections.indexWhere((x) => x.key == _key);
    final at = i < 0 ? 0 : i;
    final body = TermScope(
      term: widget.term,
      child: KeyedSubtree(key: ValueKey(sections[at].key), child: _sectionPage(sections[at].key, s.access)),
    );
    if (isWide(context)) {
      // the sections are the same row of tabs every other menu has (Segments at the top), not a rail of icons at the side
      // and the add button of the section shares that row (Exams and Timetable hold several lists, each with its own)
      return Scaffold(
        appBar: _bar(context),
        body: ChromeHost(
          builder: (context, chrome) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (sections.length > 1)
                ChromeRow(
                  chrome: chrome,
                  barPadding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
                  row: (c, ch) => TabsRow(
                    padding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
                    tabs: NavShows.has(context, 'academics') && widget.term.id == currentTerm(s.db)?.id
                        ? null
                        : Segments<String>(items: [for (final x in sections) (x.key, x.label)], value: sections[at].key, expand: false, onChanged: (k) => setState(() => _key = k)),
                    tools: ch.tools,
                    filter: ch.filter,
                    add: ch.add,
                  ),
                ),
              Expanded(child: sections.length > 1 && sections[at].key == 'grades' ? body : NoChrome(child: body)),
            ],
          ),
        ),
      );
    }
    return BarToolsScope(
      builder: (context, slot) => Scaffold(
        appBar: _bar(context, slot),
        body: body,
        bottomNavigationBar: sections.length < 2
            ? null
            : CurveBar(items: [for (final x in sections) (lightTab(x.icon), x.label)], selected: at, onSelected: (n) => setState(() => _key = sections[n].key)),
      ),
    );
  }

  PreferredSizeWidget _bar(BuildContext context, [Widget? slot]) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final t = widget.term;
    return AppBar(
      titleSpacing: 4,
      leadingWidth: 62,
      leading: const Center(child: BackSquare(size: 40)),
      actions: [
        ?slot,
        // terms are created and changed here now (the Terms list left More with the Learning group)
        if (School.of(context).access.anywhere('terms', 'delete'))
          IconButton(
            tooltip: 'Delete this term',
            icon: const Icon(LucideIcons.trash2, size: 20),
            onPressed: () async {
              if (await deleteTerm(context, t) && context.mounted) Navigator.of(context).maybePop();
            },
          ),
        if (School.of(context).access.anywhere('terms', 'edit'))
          IconButton(
            tooltip: 'Edit this term',
            icon: const Icon(LucideIcons.pencil, size: 20),
            onPressed: () => editTerm(context, {'id': bytesOf(t.id), 'name': t.name, 'starts': t.starts, 'ends': t.ends}),
          ),
        const SizedBox(width: 8),
      ],
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.name, style: Ex.heading(size: 17)),
          Text(
            t.starts <= now && now <= t.ends ? 'Current term · ${date(t.starts)} to ${date(t.ends)}' : '${date(t.starts)} to ${date(t.ends)}',
            style: Ex.text(size: 12, color: kMuted),
          ),
        ],
      ),
    );
  }
}

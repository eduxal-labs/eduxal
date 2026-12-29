// Academics (Geek, Dec 25): exams, grades, fees, health, discipline and notices belong to a term, so
// they live inside one. The Academics destination lists the school's terms grouped by year (a line
// between years, a badge on the current term) or an empty state. Opening a term gives a page with a
// back button and its own bottom bar (a rail on desktop) holding the sections this person may open;
// each section shows that term only (TermScope, read with termIn).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'children_data.dart' show Term, currentTerm;
import 'office_a_terms.dart' show createTerm, editTerm;
import 'office_terms.dart' show nextTermName;
import 'office_discipline.dart';
import 'grades.dart';
import 'grades_class.dart' show deleteTerm;
import 'office_exams.dart';
import 'office_health.dart';
import 'office_notices.dart';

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
  TermSection('health', 'Health', Icons.medical_services_outlined),
  TermSection('discipline', 'Discipline', Icons.flag_outlined),
  TermSection('notices', 'Notices', Icons.campaign_outlined),
];

/// The sections that sit inside a term (the office areas that moved there, and grades).
const termAreas = {'grades', 'exams', 'health', 'discipline', 'notices'};

/// The sections this person may open inside a term.
List<TermSection> termSectionsFor(Access a) {
  final areas = {for (final x in a.officeAreas) x.key};
  return [
    for (final t in _sections)
      // Grades = the school's grades and classes: for teachers and whoever runs students or classes
      if (t.key == 'grades' ? a.teaching.isNotEmpty || areas.contains('students') || areas.contains('terms') : areas.contains(t.key)) t,
  ];
}

bool hasAcademics(Access a) => termSectionsFor(a).isNotEmpty;

Widget _sectionPage(String key) => switch (key) {
  'grades' => const GradesArea(),
  'exams' => const ExamsArea(),
  'health' => const HealthArea(),
  'discipline' => const DisciplineArea(),
  'notices' => const NoticesArea(),
  _ => const SizedBox.shrink(),
};

class AcademicsScreen extends StatelessWidget {
  const AcademicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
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
            Heading(
              'Academics',
              trailing: canCreate && terms.isNotEmpty && isWide(context)
                  ? MakeAnchor(
                      make: const Make('terms'),
                      onManual: () => createTerm(context),
                      manualTip: 'Create a term',
                      builder: (c, press) => Tip(icon: LucideIcons.calendarPlus, label: 'Create a term', onPressed: press),
                    )
                  : null,
            ),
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
            for (final y in byYear.entries) ...[
              _YearDivider(y.key),
              CardList([
                for (final t in y.value)
                  Item(
                    icon: Icons.calendar_month_outlined,
                    tint: t.id == cur ? Tint.teal : (t.ends < now ? Tint.muted : Tint.ink),
                    title: t.name,
                    tag: t.id == cur ? 'Current' : (t.starts > now ? 'Next' : null),
                    tagTint: t.id == cur ? Tint.teal : Tint.amber,
                    meta: '${date(t.starts)} to ${date(t.ends)}',
                    onTap: () => openTerm(context, t),
                  ),
              ]),
            ],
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
      child: KeyedSubtree(key: ValueKey(sections[at].key), child: _sectionPage(sections[at].key)),
    );
    if (isWide(context)) {
      return Scaffold(
        appBar: _bar(context),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sections.length > 1)
              NavigationRail(
                selectedIndex: at,
                labelType: NavigationRailLabelType.all,
                backgroundColor: Ex.white,
                onDestinationSelected: (n) => setState(() => _key = sections[n].key),
                destinations: [for (final x in sections) NavigationRailDestination(icon: Icon(x.icon), label: Text(x.label))],
              ),
            if (sections.length > 1) const VerticalDivider(width: 1, color: kLine),
            Expanded(child: body),
          ],
        ),
      );
    }
    return BarToolsScope(
      builder: (context, slot) => Scaffold(
        appBar: _bar(context, slot),
        body: body,
        bottomNavigationBar: sections.length < 2
            ? null
            : CurveBar(items: [for (final x in sections) (x.icon, x.label)], selected: at, onSelected: (n) => setState(() => _key = sections[n].key)),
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

// Settings > Academics > Subjects: the school's grades, each with how many subjects it has and where they come from (the curriculum's, the
// school's own, joint ones). A tap opens the grade's subjects (screens/subjects.dart), where a subject of the school or a joint subject is added,
// changed or removed. Adding a subject of the school can be done for several grades at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../screens/subjects.dart' show GradeSubjects, addOwnSubject, mayManageSubjects;
import '../ui/kit.dart';
import '../ui/scope.dart';

/// One grade in the list: its name and what it holds.
class GradeLine {
  const GradeLine({required this.id, required this.name, required this.subjects, required this.own, required this.joint, required this.students});
  final String id;
  final String name;
  final int subjects;
  final int own;
  final int joint;
  final int students;
}

const subjectTables = {'grades', 'subjects', 'joints', 'placements', 'streams'};

List<GradeLine> gradeLines(Db db) => [
  for (final g in db.select('SELECT id, name FROM grades ORDER BY position, name'))
    GradeLine(
      id: hexOf(g['id']),
      name: (g['name'] as String?) ?? '',
      subjects: db.count('SELECT count(*) FROM subjects WHERE grade = ?', [g['id']]),
      own: db.count('SELECT count(*) FROM subjects WHERE grade = ? AND own = 1', [g['id']]),
      joint: db.count('SELECT count(*) FROM joints WHERE grade = ?', [g['id']]),
      students: db.count('SELECT count(DISTINCT p.student) FROM placements p JOIN streams s ON s.id = p.stream WHERE p."left" IS NULL AND s.grade = ?', [g['id']]),
    ),
];

/// "11 subjects · 2 of the school's own · 1 joint"
String gradeWords(GradeLine g) => [
  plural(g.subjects, 'subject'),
  if (g.own > 0) '${g.own} of the school\'s own',
  if (g.joint > 0) '${g.joint} joint',
].join(' · ');

/// The entry in Settings > Academics that leads here.
class SubjectsEntry extends StatelessWidget {
  const SubjectsEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!mayManageSubjects(s.access)) return const SizedBox.shrink();
    return SchoolWatch<List<GradeLine>>(
      tables: subjectTables,
      query: (db, s) => gradeLines(db),
      builder: (context, grades) {
        final n = grades.fold<int>(0, (a, g) => a + g.subjects), own = grades.fold<int>(0, (a, g) => a + g.own), joint = grades.fold<int>(0, (a, g) => a + g.joint);
        return Group(
          title: 'Subjects',
          top: 22,
          children: [
            Item(
              key: const Key('settings-subjects'),
              icon: Icons.book_outlined,
              title: 'Subjects of each grade',
              meta: grades.isEmpty ? 'The school has no grades yet' : '${plural(grades.length, 'grade')} · ${plural(n, 'subject')}${own > 0 ? ' · $own of the school\'s own' : ''}${joint > 0 ? ' · $joint joint' : ''}',
              chevron: true,
              onTap: () => go(context, const SubjectsGradesPage()),
            ),
          ],
        );
      },
    );
  }
}

/// The grades of the school, all closed at first: a tap opens one to its subjects (changed right there) and closes the one that was open.
class SubjectsGradesPage extends StatefulWidget {
  const SubjectsGradesPage({super.key, this.open});

  /// The grade that starts open.
  final String? open;
  @override
  State<SubjectsGradesPage> createState() => _SubjectsGradesPageState();
}

class _SubjectsGradesPageState extends State<SubjectsGradesPage> {
  late String? _open = widget.open;
  final _keys = <String, GlobalKey>{};

  void _toggle(String id) {
    setState(() => _open = _open == id ? null : id);
    if (_open == null) return;
    // the grades above it close: bring the one opened back into view
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _keys[id]?.currentContext;
      if (c != null && c.mounted) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 220), curve: Curves.easeOut, alignment: 0.02);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final mayAdd = s.access.anywhere('subjects', 'add');
    return SchoolWatch<List<GradeLine>>(
      tables: subjectTables,
      query: (db, s) => gradeLines(db),
      builder: (context, grades) {
        final open = grades.any((g) => g.id == _open) ? _open : null;
        return DrillPage(
          title: 'Subjects',
          actions: [
            if (mayAdd && grades.isNotEmpty)
              Tip(
                icon: Icons.add,
                label: 'Add',
                hint: open == null ? 'Add a subject of the school to one grade or several' : 'Add a subject of the school to ${grades.firstWhere((g) => g.id == open).name}',
                primary: true,
                onPressed: () => addOwnSubject(context, open ?? grades.first.id),
              ),
          ],
          children: [
            const SizedBox(height: 4),
            if (grades.isEmpty) const Note('The school has no grades yet.', tint: Tint.muted),
            for (final g in grades)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GradeCard(
                  key: _keys.putIfAbsent(g.id, GlobalKey.new),
                  line: g,
                  open: open == g.id,
                  onTap: () => _toggle(g.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One grade: a line that says what it has, and below it (when open) its subjects.
class GradeCard extends StatelessWidget {
  const GradeCard({super.key, required this.line, required this.open, required this.onTap});
  final GradeLine line;
  final bool open;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final words = '${gradeWords(line)}${line.students > 0 ? ' · ${plural(line.students, 'student')}' : ''}';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Ex.white, border: Border.all(color: open ? const Color(0xFFD5D9E6) : kCardBorder), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: '${line.name}, $words',
            excludeSemantics: true,
            onTap: onTap,
            child: InkWell(
              key: Key('grade-${line.id}'),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(line.name, style: Ex.text(size: 15.5, weight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 2),
                            Text(words, style: Ex.text(size: 13.5, color: kMuted, height: 1.35), maxLines: 3, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(turns: open ? 0.5 : 0, duration: const Duration(milliseconds: 180), child: const Icon(Icons.expand_more, size: 24, color: kMuted)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: open ? GradeSubjects(grade: line.id) : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

// Settings > Academics > Subjects: the school's grades, each with how many subjects it has and where they come from (the curriculum's, the
// school's own, joint ones). A tap opens the grade's subjects (screens/subjects.dart), where a subject of the school or a joint subject is added,
// changed or removed. Adding a subject of the school can be done for several grades at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../screens/subjects.dart' show SubjectsPage, addOwnSubject, mayManageSubjects;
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

/// The grades of the school; a tap opens the subjects of that grade.
class SubjectsGradesPage extends StatelessWidget {
  const SubjectsGradesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final mayAdd = s.access.anywhere('subjects', 'add');
    return SchoolWatch<List<GradeLine>>(
      tables: subjectTables,
      query: (db, s) => gradeLines(db),
      builder: (context, grades) => DrillPage(
        title: 'Subjects',
        subtitle: 'Choose a grade',
        actions: [
          if (mayAdd && grades.isNotEmpty) Tip(icon: Icons.add, label: 'Add', hint: 'Add a subject of the school to one grade or several', primary: true, onPressed: () => addOwnSubject(context, grades.first.id)),
        ],
        children: [
          const SizedBox(height: 12),
          if (grades.isEmpty) const Note('The school has no grades yet.', tint: Tint.muted),
          if (grades.isNotEmpty)
            Group(
              title: plural(grades.length, 'grade'),
              top: 6,
              children: [
                for (final g in grades)
                  Item(
                    key: Key('grade-${g.id}'),
                    icon: Icons.school_outlined,
                    title: g.name,
                    meta: '${gradeWords(g)}${g.students > 0 ? ' · ${plural(g.students, 'student')}' : ''}',
                    chevron: true,
                    onTap: () => go(context, SubjectsPage(grade: g.id)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

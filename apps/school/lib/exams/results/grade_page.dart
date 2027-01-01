// The results of one grade in one exam: tabs for All and each class, figures, and the merit list. This is a small stand-in so that the exam page can open it; it lists the
// classes and leads to filling in their results. The real page replaces it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../../data/ids.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import '../exam_data.dart';
import '../fill_results.dart';

class ExamGradePage extends StatelessWidget {
  const ExamGradePage({super.key, required this.exam, required this.grade, this.stream, this.only = false});

  /// Hex ids: the exam and the grade; the class (its tab opens) and whether it is the only one shown.
  final String exam, grade;
  final String? stream;
  final bool only;

  @override
  Widget build(BuildContext context) {
    final db = School.of(context).db;
    final name = (db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(exam)]) as String?) ?? 'Exam';
    final gradeName = (db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(grade)]) as String?) ?? 'Grade';
    final classes = [for (final c in classesWithStudents(db)) if (c.grade == grade && (stream == null || !only || c.id == stream)) c];
    return DrillPage(
      title: '$name · $gradeName',
      children: [
        Group(
          title: 'Classes',
          top: 16,
          empty: 'No class of this grade has students.',
          children: [
            for (final c in classes) Item(icon: Icons.groups_outlined, title: c.name, meta: plural(c.students, 'student'), chevron: true, onTap: () => go(context, FillResultsPage(exam: exam, stream: c.id))),
          ],
        ),
      ],
    );
  }
}

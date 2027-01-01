// PLACEHOLDER of the contract of part `examresults`: one exam for one grade (or, with `stream` and `only`, for one class alone).
// The real page replaces this file when the parts are joined; only the shape below is the contract.

import 'package:material_ui/material_ui.dart' hide Icons;

import '../../data/ids.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';

/// [exam] and [grade] are hex ids; [stream] opens that class's tab; [only] shows just that class, with no other tabs.
class ExamGradePage extends StatelessWidget {
  const ExamGradePage({super.key, required this.exam, required this.grade, this.stream, this.only = false});
  final String exam, grade;
  final String? stream;
  final bool only;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final name = (s.db.value('SELECT name FROM exams WHERE id = ?', [bytesOf(exam)]) as String?) ?? 'Exam';
    final g = (s.db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(grade)]) as String?) ?? 'Grade';
    return DrillPage(title: '$name · $g', children: const [Note('The results of this exam show here.', tint: Tint.muted)]);
  }
}

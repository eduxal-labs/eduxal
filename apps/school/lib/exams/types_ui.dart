// Small pieces the exam pages of every type share: what depends on an exam, the words of a mark, who changed it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'new_exam.dart' show openExam;
import 'types_data.dart';

/// "Used by": the exams that are built on this one or are a second chance for it, and what a change here does to them. Nothing when none depends on it.
class DependentsCard extends StatelessWidget {
  const DependentsCard({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final db = School.of(context).db;
    final deps = db.hasTable('exam_rules') ? allDependentsOf(db, exam) : const <Dependent>[];
    if (deps.isEmpty) return const SizedBox.shrink();
    final direct = {for (final d in dependentsOf(db, exam)) d.exam};
    return Group(
      title: 'Used by',
      count: deps.length,
      top: 22,
      children: [
        for (final d in deps)
          Item(
            icon: d.type == typeSupplementary ? Icons.replay_outlined : (d.type == typeYear ? Icons.calendar_month_outlined : Icons.layers_outlined),
            tint: d.published ? Tint.muted : Tint.ink,
            title: d.name,
            meta: '${typeName(d.type)}${direct.contains(d.exam) ? '' : ' · by way of another'}',
            right: d.published ? 'Published' : 'Follows',
            rightTint: d.published ? Tint.muted : Tint.teal,
            onTap: () => openExam(context, d.exam),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Text(dependentsWords(db, exam) ?? '', style: Ex.text(size: 13, color: kMuted, height: 1.4)),
        ),
      ],
    );
  }
}

/// The names of the staff, by id.
Map<String, String> staffNames(Db db) => {for (final u in db.select('SELECT id, name FROM users')) hexOf(u['id']): (u['name'] as String?) ?? ''};

/// What to say about how a mark was reached, in a line.
String markWhy(MarkRow m, {required bool supplementary}) {
  if (supplementary) {
    if (m.second == null) return m.first == null ? 'No mark' : 'First mark only';
    return switch (m.mark) {
      final x? when x == m.second && x != m.first => 'The second mark counts',
      final x? when x == m.first && x != m.second => 'The first mark counts',
      _ => 'Both marks are the same',
    };
  }
  if (m.changed) return 'Typed by the school';
  if (m.little) return 'Too little to count';
  if (m.scaled) return 'A mark was missing: the others are scaled up';
  return 'Worked out';
}

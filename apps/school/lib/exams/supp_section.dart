// What a supplementary exam adds to its page: the exam it is a second chance for, how its mark counts, the list of students and subjects, and the marks (the first, the second
// and the one that counts). The first mark stays kept and shown.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'new_exam.dart' show openExam;
import 'supp_setup.dart';
import 'types_data.dart';

class SuppSection extends StatelessWidget {
  const SuppSection({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final db = s.db;
    final rule = ruleOf(db, exam);
    if (rule == null || rule.base == null) {
      return const Padding(padding: EdgeInsets.only(top: 18), child: Note('This exam does not say yet which exam it is a second chance for.', tint: Tint.amber, icon: Icons.warning_amber_rounded));
    }
    final takers = examTakers(db, exam);
    final marks = marksOf(db, exam);
    final names = {for (final r in db.select('SELECT id, name FROM students')) hexOf(r['id']): (r['name'] as String?) ?? ''};
    final subjects = {for (final r in db.select('SELECT id, name FROM subjects')) hexOf(r['id']): (r['name'] as String?) ?? ''};
    final sorted = [...takers]..sort((a, b) => '${names[a.student]}${subjects[a.subject]}'.compareTo('${names[b.student]}${subjects[b.subject]}'));
    final status = (db.value('SELECT status FROM exams WHERE id = ?', [bytesOf(exam)]) as int?) ?? 0;
    final canSet = s.access.anywhere('exam_work', 'extra') && status < 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Group(
          title: 'A second chance',
          top: 18,
          children: [
            Item(icon: Icons.description_outlined, title: examNameOf(db, rule.base!), meta: 'The exam it is a second chance for. Its marks stay as they were.', onTap: () => openExam(context, rule.base!)),
            Item(icon: Icons.tune, title: countWords(rule.count, cap: rule.cap), meta: 'Proposed under ${markText(rule.below)}', onTap: canSet ? () => go(context, SuppSetupPage(exam: exam)) : null),
            Item(icon: Icons.groups_outlined, title: '${plural(takers.length, 'student')} and subject${takers.length == 1 ? '' : 's'} on the list', meta: 'Only these students have papers, a place in the exam timetable, or marks to fill in.', onTap: canSet ? () => go(context, SuppSetupPage(exam: exam)) : null),
          ],
        ),
        Group(
          title: 'Marks',
          top: 22,
          count: takers.length,
          empty: 'Nobody is on the list.',
          children: [
            for (final t in sorted.take(80))
              () {
                final m = marks[t.key];
                return Item(
                  icon: Icons.person_outline,
                  title: names[t.student] ?? 'Student',
                  meta: '${subjects[t.subject] ?? ''} · ${takerWhy(t.why, below: rule.below)}\n${m == null ? 'No marks yet' : 'First ${markText(m.first)} · second ${markText(m.second)}'}',
                  right: m == null ? null : 'Counts ${markText(m.mark)}',
                  rightTint: m?.fromSecond ?? false ? Tint.teal : Tint.muted,
                );
              }(),
            if (sorted.length > 80) Item(icon: Icons.more_horiz, tint: Tint.muted, title: 'And ${sorted.length - 80} more'),
          ],
        ),
      ],
    );
  }
}

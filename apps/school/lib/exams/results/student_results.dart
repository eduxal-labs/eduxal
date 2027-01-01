// PLACEHOLDER of the contract of part `examresults`: a student's exams with total, grade and subjects, for the student page's Exams tab.
// The real page replaces this file when the parts are joined; only the shape below is the contract.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart';

import '../../data/ids.dart';
import '../../screens/children_data.dart' show currentTerm, ordinal;
import '../../ui/kit.dart';
import '../../ui/scope.dart';

class StudentExams extends StatelessWidget {
  const StudentExams({super.key, required this.student, this.term});
  final String student;
  final String? term;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'reports', 'exams', 'terms'},
      query: (db, s) => db.select(
        'SELECT r.mean, r.rank, r.cohort, e.name AS ename, e.starts FROM reports r JOIN exams e ON e.id = r.exam WHERE r.student = ? AND r.mean IS NOT NULL ${term == null ? '' : 'AND r.term = ?'} ORDER BY e.starts DESC',
        [bytesOf(student), if (term != null) bytesOf(term!)],
      ),
      builder: (context, rows) {
        if (rows.isEmpty) return Padding(padding: const EdgeInsets.only(top: 12), child: Text(s.db.count('SELECT count(*) FROM terms') == 0 || currentTerm(s.db) == null ? 'No exams yet.' : 'No exam marks yet.', style: Ex.text(size: 14.5, color: kMuted)));
        return Group(
          title: '',
          top: 8,
          children: [
            for (final r in rows)
              Item(icon: Icons.description_outlined, title: (r['ename'] as String?) ?? 'Exam', meta: r['rank'] == null ? null : '${ordinal(r['rank'] as int)} of ${r['cohort']}', right: '${((r['mean'] as int) / 100).round()}%'),
          ],
        );
      },
    );
  }
}

// A class's Exams tab, and the report cards of a class and of a grade (they live in the class and grade pages, not in the list of exams).
// Exams: this term's exams that the class sits (its grade is one of the grades of the exam), with dates, state, how many have marks and the
// mean; a tap opens the exam for this class alone (ExamGradePage with `only`). Report cards: one row per exam and class, opening ClassReportsPage.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../exams/exam_data.dart' show keptStates, kindKept;
import '../exams/results/grade_page.dart';
import '../exams/types_data.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'children_data.dart' show currentTerm;
import 'classes_data.dart' show streamName;
import 'exam_marks.dart' show examStates;
import 'office_b_common.dart' show dateRange;
import 'class_reports.dart' show ClassReportsPage, ReportSet, reportSets;

/// One exam as a class sees it.
class ClassExam {
  ClassExam({required this.id, required this.name, required this.type, required this.state, required this.starts, required this.ends, required this.sat, required this.size, required this.mean, required this.done});
  final String id, name, state;
  final int type, starts, ends;

  /// Students with marks, of the students in the class.
  final int sat, size;

  /// The class's mean (percent), when reports have one.
  final double? mean;
  final bool done;

  String get line => [
    if (type != typeWritten) typeName(type),
    if (!isBlendType(type)) dateRange(starts, ends),
    if (size > 0) sat == 0 ? 'no marks yet' : '$sat of $size have marks',
  ].join(' · ');

  /// What is said on the right of the row: the class's mean once there is one.
  String? get right => mean == null ? null : 'Mean ${mean!.round()}%';
}

/// The term's exams that [stream] sits. [term] is a hex id; the term of today when not given.
List<ClassExam> classExams(Db db, String stream, {String? term}) {
  final t = term ?? currentTerm(db)?.id;
  if (t == null) return const [];
  final st = bytesOf(stream);
  final grade = db.value('SELECT grade FROM streams WHERE id = ?', [st]);
  if (grade == null) return const [];
  final g = hexOf(grade);
  final size = db.count('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [st]);
  final out = <ClassExam>[];
  for (final e in db.select('SELECT id, name, type, kind, status, starts, ends FROM exams WHERE term = ? ORDER BY starts, name', [bytesOf(t)])) {
    final id = hexOf(e['id']);
    final reported = db.count('SELECT count(*) FROM reports WHERE exam = ? AND stream = ?', [e['id'], st]) > 0;
    if (!reported && !gradesOfExam(db, id).contains(g)) continue;
    final sat = db.count(
      '''SELECT count(DISTINCT r.student) FROM results r JOIN papers p ON p.id = r.item
         WHERE p.exam = ? AND r.status > 0 AND r.student IN (SELECT student FROM placements WHERE stream = ? AND "left" IS NULL)''',
      [e['id'], st],
    );
    final rep = db.first('SELECT count(r.mean) AS n, avg(r.mean) AS m FROM reports r WHERE r.exam = ? AND r.stream = ?', [e['id'], st]);
    final inReports = (rep?['n'] as int?) ?? 0;
    final type = examTypeOf(e);
    final status = ((e['status'] as int?) ?? 0).clamp(0, 4);
    out.add(
      ClassExam(
        id: id,
        name: (e['name'] as String?) ?? 'Exam',
        type: type,
        state: isBlendType(type) ? (status >= 4 ? 'Finished' : (e['kind'] == kindKept ? 'Keeping marks' : 'Follows its exams')) : (e['kind'] == kindKept ? keptStates[status] : examStates[status]),
        starts: (e['starts'] as int?) ?? 0,
        ends: (e['ends'] as int?) ?? 0,
        sat: sat > inReports ? sat : inReports,
        size: size,
        mean: inReports == 0 ? null : ((rep?['m'] as num?)?.toDouble() ?? 0) / 100,
        done: status >= 3,
      ),
    );
  }
  return out;
}

/// The Exams tab of a class: its exams of this term, then its report cards.
class ClassExamsTab extends StatelessWidget {
  const ClassExamsTab({super.key, required this.stream, this.term});
  final String stream;
  final String? term;

  @override
  Widget build(BuildContext context) => SchoolWatch<(List<ClassExam>, String?, List<ReportSet>)>(
    tables: const {'exams', 'papers', 'results', 'reports', 'placements', 'streams', 'terms', 'grades'},
    query: (db, s) {
      final t = term ?? currentTerm(db)?.id;
      final grade = db.value('SELECT grade FROM streams WHERE id = ?', [bytesOf(stream)]);
      return (classExams(db, stream, term: t), grade == null ? null : hexOf(grade), t == null ? const <ReportSet>[] : [for (final x in reportSets(db, bytesOf(t))) if (hexOf(x.stream) == stream) x]);
    },
    builder: (context, v) {
      final (exams, grade, sets) = v;
      final crowded = !isWide(context) && (MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(10) > 13);
      if (exams.isEmpty && sets.isEmpty) {
        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
          child: Text('No exam this term is for ${streamName(School.of(context).db, stream)} yet.', style: Ex.text(size: 14.5, color: kMuted)),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (exams.isNotEmpty)
            Group(
              title: 'Exams this term',
              top: 8,
              count: exams.length,
              children: [
                for (final e in exams)
                  Item(
                    icon: Icons.description_outlined,
                    tint: e.done ? Tint.teal : Tint.ink,
                    title: e.name,
                    tag: e.state,
                    tagTint: e.done ? Tint.teal : Tint.muted,
                    // on a small screen or with big text the mean goes under the name, not beside it where it would squeeze the name
                    meta: crowded ? [e.line, if (e.right != null) e.right!.toLowerCase()].where((x) => x.isNotEmpty).join(' · ') : e.line,
                    right: crowded ? null : e.right,
                    rightTint: e.done ? Tint.teal : Tint.muted,
                    onTap: grade == null ? null : () => go(context, ExamGradePage(exam: e.id, grade: grade, stream: stream, only: true)),
                  ),
              ],
            ),
          if (sets.isNotEmpty) ReportCards(sets: sets, byClass: false),
        ],
      );
    },
  );
}

/// What a report set is waiting for, in a few words.
String _reportLine(ReportSet x) => x.allPublished ? plural(x.reports, 'report card') : (x.marking ? '${x.results} of ${x.students} results in' : '${x.comments} of ${x.reports} comments written');

/// Report cards: of one class, one row per exam; of a grade ([byClass]), a group per exam with a row per class. A tap opens the class's reports.
class ReportCards extends StatelessWidget {
  const ReportCards({super.key, required this.sets, required this.byClass});
  final List<ReportSet> sets;
  final bool byClass;

  @override
  Widget build(BuildContext context) {
    Widget row(ReportSet x, String title) => Item(icon: LucideIcons.fileText, tint: x.tint, title: title, meta: _reportLine(x), right: x.state, rightTint: x.tint, onTap: () => go(context, ClassReportsPage(set: x)));
    if (!byClass) {
      return Group(title: 'Report cards', top: 20, count: sets.length, children: [for (final x in sets) row(x, x.examName)]);
    }
    final by = <String, List<ReportSet>>{};
    for (final x in sets) {
      by.putIfAbsent(x.examName, () => []).add(x);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in by.entries) Group(title: '${e.key} report cards', top: 20, count: e.value.length, children: [for (final x in e.value) row(x, x.cls)]),
      ],
    );
  }
}

/// The report cards of a grade, class by class, on the grade's All tab.
class GradeReportCards extends StatelessWidget {
  const GradeReportCards({super.key, required this.grade, this.term});
  final String grade;

  /// The term as bytes (a term page), else today's.
  final Object? term;

  @override
  Widget build(BuildContext context) => SchoolWatch<List<ReportSet>>(
    tables: const {'reports', 'exams', 'streams', 'placements', 'terms'},
    query: (db, s) {
      final t = term ?? (currentTerm(db) == null ? null : bytesOf(currentTerm(db)!.id));
      if (t == null) return const [];
      final mine = {for (final r in db.select('SELECT id FROM streams WHERE grade = ? AND closed IS NULL', [bytesOf(grade)])) hexOf(r['id'])};
      return [for (final x in reportSets(db, t)) if (mine.contains(hexOf(x.stream))) x];
    },
    builder: (context, sets) => sets.isEmpty ? const SizedBox.shrink() : ReportCards(sets: sets, byClass: true),
  );
}

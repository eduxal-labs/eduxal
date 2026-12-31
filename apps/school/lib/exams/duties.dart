// What the published exam timetable means for people who are not the office: a teacher's own invigilation duties (a card on Today and a page), and the
// exam timetable of a child for the family. They see only what the school has published, and a family never sees who invigilates.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../screens/children_data.dart' show kidOf;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_tt.dart';
import 'solver.dart' show dateWords;
import 'tt_views.dart';
import 'types_data.dart' show examTakers, examTypeOf, typeSupplementary;

/// The exams (published) the person has duties in, with how many each, from today on.
List<(String, String, int)> examsWithDuties(Db db, String me) {
  if (!db.hasTable('exam_duties')) return const [];
  final today = DateTime.now().toUtc();
  final from = DateTime.utc(today.year, today.month, today.day).millisecondsSinceEpoch;
  return [
    for (final r in db.select(
      '''SELECT e.id, e.name, count(*) AS n FROM exam_duties d JOIN exam_sittings s ON s.id = d.sitting JOIN exams e ON e.id = s.exam
         WHERE d.invigilator = ? AND e.timetable IS NOT NULL AND s.day >= ? GROUP BY e.id ORDER BY min(s.day)''',
      [bytesOf(me), from],
    ))
      (hexOf(r['id']), (r['name'] as String?) ?? 'Exam', (r['n'] as int?) ?? 0),
  ];
}

/// The card on Today: the next duties, and all of them one tap away. Nothing at all when there are none.
class DutiesCard extends StatelessWidget {
  const DutiesCard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (!s.db.hasTable('exam_duties')) return const SizedBox.shrink();
    return SchoolWatch<List<(Sitting, Duty, String)>>(
      tables: const {'exam_duties', 'exam_sittings', 'exams', 'papers', 'users', 'streams'},
      query: (db, s) {
        final out = <(Sitting, Duty, String)>[];
        for (final (exam, _, _) in examsWithDuties(db, s.me)) {
          final tt = loadExamTt(db, exam);
          for (final (x, d) in tt.ofStaff(s.me)) {
            out.add((x, d, exam));
          }
        }
        out.sort((a, b) => a.$1.date != b.$1.date ? a.$1.date.compareTo(b.$1.date) : a.$1.starts.compareTo(b.$1.starts));
        final now = DateTime.now().toUtc();
        final from = DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch;
        return [for (final x in out) if (x.$1.date >= from) x];
      },
      builder: (context, list) {
        if (list.isEmpty) return const SizedBox.shrink();
        return Group(
          title: 'My exam duties',
          top: 16,
          count: list.length,
          children: [
            for (final (x, d, _) in list.take(3)) Item(icon: Icons.event_note_outlined, title: '${dateWords(x.date)} · ${timeWords(x)}', meta: [d.streamName, x.paper.title, if (d.room != null) 'Room ${d.room}'].join(' · ')),
            if (list.length > 3) Item(icon: Icons.more_horiz, title: 'All ${list.length} duties', tint: Tint.muted, onTap: () => openMyDuties(context)),
            if (list.length <= 3) Item(icon: LucideIcons.listChecks, title: 'See them all', tint: Tint.muted, onTap: () => openMyDuties(context)),
          ],
        );
      },
    );
  }
}

/// Opens the duties of the person: straight to the exam when there is one.
Future<void> openMyDuties(BuildContext context) {
  final s = School.of(context);
  final exams = examsWithDuties(s.db, s.me);
  if (exams.length == 1) return go<void>(context, ExamTimetablePage(exam: exams.first.$1, view: 'staff', staff: s.me));
  return go<void>(context, const MyDutiesPage());
}

class MyDutiesPage extends StatelessWidget {
  const MyDutiesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<(String, String, int)>>(
      tables: const {'exam_duties', 'exam_sittings', 'exams'},
      query: (db, s) => examsWithDuties(db, s.me),
      builder: (context, list) => DrillPage(
        title: 'My exam duties',
        children: [
          if (list.isEmpty) const Padding(padding: EdgeInsets.only(top: 14), child: Note('You have no invigilation duty coming up.', tint: Tint.muted)),
          Group(title: 'Exams', top: 16, children: [for (final (id, name, n) in list) Item(icon: Icons.event_note_outlined, title: name, meta: plural(n, 'duty', 'duties'), chevron: true, onTap: () => go(context, ExamTimetablePage(exam: id, view: 'staff', staff: s.me)))]),
        ],
      ),
    );
  }
}

/// The published exam timetables of a child: the sittings of the child's grade for the subjects the child takes (of a supplementary exam only those the child is on
/// the list for), with the room of the child's class. An exam that has nothing for the child is not there.
List<(String, ExamTt)> childExams(Db db, String kid) {
  final k = kidOf(db, kid);
  if (k == null || k.grade == null || !db.hasTable('exam_sittings')) return const [];
  final takes = Takes.of(db);
  final out = <(String, ExamTt)>[];
  for (final e in db.select('SELECT id, name, type FROM exams WHERE timetable IS NOT NULL ORDER BY starts')) {
    final id = hexOf(e['id']);
    final tt = loadExamTt(db, id);
    final list = examTypeOf(e) == typeSupplementary ? {for (final t in examTakers(db, id)) if (t.student == kid) t.subject} : null;
    final mine = ExamTt(tt.exam, [for (final x in tt.sittings) if (x.paper.grade == k.grade && takes.takes(kid, x.paper.subject) && (list == null || list.contains(x.paper.subject))) x], [for (final d in tt.duties) if (d.stream == k.stream) d]);
    if (!mine.isEmpty) out.add(((e['name'] as String?) ?? 'Exam', mine));
  }
  return out;
}

/// A child's exam timetable.
class ChildExamPage extends StatelessWidget {
  const ChildExamPage({super.key, required this.kid});
  final String kid;
  @override
  Widget build(BuildContext context) => SchoolWatch<(String, List<(String, ExamTt)>)?>(
    tables: const {'exam_sittings', 'exam_duties', 'exams', 'papers', 'takes', 'placements', 'subjects', 'exam_takers'},
    query: (db, s) {
      final k = kidOf(db, kid);
      if (k == null || k.grade == null) return null;
      return (k.first, childExams(db, kid));
    },
    builder: (context, v) {
      if (v == null) return const DrillPage(title: 'Exam timetable', children: [Note('This child is not on this device.', tint: Tint.muted)]);
      final (name, exams) = v;
      return DrillPage(
        title: 'Exam timetable',
        subtitle: name,
        children: [
          if (exams.isEmpty) const Padding(padding: EdgeInsets.only(top: 14), child: Note('The school has not published an exam timetable yet.', tint: Tint.muted)),
          for (final (title, tt) in exams)
            for (final d in tt.dates)
              Group(
                title: '$title · ${dateWords(d)}',
                top: 18,
                children: [
                  for (final x in tt.onDate(d))
                    Item(icon: Icons.article_outlined, title: x.paper.title, meta: [plural(x.ends - x.starts, 'minute'), ...[for (final u in tt.dutiesOf(x.id).take(1)) if (u.room != null) 'Room ${u.room}']].join(' · '), right: timeWords(x), rightTint: Tint.ink),
                ],
              ),
        ],
      );
    },
  );
}

/// The row on a child's page, only when an exam timetable is published for them.
Widget? childExamRow(BuildContext context, String kid) {
  final n = childExams(School.of(context).db, kid).fold<int>(0, (n, e) => n + e.$2.sittings.length);
  if (n == 0) return null;
  return Item(icon: Icons.event_note_outlined, title: 'Exam timetable', meta: plural(n, 'paper'), onTap: () => go(context, ChildExamPage(kid: kid)));
}

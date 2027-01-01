// The tabs of a teacher's (or any staff member's) page that are about teaching: Classes and subjects, Timetable, Work, and
// Departments and specialties. Each reads its data only when it is open. They show what this device holds, which is what the viewer may see.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart' show Scope;
import '../data/ids.dart';
import '../data/db.dart';
import '../screens/classes.dart' show openStream;
import '../screens/classes_data.dart' show streamName;
import '../screens/dept_kit.dart';
import '../screens/dept_people.dart';
import '../screens/office_a_common.dart';
import '../screens/office_departments.dart';
import '../screens/office_people.dart' show openClass;
import '../screens/specialties.dart';
import '../timetable/tt_data.dart';
import '../timetable/tt_grid.dart' show TtGridBox;
import '../timetable/tt_views.dart';
import '../data/days.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'person_facts.dart';

/// A tab with nothing in it: one plain line.
class PersonEmpty extends StatelessWidget {
  const PersonEmpty(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 12), child: Note(text, tint: Tint.muted));
}

// ---------- Classes and subjects ----------

class PersonClasses extends StatelessWidget {
  const PersonClasses({super.key, required this.user, required this.name});
  final String user, name;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> teaches, List<Map<String, Object?>> leads})>(
      tables: const {'allocations', 'streams', 'subjects', 'relations', 'placements'},
      query: (db, s) => (
        teaches: db.select(
          'SELECT a.stream, s.name AS subject, a.weekly, (SELECT count(*) FROM placements pl WHERE pl.stream = a.stream AND pl."left" IS NULL) AS size '
          'FROM allocations a JOIN subjects s ON s.id = a.subject WHERE a.teacher = ? AND $openClass ORDER BY s.name',
          [bytesOf(user)],
        ),
        leads: db.select(
          'SELECT r.object AS stream, r.expires FROM relations r WHERE r.role = ? AND r.resource = ? AND r.kind = 0 AND r.holder = ? AND (r.expires IS NULL OR r.expires > ?)',
          [bytesOf(classTeacherRoleHex), Scope.stream, bytesOf(user), DateTime.now().millisecondsSinceEpoch],
        ),
      ),
      builder: (context, d) {
        if (d.teaches.isEmpty && d.leads.isEmpty) return const PersonEmpty('Teaches no class yet.');
        final weekly = d.teaches.fold<int>(0, (n, t) => n + ((t['weekly'] as int?) ?? 0));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (d.leads.isNotEmpty)
              Group(
                title: 'Class teacher of',
                count: d.leads.length,
                top: 6,
                children: [
                  for (final r in d.leads)
                    Item(
                      icon: LucideIcons.users,
                      title: placeName(s.db, Scope.stream, r['stream']),
                      meta: r['expires'] == null ? null : 'until ${date(r['expires'] as int)}',
                      chevron: true,
                      onTap: () => openStream(context, hexOf(r['stream'])),
                    ),
                ],
              ),
            Group(
              title: 'Teaches',
              count: d.teaches.length,
              top: d.leads.isEmpty ? 6 : 18,
              empty: 'Teaches no class yet.',
              children: [
                for (final t in d.teaches)
                  Item(
                    icon: Icons.menu_book_outlined,
                    title: '${t['subject']} · ${placeName(s.db, Scope.stream, t['stream'])}',
                    meta: [
                      ((t['weekly'] as int?) ?? 0) > 0 ? '${t['weekly']} lessons a week' : 'Lessons a week set in the timetable',
                      if (((t['size'] as int?) ?? 0) > 0) plural(t['size'] as int, 'student'),
                    ].join(' · '),
                    chevron: true,
                    onTap: () => openStream(context, hexOf(t['stream'])),
                  ),
              ],
            ),
            if (weekly > 0) Padding(padding: const EdgeInsets.only(top: 10, left: 4), child: Text('$weekly lessons a week in all', style: Ex.text(size: 13, color: kMuted))),
          ],
        );
      },
    );
  }
}

// ---------- Timetable ----------

class PersonTimetable extends StatelessWidget {
  const PersonTimetable({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<TtBook?>(
      tables: const {'slots', 'periods', 'timetables', 'allocations', 'streams', 'subjects', 'teachers', 'users', 'joints', 'joint_members', 'joint_classes', 'grades', 'settings'},
      query: (db, s) {
        final t = db.first('SELECT id FROM timetables WHERE status = 1 ORDER BY updated DESC LIMIT 1');
        return t == null ? null : TtBook.load(db, hexOf(t['id']), weekdays: teachingWeekdays(readDays(db)));
      },
      builder: (context, book) {
        if (book == null) return const PersonEmpty('The school has no published timetable yet.');
        // someone who may not read the whole timetable sees their own lessons and nothing else
        final shown = s.access.wholeTimetable() ? book : (user == s.me ? book.only(teacher: s.me) : null);
        if (shown == null) return const PersonEmpty('The timetable of others is not for you to see.');
        final layout = teacherLayout(shown, user);
        if (layout.rows.isEmpty || shown.lessons.where((l) => l.teachers.contains(user)).isEmpty) return const PersonEmpty('No lessons in the published timetable.');
        final n = shown.lessons.where((l) => l.teachers.contains(user)).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 10), child: Text('${shown.termName ?? 'Timetable'} · ${plural(n, 'lesson')} a week', style: Ex.text(size: 13, color: kMuted))),
            TtGridBox(book: shown, layout: layout, kind: TtViewKind.teacher),
          ],
        );
      },
    );
  }
}

// ---------- Work ----------

/// What a teacher has set, and what is still to mark or to enter: the work of their classes, and the exam papers of their subjects.
class PersonWork extends StatelessWidget {
  const PersonWork({super.key, required this.user});
  final String user;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<TeacherWork>(
      tables: const {'allocations', 'assessments', 'homeworks', 'results', 'placements', 'streams', 'subjects', 'papers', 'exams', 'coverage', 'topics', 'grades', 'sheets', 'meetings'},
      query: (db, s) => readTeacherWork(db, user),
      builder: (context, w) {
        if (w.topics.isEmpty && w.work.isEmpty && w.papers.isEmpty && w.lessons == 0) return const PersonEmpty('No work set and no exam marks to give.');
        final owing = [for (final x in w.work) if (x.owed > 0) x];
        final rest = [for (final x in w.work) if (x.owed == 0) x];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (w.papers.isNotEmpty)
              Group(
                title: 'Exam marks to give',
                count: w.papers.where((p) => p.owed > 0).length,
                top: 6,
                empty: 'All exam marks are in.',
                children: [
                  for (final p in w.papers)
                    Item(
                      icon: LucideIcons.fileText,
                      tint: p.owed > 0 ? Tint.amber : Tint.teal,
                      title: '${p.subject} · ${p.stream}',
                      meta: p.exam,
                      right: p.owed > 0 ? '${p.owed} to give' : 'Done',
                      rightTint: p.owed > 0 ? Tint.amber : Tint.teal,
                    ),
                ],
              ),
            if (owing.isNotEmpty)
              Group(
                title: 'Still to mark',
                count: owing.length,
                top: w.papers.isEmpty ? 6 : 18,
                children: [for (final x in owing) _workItem(context, s, x)],
              ),
            if (rest.isNotEmpty)
              Group(
                title: 'Set and marked',
                count: rest.length,
                top: w.papers.isEmpty && owing.isEmpty ? 6 : 18,
                children: [for (final x in rest.take(12)) _workItem(context, s, x)],
              ),
            if (w.lessons > 0)
              Group(
                title: 'Lessons taught',
                count: w.lessons,
                top: 18,
                children: [for (final l in w.lastLessons) Item(icon: LucideIcons.video, title: l.stream, meta: date(l.at))],
              ),
            if (w.topics.any((t) => t.total > 0))
              Group(
                title: 'Topics covered',
                top: 18,
                children: [
                  for (final t in w.topics.where((t) => t.total > 0))
                    Item(
                      icon: Icons.donut_large_outlined,
                      title: '${t.subject} · ${t.stream}',
                      meta: '${t.covered} of ${plural(t.total, 'topic')} covered by the work set',
                      right: '${(100 * t.covered / t.total).round()}%',
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _workItem(BuildContext context, SchoolCtx s, TeacherPiece x) => Item(
    icon: x.homework ? LucideIcons.house : LucideIcons.clipboardCheck,
    title: x.title,
    meta: [x.subject, x.stream, if (x.due != null) 'due ${date(x.due!)}'].join(' · '),
    right: x.owed > 0 ? '${x.owed} to mark' : 'All marked',
    rightTint: x.owed > 0 ? Tint.amber : Tint.teal,
  );
}

class TeacherPiece {
  TeacherPiece(this.id, this.homework, this.title, this.subject, this.stream, this.due, this.size, this.got);
  final String id, title, subject, stream;
  final bool homework;
  final int? due;
  final int size, got;
  int get owed => (size - got).clamp(0, size);
}

class TeacherPaper {
  TeacherPaper(this.exam, this.subject, this.stream, this.size, this.got);
  final String exam, subject, stream;
  final int size, got;
  int get owed => (size - got).clamp(0, size);
}

class TeacherTopics {
  TeacherTopics(this.subject, this.stream, this.covered, this.total);
  final String subject, stream;
  final int covered, total;
}

class TeacherWork {
  TeacherWork(this.work, this.papers, this.topics, {this.lessons = 0, this.lastLessons = const []});
  final List<TeacherPiece> work;
  final List<TeacherPaper> papers;
  final List<TeacherTopics> topics;

  /// Live lessons they have taught (an online school), and the latest few: class and when.
  final int lessons;
  final List<({String stream, int at})> lastLessons;
}

/// The work of a teacher's classes from the rows on this device: work set (not drafts) with how many students have a mark; exam papers
/// of their subjects in exams that are open for marks; and for each subject and class the topics their work covers.
TeacherWork readTeacherWork(Db db, String user) {
  final id = bytesOf(user);
  final work = <TeacherPiece>[];
  for (final r in db.select(
    '''SELECT x.id, x.hw, x.title, x.due, x.created, sj.name AS subject, a.stream,
              (SELECT count(*) FROM placements pl WHERE pl.stream = a.stream AND pl."left" IS NULL) AS size,
              (SELECT count(*) FROM results r JOIN placements pl ON pl.student = r.student AND pl.stream = a.stream AND pl."left" IS NULL WHERE r.item = x.id AND r.status > 0) +
              (SELECT count(*) FROM absences b JOIN placements pl ON pl.student = b.student AND pl.stream = a.stream AND pl."left" IS NULL WHERE b.item = x.id AND NOT EXISTS (SELECT 1 FROM results r WHERE r.item = x.id AND r.student = b.student AND r.status > 0)) AS got
       FROM (SELECT id, 0 AS hw, title, due, created, allocation, accepted, shared FROM assessments UNION ALL SELECT id, 1 AS hw, title, due, created, allocation, accepted, shared FROM homeworks) x
       JOIN allocations a ON a.id = x.allocation JOIN subjects sj ON sj.id = a.subject
       WHERE a.teacher = ? AND $openClass AND NOT (x.accepted IS NULL AND x.shared IS NOT NULL)
       ORDER BY coalesce(x.due, x.created) DESC LIMIT 60''',
    [id],
  )) {
    work.add(TeacherPiece(hexOf(r['id']), r['hw'] == 1, (r['title'] as String?) ?? 'Work', r['subject'] as String, streamName(db, hexOf(r['stream'])), r['due'] as int?, r['size'] as int, r['got'] as int));
  }
  final papers = <TeacherPaper>[];
  for (final r in db.select(
    '''SELECT e.name AS exam, sj.name AS subject, a.stream,
              (SELECT count(*) FROM placements pl WHERE pl.stream = a.stream AND pl."left" IS NULL) AS size,
              (SELECT count(*) FROM results r JOIN placements pl ON pl.student = r.student AND pl.stream = a.stream AND pl."left" IS NULL WHERE r.item = p.id) AS got
       FROM allocations a JOIN streams st ON st.id = a.stream JOIN papers p ON p.grade = st.grade AND p.subject = a.subject JOIN exams e ON e.id = p.exam JOIN subjects sj ON sj.id = a.subject
       WHERE a.teacher = ? AND $openClass AND e.status IN (2, 3) AND coalesce(e.kind, 0) != 2 AND coalesce(e.type, 0) IN (0, 1)
       ORDER BY e.starts DESC, sj.name LIMIT 60''',
    [id],
  )) {
    papers.add(TeacherPaper(r['exam'] as String, r['subject'] as String, streamName(db, hexOf(r['stream'])), r['size'] as int, r['got'] as int));
  }
  final topics = <TeacherTopics>[];
  for (final r in db.select(
    '''SELECT sj.name AS subject, a.stream,
              (SELECT count(*) FROM topics t WHERE t.subject = a.subject) AS total,
              (SELECT count(DISTINCT c.item) FROM coverage c WHERE c.homework IN (SELECT id FROM homeworks WHERE allocation = a.id UNION SELECT id FROM assessments WHERE allocation = a.id) AND c.item IN (SELECT id FROM topics t2 WHERE t2.subject = a.subject)) AS covered
       FROM allocations a JOIN subjects sj ON sj.id = a.subject WHERE a.teacher = ? AND $openClass ORDER BY sj.name''',
    [id],
  )) {
    topics.add(TeacherTopics(r['subject'] as String, streamName(db, hexOf(r['stream'])), r['covered'] as int, r['total'] as int));
  }
  final held = db.hasTable('meetings') ? db.count('SELECT count(*) FROM meetings WHERE teacher = ? AND ended IS NOT NULL', [id]) : 0;
  final last = held == 0
      ? const <({String stream, int at})>[]
      : [for (final r in db.select('SELECT stream, starts FROM meetings WHERE teacher = ? AND ended IS NOT NULL ORDER BY starts DESC LIMIT 5', [id])) (stream: streamName(db, hexOf(r['stream'])), at: r['starts'] as int)];
  return TeacherWork(work, papers, topics, lessons: held, lastLessons: last);
}

// ---------- Departments and specialties ----------

class PersonDepartments extends StatelessWidget {
  const PersonDepartments({super.key, required this.user, required this.name, required this.facts});
  final String user, name;
  final PersonFacts facts;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<({List<Map<String, Object?>> depts, int all, List<String> mine})>(
      tables: const {'assignments', 'departments', 'specialties'},
      query: (db, s) => (
        depts: db.select('SELECT d.id, d.name, a.head, a.deputy FROM assignments a JOIN departments d ON d.id = a.department WHERE a.staff = ? ORDER BY d.name', [bytesOf(user)]),
        all: db.count('SELECT count(*) FROM departments'),
        mine: specialtiesOf(db, bytesOf(user)),
      ),
      builder: (context, d) {
        final canAssign = s.access.anywhere('assignments', 'add') && d.all > d.depts.length && facts.p?['created'] != null;
        final maySpecialise = facts.isTeacher && maySetSpecialties(s, user);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Group(
              title: 'Departments',
              count: d.depts.length,
              top: 6,
              empty: 'Not in a department.',
              trailing: canAssign
                  ? DeptIcon(
                      tooltip: 'Add to departments',
                      icon: LucideIcons.building2,
                      onPressed: () {
                        final mine = {for (final dp in d.depts) hexOf(dp['id'])};
                        addToDepartments(context, user: user, name: name, choices: [for (final x in departmentsOf(s.db)) if (!mine.contains(x.id)) (id: x.id, name: x.name, path: departmentPath(s.db, x.id))]);
                      },
                    )
                  : null,
              children: [
                for (final dp in d.depts)
                  Item(
                    icon: Icons.apartment_outlined,
                    title: dp['name'] as String,
                    tag: rankTag(Rank.of(dp['head'], dp['deputy'])),
                    tagTint: rankTint(Rank.of(dp['head'], dp['deputy'])),
                    meta: switch (Rank.of(dp['head'], dp['deputy'])) {
                      Rank.head => 'Head of the department',
                      Rank.deputy => 'Deputy of the department',
                      Rank.member => 'Member of the department',
                    },
                    onTap: () {
                      final dept = hexOf(dp['id']), rank = Rank.of(dp['head'], dp['deputy']);
                      if (!mayRank(s, dept) && !(s.access.can('assignments', 'remove', [(scope: Scope.department, object: dept)]) && rank == Rank.member)) return;
                      departmentMember(context, user: user, name: name, dept: dept, deptName: dp['name'] as String, rank: rank);
                    },
                  ),
              ],
            ),
            if (facts.isTeacher)
              Group(
                title: 'Specialties',
                count: d.mine.length,
                top: 18,
                empty: 'None set: they can be chosen for any subject.',
                trailing: maySpecialise ? PlusButton(tooltip: 'Set specialties', icon: Icons.edit_outlined, onPressed: () => editSpecialties(context, user: user, name: name)) : null,
                children: [for (final n in d.mine) Item(icon: Icons.menu_book_outlined, title: n, meta: 'Trained to teach it, in every grade')],
              ),
          ],
        );
      },
    );
  }
}

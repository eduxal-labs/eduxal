// Grades inside a term (Geek, Dec 25): the school's grades and their classes, nothing about exams.
// Grades → a grade page with an "All" tab (the grade's numbers) and a tab per class (stream) →
// a class has Students and Subjects (who teaches what, + to assign a teacher) → a subject has
// Assessments and Assignments, each with its +. Topics for new work may come from this grade and
// the earlier grades of the same subject (classes_work.dart). Every add shows only to people the
// school lets do it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../timetable/bell_store.dart' show bellsForNewClass;
import '../ui/kit.dart';
import '../ui/lists.dart';
import 'boarding_data.dart';
import 'records_data.dart' show boardingOn;
import 'records_kit.dart' show pickFrom;
import 'students_actions.dart';
import '../ui/scope.dart';
import '../content/pages.dart' show LessonPage;
import '../content/store.dart' show ContentStore;
import 'academics.dart' show scopedTerm;
import 'classes.dart' as classes;
import 'classes_data.dart' show streamName, streamSize, Taught, classTables, subjectHasExams;
import 'classes_work.dart' show NewWorkPage;
import 'office_a_common.dart' show PlusButton;
import 'class_board.dart';
import 'class_exams.dart' show ClassExamsTab, GradeReportCards;
import 'grades_class.dart';
import 'specialties.dart' show chooseTeacher, specialtiesOf, specialtyWords, untrained;
import 'grades_stats.dart';
import '../analytics/ui/analysis_page.dart' show openAnalysis;
import '../analytics/ui/env.dart' show PageTab;
import 'work_edit.dart' show WorkMenu;
import 'subjects.dart' show TakesGridPage;

/// The year a term page is about (streams are per year); outside a term, this year.
int _yearOf(BuildContext context, Db db) {
  final t = scopedTerm(context);
  final y = t == null ? null : db.value('SELECT year FROM terms WHERE id = ?', [t.id]) as int?;
  return y ?? DateTime.now().year;
}

List<Place> _streamChain(String stream, String grade) => [(scope: Scope.stream, object: stream), (scope: Scope.grade, object: grade)];

class _Grade {
  _Grade(this.id, this.name, this.curriculum, this.streams, this.students);
  final String id;
  final String name;
  final String curriculum;
  final List<(String, String)> streams;
  final int students;
}

/// The Grades section of a term: grades that have classes that year, + to start another grade.
class GradesArea extends StatelessWidget {
  const GradesArea({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final year = _yearOf(context, s.db);
    return SchoolWatch<List<_Grade>>(
      tables: const {'grades', 'streams', 'placements', 'curriculums'},
      query: (db, s) {
        final out = <_Grade>[];
        for (final g in db.select(
          '''SELECT g.id, g.name, c.name AS cname FROM grades g LEFT JOIN curriculums c ON c.id = g.curriculum
            WHERE EXISTS (SELECT 1 FROM streams st WHERE st.grade = g.id AND st.year = ? AND st.closed IS NULL) ORDER BY c.name, g.position''',
          [year],
        )) {
          final streams = [
            for (final st in db.select('SELECT id, name FROM streams WHERE grade = ? AND year = ? AND closed IS NULL ORDER BY name', [g['id'], year]))
              (hexOf(st['id']), (st['name'] as String?) ?? ''),
          ];
          final n = db.count('SELECT count(*) FROM placements p JOIN streams st ON st.id = p.stream WHERE st.grade = ? AND st.year = ? AND p."left" IS NULL', [g['id'], year]);
          out.add(_Grade(hexOf(g['id']), (g['name'] as String?) ?? '', (g['cname'] as String?) ?? '', streams, n));
        }
        return out;
      },
      builder: (context, grades) {
        final canAdd = s.access.anywhere('streams', 'create');
        final curricula = {for (final g in grades) g.curriculum}.length;
        return SectionPage(
          fab: canAdd && grades.isNotEmpty && !isWide(context) ? AddFab(tooltip: 'Add a grade', onPressed: () => addGrade(context, year), make: const Make('grades')) : null,
          children: [
            ListPage(add: canAdd && grades.isNotEmpty ? AddAction('Add a grade', () => addGrade(context, year), make: const Make('grades'), icon: LucideIcons.layersPlus) : null, child: const SizedBox.shrink()),
            if (grades.isEmpty)
              EmptyPage(
                icon: Icons.school_outlined,
                title: 'No grades yet',
                body: canAdd ? 'Add a grade from the curricula the school follows.' : 'Grades show here once the school adds them.',
                addIcon: LucideIcons.layersPlus,
                addLabel: 'Add a grade',
                onAdd: canAdd ? () => addGrade(context, year) : null,
                make: const Make('grades'),
              ),
            for (final cur in {for (final g in grades) g.curriculum})
              Group(
                title: curricula > 1 ? cur : '',
                top: 12,
                children: [
                  for (final g in grades.where((x) => x.curriculum == cur))
                    Item(
                      icon: Icons.school_outlined,
                      title: g.name,
                      meta: '${g.streams.length == 1 ? g.streams.first.$2 : g.streams.map((x) => x.$2).join(', ')} · ${plural(g.students, 'student')}',
                      onTap: () => go(context, GradePage(grade: g.id, year: year)),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Starts a grade: picks one of the curricula's grades the school has no class in yet, then names
/// its first class (a grade lives in the school through its classes).
Future<void> addGrade(BuildContext context, int year) async {
  final s = School.of(context);
  final free = [
    for (final g in s.db.select(
      '''SELECT g.id, g.name, c.name AS cname FROM grades g LEFT JOIN curriculums c ON c.id = g.curriculum
        WHERE NOT EXISTS (SELECT 1 FROM streams st WHERE st.grade = g.id AND st.year = ? AND st.closed IS NULL) ORDER BY c.name, g.position''',
      [year],
    ))
      (hexOf(g['id']), g['name'] as String? ?? '', g['cname'] as String?),
  ];
  if (free.isEmpty) {
    toast(
      s.db.count('SELECT count(*) FROM grades') == 0
          ? 'The school has no curriculum yet. Eduxal adds one when the school is set up.'
          : 'Every grade of the school\'s curricula is already here.',
    );
    return;
  }
  final multi = {for (final f in free) f.$3}.length > 1;
  final grade = await pickOne<String>(context, title: 'Add a grade', options: [for (final f in free) (f.$1, f.$2, multi ? f.$3 : null)]);
  if (grade == null || !context.mounted) return;
  await addStream(context, grade, year, first: true);
}

/// Adds a class (stream) to a grade.
Future<void> addStream(BuildContext context, String grade, int year, {bool first = false}) async {
  final s = School.of(context);
  final gname = (s.db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(grade)]) as String?) ?? 'the grade';
  var name = '';
  final ok = await openForm(
    context,
    title: first ? 'Add $gname' : 'Add a class to $gname',
    intro: first ? 'Name its first class. Add more classes from the grade page.' : null,
    submit: 'Add',
    fields: [
      const FieldSpec('name', 'Class name', required: true, placeholder: 'Blue, Red, A …', max: 30),
    ],
    onSubmit: (v) async {
      name = v.text('name')!.trim();
      if (s.db.count('SELECT count(*) FROM streams WHERE grade = ? AND year = ? AND closed IS NULL AND lower(name) = lower(?)', [bytesOf(grade), year, name]) > 0) {
        throw ApiError(409, 'name_taken', '$gname already has a class called $name.');
      }
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      // a new class takes the bell times of its grade, or of the first grade that has some
      final sch = bellsForNewClass(s.db, grade);
      s.sync.act(
        'streams',
        'create',
        StreamsCreate(id: id, grade: bytesOf(grade), name: name, year: Int64(year), schedule: sch == null ? null : bytesOf(sch)),
        what: 'Add the class $gname $name',
        local: (l) =>
            l.put('streams', {'id': id, 'grade': bytesOf(grade), 'name': name, 'year': year, 'schedule': sch == null ? null : bytesOf(sch), 'created': now, 'updated': now}),
      );
    },
  );
  if (ok) done(first ? '$gname added with the class $name.' : 'Class $name added.', offline: !s.sync.online);
}

/// One grade: an "All" tab with the grade's numbers and a tab per class.
class GradePage extends StatefulWidget {
  const GradePage({super.key, required this.grade, required this.year, this.stream, this.inner = 'students'});
  final String grade;
  final int year;
  final String? stream;

  /// The class tab to open on: students, subjects or attendance.
  final String inner;
  @override
  State<GradePage> createState() => _GradePageState();
}

class _GradePageState extends State<GradePage> {
  late String _tab = widget.stream ?? 'all';
  late String _inner = widget.inner;

  @override
  void initState() {
    super.initState();
    // a link that asks for a tab opens on it; otherwise the class opens on the tab it was left on
    if (widget.stream != null && widget.inner != 'students') classTabMemory[widget.stream!] = widget.inner;
  }

  String _innerFor(String stream) => classTabMemory[stream] ?? _inner;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final g = bytesOf(widget.grade);
    return SchoolWatch<({String name, List<(String, String)> streams, int students, int subjects})>(
      tables: const {'grades', 'streams', 'placements', 'allocations'},
      query: (db, s) {
        final streams = [
          for (final st in db.select('SELECT id, name FROM streams WHERE grade = ? AND year = ? AND closed IS NULL ORDER BY name', [g, widget.year]))
            (hexOf(st['id']), (st['name'] as String?) ?? ''),
        ];
        final cur = streams.any((x) => x.$1 == _tab) ? bytesOf(_tab) : null;
        return (
          name: (db.value('SELECT name FROM grades WHERE id = ?', [g]) as String?) ?? 'Grade',
          streams: streams,
          students: cur == null ? 0 : db.count('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [cur]),
          subjects: cur == null ? 0 : db.count('SELECT count(*) FROM allocations WHERE stream = ?', [cur]),
        );
      },
      builder: (context, d) {
        final tab = d.streams.any((x) => x.$1 == _tab) ? _tab : 'all';
        final a = s.access;
        final canAddStream = a.can('streams', 'create', [(scope: Scope.grade, object: widget.grade)]);
        final chain = tab == 'all' ? const <Place>[] : _streamChain(tab, widget.grade);
        final canAllocate = tab != 'all' && a.can('allocations', 'allocate', chain);
        final canPlace = tab != 'all' && (a.can('placements', 'place', chain) || a.anywhere('students', 'admit'));
        final canCloseGrade = d.streams.isNotEmpty && d.streams.every((st) => canCloseStream(a, st.$1, widget.grade));
        final canClose = tab != 'all' && canCloseStream(a, tab, widget.grade);
        final inner = _innerFor(tab);
        final tabs = Segments<String>(items: [('all', 'All'), for (final st in d.streams) (st.$1, st.$2)], value: tab, onChanged: (v) => setState(() => _tab = v));
        final addStreamButton = MakeAnchor(
          make: Make('streams', context: {'grade': widget.grade}),
          onManual: () => addStream(context, widget.grade, widget.year),
          manualTip: 'Add a class to ${d.name}',
          builder: (c, press) => IconButton.outlined(tooltip: 'Add a class to ${d.name}', onPressed: press, icon: const Icon(LucideIcons.layersPlus, size: 20)),
        );
        void addStudents() => go(context, AddStudentsPage(stream: tab));
        void addSub() => addSubject(context, stream: tab, grade: widget.grade);
        final header = Row(
          children: [
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: tabs),
            ),
            if (canAddStream) Padding(padding: const EdgeInsets.only(left: 8), child: addStreamButton),
          ],
        );
        // one round + for the tab that adds, and only once its list has something (an empty list
        // carries its own + button)
        final fab = isWide(context) || tab == 'all'
            ? null
            : inner == 'students' && canPlace && d.students > 0
            ? AddFab(tooltip: 'Add students', onPressed: addStudents, make: Make('students', context: {'stream': tab}))
            : inner == 'subjects' && canAllocate && d.subjects > 0
            ? AddFab(tooltip: 'Add a subject', onPressed: addSub, make: Make('subjects_teachers', context: {'stream': tab}))
            : null;
        final Widget content = tab == 'all'
            ? SectionPage(
                children: [
                  header,
                  const SizedBox(height: 6),
                  TabBody(
                    id: tab,
                    child: GradeStatsView(
                      grade: widget.grade,
                      streams: d.streams,
                      onOpen: (st) => setState(() => _tab = st),
                      onAddClass: canAddStream ? () => addStream(context, widget.grade, widget.year) : null,
                    ),
                  ),
                  GradeReportCards(grade: widget.grade, term: scopedTerm(context)?.id),
                ],
              )
            : _StreamTab(
                key: ValueKey(tab),
                grade: widget.grade,
                stream: tab,
                tab: inner,
                header: header,
                fab: fab,
                onTab: (v) {
                  classTabMemory[tab] = v;
                  setState(() => _inner = v);
                },
                onAddStudents: canPlace ? addStudents : null,
                onAddSubject: canAllocate ? addSub : null,
              );
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 4,
            leadingWidth: 62,
            leading: const Center(child: BackSquare(size: 40)),
            title: Text(d.name, style: Ex.heading(size: 17)),
            actions: [
              IconButton(
                tooltip: 'Analysis of the exams',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => openAnalysis(context, grade: widget.grade, cls: tab == 'all' ? null : tab),
                icon: const Icon(LucideIcons.chartLine, size: 21),
              ),
              if (canClose || canCloseGrade)
                ExMenu<String>(
                  tooltip: 'More',
                  onSelected: (v) async {
                    if (v == 'stream') {
                      if (await deleteStream(context, tab) && mounted) setState(() => _tab = 'all');
                    } else if (v == 'grade') {
                      if (await deleteGrade(context, widget.grade, widget.year) && context.mounted) Navigator.of(context).maybePop();
                    }
                  },
                  items: [
                    // One word per item: a "Delete" heading, then what goes.
                    const ExMenuItem<String>.header('Delete'),
                    if (canClose)
                      ExMenuItem('stream', 'Class', danger: true),
                    if (canCloseGrade)
                      ExMenuItem('grade', 'Grade', danger: true),
                  ],
                ),
              const SizedBox(width: 6),
            ],
          ),
          body: content,
        );
      },
    );
  }
}

class _StreamTab extends StatelessWidget {
  const _StreamTab({super.key, required this.grade, required this.stream, required this.tab, required this.onTab, required this.header, this.fab, this.onAddStudents, this.onAddSubject});
  final String grade;
  final String stream;
  final String tab;
  final ValueChanged<String> onTab;

  /// The grade's class tabs, above the board.
  final Widget header;
  final Widget? fab;
  final VoidCallback? onAddStudents;
  final VoidCallback? onAddSubject;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final st = bytesOf(stream);
    return SchoolWatch<({List<Map<String, Object?>> students, List<Map<String, Object?>> subjects, ClassBoardData board})>(
      tables: {...classTables, 'placements', 'students', 'subjects', 'allocations', 'users', 'streams'},
      query: (db, s) => (
        students: db.select(
          'SELECT st.id, st.name, st.number, st.photo, st.gender, $boarderSql AS boarder, (SELECT count(*) FROM guardians g JOIN memberships m ON m.user = g.user AND m.status = 1 WHERE g.student = st.id) AS inapp '
          'FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name',
          [st],
        ),
        // only the subjects this class takes (added with +), not every subject of the grade
        subjects: db.select(
          'SELECT sub.id, sub.name, a.id AS allocation, a.weekly, u.name AS teacher FROM allocations a '
          'JOIN subjects sub ON sub.id = a.subject LEFT JOIN users u ON u.id = a.teacher WHERE a.stream = ? ORDER BY sub.position',
          [st],
        ),
        board: ClassBoardData.load(s, stream),
      ),
      builder: (context, v) {
        final a = s.access;
        final wide = isWide(context);
        final klass = streamName(s.db, stream);
        final classChain = _streamChain(stream, grade);
        final students = v.students.isEmpty
            ? EmptyPage(
                icon: Icons.groups_outlined,
                title: 'No students in $klass yet',
                body: onAddStudents == null
                    ? 'Students show here once the school adds them to this class.'
                    : 'Add students who have no class yet, or admit a new one straight into it.',
                addIcon: LucideIcons.userPlus,
                addLabel: 'Add students',
                onAdd: onAddStudents,
                make: Make('students', context: {'stream': stream}),
              )
            : ManagedList<Map<String, Object?>>(
                id: 'class-students-$stream',
                what: 'students',
                specs: [
                  const FilterSpec('gender', 'Gender', [('0', 'Boys'), ('1', 'Girls')]),
                  if (boardingOn(s.db)) const FilterSpec('lodging', 'Day or boarding', [('day', 'Day scholars'), ('boarder', 'Boarders')]),
                  const FilterSpec('app', 'Guardians', [('none', 'None in the app')]),
                ],
                rowsFor: (f) => [
                  for (final p in v.students)
                    if ((f['gender'] == null || '${p['gender']}' == f['gender']) &&
                        (f['lodging'] == null || (f['lodging'] == 'boarder') == (p['boarder'] == 1)) &&
                        (f['app'] != 'none' || p['inapp'] == 0))
                      p,
                ],
                keyOf: (p) => hexOf(p['id']),
                actions: [
                  if (a.anywhere('placements', 'move'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.arrowRightLeft,
                      label: 'Move to a class',
                      done: 'moved',
                      reason: (p) => a.can('placements', 'move', [...classChain, (scope: Scope.student, object: hexOf(p['id']))]) ? null : 'you may not move ${(p['name'] as String).split(' ').first}',
                      batch: (rows) async {
                        final year = s.db.value('SELECT year FROM streams WHERE id = ?', [st]);
                        final choices = [
                          for (final r in s.db.select('SELECT s.id FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL AND s.subject IS NULL AND s.year = ? AND s.id != ? ORDER BY g.position, s.name', [year, st])) hexOf(r['id']),
                        ];
                        if (choices.isEmpty) return 'there is no other class this year';
                        final to = await pickFrom(context, title: 'Move to which class', items: [for (final c in choices) (c, streamName(s.db, c), null)]);
                        if (to == null) return 'cancelled';
                        for (final p in rows) {
                          placeInClass(s, hexOf(p['id']), p['name'] as String, stream, to);
                        }
                        return null;
                      },
                    ),
                  if (a.anywhere('placements', 'end'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.logOut,
                      label: 'Take out of the class',
                      danger: true,
                      done: 'taken out',
                      reason: (p) => a.can('placements', 'end', [...classChain, (scope: Scope.student, object: hexOf(p['id']))]) ? null : 'you may not take ${(p['name'] as String).split(' ').first} out',
                      ask: BulkAsk(title: 'Take out of $klass?', yes: 'Remove', names: (p) => p['name'] as String),
                      run: (p) async {
                        endPlacement(s, stream, hexOf(p['id']), p['name'] as String);
                        return null;
                      },
                    ),
                ],
                builder: (context, rows, sel) => Group(
                  title: '',
                  top: 12,
                  empty: 'No student matches.',
                  trailing: onAddStudents != null && wide ? PlusButton(tooltip: 'Add students', onPressed: onAddStudents!, make: Make('students', context: {'stream': stream})) : null,
                  children: [
                    for (final p in rows)
                      SelectableItem(
                        id: hexOf(p['id']),
                        item: Item(
                          icon: Icons.person_outline,
                          leading: PersonPhoto(kind: PersonKind.student, id: hexOf(p['id']), name: (p['name'] as String?) ?? '', stamp: p['photo'] as int?, size: 36),
                          title: (p['name'] as String?) ?? '',
                          meta: 'Admission ${p['number']}',
                          trailing: rowMenu([
                            if (a.can('placements', 'move', [...classChain, (scope: Scope.student, object: hexOf(p['id']))])) ('move', 'Move', false),
                            if (a.can('placements', 'end', [...classChain, (scope: Scope.student, object: hexOf(p['id']))])) ('out', 'Remove', true),
                          ], (v) => v == 'move' ? moveToClass(context, stream, hexOf(p['id'])) : takeOutOfClass(context, stream, hexOf(p['id']))),
                          onTap: () => classes.openStudent(context, hexOf(p['id']), stream: stream),
                        ),
                      ),
                  ],
                ),
              );
        final subjects = v.subjects.isEmpty
            ? EmptyPage(
                icon: Icons.menu_book_outlined,
                title: 'No subjects yet',
                body: onAddSubject == null
                    ? 'Subjects show here once the school gives them to this class.'
                    : 'Add the subjects $klass takes from its curriculum, each with its teacher.',
                addIcon: LucideIcons.bookPlus,
                addLabel: 'Add a subject',
                onAdd: onAddSubject,
                make: Make('subjects_teachers', context: {'stream': stream}),
              )
            : ManagedList<Map<String, Object?>>(
                id: 'class-subjects-$stream',
                what: 'subjects',
                specs: const [FilterSpec('teacher', 'Teacher', [('none', 'No teacher yet'), ('set', 'Has a teacher')])],
                rowsFor: (f) => [
                  for (final sub in v.subjects)
                    if (f['teacher'] == null || (f['teacher'] == 'none') == (sub['teacher'] == null)) sub,
                ],
                keyOf: (sub) => hexOf(sub['allocation']),
                actions: [
                  if (a.can('allocations', 'teacher', classChain))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.userRoundPen,
                      label: 'Reassign',
                      done: 'reassigned',
                      batch: (rows) async {
                        final teachers = s.db.select('SELECT t.user, u.name FROM teachers t JOIN users u ON u.id = t.user LEFT JOIN staff sf ON sf.user = t.user WHERE sf.status IS NULL OR sf.status = 0 ORDER BY u.name');
                        if (teachers.isEmpty) return 'the school has no teacher yet';
                        final pick = await pickFrom(context, title: 'Who teaches these', items: [
                          // those trained for all of the chosen subjects first, and marked
                          for (final fit in const [true, false])
                            for (final t in teachers)
                              if (rows.every((sub) => specialtiesOf(s.db, t['user']!).contains(sub['name'])) == fit)
                                (hexOf(t['user']), t['name'] as String, fit ? 'Trained for ${rows.length == 1 ? rows.first['name'] : 'all of these'}' : (specialtiesOf(s.db, t['user']!).isEmpty ? null : specialtyWords(specialtiesOf(s.db, t['user']!)))),
                        ]);
                        if (pick == null) return 'cancelled';
                        // a teacher trained for other subjects is allowed, after a plain warning
                        final notTrained = [for (final sub in rows) if (untrained(s.db, bytesOf(pick), sub['name'] as String)) sub['name'] as String];
                        if (notTrained.isNotEmpty && context.mounted) {
                          final yes = await confirm(context, title: 'Not trained for ${notTrained.take(3).join(', ')}${notTrained.length > 3 ? ' and ${notTrained.length - 3} more' : ''}', body: 'They are trained for other subjects. You can still choose them.', yes: 'Choose anyway');
                          if (!yes) return 'cancelled';
                        }
                        final who = (s.db.value('SELECT name FROM users WHERE id = ?', [bytesOf(pick)]) as String?) ?? 'The teacher';
                        for (final sub in rows) {
                          reassignNow(s, hexOf(sub['allocation']), pick, '$who teaches ${sub['name']} in $klass');
                        }
                        return null;
                      },
                    ),
                  if (a.can('allocations', 'remove', classChain))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.trash2,
                      label: 'Remove',
                      danger: true,
                      done: 'removed',
                      reason: (sub) => subjectWork(s.db, hexOf(sub['allocation'])) > 0 ? 'already has work: change its teacher instead' : null,
                      ask: BulkAsk(title: 'Take these off $klass?', yes: 'Remove', names: (sub) => sub['name'] as String),
                      run: (sub) async {
                        removeSubjectNow(s, hexOf(sub['allocation']), sub['name'] as String, klass);
                        return null;
                      },
                    ),
                ],
                builder: (context, rows, sel) => Group(
                  title: '',
                  top: 12,
                  empty: 'No subject matches.',
                  trailing: onAddSubject != null && wide ? PlusButton(tooltip: 'Add a subject', onPressed: onAddSubject!, make: Make('subjects_teachers', context: {'stream': stream})) : null,
                  children: [
                    for (final sub in rows)
                      SelectableItem(
                        id: hexOf(sub['allocation']),
                        item: Item(
                          icon: Icons.menu_book_outlined,
                          tint: sub['teacher'] == null ? Tint.amber : Tint.ink,
                          title: (sub['name'] as String?) ?? '',
                          meta: [sub['teacher'] ?? 'No teacher yet', if (((sub['weekly'] as int?) ?? 0) > 0) '${plural(sub['weekly'] as int, 'lesson')} a week'].join(' · '),
                          trailing: rowMenu(
                            [
                              if (a.can('allocations', 'teacher', classChain)) ('teacher', 'Reassign', false),
                              if (a.can('allocations', 'remove', classChain)) ('remove', 'Remove', true),
                            ],
                            (v) => v == 'teacher' ? assignTeacher(context, stream: stream, grade: grade, subject: hexOf(sub['id'])) : removeSubject(context, hexOf(sub['allocation'])),
                          ),
                          onTap: () => go(context, SubjectPage(allocation: hexOf(sub['allocation']))),
                        ),
                      ),
                    // the optional subjects of the grade and who takes them: a grid of students by subjects
                    if (a.anywhere('takes', 'choose') && s.db.count('SELECT count(*) FROM subjects WHERE optional = 1 AND grade = ?', [bytesOf(grade)]) > 0)
                      Item(icon: Icons.tune_outlined, title: 'Who takes what', meta: 'The optional subjects of each student', chevron: true, onTap: () => go(context, TakesGridPage(stream: stream))),
                  ],
                ),
              );
        final inner = switch (tab) {
          'exams' => ClassExamsTab(stream: stream, term: scopedTerm(context) == null ? null : hexOf(scopedTerm(context)!.id)),
          'subjects' => subjects,
          'attendance' => AttendanceTab(stream: stream),
          _ => students,
        };
        return ClassScroll(
          fab: fab,
          top: [
            header,
            const SizedBox(height: 12),
            ClassBoard(
              data: v.board,
              stream: stream,
              extra: const BoardExtra(),
              go: BoardGo(
                students: () => onTab('students'),
                attendance: () => onTab('attendance'),
                mastery: () => onTab('subjects'),
                compare: () => onTab('students'),
                average: a.officeAreas.any((x) => x.key == 'exams') ? () => s.openSection('exams') : null,
              ),
            ),
            const SizedBox(height: 6),
          ],
          tabs: ClassTabs(tabs: const [('students', 'Students'), ('exams', 'Exams'), ('subjects', 'Subjects'), ('attendance', 'Attendance')], value: tab, onChanged: onTab),
          body: TabBody(id: tab, child: inner),
        );
      },
    );
  }
}

/// Gives a subject of a class to a teacher (or changes its teacher).
Future<void> assignTeacher(BuildContext context, {required String stream, required String grade, String? subject}) async {
  final s = School.of(context);
  final st = bytesOf(stream);
  final subjects = [
    for (final r in s.db.select(
      'SELECT sub.id, sub.name, a.id AS allocation, a.teacher FROM subjects sub LEFT JOIN allocations a ON a.subject = sub.id AND a.stream = ? WHERE sub.grade = ? ORDER BY sub.position',
      [st, bytesOf(grade)],
    ))
      (hexOf(r['id']), (r['name'] as String?) ?? '', r['allocation'] == null ? null : hexOf(r['allocation']), r['teacher'] == null ? null : hexOf(r['teacher'])),
  ];
  if (subjects.isEmpty) return toast('The curriculum lists no subjects for this grade.', bad: true);
  if (s.db.count('SELECT count(*) FROM teachers') == 0) return toast('Add a teacher to the school first (Staff).', bad: true);
  final klass = streamName(s.db, stream);
  // the subject first; then the teacher, from a list that puts the teachers trained for it first (specialties.dart)
  String? picked;
  final ok = await openForm(
    context,
    title: 'Assign a teacher · $klass',
    submit: 'Next',
    fields: [
      FieldSpec(
        'subject',
        'Subject',
        type: FieldType.select,
        required: true,
        value: subject ?? subjects.firstWhere((x) => x.$3 == null, orElse: () => subjects.first).$1,
        options: [for (final x in subjects) (x.$1, x.$3 == null ? x.$2 : '${x.$2} (change teacher)')],
      ),
    ],
    onSubmit: (v) async => picked = v.text('subject'),
  );
  if (!ok || picked == null || !context.mounted) return;
  final sub = subjects.firstWhere((x) => x.$1 == picked);
  final teacher = await chooseTeacher(context, subject: sub.$2, title: 'Who teaches it', current: sub.$4);
  if (teacher == null) return;
  final who = s.db.value('SELECT name FROM users WHERE id = ?', [bytesOf(teacher)]) as String? ?? 'The teacher';
  if (sub.$3 != null) {
    s.sync.act(
      'allocations',
      'teacher',
      AllocationsTeacher(id: bytesOf(sub.$3!), teacher: bytesOf(teacher)),
      what: '$who teaches ${sub.$2} in $klass',
      local: (l) => l.put('allocations', {'id': bytesOf(sub.$3!), 'teacher': bytesOf(teacher)}),
    );
  } else {
    final id = newId();
    s.sync.act(
      'allocations',
      'allocate',
      AllocationsAllocate(id: id, stream: st, subject: bytesOf(sub.$1), teacher: bytesOf(teacher), weekly: Int64.ZERO, doubles: Int64(0)),
      what: '$who teaches ${sub.$2} in $klass',
      local: (l) => l.put('allocations', {
        'id': id,
        'stream': st,
        'subject': bytesOf(sub.$1),
        'teacher': bytesOf(teacher),
        'weekly': 0,
        'doubles': 0,
        'created': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }
  done('Teacher assigned.', offline: !s.sync.online);
}

/// One subject of one class: its assessments and assignments, each with its +.
class SubjectPage extends StatefulWidget {
  const SubjectPage({super.key, required this.allocation, this.tab = 'topics'});
  final String allocation;
  final String tab;
  @override
  State<SubjectPage> createState() => _SubjectPageState();
}

class _SubjectPageState extends State<SubjectPage> {
  late String _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final al = bytesOf(widget.allocation);
    final term = scopedTerm(context);
    final from = term?.starts ?? 0;
    final to = term?.ends ?? 1 << 52;
    return SchoolWatch<({Map<String, Object?>? a, List<Map<String, Object?>> tests, List<Map<String, Object?>> homeworks})>(
      tables: const {'allocations', 'assessments', 'homeworks', 'results', 'subjects', 'streams', 'users'},
      query: (db, s) => (
        a: db.first(
          'SELECT a.*, sub.name AS sname, sub.grade, u.name AS teacher FROM allocations a JOIN subjects sub ON sub.id = a.subject LEFT JOIN users u ON u.id = a.teacher WHERE a.id = ?',
          [al],
        ),
        tests: db.select(
          '''SELECT x.*, (SELECT count(*) FROM results r WHERE r.item = x.id) AS got FROM assessments x
             WHERE x.allocation = ? AND x.created BETWEEN ? AND ? ORDER BY coalesce(x.due, x.created) DESC''',
          [al, from, to],
        ),
        homeworks: db.select(
          '''SELECT x.*, (SELECT count(*) FROM results r WHERE r.item = x.id) AS got FROM homeworks x
             WHERE x.allocation = ? AND x.created BETWEEN ? AND ? ORDER BY coalesce(x.due, x.created) DESC''',
          [al, from, to],
        ),
      ),
      builder: (context, v) {
        final row = v.a;
        if (row == null) {
          return const DrillPage(
            title: 'Subject',
            children: [Note('This subject is no longer on this device.', tint: Tint.muted)],
          );
        }
        final stream = hexOf(row['stream']);
        final grade = hexOf(row['grade']);
        final chain = [(scope: Scope.subject, object: hexOf(row['subject'])), ..._streamChain(stream, grade)];
        final marked = subjectHasExams(s.db, hexOf(row['subject']));
        final canTest = marked && s.access.can('assessments', 'create', chain);
        final canHw = marked && s.access.can('homeworks', 'set', chain);
        final size = streamSize(s.db, stream, allocation: widget.allocation);
        final klass = streamName(s.db, stream);
        final subject = (row['sname'] as String?) ?? 'Subject';
        final taught = Taught(widget.allocation, stream, hexOf(row['subject']), subject, klass, size);
        // Marks of students who stopped the subject are among the results, so they are among the students too.
        final takes = takersOf(s.db, widget.allocation);
        int stoppedWith(Object? item) => takes == null ? 0 : s.db.select('SELECT student FROM results WHERE item = ?', [item]).where((r) => !takes(hexOf(r['student']))).length;
        void add() => go(context, NewWorkPage(homework: _tab == 'assignments', allocation: widget.allocation, given: taught));
        final canAdd = _tab == 'topics'
            ? false
            : _tab == 'assignments'
            ? canHw
            : canTest;
        Widget list(List<Map<String, Object?>> rows, bool homework) => Group(
          title: '',
          top: 12,
          empty: homework ? 'No assignments this term yet.' : 'No assessments this term yet.',
          children: [
            for (final w in rows)
              Item(
                icon: homework ? Icons.assignment_outlined : Icons.description_outlined,
                title: (w['title'] as String?) ?? '',
                meta: [if (w['accepted'] == null && w['shared'] != null) 'Draft', if (w['due'] != null) 'Due ${date(w['due'] as int)}', '${w['marks']} marks', '${w['got']} of ${size + stoppedWith(w['id'])} results'].join(' · '),
                onTap: () => classes.openWork(context, hexOf(w['id'])),
                trailing: WorkMenu(id: hexOf(w['id'])),
              ),
          ],
        );
        final workMake = Make(_tab == 'assignments' ? 'homework' : 'assessments', context: {'stream': stream});
        final addButton = MakeAnchor(
          make: workMake,
          onManual: add,
          manualTip: _tab == 'assignments' ? 'New assignment' : 'New assessment',
          builder: (c, press) => IconButton.outlined(tooltip: _tab == 'assignments' ? 'New assignment' : 'New assessment', onPressed: press, icon: const Icon(Icons.add, size: 20)),
        );
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 4,
            leadingWidth: 62,
            leading: const Center(child: BackSquare(size: 40)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$subject · $klass', style: Ex.heading(size: 17)),
                Text(row['teacher'] == null ? 'No teacher yet' : 'Taught by ${row['teacher']}', style: Ex.text(size: 12, color: kMuted)),
              ],
            ),
            actions: [
              if (marked)
                IconButton(
                  tooltip: 'Analysis of this subject',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () => openAnalysis(context, grade: grade, cls: stream, subject: hexOf(row['subject']), tab: PageTab.subject),
                  icon: const Icon(LucideIcons.chartLine, size: 21),
                ),
              if (s.access.can('allocations', 'teacher', chain) || s.access.can('allocations', 'remove', chain))
                ExMenu<String>(
                  tooltip: 'More',
                  onSelected: (v) async {
                    if (v == 'teacher') {
                      await assignTeacher(context, stream: stream, grade: grade, subject: hexOf(row['subject']));
                    } else if (v == 'remove') {
                      if (await removeSubject(context, widget.allocation) && context.mounted) Navigator.of(context).maybePop();
                    }
                  },
                  items: [
                    if (s.access.can('allocations', 'teacher', chain)) ExMenuItem('teacher', 'Reassign'),
                    if (s.access.can('allocations', 'remove', chain))
                      ExMenuItem('remove', 'Remove', danger: true),
                  ],
                ),
              const SizedBox(width: 6),
            ],
          ),
          body: SectionPage(
            fab: canAdd && !isWide(context) ? AddFab(tooltip: _tab == 'assignments' ? 'New assignment' : 'New assessment', onPressed: add, make: workMake) : null,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Segments<String>(
                      items: [('topics', 'Topics'), ('assessments', 'Assessments · ${v.tests.length}'), ('assignments', 'Assignments · ${v.homeworks.length}')],
                      value: _tab,
                      onChanged: (t) => setState(() => _tab = t),
                    ),
                  ),
                  if (canAdd && isWide(context)) Padding(padding: const EdgeInsets.only(left: 8), child: addButton),
                ],
              ),
              TabBody(
                id: _tab,
                child: _tab == 'topics'
                    ? _Topics(subject: hexOf(row['subject']), stream: stream)
                    : _tab == 'assignments'
                    ? list(v.homeworks, true)
                    : list(v.tests, false),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------- topics, lessons and mastery (Geek, Dec 25) ----------

/// Class mastery of an item (topic or lesson): the class mean and how many started, mastered
/// (80%+) and struggle (under 50%). progress.mastery is 0 to 100; no row means not started.
({double? mean, int started, int mastered, int struggling}) _classMastery(Db db, List<Object?> students, Object? item) {
  if (students.isEmpty) return (mean: null, started: 0, mastered: 0, struggling: 0);
  final inList = students.map((_) => '?').join(',');
  final r = db.first('SELECT avg(mastery) AS m, count(*) AS n, sum(mastery >= 80) AS hi, sum(mastery < 50) AS lo FROM progress WHERE item = ? AND student IN ($inList)', [
    item,
    ...students,
  ]);
  return (mean: (r?['m'] as num?)?.toDouble(), started: (r?['n'] as int?) ?? 0, mastered: (r?['hi'] as int?) ?? 0, struggling: (r?['lo'] as int?) ?? 0);
}

/// The students of a class; with a subject, topic or lesson, only those who take that subject (the optional and joint ones).
List<Object?> _studentsOf(Db db, String stream, [Object? of]) {
  Object? subject;
  if (of != null) {
    subject = db.value(
      'SELECT coalesce((SELECT id FROM subjects WHERE id = ?), (SELECT subject FROM topics WHERE id = ?), (SELECT t.subject FROM lessons l JOIN topics t ON t.id = l.topic WHERE l.id = ?))',
      [of, of, of],
    );
  }
  final takes = subject == null ? null : Takes.of(db);
  return [
    for (final r in db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(stream)]))
      if (takes == null || takes.takes(hexOf(r['student']), hexOf(subject))) r['student'],
  ];
}

Tint _masteryTint(double? m) => m == null ? Tint.muted : (m >= 80 ? Tint.teal : (m >= 50 ? Tint.ink : Tint.red));
String _pct(double? m) => m == null ? 'Not started' : '${m.round()}%';

class _Topics extends StatelessWidget {
  const _Topics({required this.subject, required this.stream});
  final String subject;
  final String stream;
  @override
  Widget build(BuildContext context) => SchoolWatch<List<(String, String, int, double?)>>(
    tables: const {'topics', 'lessons', 'progress', 'placements'},
    query: (db, s) {
      final kids = _studentsOf(db, stream, bytesOf(subject));
      return [
        for (final t in db.select('SELECT id, name FROM topics WHERE subject = ? ORDER BY position', [bytesOf(subject)]))
          (hexOf(t['id']), (t['name'] as String?) ?? '', db.count('SELECT count(*) FROM lessons WHERE topic = ?', [t['id']]), _classMastery(db, kids, t['id']).mean),
      ];
    },
    builder: (context, topics) => Group(
      title: '',
      top: 12,
      empty: 'No topics for this subject on this device yet.',
      children: [
        for (final t in topics)
          Item(
            icon: LucideIcons.bookOpenText,
            tint: _masteryTint(t.$4),
            title: t.$2,
            meta: '${plural(t.$3, 'lesson')} · class mastery ${_pct(t.$4)}',
            onTap: () => go(context, ClassTopicPage(topic: t.$1, stream: stream)),
          ),
      ],
    ),
  );
}

/// A topic as one class meets it: its lessons, and the students' mastery.
class ClassTopicPage extends StatefulWidget {
  const ClassTopicPage({super.key, required this.topic, required this.stream, this.tab = 'lessons'});
  final String topic;
  final String stream;
  final String tab;
  @override
  State<ClassTopicPage> createState() => _ClassTopicPageState();
}

class _ClassTopicPageState extends State<ClassTopicPage> {
  late String _tab = widget.tab;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(widget.topic);
    return SchoolWatch<({String name, List<(String, String, double?)> lessons})>(
      tables: const {'topics', 'lessons', 'progress', 'placements'},
      query: (db, s) {
        final kids = _studentsOf(db, widget.stream, id);
        return (
          name: (db.value('SELECT name FROM topics WHERE id = ?', [id]) as String?) ?? 'Topic',
          lessons: [
            for (final l in db.select('SELECT id, name FROM lessons WHERE topic = ? ORDER BY position', [id]))
              (hexOf(l['id']), (l['name'] as String?) ?? '', _classMastery(db, kids, l['id']).mean),
          ],
        );
      },
      builder: (context, v) => _TwoTabs(
        title: v.name,
        subtitle: streamName(s.db, widget.stream),
        tabs: [('lessons', 'Lessons · ${v.lessons.length}'), ('mastery', 'Mastery')],
        tab: _tab,
        onTab: (t) => setState(() => _tab = t),
        body: _tab == 'mastery'
            ? _Mastery(item: widget.topic, stream: widget.stream)
            : Group(
                title: '',
                top: 12,
                empty: 'No lessons in this topic yet.',
                children: [
                  for (final l in v.lessons)
                    Item(
                      icon: LucideIcons.fileText,
                      tint: _masteryTint(l.$3),
                      title: l.$2,
                      meta: 'Class mastery ${_pct(l.$3)}',
                      onTap: () => go(context, ClassLessonPage(lesson: l.$1, topic: widget.topic, stream: widget.stream, name: l.$2)),
                    ),
                ],
              ),
      ),
    );
  }
}

/// A lesson for one class: the lesson's files, and the students' mastery of it.
class ClassLessonPage extends StatefulWidget {
  const ClassLessonPage({super.key, required this.lesson, required this.topic, required this.stream, required this.name, this.tab = 'lesson'});
  final String lesson;
  final String topic;
  final String stream;
  final String name;
  final String tab;
  @override
  State<ClassLessonPage> createState() => _ClassLessonPageState();
}

class _ClassLessonPageState extends State<ClassLessonPage> {
  late String _tab = widget.tab;

  /// The published version, from the topic's content list (empty: the latest the server has).
  late final Future<String> _version = ContentStore(
    School.of(context).id,
  ).topic(widget.topic).then((c) => c.lessons.where((l) => l.id == widget.lesson).firstOrNull?.version ?? '').catchError((Object _) => '');

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return _TwoTabs(
      title: widget.name,
      subtitle: streamName(s.db, widget.stream),
      tabs: const [('lesson', 'Lesson'), ('mastery', 'Mastery')],
      tab: _tab,
      onTab: (t) => setState(() => _tab = t),
      body: _tab == 'mastery'
          ? _Mastery(item: widget.lesson, stream: widget.stream)
          : FutureBuilder<String>(
              future: _version,
              builder: (context, snap) => !snap.hasData
                  ? const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(child: ExSpinner(strokeWidth: 2.5)),
                    )
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: LessonPage(id: widget.lesson, version: snap.data!, name: widget.name, embedded: true),
                    ),
            ),
    );
  }
}

/// A drill-down page whose body switches between tabs.
class _TwoTabs extends StatelessWidget {
  const _TwoTabs({required this.title, required this.subtitle, required this.tabs, required this.tab, required this.onTab, required this.body});
  final String title;
  final String subtitle;
  final List<(String, String)> tabs;
  final String tab;
  final ValueChanged<String> onTab;
  final Widget body;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 4,
      leadingWidth: 62,
      leading: const Center(child: BackSquare(size: 40)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Ex.heading(size: 17), overflow: TextOverflow.ellipsis),
          Text(subtitle, style: Ex.text(size: 12, color: kMuted)),
        ],
      ),
    ),
    body: SectionPage(
      children: [
        Segments<String>(items: tabs, value: tab, onChanged: onTab),
        TabBody(id: tab, child: body),
      ],
    ),
  );
}

/// The class's mastery of a topic or lesson: the numbers, then every student, weakest first.
class _Mastery extends StatelessWidget {
  const _Mastery({required this.item, required this.stream});
  final String item;
  final String stream;
  @override
  Widget build(BuildContext context) => SchoolWatch<({double? mean, int started, int mastered, int struggling, int size, List<(String, String, int?)> rows})>(
    tables: const {'progress', 'placements', 'students'},
    query: (db, s) {
      final kids = _studentsOf(db, stream, bytesOf(item));
      final m = _classMastery(db, kids, bytesOf(item));
      final rows = [
        for (final r in db.select(
          'SELECT st.id, st.name, pr.mastery FROM placements p JOIN students st ON st.id = p.student '
          'LEFT JOIN progress pr ON pr.student = st.id AND pr.item = ? WHERE p.stream = ? AND p."left" IS NULL '
          'ORDER BY pr.mastery IS NULL, pr.mastery, st.name',
          [bytesOf(item), bytesOf(stream)],
        ))
          if (kids.any((k) => hexOf(k) == hexOf(r['id']))) (hexOf(r['id']), (r['name'] as String?) ?? '', r['mastery'] as int?),
      ];
      return (mean: m.mean, started: m.started, mastered: m.mastered, struggling: m.struggling, size: kids.length, rows: rows);
    },
    builder: (context, v) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          KeyFacts([
            KeyFact('Class mastery', _pct(v.mean), tone: v.mean == null ? null : (v.mean! >= 80 ? Tone.ok : (v.mean! < 50 ? Tone.bad : null))),
            KeyFact('Started', '${v.started} of ${v.size}'),
            KeyFact('Mastered (80%+)', '${v.mastered}', tone: Tone.ok),
            KeyFact('Struggling (under 50%)', '${v.struggling}', tone: v.struggling > 0 ? Tone.bad : null),
          ]),
          Group(
            title: 'Students',
            count: v.rows.length,
            empty: 'No students in this class.',
            children: [
              for (final r in v.rows)
                Item(
                  icon: Icons.person_outline,
                  leading: PersonPhoto(kind: PersonKind.student, id: r.$1, name: r.$2, size: 36),
                  title: r.$2,
                  meta: r.$3 == null ? 'Not started' : '${r.$3}% mastery',
                  tag: r.$3 == null ? null : (r.$3! >= 80 ? 'Mastered' : (r.$3! < 50 ? 'Struggling' : null)),
                  tagTint: r.$3 != null && r.$3! >= 80 ? Tint.teal : Tint.red,
                  onTap: () => classes.openStudent(context, r.$1, stream: stream),
                ),
            ],
          ),
        ],
      );
    },
  );
}

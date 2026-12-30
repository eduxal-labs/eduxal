// A class (stream) inside a grade (Geek, Dec 26): + adds students to it (those not in a class this
// year, or a new admission), subjects start empty and + picks one of the grade's curriculum
// subjects and its teacher, an Attendance tab shows the days' registers, and terms, grades and
// classes can be deleted. Deletes list what goes with them and refuse while real records depend on
// them (design/delete-flows.md); a class or grade is closed, so students' records stay.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/days.dart' show isSchoolDay;
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import '../ui/today_items.dart' show dayStart;
import 'children_data.dart' show Term;
import 'classes.dart' show streamChain;
import 'specialties.dart' show chooseTeacher;
import 'classes_data.dart' show Att, streamName, registerToday;
import 'classes_register.dart' show RegisterPage;
import 'import_students.dart' show ImportStudentsPage;
import 'office_a_students.dart' show AdmitPage;
import 'office_b_common.dart' show inform;
import 'audit_page.dart' show longDayWord;

const _oneDay = 86400000;

/// Typed-name confirmation for a delete that takes things with it; a plain confirm when nothing does.
Future<bool> confirmDelete(BuildContext context, {required String name, required String title, required String body, required String yes, required bool typed}) async {
  if (!typed) return confirm(context, title: title, body: body, yes: yes, danger: true);
  var ok = false;
  await openOnce(
    'delete:$title',
    () => openForm(
      context,
      title: title,
      intro: '$body To confirm, type its name: $name',
      submit: yes,
      fields: [FieldSpec('name', 'Its name', required: true, placeholder: name)],
      onSubmit: (v) async {
        if ((v.text('name') ?? '').trim() != name) throw ApiError(0, 'name', 'Type the name exactly as shown to delete it.');
        ok = true;
      },
    ),
  );
  return ok;
}

String _list(List<String> parts) => parts.length <= 1 ? parts.join() : '${parts.take(parts.length - 1).join(', ')} and ${parts.last}';

/// What keeps a term from being deleted: exams, fee structures, timetables or report cards that use it (as words; empty when nothing does).
List<String> termUses(Db db, String term) {
  final id = bytesOf(term);
  return [
    for (final (table, one, many) in [
      ('exams', 'exam', 'exams'),
      ('structures', 'fee structure', 'fee structures'),
      ('timetables', 'timetable', 'timetables'),
      ('reports', 'report card', 'report cards'),
    ])
      if (db.count('SELECT count(*) FROM $table WHERE term = ?', [id]) case final n when n > 0) plural(n, one, many),
  ];
}

/// terms.delete with its local change (the caller asked first, and checked [termUses]).
void deleteTermNow(SchoolCtx s, Term t) => s.sync.act('terms', 'delete', TermsDelete(id: bytesOf(t.id)), what: 'Delete ${t.name}', local: (l) => l.remove('terms', {'id': bytesOf(t.id)}));

/// Deletes a term unless exams, fee structures, timetables or report cards use it. True when deleted.
Future<bool> deleteTerm(BuildContext context, Term t) async {
  final s = School.of(context);
  final uses = termUses(s.db, t.id);
  if (uses.isNotEmpty) {
    await inform(
      context,
      title: "${t.name} can't be deleted",
      body: 'It has ${_list(uses)}. Records like these stay with their term, so the term stays too. You can still change its name and dates.',
      ok: 'Close',
    );
    return false;
  }
  final ok = await confirm(context, title: 'Delete ${t.name} for good?', body: 'Nothing is kept by this term yet. This cannot be undone.', yes: 'Delete', danger: true);
  if (!ok || !context.mounted) return false;
  deleteTermNow(s, t);
  done('Term deleted.', offline: !s.sync.online);
  return true;
}

/// Closes one class: its students leave it (their records stay) and it goes from the lists.
Future<bool> deleteStream(BuildContext context, String stream) async {
  final s = School.of(context);
  final id = bytesOf(stream);
  final name = streamName(s.db, stream);
  final students = s.db.count('SELECT count(*) FROM placements WHERE stream = ? AND "left" IS NULL', [id]);
  final subjects = s.db.count('SELECT count(*) FROM allocations WHERE stream = ?', [id]);
  final inside = [if (students > 0) plural(students, 'student'), if (subjects > 0) plural(subjects, 'subject')];
  final ok = await confirmDelete(
    context,
    name: name,
    title: 'Delete $name?',
    body: inside.isEmpty ? 'Nothing is in this class yet.' : 'It has ${_list(inside)}. The students leave the class and need a new one; their marks, attendance and fees are kept.',
    yes: 'Delete',
    typed: students > 0,
  );
  if (!ok || !context.mounted) return false;
  closeStreamNow(s, stream, name);
  done('Class deleted.', offline: !s.sync.online);
  return true;
}

/// streams.close with its local change (the caller asked first).
void closeStreamNow(SchoolCtx s, String stream, String name) {
  final id = bytesOf(stream);
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'streams',
    'close',
    StreamsClose(id: id),
    what: 'Delete $name',
    local: (l) {
      l.put('streams', {'id': id, 'closed': now, 'updated': now});
      for (final p in s.db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [id])) {
        l.put('placements', {'stream': id, 'student': p['student'], 'left': now});
      }
    },
  );
}

/// Closes every class of a grade this year, which takes the grade off this year's list.
Future<bool> deleteGrade(BuildContext context, String grade, int year) async {
  final s = School.of(context);
  final g = bytesOf(grade);
  final name = (s.db.value('SELECT name FROM grades WHERE id = ?', [g]) as String?) ?? 'Grade';
  final streams = [
    for (final r in s.db.select('SELECT id FROM streams WHERE grade = ? AND year = ? AND closed IS NULL', [g, year])) hexOf(r['id']),
  ];
  final students = streams.isEmpty
      ? 0
      : s.db.count('SELECT count(*) FROM placements WHERE "left" IS NULL AND stream IN (${streams.map((_) => '?').join(',')})', [for (final x in streams) bytesOf(x)]);
  final inside = [if (streams.isNotEmpty) plural(streams.length, 'class', 'classes'), if (students > 0) plural(students, 'student')];
  final ok = await confirmDelete(
    context,
    name: name,
    title: 'Delete $name for $year?',
    body: inside.isEmpty
        ? 'Nothing is in it yet.'
        : 'Everything inside goes with it: ${_list(inside)}. The students leave their classes; their marks, attendance and fees are kept.',
    yes: 'Delete',
    typed: students > 0 || streams.length > 1,
  );
  if (!ok || !context.mounted) return false;
  for (final st in streams) {
    closeStreamNow(s, st, streamName(s.db, st));
  }
  done('$name deleted.', offline: !s.sync.online);
  return true;
}

/// Adds students to a class: anyone not in a class this year, or a new admission straight into it.
class AddStudentsPage extends StatefulWidget {
  const AddStudentsPage({super.key, required this.stream});
  final String stream;
  @override
  State<AddStudentsPage> createState() => _AddStudentsPageState();
}

class _AddStudentsPageState extends State<AddStudentsPage> {
  final _picked = <String>{};
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final name = streamName(s.db, widget.stream);
    final year = (s.db.value('SELECT year FROM streams WHERE id = ?', [bytesOf(widget.stream)]) as int?) ?? DateTime.now().year;
    final canAdmit = s.access.anywhere('students', 'admit');
    final free = [
      for (final r in s.db.select(
        'SELECT st.id, st.name, st.number FROM students st WHERE st.status = 0 AND NOT EXISTS '
        '(SELECT 1 FROM placements p JOIN streams sm ON sm.id = p.stream WHERE p.student = st.id AND p."left" IS NULL AND sm.year = ? AND sm.subject IS NULL) ORDER BY st.name',
        [year],
      ))
        (hexOf(r['id']), (r['name'] as String?) ?? '', r['number'] as int?),
    ];
    final q = _q.toLowerCase();
    final shown = [
      for (final f in free)
        if (q.isEmpty || f.$2.toLowerCase().contains(q) || '${f.$3}'.contains(q)) f,
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        leadingWidth: 62,
        leading: const Center(child: BackSquare(size: 40)),
        title: Text('Add students · $name', style: Ex.heading(size: 17)),
        actions: [MakeTool(make: Make('placements', context: {'stream': widget.stream})), const SizedBox(width: 8)],
      ),
      bottomNavigationBar: _picked.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: () => _add(s, name),
                  child: const Text('Add'),
                ),
              ),
            ),
      body: SectionPage(
        children: [
          if (canAdmit)
            CardList([
              Item(
                icon: LucideIcons.userPlus,
                tint: Tint.teal,
                title: 'Admit a new student',
                meta: 'Straight into $name',
                onTap: () async {
                  await go(context, AdmitPage(stream: widget.stream));
                  if (context.mounted) Navigator.of(context).maybePop();
                },
              ),
              Item(
                icon: LucideIcons.fileUp,
                tint: Tint.teal,
                title: 'Add from a file',
                meta: 'Excel, Word, CSV or JSON',
                onTap: () async {
                  final added = await go<bool>(context, ImportStudentsPage(stream: widget.stream));
                  if (added == true && context.mounted) Navigator.of(context).maybePop();
                },
              ),
            ]),
          if (free.isEmpty)
            EmptyPage(
              icon: Icons.groups_outlined,
              title: 'Every student has a class',
              body: canAdmit ? 'All students are in a class for $year. Admit a new student to add one here.' : 'All students are in a class for $year.',
            )
          else ...[
            const SizedBox(height: 14),
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search, size: 20), hintText: 'Name or number', isDense: true),
              onChanged: (v) => setState(() => _q = v.trim()),
            ),
            Group(
              title: 'Not in a class for $year',
              count: free.length,
              top: 14,
              empty: 'No student matches.',
              children: [
                for (final f in shown)
                  Item(
                    icon: Icons.person_outline,
                    leading: PersonPhoto(kind: PersonKind.student, id: f.$1, name: f.$2, size: 36),
                    title: f.$2,
                    meta: f.$3 == null ? null : 'Admission ${f.$3}',
                    trailing: Switch(value: _picked.contains(f.$1), onChanged: (v) => setState(() => v ? _picked.add(f.$1) : _picked.remove(f.$1))),
                    onTap: () => setState(() => _picked.contains(f.$1) ? _picked.remove(f.$1) : _picked.add(f.$1)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _add(SchoolCtx s, String name) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final to = bytesOf(widget.stream);
    for (final id in _picked) {
      final who = (s.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(id)]) as String?) ?? 'A student';
      s.sync.act(
        'placements',
        'place',
        PlacementsPlace(stream: to, student: bytesOf(id)),
        what: 'Place $who in $name',
        local: (l) => l.put('placements', {'stream': to, 'student': bytesOf(id), 'joined': now}),
      );
    }
    done('${plural(_picked.length, 'student')} added to $name.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }
}

/// A class's Attendance tab: the week's school days, the chosen day's register and its marks, and
/// today's register to take for whoever may.
class AttendanceTab extends StatefulWidget {
  const AttendanceTab({super.key, required this.stream});
  final String stream;
  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  /// The day shown: today, or the last teaching day when today isn't one (a weekend).
  late int _on = _lastSchoolDay(dayStart());

  static int _lastSchoolDay(int from) {
    var d = from;
    for (var i = 0; i < 7 && !isSchoolDay(DateTime.fromMillisecondsSinceEpoch(d)); i++) {
      d -= _oneDay;
    }
    return d;
  }

  static const _marks = {Att.absent: 'Absent', Att.late: 'Late', Att.excused: 'Excused', Att.sick: 'Sick', Att.leftEarly: 'Left early'};

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final st = bytesOf(widget.stream);
    final today = dayStart();
    final monday = _on - (DateTime.fromMillisecondsSinceEpoch(_on).weekday - 1) * _oneDay;
    final week = [for (var i = 0; i < 7; i++) monday + i * _oneDay];
    return SchoolWatch(
      tables: const {'registers', 'attendance', 'placements', 'students', 'users'},
      query: (db, s) => (
        taken: {
          for (final r in db.select('SELECT day FROM registers WHERE stream = ? AND day >= ? AND day < ?', [st, week.first, week.last + _oneDay])) r['day'] as int,
        },
        reg: db.first('SELECT r.created, u.name FROM registers r LEFT JOIN users u ON u.id = r.staff WHERE r.stream = ? AND r.day = ?', [st, _on]),
        kids: db.select('SELECT st.id, st.name FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name', [st]),
        marks: {
          for (final r in db.select(
            'SELECT a.student, a.status, a.reason FROM attendance a JOIN placements p ON p.student = a.student AND p.stream = ? AND p."left" IS NULL WHERE a.day = ?',
            [st, _on],
          ))
            hexOf(r['student']): (r['status'] as int? ?? 0, r['reason'] as String?),
        },
      ),
      builder: (context, d) {
        final canTake = s.access.can('registers', 'take', streamChain(widget.stream));
        final taken = d.reg != null;
        final away = d.marks.values.where((m) => m.$1 != Att.late && m.$1 != Att.leftEarly).length;
        final late = d.marks.values.where((m) => m.$1 == Att.late).length;
        if (d.kids.isEmpty) {
          return const EmptyPage(icon: LucideIcons.calendarCheck, title: 'No students to mark', body: 'Add students to this class to take its register.');
        }
        final dayLabel = _on == today ? 'Today' : longDayWord(_on);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(tooltip: 'Week before', visualDensity: VisualDensity.compact, constraints: const BoxConstraints.tightFor(width: 34, height: 40), padding: EdgeInsets.zero, onPressed: () => setState(() => _on -= 7 * _oneDay), icon: const Icon(LucideIcons.chevronLeft, size: 20)),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final day in week.where((x) => isSchoolDay(DateTime.fromMillisecondsSinceEpoch(x))))
                        _DayDot(day: day, chosen: day == _on, taken: d.taken.contains(day), future: day > today, onTap: day > today ? null : () => setState(() => _on = day)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Week after',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(width: 34, height: 40),
                  padding: EdgeInsets.zero,
                  onPressed: week.last >= today ? null : () => setState(() => _on = _lastSchoolDay((_on + 7 * _oneDay).clamp(0, today))),
                  icon: const Icon(LucideIcons.chevronRight, size: 20),
                ),
                MakeTool(make: Make('attendance', context: {'stream': widget.stream})),
              ],
            ),
            const SizedBox(height: 10),
            KeyFacts([
              KeyFact('Present', taken ? '${d.kids.length - away}' : '—'),
              KeyFact('Away', taken ? '$away' : '—', tone: away > 0 ? Tone.bad : null),
              KeyFact('Late', taken ? '$late' : '—', tone: late > 0 ? Tone.wait : null),
              KeyFact('Register', taken ? 'Taken ${time(d.reg!['created'] as int?)}' : 'Not taken', tone: taken ? null : Tone.wait),
            ]),
            if (_on == today && !taken && canTake)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: () => go(context, RegisterPage(stream: widget.stream)),
                  icon: const Icon(LucideIcons.calendarCheck, size: 18),
                  label: const Text('Register'),
                ),
              ),
            Group(
              title: taken ? '$dayLabel · taken by ${d.reg!['name'] ?? 'a teacher'}' : '$dayLabel · no register',
              count: d.kids.length,
              children: [
                for (final k in d.kids)
                  () {
                    final m = d.marks[hexOf(k['id'])];
                    final word = !taken ? null : (m == null ? 'Present' : _marks[m.$1] ?? 'Absent');
                    final tint = word == null ? Tint.muted : (m == null ? Tint.teal : (m.$1 == Att.late || m.$1 == Att.leftEarly ? Tint.amber : Tint.red));
                    return Item(
                      icon: Icons.person_outline,
                      leading: PersonPhoto(kind: PersonKind.student, id: hexOf(k['id']), name: (k['name'] as String?) ?? '', size: 36),
                      title: (k['name'] as String?) ?? '',
                      meta: m?.$2,
                      tag: word,
                      tagTint: tint,
                    );
                  }(),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day, required this.chosen, required this.taken, required this.future, this.onTap});
  final int day;
  final bool chosen, taken, future;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final d = DateTime.fromMillisecondsSinceEpoch(day);
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 40,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(color: chosen ? Ex.ink : null, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(names[d.weekday - 1], style: Ex.text(size: 11, color: chosen ? Colors.white70 : kMuted)),
            const SizedBox(height: 2),
            Text(
              '${d.day}',
              style: Ex.text(size: 15, weight: FontWeight.w700, color: chosen ? Colors.white : (future ? kMuted : Ex.ink)),
            ),
            const SizedBox(height: 3),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: future ? Colors.transparent : (taken ? Ex.teal : const Color(0xFFE0A100))),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's register summary for a class, for a quick line elsewhere.
String registerLine(SchoolCtx s, String stream) {
  final r = registerToday(s.db, stream);
  return r == null ? 'Register not taken today' : 'Register taken · ${r.late} late · ${r.absent} absent';
}

/// Adds a subject to a class: one of the grade's curriculum subjects this class doesn't have yet,
/// with its teacher. Lessons a week are set when the timetable is made.
Future<void> addSubject(BuildContext context, {required String stream, required String grade}) async {
  final s = School.of(context);
  final st = bytesOf(stream);
  final subjects = [
    for (final r in s.db.select(
      'SELECT sub.id, sub.name FROM subjects sub WHERE sub.grade = ? AND NOT EXISTS (SELECT 1 FROM allocations a WHERE a.subject = sub.id AND a.stream = ?) ORDER BY sub.position',
      [bytesOf(grade), st],
    ))
      (hexOf(r['id']), (r['name'] as String?) ?? ''),
  ];
  if (subjects.isEmpty) {
    final any = s.db.count('SELECT count(*) FROM subjects WHERE grade = ?', [bytesOf(grade)]) > 0;
    return toast(any ? 'This class already has every subject of its curriculum.' : 'The curriculum lists no subjects for this grade.', bad: true);
  }
  if (s.db.count('SELECT count(*) FROM teachers') == 0) return toast('Add a teacher to the school first (Staff).', bad: true);
  final klass = streamName(s.db, stream);
  // the subject first; then the teacher, from a list that puts the teachers trained for it first (specialties.dart)
  String? picked;
  final ok = await openForm(
    context,
    title: 'Add a subject · $klass',
    submit: 'Next',
    fields: [FieldSpec('subject', 'Subject', type: FieldType.select, required: true, options: subjects)],
    onSubmit: (v) async => picked = v.text('subject'),
  );
  if (!ok || picked == null || !context.mounted) return;
  final sub = subjects.firstWhere((x) => x.$1 == picked);
  final teacher = await chooseTeacher(context, subject: sub.$2, title: 'Who teaches it');
  if (teacher == null) return;
  // lessons a week are set when the timetable is made (Timetable > Make a timetable)
  final who = s.db.value('SELECT name FROM users WHERE id = ?', [bytesOf(teacher)]) as String? ?? 'The teacher';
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
  done('Subject added.', offline: !s.sync.online);
}

/// What keeps a subject on its class: assessments and assignments already set (empty when nothing does).
int subjectWork(Db db, String allocation) {
  final id = bytesOf(allocation);
  return db.count('SELECT count(*) FROM assessments WHERE allocation = ?', [id]) + db.count('SELECT count(*) FROM homeworks WHERE allocation = ?', [id]);
}

/// allocations.remove with its local change (the caller asked first and checked [subjectWork]).
void removeSubjectNow(SchoolCtx s, String allocation, String name, String klass) {
  final id = bytesOf(allocation);
  s.sync.act('allocations', 'remove', AllocationsRemove(id: id), what: 'Remove $name from $klass', local: (l) => l.remove('allocations', {'id': id}));
}

/// allocations.teacher with its local change.
void reassignNow(SchoolCtx s, String allocation, String teacher, String what) {
  s.sync.act('allocations', 'teacher', AllocationsTeacher(id: bytesOf(allocation), teacher: bytesOf(teacher)), what: what, local: (l) => l.put('allocations', {'id': bytesOf(allocation), 'teacher': bytesOf(teacher)}));
}

/// Takes a subject off a class unless it already has work (then change the teacher instead).
Future<bool> removeSubject(BuildContext context, String allocation) async {
  final s = School.of(context);
  final id = bytesOf(allocation);
  final r = s.db.first('SELECT sub.name, a.stream FROM allocations a JOIN subjects sub ON sub.id = a.subject WHERE a.id = ?', [id]);
  if (r == null) return false;
  final name = (r['name'] as String?) ?? 'Subject';
  final klass = streamName(s.db, hexOf(r['stream']));
  final work = s.db.count('SELECT count(*) FROM assessments WHERE allocation = ?', [id]) + s.db.count('SELECT count(*) FROM homeworks WHERE allocation = ?', [id]);
  if (work > 0) {
    await inform(
      context,
      title: "$name can't be removed from $klass",
      body: 'It already has ${plural(work, 'assessment or assignment', 'assessments and assignments')}. Change its teacher instead.',
      ok: 'Close',
    );
    return false;
  }
  final ok = await confirm(context, title: 'Remove $name from $klass?', body: 'Its teacher and any timetable lessons for it in this class go too.', yes: 'Remove', danger: true);
  if (!ok || !context.mounted) return false;
  s.sync.act(
    'allocations',
    'remove',
    AllocationsRemove(id: id),
    what: 'Remove $name from $klass',
    local: (l) => l.remove('allocations', {'id': id}),
  );
  done('Subject removed.', offline: !s.sync.online);
  return true;
}

/// Delete actions for the access in [a] on a grade page (the class tab, or the grade itself).
bool canCloseStream(Access a, String stream, String grade) => a.can('streams', 'close', [(scope: Scope.grade, object: grade), (scope: Scope.stream, object: stream)]);

/// Takes a student out of a class without placing them in another (marks and attendance stay).
Future<void> takeOutOfClass(BuildContext context, String stream, String student) async {
  final s = School.of(context);
  final name = (s.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(student)]) as String?) ?? 'This student';
  final where = streamName(s.db, stream);
  final ok = await confirm(context, title: 'Take $name out of $where?', body: 'They leave the class list. Their marks and attendance stay with them.', yes: 'Remove', danger: true);
  if (!ok || !context.mounted) return;
  s.sync.act(
    'placements',
    'end',
    PlacementsEnd(stream: bytesOf(stream), student: bytesOf(student)),
    what: 'Take $name out of $where',
    local: (l) => l.put('placements', {'stream': bytesOf(stream), 'student': bytesOf(student), 'left': DateTime.now().millisecondsSinceEpoch}),
  );
  done('$name is no longer in $where.', offline: !s.sync.online);
}

/// Moves a student from this class to another open class of the same year.
Future<void> moveToClass(BuildContext context, String stream, String student) async {
  final s = School.of(context);
  final name = (s.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(student)]) as String?) ?? 'This student';
  final year = s.db.value('SELECT year FROM streams WHERE id = ?', [bytesOf(stream)]);
  final choices = [
    for (final r in s.db.select(
      'SELECT s.id FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.closed IS NULL AND s.subject IS NULL AND s.year = ? AND s.id != ? ORDER BY g.position, s.name',
      [year, bytesOf(stream)],
    ))
      hexOf(r['id']),
  ];
  if (choices.isEmpty) return toast('There is no other class this year to move to.', bad: true);
  final to = await openSheet<String>(
    context,
    title: 'Move $name to',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final ch in choices) Item(icon: Icons.groups_outlined, title: streamName(s.db, ch), onTap: () => Navigator.of(c).pop(ch))],
    ),
  );
  if (to == null || !context.mounted) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  final where = streamName(s.db, to);
  s.sync.act(
    'placements',
    'move',
    PlacementsMove(student: bytesOf(student), from: bytesOf(stream), to: bytesOf(to)),
    what: 'Move $name from ${streamName(s.db, stream)} to $where',
    local: (l) {
      l.put('placements', {'stream': bytesOf(stream), 'student': bytesOf(student), 'left': now});
      l.put('placements', {'stream': bytesOf(to), 'student': bytesOf(student), 'joined': now, 'left': null});
    },
  );
  done('$name is now in $where.', offline: !s.sync.online);
}

/// A row's ⋯ menu: [items] are (value, label, danger); nothing shows when there are none.
Widget? rowMenu(List<(String, String, bool)> items, ValueChanged<String> onSelected) => items.isEmpty
    ? null
    : PopupMenuButton<String>(
        tooltip: 'More',
        icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final i in items)
            PopupMenuItem(
              value: i.$1,
              child: Text(i.$2, style: Ex.text(size: 15, color: i.$3 ? Ex.redInk : Ex.ink)),
            ),
        ],
      );

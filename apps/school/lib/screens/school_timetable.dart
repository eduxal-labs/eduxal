// A timetable, in four views: Full (everything on one page: a row for each day, inside it each grade, inside it each class), Grades (a tab for each
// grade, its classes inside), Teacher (one teacher's lessons) and Subject (one subject's lessons). The times run along the top, in bold, the days
// down the left, in bold; lessons are soft colour gradients of their teacher, subject and class (or plain, as chosen on screen). Every view prints
// to a PDF. Someone who may read the whole school's timetable sees all four; a teacher without that sees only their own lessons.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/ids.dart';
import '../session.dart';
import '../timetable/tt_data.dart';
import '../timetable/tt_grid.dart';
import '../timetable/tt_pdf.dart';
import '../timetable/tt_views.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_terms.dart' show archiveTimetable, deleteTimetable, publishTimetable, renameTimetable;
import 'office_b_common.dart';

/// What the person chose last (the view, colour or plain), kept on this device. Nothing is kept where there is no device store (a test).
String? _pref(String k) {
  try {
    return session.user.get(k);
  } catch (_) {
    return null;
  }
}

void _setPref(String k, String? v) {
  try {
    session.user.put(k, v);
  } catch (_) {}
}

/// May this person read the whole school's timetable (all four views), and not only their own lessons?
bool mayReadWholeTimetable(SchoolCtx s, {bool draft = false}) => s.access.wholeTimetable(draft: draft);

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key, required this.id, this.stream});
  final String id;

  /// A class to start on (its grade, in the Grades view).
  final String? stream;
  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  TtViewKind kind = TtViewKind.full;
  bool colour = true;
  String? grade, teacher, subject;

  /// Whose lessons someone without the whole timetable looks at: null their own, or one of their children (or the student they are).
  String? who;
  int? day;
  bool _ready = false;

  String _key(String k) => 'tt:$k';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    final saved = _pref(_key('view${s.id}'));
    kind = TtViewKind.values.where((v) => v.name == saved).firstOrNull ?? TtViewKind.full;
    colour = _pref(_key('colour${s.id}')) != 'plain';
    final today = nextSchoolDay(DateTime.now()).weekday;
    day = today;
    if (widget.stream != null) {
      kind = TtViewKind.grades;
      final g = s.db.value('SELECT grade FROM streams WHERE id = ?', [bytesOf(widget.stream!)]);
      grade = g == null ? null : hexOf(g);
    }
  }

  void _setKind(SchoolCtx s, TtViewKind k) {
    setState(() => kind = k);
    _setPref(_key('view${s.id}'), k.name);
  }

  void _setColour(SchoolCtx s, bool on) {
    setState(() => colour = on);
    _setPref(_key('colour${s.id}'), on ? 'colour' : 'plain');
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final wide = isWide(context);
    return SchoolWatch<TtBook>(
      tables: const {
        'slots',
        'periods',
        'timetables',
        'allocations',
        'streams',
        'subjects',
        'teachers',
        'users',
        'joints',
        'joint_members',
        'joint_classes',
        'joint_students',
        'takes',
        'placements',
        'students',
        'grades',
        'settings',
      },
      query: (db, s) => TtBook.load(db, widget.id, weekdays: teachingWeekdays(readDays(db))),
      builder: (context, full) {
        final whole = mayReadWholeTimetable(s, draft: full.status == 0);
        // someone who may not read the whole timetable sees their own lessons and nothing else
        final students = whole ? const <({String id, String name, String stream})>[] : _students(s);
        final own = whole ? full : full.only(teacher: s.me);
        final kid = students.where((x) => x.id == who).firstOrNull ?? (own.lessons.isEmpty ? students.firstOrNull : null);
        final book = kid == null ? own : TtBook.load(s.db, widget.id, weekdays: teachingWeekdays(readDays(s.db)), student: kid.id);
        final grades = book.grades;
        final teachers = book.teachersWithLessons, subjects = book.subjectsWithLessons;
        final g = grades.any((x) => x.id == grade) ? grade : grades.firstOrNull?.id;
        final t = teachers.contains(teacher) ? teacher : (teachers.contains(s.me) ? s.me : teachers.firstOrNull);
        final sub = subjects.contains(subject) ? subject : subjects.firstOrNull;
        final shownKind = whole ? kind : (kid == null ? TtViewKind.teacher : TtViewKind.grades);
        final today = teachingWeekdays(readDays(s.db));
        final oneDay = !wide && kid == null && (shownKind == TtViewKind.full || shownKind == TtViewKind.grades);
        final d = today.contains(day) ? day : today.firstOrNull;
        final layout = kid != null ? studentLayout(book, kid.stream) : switch (shownKind) {
          TtViewKind.full => fullLayout(book, onlyDay: oneDay ? d : null, narrow: oneDay),
          TtViewKind.grades => g == null ? null : gradeLayout(book, g, onlyDay: oneDay ? d : null, narrow: oneDay),
          TtViewKind.teacher => t == null ? null : teacherLayout(book, whole ? t : s.me),
          TtViewKind.subject => sub == null ? null : subjectLayout(book, sub),
        };
        final title = whole ? book.name : (kid == null || kid.id == s.access.self ? 'My lessons' : kid.name);
        final controls = _controls(
          context,
          s,
          book,
          whole: whole,
          kid: kid,
          students: students,
          teaches: own.lessons.isNotEmpty,
          kind: shownKind,
          grades: grades,
          teachers: teachers,
          subjects: subjects,
          grade: g,
          teacher: t,
          subject: sub,
          oneDay: oneDay,
          days: today,
          day: d,
          layout: layout,
        );
        final body = layout == null || layout.rows.isEmpty
            ? const Padding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Note('This timetable has no lessons here on this device.', tint: Tint.muted),
              )
            : TtGrid(
                key: ValueKey('${shownKind.name}-${g ?? ''}-${t ?? ''}-${sub ?? ''}-${oneDay ? d : 0}-${kid?.id ?? ''}'),
                book: book,
                layout: layout,
                kind: shownKind,
                colour: colour,
                onTap: (l) => showLesson(context, book, l),
              );
        final tools = _manage(context, s, full);
        final subtitle =
            '${book.termName ?? 'Timetable'}${book.status == 1
                ? ' · published'
                : book.status == 0
                ? ' · draft'
                : ''}';
        if (!wide) {
          return Scaffold(
            appBar: AppBar(
              leadingWidth: 68,
              leading: Navigator.of(context).canPop()
                  ? const Padding(
                      padding: EdgeInsets.only(left: 14),
                      child: Center(child: BackSquare()),
                    )
                  : null,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Ex.heading(size: 17), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(subtitle, style: Ex.text(size: 12.5, color: kMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
              actions: [
                for (final t in tools) Padding(padding: const EdgeInsets.only(right: 6), child: Center(child: t)),
              ],
            ),
            body: Column(
              children: [
                controls,
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(alignment: Alignment.centerLeft, child: BackSquare()),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: Heading(title, subtitle: subtitle)),
                    for (final t in tools) ...[const SizedBox(width: 8), t],
                  ],
                ),
                const SizedBox(height: 12),
                if (full.status == 0 && tools.isNotEmpty) ...[
                  const Note('Draft: teachers and guardians keep the published timetable until you publish this one.', tint: Tint.amber),
                  const SizedBox(height: 12),
                ],
                controls,
                const SizedBox(height: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: kCardBorder),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// What someone who keeps the timetables does with this one: publish, rename or delete a draft, archive the published one.
  List<Widget> _manage(BuildContext context, SchoolCtx s, TtBook book) {
    // deleted meanwhile (here or on another device)
    if (s.db.first('SELECT 1 AS x FROM timetables WHERE id = ?', [bytesOf(widget.id)]) == null) return const [];
    final a = s.access;
    return [
      if (book.status == 0 && a.anywhere('timetables', 'edit'))
        Tip(icon: Icons.edit_outlined, label: 'Rename', onPressed: () => renameTimetable(context, widget.id, book.name)),
      if (book.status == 0 && a.anywhere('timetables', 'delete'))
        Tip(
          icon: Icons.delete_outline,
          label: 'Delete draft',
          danger: true,
          onPressed: () async {
            if (await deleteTimetable(context, widget.id, book.name) && context.mounted) Navigator.of(context).maybePop();
          },
        ),
      if (book.status == 0 && a.anywhere('timetables', 'publish'))
        Tip(icon: Icons.send_outlined, label: 'Publish', primary: true, onPressed: () => publishTimetable(context, widget.id, book.name)),
      if (book.status == 1 && a.anywhere('timetables', 'archive'))
        Tip(icon: Icons.archive_outlined, label: 'Archive', onPressed: () => archiveTimetable(context, widget.id, book.name)),
    ];
  }

  /// The students this person sees the timetable of: their children, or themselves. With the class each is in now.
  List<({String id, String name, String stream})> _students(SchoolCtx s) => [
    for (final id in {...s.access.children, ?s.access.self})
      if (s.db.first('SELECT st.name, p.stream FROM students st JOIN placements p ON p.student = st.id AND p."left" IS NULL WHERE st.id = ? LIMIT 1', [bytesOf(id)])
          case final r?)
        (id: id, name: (r['name'] as String?) ?? '', stream: hexOf(r['stream'])),
  ];

  Widget _controls(
    BuildContext context,
    SchoolCtx s,
    TtBook book, {
    required bool whole,
    required ({String id, String name, String stream})? kid,
    required List<({String id, String name, String stream})> students,
    required bool teaches,
    required TtViewKind kind,
    required List<({String id, String name})> grades,
    required List<String> teachers,
    required List<String> subjects,
    required String? grade,
    required String? teacher,
    required String? subject,
    required bool oneDay,
    required List<int> days,
    required int? day,
    required TtLayout? layout,
  }) {
    final wide = isWide(context);
    Widget pick(String? value, String placeholder, Future<void> Function() onTap) => SizedBox(
      width: wide ? 320 : double.infinity,
      child: PickField(value: value, placeholder: placeholder, onTap: onTap),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 0 : 14, wide ? 0 : 10, wide ? 0 : 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (whole)
                Expanded(
                  child: Segments<TtViewKind>(
                    items: const [(TtViewKind.full, 'Full'), (TtViewKind.grades, 'Grades'), (TtViewKind.teacher, 'Teacher'), (TtViewKind.subject, 'Subject')],
                    value: kind,
                    onChanged: (k) => _setKind(s, k),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 8),
              Tip(icon: colour ? Icons.palette_outlined : Icons.grid_on_outlined, label: colour ? 'Plain' : 'Colour', onPressed: () => _setColour(s, !colour)),
              const SizedBox(width: 8),
              Tip(
                icon: Icons.print_outlined,
                label: 'Print',
                onPressed: layout == null || layout.rows.isEmpty
                    ? null
                    : () => printTimetable(
                        context,
                        book,
                        kind: kind,
                        grade: grade,
                        teacher: whole ? teacher : s.me,
                        subject: subject,
                        days: days,
                        school: s.name,
                        whole: whole,
                        sections: kid == null || layout.rows.isEmpty ? null : [TtSection(kid.name, layout, kind)],
                      ),
              ),
            ],
          ),
          if (!whole && students.length + (teaches ? 1 : 0) > 1) ...[
            const SizedBox(height: 10),
            Segments<String>(
              items: [if (teaches) ('', 'My lessons'), for (final x in students) (x.id, x.name)],
              value: kid?.id ?? '',
              expand: false,
              onChanged: (v) => setState(() => who = v),
            ),
          ],
          if (whole && kind == TtViewKind.grades && grades.length > 1) ...[
            const SizedBox(height: 10),
            Segments<String>(
              items: [for (final g in grades) (g.id, g.name)],
              value: grade ?? grades.first.id,
              expand: false,
              onChanged: (v) => setState(() => this.grade = v),
            ),
          ],
          if (whole && kind == TtViewKind.teacher) ...[
            const SizedBox(height: 10),
            pick(teacher == null ? null : book.teacherName(teacher), 'Choose a teacher', () async {
              final v = await pickOne<String>(context, title: 'Choose a teacher', options: [for (final t in teachers) (t, book.teacherName(t), null)]);
              if (v != null) setState(() => this.teacher = v);
            }),
          ],
          if (whole && kind == TtViewKind.subject) ...[
            const SizedBox(height: 10),
            pick(subject == null ? null : book.subjectName(subject), 'Choose a subject', () async {
              final v = await pickOne<String>(context, title: 'Choose a subject', options: [for (final x in subjects) (x, book.subjectName(x), null)]);
              if (v != null) setState(() => this.subject = v);
            }),
          ],
          if (oneDay && days.length > 1) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final d in days)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Toggle(dayNames[d - 1].substring(0, 3), on: day == d, onTap: () => setState(() => this.day = d)),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

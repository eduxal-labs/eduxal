// A timetable, in four views: Full (a band for each day, under it a quieter band for each grade, under that a row for each class), Grades (the grades
// as tabs at the left and All and each class of the grade at the right: All shows the grade with its classes, a class its week, the days down the left),
// Teachers and Subjects (the days down the left, narrowed by grade, class and day). Full and Grades have the day filter too. The times run along the top with the number
// of the lesson; lessons are softly coloured boxes with a line of the subject's colour at the left (or plain, as chosen). The grid fits the window.
// Every view prints, through the preview, as it is shown with its filters. Someone who may read the whole school's timetable sees all four; a teacher without that sees only their own
// lessons. On wide screens Edit lets anybody drag the lines between the boxes (their own sizes, kept on the device) and, for those who may change the
// timetable, drag a lesson to a free time or onto another lesson of its class.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/ids.dart';
import '../session.dart';
import '../timetable/tt_arrange.dart';
import '../timetable/tt_bar.dart';
import '../timetable/tt_data.dart';
import '../timetable/tt_filter.dart';
import '../timetable/tt_move.dart';
import '../timetable/tt_grid.dart';
import '../timetable/tt_pdf.dart';
import '../timetable/tt_sheet.dart' show SheetKind;
import '../timetable/tt_views.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'office_a_terms.dart' show archiveTimetable, deleteTimetable, publishTimetable, renameTimetable;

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


/// May this person change the lessons of the timetable (move them), by what the school has given them?
bool mayMoveLessons(SchoolCtx s) => s.access.anywhere('slots', 'move');

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key, required this.id, this.stream});
  final String id;

  /// A class to start on: the Grades view, its grade and this class.
  final String? stream;
  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  TtViewKind kind = TtViewKind.full;
  bool _chose = false;
  bool colour = true;
  String? teacher, subject;

  /// What each view is narrowed to (grade, class, day). Grades keeps its grade and class tabs here too. Kept while the page is open; the filters of
  /// Teachers and Subjects are also kept on this device.
  final _filters = <String, TtFilter>{};

  /// Whose lessons someone without the whole timetable looks at: null their own, or one of their children (or the student they are).
  String? who;
  bool _ready = false;

  /// Edit is off whenever the page opens. On, the lines can be dragged and, for those who may, lessons moved.
  bool editing = false;
  TtArrange arrange = TtArrange.auto;
  String _arrangeFor = '';
  final hint = ValueNotifier<({bool ok, String text})?>(null);
  TtMoves? _moves;

  String _key(String k) => 'tt:$k';

  @override
  void dispose() {
    hint.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final s = School.of(context);
    final saved = _pref(_key('view${s.id}'));
    final known = TtViewKind.values.where((v) => v.name == saved).firstOrNull;
    kind = known ?? TtViewKind.full;
    _chose = known != null;
    colour = _pref(_key('colour${s.id}')) != 'plain';
    if (kind == TtViewKind.classes) kind = TtViewKind.grades;
    for (final k in const [TtViewKind.teacher, TtViewKind.subject]) {
      final saved = _pref(_key('filter${s.id}:${k.name}'));
      if (saved != null) _filters[k.name] = TtFilter.decode(saved);
    }
    final st = widget.stream;
    if (st != null) {
      kind = TtViewKind.grades;
      _chose = true;
      final grade = s.db.first('SELECT grade FROM streams WHERE id = ?', [bytesOf(st)])?['grade'];
      _filters[TtViewKind.grades.name] = TtFilter(grade: grade == null ? null : hexOf(grade), stream: st);
    }
  }

  TtFilter _filter(TtViewKind k) => _filters[k.name] ?? TtFilter.none;

  void _setFilter(SchoolCtx s, TtViewKind k, TtFilter f) {
    setState(() => _filters[k.name] = f);
    if (k == TtViewKind.teacher || k == TtViewKind.subject) _setPref(_key('filter${s.id}:${k.name}'), f.isEmpty ? null : f.encode());
  }

  void _setKind(SchoolCtx s, TtViewKind k) {
    setState(() {
      kind = k;
      _chose = true;
    });
    _setPref(_key('view${s.id}'), k.name);
  }

  void _setColour(SchoolCtx s, bool on) {
    setState(() => colour = on);
    _setPref(_key('colour${s.id}'), on ? 'colour' : 'plain');
  }

  /// The person's own sizes for this view, read when the view changes.
  TtArrange _arrangement(SchoolCtx s, TtViewKind k) {
    final id = '${s.id}|${k.name}';
    if (_arrangeFor != id) {
      _arrangeFor = id;
      arrange = loadArrange(s.id, k.name);
    }
    return arrange;
  }

  void _arrange(SchoolCtx s, TtViewKind k, TtArrange a) {
    setState(() => arrange = a);
    saveArrange(s.id, k.name, a);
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
        'limits',
        'limit_times',
      },
      query: (db, s) => TtBook.load(db, widget.id, weekdays: teachingWeekdays(readDays(db))),
      builder: (context, full) {
        final whole = mayReadWholeTimetable(s, draft: full.status == 0);
        // someone who may not read the whole timetable sees their own lessons and nothing else
        final students = whole ? const <({String id, String name, String stream})>[] : _students(s);
        final own = whole ? full : full.only(teacher: s.me);
        final kid = students.where((x) => x.id == who).firstOrNull ?? (own.lessons.isEmpty ? students.firstOrNull : null);
        final book = kid == null ? own : TtBook.load(s.db, widget.id, weekdays: teachingWeekdays(readDays(s.db)), student: kid.id);
        final teachers = book.teachersWithLessons, subjects = book.subjectsWithLessons;
        final t = teachers.contains(teacher) ? teacher : (teachers.contains(s.me) ? s.me : teachers.firstOrNull);
        final sub = subjects.contains(subject) ? subject : subjects.firstOrNull;
        // a teacher who has not chosen a view yet opens on their own lessons
        final shownKind = !whole ? (kid == null ? TtViewKind.teacher : TtViewKind.classes) : (!_chose && teachers.contains(s.me) ? TtViewKind.teacher : kind);
        final weekdays = teachingWeekdays(readDays(s.db));
        // what the view is narrowed to, as this timetable can still show it
        var f = _filter(shownKind).valid(book);
        // Grades always has a grade chosen
        if (shownKind == TtViewKind.grades) f = TtFilter(grade: f.grade ?? book.grades.firstOrNull?.id, stream: f.stream, day: f.day).valid(book);
        // a phone shows one day of a table of classes at a time
        final oneDay = tableOnPhone(context) && kid == null && (shownKind == TtViewKind.full || (shownKind == TtViewKind.grades && f.stream == null));
        final today = weekdays.contains(nextSchoolDay(DateTime.now()).weekday) ? nextSchoolDay(DateTime.now()).weekday : weekdays.firstOrNull;
        final d = oneDay ? (f.day ?? today) : f.day;
        final who1 = whole ? t : s.me;
        final layout = kid != null ? classLayout(book, kid.stream, day: f.day) : switch (shownKind) {
          TtViewKind.full => fullLayout(book, onlyDay: d),
          TtViewKind.grades => f.grade == null ? null : (f.stream != null ? classLayout(book, f.stream!, day: f.day) : gradeLayout(book, f.grade!, onlyDay: d)),
          TtViewKind.classes => null,
          TtViewKind.teacher => who1 == null ? null : teacherLayout(book, who1, filter: f),
          TtViewKind.subject => sub == null ? null : subjectLayout(book, sub, filter: f),
        };
        // the grid paints a class's week as a class's, a grade's table as a table
        final gridKind = kid != null || (shownKind == TtViewKind.grades && f.stream != null) ? TtViewKind.classes : shownKind;
        final title = whole ? book.name : (kid == null || kid.id == s.access.self ? 'My lessons' : kid.name);
        // only a child's name is the name of what is open; a whole timetable or "my lessons" is named by the menu entry it was opened from
        final named = !whole && kid != null && kid.id != s.access.self;
        final canEdit = wide && layout != null && layout.rows.isNotEmpty;
        final arr = _arrangement(s, gridKind);
        final move = canEdit && editing && whole && full.status == 0 && mayMoveLessons(s) && (shownKind == TtViewKind.full || shownKind == TtViewKind.grades || shownKind == TtViewKind.classes);
        final mover = move ? (_moves = TtMoves(s, book, widget.id)) : null;
        // a filter that leaves nothing: one line says so, and there is nothing to print
        final nothing = layout != null && !f.isEmpty && layout.isEmpty;
        final controls = _controls(
          context,
          s,
          book,
          whole: whole,
          kid: kid,
          students: students,
          teaches: own.lessons.isNotEmpty,
          kind: shownKind,
          filter: f,
          teachers: teachers,
          subjects: subjects,
          teacher: t,
          subject: sub,
          oneDay: oneDay,
          days: weekdays,
          day: d,
          layout: layout,
          nothing: nothing,
          canEdit: canEdit,
          canMove: move,
          arrangement: arr,
        );
        final body = layout == null || layout.rows.isEmpty
            ? const Padding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Note('This timetable has no lessons here on this device.', tint: Tint.muted),
              )
            : nothing
            ? Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Note(
                  nothingFor(book, switch (shownKind) {
                    TtViewKind.teacher => whole ? book.teacherName(t ?? '') : null,
                    TtViewKind.subject => sub == null ? null : book.subjectName(sub),
                    _ => null,
                  }, oneDay ? f.withDay(d) : f),
                  tint: Tint.muted,
                ),
              )
            : TtGrid(
                key: ValueKey('${gridKind.name}-${f.encode()}-${d ?? 0}-${t ?? ''}-${sub ?? ''}-${kid?.id ?? ''}'),
                book: book,
                layout: layout,
                kind: gridKind,
                colour: colour,
                onTap: (l) => showLesson(context, book, l),
                arrange: arr,
                editing: editing && canEdit,
                onArrange: (a) => _arrange(s, gridKind, a),
                mover: mover,
                onHint: (h) => hint.value = h,
              );
        final tools = _manage(context, s, full);
        final subtitle =
            '${book.termName ?? 'Timetable'}${book.status == 1
                ? ' · published'
                : book.status == 0
                ? ' · draft'
                : ''}';
        final hintBar = ValueListenableBuilder<({bool ok, String text})?>(
          valueListenable: hint,
          builder: (context, h, _) => h == null
              ? const SizedBox.shrink()
              : Container(
                  key: const ValueKey('drag-hint'),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: h.ok ? Ex.tealSoft : Ex.redSoft, borderRadius: BorderRadius.circular(12)),
                  child: Text(h.text, style: Ex.text(size: 14, weight: FontWeight.w600, color: h.ok ? Ex.tealInk : Ex.redInk)),
                ),
        );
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
                  if (named) Text(title, style: Ex.heading(size: 17), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(subtitle, style: Ex.text(size: named ? 12.5 : 14, color: kMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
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
                    Expanded(child: Heading(title, named: named, subtitle: subtitle)),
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
                hintBar,
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Ex.white,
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
    required TtFilter filter,
    required List<String> teachers,
    required List<String> subjects,
    required String? teacher,
    required String? subject,
    required bool oneDay,
    required List<int> days,
    required int? day,
    required TtLayout? layout,
    required bool nothing,
    required bool canEdit,
    required bool canMove,
    required TtArrange arrangement,
  }) {
    final wide = isWide(context);
    final inClass = kind == TtViewKind.grades && filter.stream != null;
    final gridKind = kid != null || inClass ? TtViewKind.classes : kind;
    final printing = Tip(
      icon: Icons.print_outlined,
      label: 'Print',
      onPressed: layout == null || layout.rows.isEmpty || nothing
          ? null
          : () => printTimetable(
              context,
              book,
              kind: kind,
              grade: filter.grade,
              stream: filter.stream,
              teacher: whole ? teacher : s.me,
              subject: subject,
              filter: kind == TtViewKind.full || kind == TtViewKind.grades ? TtFilter(day: day) : filter,
              school: s.name,
              whole: whole,
              arrange: arrangement,
              sections: kid == null ? null : [TtSection(filteredTitle(book, book.streamLabel(kid.stream), TtFilter(day: filter.day)), layout, TtViewKind.classes, sheet: SheetKind.classSheet, ref: kid.stream)],
            ),
    );
    final views = Segments<TtViewKind>(
      items: const [
        (TtViewKind.full, 'Full'),
        (TtViewKind.grades, 'Grades'),
        (TtViewKind.teacher, 'Teachers'),
        (TtViewKind.subject, 'Subjects'),
      ],
      value: kind,
      expand: wide,
      height: wide ? 36 : 44,
      onChanged: (k) => _setKind(s, k),
    );
    final colourTip = Tip(icon: colour ? Icons.palette_outlined : Icons.grid_on_outlined, label: colour ? 'Plain' : 'Colour', onPressed: () => _setColour(s, !colour));
    void narrow(TtFilter f) => _setFilter(s, kind, f);
    Widget pick<T>(String label, T? value, List<ExChoice<T>> choices, ValueChanged<T?> on) => SizedBox(
      width: wide ? 260 : double.infinity,
      child: ExSelect<T>(label: label, choices: choices, value: value, onChanged: on, showLabel: false, hint: 'Choose'),
    );
    // the chosen teacher or subject, then the filters that narrow it
    final lead = whole && kind == TtViewKind.teacher
        ? pick<String>('Teacher', teacher, [for (final t in teachers) ExChoice(t, book.teacherName(t))], (v) {
            if (v != null) setState(() => this.teacher = v);
          })
        : whole && kind == TtViewKind.subject
        ? pick<String>('Subject', subject, [for (final x in subjects) ExChoice(x, book.subjectName(x))], (v) {
            if (v != null) setState(() => this.subject = v);
          })
        : null;
    final filters = kid != null
        ? TtFilterBar(book: book, filter: filter, days: days, showGrade: false, showStream: false, onChanged: narrow)
        : switch (kind) {
            TtViewKind.teacher || TtViewKind.subject => TtFilterBar(book: book, filter: filter, days: days, lead: lead, onChanged: narrow),
            TtViewKind.full => TtFilterBar(book: book, filter: filter, days: days, showGrade: false, showStream: false, allDays: !oneDay, shownDay: day, onChanged: narrow),
            TtViewKind.grades => TtFilterBar(book: book, filter: filter, days: days, showGrade: false, showStream: false, allDays: !oneDay, shownDay: day, onChanged: narrow),
            TtViewKind.classes => const SizedBox.shrink(),
          };
    final tabs = whole && kind == TtViewKind.grades
        ? TtGradeTabs(
            book: book,
            grade: filter.grade,
            stream: filter.stream,
            onGrade: (g) => narrow(filter.chooseGrade(book, g)),
            onStream: (c) => narrow(c == null ? TtFilter(grade: filter.grade, day: filter.day) : filter.chooseStream(book, c)),
          )
        : null;
    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 0 : 14, wide ? 0 : 10, wide ? 0 : 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            Row(
              children: [
                if (whole) Expanded(child: views) else const Spacer(),
                if (canEdit) ...[
                  const SizedBox(width: 14),
                  Text('Edit', style: Ex.text(size: 14, weight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  ExSwitch(value: editing, semanticLabel: 'Edit', onChanged: (v) => setState(() => editing = v)),
                ],
                const SizedBox(width: 8),
                colourTip,
                const SizedBox(width: 8),
                printing,
              ],
            )
          else ...[
            if (whole) views,
            if (whole) const SizedBox(height: 8),
            Row(
              children: [
                const Spacer(),
                colourTip,
                const SizedBox(width: 8),
                printing,
              ],
            ),
          ],
          if (canEdit && editing) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    canMove ? 'Drag the lines to change the sizes. Drag a lesson to a free time, or onto another lesson of its class.' : 'Drag the lines to change the sizes. They are kept on this device.${whole && book.status == 1 && mayMoveLessons(s) ? ' Lessons are moved in a draft, before it is published.' : ''}',
                    style: Ex.text(size: 13, color: kMuted),
                  ),
                ),
                if (!arrangement.isAuto) Tip(icon: Icons.grid_on_outlined, label: 'Fit the window', onPressed: () => _arrange(s, gridKind, TtArrange.auto)),
                if (canMove && _moves != null && _moves!.canUndo) ...[const SizedBox(width: 8), Tip(icon: Icons.undo, label: 'Undo', onPressed: () => _moves!.undo())],
              ],
            ),
          ],
          if (!whole && students.length + (teaches ? 1 : 0) > 1) ...[
            const SizedBox(height: 10),
            Segments<String>(
              items: [if (teaches) ('', 'My lessons'), for (final x in students) (x.id, x.name)],
              height: wide ? 36 : 44,
              value: kid?.id ?? '',
              expand: false,
              onChanged: (v) => setState(() => who = v),
            ),
          ],
          if (tabs != null) ...[const SizedBox(height: 10), tabs],
          const SizedBox(height: 10),
          filters,
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

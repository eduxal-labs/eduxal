// Classes (teacher view): the streams the user teaches or holds (class teacher, or register cover
// with its end date), what each needs now, marking and report comments. Everything is read from
// the school's tables on this device; writes are actions (registers.take, assessments.create,
// homeworks.set, results.review/override/score, reports.comment, lines.comment).
// Phone: one column. Desktop: streams in the main column, marking and comments in the right rail.

import '../exams/new_exam.dart' show openPaperMarks;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../content/demo_content.dart' show demoLessonId;
import '../data/days.dart';
import '../content/pages.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'area_requests.dart' show RequestsRow;
import 'classes_comments.dart';
import 'classes_data.dart';
import 'classes_register.dart';
import 'classes_review.dart';
import 'classes_scan.dart';
import 'classes_stream.dart';
import 'student_page.dart' show StudentPage;
import 'classes_ui.dart';
import 'classes_work.dart';
import '../work/work_page.dart';
import 'exam_marks.dart';

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return ScanCounts(
      school: s.id,
      builder: (context, sheets) => SchoolWatch<_Overview>(
        tables: classTables,
        query: (db, s) => _Overview.load(s),
        builder: (context, v) {
          final wide = isWide(context);
          final streams = ManagedList<_StreamRow>(
            id: 'my-classes',
            what: 'classes',
            specs: [
              const FilterSpec('state', 'Needs', [('due', 'Register due'), ('review', 'To review'), ('scans', 'Scans due'), ('done', 'Register taken')]),
              const FilterSpec('role', 'I am', [('cover', 'Covering'), ('own', 'On my own classes')]),
            ],
            rowsFor: (f) => [
              for (final r in v.streams)
                if (_needs(r, f['state']) && (f['role'] == null || (f['role'] == 'cover') == (r.cover != null)))
                  r,
            ],
            keyOf: (r) => r.id,
            empty: Group(
              title: 'My classes',
              empty: 'You have no classes at this school yet.',
              children: [
                if (v.canSetWork && wide) Item(icon: Icons.add, tint: Tint.teal, title: 'Set new work', meta: 'Assessment or homework for a class you teach', onTap: () => openNewWork(context)),
              ],
            ),
            builder: (context, rows, sel) => Group(
              title: 'My classes',
              empty: 'You have no classes at this school yet.',
              children: [
                if (v.canSetWork && wide)
                  Item(icon: Icons.add, tint: Tint.teal, title: 'Set new work', meta: 'Assessment or homework for a class you teach', onTap: () => openNewWork(context)),
                for (final r in rows)
                  Item(
                    icon: Icons.menu_book_outlined,
                    tint: r.cover != null ? Tint.amber : Tint.ink,
                    title: r.name,
                    tag: r.cover != null ? 'Cover' : null,
                    tagTint: Tint.amber,
                    meta: r.meta,
                    right: r.state,
                    rightTint: r.stateTint,
                    onTap: () => openStream(context, r.id),
                  ),
              ],
            ),
          );
          final marking = ManagedList<Work>(
            id: 'my-marking',
            what: 'work',
            specs: [
              FilterSpec('class', 'Class', [for (final n in {for (final w in v.marking) w.streamName}) (n, n)]),
              const FilterSpec('state', 'Needs', [('review', 'Review'), ('scan', 'Scans')]),
            ],
            rowsFor: (f) => [
              for (final w in v.marking)
                if ((f['class'] == null || w.streamName == f['class']) && (f['state'] == null || (f['state'] == 'review') == (w.unsure > 0))) w,
            ],
            keyOf: (w) => w.id,
            empty: Group(title: 'Marking', top: wide ? 0 : 22, empty: 'Nothing to mark right now.', children: const []),
            builder: (context, rows, sel) => Group(
              title: 'Marking',
              top: wide ? 0 : 22,
              empty: 'Nothing to mark right now.',
              children: [
                for (final w in rows)
                  Item(
                    icon: w.unsure > 0 ? Icons.rate_review_outlined : Icons.document_scanner_outlined,
                    tint: w.unsure > 0 ? Tint.amber : Tint.ink,
                    title: w.title,
                    meta: [w.streamName, w.state, if ((sheets[w.id] ?? 0) > 0) '${plural(sheets[w.id]!, 'sheet')} to upload'].join(' · '),
                    onTap: () => w.unsure > 0 ? openReview(context, w.id) : openScan(context, w.id),
                  ),
              ],
            ),
          );
          final papers = papersToMark(s);
          final exams = ManagedList<dynamic>(
            id: 'my-exam-marks',
            what: 'papers',
            specs: [
              FilterSpec('class', 'Class', [for (final n in {for (final p in papers) p.streamName}) (n, n)]),
              const FilterSpec('state', 'Marks', [('in', 'All in'), ('left', 'Still to enter')]),
            ],
            rowsFor: (f) => [
              for (final p in papers)
                if ((f['class'] == null || p.streamName == f['class']) && (f['state'] == null || (f['state'] == 'in') == (p.entered >= p.students))) p,
            ],
            keyOf: (p) => '${p.paper}-${p.stream}',
            builder: (context, rows, sel) => Group(
              title: 'Exam marks',
              children: [
                for (final p in rows)
                  Item(
                    icon: Icons.fact_check_outlined,
                    tint: p.entered >= p.students ? Tint.teal : Tint.amber,
                    title: p.title,
                    meta: '${p.streamName} · ${p.entered} of ${p.students} marks in',
                    onTap: () => openPaperMarks(context, paper: p.paper, stream: p.stream, old: () => PaperMarksPage(paper: p.paper, stream: p.stream)),
                  ),
              ],
            ),
          );
          final comments = ManagedList<_Comments>(
            id: 'my-comments',
            what: 'classes',
            specs: [
              FilterSpec('class', 'Class', [for (final n in {for (final c in v.comments) c.streamName}) (n, n)]),
              const FilterSpec('state', 'Comments', [('missing', 'Still to write'), ('done', 'All written')]),
            ],
            rowsFor: (f) => [
              for (final c in v.comments)
                if ((f['class'] == null || c.streamName == f['class']) && (f['state'] == null || (f['state'] == 'missing') == (c.missing > 0))) c,
            ],
            keyOf: (c) => '${c.stream}-${c.title}',
            builder: (context, rows, sel) => Group(
              title: 'Report comments',
              children: [
                for (final c in rows)
                  Item(
                    icon: Icons.edit_note,
                    tint: c.missing > 0 ? Tint.amber : Tint.teal,
                    title: '${c.streamName} · ${c.title}',
                    meta: '${c.written} of ${c.total} written',
                    onTap: () => openComments(context, c.stream),
                  ),
              ],
            ),
          );
          return NoChrome(child: SectionPage(
            fab: v.canSetWork && !wide ? AddFab(tooltip: 'Set new work', onPressed: () => openNewWork(context), make: const Make('assessments')) : null,
            rail: wide ? [Narrow(marking), Narrow(exams), Narrow(comments)] : const [],
            children: [
              streams,
              if (!wide) ...[marking, exams, comments],
              const RequestsRow(area: 'classes'),
            ],
          ));
        },
      ),
    );
  }
}

/// Whether a class row is in the "Needs" filter ([need] null: no filter).
bool _needs(_StreamRow r, String? need) {
  final st = r.state ?? '';
  return switch (need) {
    null => true,
    'due' => st == 'Register due',
    'review' => st.endsWith('to review'),
    'scans' => st == 'Scans due',
    _ => st.startsWith('Taken'),
  };
}

class _StreamRow {
  _StreamRow(this.id, this.name, this.meta, this.state, this.stateTint, this.cover);
  final String id;
  final String name;
  final String meta;
  final String? state;
  final Tint stateTint;
  final int? cover;
}

class _Comments {
  _Comments(this.stream, this.streamName, this.title, this.written, this.total);
  final String stream;
  final String streamName;
  final String title;
  final int written;
  final int total;
  int get missing => total - written;
}

class _Overview {
  _Overview(this.streams, this.marking, this.comments, this.canSetWork, this.registersDue, this.toReview, this.students);
  final List<_StreamRow> streams;
  final List<Work> marking;
  final List<_Comments> comments;
  final bool canSetWork;
  final int registersDue;
  final int toReview;
  final int students;

  static _Overview load(SchoolCtx s) {
    final db = s.db;
    final a = s.access;
    final weekday = isSchoolDay(DateTime.now());
    final rows = <_StreamRow>[];
    var due = 0, students = 0;
    final all = works(db, a);
    for (final st in a.streams) {
      final name = streamName(db, st);
      final size = streamSize(db, st);
      students += size;
      final subjects = [
        for (final t in a.liveTeaching.where((t) => t.stream == st)) shortSubject((db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(t.subject)]) as String?) ?? ''),
      ];
      final cover = coverUntil(a, st);
      final held = a.classStreams.containsKey(st);
      final parts = <String>[
        if (held && cover == null) 'Class teacher',
        ...subjects,
        if (held && cover != null && subjects.isEmpty) 'Register only · cover until ${longDay(cover)}',
        if (held && cover != null && subjects.isNotEmpty) 'Register cover until ${longDay(cover)}',
        plural(size, 'student'),
      ];
      String? state;
      var tint = Tint.muted;
      final reg = held ? registerToday(db, st) : null;
      final mine = all.where((w) => w.stream == st);
      final unsure = mine.fold(0, (x, w) => x + w.unsure);
      if (held && weekday && reg == null) {
        state = 'Register due';
        tint = Tint.red;
        due++;
      } else if (unsure > 0) {
        state = '$unsure to review';
        tint = Tint.amber;
      } else if (mine.any((w) => w.scansDue)) {
        state = 'Scans due';
        tint = Tint.amber;
      } else if (reg != null) {
        state = 'Taken ${time(reg.created)}';
        tint = Tint.teal;
      }
      rows.add(_StreamRow(st, name, parts.join(' · '), state, tint, cover));
    }
    rows.sort((x, y) {
      final c = (x.cover == null ? 0 : 1).compareTo(y.cover == null ? 0 : 1);
      return c != 0 ? c : x.name.compareTo(y.name);
    });
    final marking = [
      for (final w in all)
        if (w.unsure > 0 || w.problems > 0 || w.reading > 0 || w.scansDue) w,
    ]..sort((x, y) => (y.unsure > 0 ? 1 : 0).compareTo(x.unsure > 0 ? 1 : 0));
    final comments = <_Comments>[];
    for (final st in a.streams) {
      final r = reportSet(db, a, st);
      if (r == null) continue;
      final name = streamName(db, st);
      if (isClassTeacher(a, st)) comments.add(_Comments(st, name, r.title, r.classWritten, r.total));
      if (r.subject != null && r.lineTotal > 0) comments.add(_Comments(st, name, '${shortSubject(r.subject!.name)} · ${r.title}', r.lineWritten, r.lineTotal));
    }
    return _Overview(
      rows,
      marking,
      comments,
      mayMakeAny(db, a),
      due,
      all.fold(0, (x, w) => x + w.unsure),
      students,
    );
  }
}

/// Where a stream sits, for access checks.
List<Place> streamChain(String stream) => [(scope: Scope.stream, object: stream)];

/// Take the register for a stream today.
void openRegister(BuildContext context, String stream) => go(context, RegisterPage(stream: stream));

/// Review AI marks for an assessment, homework or paper.
void openReview(BuildContext context, String item, {String? student}) => go(context, ReviewPage(item: item, student: student));

/// An assessment or homework: its page, for whoever the school lets see it.
void openWork(BuildContext context, String item, {String? tab}) => go(context, WorkPage(item: item, tab: tab));

/// Scan papers for an assessment or homework (its page, on the Scans tab).
void openScan(BuildContext context, String item) => go(context, WorkPage(item: item, tab: 'scans'));

/// Write report comments for a stream.
void openComments(BuildContext context, String stream) => go(context, CommentsPage(stream: stream));

/// One stream's page.
void openStream(BuildContext context, String stream) => go(context, StreamPage(stream: stream));

/// One student: the one student page, with what this person's rights allow.
void openStudent(BuildContext context, String student, {String? stream}) => go(context, StudentPage(student: student, stream: stream));

/// Enter scores by hand for an assessment or homework.
void openScoresPage(BuildContext context, String item) => go(context, ScoresPage(item: item));

/// The work page of an assessment or homework (where scores by hand are one of its menu entries).
void openScores(BuildContext context, String item) => go(context, WorkPage(item: item));

/// Set new work: asks assessment or homework, then the three steps.
Future<void> openNewWork(BuildContext context, {String? allocation}) async {
  final kind = await openSheet<int>(
    context,
    title: 'Set new work',
    builder: (c) => KindChoice(onPick: (k) => Navigator.of(c).pop(k)),
  );
  if (kind == null || !context.mounted) return;
  go(context, NewWorkPage(homework: kind == 1, allocation: allocation));
}

/// START screens for this section (e.g. sunrise/classes/register).
void dev(BuildContext c, SchoolCtx s, String key) {
  final db = s.db;
  final a = s.access;
  final cls = a.classStreams.entries.where((e) => e.value == null && !a.shut.contains(e.key)).map((e) => e.key).firstOrNull ?? a.streams.firstOrNull;
  final all = works(db, a);
  Widget wrap(Widget page) => School(ctx: s, child: page);
  void open(Widget page) => go(c, wrap(page));
  switch (key) {
    case 'stream':
      if (cls != null) open(StreamPage(stream: cls));
    case 'student':
      if (cls == null) return;
      final kids = pupils(db, a, cls);
      final kid = kids.where((p) => p.mine).firstOrNull ?? kids.firstOrNull;
      if (kid != null) open(StudentPage(student: kid.id, stream: cls));
    case 'register':
      if (cls != null) open(RegisterPage(stream: cls));
    case 'register-cover':
      final c = a.classStreams.entries.where((e) => e.value != null).map((e) => e.key).firstOrNull;
      if (c != null) open(RegisterPage(stream: c));
    case 'register-marked':
      if (cls == null) return;
      final kids = pupils(db, a, cls);
      if (kids.length > 5) open(RegisterPage(stream: cls, marks: {kids[1].id: (2, 0), kids[3].id: (1, 0), kids[4].id: (2, 2)}));
    case 'newwork':
      open(const NewWorkPage(homework: false));
    case 'newwork2':
      open(const NewWorkPage(homework: false, step: 2));
    case 'newwork3':
      open(const NewWorkPage(homework: false, step: 3));
    case 'homework':
      open(const NewWorkPage(homework: true));
    case 'scan':
      final w = all.where((w) => w.scansDue).firstOrNull ?? all.where((w) => w.waitingForScans).firstOrNull;
      if (w != null) open(WorkPage(item: w.id, tab: 'scans'));
    case 'scan-sample':
      final w = all.where((w) => w.scansDue).firstOrNull ?? all.where((w) => w.waitingForScans).firstOrNull;
      if (w == null) return;
      sampleSheets(s, w.id);
      open(WorkPage(item: w.id, tab: 'scans'));
    case 'review':
      final w = all.where((w) => w.unsure > 0).firstOrNull;
      if (w != null) open(ReviewPage(item: w.id));
    case 'comments':
      if (cls != null) open(CommentsPage(stream: cls));
    case 'scores':
      final w = all.where((w) => w.got > 0 && w.unsure == 0).firstOrNull ?? all.firstOrNull;
      if (w != null) open(ScoresPage(item: w.id));
    case 'syllabus' || 'topic' || 'questions' || 'lesson':
      final t = a.liveTeaching.firstOrNull;
      if (t == null) return;
      final name = (db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(t.subject)]) as String?) ?? 'Subject';
      final top = db.first('SELECT id, name FROM topics WHERE subject = ? ORDER BY position LIMIT 1', [bytesOf(t.subject)]);
      if (key == 'syllabus' || top == null) return open(SyllabusPage(subject: t.subject, name: name));
      if (key == 'lesson') return open(LessonPage(id: demoLessonId, version: '', name: 'Adding fractions'));
      open(TopicPage(topic: hexOf(top['id']), name: (top['name'] as String?) ?? '', tab: key == 'questions' ? 'questions' : 'lessons'));
  }
}

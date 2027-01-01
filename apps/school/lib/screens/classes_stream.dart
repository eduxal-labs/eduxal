// One stream's page (tiles, what to do now, students, work this term) and one student as their
// teacher sees them. A student the teacher is also a guardian of is marked "your child".

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../analytics/ui/analysis_page.dart' show openAnalysis;
import '../data/days.dart';
import '../content/pages.dart';

import '../data/access.dart' show Scope;
import '../data/ids.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../idcard/idcard_view.dart' show mayShowIdCard, printClassIdCards;
import 'class_board.dart';
import 'class_exams.dart' show ClassExamsTab;
import 'classes.dart';
import 'grades_class.dart' show AttendanceTab;
import 'classes_data.dart';
import 'classes_ui.dart';
import 'work_edit.dart' show WorkMenu, canDeleteWork, deleteWorkNow, workDeleteProblem;

class _Row {
  _Row(this.p, this.att, this.mastery, this.last);
  final Pupil p;
  final double? att;
  final double? mastery;
  final String last;
}

class _StreamData {
  _StreamData({
    required this.name,
    required this.size,
    required this.girls,
    required this.held,
    required this.classTeacher,
    required this.cover,
    required this.subjects,
    required this.register,
    required this.work,
    required this.rows,
    required this.reports,
    required this.classMastery,
    required this.board,
  });
  final String name;
  final int size;
  final int girls;
  final bool held;
  final bool classTeacher;
  final int? cover;
  final List<Taught> subjects;
  final ({int created, String staff, int late, int absent})? register;
  final List<Work> work;
  final List<_Row> rows;
  final ReportSet? reports;
  final double? classMastery;
  final ClassBoardData board;

  int get unsure => work.fold(0, (a, w) => a + w.unsure);
  Taught? get subject => subjects.firstOrNull;
}

class StreamPage extends StatefulWidget {
  const StreamPage({super.key, required this.stream});
  final String stream;
  @override
  State<StreamPage> createState() => _StreamPageState();
}

class _StreamPageState extends State<StreamPage> {
  String get stream => widget.stream;
  late String _tab = classTabMemory[stream] ?? 'students';

  static _StreamData _load(SchoolCtx s, String stream) {
    final db = s.db;
    final a = s.access;
    final subjects = taught(db, a, stream: stream);
    final kids = pupils(db, a, stream);
    final work = works(db, a, stream: stream);
    final mine = {for (final w in work) w.id: w};
    final rows = <_Row>[];
    final sub = subjects.firstOrNull;
    for (final k in kids) {
      var last = '—';
      if (mine.isNotEmpty) {
        final r = db.first('SELECT item, score FROM results WHERE student = ? AND item IN (${List.filled(mine.length, '?').join(', ')}) ORDER BY updated DESC LIMIT 1', [
          bytesOf(k.id),
          ...mine.keys.map(bytesOf),
        ]);
        if (r != null) {
          final w = mine[hexOf(r['item'])]!;
          last = '${w.title.replaceFirst('${shortSubject(w.subjectName)} ', '')} · ${r['score']} / ${w.marks}';
        }
      }
      rows.add(_Row(k, attendanceRate(db, stream, k.id), sub == null ? null : mastery(db, sub.subject, student: k.id), last));
    }
    final cover = coverUntil(a, stream);
    return _StreamData(
      name: streamName(db, stream),
      size: kids.length,
      girls: kids.where((k) => k.gender == 1).length,
      held: a.classStreams.containsKey(stream),
      classTeacher: isClassTeacher(a, stream),
      cover: cover,
      subjects: subjects,
      register: registerToday(db, stream),
      work: work,
      rows: rows,
      reports: reportSet(db, a, stream),
      classMastery: sub == null ? null : mastery(db, sub.subject, stream: stream),
      board: ClassBoardData.load(s, stream, subject: sub?.subject),
    );
  }

  void _pick(String v) {
    classTabMemory[stream] = v;
    setState(() => _tab = v);
  }

  @override
  Widget build(BuildContext context) {
    return SchoolWatch<_StreamData>(
      tables: classTables,
      query: (db, s) => _load(s, stream),
      builder: (context, d) {
        final wide = isWide(context);
        final teach = d.subjects.map((t) => shortSubject(t.subjectName)).join(' and ');
        final sub = [
          if (d.classTeacher) 'You are the class teacher',
          if (d.cover != null) 'Register cover until ${longDay(d.cover!)}',
          if (teach.isNotEmpty) d.classTeacher || d.cover != null ? 'you teach $teach' : 'You teach $teach',
        ].join(' · ');
        final reg = d.register;
        final weekend = !isSchoolDay(DateTime.now());
        final due = d.held && reg == null && !weekend;
        final problems = d.work.fold(0, (a, w) => a + w.problems);
        final scans = d.work.where((w) => w.scansDue).toList();
        final reviewing = d.work.where((w) => w.unsure > 0).toList();
        final showReports = d.reports != null && (d.classTeacher || d.subject != null);

        // the tabs this person may see
        final tabs = <(String, String)>[
          ('students', 'Students'),
          ('exams', 'Exams'),
          if (d.subjects.isNotEmpty || d.work.isNotEmpty) ('work', 'Work'),
          if (d.held || reg != null || d.board.days.isNotEmpty) ('attendance', 'Attendance'),
          if (d.subject != null) ('lessons', 'Lessons'),
          if (showReports) ('reports', 'Reports'),
        ];
        final tab = tabs.any((t) => t.$1 == _tab) ? _tab : 'students';
        void toTab(String k) => tabs.any((t) => t.$1 == k) ? _pick(k) : null;

        final extra = BoardExtra(
          teaches: d.subjects.isNotEmpty,
          subject: d.subject == null ? null : shortSubject(d.subject!.subjectName),
          unsure: d.unsure,
          problems: problems,
          scans: scans.length,
          registerDue: due,
          weekend: weekend,
          held: d.held,
          coverUntil: d.cover == null ? null : longDay(d.cover!),
          reportsWritten: showReports ? (d.classTeacher ? d.reports!.classWritten : d.reports!.lineWritten) : null,
          reportsTotal: showReports ? (d.classTeacher ? d.reports!.total : d.reports!.lineTotal) : null,
        );
        final board = ClassBoard(
          data: d.board,
          stream: stream,
          extra: extra,
          go: BoardGo(
            students: () => toTab('students'),
            attendance: d.held && reg == null ? () => openRegister(context, stream) : () => toTab('attendance'),
            average: showReports ? () => toTab('reports') : () => toTab('students'),
            mastery: d.subject != null ? () => toTab('lessons') : () => toTab('students'),
            compare: () => toTab('students'),
            mark: () => toTab('work'),
          ),
        );

        final now = <NowItem>[
          if (due) (text: 'Take today\'s register', tone: Tone.bad, onTap: () => openRegister(context, stream)),
          if (d.unsure > 0) (text: '${plural(d.unsure, 'AI mark')} to review', tone: Tone.wait, onTap: () => openReview(context, reviewing.first.id)),
          if (problems > 0) (text: '${plural(problems, 'scanned page')} to sort out', tone: Tone.wait, onTap: () => openScan(context, d.work.firstWhere((w) => w.problems > 0).id)),
          if (scans.isNotEmpty) (text: 'Upload scans for ${scans.first.title}', tone: Tone.wait, onTap: () => openScan(context, scans.first.id)),
        ];
        final actions = <Tip>[
          if (d.held) Tip(icon: Icons.fact_check_outlined, label: reg == null ? 'Take register' : 'Register', primary: due, onPressed: () => openRegister(context, stream)),
          if (d.subjects.isNotEmpty)
            Tip(icon: Icons.add, label: 'Set new work', primary: !due, onPressed: () => openNewWork(context, allocation: d.subject!.allocation)),
          if (scans.isNotEmpty) Tip(icon: Icons.document_scanner_outlined, label: 'Upload scans', onPressed: () => openScan(context, scans.first.id)),
          if (d.subjects.isNotEmpty && d.work.isNotEmpty) Tip(icon: Icons.edit_outlined, label: 'Enter scores', onPressed: () => _pickScores(context, d.work)),
          if (showReports) Tip(icon: Icons.edit_note, label: 'Report comments', onPressed: () => openComments(context, stream)),
          if (d.size > 0 && mayShowIdCard(School.of(context), '', [(scope: Scope.stream, object: stream)])) Tip(icon: LucideIcons.idCard, label: 'ID cards', onPressed: () => printClassIdCards(context, stream, d.name)),
          if (d.subject != null) Tip(icon: LucideIcons.bookOpen, label: 'Lessons and questions', onPressed: () => go(context, SyllabusPage(subject: d.subject!.subject, name: d.subject!.subjectName))),
          if ((d.held || d.subjects.isNotEmpty) && School.of(context).db.value('SELECT 1 FROM results r JOIN papers p ON p.id = r.item JOIN streams c ON c.grade = p.grade WHERE c.id = ? AND r.kind = 2 AND r.status >= 1 LIMIT 1', [bytesOf(stream)]) != null)
            Tip(icon: LucideIcons.chartLine, label: 'Analysis', hint: 'Analysis of the exams', onPressed: () => openAnalysis(context, cls: stream)),
        ];
        final subName = d.subject == null ? null : shortSubject(d.subject!.subjectName);

        final students = ManagedList<_Row>(
          id: 'class-students',
          what: 'students',
          specs: [
            const FilterSpec('who', 'Who', [('mine', 'Your child'), ('low', 'Attendance under 80%')]),
          ],
          rowsFor: (f) => [
            for (final r in d.rows)
              if (f['who'] == null || (f['who'] == 'mine' ? r.p.mine : (r.att != null && r.att! < 0.8))) r,
          ],
          keyOf: (r) => r.p.id,
          empty: Group(title: '', top: 6, empty: 'No students are placed here yet.', children: const []),
          builder: (context, rows, sel) => wide
              ? TableCard(
                  title: '',
                  top: 8,
                  cols: [
                    const Col('Student', flex: 16),
                    const Col('Adm', flex: 6),
                    const Col('Attendance', flex: 10),
                    if (subName != null) Col(subName, flex: 8),
                    if (subName != null) const Col('Last result', flex: 11),
                  ],
                  rows: [
                    for (final r in rows)
                      [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(r.p.name, style: Ex.text(size: 14, weight: FontWeight.w600)),
                            if (r.p.mine) const Pill('Your child', tint: Tint.teal),
                          ],
                        ),
                        '${r.p.number}',
                        pct(r.att),
                        if (subName != null) pct(r.mastery == null ? null : r.mastery! / 100),
                        if (subName != null) r.last,
                      ],
                  ],
                  empty: 'No students are placed here yet.',
                  onTap: (i) => openStudent(context, rows[i].p.id, stream: stream),
                )
              : Group(
                  title: '',
                  top: 6,
                  empty: 'No students are placed here yet.',
                  children: [
                    for (final r in rows)
                      Item(
                        icon: Icons.person_outline,
                        leading: PersonPhoto(kind: PersonKind.student, id: r.p.id, name: r.p.name, size: 36),
                        title: r.p.name,
                        tag: r.p.mine ? 'Your child' : null,
                        tagTint: Tint.teal,
                        meta: ['Adm ${r.p.number}', 'attendance ${pct(r.att)}', if (subName != null && r.mastery != null) '$subName ${pct(r.mastery! / 100)}'].join(' · '),
                        onTap: () => openStudent(context, r.p.id, stream: stream),
                      ),
                  ],
                ),
        );

        final todo = Group(
          title: 'To do',
          top: 6,
          children: [
            for (final w in reviewing) Item(icon: Icons.rate_review_outlined, tint: Tint.amber, title: 'Review ${plural(w.unsure, 'AI mark')}', meta: w.title, onTap: () => openReview(context, w.id)),
            for (final w in d.work.where((w) => w.problems > 0))
              Item(icon: Icons.document_scanner_outlined, tint: Tint.amber, title: 'Sort out ${plural(w.problems, 'scanned page')}', meta: w.title, onTap: () => openScan(context, w.id)),
            for (final w in scans)
              Item(icon: Icons.document_scanner_outlined, tint: Tint.ink, title: 'Upload scans', meta: '${w.title} · due ${dueWords(w.due!)}', onTap: () => openScan(context, w.id)),
          ],
        );
        final s = School.of(context);
        final workGroup = ManagedList<Work>(
          id: 'class-work',
          what: 'work',
          specs: [
            const FilterSpec('kind', 'Kind', [('assessment', 'Assessments'), ('homework', 'Homework')]),
            const FilterSpec('state', 'State', [('review', 'To review'), ('marks', 'Marks in'), ('none', 'No marks yet')]),
          ],
          rowsFor: (f) => [
            for (final w in d.work)
              if ((f['kind'] == null || (f['kind'] == 'homework') == w.homework) && (f['state'] == null || (f['state'] == 'review' ? w.unsure > 0 : (f['state'] == 'marks' ? w.got > 0 : w.got == 0)))) w,
          ],
          keyOf: (w) => w.id,
          actions: [
            if (d.work.any((w) => canDeleteWork(s, w.id)))
              BulkAction<Work>(
                icon: LucideIcons.trash2,
                label: 'Delete',
                danger: true,
                done: 'deleted',
                reason: (w) => workDeleteProblem(s, w.id),
                ask: BulkAsk(title: 'Delete this work?', yes: 'Delete', names: (w) => w.title),
                run: (w) async {
                  deleteWorkNow(s, w.id);
                  return null;
                },
              ),
          ],
          empty: Group(title: 'Work this term', empty: d.subjects.isEmpty ? null : 'No work set yet this term.', children: const []),
          builder: (context, rows, sel) => Group(
            title: 'Work this term',
            count: rows.isEmpty ? null : rows.length,
            empty: d.subjects.isEmpty ? null : 'No work set yet this term.',
            children: [
              for (final w in rows)
                SelectableItem(id: w.id, item: Item(
                  icon: Icons.description_outlined,
                  tint: w.unsure > 0
                      ? Tint.amber
                      : w.got > 0
                      ? Tint.teal
                      : Tint.ink,
                  title: w.title,
                  meta: '${dayMonth(w.due ?? w.created)} · ${w.state}',
                  onTap: () => openWork(context, w.id),
                  trailing: WorkMenu(id: w.id),
                )),
            ],
          ),
        );
        final workTab = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (reviewing.isNotEmpty || problems > 0 || scans.isNotEmpty) todo, workGroup]);

        final attendanceTab = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (reg != null)
              Group(
                title: '',
                top: 6,
                children: [
                  Item(
                    icon: Icons.fact_check_outlined,
                    tint: Tint.teal,
                    title: 'Today\'s register',
                    meta: 'Taken at ${time(reg.created)} · ${reg.absent} absent · ${reg.late} late',
                    onTap: () => openRegister(context, stream),
                  ),
                ],
              ),
            AttendanceTab(stream: stream),
          ],
        );

        final lessonsTab = Group(
          title: '',
          top: 6,
          children: [
            for (final t in d.subjects)
              Item(
                icon: LucideIcons.bookOpen,
                title: '${t.subjectName} lessons and questions',
                meta: 'The syllabus, lessons and question banks',
                onTap: () => go(context, SyllabusPage(subject: t.subject, name: t.subjectName)),
              ),
            if (d.subjects.isNotEmpty) Item(icon: Icons.add, tint: Tint.teal, title: 'Set new work', meta: 'Assessment or homework', onTap: () => openNewWork(context, allocation: d.subject!.allocation)),
          ],
        );

        final reportsTab = Group(
          title: '',
          top: 6,
          children: [
            if (d.reports != null)
              Item(
                icon: Icons.edit_note,
                tint: Tint.ink,
                title: 'Report comments',
                meta: '${d.reports!.title} · ${d.classTeacher ? '${d.reports!.classWritten} of ${d.reports!.total} written' : '${d.reports!.lineWritten} of ${d.reports!.lineTotal} written'}',
                onTap: () => openComments(context, stream),
              ),
          ],
        );

        final body = switch (tab) {
          'exams' => ClassExamsTab(stream: stream),
          'work' => workTab,
          'attendance' => attendanceTab,
          'lessons' => lessonsTab,
          'reports' => reportsTab,
          _ => students,
        };
        final top = <Widget>[
          if (wide) ...[
            const Align(alignment: Alignment.centerLeft, child: BackSquare()),
            const SizedBox(height: 14),
            DetailHero(leading: const HeroIcon(Icons.groups_outlined), title: d.name, subtitle: sub, closeRoom: false),
          ] else
            _Head(title: d.name, subtitle: sub),
          if (wide) ...[NowStrip(now), DetailActions(actions)] else ClassQuick(now: now, actions: actions),
          board,
          const SizedBox(height: 6),
        ];
        final content = ClassScroll(
          top: top,
          tabs: tabs.length > 1 ? ClassTabs(tabs: tabs, value: tab, onChanged: _pick) : null,
          body: TabBody(id: tab, child: body),
        );
        if (wide) return Scaffold(body: content);
        return Scaffold(
          appBar: AppBar(
            leadingWidth: 68,
            leading: Navigator.of(context).canPop() ? const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())) : null,
            title: Text('Class', style: Ex.heading(size: 17)),
          ),
          body: content,
        );
      },
    );
  }

  Future<void> _pickScores(BuildContext context, List<Work> list) async {
    if (list.length == 1) return openScoresPage(context, list.first.id);
    final id = await openSheet<String>(
      context,
      title: 'Enter scores for',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final w in list) OptionTile(title: w.title, meta: '${dayMonth(w.due ?? w.created)} · out of ${w.marks}', on: false, onTap: () => Navigator.of(c).pop(w.id)),
        ],
      ),
    );
    if (id != null && context.mounted) openScoresPage(context, id);
  }
}


/// The title block on a phone: the class and who you are to it, small so the board stays in view.
class _Head extends StatelessWidget {
  const _Head({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: Ex.heading(size: 22))),
        if (subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(subtitle, textAlign: TextAlign.center, style: Ex.text(size: 13.5, color: Ex.muted))),
      ],
    ),
  );
}

// The work page: one assessment or homework, opened from everywhere it is listed (Academics, Classes, Home, search, notifications) by whoever the
// school lets see it; what they may do there follows their permissions, action by action.
//
// Top: title, class, subject, same or different, marks, time, due, status (worked out, never set by hand: Draft, Ready, Scanning, Marking,
// To review, Done, Released) and a small progress strip. Icon buttons: Scan first, PDF, the questions with their rubric, Release when it may, and a
// menu (edit, scores by hand, change questions, delete). Then the students: photo, name, number, score, and per row Read, PDF and the scan mark; the
// rest (scores by hand, review answers, absent) in the row's menu. A long press selects several (PDF, absent, release).

import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../content/paper_pdf.dart' show paperTime;
import '../content/pins.dart';
import '../content/print_papers.dart';
import '../data/answers.dart' show SheetProblem;
import '../data/db.dart' show Rec, Watch;
import '../data/ids.dart';
import '../env.dart';
import '../proto/actions.pb.dart';
import '../screens/classes_comments.dart' show ScoresPage;
import '../screens/classes_review.dart' show ReviewPage;
import '../screens/classes_data.dart';
import '../screens/classes_papers.dart';
import '../screens/classes_scan.dart';
import '../screens/office_b_common.dart' show box;
import '../screens/work_edit.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/managed_list.dart';
import '../ui/paging.dart';
import '../ui/person_row.dart';
import '../ui/photo.dart' show ScanView;
import '../ui/scope.dart';
import '../ui/selection.dart';
import 'check_page.dart';
import 'scanning.dart';
import 'state.dart';
import 'widgets.dart';

const _tables = {...classTables, 'absences'};

class WorkPage extends StatefulWidget {
  const WorkPage({super.key, required this.item, this.tab});
  final String item;

  /// 'students' or 'scans'.
  final String? tab;
  @override
  State<WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends State<WorkPage> {
  late String _tab = widget.tab ?? 'students';
  bool _dragging = false;
  final _selection = SelectionController();
  String _find = '';
  int _shown = pageSize;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ScanUploads.watch(School.of(context).sync);
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  String get item => widget.item;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Watch<List<Sheet>>(
      db: s.sync.store.db,
      tables: const {'kv'},
      query: (_) => sheetsFor(s, item),
      builder: (context, local) => SchoolWatch<(Work?, WorkState?)>(
        tables: _tables,
        query: (db, s) {
          final w = workById(db, s.access, item);
          return (w, w == null ? null : workState(db, w, waitingUploads: local.where((x) => x.ready && x.up != SheetUp.failed).length, failedUploads: local.where((x) => x.problem != null || (x.up == SheetUp.failed && x.final_)).length));
        },
        builder: (context, v) {
          final (w, st) = v;
          if (w == null || st == null) {
            return const DrillPage(
              title: 'Work',
              children: [SizedBox(height: 16), Note('This work is not on this device, or you may not open it.', tint: Tint.muted)],
            );
          }
          return _page(context, s, w, st, local);
        },
      ),
    );
  }

  // ---------- the page ----------

  Widget _page(BuildContext context, SchoolCtx s, Work w, WorkState st, List<Sheet> local) {
    final wide = isWide(context);
    final rights = WorkRights(s.access, w);
    final canScan = rights.scan && !w.draft;
    final scans = canScan || local.isNotEmpty || (rights.sort && st.toSort.isNotEmpty);
    final body = [
      _head(s, w, st),
      const SizedBox(height: 12),
      _tools(context, s, w, st, rights),
      if (w.draft) _draftNote(context, s, w, rights),
      ..._notes(s, w, st, local),
      const SizedBox(height: 14),
      if (!w.draft || st.rows.isNotEmpty)
        ListPage(
          tabs: scans
              ? Segments<String>(
                  items: [('students', 'Students'), ('scans', 'Scans${st.toSort.isNotEmpty ? ' · ${st.toSort.length}' : ''}')],
                  value: _tab,
                  expand: false,
                  onChanged: (t) => setState(() => _tab = t),
                )
              : null,
          child: TabBody(id: _tab, child: _tab == 'scans' && scans ? _scans(context, s, w, st, local, rights) : _students(context, s, w, st, rights)),
        ),
    ];
    Widget page = DrillPage(title: w.title, subtitle: '${w.streamName} · ${shortSubject(w.subjectName)}', children: body);
    if (wide && canScan) {
      page = DropTarget(
        onDragEntered: (_) => setState(() => _dragging = true),
        onDragExited: (_) => setState(() => _dragging = false),
        onDragDone: (d) async {
          setState(() => _dragging = false);
          final files = <Picked>[
            for (final f in d.files)
              (path: f.path, name: f.name, size: await f.length(), ext: f.name.contains('.') ? f.name.split('.').last.toLowerCase() : ''),
          ];
          if (files.isEmpty) return;
          await keepScans(s, item, files);
          if (context.mounted) toast('${plural(files.length, 'page')} kept. They upload by themselves.');
        },
        child: Stack(
          children: [
            page,
            if (_dragging)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Ex.ink.withValues(alpha: 0.06),
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Ex.ink, width: 2)),
                      child: Text('Drop the scanned pages here', style: Ex.heading(size: 18, weight: FontWeight.w800)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return page;
  }

  Widget _head(SchoolCtx s, Work w, WorkState st) {
    final p = st.progress;
    final tint = switch (st.status) {
      WorkStatus.draft || WorkStatus.toReview => Tint.amber,
      WorkStatus.done || WorkStatus.released => Tint.teal,
      _ => Tint.ink,
    };
    final complete = st.rows.where((r) => r.mark == ScanMark.complete && !r.hasScore || (r.hasScore && !r.absent)).length;
    Widget stat(String label, String value, {Tint? t}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: t == null ? Ex.heading(size: 19, weight: FontWeight.w800) : Ex.heading(size: 19, weight: FontWeight.w800, color: t.fg)),
        Text(label, style: Ex.text(size: 12, color: kMuted)),
      ],
    );
    final stats = [
      stat('scanned', '${p.scanned}/${p.present}'),
      stat('marked', '${p.marked}'),
      stat('to review', '${p.toReview}', t: p.toReview > 0 ? Tint.amber : null),
      stat('average', p.average == null ? '—' : p.average!.toStringAsFixed(1)),
    ];
    // Four in a row; with large text on a narrow screen they go onto a second line instead of breaking inside the words.
    final roomy = isWide(context) || MediaQuery.textScalerOf(context).scale(12) <= 16;
    return Container(
      key: const Key('workHead'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                key: const Key('workStatus'),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: tint.bg, borderRadius: BorderRadius.circular(999)),
                child: Text(st.status.label, style: Ex.text(size: 13, weight: FontWeight.w700, color: tint.fg)),
              ),
              Pill(w.shared ? 'Same for everyone' : 'Different for each student', tint: Tint.muted),
              Pill(w.homework ? 'Homework' : 'Assessment', tint: Tint.muted),
              Pill('${w.marks} marks', tint: Tint.muted),
              if (w.minutes != null) Pill(paperTime(w.minutes!), tint: Tint.muted),
              if (w.due != null) Pill('Due ${dueWords(w.due!)}', tint: Tint.muted),
            ],
          ),
          if (!w.draft) ...[
            const SizedBox(height: 14),
            if (roomy) Row(children: [for (final x in stats) Expanded(child: x)]) else Wrap(spacing: 24, runSpacing: 10, children: stats),
            if (p.present > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: p.present == 0 ? 0 : p.marked / p.present, minHeight: 5, backgroundColor: const Color(0xFFE9EBF1), color: Ex.teal),
              ),
              const SizedBox(height: 6),
              Text('$complete of ${p.present} complete${st.progress.present < st.rows.length ? ' · ${plural(st.rows.length - st.progress.present, 'student')} absent' : ''}', key: const Key('complete'), style: Ex.text(size: 12.5, color: kMuted)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _draftNote(BuildContext context, SchoolCtx s, Work w, WorkRights rights) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Note('This is a draft. The questions are not accepted yet, and students and guardians see nothing of it.', tint: Tint.amber),
        const SizedBox(height: 10),
        if (rights.questions || rights.accept)
          FilledButton(
            key: const Key('goOn'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => go(context, CheckPage(item: item, then: (c) => Navigator.of(c).pop())),
            child: const Text('Check the questions'),
          ),
      ],
    ),
  );

  List<Widget> _notes(SchoolCtx s, Work w, WorkState st, List<Sheet> local) {
    final waiting = local.where((x) => x.ready && x.up != SheetUp.failed).length;
    final stuck = local.where((x) => x.problem != null || (x.up == SheetUp.failed && x.final_)).length;
    final missing = missingWords(st.rows);
    return [
      if (waiting > 0)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Note(
            s.sync.online && !demoMode ? '${plural(waiting, 'scanned page')} uploading.' : '${plural(waiting, 'scanned page')} kept on this device. They upload when you are online.',
            tint: s.sync.online && !demoMode ? Tint.muted : Tint.amber,
            icon: LucideIcons.cloudUpload,
          ),
        ),
      if (stuck > 0)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Note('${plural(stuck, 'scan')} did not go. Open Scans to try again.', tint: Tint.red, icon: LucideIcons.circleAlert),
        ),
      if (missing.isNotEmpty && !w.draft)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Note(
            'Still missing: ${missing.take(3).join(' · ')}${missing.length > 3 ? ' · and ${missing.length - 3} more' : ''}',
            tint: Tint.amber,
            icon: LucideIcons.fileQuestion,
          ),
        ),
    ];
  }

  // ---------- the icon buttons ----------

  Widget _tools(BuildContext context, SchoolCtx s, Work w, WorkState st, WorkRights r) {
    final spec = workSpec(s, item);
    final canPdf = !w.draft && spec != null && r.papers;
    final releasable = st.rows.where((x) => x.hasScore && !x.released && x.unsure == 0 && x.mark != ScanMark.problem).toList();
    final more = <(String, String, IconData, bool, VoidCallback)>[
      ('edit', 'Edit', LucideIcons.pencil, r.edit, () async {
        if (await editWork(context, item)) setState(() {});
      }),
      ('scores', 'Enter scores by hand', LucideIcons.listChecks, r.score && !w.draft, () => go(context, ScoresPage(item: item))),
      ('change', 'Change the questions', LucideIcons.shuffle, r.questions && !w.draft, () => go(context, CheckPage(item: item, changing: true))),
      ('delete', 'Delete', LucideIcons.trash2, r.delete, () async {
        if (await deleteWork(context, item) && context.mounted) Navigator.of(context).maybePop();
      }),
    ].where((x) => x.$4).toList();
    return Wrap(
      key: const Key('workTools'),
      spacing: 8,
      runSpacing: 8,
      children: [
        if (r.scan && !w.draft) IconBtn(icon: LucideIcons.scanLine, label: 'Scan', hint: 'Scan the papers', primary: true, onPressed: () => startScan(context, s, w)),
        if (canPdf) IconBtn(icon: LucideIcons.printer, label: 'PDF', hint: 'Papers and marking scheme as PDF', onPressed: () => _pdfMenu(context, s, w, spec)),
        if (!w.draft && (r.questions || r.edit || r.scan || r.score)) IconBtn(icon: LucideIcons.fileQuestion, label: 'Questions', hint: 'The questions with their rubric', onPressed: () => go(context, CheckPage(item: item, readOnly: true))),
        if (r.release && !w.draft && releasable.isNotEmpty) IconBtn(icon: LucideIcons.megaphone, label: 'Release', hint: 'Release the marks to guardians', onPressed: () => _release(context, s, w, releasable)),
        if (more.isNotEmpty)
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) => more.firstWhere((x) => x.$1 == v).$5(),
            itemBuilder: (_) => [
              for (final m in more)
                PopupMenuItem(
                  value: m.$1,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(m.$3, size: 18, color: m.$1 == 'delete' ? Ex.redInk : Ex.ink), const SizedBox(width: 10), Flexible(child: Text(m.$2, style: Ex.text(size: 14.5, color: m.$1 == 'delete' ? Ex.redInk : Ex.ink)))]),
                ),
            ],
            child: const SizedBox(
              width: 44,
              height: 44,
              child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: Ex.white, border: Border.fromBorderSide(BorderSide(color: Ex.line3))),
                child: Center(child: Icon(LucideIcons.ellipsis, size: 19, color: Ex.ink)),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pdfMenu(BuildContext context, SchoolCtx s, Work w, WorkSpec? spec) async {
    if (spec == null) return;
    final pick = await pickOne<String>(
      context,
      title: 'PDF',
      options: const [('class', 'Papers of the whole class', 'And the marking scheme'), ('chosen', 'Papers of chosen students', 'Press and hold a student, then PDF'), ('scheme', 'Marking scheme', 'Answers and rubric points, for you')],
    );
    if (pick == null || !context.mounted) return;
    if (pick == 'chosen') {
      toast('Press and hold a student to choose, then press PDF.');
      if (_tab != 'students') setState(() => _tab = 'students');
      return;
    }
    if (pick == 'scheme') return printWork(s, spec, papers: false, scheme: true);
    final space = await askSpace(context, title: 'PDF of the papers');
    if (space == null) return;
    await printWork(s, spec, space: space);
  }

  void _release(BuildContext context, SchoolCtx s, Work w, List<StudentRow> rows) async {
    final ok = await confirm(
      context,
      title: 'Release the marks?',
      body: '${plural(rows.length, 'student')} and their guardians see the marks, their answers and the pages. Marks the AI was unsure about wait for you.',
      yes: 'Release',
    );
    if (!ok || !context.mounted) return;
    _releaseNow(s, w, rows);
    done('Released.', offline: !s.sync.online);
  }

  void _releaseNow(SchoolCtx s, Work w, List<StudentRow> rows) {
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'results',
      'release',
      ResultsRelease(item: bytesOf(w.id), students: [for (final r in rows) bytesOf(r.id)]),
      what: 'Released the marks of ${w.title}',
      local: (l) {
        for (final r in rows) {
          patch(l, s.db, 'results', {'student': bytesOf(r.id), 'item': bytesOf(w.id)}, {'released': now, 'updated': now});
        }
      },
    );
  }

  // ---------- the students ----------

  Widget _students(BuildContext context, SchoolCtx s, Work w, WorkState st, WorkRights rights) {
    final spec = workSpec(s, item);
    final wide = isWide(context);
    final pdfAllowed = !w.draft && spec != null && rights.papers;
    final actions = <BulkAction<StudentRow>>[
      if (pdfAllowed)
        BulkAction<StudentRow>(
          icon: LucideIcons.printer,
          label: 'PDF',
          done: 'made',
          reason: (r) => r.hasPaper || rights.pin ? null : 'has no questions yet',
          batch: (rows) async {
            final space = await askSpace(context, title: 'PDF of the papers');
            if (space == null) return bulkCancelled;
            await printWork(s, spec, only: {for (final r in rows) r.id}, space: space);
            return bulkTold;
          },
        ),
      if (rights.absent && !w.draft)
        BulkAction<StudentRow>(
          icon: LucideIcons.userX,
          label: 'Absent',
          done: 'marked absent',
          reason: (r) => r.absent ? 'is absent already' : (r.mark != ScanMark.none || r.hasScore ? 'has a paper' : null),
          batch: (rows) async {
            _absent(s, w, rows, true);
            return null;
          },
        ),
      if (rights.absent && !w.draft)
        BulkAction<StudentRow>(
          icon: LucideIcons.userCheck,
          label: 'Present',
          done: 'marked present',
          reason: (r) => r.absent ? null : 'is not absent',
          batch: (rows) async {
            _absent(s, w, rows, false);
            return null;
          },
        ),
      if (rights.release && !w.draft)
        BulkAction<StudentRow>(
          icon: LucideIcons.megaphone,
          label: 'Release',
          done: 'released',
          reason: (r) => r.released ? 'was released already' : (!r.hasScore ? 'has no score yet' : (r.unsure > 0 ? 'has marks to review first' : null)),
          ask: BulkAsk<StudentRow>(title: 'Release the marks?', yes: 'Release', names: (r) => r.name),
          batch: (rows) async {
            _releaseNow(s, w, rows);
            return null;
          },
        ),
    ];
    const specs = [
      FilterSpec('show', 'Show', [(Show.notScanned, 'Not scanned'), (Show.missing, 'Missing pages'), (Show.review, 'To review'), (Show.absent, 'Absent'), (Show.done, 'Done')]),
    ];
    return ManagedList<StudentRow>(
      id: 'work-$item',
      what: 'students',
      specs: specs,
      actions: actions,
      search: TextField(decoration: box(hint: 'Find a student').copyWith(prefixIcon: const Icon(Icons.search)), onChanged: (v) => setState(() => _find = v.trim().toLowerCase())),
      rowsFor: (f) => [
        for (final r in st.rows)
          if (Show.matches(f['show'], r) && (_find.isEmpty || r.name.toLowerCase().contains(_find) || '${r.number}'.contains(_find))) r,
      ],
      keyOf: (r) => r.id,
      empty: const Padding(padding: EdgeInsets.only(top: 8), child: Note('There are no students in this class yet.', tint: Tint.muted)),
      builder: (context, rows, sel) => Group(
        title: 'Students · ${rows.length}',
        top: 14,
        children: [
          for (final r in rows.take(_shown)) SelectableItem(id: r.id, item: _row(context, s, w, r, rights, spec, wide)),
          if (rows.length > _shown) ShowMore(shown: _shown, onPressed: () => setState(() => _shown += pageSize)),
        ],
      ),
    );
  }

  void _absent(SchoolCtx s, Work w, List<StudentRow> rows, bool on) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = bytesOf(w.id);
    s.sync.act(
      'results',
      'absent',
      ResultsAbsent(item: item, students: [for (final r in rows) bytesOf(r.id)], on: on),
      what: on ? 'Marked ${plural(rows.length, 'student')} absent for ${w.title}' : 'Marked ${plural(rows.length, 'student')} present for ${w.title}',
      local: (l) {
        for (final r in rows) {
          final key = {'student': bytesOf(r.id), 'item': item};
          if (on) {
            l.put('absences', {...key, 'staff': s.meBytes, 'created': now});
          } else {
            l.remove('absences', key);
          }
        }
      },
    );
  }

  Item _row(BuildContext context, SchoolCtx s, Work w, StudentRow r, WorkRights rights, WorkSpec? spec, bool wide) {
    // A paper that was never made (work from before, a student who joined later) is made when it is first read or printed, by who may keep it.
    final readable = !w.draft && spec != null && rights.papers && (r.hasPaper || (rights.pin && !w.shared)) && !r.absent;
    Future<void> pdf() async {
      final space = await askSpace(context, title: 'PDF of this paper');
      if (space == null || spec == null || !context.mounted) return;
      await printWork(s, spec, only: {r.id}, space: space);
    }

    final menu = <(String, String, IconData, VoidCallback)>[
      if (rights.score && !w.draft) ('score', 'Enter scores by hand', LucideIcons.listChecks, () => go(context, ScoresPage(item: item))),
      if (rights.review && !w.draft && (r.unsure > 0 || r.hasScore)) ('review', 'Review answers', LucideIcons.clipboardCheck, () => go(context, ReviewPage(item: item, student: r.id))),
      if (rights.absent && !w.draft && (r.absent || (r.mark == ScanMark.none && !r.hasScore))) (r.absent ? 'present' : 'absent', r.absent ? 'Not absent' : 'Absent', r.absent ? LucideIcons.userCheck : LucideIcons.userX, () => _absent(s, w, [r], !r.absent)),
    ];
    final read = IconBtn(icon: LucideIcons.fileText, label: 'Read', hint: 'Read ${r.name}\'s paper', onPressed: readable ? () => openQuestions(context, item, r.id) : null);
    final print = IconBtn(icon: LucideIcons.printer, label: 'PDF', hint: 'PDF of ${r.name}\'s paper', onPressed: readable ? pdf : null);
    final mark = ScanMarkView(row: r, onTap: r.mark == ScanMark.partial || r.mark == ScanMark.problem ? () => _pages(context, s, w, r) : null);
    final menuButton = menu.isEmpty
        ? null
        : PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) => menu.firstWhere((m) => m.$1 == v).$4(),
            itemBuilder: (_) => [
              for (final m in menu)
                PopupMenuItem(value: m.$1, child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(m.$3, size: 18, color: Ex.ink), const SizedBox(width: 10), Flexible(child: Text(m.$2, style: Ex.text(size: 14.5)))])),
            ],
            child: const SizedBox(width: 44, height: 44, child: Center(child: Icon(LucideIcons.ellipsisVertical, size: 19, color: Ex.ink))),
          );
    return personItem(
      kind: PersonKind.student,
      id: r.id,
      name: r.name,
      photo: r.photo,
      meta: [if (r.number > 0) 'Adm ${r.number}', if (r.stopped) 'Stopped the subject', if (r.unsure > 0) '${plural(r.unsure, 'mark')} to review', ?r.message].join(' · '),
      tag: wide ? null : r.scoreWords,
      tagTint: r.unsure > 0 ? Tint.amber : Tint.teal,
      waiting: r.waiting,
      onTap: readable ? () => openQuestions(context, item, r.id) : null,
      // On wide screens every row's tools sit in one column of the same width, so the rows line up.
      trailing: wide
          ? SizedBox(
              width: 330,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(width: 64, child: Text(r.scoreWords ?? '', textAlign: TextAlign.right, style: Ex.text(size: 13.5, weight: FontWeight.w700, color: r.unsure > 0 ? Tint.amber.fg : Ex.ink))),
                  const SizedBox(width: 10),
                  if (!w.draft) ...[read, const SizedBox(width: 6), print, const SizedBox(width: 10)],
                  SizedBox(width: 64, child: Center(child: mark)),
                  menuButton ?? const SizedBox(width: 44),
                ],
              ),
            )
          : Row(mainAxisSize: MainAxisSize.min, children: [mark, ?menuButton]),
      footer: wide || w.draft
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(spacing: 8, runSpacing: 4, children: [read, print]),
            ),
    );
  }

  /// Which pages a student has, with the pages themselves, and which are missing.
  Future<void> _pages(BuildContext context, SchoolCtx s, Work w, StudentRow r) {
    final pages = s.db.select('SELECT id, page, status, problem FROM sheets WHERE item = ? AND student = ? ORDER BY page, created', [bytesOf(w.id), bytesOf(r.id)]);
    final of = r.of;
    return openSheet<void>(
      context,
      title: r.name,
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            r.mark == ScanMark.problem ? 'A page needs you. Open the Scans tab to sort it out.' : (of > 0 ? '${r.have} of $of pages scanned.' : '${plural(r.have, 'page')} scanned.'),
            style: Ex.text(size: 14.5, color: kBody, height: 1.45),
          ),
          if (r.missing.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Missing: ${r.missing.map((n) => 'page $n').join(', ')}', style: Ex.text(size: 14.5, weight: FontWeight.w600, color: Tint.amber.fg))),
          const SizedBox(height: 12),
          for (final h in pages)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h['page'] == null ? 'A page' : 'Page ${h['page']}${h['status'] == 3 ? ' · needs you' : ''}', style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  if (h['status'] != 0) ScanView(scan: hexOf(h['id']), height: 140, title: 'Page ${h['page'] ?? ''}'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------- the scans tab ----------

  Widget _scans(BuildContext context, SchoolCtx s, Work w, WorkState st, List<Sheet> local, WorkRights rights) {
    final online = s.sync.online && !demoMode;
    Item stuckItem(Sheet x) => Item(
      icon: Icons.error_outline,
      tint: Tint.red,
      title: x.name,
      meta: x.problem ?? x.error ?? 'The school did not take it',
      trailing: IconBtn(icon: LucideIcons.camera, label: 'Retake', onPressed: () => hasDocumentScanner ? scanWithCamera(context, s, item, replace: x) : chooseScans(context, s, item, replace: x)),
      onTap: () => scanOptions(context, s, w, x),
    );
    Item queued(Sheet x) => switch (x.up) {
      SheetUp.uploading => Item(icon: Icons.cloud_upload_outlined, title: x.name, meta: _size(x.bytes), right: 'Uploading', onTap: () => scanOptions(context, s, w, x)),
      SheetUp.failed => Item(
        icon: Icons.sync_problem_outlined,
        tint: Tint.amber,
        title: x.name,
        meta: x.error ?? 'Upload failed · tries again',
        trailing: IconBtn(icon: LucideIcons.refreshCw, label: 'Retry', onPressed: () => retryScan(s, item, x)),
        onTap: () => scanOptions(context, s, w, x),
      ),
      SheetUp.waiting => Item(icon: Icons.hourglass_empty, tint: Tint.muted, title: x.name, meta: online ? _size(x.bytes) : '${_size(x.bytes)} · uploads when online', right: 'Waiting', onTap: () => scanOptions(context, s, w, x)),
    };
    bool stuck(Sheet x) => x.problem != null || (x.up == SheetUp.failed && x.final_);
    final reading = s.db.count('SELECT count(*) FROM sheets WHERE item = ? AND status = 0', [bytesOf(item)]);
    final missing = missingWords(st.rows);
    final papers = {for (final r in st.rows) if (r.mark != ScanMark.none && !r.absent) r.id};
    final complete = st.rows.where((r) => r.mark == ScanMark.complete).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Group(
          title: 'To sort out',
          top: 0,
          empty: 'Nothing needs you.',
          children: [
            for (final x in local.where(stuck)) stuckItem(x),
            for (final h in st.toSort)
              Item(
                icon: Icons.document_scanner_outlined,
                tint: Tint.amber,
                title: _whose(s, h),
                meta: SheetProblem.words(h['problem'] as int?),
                onTap: !rights.sort ? null : () => sortOut(context, s, w, h, openScores: () => go(context, ScoresPage(item: item))),
              ),
          ],
        ),
        Group(title: 'On this device', top: 22, empty: 'Every scan has gone to the school.', children: [for (final x in local.where((x) => !stuck(x)).toList().reversed) queued(x)]),
        Group(
          title: 'Papers · $complete of ${st.progress.present} complete',
          top: 22,
          empty: 'No pages scanned yet.',
          children: [
            if (reading > 0) Item(icon: Icons.document_scanner_outlined, tint: Tint.muted, title: 'Reading ${plural(reading, 'scan')}', meta: 'They move to their students by themselves'),
            for (final m in missing) Item(icon: LucideIcons.fileQuestion, tint: Tint.amber, title: m),
            if (papers.isNotEmpty && rights.scan)
              Item(
                key: const Key('markPapers'),
                icon: Icons.fact_check_outlined,
                title: 'Mark the papers',
                meta: 'Complete papers are marked. A paper with a page missing waits.',
                action: 'Mark',
                primary: true,
                onAction: () => markPapers(s, w, going: st.rows.where((r) => r.mark == ScanMark.complete && !r.hasScore).length, waiting: st.rows.where((r) => r.mark == ScanMark.partial).length),
              ),
          ],
        ),
      ],
    );
  }

  /// "Brian Bett · page 2", or what is known of whose page it is.
  String _whose(SchoolCtx s, Rec h) {
    final name = h['name'] as String?;
    final page = h['page'] as int?;
    if (name == null && page == null) return 'A page nobody could place';
    return [name ?? 'Whose page?', if (page != null) 'page $page'].join(' · ');
  }

  String _size(int b) => b >= 1024 * 1024 ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB' : '${(b / 1024).round()} KB';
}

/// The scan mark of a student: a green check (all pages), amber "n of m", grey (none yet), red (a page needs a person), a small spinner
/// (uploading or reading), or Absent.
class ScanMarkView extends StatelessWidget {
  const ScanMarkView({super.key, required this.row, this.onTap});
  final StudentRow row;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (child, words) = switch (row.mark) {
      ScanMark.complete => (const _Dot(bg: Color(0xFFD8F1EB), fg: Color(0xFF00695C), icon: LucideIcons.check), 'All pages scanned'),
      ScanMark.partial => (Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Tint.amber.bg, borderRadius: BorderRadius.circular(999)), child: Text(row.of > 0 ? '${row.have} of ${row.of}' : '${row.have}', style: Ex.text(size: 12.5, weight: FontWeight.w700, color: Tint.amber.fg))), '${row.have} of ${row.of} pages scanned'),
      ScanMark.none => (const _Dot(bg: Color(0xFFEDEEF2), fg: Color(0xFF8A90A6), icon: LucideIcons.minus), 'Not scanned yet'),
      ScanMark.problem => (const _Dot(bg: Color(0xFFFDECEA), fg: Color(0xFFB42318), icon: LucideIcons.circleAlert), 'A page needs a person'),
      ScanMark.busy => (const SizedBox(width: 22, height: 22, child: Padding(padding: EdgeInsets.all(2), child: CircularProgressIndicator(strokeWidth: 2.2))), 'Reading'),
      ScanMark.absent => (Text('Absent', style: Ex.text(size: 12.5, weight: FontWeight.w700, color: kMuted)), 'Absent'),
    };
    return Semantics(
      label: words,
      button: onTap != null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(22), child: Center(child: child)),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.bg, required this.fg, required this.icon});
  final Color bg;
  final Color fg;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, color: bg), child: Icon(icon, size: 15, color: fg));
}

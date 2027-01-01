// Office > Exams and reports: this term's exams with their papers, and reports by class (draft,
// waiting for comments, ready, published). Publishing tells guardians, so it always asks first.
// Reports stay live after publishing: a corrected mark updates the mean and position.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'academics.dart' show scopedTerm;
import 'exam_marks.dart';
import '../exams/exam_data.dart' show keptStates, kindKept, kindAutomatic;
import '../exams/types_data.dart';
import '../exams/new_exam.dart';
import 'area_requests.dart' show RequestsRow;
import 'office.dart';
import 'office_a_common.dart' show PlusButton;
import 'office_b_common.dart';

/// Reports of one class for one exam (or the term report when exam is null).
class ReportSet {
  ReportSet({
    required this.term,
    required this.exam,
    required this.examName,
    required this.stream,
    required this.cls,
    required this.students,
    required this.reports,
    required this.results,
    required this.comments,
    required this.published,
  });
  final Object? term;
  final Object? exam;
  final String examName;
  final Object? stream;
  final String cls;
  final int students;
  final int reports;
  final int results;
  final int comments;
  final int published;

  bool get allPublished => reports > 0 && published >= reports;
  int get missingComments => reports - comments;
  bool get marking => results < students;
  bool get ready => !allPublished && !marking && missingComments == 0 && reports > 0;
  String get state => allPublished
      ? 'Published'
      : marking
      ? 'Marking'
      : missingComments > 0
      ? 'Waiting for ${plural(missingComments, 'comment')}'
      : 'Ready';
  Tint get tint => allPublished
      ? Tint.teal
      : ready
      ? Tint.ink
      : Tint.amber;
  int get toPublish => reports - published;
}

List<ReportSet> reportSets(Db db, Object? term) {
  final out = <ReportSet>[];
  for (final r in db.select(
    '''SELECT r.exam, r.stream, e.name AS ename, count(*) AS n, sum(r.mean IS NOT NULL) AS res,
              sum(r.comment IS NOT NULL AND r.comment != '') AS com, sum(r.status = 1) AS pub,
              (SELECT count(*) FROM placements p WHERE p.stream = r.stream AND p."left" IS NULL) AS size
       FROM reports r LEFT JOIN exams e ON e.id = r.exam
       WHERE r.term = ? GROUP BY r.exam, r.stream ORDER BY e.starts, r.exam''',
    [term],
  )) {
    final size = (r['size'] as int?) ?? 0;
    out.add(
      ReportSet(
        term: term,
        exam: r['exam'],
        examName: (r['ename'] as String?) ?? 'Term report',
        stream: r['stream'],
        cls: streamLabel(db, r['stream']),
        students: size == 0 ? (r['n'] as int) : size,
        reports: r['n'] as int,
        results: (r['res'] as int?) ?? 0,
        comments: (r['com'] as int?) ?? 0,
        published: (r['pub'] as int?) ?? 0,
      ),
    );
  }
  out.sort((a, b) => a.examName == b.examName ? a.cls.compareTo(b.cls) : 0);
  return out;
}

/// The line under an exam in a list: its type first, then dates and papers (an exam of the types that are not sat has no papers).
String examMeta(Map<String, Object?> e) {
  final type = examTypeOf(e);
  final kind = e['kind'] == kindKept ? (isBlendType(type) ? 'marks kept here' : 'results kept here') : (e['kind'] == kindAutomatic ? (isBlendType(type) ? 'worked out by the app' : 'made by the app') : '');
  return [
    typeName(type),
    if (!isBlendType(type)) dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0),
    if (!isBlendType(type)) plural((e['papers'] as int?) ?? 0, 'paper'),
    if (kind.isNotEmpty) kind,
  ].join(' · ');
}

/// Which half of the area a term page shows: its exams, or its grades (report cards by class).
enum ExamsPart { both, exams, grades }

class ExamsArea extends StatelessWidget {
  const ExamsArea({super.key, this.part = ExamsPart.both});
  final ExamsPart part;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final scoped = scopedTerm(context);
    return SchoolWatch<(String, List<Map<String, Object?>>, List<ReportSet>)>(
      tables: const {'exams', 'papers', 'reports', 'terms', 'placements', 'exam_sources', 'exam_rules'},
      query: (db, s) {
        final t = scoped ?? currentTerm(db);
        final exams = db.select(
          'SELECT e.id, e.name, e.starts, e.ends, e.status, e.kind, e.type, (SELECT count(*) FROM papers p WHERE p.exam = e.id) AS papers FROM exams e WHERE e.term = ? ORDER BY e.starts',
          [t?.id],
        );
        return (t?.name ?? '', exams, reportSets(db, t?.id));
      },
      builder: (context, v) {
        final (term, exams, sets) = v;
        final termId = (scoped ?? currentTerm(s.db))?.id;
        final showExams = part != ExamsPart.grades, showGrades = part != ExamsPart.exams;
        final ready = sets.where((x) => x.ready).toList();
        final canPublish = s.access.anywhere('reports', 'publish_all');
        final byExam = <String, List<ReportSet>>{};
        for (final x in sets) {
          byExam.putIfAbsent(x.examName, () => []).add(x);
        }
        final note = const Note('Publishing tells guardians. Reports stay live after that: a corrected mark updates the mean and position.', tint: Tint.muted);
        return AreaPage(
          title: switch (part) {
            ExamsPart.exams => 'Exams',
            ExamsPart.grades => 'Report cards',
            _ => 'Exams and reports',
          },
          subtitle: scoped == null ? term : null,
          action: showGrades && canPublish && ready.isNotEmpty ? 'Publish' : null,
          onAction: () => publishSets(context, ready),
          icon: Icons.campaign_outlined,
          asFab: false,
          rail: [if (showGrades) note],
          children: [
            if (showExams) const RequestsRow(area: 'exams'),
            if (showExams)
              ManagedList<Map<String, Object?>>(
                id: 'exams',
                what: 'exams',
                specs: [
                  FilterSpec('type', 'Type', [for (final t in const [typeWritten, typeConsolidated, typeSupplementary, typeYear]) ('$t', typeName(t))]),
                  FilterSpec('state', 'State', [for (var i = 0; i < examStates.length; i++) ('$i', examStates[i])]),
                ],
                rowsFor: (f) => [
                  for (final e in exams)
                    if ((f['state'] == null || '${(e['status'] as int?) ?? 0}' == f['state']) && (f['type'] == null || '${examTypeOf(e)}' == f['type'])) e,
                ],
                keyOf: (e) => hexOf(e['id']),
                actions: [
                  if (s.access.anywhere('exams', 'delete'))
                    BulkAction<Map<String, Object?>>(
                      icon: LucideIcons.trash2,
                      label: 'Delete',
                      danger: true,
                      done: 'deleted',
                      reason: (e) => ((e['status'] as int?) ?? 0) == 0 || (examTypeOf(e) != typeWritten && ((e['status'] as int?) ?? 0) < 4) ? null : 'only a draft can be deleted',
                      ask: BulkAsk(title: 'Delete these exams?', yes: 'Delete', names: (e) => (e['name'] as String?) ?? 'Exam'),
                      run: (e) async {
                        deleteExamNow(s, e['id'] as List<int>, (e['name'] as String?) ?? 'the exam');
                        return null;
                      },
                    ),
                ],
                empty: Group(
                  title: 'Exams',
                  empty: 'No exams this term yet.',
                  trailing: s.access.anywhere('exams', 'create') ? PlusButton(tooltip: 'New exam', onPressed: () => startNewExam(context, term: termId, termName: term), make: Make('exams', context: {if (termId != null) 'term': termId.toString()})) : null,
                  children: const [],
                ),
                builder: (context, rows, sel) => Group(
                  title: 'Exams',
                  trailing: s.access.anywhere('exams', 'create')
                      ? PlusButton(
                          tooltip: 'New exam',
                          onPressed: () => startNewExam(context, term: termId, termName: term),
                          make: Make('exams', context: {if (termId != null) 'term': termId.toString()}),
                        )
                      : null,
                  children: [
                    for (final e in rows)
                      SelectableItem(
                        id: hexOf(e['id']),
                        item: Item(
                          icon: Icons.description_outlined,
                          tint: (e['status'] as int? ?? 0) >= 3 ? Tint.teal : Tint.ink,
                          title: (e['name'] as String?) ?? 'Exam',
                          meta: examMeta(e),
                          right: isBlendType(examTypeOf(e)) ? (((e['status'] as int?) ?? 0) >= 4 ? 'Finished' : (e['kind'] == kindKept ? 'Keeping marks' : 'Follows its exams')) : (e['kind'] == kindKept ? keptStates[((e['status'] as int?) ?? 0).clamp(0, 4)] : examStates[((e['status'] as int?) ?? 0).clamp(0, 4)]),
                          rightTint: (e['status'] as int? ?? 0) >= 3 ? Tint.teal : Tint.muted,
                          onTap: () => openExam(context, hexOf(e['id'])),
                        ),
                      ),
                  ],
                ),
              ),
            if (showGrades && sets.isNotEmpty)
              ManagedList<ReportSet>(
                id: 'report-sets',
                what: 'classes',
                specs: [
                  FilterSpec('class', 'Class', [for (final c in {for (final x in sets) x.cls}) (c, c)]),
                  FilterSpec('exam', 'Report', [for (final n in byExam.keys) (n, n)]),
                  const FilterSpec('state', 'State', [('ready', 'Ready to publish'), ('published', 'Published'), ('waiting', 'Marks or comments to come')]),
                ],
                rowsFor: (f) => [
                  for (final x in sets)
                    if ((f['class'] == null || x.cls == f['class']) &&
                        (f['exam'] == null || x.examName == f['exam']) &&
                        (f['state'] == null || (f['state'] == 'ready' ? x.ready : (f['state'] == 'published' ? x.allPublished : (!x.ready && !x.allPublished)))))
                      x,
                ],
                keyOf: (x) => '${hexOf(x.exam)}-${hexOf(x.stream)}',
                actions: [
                  if (canPublish)
                    BulkAction<ReportSet>(
                      icon: Icons.campaign_outlined,
                      label: 'Publish',
                      done: 'published',
                      reason: (x) => x.ready ? null : (x.allPublished ? 'already published' : 'marks or comments still to come'),
                      batch: (rows) async => await publishSets(context, rows) ? bulkTold : bulkCancelled,
                    ),
                ],
                builder: (context, rows, sel) {
                  final by = <String, List<ReportSet>>{};
                  for (final x in rows) {
                    by.putIfAbsent(x.examName, () => []).add(x);
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final ex in by.entries)
                        TableGroup(
                          title: ex.key == 'Term report' ? 'Term reports by class' : '${ex.key} reports by class',
                          cols: const [Col('Class', 2), Col('Results in', 2), Col('Comments', 2), Col('State', 3)],
                          rows: [
                            for (final x in ex.value)
                              Row4(
                                [x.cls, '${x.results} of ${x.students}', '${x.comments} of ${x.reports}', x.state],
                                id: '${hexOf(x.exam)}-${hexOf(x.stream)}',
                                title: x.cls,
                                meta: '${x.results}/${x.students} results · ${x.comments}/${x.reports} comments',
                                right: x.state,
                                rightTint: x.tint,
                                icon: Icons.groups_outlined,
                                tint: x.tint,
                                onTap: () => go(context, ClassReportsPage(set: x)),
                              ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            if (showGrades && byExam.isEmpty) const Group(title: 'Reports by class', empty: 'No reports have been made this term yet.', children: []),
          ],
        );
      },
    );
  }
}

/// Publish a list of ready class report sets after a confirm that says guardians are told.
Future<bool> publishSets(BuildContext context, List<ReportSet> sets) async {
  if (sets.isEmpty) return false;
  final s = School.of(context);
  final count = sets.fold<int>(0, (a, x) => a + x.toPublish);
  final names = joinNames([for (final x in sets) x.cls]);
  final kind = sets.first.examName;
  final ok = await confirm(
    context,
    title: 'Publish ${kind.toLowerCase()} reports?',
    body: 'Who: $names · ${plural(count, 'student')}.\n\nGuardians are told and can see marks, rank and comments. You can unpublish later.',
    yes: 'Publish',
  );
  if (!ok) return false;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final x in sets) {
    s.sync.act(
      'reports',
      'publish_all',
      ReportsPublishAll(term: x.term as List<int>?, exam: x.exam as List<int>?, stream: x.stream as List<int>?),
      what: 'Published ${x.cls} ${x.examName.toLowerCase()} reports',
      local: (l) {
        for (final r in s.db.select('SELECT id FROM reports WHERE term = ? AND stream = ? AND exam IS ? AND status = 0', [x.term, x.stream, x.exam])) {
          upd(l, s.db, 'reports', {'id': r['id'], 'status': 1, 'published': now, 'updated': now});
        }
      },
    );
  }
  done('${plural(count, 'report')} published. Guardians are being told.', offline: !s.sync.online);
  return true;
}

/// Exam papers (bottom sheet / side panel).
void openPapers(BuildContext context, String exam) {
  final s = School.of(context);
  final e = s.db.first('SELECT name, starts, ends, status FROM exams WHERE id = ?', [bytesOf(exam)]);
  if (e == null) return;
  final papers = s.db.select(
    '''SELECT p.marks, p.date, g.name AS grade, sub.name || coalesce(' · ' || (SELECT f.name FROM formats f WHERE f.id = p.format), '') AS subject FROM papers p
       LEFT JOIN grades g ON g.id = p.grade LEFT JOIN subjects sub ON sub.id = p.subject
       WHERE p.exam = ? ORDER BY g.position, sub.position''',
    [bytesOf(exam)],
  );
  sheet<void>(
    context,
    title: (e['name'] as String?) ?? 'Exam',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Dates', dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0)),
        Line('State', examStates[((e['status'] as int?) ?? 0).clamp(0, 4)]),
        SubTitle(plural(papers.length, 'paper')),
        if (papers.isEmpty) Text('No papers scheduled yet.', style: Ex.text(size: 14, color: kMuted)),
        if (papers.isNotEmpty)
          CardList([
            for (final p in papers)
              Item(
                icon: Icons.article_outlined,
                tint: Tint.muted,
                title: '${p['grade'] ?? ''} · ${p['subject'] ?? ''}',
                meta: '${p['marks']} marks${p['date'] == null ? '' : ' · ${longDate(p['date'] as int)}'}',
              ),
          ]),
      ],
    ),
  );
}

/// One class's reports: each student with mean, position and whether the comment is in.
class ClassReportsPage extends StatelessWidget {
  const ClassReportsPage({super.key, required this.set});
  final ReportSet set;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(List<Map<String, Object?>>, ReportSet?)>(
      tables: const {'reports', 'students', 'bands', 'school_bands'},
      query: (db, s) {
        final rows = db.select(
          '''SELECT r.id, r.mean, r.rank, r.cohort, r.comment, r.remark, r.status, r.published, st.id AS sid, st.name, st.number, b.label AS band
             FROM reports r JOIN students st ON st.id = r.student LEFT JOIN (SELECT id, label FROM bands UNION ALL SELECT id, label FROM school_bands) b ON b.id = r.band
             WHERE r.term = ? AND r.stream = ? AND r.exam IS ? ORDER BY r.rank IS NULL, r.rank, st.name''',
          [set.term, set.stream, set.exam],
        );
        final now = reportSets(db, set.term).where((x) => sameId(x.stream, set.stream) && hexOf(x.exam) == hexOf(set.exam)).firstOrNull;
        return (rows, now);
      },
      builder: (context, v) {
        final (rows, cur) = v;
        final x = cur ?? set;
        final missing = rows.where((r) => (r['comment'] as String?)?.isNotEmpty != true).toList();
        final canAll = s.access.anywhere('reports', 'publish_all') && x.ready;
        final canOne = s.access.anywhere('reports', 'publish');
        final canUnpublish = s.access.anywhere('reports', 'unpublish');
        final canRemark = s.access.anywhere('reports', 'remark');
        String mean(Object? m) => m == null ? 'No marks yet' : 'Mean ${((m as int) / 100).toStringAsFixed(0)}%';
        String pos(Map<String, Object?> r) => r['rank'] == null ? '' : '${r['rank']} of ${r['cohort']}';
        return DetailPage(
          kind: 'Class reports',
          hero: DetailHero(
            leading: const HeroIcon(Icons.groups_outlined),
            title: '${x.cls} · ${x.examName}',
            subtitle: [if (x.exam != null && examTypeOf(s.db.first('SELECT type FROM exams WHERE id = ?', [x.exam])) != typeWritten) typeName(examTypeOf(s.db.first('SELECT type FROM exams WHERE id = ?', [x.exam]))), 'Reports'].join(' · '),
            chips: [ToneChip(x.state, tone: x.allPublished ? Tone.ok : (x.marking ? Tone.wait : Tone.info))],
            closeRoom: false,
          ),
          attention: [
            if (missing.isNotEmpty) (text: '${plural(missing.length, 'comment')} missing: the class teacher writes them', tone: Tone.wait),
            if (x.marking) (text: '${x.students - x.results} results still to come in', tone: Tone.wait),
          ],
          actions: [
            if (canAll) Tip(icon: LucideIcons.send, label: 'Publish', primary: true, onPressed: () => publishSets(context, [x])),
          ],
          facts: [
            KeyFact('Results in', '${x.results} of ${x.students}', tone: x.marking ? Tone.wait : Tone.ok),
            KeyFact('Comments', '${x.comments} of ${x.reports}', tone: x.missingComments > 0 ? Tone.wait : Tone.ok),
            KeyFact('Published', '${x.published} of ${x.reports}', tone: x.allPublished ? Tone.ok : null),
            KeyFact('To publish', '${x.toPublish}'),
          ],
          children: [
            if (missing.isNotEmpty)
              Group(
                title: 'Comments missing',
                count: missing.length,
                children: [for (final r in missing) Item(icon: Icons.edit_note, tint: Tint.amber, title: (r['name'] as String?) ?? '', meta: 'The class teacher writes this')],
              ),
            const SizedBox(height: 22),
            TableGroup(
              title: 'Students',
              cols: const [Col('Student', 3), Col('Mean', 2), Col('Position', 2), Col('Comment', 2), Col('State', 2)],
              rows: [
                for (final r in rows)
                  Row4(
                    [
                      (r['name'] as String?) ?? '',
                      r['mean'] == null ? '—' : '${((r['mean'] as int) / 100).toStringAsFixed(0)}%${r['band'] == null ? '' : ' · ${r['band']}'}',
                      pos(r).isEmpty ? '—' : pos(r),
                      (r['comment'] as String?)?.isNotEmpty == true ? 'Written' : 'Missing',
                      r['status'] == 1 ? 'Published' : 'Draft',
                    ],
                    title: (r['name'] as String?) ?? '',
                    meta: [mean(r['mean']), if (pos(r).isNotEmpty) pos(r), if ((r['comment'] as String?)?.isNotEmpty != true) 'comment missing'].join(' · '),
                    right: r['status'] == 1 ? 'Published' : null,
                    rightTint: Tint.teal,
                    icon: Icons.person_outline,
                    leading: PersonPhoto(kind: PersonKind.student, id: hexOf(r['sid']), name: (r['name'] as String?) ?? '', size: 36),
                    tint: r['status'] == 1 ? Tint.teal : Tint.muted,
                    onTap: canOne || canUnpublish || canRemark ? () => _open(context, r) : null,
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Note(
                missing.isEmpty ? 'Every comment is in. Publishing tells guardians.' : 'Reports can be published for the whole class once every comment is in.',
                tint: Tint.muted,
              ),
            ),
          ],
        );
      },
    );
  }

  /// One report: publish, unpublish or write the head teacher's remark, whichever the person may do.
  Future<void> _open(BuildContext context, Map<String, Object?> r) async {
    final a = School.of(context).access;
    final name = (r['name'] as String?) ?? 'Report';
    final published = r['status'] == 1;
    final hasComment = (r['comment'] as String?)?.isNotEmpty == true;
    final remark = (r['remark'] as String?) ?? '';
    final options = <(String, String, String?)>[
      if (!published && a.anywhere('reports', 'publish'))
        ('publish', 'Publish', hasComment ? 'Guardians are told and can see it' : 'The class teacher\'s comment is still missing'),
      if (published && a.anywhere('reports', 'unpublish')) ('unpublish', 'Unpublish', 'Guardians no longer see it until it is published again'),
      if (a.anywhere('reports', 'remark')) ('remark', remark.isEmpty ? 'Write the head teacher\'s remark' : 'Change the head teacher\'s remark', remark.isEmpty ? null : remark),
    ];
    if (options.isEmpty) return;
    final pick = await pickOne<String>(context, title: name, options: options);
    if (pick == null || !context.mounted) return;
    if (pick == 'publish') {
      if (!hasComment) {
        return inform(context, title: 'Not ready to publish', body: '$name\'s report has no class teacher comment yet. The class teacher writes it first.');
      }
      return _publishOne(context, r);
    }
    if (pick == 'unpublish') return _unpublish(context, r);
    return _remark(context, r);
  }

  Future<void> _unpublish(BuildContext context, Map<String, Object?> r) async {
    final s = School.of(context);
    final name = (r['name'] as String?) ?? 'this student';
    if (!await confirm(context, title: 'Unpublish $name\'s report?', body: 'Guardians stop seeing it until it is published again. Marks and comments stay.', yes: 'Unpublish')) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'reports',
      'unpublish',
      ReportsUnpublish(id: r['id'] as List<int>),
      what: 'Unpublished $name\'s report',
      local: (l) => upd(l, s.db, 'reports', {'id': r['id'], 'status': 0, 'published': null, 'updated': now}),
    );
    done('Report unpublished.', offline: !s.sync.online);
  }

  Future<void> _remark(BuildContext context, Map<String, Object?> r) async {
    final s = School.of(context);
    final name = (r['name'] as String?) ?? 'this student';
    final ok = await openForm(
      context,
      title: 'Head teacher\'s remark',
      intro: 'On $name\'s report, below the class teacher\'s comment. Leave it empty to take it off.',
      submit: 'Save',
      fields: [FieldSpec('remark', 'Remark', type: FieldType.textarea, value: (r['remark'] as String?) ?? '', max: 500)],
      onSubmit: (v) async {
        final text = (v.text('remark') ?? '').trim();
        final now = DateTime.now().millisecondsSinceEpoch;
        s.sync.act(
          'reports',
          'remark',
          ReportsRemark(id: r['id'] as List<int>, remark: text),
          what: 'Wrote the remark on $name\'s report',
          local: (l) => upd(l, s.db, 'reports', {'id': r['id'], 'remark': text.isEmpty ? null : text, 'updated': now}),
        );
      },
    );
    if (ok) done('Remark saved.', offline: !s.sync.online);
  }

  Future<void> _publishOne(BuildContext context, Map<String, Object?> r) async {
    final s = School.of(context);
    final name = (r['name'] as String?) ?? 'this student';
    final ok = await confirm(
      context,
      title: 'Publish $name\'s report?',
      body: 'Their guardians are told and can see marks, rank and comments. You can unpublish later.',
      yes: 'Publish',
    );
    if (!ok) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'reports',
      'publish',
      ReportsPublish(id: r['id'] as List<int>),
      what: 'Published $name\'s report',
      local: (l) => upd(l, s.db, 'reports', {'id': r['id'], 'status': 1, 'published': now, 'updated': now}),
    );
    done('Report published. Guardians are being told.', offline: !s.sync.online);
  }
}

AreaSummary examsSummary(SchoolCtx s) {
  final t = currentTerm(s.db);
  final sets = reportSets(s.db, t?.id);
  final ready = sets.where((x) => x.ready).length;
  final waiting = sets.where((x) => !x.allPublished && x.missingComments > 0).length;
  final exams = s.db.count('SELECT count(*) FROM exams WHERE term = ?', [t?.id]);
  final parts = [
    plural(exams, 'exam'),
    if (ready > 0) '${plural(ready, 'class', 'classes')} ready to publish',
    if (ready == 0 && waiting > 0) '${plural(waiting, 'class', 'classes')} waiting for comments',
  ];
  final mayPublish = s.access.anywhere('reports', 'publish_all') || s.access.anywhere('reports', 'publish');
  return AreaSummary(parts.join(' · '), mayPublish ? ready : 0);
}

/// START screens for this area: exams (one class's reports), papers.
void devExams(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'exams':
      final sets = reportSets(s.db, currentTerm(s.db)?.id);
      if (sets.isNotEmpty) go(c, ClassReportsPage(set: sets.first));
    case 'papers':
      final e = s.db.first('SELECT id FROM exams ORDER BY starts LIMIT 1');
      if (e != null) openPapers(c, hexOf(e['id']));
  }
}

// Exams of a term, in two tabs: Exams and Requests (what the exams need from finance). The round + makes an exam on the first tab and a request on the second. Choosing exams
// gives the actions that fit all of them: delete (it says what goes with them, and why one may not), publish the report cards that are ready, finish. Report cards by class
// live in the grade and class pages (class_reports.dart).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../exams/exam_actions.dart';
import '../exams/exam_data.dart' show keptStates, kindKept, kindAutomatic;
import '../exams/new_exam.dart';
import '../exams/types_data.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import 'academics.dart' show scopedTerm;
import 'area_requests.dart' show AreaRequests, canRequest;
import 'class_reports.dart';
import 'exam_marks.dart' show examStates;
import 'office.dart';
import 'office_b_common.dart';
import 'purchases.dart' show newPurchase;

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

class ExamsArea extends StatefulWidget {
  const ExamsArea({super.key, this.tab = 'exams'});

  /// The tab open at first: `exams` or `requests`.
  final String tab;

  @override
  State<ExamsArea> createState() => _ExamsAreaState();
}

const examTabs = [('exams', 'Exams'), ('requests', 'Requests')];

class _ExamsAreaState extends State<ExamsArea> {
  late String tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final scoped = scopedTerm(context);
    return SchoolWatch<(String, List<Map<String, Object?>>)>(
      tables: const {'exams', 'papers', 'reports', 'terms', 'placements', 'exam_sources', 'exam_rules'},
      query: (db, s) {
        final t = scoped ?? currentTerm(db);
        final exams = db.select(
          'SELECT e.id, e.name, e.term, e.starts, e.ends, e.status, e.kind, e.type, (SELECT count(*) FROM papers p WHERE p.exam = e.id) AS papers FROM exams e WHERE e.term = ? ORDER BY e.starts',
          [t?.id],
        );
        return (t?.name ?? '', exams);
      },
      builder: (context, v) {
        final (term, exams) = v;
        final termId = (scoped ?? currentTerm(s.db))?.id;
        final mayMake = s.access.anywhere('exam_work', 'start');
        final exams0 = tab == 'exams';
        return AreaPage(
          title: 'Exams',
          subtitle: scoped == null ? term : null,
          icon: Icons.add,
          action: exams0 ? (mayMake ? 'New exam' : null) : (canRequest(s) ? 'New request' : null),
          onAction: exams0 ? () => startNewExam(context, term: termId, termName: term) : () => newPurchase(context, area: 'exams'),
          make: exams0 && termId != null ? Make('exams', context: {'term': termId.toString()}) : null,
          tabs: Segments<String>(items: examTabs, value: tab, onChanged: (t) => setState(() => tab = t)),
          children: [
            TabBody(
              id: tab,
              child: exams0 ? _examsList(context, s, exams) : AreaRequests(area: 'exams', add: false),
            ),
          ],
        );
      },
    );
  }

  Widget _examsList(BuildContext context, SchoolCtx s, List<Map<String, Object?>> exams) {
    final canDelete = s.access.anywhere('exams', 'delete');
    final canPublish = s.access.anywhere('reports', 'publish_all');
    final canFinish = s.access.anywhere('exams', 'publish');
    return ManagedList<Map<String, Object?>>(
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
        if (canPublish)
          BulkAction<Map<String, Object?>>(
            icon: Icons.campaign_outlined,
            label: 'Publish',
            done: 'published',
            batch: (rows) async {
              final sets = readySets(s.db, rows);
              if (sets.isEmpty) {
                await inform(context, title: 'Nothing to publish yet', body: 'A class is ready when every result and every comment of its report cards is in. Until then guardians see nothing.');
                return bulkCancelled;
              }
              return await publishSets(context, sets) ? bulkTold : bulkCancelled;
            },
          ),
        if (canFinish)
          BulkAction<Map<String, Object?>>(
            icon: Icons.check_circle_outline,
            label: 'Finish',
            done: 'finished',
            reason: (e) => ((e['status'] as int?) ?? 0) == 3 ? null : (((e['status'] as int?) ?? 0) >= 4 ? 'already finished' : 'not open for results yet'),
            ask: BulkAsk(title: 'Finish these exams?', yes: 'Finish', names: (e) => (e['name'] as String?) ?? 'Exam'),
            run: (e) async {
              final id = e['id'] as List<int>;
              s.sync.act('exams', 'publish', ExamsPublish(id: id), what: 'Finish ${(e['name'] as String?) ?? 'the exam'}', local: (l) => l.put('exams', {'id': id, 'status': 4, 'updated': DateTime.now().millisecondsSinceEpoch}));
              return null;
            },
          ),
        if (canDelete)
          BulkAction<Map<String, Object?>>(
            icon: LucideIcons.trash2,
            label: 'Delete',
            danger: true,
            done: 'deleted',
            batch: (rows) async => await deleteExams(context, rows) > 0 ? bulkTold : bulkCancelled,
          ),
      ],
      empty: const Group(title: '', top: 12, empty: 'No exams this term yet.', children: []),
      builder: (context, rows, sel) => Group(
        title: '',
        top: 12,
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
    );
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

/// START screens for this area: exams (one class's reports).
void devExams(BuildContext c0, SchoolCtx s, String key) {
  final c = devCtx(c0);
  switch (key) {
    case 'exams':
      final sets = reportSets(s.db, currentTerm(s.db)?.id);
      if (sets.isNotEmpty) go(c, ClassReportsPage(set: sets.first));
  }
}

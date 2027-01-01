// Exams from start to finish: create an exam for the term, add its papers (grade, subject, marks),
// move it on (scheduled, open for marking, finished), and enter each paper's marks class by class.
// Marks are results with kind 2 (paper); the school derives the report means and positions.
// Office > Exams and reports opens ExamPage; Classes lists the papers a teacher can mark.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../testing/answer_tools.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../data/takes.dart';
import '../exams/types_ui.dart' show DependentsCard;
import '../analytics/ui/analysis_page.dart' show openAnalysis;
import 'classes_data.dart' show patch, streamName;
import 'office_a_common.dart' show PlusButton;
import 'office_b_common.dart' show dateRange, inform, longDate;

const examStates = ['Draft', 'Scheduled', 'Running', 'Marking', 'Finished'];
const _day = 86400000;

/// The streams of a grade that are open now.
List<Map<String, Object?>> _gradeStreams(Db db, Object? grade) => db.select('SELECT id, name FROM streams WHERE grade = ? AND closed IS NULL ORDER BY name', [grade]);

/// Streams of a paper this user may enter marks for: every stream of the grade for whoever may
/// score there (owner, exams officer), else the ones they teach the subject in.
List<String> markableStreams(SchoolCtx s, Map<String, Object?> paper) {
  final a = s.access;
  final subject = hexOf(paper['subject']);
  final grade = hexOf(paper['grade']);
  return [
    for (final st in _gradeStreams(s.db, paper['grade']))
      if (a.teaching.any((t) => t.stream == hexOf(st['id']) && t.subject == subject) ||
          a.can('results', 'score', [(scope: Scope.stream, object: hexOf(st['id'])), (scope: Scope.subject, object: subject), (scope: Scope.grade, object: grade)]))
        hexOf(st['id']),
  ];
}

/// One paper in one class, waiting for marks (Classes > Exam marks).
class PaperToMark {
  PaperToMark(this.paper, this.stream, this.title, this.streamName, this.entered, this.students);
  final String paper;
  final String stream;
  final String title;
  final String streamName;
  final int entered;
  final int students;
}

/// Papers of exams open for marking that this user can mark, class by class.
List<PaperToMark> papersToMark(SchoolCtx s) {
  final out = <PaperToMark>[];
  // only those who take the subject (optional and joint subjects)
  final takes = Takes.of(s.db);
  for (final p in s.db.select(
    '''SELECT p.id, p.grade, p.subject, e.name AS exam, sub.name || coalesce(' · ' || (SELECT f.name FROM formats f WHERE f.id = p.format), '') AS subject_name FROM papers p
       JOIN exams e ON e.id = p.exam LEFT JOIN subjects sub ON sub.id = p.subject
       WHERE e.status IN (2, 3) ORDER BY e.starts, sub.position''',
  )) {
    for (final st in markableStreams(s, p)) {
      final sub = p['subject'] == null ? null : hexOf(p['subject']);
      final kids = [
        for (final r in s.db.select('SELECT student FROM placements WHERE stream = ? AND "left" IS NULL', [bytesOf(st)]))
          if (sub == null || takes.takes(hexOf(r['student']), sub)) r,
      ];
      final marked = {for (final r in s.db.select('SELECT student FROM results WHERE item = ?', [p['id']])) hexOf(r['student'])};
      final got = kids.where((r) => marked.contains(hexOf(r['student']))).length;
      out.add(PaperToMark(hexOf(p['id']), st, '${p['exam']} · ${p['subject_name'] ?? 'Paper'}', streamName(s.db, st), got, kids.length));
    }
  }
  return out;
}

/// exams.create for the current (or given) term.
Future<void> newExam(BuildContext context, {required Object? term, required String termName}) async {
  final s = School.of(context);
  if (term == null) return toast('Create the term first, in Academics.', bad: true);
  final today = DateTime.now();
  final start = DateTime.utc(today.year, today.month, today.day).millisecondsSinceEpoch + 7 * _day;
  var name = '';
  final ok = await openForm(
    context,
    title: 'New exam',
    intro: 'For $termName. Add its papers next; guardians see nothing until reports are published.',
    submit: 'Create',
    fields: [
      const FieldSpec('name', 'Name', required: true, placeholder: 'For example: End of term', max: 60),
      FieldSpec('starts', 'First day', type: FieldType.date, required: true, value: start),
      FieldSpec('ends', 'Last day', type: FieldType.date, required: true, value: start + 2 * _day),
    ],
    onSubmit: (v) async {
      final starts = v.ms('starts')!, ends = v.ms('ends')! + _day - 1;
      if (ends <= starts) throw ApiError(0, 'bad_args', 'The last day must be on or after the first day.');
      name = v.text('name')!;
      final id = newId();
      final now = DateTime.now().millisecondsSinceEpoch;
      s.sync.act(
        'exams',
        'create',
        ExamsCreate(id: id, name: name, term: term as List<int>, starts: Int64(starts), ends: Int64(ends)),
        what: 'Create the exam $name',
        local: (l) => l.put('exams', {'id': id, 'name': name, 'term': term, 'starts': starts, 'ends': ends, 'status': 0, 'staff': s.meBytes, 'created': now, 'updated': now}),
      );
    },
  );
  if (ok) done('$name created. Add its papers.', offline: !s.sync.online);
}

/// One exam: its papers, where it stands, and the next step.
class ExamPage extends StatelessWidget {
  const ExamPage({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, List<Map<String, Object?>>)>(
      tables: const {'exams', 'papers', 'results', 'placements', 'streams', 'subjects', 'grades', 'exam_rules', 'exam_sources'},
      query: (db, s) => (
        db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(exam)]),
        _withTakers(db, db.select(
          '''SELECT p.*, g.name AS grade_name, sub.name || coalesce(' · ' || (SELECT f.name FROM formats f WHERE f.id = p.format), '') AS subject_name,
                    (SELECT count(*) FROM results r WHERE r.item = p.id) AS got,
                    (SELECT count(*) FROM placements pl JOIN streams st ON st.id = pl.stream
                       WHERE st.grade = p.grade AND st.closed IS NULL AND pl."left" IS NULL) AS kids
             FROM papers p LEFT JOIN grades g ON g.id = p.grade LEFT JOIN subjects sub ON sub.id = p.subject
             WHERE p.exam = ? ORDER BY g.position, sub.position''',
          [bytesOf(exam)],
        )),
      ),
      builder: (context, v) {
        final (e, papers) = v;
        if (e == null) {
          return const DrillPage(
            title: 'Exam',
            children: [
              SizedBox(height: 16),
              Note('This exam is no longer on this device.', tint: Tint.muted),
            ],
          );
        }
        final a = s.access;
        final status = ((e['status'] as int?) ?? 0).clamp(0, 4);
        final name = (e['name'] as String?) ?? 'Exam';
        final (String? step, String? key) = switch (status) {
          0 when papers.isNotEmpty && a.anywhere('exams', 'schedule') => ('Schedule the exam', 'schedule'),
          1 || 2 when a.anywhere('exams', 'mark') => ('Open marking', 'mark'),
          3 when a.anywhere('exams', 'publish') => ('Finish marking', 'publish'),
          _ => (null, null),
        };
        // an exam with a kind has its papers set in its steps (or its set-up), not one by one here
        final canAdd = status == 0 && e['kind'] == null && a.anywhere('papers', 'add');
        final note = Note(switch (status) {
          0 => 'A draft: add a paper for each grade and subject, then schedule it. Papers can only be added while it is a draft.',
          1 || 2 => 'Scheduled. Open marking when the papers are written; teachers then enter marks for their classes.',
          3 => 'Open for marking. Report means and positions follow each mark. Publish the reports from Exams and reports.',
          _ => 'Finished. Marks can still be corrected; reports update by themselves.',
        }, tint: Tint.muted);
        final got = papers.fold(0, (n, p) => n + ((p['got'] as int?) ?? 0));
        final want = papers.fold(0, (n, p) => n + ((p['kids'] as int?) ?? 0));
        return DetailPage(
          kind: 'Exam',
          hero: DetailHero(
            leading: const HeroIcon(Icons.description_outlined),
            title: name,
            subtitle: dateRange((e['starts'] as int?) ?? 0, (e['ends'] as int?) ?? 0),
            chips: [ToneChip(examStates[status], tone: status == 4 ? Tone.ok : (status == 3 ? Tone.wait : Tone.info))],
            closeRoom: false,
          ),
          attention: [
            if (status == 0 && papers.isEmpty) (text: 'No papers yet: add one for each grade and subject', tone: Tone.wait),
            if (status == 3 && want > got) (text: '${want - got} marks still to enter', tone: Tone.wait),
          ],
          actions: [
            if (step != null) Tip(icon: Icons.check_circle_outline, label: step, primary: true, onPressed: () => _step(context, e, key!)),
            if (canAdd)
              Tip(
                icon: Icons.add,
                label: 'Add',
                onPressed: () => addPaper(context, exam: e),
              ),
            if (got > 0) Tip(icon: LucideIcons.chartLine, label: 'Analysis', onPressed: () => openAnalysis(context, exam: exam)),
            if (a.anywhere('exams', 'edit')) Tip(icon: Icons.edit_outlined, label: 'Edit', onPressed: () => editExam(context, e)),
            if (status == 0 && a.anywhere('exams', 'delete')) Tip(icon: Icons.delete_outline, label: 'Delete', danger: true, onPressed: () => _delete(context, e)),
          ],
          facts: [
            KeyFact('Papers', '${papers.length}'),
            KeyFact('Marks in', '$got of $want', tone: status >= 2 && want > 0 && got >= want ? Tone.ok : null),
          ],
          details: [('Starts', longDate((e['starts'] as int?) ?? 0)), ('Ends', longDate((e['ends'] as int?) ?? 0)), ('Status', examStates[status])],
          children: [
            DependentsCard(exam: exam),
            AnswerTools(items: {exam, for (final p in papers) hexOf(p['id'])}),
            ManagedList<Map<String, Object?>>(
              id: 'exam-papers',
              what: 'papers',
              specs: [
                FilterSpec('grade', 'Grade', [for (final g in {for (final p in papers) '${p['grade_name'] ?? ''}'}.where((g) => g.isNotEmpty)) (g, g)]),
                FilterSpec('subject', 'Subject', [for (final x in {for (final p in papers) '${p['subject_name'] ?? ''}'}.where((g) => g.isNotEmpty).toList()..sort()) (x, x)]),
              ],
              rowsFor: (f) => [
                for (final p in papers)
                  if ((f['grade'] == null || '${p['grade_name']}' == f['grade']) && (f['subject'] == null || '${p['subject_name']}' == f['subject'])) p,
              ],
              keyOf: (p) => hexOf(p['id']),
              actions: [
                if (status == 0 && e['kind'] == null && a.anywhere('papers', 'remove'))
                  BulkAction<Map<String, Object?>>(
                    icon: Icons.delete_outline,
                    label: 'Remove',
                    danger: true,
                    done: 'removed',
                    reason: (p) => ((p['got'] as int?) ?? s.db.count('SELECT count(*) FROM results WHERE item = ?', [p['id']])) > 0 ? 'it has marks in' : null,
                    ask: BulkAsk(title: 'Remove these papers?', yes: 'Remove', names: (p) => '${p['grade_name'] ?? ''} ${p['subject_name'] ?? ''}'.trim()),
                    run: (p) async {
                      s.sync.act('papers', 'remove', PapersRemove(id: p['id'] as List<int>), what: 'Remove the ${p['grade_name'] ?? ''} ${p['subject_name'] ?? ''} paper', local: (l) => l.remove('papers', {'id': p['id']}));
                      return null;
                    },
                  ),
              ],
              empty: Group(
                title: 'Papers',
                empty: canAdd ? 'No papers yet. Add one for each grade and subject.' : 'No papers.',
                trailing: canAdd ? PlusButton(tooltip: 'Add a paper', onPressed: () => addPaper(context, exam: e), make: Make('exams', context: {'exam': exam})) : null,
                children: const [],
              ),
              builder: (context, rows, sel) => Group(
                title: 'Papers',
                count: rows.isEmpty ? null : rows.length,
                trailing: canAdd
                    ? PlusButton(
                        tooltip: 'Add a paper',
                        onPressed: () => addPaper(context, exam: e),
                        make: Make('exams', context: {'exam': exam}),
                      )
                    : null,
                children: [
                  for (final p in rows)
                    SelectableItem(
                      id: hexOf(p['id']),
                      item: Item(
                        icon: Icons.article_outlined,
                        tint: Tint.muted,
                        title: '${p['grade_name'] ?? ''} · ${p['subject_name'] ?? ''}',
                        meta: ['${p['marks']} marks', if (p['date'] != null) longDate(p['date'] as int), if (status >= 2) '${p['got']} of ${p['kids']} marks in'].join(' · '),
                        onTap: status >= 2 && markableStreams(s, p).isNotEmpty ? () => _openMarks(context, p) : null,
                        trailing: a.anywhere('papers', 'edit') || (status == 0 && a.anywhere('papers', 'remove'))
                            ? ExMenu<String>(
                                tooltip: 'More',
                                onSelected: (v) => v == 'edit' ? editPaper(context, p) : _removePaper(context, p),
                                items: [
                                  if (a.anywhere('papers', 'edit')) ExMenuItem('edit', 'Edit'),
                                  if (status == 0 && a.anywhere('papers', 'remove'))
                                    ExMenuItem('remove', 'Remove', danger: true),
                                ],
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            note,
          ],
        );
      },
    );
  }

  void _openMarks(BuildContext context, Map<String, Object?> p) async {
    final s = School.of(context);
    final streams = markableStreams(s, p);
    if (streams.isEmpty) return;
    String? pick = streams.length == 1 ? streams.first : null;
    pick ??= await pickOne<String>(context, title: 'Marks for which class?', options: [for (final st in streams) (st, streamName(s.db, st), null)]);
    if (pick == null || !context.mounted) return;
    go(context, PaperMarksPage(paper: hexOf(p['id']), stream: pick));
  }

  Future<void> _step(BuildContext context, Map<String, Object?> e, String key) async {
    final s = School.of(context);
    final name = (e['name'] as String?) ?? 'the exam';
    final (title, body, to) = switch (key) {
      'schedule' => ('Schedule $name?', 'Its papers are then fixed. Teachers see it on the calendar.', 1),
      'mark' => ('Open $name for marking?', 'Teachers can then enter marks for the classes they teach.', 3),
      _ => ('Finish marking $name?', 'Marks can still be corrected afterwards. Reports are published separately.', 4),
    };
    if (!await confirm(
      context,
      title: title,
      body: body,
      yes: switch (key) {
        'schedule' => 'Schedule',
        'mark' => 'Open marking',
        _ => 'Finish',
      },
    )) {
      return;
    }
    final id = e['id'] as List<int>;
    final GeneratedMessage args = switch (key) {
      'schedule' => ExamsSchedule(id: id),
      'mark' => ExamsMark(id: id),
      _ => ExamsPublish(id: id),
    };
    s.sync.act(
      'exams',
      key,
      args,
      what:
          '${switch (key) {
            'schedule' => 'Schedule',
            'mark' => 'Open marking for',
            _ => 'Finish marking',
          }} $name',
      local: (l) {
        patch(l, s.db, 'exams', {'id': id}, {'status': to, 'updated': DateTime.now().millisecondsSinceEpoch});
      },
    );
    done('${examStates[to]}: $name.', offline: !s.sync.online);
  }

  Future<void> _delete(BuildContext context, Map<String, Object?> e) async {
    final s = School.of(context);
    final name = (e['name'] as String?) ?? 'the exam';
    if (!await confirm(context, title: 'Delete $name?', body: 'Its papers go too. Only a draft can be deleted.', yes: 'Delete', danger: true)) return;
    deleteExamNow(s, e['id'] as List<int>, name);
    done('$name deleted.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }

  Future<void> _removePaper(BuildContext context, Map<String, Object?> p) async {
    final s = School.of(context);
    final what = '${p['grade_name'] ?? ''} ${p['subject_name'] ?? ''}'.trim();
    final got = (p['got'] as int?) ?? s.db.count('SELECT count(*) FROM results WHERE item = ?', [p['id']]);
    if (got > 0) {
      return inform(context, title: 'This paper cannot be removed', body: 'The $what paper has ${plural(got, 'mark')} in. Marks stay on students\' records.');
    }
    if (!await confirm(context, title: 'Remove the $what paper?', body: 'Only while the exam is a draft.', yes: 'Remove', danger: true)) return;
    s.sync.act(
      'papers',
      'remove',
      PapersRemove(id: p['id'] as List<int>),
      what: 'Remove the $what paper',
      local: (l) => l.remove('papers', {'id': p['id']}),
    );
    done('Paper removed.', offline: !s.sync.online);
  }
}

/// exams.edit: name and dates.
Future<void> editExam(BuildContext context, Map<String, Object?> e) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: 'Edit the exam',
    submit: 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, value: (e['name'] as String?) ?? '', max: 80),
      FieldSpec('starts', 'Starts', type: FieldType.date, required: true, value: e['starts'] as int?),
      FieldSpec('ends', 'Ends', type: FieldType.date, required: true, value: e['ends'] as int?),
    ],
    onSubmit: (v) async {
      final name = (v.text('name') ?? '').trim();
      final starts = v.ms('starts');
      final ends = v.ms('ends');
      if (name.isEmpty) throw ApiError(0, 'bad_args', 'Give the exam a name.');
      if (starts == null || ends == null) throw ApiError(0, 'bad_args', 'Choose when it starts and ends.');
      if (ends < starts) throw ApiError(0, 'bad_args', 'It cannot end before it starts.');
      final id = e['id'] as List<int>;
      s.sync.act(
        'exams',
        'edit',
        ExamsEdit(id: id, name: name, starts: Int64(starts), ends: Int64(ends)),
        what: 'Edit the exam $name',
        local: (l) => patch(l, s.db, 'exams', {'id': id}, {'name': name, 'starts': starts, 'ends': ends, 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
    },
  );
  if (ok) done('Exam saved.', offline: !s.sync.online);
}

/// papers.edit: marks and the day it is written.
Future<void> editPaper(BuildContext context, Map<String, Object?> p) async {
  final s = School.of(context);
  final what = '${p['grade_name'] ?? ''} ${p['subject_name'] ?? ''}'.trim();
  final got = (p['got'] as int?) ?? 0;
  final ok = await openForm(
    context,
    title: 'Edit the $what paper',
    intro: got > 0 ? '${plural(got, 'mark')} already in. Changing what it is out of keeps the marks as they are.' : null,
    submit: 'Save',
    fields: [
      FieldSpec('marks', 'Out of', type: FieldType.number, required: true, value: '${p['marks'] ?? ''}'),
      FieldSpec('date', 'Written on (optional)', type: FieldType.date, value: p['date'] as int?),
    ],
    onSubmit: (v) async {
      final marks = int.tryParse(v.text('marks') ?? '') ?? 0;
      if (marks < 1 || marks > 1000) throw ApiError(0, 'bad_args', 'Marks must be between 1 and 1000.');
      final date = v.ms('date');
      final id = p['id'] as List<int>;
      s.sync.act(
        'papers',
        'edit',
        PapersEdit(id: id, marks: Int64(marks), date: date == null ? null : Int64(date), clear_4: date == null && p['date'] != null ? [Int64(3)] : null),
        what: 'Edit the $what paper',
        local: (l) => patch(l, s.db, 'papers', {'id': id}, {'marks': marks, 'date': date}),
      );
    },
  );
  if (ok) done('Paper saved.', offline: !s.sync.online);
}

/// Papers of an exam with how many marks to expect: of an optional or joint subject, only from the students who take it.
List<Map<String, Object?>> _withTakers(Db db, List<Map<String, Object?>> papers) {
  final takes = Takes.of(db);
  return [
    for (final p in papers)
      if (p['subject'] == null || !takes.chosen(hexOf(p['subject'])))
        p
      else
        {
          ...p,
          'kids': db
              .select('SELECT DISTINCT pl.student FROM placements pl JOIN streams st ON st.id = pl.stream WHERE st.grade = ? AND st.closed IS NULL AND pl."left" IS NULL', [p['grade']])
              .where((r) => takes.takes(hexOf(r['student']), hexOf(p['subject'])))
              .length,
        },
  ];
}

/// papers.add: which paper (grade, subject and, where the curriculum splits it, the paper format), marks and the day.
/// Formats apply from a term of the year (formats.term; null = all year): only those due by the exam's term are offered.
/// A subject with no format due yet is one undivided paper.
Future<void> addPaper(BuildContext context, {required Map<String, Object?> exam}) async {
  final s = School.of(context);
  final grades = s.db.select('SELECT id, name FROM grades ORDER BY position, name');
  if (grades.isEmpty) return toast('The school has no grades yet.', bad: true);
  final termNo = (s.db.value('SELECT t.number FROM exams e JOIN terms t ON t.id = e.term WHERE e.id = ?', [exam['id']]) as int?) ?? 0;
  final subjects = s.db.select('SELECT s.id, s.name, s.grade, g.name AS grade_name FROM subjects s JOIN grades g ON g.id = s.grade WHERE ${withExams('s')} ORDER BY g.position, s.position');
  final have = {
    for (final p in s.db.select('SELECT subject, format FROM papers WHERE exam = ?', [exam['id']])) '${hexOf(p['subject'])}:${p['format'] == null ? '' : hexOf(p['format'])}',
  };
  // (key, label, subject row, format row or null)
  final choices = <(String, String, Map<String, Object?>, Map<String, Object?>?)>[];
  for (final x in subjects) {
    final due = s.db.select('SELECT id, name, code, marks, term FROM formats WHERE subject = ? AND (term IS NULL OR term <= ?) ORDER BY code, name', [x['id'], termNo]);
    final base = '${x['grade_name']} · ${x['name']}';
    if (due.isEmpty) {
      final k = '${hexOf(x['id'])}:';
      if (!have.contains(k)) choices.add((k, base, x, null));
    } else {
      for (final f in due) {
        final k = '${hexOf(x['id'])}:${hexOf(f['id'])}';
        if (!have.contains(k)) choices.add((k, '$base · ${f['name']}', x, f));
      }
    }
  }
  if (choices.isEmpty) return toast('Every paper for this exam is already added.', bad: true);
  final ok = await openForm(
    context,
    title: 'Add a paper',
    intro: termNo > 0 ? 'Papers that apply by term $termNo.' : null,
    submit: 'Add',
    fields: [
      FieldSpec('paper', 'Paper', type: FieldType.select, required: true, options: [for (final c in choices) (c.$1, c.$2)]),
      const FieldSpec('marks', 'Out of (empty uses the paper\'s marks)', type: FieldType.number),
      FieldSpec('date', 'Written on (optional)', type: FieldType.date, value: exam['starts'] as int?),
    ],
    onSubmit: (v) async {
      final key = v.text('paper');
      final c = choices.where((c) => c.$1 == key).firstOrNull;
      if (c == null) throw ApiError(0, 'bad_args', 'Choose the paper.');
      final f = c.$4;
      final typed = int.tryParse(v.text('marks') ?? '');
      final marks = typed ?? (f?['marks'] as int?) ?? 100;
      if (marks < 1 || marks > 1000) throw ApiError(0, 'bad_args', 'Marks must be between 1 and 1000.');
      final sub = c.$3['id'] as List<int>;
      final grade = c.$3['grade'] as List<int>;
      final fid = f?['id'] as List<int>?;
      final id = newId();
      final date = v.ms('date');
      s.sync.act(
        'papers',
        'add',
        PapersAdd(id: id, exam: exam['id'] as List<int>, grade: grade, subject: sub, format: fid, marks: Int64(marks), date: date == null ? null : Int64(date)),
        what: 'Add ${c.$2} to ${exam['name']}',
        local: (l) => l.put('papers', {'id': id, 'exam': exam['id'], 'grade': grade, 'subject': sub, 'format': fid, 'marks': marks, 'date': date}),
      );
    },
  );
  if (ok) done('Paper added.', offline: !s.sync.online);
}

/// Marks for one paper in one class: one box per student; empty means not sat (no result).
class PaperMarksPage extends StatefulWidget {
  const PaperMarksPage({super.key, required this.paper, required this.stream});
  final String paper;
  final String stream;
  @override
  State<PaperMarksPage> createState() => _PaperMarksPageState();
}

class _PaperMarksPageState extends State<PaperMarksPage> {
  final _ctrl = <String, TextEditingController>{};
  final _was = <String, int?>{};
  Map<String, Object?>? _p;
  List<Map<String, Object?>> _kids = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final db = School.of(context).db;
    _p = db.first(
      '''SELECT p.id, p.marks, e.name AS exam, sub.name || coalesce(' · ' || (SELECT f.name FROM formats f WHERE f.id = p.format), '') AS subject FROM papers p JOIN exams e ON e.id = p.exam
         LEFT JOIN subjects sub ON sub.id = p.subject WHERE p.id = ?''',
      [bytesOf(widget.paper)],
    );
    final takes = Takes.of(db);
    final sub = db.value('SELECT subject FROM papers WHERE id = ?', [bytesOf(widget.paper)]);
    // a list of those who take the subject; a student who dropped it keeps the marks they have, and shows while they have one
    _kids = [
      for (final k in db.select(
        '''SELECT st.id, st.name, st.number, r.score FROM placements pl JOIN students st ON st.id = pl.student
           LEFT JOIN results r ON r.student = st.id AND r.item = ?
           WHERE pl.stream = ? AND pl."left" IS NULL ORDER BY st.name''',
        [bytesOf(widget.paper), bytesOf(widget.stream)],
      ))
        if (sub == null || k['score'] != null || takes.takes(hexOf(k['id']), hexOf(sub))) k,
    ];
    for (final k in _kids) {
      final id = hexOf(k['id']);
      _was[id] = k['score'] as int?;
      _ctrl[id] = TextEditingController(text: k['score'] == null ? '' : '${k['score']}');
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _value(String id) => int.tryParse(_ctrl[id]!.text.trim());
  List<String> get _changed => [
    for (final id in _ctrl.keys)
      if (_value(id) != null && _value(id) != _was[id]) id,
  ];

  void _save() {
    final p = _p!;
    final marks = p['marks'] as int;
    final bad = [
      for (final k in _kids)
        if ((_value(hexOf(k['id'])) ?? 0) > marks) k['name'],
    ];
    if (bad.isNotEmpty) return toast('Marks are out of $marks. Check ${bad.first}.', bad: true);
    final ids = _changed;
    if (ids.isEmpty) return toast('Nothing changed.');
    final s = School.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = bytesOf(widget.paper);
    for (final id in ids) {
      final name = _kids.firstWhere((k) => hexOf(k['id']) == id)['name'];
      final score = _value(id)!;
      s.sync.act(
        'results',
        'score',
        ResultsScore(student: bytesOf(id), item: item, score: Int64(score)),
        what: 'Entered $name\'s mark for ${p['exam']} ${p['subject']}',
        local: (l) {
          patch(l, s.db, 'results', {'student': bytesOf(id), 'item': item}, {'kind': 2, 'score': score, 'marker': 1, 'status': 1, 'updated': now});
        },
      );
      _was[id] = score;
    }
    done('${plural(ids.length, 'mark')} saved.', offline: !s.sync.online);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return const DrillPage(
        title: 'Marks',
        children: [
          SizedBox(height: 16),
          Note('This paper is no longer on this device.', tint: Tint.muted),
        ],
      );
    }
    final s = School.of(context);
    return DrillPage(
      title: '${p['exam']} · ${p['subject'] ?? 'Paper'}', named: true,
      subtitle: '${streamName(s.db, widget.stream)} · out of ${p['marks']}',
      action: 'Save',
      onAction: _save,
      children: [
        const SizedBox(height: 4),
        const Note('Leave a box empty if the student did not sit the paper.', tint: Tint.muted),
        Group(
          title: 'Students · ${_kids.length}',
          top: 16,
          empty: 'No students are placed in this class.',
          children: [
            for (final k in _kids)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    PersonPhoto(kind: PersonKind.student, id: hexOf(k['id']), name: '${k['name']}', size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${k['name']}', style: Ex.text(size: 15, weight: FontWeight.w600)),
                          Text('Adm ${k['number']}', style: Ex.text(size: 12.5, color: kMuted)),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: ExTextField(
                        controller: _ctrl[hexOf(k['id'])],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '—',
                          suffixText: '/${p['marks']}',
                          filled: true,
                          fillColor: Ex.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// exams.delete with its local change: the exam and its papers (the caller asked first, and checked it is a draft).
void deleteExamNow(SchoolCtx s, List<int> id, String name) {
  s.sync.act(
    'exams',
    'delete',
    ExamsDelete(id: id),
    what: 'Delete the exam $name',
    local: (l) {
      for (final p in s.db.select('SELECT id FROM papers WHERE exam = ?', [id])) {
        l.remove('papers', {'id': p['id']});
      }
      // its steps and its exam timetable go with it
      if (s.db.hasTable('exam_sittings')) {
        for (final x in s.db.select('SELECT id FROM exam_sittings WHERE exam = ?', [id])) {
          for (final d in s.db.select('SELECT stream FROM exam_duties WHERE sitting = ?', [x['id']])) {
            l.remove('exam_duties', {'sitting': x['id'], 'stream': d['stream']});
          }
          l.remove('exam_sittings', {'id': x['id']});
        }
        l.remove('exam_setups', {'exam': id});
      }
      // what the exam types keep for it goes too
      if (s.db.hasTable('exam_rules')) {
        l.remove('exam_rules', {'exam': id});
        for (final r in s.db.select('SELECT source FROM exam_sources WHERE exam = ?', [id])) {
          l.remove('exam_sources', {'exam': id, 'source': r['source']});
        }
        for (final r in s.db.select('SELECT student, subject FROM exam_takers WHERE exam = ?', [id])) {
          l.remove('exam_takers', {'exam': id, 'student': r['student'], 'subject': r['subject']});
        }
        for (final r in s.db.select('SELECT student, subject FROM exam_marks WHERE exam = ?', [id])) {
          l.remove('exam_marks', {'exam': id, 'student': r['student'], 'subject': r['subject']});
        }
      }
      l.remove('exams', {'id': id});
    },
  );
}

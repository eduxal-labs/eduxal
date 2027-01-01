// What a person does to an exam, for its page and for the list of exams: delete (one or several, saying plainly what goes with it, and why not when it may not be), move it
// on (schedule, open for results, finish), publish its report cards, print mark sheets for the teachers, publish or take back its exam timetable, and work a consolidated
// exam or a year average out again. The school decides in the end; these say the same things first.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;

import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../proto/actions.pb.dart';
import '../screens/class_reports.dart';
import '../screens/classes_data.dart' show patch;
import '../screens/exam_marks.dart' show examStates;
import '../screens/office_b_common.dart' show inform;
import '../ui/pdf_preview.dart' show openPdfPreview;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'exam_view.dart';
import 'tt_pdf.dart';
import 'types_data.dart';

/// Why this exam may not be deleted, in plain words; null when it may. The school says the same.
String? whyNotDelete(Db db, Map<String, Object?> e) {
  final id = e['id'];
  if (((e['status'] as int?) ?? 0) >= 4) return 'it is finished: it is kept as it was';
  if (db.hasTable('reports')) {
    final out = db.count('SELECT count(*) FROM reports WHERE exam = ? AND status = 1', [id]);
    if (out > 0) return '${out == 1 ? 'a report card of it is' : '$out report cards of it are'} published: guardians have seen ${out == 1 ? 'it' : 'them'}';
  }
  final hex = hexOf(id);
  final deps = dependentsWords(db, hex);
  if (deps != null) return 'other exams are built on it: $deps';
  if (db.hasTable('sheets') && db.count('SELECT count(*) FROM sheets h JOIN papers p ON p.id = h.item WHERE p.exam = ?', [id]) > 0) return 'pages of its papers are scanned';
  return null;
}

/// What goes with an exam when it is deleted, in one plain sentence.
String whatGoes(Db db, Map<String, Object?> e) {
  final id = e['id'];
  final papers = db.count('SELECT count(*) FROM papers WHERE exam = ?', [id]);
  final results = db.count('SELECT count(*) FROM results r JOIN papers p ON p.id = r.item WHERE p.exam = ?', [id]);
  final reports = db.hasTable('reports') ? db.count('SELECT count(*) FROM reports WHERE exam = ?', [id]) : 0;
  final sittings = db.hasTable('exam_sittings') ? db.count('SELECT count(*) FROM exam_sittings WHERE exam = ?', [id]) : 0;
  final marks = db.hasTable('exam_marks') ? db.count('SELECT count(*) FROM exam_marks WHERE exam = ?', [id]) : 0;
  final parts = [
    if (papers > 0) plural(papers, 'paper'),
    if (results > 0) plural(results, 'result'),
    if (marks > 0) plural(marks, 'worked out mark'),
    if (reports > 0) plural(reports, 'report card'),
    if (sittings > 0) 'its exam timetable',
  ];
  if (parts.isEmpty) return 'It has nothing in it yet.';
  return '${parts.length == 1 ? parts.first : '${parts.take(parts.length - 1).join(', ')} and ${parts.last}'} go with it.';
}

/// Deletes one exam on this device and sends it: its papers, results, history, timetable and reports go with it (the school does the same).
void deleteExamNow(SchoolCtx s, List<int> id, String name) {
  s.sync.act(
    'exams',
    'delete',
    ExamsDelete(id: id),
    what: 'Delete the exam $name',
    local: (l) {
      for (final p in s.db.select('SELECT id FROM papers WHERE exam = ?', [id])) {
        for (final r in s.db.select('SELECT student FROM results WHERE item = ?', [p['id']])) {
          l.remove('results', {'student': r['student'], 'item': p['id']});
        }
        if (s.db.hasTable('exam_entries')) {
          for (final r in s.db.select('SELECT student FROM exam_entries WHERE paper = ?', [p['id']])) {
            l.remove('exam_entries', {'student': r['student'], 'paper': p['id']});
          }
          for (final r in s.db.select('SELECT id FROM exam_log WHERE paper = ?', [p['id']])) {
            l.remove('exam_log', {'id': r['id']});
          }
        }
        if (s.db.hasTable('paper_log')) {
          for (final r in s.db.select('SELECT id FROM paper_log WHERE paper = ?', [p['id']])) {
            l.remove('paper_log', {'id': r['id']});
          }
          for (final r in s.db.select('SELECT student FROM exam_fills WHERE paper = ?', [p['id']])) {
            l.remove('exam_fills', {'student': r['student'], 'paper': p['id']});
          }
        }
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
      for (final r in s.db.select('SELECT id FROM reports WHERE exam = ?', [id])) {
        for (final ln in s.db.select('SELECT subject FROM lines WHERE report = ?', [r['id']])) {
          l.remove('lines', {'report': r['id'], 'subject': ln['subject']});
        }
        l.remove('reports', {'id': r['id']});
      }
      l.remove('exams', {'id': id});
    },
  );
}

/// Deletes exams after one question that says what goes with them; those that may not go are left and said. Returns how many went.
Future<int> deleteExams(BuildContext context, List<Map<String, Object?>> exams) async {
  final s = School.of(context);
  final blocked = <String>[];
  final ok = <Map<String, Object?>>[];
  for (final e in exams) {
    final why = whyNotDelete(s.db, e);
    if (why != null) {
      blocked.add('${(e['name'] as String?) ?? 'Exam'}: $why');
    } else {
      ok.add(e);
    }
  }
  if (ok.isEmpty) {
    await inform(context, title: exams.length == 1 ? 'This exam cannot be deleted' : 'These exams cannot be deleted', body: blocked.join('\n'));
    return 0;
  }
  final lines = [for (final e in ok) '${(e['name'] as String?) ?? 'Exam'}: ${whatGoes(s.db, e)}'];
  final yes = await confirm(
    context,
    title: ok.length == 1 ? 'Delete ${(ok.first['name'] as String?) ?? 'the exam'}?' : 'Delete ${ok.length} exams?',
    body: [
      if (ok.length == 1) whatGoes(s.db, ok.first) else lines.join('\n'),
      'It cannot be undone.',
      if (blocked.isNotEmpty) 'Not deleted:\n${blocked.join('\n')}',
    ].join('\n\n'),
    yes: 'Delete',
    danger: true,
  );
  if (!yes) return 0;
  for (final e in ok) {
    deleteExamNow(s, e['id'] as List<int>, (e['name'] as String?) ?? 'the exam');
  }
  done(ok.length == 1 ? '${(ok.first['name'] as String?) ?? 'The exam'} deleted.' : '${ok.length} exams deleted.', offline: !s.sync.online);
  return ok.length;
}

/// The next step of an exam made one paper at a time: schedule it, open it for results, finish it. Null when there is none for this person.
({String label, String key})? stepOf(SchoolCtx s, Map<String, Object?> e, {required bool hasPapers}) {
  final a = s.access;
  final status = ((e['status'] as int?) ?? 0).clamp(0, 4);
  if (e['kind'] != null) return null;
  return switch (status) {
    0 when hasPapers && a.anywhere('exams', 'schedule') => (label: 'Schedule', key: 'schedule'),
    1 || 2 when a.anywhere('exams', 'mark') => (label: 'Open for results', key: 'mark'),
    3 when a.anywhere('exams', 'publish') => (label: 'Finish', key: 'publish'),
    _ => null,
  };
}

Future<void> stepExam(BuildContext context, Map<String, Object?> e, String key) async {
  final s = School.of(context);
  final name = (e['name'] as String?) ?? 'the exam';
  final (title, body, to, yes) = switch (key) {
    'schedule' => ('Schedule $name?', 'Its papers are then fixed. Teachers see it on the calendar.', 1, 'Schedule'),
    'mark' => ('Open $name for results?', 'Teachers can then enter results for the classes they teach.', 3, 'Open for results'),
    _ => ('Finish $name?', 'Results can still be corrected afterwards. Report cards are published separately.', 4, 'Finish'),
  };
  if (!await confirm(context, title: title, body: body, yes: yes)) return;
  final id = e['id'] as List<int>;
  final GeneratedMessage args = switch (key) {
    'schedule' => ExamsSchedule(id: id),
    'mark' => ExamsMark(id: id),
    _ => ExamsPublish(id: id),
  };
  s.sync.act('exams', key, args, what: '${switch (key) { 'schedule' => 'Schedule', 'mark' => 'Open results for', _ => 'Finish' }} $name', local: (l) => patch(l, s.db, 'exams', {'id': id}, {'status': to, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done('${examStates[to]}: $name.', offline: !s.sync.online);
}

/// Finish an exam that is being kept or worked out: its results stay as they are, they can still be corrected, report cards are published separately.
Future<bool> finishExam(BuildContext context, String exam, String name, {bool blend = false}) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Finish $name?',
    body: blend
        ? 'From now on its marks stay as they are, even when an exam they come from changes. You can work them out again yourself. Report cards are published separately.'
        : 'Results can still be corrected afterwards. Report cards are published separately.',
    yes: 'Finish',
  );
  if (!ok) return false;
  s.sync.act('exams', 'publish', ExamsPublish(id: bytesOf(exam)), what: 'Finish $name', local: (l) => l.put('exams', {'id': bytesOf(exam), 'status': 4, 'updated': DateTime.now().millisecondsSinceEpoch}));
  done('$name is finished.', offline: !s.sync.online);
  return true;
}

/// The class report sets of these exams that are ready to publish.
List<ReportSet> readySets(Db db, Iterable<Map<String, Object?>> exams) {
  final out = <ReportSet>[];
  final by = <String, List<ReportSet>>{};
  for (final e in exams) {
    final term = e['term'];
    by[hexOf(term)] ??= reportSets(db, term);
    for (final x in by[hexOf(term)]!) {
      if (x.exam != null && hexOf(x.exam) == hexOf(e['id']) && x.ready) out.add(x);
    }
  }
  return out;
}

/// Publish the report cards of an exam that are ready (guardians are told, so it asks first).
Future<bool> publishExamReports(BuildContext context, Map<String, Object?> e) async {
  final s = School.of(context);
  final sets = readySets(s.db, [e]);
  if (sets.isEmpty) {
    await inform(context, title: 'Nothing to publish yet', body: 'A class is ready when every result and every comment of its report cards is in. Until then guardians see nothing.');
    return false;
  }
  return publishSets(context, sets);
}

/// Mark sheets: for each class and paper a list of students with a box for the mark, for a teacher to write in by hand. `only` limits them to `class|paper` pairs.
List<PdfTable> markSheetTables(SchoolCtx s, String exam, {Set<String>? only}) {
  final v = ExamView.read(s.db, s, exam);
  final e = v.e;
  if (e == null) return const [];
  final takes = Takes.of(s.db), saved = savedCells(s.db, exam);
  return [
    for (final c in v.classes)
      for (final p in v.papers)
        if (p.grade == c.grade && (only == null || only.contains('${c.id}|${p.id}')))
          PdfTable(
            title: '${p.title} · ${c.name}',
            subtitle: '${(e['name'] as String?) ?? 'Exam'} · out of ${p.marks}',
            columns: const ['No.', 'Student', 'Adm', 'Mark', 'Absent'],
            widths: const [1, 6, 2, 2, 1.5],
            bold: const {1},
            rows: [for (final (i, k) in sitters(s.db, takes, p, c.id, saved).indexed) ['${i + 1}', k.name, '${k.number}', '', '']],
          ),
  ];
}

/// Print the mark sheets (the PDF opens in the preview).
Future<void> printMarkSheets(BuildContext context, String exam, {Set<String>? only}) async {
  final s = School.of(context);
  final tables = markSheetTables(s, exam, only: only);
  if (tables.isEmpty) {
    toast('There is nothing to print yet.', bad: true);
    return;
  }
  await openPdfPreview(context, title: 'Mark sheets', file: 'mark-sheets.pdf', make: () => examTablesPdf(school: s.name, tables: tables));
}

/// Publish the exam timetable of an automatic exam, or take it back.
Future<void> publishTimetable(BuildContext context, String exam, String name, bool on) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: on ? 'Publish the exam timetable of $name?' : 'Take the exam timetable of $name back?',
    body: on ? 'Teachers are told of their invigilation duties and families of the exam timetable of their child. You can take it back.' : 'Teachers and families no longer see it until you publish it again.',
    yes: on ? 'Publish' : 'Take back',
  );
  if (!ok) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  final id = bytesOf(exam);
  s.sync.act(
    'exam_work',
    on ? 'publish' : 'unpublish',
    on ? ExamWorkPublish(exam: id) : ExamWorkUnpublish(exam: id),
    what: on ? 'Publish the exam timetable of $name' : 'Take back the exam timetable of $name',
    local: (l) => l.put('exams', {'id': id, 'timetable': on ? now : null, 'status': on ? ((s.db.value('SELECT status FROM exams WHERE id = ?', [id]) as int?) ?? 0).clamp(1, 4) : s.db.value('SELECT status FROM exams WHERE id = ?', [id]), 'updated': now}),
  );
  done(on ? 'Published. Teachers and families are being told.' : 'Taken back.', offline: !s.sync.online);
}

/// Work a consolidated exam or a year average out again: every mark takes what the exams it is made of give now.
Future<void> reworkExam(BuildContext context, String exam, String name, int typed) async {
  final s = School.of(context);
  var all = false;
  if (typed > 0) {
    final pick = await pickOne<bool>(
      context,
      title: 'Work out again',
      options: const [(false, 'Keep the marks you typed', 'Every other mark takes what the exams give now'), (true, 'Replace those too', 'Every mark takes what the exams give now; what you typed is kept in the history')],
    );
    if (pick == null || !context.mounted) return;
    all = pick;
  } else if (!await confirm(context, title: 'Work $name out again?', body: 'Every mark takes what the exams give now. What it was is written in the history.', yes: 'Work out again')) {
    return;
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'exam_work',
    'rework',
    ExamWorkRework(exam: bytesOf(exam), typed: all ? true : null),
    what: 'Work $name out again',
    local: (l) {
      for (final m in marksOf(s.db, exam).values) {
        if (m.changed && !all) continue;
        l.put('exam_marks', {'exam': bytesOf(exam), 'student': bytesOf(m.student), 'subject': bytesOf(m.subject), 'mark': m.worked, 'changed': 0, 'updated': now});
      }
    },
  );
  done('$name is worked out again.', offline: !s.sync.online);
}

/// Change what one subject of a grade is out of (each of its papers), as the teacher of it may until the marks are published. Returns whether something was sent.
Future<bool> changeMostMarks(BuildContext context, MySubject sub, Map<String, int> next) async {
  final s = School.of(context);
  var sent = 0;
  for (final p in sub.papers) {
    final n = next[p.id];
    if (n == null || n == p.marks) continue;
    final top = (s.db.value('SELECT max(score) FROM results WHERE item = ?', [bytesOf(p.id)]) as int?) ?? 0;
    if (n < 1 || n > 10000) {
      toast('Marks must be from 1 to 10000.', bad: true);
      return false;
    }
    if (n < top) {
      final above = s.db.count('SELECT count(*) FROM results WHERE item = ? AND score > ?', [bytesOf(p.id), n]);
      toast('${plural(above, 'mark')} ${above == 1 ? 'is' : 'are'} above $n already: change ${above == 1 ? 'it' : 'them'} first.', bad: true);
      return false;
    }
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final p in sub.papers) {
    final n = next[p.id];
    if (n == null || n == p.marks) continue;
    final exam = s.db.value('SELECT exam FROM papers WHERE id = ?', [bytesOf(p.id)]);
    s.sync.act(
      'exam_work',
      'maxmark',
      ExamWorkMaxmark(paper: bytesOf(p.id), marks: Int64(n)),
      what: 'Change ${p.title} to be out of $n',
      local: (l) {
        patch(l, s.db, 'papers', {'id': bytesOf(p.id)}, {'marks': n});
        if (s.db.hasTable('paper_log')) l.put('paper_log', {'id': newId(), 'paper': bytesOf(p.id), 'exam': exam, 'before': p.marks, 'after': n, 'staff': s.meBytes, 'at': now});
      },
    );
    sent++;
  }
  if (sent > 0) done('Saved. ${sub.subjectName} is out of ${next.values.join(' + ')}.', offline: !s.sync.online);
  return sent > 0;
}

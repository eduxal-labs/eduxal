// The exam timetable to look at, change and print: the whole exam by date, one grade, one class, one invigilator. Each can be printed (in the preview, the page
// filled) with the list of invigilators. A sitting can be moved, an invigilator changed or swapped with another, each checked for clashes before it is asked.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show sheet;
import '../ui/kit.dart';
import '../ui/pdf_preview.dart';
import '../ui/scope.dart';
import 'exam_data.dart';
import 'exam_tt.dart';
import 'plan.dart';
import 'solver.dart';
import 'tt_pdf.dart';

/// Which classes' lessons an exam sitting replaces: the published lessons of the class on that weekday that overlap the sitting. Null when the school has
/// no published timetable (nothing is known).
int? lessonsReplaced(Db db, String stream, int date, int starts, int ends) {
  if (db.count('SELECT count(*) FROM timetables WHERE status = 1') == 0) return null;
  final weekday = DateTime.fromMillisecondsSinceEpoch(date, isUtc: true).weekday;
  return db.count(
    '''SELECT count(*) FROM slots sl JOIN timetables t ON t.id = sl.timetable AND t.status = 1 JOIN allocations al ON al.id = sl.allocation JOIN periods p ON p.id = sl.period
       WHERE al.stream = ? AND sl.day = ? AND sl.week = 0 AND p.starts < ? AND ? < p.ends''',
    [bytesOf(stream), weekday, ends, starts],
  );
}

String timeWords(Sitting s) => '${clock(s.starts)}–${clock(s.ends)}';

/// Rows to print for a list of (sitting, duty) of one view.
PdfTable tableOf(String view, ExamTt tt, {String? grade, String? stream, String? staff, required String examName, required String label}) {
  switch (view) {
    case 'grade':
      return PdfTable(
        title: '$label · $examName',
        columns: const ['Date', 'Time', 'Paper', 'Minutes', 'Classes'],
        widths: const [2.2, 1.6, 4, 1.2, 3.4],
        bold: const {0, 1},
        rows: [
          for (final (s, _) in tt.ofGrade(grade ?? ''))
            [dateWords(s.date), timeWords(s), s.paper.title, '${s.ends - s.starts}', tt.dutiesOf(s.id).map((d) => '${d.streamName}${d.room == null ? '' : ' (${d.room})'}').join(', ')],
        ],
      );
    case 'class':
      return PdfTable(
        title: '$label · $examName',
        columns: const ['Date', 'Time', 'Paper', 'Room', 'Invigilator'],
        widths: const [2.2, 1.6, 4, 2, 3],
        bold: const {0, 1},
        rows: [for (final (s, d) in tt.ofClass(stream ?? '')) [dateWords(s.date), timeWords(s), s.paper.title, d.room ?? '', d.staffName ?? '']],
      );
    case 'staff':
      return PdfTable(
        title: '$label · $examName',
        columns: const ['Date', 'Time', 'Paper', 'Class', 'Room'],
        widths: const [2.2, 1.6, 4, 2, 2],
        bold: const {0, 1},
        rows: [for (final (s, d) in tt.ofStaff(staff ?? '')) [dateWords(s.date), timeWords(s), s.paper.title, d.streamName, d.room ?? '']],
      );
    case 'invigilators':
      return PdfTable(
        title: 'Invigilators · $examName',
        columns: const ['Invigilator', 'Date', 'Time', 'Paper', 'Class', 'Room'],
        widths: const [3, 2.2, 1.6, 4, 1.8, 2],
        bold: const {0},
        rows: [
          for (final (id, name) in tt.invigilators)
            for (final (s, d) in tt.ofStaff(id)) [name, dateWords(s.date), timeWords(s), s.paper.title, d.streamName, d.room ?? ''],
        ],
      );
    default:
      return PdfTable(
        title: 'Exam timetable · $examName',
        columns: const ['Date', 'Time', 'Paper', 'Minutes', 'Classes'],
        widths: const [2.2, 1.6, 4, 1.2, 3.4],
        bold: const {0, 1},
        rows: [
          for (final d in tt.dates)
            for (final s in tt.onDate(d)) [dateWords(s.date), timeWords(s), s.paper.title, '${s.ends - s.starts}', tt.dutiesOf(s.id).map((x) => x.streamName).join(', ')],
        ],
      );
  }
}

class ExamTimetablePage extends StatefulWidget {
  const ExamTimetablePage({super.key, required this.exam, this.view = 'all', this.staff});
  final String exam;
  final String view;

  /// For the "my duties" view: the person whose duties these are.
  final String? staff;
  @override
  State<ExamTimetablePage> createState() => _ExamTimetablePageState();
}

class _ExamTimetablePageState extends State<ExamTimetablePage> {
  late String _view = widget.view;
  String? _grade, _stream, _staff;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, ExamTt, List<XmClass>)>(
      tables: const {'exams', 'papers', 'exam_sittings', 'exam_duties', 'users', 'streams', 'placements', 'slots', 'timetables'},
      query: (db, s) => (db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam)]), loadExamTt(db, widget.exam), classesWithStudents(db)),
      builder: (context, v) {
        final (e, tt, classes) = v;
        if (e == null) return const DrillPage(title: 'Exam timetable', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        final name = (e['name'] as String?) ?? 'Exam';
        final office = s.access.anywhere('exam_work', 'move');
        final mineOnly = widget.staff != null;
        final grades = [for (final g in {for (final x in tt.sittings) x.paper.grade, for (final p in examPapers(s.db, widget.exam)) p.grade}) (g, (s.db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(g)]) as String?) ?? '')];
        final inExam = [for (final c in classes) if (tt.duties.any((d) => d.stream == c.id)) c];
        final grade = grades.any((g) => g.$1 == _grade) ? _grade : grades.firstOrNull?.$1;
        final stream = inExam.any((c) => c.id == _stream) ? _stream : inExam.firstOrNull?.id;
        final people = tt.invigilators;
        final staff = mineOnly ? widget.staff : (people.any((p) => p.$1 == _staff) ? _staff : people.firstOrNull?.$1);
        final label = switch (_view) {
          'grade' => grades.where((g) => g.$1 == grade).map((g) => g.$2).firstOrNull ?? 'Grade',
          'class' => inExam.where((c) => c.id == stream).map((c) => c.name).firstOrNull ?? 'Class',
          'staff' => people.where((p) => p.$1 == staff).map((p) => p.$2).firstOrNull ?? 'Invigilator',
          _ => 'Exam timetable',
        };
        final rows = switch (_view) {
          'grade' => [for (final (x, d) in tt.ofGrade(grade ?? '')) (x, d)],
          'class' => tt.ofClass(stream ?? ''),
          'staff' => tt.ofStaff(staff ?? ''),
          _ => [for (final d in tt.dates) for (final x in tt.onDate(d)) (x, null as Duty?)],
        };
        final byDate = <int, List<(Sitting, Duty?)>>{};
        for (final r in rows) {
          byDate.putIfAbsent(r.$1.date, () => []).add((r.$1, r.$2));
        }
        final pdfButtons = [
          Tip(icon: Icons.print_outlined, label: 'Print', onPressed: tt.isEmpty ? null : () => _print(context, tt, name, grade, stream, staff, label)),
          if (!mineOnly) Tip(icon: Icons.groups_outlined, label: 'Invigilators', hint: 'Print the list of invigilators', onPressed: people.isEmpty ? null : () => _printList(context, tt, name)),
        ];
        return DrillPage(
          title: mineOnly ? 'My duties' : 'Exam timetable',
          subtitle: name,
          actions: pdfButtons,
          children: [
            if (!mineOnly) ...[
              Segments<String>(items: const [('all', 'Exam'), ('grade', 'Grade'), ('class', 'Class'), ('staff', 'Invigilator')], value: _view, onChanged: (x) => setState(() => _view = x)),
              const SizedBox(height: 14),
              if (_view == 'grade' && grades.isNotEmpty) ExSelect<String>(label: 'Grade', choices: [for (final g in grades) ExChoice(g.$1, g.$2)], value: grade, onChanged: (x) => setState(() => _grade = x)),
              if (_view == 'class' && inExam.isNotEmpty) ExSelect<String>(label: 'Class', choices: [for (final c in inExam) ExChoice(c.id, c.name)], value: stream, onChanged: (x) => setState(() => _stream = x)),
              if (_view == 'staff' && people.isNotEmpty) ExSelect<String>(label: 'Invigilator', choices: [for (final p in people) ExChoice(p.$1, p.$2)], value: staff, onChanged: (x) => setState(() => _staff = x)),
            ],
            if (tt.isEmpty) const Padding(padding: EdgeInsets.only(top: 14), child: Note('There is no exam timetable yet.', tint: Tint.muted)),
            if (!tt.isEmpty && rows.isEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Note(mineOnly ? 'You have no invigilation duty in this exam.' : 'Nothing here.', tint: Tint.muted)),
            for (final d in byDate.keys.toList()..sort())
              Group(
                title: dateWords(d),
                top: 20,
                children: [
                  for (final (x, duty) in byDate[d]!)
                    Item(
                      icon: Icons.article_outlined,
                      tint: x.fixed ? Tint.teal : Tint.ink,
                      title: x.paper.title.isEmpty ? 'Paper' : '${x.paper.gradeName} ${x.paper.title}',
                      meta: _meta(s.db, tt, x, duty),
                      right: timeWords(x),
                      rightTint: Tint.ink,
                      onTap: office && !mineOnly ? () => _sitting(context, x.id) : null,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  String _meta(Db db, ExamTt tt, Sitting x, Duty? d) {
    switch (_view) {
      case 'class':
        final n = lessonsReplaced(db, d!.stream, x.date, x.starts, x.ends);
        return [if (d.room != null) 'Room ${d.room}', d.staffName ?? 'No invigilator', if (n != null && n > 0) 'Replaces ${plural(n, 'lesson')}'].join(' · ');
      case 'staff':
        return [d!.streamName, if (d.room != null) 'Room ${d.room}'].join(' · ');
      case 'grade':
        return [plural(x.ends - x.starts, 'minute'), tt.dutiesOf(x.id).map((e) => e.streamName).join(', ')].join(' · ');
      default:
        return [plural(x.ends - x.starts, 'minute'), '${plural(tt.dutiesOf(x.id).length, 'class', 'classes')}${x.fixed ? ' · fixed' : ''}'].join(' · ');
    }
  }

  Future<void> _print(BuildContext context, ExamTt tt, String name, String? grade, String? stream, String? staff, String label) {
    final s = School.of(context);
    final table = tableOf(_view, tt, grade: grade, stream: stream, staff: staff, examName: name, label: label);
    return openPdfPreview(context, title: 'Exam timetable', file: '${label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.pdf', make: () => examTablesPdf(school: s.name, tables: [table]));
  }

  Future<void> _printList(BuildContext context, ExamTt tt, String name) {
    final s = School.of(context);
    final table = tableOf('invigilators', tt, examName: name, label: 'Invigilators');
    return openPdfPreview(context, title: 'Invigilators', file: 'invigilators.pdf', make: () => examTablesPdf(school: s.name, tables: [table]));
  }

  Future<void> _sitting(BuildContext context, String id) => sheet<void>(context, title: 'A sitting', builder: (c) => SittingSheet(exam: widget.exam, sitting: id));
}

/// One sitting: its time, move it, fix it in place, and who invigilates each class (change or swap).
class SittingSheet extends StatelessWidget {
  const SittingSheet({super.key, required this.exam, required this.sitting});
  final String exam;
  final String sitting;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<ExamTt>(
      tables: const {'exam_sittings', 'exam_duties', 'papers', 'users'},
      query: (db, s) => loadExamTt(db, exam),
      builder: (context, tt) {
        final x = tt.sitting(sitting);
        if (x == null) return const Note('This sitting is gone.', tint: Tint.muted);
        final can = s.access.anywhere('exam_work', 'invigilate');
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${x.paper.gradeName} ${x.paper.title}', style: Ex.heading(size: 18)),
            const SizedBox(height: 4),
            Text('${dateWords(x.date)} · ${timeWords(x)} · ${plural(x.ends - x.starts, 'minute')}', style: Ex.text(size: 14, color: kMuted)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => _move(context, tt, x), icon: const Icon(Icons.event_outlined, size: 18), label: const Text('Move'))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(onPressed: () => _fix(context, x), icon: Icon(x.fixed ? Icons.lock_outline : LucideIcons.lockOpen, size: 18), label: Text(x.fixed ? 'Fixed' : 'Fix'))),
              ],
            ),
            const SizedBox(height: 12),
            for (final d in tt.dutiesOf(x.id))
              Item(
                icon: LucideIcons.doorOpen,
                title: d.streamName,
                meta: [if (d.room != null) 'Room ${d.room}', d.staffName ?? 'No invigilator'].join(' · '),
                trailing: can ? const Icon(Icons.edit_outlined, size: 18, color: kMuted) : null,
                onTap: can ? () => _duty(context, tt, x, d) : null,
              ),
          ],
        );
      },
    );
  }

  XInput _input(SchoolCtx s) {
    final e = s.db.first('SELECT starts, ends FROM exams WHERE id = ?', [bytesOf(exam)])!;
    final plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) as String?);
    return buildInput(s.db, plan, starts: e['starts'] as int, ends: e['ends'] as int, exam: exam);
  }

  Future<void> _move(BuildContext context, ExamTt tt, Sitting x) async {
    final s = School.of(context);
    final plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) as String?);
    final e = s.db.first('SELECT starts, ends FROM exams WHERE id = ?', [bytesOf(exam)])!;
    final dates = examDates(plan, e['starts'] as int, e['ends'] as int);
    final date = await pickOne<int>(context, title: 'Which day?', options: [for (final d in dates) (d, dateWords(d), d == x.date ? 'Now' : null)]);
    if (date == null || !context.mounted) return;
    final slots = slotsOn(plan, date);
    final slot = await pickOne<int>(context, title: 'Which session?', options: [for (final (i, sl) in slots.indexed) (i, '${clock(sl.start)}–${clock(sl.end)}', sl.length < (x.ends - x.starts) ? 'Too short for this paper' : null)]);
    if (slot == null || !context.mounted) return;
    final sl = slots[slot];
    final input = _input(s);
    final now = [for (final y in tt.sittings) XSitting(paper: y.paper.id, date: y.date, starts: y.starts, ends: y.ends, kept: y.fixed)];
    final starts = sl.start, ends = starts + (x.ends - x.starts);
    final notes = checkMove(input, now, x.paper.id, date, starts, ends);
    final bad = notes.where((n) => n.problem).toList();
    if (bad.isNotEmpty) {
      await confirm(context, title: 'It cannot go there', body: bad.map((n) => '${n.words}${n.help == null ? '' : ' ${n.help}'}').join('\n\n'), yes: 'OK', no: 'Close');
      return;
    }
    if (notes.isNotEmpty) {
      final ok = await confirm(context, title: 'It goes against a rule', body: notes.map((n) => n.words).join('\n'), yes: 'Move it anyway');
      if (!ok) return;
    }
    final fixed = true;
    s.sync.act(
      'exam_work',
      'move',
      ExamWorkMove(sitting: bytesOf(x.id), day: Int64(date), starts: Int64(starts), ends: Int64(ends), fixed: fixed),
      what: 'Move ${x.paper.title}',
      local: (l) {
        l.put('exam_sittings', {'id': bytesOf(x.id), 'day': date, 'starts': starts, 'ends': ends, 'fixed': 1, 'updated': DateTime.now().millisecondsSinceEpoch});
        l.put('papers', {'id': bytesOf(x.paper.id), 'date': date});
      },
    );
    done('Moved. It stays where you put it when the exam timetable is made again.', offline: !s.sync.online);
  }

  void _fix(BuildContext context, Sitting x) {
    final s = School.of(context);
    s.sync.act(
      'exam_work',
      'move',
      ExamWorkMove(sitting: bytesOf(x.id), day: Int64(x.date), starts: Int64(x.starts), ends: Int64(x.ends), fixed: !x.fixed),
      what: '${x.fixed ? 'Let go of' : 'Fix'} ${x.paper.title}',
      local: (l) => l.put('exam_sittings', {'id': bytesOf(x.id), 'fixed': x.fixed ? 0 : 1, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    toast(x.fixed ? 'It may move when the exam timetable is made again.' : 'It stays here when the exam timetable is made again.');
  }

  /// Change the invigilator of a class, or swap with another: the people who are free are offered, with why the others are not.
  Future<void> _duty(BuildContext context, ExamTt tt, Sitting x, Duty d) async {
    final s = School.of(context);
    final plan = ExamPlan.decode(s.db.value('SELECT plan FROM exam_setups WHERE exam = ?', [bytesOf(exam)]) as String?);
    final input = _input(s);
    final names = {for (final p in staffPool(s.db)) p.$1: p.$2};
    final pool = input.staff;
    String? why(XStaff w) {
      if (w.away.contains(x.date)) return 'Away that day';
      for (final (y, e) in tt.ofStaff(w.id)) {
        if (y.date == x.date && y.starts < x.ends && x.starts < y.ends && !(y.id == x.id && e.stream == d.stream)) return 'Invigilates ${e.streamName} then';
      }
      for (final b in input.busy) {
        if (b.staff.contains(w.id) && b.at(x.date, x.starts, x.ends)) return 'Invigilates ${b.exam} then';
      }
      return null;
    }

    final options = <(String, String, String?)>[
      ('none', 'Nobody', null),
      for (final w in pool)
        (
          w.id,
          w.name,
          why(w) ?? (w.teaches.contains('${d.stream}|${x.paper.subject}') ? 'Teaches this subject to the class' : (w.lessons.isNotEmpty && _hasLesson(w, x) ? 'Has lessons then' : (w.id == d.staff ? 'Now' : null))),
        ),
      ('swap', 'Swap with another class…', null),
    ];
    final pick = await pickOne<String>(context, title: 'Invigilator for ${d.streamName}', options: options);
    if (pick == null || !context.mounted) return;
    if (pick == 'swap') return _swap(context, tt, x, d);
    if (pick != 'none') {
      final w = pool.firstWhere((p) => p.id == pick);
      final reason = why(w);
      if (reason != null) return toast('${names[pick] ?? w.name}: $reason.', bad: true);
    }
    s.sync.act(
      'exam_work',
      'invigilate',
      ExamWorkInvigilate(sitting: bytesOf(x.id), stream: bytesOf(d.stream), invigilator: pick == 'none' ? null : bytesOf(pick), room: d.room),
      what: 'Change the invigilator of ${d.streamName}',
      local: (l) => l.put('exam_duties', {'sitting': bytesOf(x.id), 'stream': bytesOf(d.stream), 'invigilator': pick == 'none' ? null : bytesOf(pick), 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    plan.fixed.clear();
    done('Saved.', offline: !s.sync.online);
  }

  bool _hasLesson(XStaff w, Sitting x) {
    final wd = DateTime.fromMillisecondsSinceEpoch(x.date, isUtc: true).weekday;
    return (w.lessons[wd] ?? const <(int, int)>[]).any((l) => l.$1 < x.ends && x.starts < l.$2);
  }

  Future<void> _swap(BuildContext context, ExamTt tt, Sitting x, Duty d) async {
    final s = School.of(context);
    // another duty with an invigilator, whose person would be free here and whose class would be free for ours
    final choices = <(String, String, String?)>[];
    final byKey = <String, (Sitting, Duty)>{};
    for (final y in tt.sittings) {
      for (final e in tt.dutiesOf(y.id)) {
        if (e.staff == null || (y.id == x.id && e.stream == d.stream) || e.staff == d.staff) continue;
        final key = '${y.id}|${e.stream}';
        byKey[key] = (y, e);
        choices.add((key, '${e.streamName} · ${y.paper.title}', '${e.staffName} · ${dateWords(y.date)} ${timeWords(y)}'));
      }
    }
    if (choices.isEmpty) return toast('There is no other duty to swap with.', bad: true);
    final pick = await pickOne<String>(context, title: 'Swap with', options: choices);
    if (pick == null) return;
    final (y, e) = byKey[pick]!;
    s.sync.act(
      'exam_work',
      'swap',
      ExamWorkSwap(sitting: bytesOf(x.id), stream: bytesOf(d.stream), other: bytesOf(y.id), otherStream: bytesOf(e.stream)),
      what: 'Swap two invigilators',
      local: (l) {
        final now = DateTime.now().millisecondsSinceEpoch;
        l.put('exam_duties', {'sitting': bytesOf(x.id), 'stream': bytesOf(d.stream), 'invigilator': bytesOf(e.staff!), 'updated': now});
        l.put('exam_duties', {'sitting': bytesOf(y.id), 'stream': bytesOf(e.stream), 'invigilator': d.staff == null ? null : bytesOf(d.staff!), 'updated': now});
      },
    );
    done('Swapped.', offline: !s.sync.online);
  }
}

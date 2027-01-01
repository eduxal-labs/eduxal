// A consolidated exam or a year average: its page (what it is made of, how it counts, how many marks are worked out, what has changed since), and the marks by class with the
// parts of each mark and, where the school keeps the marks itself, the way to type them. Nothing is sat, so there are no papers and no exam timetable.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../analytics/ui/analysis_page.dart' show openAnalysis;
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/exam_marks.dart' show deleteExamNow;
import '../screens/office_b_common.dart' show Field, sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'blend_import.dart';
import 'blend_setup.dart';
import 'exam_data.dart';
import 'new_exam.dart' show openExam;
import 'switch_kind.dart';
import 'types_data.dart';
import 'types_ui.dart';

class _View {
  _View(this.e, this.rule, this.sources, this.marks, this.term);
  final Map<String, Object?>? e;
  final ExamRule? rule;
  final List<Source> sources;
  final Map<String, MarkRow> marks;
  final String term;
}

class BlendExamPage extends StatelessWidget {
  const BlendExamPage({super.key, required this.exam});
  final String exam;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<_View>(
      tables: const {'exams', 'exam_rules', 'exam_sources', 'exam_marks', 'terms', 'placements', 'streams', 'users'},
      query: (db, s) {
        final e = db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(exam)]);
        final term = e == null ? '' : ((db.value('SELECT name FROM terms WHERE id = ?', [e['term']]) as String?) ?? '');
        return _View(e, ruleOf(db, exam), sourcesOf(db, exam), marksOf(db, exam), term);
      },
      builder: (context, v) {
        final e = v.e;
        if (e == null) return const DrillPage(title: 'Exam', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        final a = s.access;
        final type = examTypeOf(e), kind = (e['kind'] as int?) ?? kindAutomatic, status = ((e['status'] as int?) ?? 3).clamp(0, 4);
        final finished = status >= 4, kept = kind == kindKept;
        final name = (e['name'] as String?) ?? 'Exam';
        final marks = v.marks.values.toList();
        final counted = marks.where((m) => m.mark != null).length;
        final typed = marks.where((m) => m.changed).length;
        final differs = marks.where((m) => m.differs).length;
        final little = marks.where((m) => m.little && m.mark == null).length;
        final canType = kept && a.anywhere('exam_work', 'mark');
        final canSet = a.anywhere('exam_work', 'sources') && !finished;
        final canRework = a.anywhere('exam_work', 'rework');
        final classes = classesOfMarks(s.db, marks);
        return DetailPage(
          kind: 'Exam',
          hero: DetailHero(
            leading: HeroIcon(type == typeYear ? Icons.calendar_month_outlined : Icons.layers_outlined),
            title: name,
            subtitle: '${typeName(type)} · ${v.term}',
            lines: [Text(keepingShort(type, kind), style: Ex.text(size: 13, color: kMuted))],
            chips: [
              ToneChip(finished ? 'Finished' : (kept ? 'You keep the marks' : 'Follows its exams'), tone: finished ? Tone.ok : Tone.info),
              if (kept) const ToneChip('Marks kept here', tone: Tone.wait),
            ],
            closeRoom: false,
          ),
          attention: [
            if (v.sources.isEmpty && kept) (text: 'No exams chosen: you type the marks yourselves. Choose exams to start with worked out marks.', tone: Tone.wait),
            if (differs > 0 && !finished && kept) (text: '${plural(differs, 'mark')} ${differs == 1 ? 'differs' : 'differ'} from what the exams give now', tone: Tone.wait),
            if (differs > 0 && finished) (text: '${plural(differs, 'mark')} in the exams ${differs == 1 ? 'has' : 'have'} changed since this was finished. ${differs == 1 ? 'It stays' : 'They stay'} as ${differs == 1 ? 'it is' : 'they are'} until you work ${differs == 1 ? 'it' : 'them'} out again.', tone: Tone.wait),
          ],
          actions: [
            if (marks.isNotEmpty || canType) Tip(icon: Icons.fact_check_outlined, label: canType ? 'Marks' : 'See marks', primary: true, onPressed: () => go(context, BlendMarksPage(exam: exam))),
            if (counted > 0) Tip(icon: LucideIcons.chartLine, label: 'Analysis', onPressed: () => openAnalysis(context, exam: exam)),
            if (canType) Tip(icon: LucideIcons.clipboardPaste, label: 'Paste or import', onPressed: () => go(context, BlendImportPage(exam: exam))),
            if (canSet) Tip(icon: Icons.tune, label: 'Set up', onPressed: () => go(context, BlendSetupPage(exam: exam))),
            if (canRework && v.sources.isNotEmpty && (differs > 0 || finished)) Tip(icon: Icons.replay_outlined, label: 'Work out again', onPressed: () => _rework(context, name, typed)),
            if (a.anywhere('exams', 'publish') && !finished) Tip(icon: Icons.check_circle_outline, label: 'Finish', onPressed: () => _finish(context, name)),
            if (a.anywhere('exams', 'delete') && !finished) Tip(icon: Icons.delete_outline, label: 'Delete', danger: true, onPressed: () => _delete(context, name)),
          ],
          facts: [
            KeyFact('Marks', '$counted', tone: counted > 0 ? Tone.ok : null),
            KeyFact('Exams', '${v.sources.length}'),
            if (kept) KeyFact('Typed by you', '$typed', tone: typed > 0 ? Tone.info : null),
            KeyFact('Too little', '$little', tone: little > 0 ? Tone.wait : null),
          ],
          details: [
            ('Type', typeName(type)),
            ('Term', v.term),
            ('Missing marks', v.rule == null ? '—' : (v.rule!.missing == missingAll ? 'Every mark is needed' : 'Scaled up; at least ${v.rule!.least}% there')),
            ('State', finished ? 'Finished' : 'Open'),
          ],
          children: [
            Group(
              title: type == typeYear ? 'The exam of each term' : 'Made of',
              top: 18,
              count: v.sources.length,
              empty: 'No exams chosen.',
              children: [
                for (final src in v.sources)
                  Item(
                    icon: Icons.description_outlined,
                    title: examNameOf(s.db, src.exam),
                    meta: _sourceMeta(s.db, src.exam),
                    right: '${weightText(src.weight)}%',
                    rightTint: Tint.ink,
                    onTap: () => openExam(context, src.exam),
                  ),
              ],
            ),
            Group(
              title: 'Marks by class',
              top: 22,
              empty: 'No marks yet. They appear when the exams it is made of have results.',
              children: [
                for (final c in classes)
                  Item(
                    icon: Icons.groups_outlined,
                    title: c.name,
                    meta: '${plural(c.students, 'student')} with marks${c.typed > 0 ? ' · ${c.typed} typed' : ''}',
                    onTap: () => go(context, BlendMarksPage(exam: exam, stream: c.id)),
                  ),
              ],
            ),
            DependentsCard(exam: exam),
            const SizedBox(height: 14),
            Note(keepingWords(type, kind), tint: Tint.muted),
            const SizedBox(height: 10),
            Note(
              finished
                  ? 'Finished: the marks stay as they are, even when an exam they come from changes. Report cards are published from Exams and reports.'
                  : (kept
                        ? 'The marks stay as they are when an exam they come from changes; the page shows what the exams give now beside them. Report cards are published from Exams and reports.'
                        : 'The marks follow the exams until you finish. Report cards are published from Exams and reports.'),
              tint: Tint.muted,
            ),
            if (a.anywhere('exam_work', 'switch') && !finished) Padding(padding: const EdgeInsets.only(top: 14), child: SwitchKindRow(exam: exam)),
          ],
        );
      },
    );
  }

  static String _sourceMeta(Db db, String id) {
    final e = db.first('SELECT t.name AS term, e.type, e.status, e.starts FROM exams e LEFT JOIN terms t ON t.id = e.term WHERE e.id = ?', [bytesOf(id)]);
    if (e == null) return 'No longer here';
    final t = examTypeOf(e);
    return [(e['term'] as String?) ?? '', if (t != typeWritten) typeName(t).toLowerCase(), if (((e['status'] as int?) ?? 0) >= 4) 'finished'].where((x) => x.isNotEmpty).join(' · ');
  }

  Future<void> _finish(BuildContext context, String name) async {
    final s = School.of(context);
    final ok = await confirm(context, title: 'Finish $name?', body: 'From now on its marks stay as they are, even when an exam they come from changes. You can work them out again yourself. Report cards are published separately.', yes: 'Finish');
    if (!ok) return;
    s.sync.act('exams', 'publish', ExamsPublish(id: bytesOf(exam)), what: 'Finish $name', local: (l) => l.put('exams', {'id': bytesOf(exam), 'status': 4, 'updated': DateTime.now().millisecondsSinceEpoch}));
    done('$name is finished.', offline: !s.sync.online);
  }

  Future<void> _rework(BuildContext context, String name, int typed) async {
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

  Future<void> _delete(BuildContext context, String name) async {
    final s = School.of(context);
    final deps = dependentsWords(s.db, exam);
    if (deps != null) {
      await confirm(context, title: 'It cannot be deleted', body: '$name is used by other exams. $deps Take it out of them first.', yes: 'OK', no: 'Close');
      return;
    }
    if (!await confirm(context, title: 'Delete $name?', body: 'Its marks and reports go too.', yes: 'Delete', danger: true)) return;
    deleteExamNow(s, bytesOf(exam), name);
    done('$name deleted.', offline: !s.sync.online);
    if (context.mounted) Navigator.of(context).maybePop();
  }
}

class MarkClass {
  const MarkClass(this.id, this.name, this.students, this.typed);
  final String id;
  final String name;
  final int students;
  final int typed;
}

/// The open classes whose students have marks in this exam.
List<MarkClass> classesOfMarks(Db db, List<MarkRow> marks) {
  final who = <String, int>{};
  final typed = <String, int>{};
  for (final m in marks) {
    who.putIfAbsent(m.student, () => 0);
    if (m.changed) typed[m.student] = (typed[m.student] ?? 0) + 1;
  }
  final out = <MarkClass>[];
  for (final c in classesWithStudents(db)) {
    final kids = [for (final k in classStudents(db, c.id)) if (who.containsKey(k.id)) k.id];
    if (kids.isEmpty) continue;
    out.add(MarkClass(c.id, c.name, kids.length, kids.fold<int>(0, (n, k) => n + (typed[k] ?? 0))));
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------------------------------------

/// The marks of a consolidated exam or a year average, students down and subjects across; a mark opens its parts (and, where the school keeps the marks, the way to change it).
class BlendMarksPage extends StatefulWidget {
  const BlendMarksPage({super.key, required this.exam, this.stream});
  final String exam;
  final String? stream;

  @override
  State<BlendMarksPage> createState() => _BlendMarksPageState();
}

class _BlendMarksPageState extends State<BlendMarksPage> {
  String? _stream;

  @override
  void initState() {
    super.initState();
    _stream = widget.stream;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, Map<String, MarkRow>, Map<String, String>)>(
      tables: const {'exams', 'exam_marks', 'placements', 'students', 'subjects', 'users'},
      query: (db, s) => (db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam)]), marksOf(db, widget.exam), staffNames(db)),
      builder: (context, v) {
        final (e, marks, staff) = v;
        if (e == null) return const DrillPage(title: 'Marks', children: [SizedBox(height: 16), Note('This exam is no longer on this device.', tint: Tint.muted)]);
        final classes = classesOfMarks(s.db, marks.values.toList());
        final stream = classes.any((c) => c.id == _stream) ? _stream : classes.firstOrNull?.id;
        final kids = stream == null ? <XmStudent>[] : [for (final k in classStudents(s.db, stream)) if (marks.values.any((m) => m.student == k.id)) k];
        final subjectIds = <String>{for (final m in marks.values) if (kids.any((k) => k.id == m.student)) m.subject};
        final subjects = [
          for (final r in s.db.select('SELECT id, name FROM subjects ORDER BY position, name'))
            if (subjectIds.contains(hexOf(r['id']))) (hexOf(r['id']), (r['name'] as String?) ?? 'Subject'),
        ];
        final kept = ((e['kind'] as int?) ?? kindAutomatic) == kindKept;
        final canType = kept && s.access.anywhere('exam_work', 'mark');
        final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
        final nameW = 132.0 * scale.clamp(1.0, 1.6), cellW = 108.0 * scale.clamp(1.0, 1.6), rowH = 52.0 * (scale > 1.3 ? 1.5 : 1.0);
        return DrillPage(
          title: (e['name'] as String?) ?? 'Marks', named: true,
          subtitle: 'Marks by class',
          actions: [if (canType) Tip(icon: LucideIcons.clipboardPaste, label: 'Paste', hint: 'Paste or import marks', onPressed: () => go(context, BlendImportPage(exam: widget.exam)))],
          children: [
            if (classes.isEmpty) const Note('No marks yet. They appear when the exams this one is made of have results.', tint: Tint.muted),
            if (classes.isNotEmpty) ExSelect<String>(label: 'Class', choices: [for (final c in classes) ExChoice(c.id, c.name)], value: stream, onChanged: (x) => setState(() => _stream = x)),
            const SizedBox(height: 14),
            if (kids.isNotEmpty)
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kCardBorder)),
                child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: nameW, height: rowH),
                        for (final sub in subjects)
                          Container(
                            width: cellW,
                            height: rowH,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(sub.$2, maxLines: 3, overflow: TextOverflow.ellipsis, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: kBody)),
                          ),
                      ],
                    ),
                    for (final k in kids)
                      Row(
                        children: [
                          Container(
                            width: nameW,
                            height: rowH,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
                            child: Text(k.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ex.text(size: 13.5, weight: FontWeight.w600)),
                          ),
                          for (final sub in subjects)
                            () {
                              final m = marks['${k.id}|${sub.$1}'];
                              return Semantics(
                                button: m != null,
                                label: '${k.name}, ${sub.$2}: ${m == null ? 'no mark' : (m.mark == null ? 'no mark, ${markWhy(m, supplementary: false).toLowerCase()}' : markText(m.mark))}',
                                excludeSemantics: true,
                                child: InkWell(
                                  onTap: m == null && !canType ? null : () => _open(context, k, sub, m, staff, canType, ((e['status'] as int?) ?? 3) >= 4),
                                  child: Container(
                                    width: cellW,
                                    height: rowH,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: m == null ? Ex.paper2 : (m.changed ? Ex.infoSoft : (m.little ? Ex.amberSoft : null)),
                                      border: const Border(top: BorderSide(color: kLine), left: BorderSide(color: kLine)),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(m == null || m.mark == null ? '·' : markText(m.mark), style: Ex.text(size: 14, weight: FontWeight.w600, color: m == null ? Ex.faint : Ex.ink)),
                                        if (m != null && (m.changed || m.scaled || m.little || m.differs))
                                          Text(m.changed ? 'typed' : (m.little ? 'too little' : (m.scaled ? 'scaled' : 'changed')), style: Ex.text(size: 10.5, color: m.changed ? Ex.ink : Ex.amberInk)),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }(),
                        ],
                      ),
                  ],
                ),
              ),
              ),
            const SizedBox(height: 14),
            Text(
              canType
                  ? 'Tap a mark to see how it was worked out, or to type your own. "typed" is a mark you changed: the page keeps what the exams give beside it, and who changed it.'
                  : 'Tap a mark to see how it was worked out. "scaled" means a mark was missing and the others were scaled up; "too little" means too little was there to count.',
              style: Ex.text(size: 12.5, color: kMuted),
            ),
          ],
        );
      },
    );
  }

  Future<void> _open(BuildContext context, XmStudent k, (String, String) sub, MarkRow? m, Map<String, String> staff, bool canType, bool finished) async {
    await sheet<void>(
      context,
      title: k.name,
      builder: (c) => MarkSheet(exam: widget.exam, student: k.id, subject: sub.$1, subjectName: sub.$2, mark: m, staff: staff, canType: canType, finished: finished),
    );
  }
}

/// One mark: what counts, what the exams give, each part with its weight, who changed it and the history; and where the school keeps the marks, a field to type its own.
class MarkSheet extends StatefulWidget {
  const MarkSheet({super.key, required this.exam, required this.student, required this.subject, required this.subjectName, required this.mark, required this.staff, required this.canType, required this.finished});
  final String exam;
  final String student;
  final String subject;
  final String subjectName;
  final MarkRow? mark;
  final Map<String, String> staff;
  final bool canType;
  final bool finished;

  @override
  State<MarkSheet> createState() => _MarkSheetState();
}

class _MarkSheetState extends State<MarkSheet> {
  late final _own = TextEditingController(text: widget.mark?.mark == null ? '' : weightText(widget.mark!.mark!));
  String? _error;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  void _send(int? mark) {
    final s = School.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final m = widget.mark;
    s.sync.act(
      'exam_work',
      'mark',
      ExamWorkMark(exam: bytesOf(widget.exam), marks: [ExamWorkMark_MarksItem(student: bytesOf(widget.student), subject: bytesOf(widget.subject), mark: mark == null ? null : Int64(mark))]),
      what: 'Change a mark',
      local: (l) {
        final next = mark ?? m?.worked;
        l.put('exam_marks', {
          'exam': bytesOf(widget.exam),
          'student': bytesOf(widget.student),
          'subject': bytesOf(widget.subject),
          'mark': next,
          'changed': mark != null && mark != m?.worked ? 1 : 0,
          'staff': s.meBytes,
          'at': now,
          'changes': (m?.changes ?? 0) + 1,
          'updated': now,
          if (m == null) 'flags': 0,
        });
      },
    );
    done(mark == null ? 'The worked out mark counts again.' : 'Mark saved.', offline: !s.sync.online);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final m = widget.mark;
    final db = s.db;
    final log = db.hasTable('exam_mark_log') ? db.select('SELECT before, after, why, staff, at FROM exam_mark_log WHERE exam = ? AND student = ? AND subject = ? ORDER BY at DESC', [bytesOf(widget.exam), bytesOf(widget.student), bytesOf(widget.subject)]) : const <Map<String, Object?>>[];
    String who(Object? u) => u == null ? 'Someone' : (widget.staff[hexOf(u)] ?? 'Someone');
    String when(int? ms) => ms == null ? '' : dayTimeWords(DateTime.fromMillisecondsSinceEpoch(ms));
    final why = const {1: 'typed', 2: 'imported', 3: 'worked out again'};
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.subjectName, style: Ex.text(size: 14, color: kMuted)),
        const SizedBox(height: 8),
        Text(m?.mark == null ? 'No mark' : markText(m!.mark), style: Ex.heading(size: 24)),
        if (m != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(markWhy(m, supplementary: false), style: Ex.text(size: 13.5, color: kMuted))),
        if (m != null && m.changed) ...[
          const SizedBox(height: 10),
          KeyFacts([KeyFact('Counts', markText(m.mark)), KeyFact('The exams give', markText(m.worked))]),
          Padding(padding: const EdgeInsets.only(top: 6), child: Text('Changed by ${who(m.staff)} on ${when(m.at)}.', style: Ex.text(size: 13.5, color: kMuted))),
        ] else if (m != null && m.differs) ...[
          const SizedBox(height: 10),
          KeyFacts([KeyFact('Counts', markText(m.mark)), KeyFact('The exams give now', markText(m.worked))]),
        ],
        if (m != null && m.parts.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Made of', style: Ex.heading(size: 15)),
          for (final p in m.parts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text('${examNameOf(db, p.source)}${p.via == null ? '' : ' (after ${examNameOf(db, p.via!)})'}', style: Ex.text(size: 14))),
                  const SizedBox(width: 8),
                  Text('${p.mark == null ? 'no mark' : markText(p.mark)} × ${weightText(p.weight)}%', style: Ex.text(size: 14, weight: FontWeight.w600)),
                ],
              ),
            ),
        ],
        if (log.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('History', style: Ex.heading(size: 15)),
          for (final l in log)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('${markText(l['before'] as int?)} → ${markText(l['after'] as int?)} · ${why[l['why']] ?? 'changed'} by ${who(l['staff'])} · ${when(l['at'] as int?)}', style: Ex.text(size: 13.5)),
            ),
        ],
        if (widget.canType) ...[
          const SizedBox(height: 16),
          if (widget.finished) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('This exam is finished. A change is written in the history, with who made it.', style: Ex.text(size: 13, color: kMuted))),
          Field(
            label: 'Your mark, in percent',
            child: ExTextField(
              key: const ValueKey('own-mark'),
              controller: _own,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: 'For example: 72.5', suffixText: '%', counterText: ''),
              maxLength: 6,
              onChanged: (_) => setState(() => _error = null),
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_error!, style: Ex.text(size: 13, color: Ex.redInk))),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () {
              final v = parseWeight(_own.text);
              if (v == null) return setState(() => _error = 'Type a mark between 0 and 100.');
              _send(v);
            },
            child: const Text('Save my mark'),
          ),
          if (m != null && (m.changed || m.worked != m.mark)) ...[
            const SizedBox(height: 8),
            OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => _send(null), child: const Text('Use what the exams give')),
          ],
        ],
      ],
    );
  }
}

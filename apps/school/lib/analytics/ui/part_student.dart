// One student over all their exams: a line, each subject against the class, strongest and weakest, change, topics to work on, what a goal
// needs (try one on the page), and a careful forecast with how sure it is. Staff see it from the marks; a family sees only what the report
// cards say, in kind words, with no one else's numbers.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../attendance.dart';
import '../engine.dart';
import '../insights.dart';
import '../model.dart';
import '../student.dart';
import '../value.dart';
import 'common.dart';
import 'env.dart';

class StudentPart extends StatelessWidget {
  const StudentPart(this.env, {super.key});
  final Env env;

  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final gid = sel.grade;
    if (gid == null) return const SizedBox.shrink();
    final classes = [for (final k in c.classes(gid)) if (c.reach.seesClass(k.id) && (sel.cls == null || k.id == sel.cls)) k];
    final list = [
      for (final k in classes)
        for (final id in c.ds.currentMembers(k.id))
          if (c.ds.student(id) != null) (c.ds.student(id)!, k),
    ]..sort((a, b) => a.$1.name.compareTo(b.$1.name));
    final chosen = sel.student != null && list.any((x) => x.$1.id == sel.student) ? sel.student : null;
    final v = Viz.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        if (sel.cls == null && classes.length > 1)
          Note('Showing the students of all ${classes.length} classes. Choose a class above to shorten the list.', tint: Tint.muted),
        const SizedBox(height: 10),
        ExSelect<String>(
          label: 'Student',
          value: chosen,
          hint: 'Choose a student',
          choices: [for (final x in list) ExChoice(x.$1.id, x.$1.name, hint: classes.length > 1 ? x.$2.name : null)],
          onChanged: (id) => env.to((s) => s.copy(student: id)),
        ),
        if (chosen == null)
          Padding(padding: const EdgeInsets.only(top: 16), child: Text(list.isEmpty ? 'No students to show.' : 'Choose a student to see how they have done over the exams.', style: Ex.text(size: 14, color: v.muted)))
        else ...[
          if (_aside(c, sel.exam, gid, chosen) case final words?) Padding(padding: const EdgeInsets.only(top: 14), child: Note(words, tint: Tint.teal)),
          StudentPanel(
            key: ValueKey('panel$chosen'),
            c: c,
            student: chosen,
            history: historyUpTo(staffHistory(c.lens, chosen), sel.exam == null ? null : c.ds.exam(sel.exam!)),
            staff: true,
          ),
        ],
      ],
    );
  }
}

/// The result of an exam that is not on the line over time (it is made out of the exams on it, or is a second chance), in words; null for the others.
String? _aside(Ctx c, String? exam, String grade, String student) {
  final e = exam == null ? null : c.ds.exam(exam);
  if (e == null || c.ds.countsAlone(e)) return null;
  final g = c.lens.grade(exam!, grade);
  final s = g?.byStudent[student];
  final title = c.ds.examTitle(e);
  if (g == null || s == null) return '$title has no mark of this student. Below is how they did in the exams they sat.';
  if (e.second) {
    final rows = [for (final r in secondChance(c.ds, g).rows) if (r.student == student) r];
    return '$title: ${[for (final r in rows) '${c.name(r.subject)} first ${r.first == null ? 'none' : pc(r.first, digits: 1)}, second ${r.second == null ? (r.absent ? 'absent' : 'not in yet') : pc(r.second, digits: 1)}'].join('; ')}. The first marks are the ones in the line over time below.';
  }
  if (s.mean == null) return '$title could not be worked out for this student: too little is there. Below is how they did in the exams they sat.';
  return '$title: mean ${pc(s.mean, digits: 1)}${s.band == null ? '' : ', ${s.band!.label}'}${s.rank == null ? '' : ', position ${s.rank} of ${s.cohort}'}. It is worked out from exams below, so it is not one more point in the line over time.';
}

/// A family's page: their own child, from the report cards that were published.
class FamilyAnalysis extends StatelessWidget {
  const FamilyAnalysis({super.key, required this.c, required this.student});
  final Ctx c;
  final String student;
  @override
  Widget build(BuildContext context) => StudentPanel(c: c, student: student, history: familyHistory(c.ds, student), staff: false);
}

class StudentPanel extends StatefulWidget {
  const StudentPanel({super.key, required this.c, required this.student, required this.history, required this.staff});
  final Ctx c;
  final String student;
  final List<HistoryPoint> history;
  final bool staff;
  @override
  State<StudentPanel> createState() => _StudentPanelState();
}

class _StudentPanelState extends State<StudentPanel> {
  double? _goal;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final v = Viz.of(context);
    final st = c.ds.student(widget.student);
    final first = (st?.name ?? 'The student').split(' ').first;
    final p = profileOf(widget.history);
    final last = p.latest;
    if (last == null || last.mean == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Note(widget.staff ? 'No marks for $first yet.' : 'The first report card of $first will show here once it is published.', tint: Tint.muted),
      );
    }
    final means = [for (final x in p.points) if (x.mean != null) x.mean!];
    final f = forecast(means);
    final scale = c.ds.scaleOf(last.grade.id);
    final attendance = _presence(c, last);
    final topics = _topicsToWork(c, widget.student, last.grade.id);
    final sentences = studentInsights(widget.history, first, staff: widget.staff, title: c.ds.examTitle, topicsToWork: [for (final t in topics) t.$1]);
    final goal = _goal ?? ((last.mean! / 100) + 5).clamp(0, 100).toDouble();
    final plan = planGoal(last.mean!, {for (final e in last.subjects.entries) e.key: e.value}, (goal * 100).round());
    final next = scale.find((goal * 100).round());
    final cls = widget.staff ? c.ds.cls(c.ds.classOf(widget.student, last.grade.id) ?? '') : null;
    final labels = [for (final x in p.points) c.ds.examTitle(x.exam)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(st?.name ?? '', style: Ex.heading(size: 22, color: v.ink)),
                  Text([?cls?.name, c.ds.examTitle(last.exam)].join(' · '), style: Ex.text(size: 13.5, color: v.muted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FigureGrid([
          Figure(
            label: 'Mean in ${c.ds.examTitle(last.exam)}',
            value: pc(last.mean, digits: 1),
            change: p.change,
            note: [?last.bandLabel, if (last.rank != null && last.cohort != null) 'Position ${last.rank} of ${last.cohort}'].join(' · '),
            fig: Fig('Mean', pc(last.mean, digits: 1), [
              'The mean of ${last.subjects.length} subject scores in ${c.ds.examTitle(last.exam)}.',
              if (p.points.length > 1) 'The exam before, ${c.ds.examTitle(p.points[p.points.length - 2].exam)}: ${pc(p.points[p.points.length - 2].mean, digits: 1)}.',
              if (widget.staff && last.classMean != null) 'The class\'s mean: ${pc(last.classMean, digits: 1)}.',
              if (last.missing > 0 || last.absent > 0) '${last.absent} papers absent, ${last.missing} marks missing: left out, not counted as 0.',
            ]),
          ),
          if (p.strongest != null)
            Figure(label: 'Strongest', value: p.strongest!.name, note: pc(p.strongest!.score, digits: 1), words: true),
          if (p.weakest != null) Figure(label: widget.staff ? 'Weakest' : 'Needs most practice', value: p.weakest!.name, note: pc(p.weakest!.score, digits: 1), words: true),
          if (attendance != null && attendance.days > 0)
            Figure(
              label: 'Attendance',
              value: '${attendance.pct}%',
              note: attendance.away == 0 ? 'Every school day this term' : '${attendance.away} ${attendance.away == 1 ? 'day' : 'days'} away of ${attendance.days}',
              fig: Fig('Attendance beside results', '${attendance.pct}%', ['School days of the term up to the end of ${c.ds.examTitle(last.exam)}: ${attendance.days}.', 'Days away (absent, sick or excused): ${attendance.away}.', 'Mean in ${c.ds.examTitle(last.exam)}: ${pc(last.mean, digits: 1)}.']),
            ),
        ]),
        if (sentences.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (final i in sentences.take(widget.staff ? 5 : 4)) Padding(padding: const EdgeInsets.only(bottom: 8), child: SentenceCard(i)),
        ],
        Block(
          title: 'All exams over time',
          about: widget.staff ? 'The mean of each exam${last.classMean == null ? '' : ', with the class\'s mean'}${f == null ? '' : ' and a forecast for the next exam'}.' : 'The mean of each exam${f == null ? '' : ', and a forecast for the next one'}.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LineChart(
                labels: [...labels, if (f != null) 'Next'],
                series: [
                  LineSeries(first, [for (final x in p.points) x.mean == null ? null : x.mean! / 100, if (f != null) f.expected / 100], dashedFrom: f == null ? null : p.points.length),
                  if (widget.staff && p.points.any((x) => x.classMean != null))
                    LineSeries('Class mean', [for (final x in p.points) x.classMean == null ? null : x.classMean! / 100], color: v.other, dashed: true, mark: Mark.square, label: false),
                ],
                goal: _goal,
                goalLabel: _goal == null ? null : 'Goal ${_goal!.round()}%',
                rangeAt: f == null ? null : p.points.length,
                range: f == null ? null : (f.low / 100, f.high / 100),
                yTitle: 'Mean, %',
                xTitle: 'Exam',
                summary: '$first\'s mean in each exam: ${[for (final x in p.points) '${c.ds.examTitle(x.exam)} ${pc(x.mean)}'].join(', ')}.${f == null ? '' : ' Forecast for the next exam between ${pc(f.low)} and ${pc(f.high)}.'}',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  _Key(v.main, '● $first'),
                  if (widget.staff && p.points.any((x) => x.classMean != null)) _Key(v.other, '■ Class mean (dashed)'),
                  if (f != null) _Key(v.main, '○ Forecast, with its range'),
                ],
              ),
              if (f == null) const Caption('A forecast needs at least 3 exams. It will show here after the third.') else Caption('Between ${pc(f.low)} and ${pc(f.high)} at the next exam, most likely about ${pc(f.expected)}: ${f.sureWords}. Only part of the trend is carried forward and the range is wide while there are few exams.'),
            ],
          ),
        ),
        Block(
          title: widget.staff ? 'Each subject against the class' : 'Each subject now',
          about: widget.staff ? 'The bar is $first; the ◆ is the class mean in that subject.' : 'The bar is the score; the ◆ is the score in the exam before.',
          child: HBars(
            rows: [
              for (final s in p.subjects)
                BarRow(
                  s.name,
                  s.score / 100,
                  sub: [
                    if (s.band != null) 'Grade ${s.band}',
                    if (widget.staff && s.vsClass != null) '${signed(s.vsClass, digits: 1)} against the class',
                    if (s.change != null) '${signed(s.change, digits: 1)} since the exam before',
                  ].join(' · '),
                  note: pc(s.score, digits: 1),
                  before: widget.staff ? (last.classSubjects[s.key] == null ? null : last.classSubjects[s.key]! / 100) : (s.change == null ? null : (s.score - s.change!) / 100),
                ),
            ],
            beforeLabel: widget.staff ? 'Class mean' : 'Exam before',
            summary: 'Subjects of $first: ${p.subjects.map((s) => '${s.name} ${pc(s.score)}').join(', ')}.',
          ),
        ),
        if (p.points.length > 1)
          Block(
            title: 'Every subject, every exam',
            about: 'Score in percent. A dash is no mark.',
            child: ValueGrid(
              columns: labels,
              rows: [for (final s in p.subjects) (s.name, [for (final x in s.series) x == null ? null : x / 100])],
              summary: 'Each subject in each exam.',
            ),
          ),
        if (topics.isNotEmpty)
          Block(
            title: 'Topics to work on',
            about: 'Topics where under half is mastered from the student\'s work so far.',
            child: Column(children: [for (final t in topics.take(8)) Item(icon: LucideIcons.bookOpen, tint: Tint.amber, title: t.$1, meta: '${t.$3}% mastered${t.$2.isEmpty ? '' : ' · ${t.$2}'}')]),
          ),
        Block(
          title: 'What a goal needs',
          about: 'Move the slider to try a goal for the mean of the next exam.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExSlider(value: goal, min: 0, max: 100, divisions: 100, label: '${goal.round()}%', onChanged: (x) => setState(() => _goal = x)),
              Text('Goal: ${goal.round()}% mean${next == null ? '' : ' (grade ${next.label})'}', style: Ex.text(size: 15, weight: FontWeight.w700, color: v.ink)),
              const SizedBox(height: 6),
              Text(_goalWords(first, last, plan, scale), style: Ex.text(size: 14, height: 1.45, color: v.ink)),
              if (plan.steps.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final s in plan.steps) _Step(name: last.names[s.subject] ?? s.subject, now: s.now, raise: s.raise),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b in scale.ordered()) ...[
                    if (b.min * (scale.unit == 100 ? 100 : 1) > last.mean!)
                      Chip44('Reach ${b.label}', selected: false, onTap: () => setState(() => _goal = (b.min * (scale.unit == 100 ? 100 : 1) / 100).clamp(0, 100).toDouble())),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _goalWords(String first, HistoryPoint last, GoalPlan plan, Scale scale) {
    if (plan.reached) return '$first is there already: the mean in ${widget.c.ds.examTitle(last.exam)} was ${pc(last.mean, digits: 1)}. The goal is to keep it.';
    final lines = StringBuffer('From ${pc(last.mean, digits: 1)} the mean has to rise ${(plan.gap / 100).toStringAsFixed(1)} points.');
    if (plan.steps.isNotEmpty) lines.write(' One way: lift ${plan.steps.take(3).map((s) => last.names[s.subject] ?? s.subject).join(', ')}, the ${plan.steps.length == 1 ? 'subject' : 'subjects'} with most room.');
    if (plan.hard) lines.write(' That is a big step for one exam; it may be better planned over two.');
    return lines.toString();
  }

  Presence? _presence(Ctx c, HistoryPoint last) {
    final term = c.ds.term(last.exam.term);
    if (term == null) return null;
    return presenceOf(c.s.db, widget.student, term.starts, term.ends);
  }

  /// (topic, subject, mastery%) under half, weakest first, for subjects of the student's grade.
  List<(String, String, int)> _topicsToWork(Ctx c, String student, String grade) {
    final m = c.ds.masteryOf(student);
    if (m.isEmpty) return const [];
    final out = <(String, String, int)>[];
    for (final t in c.ds.topics) {
      final s = c.ds.subject(t.subject);
      if (s == null || s.grade != grade) continue;
      final x = m[t.id];
      if (x != null && x < 50) out.add((t.name, s.name, x));
    }
    out.sort((a, b) => a.$3.compareTo(b.$3));
    return out;
  }
}

class _Key extends StatelessWidget {
  const _Key(this.color, this.text);
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: Ex.text(size: 12.5, weight: FontWeight.w600, color: color));
}

class _Step extends StatelessWidget {
  const _Step({required this.name, required this.now, required this.raise});
  final String name;
  final int now, raise;
  @override
  Widget build(BuildContext context) {
    final v = Viz.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(name, style: Ex.text(size: 14, weight: FontWeight.w600, color: v.ink))),
          Text('${pc(now)} to ${pc(now + raise)}', style: Ex.text(size: 14, color: v.ink)),
          const SizedBox(width: 8),
          Text('+${(raise / 100).toStringAsFixed(0)}', style: Ex.text(size: 14, weight: FontWeight.w700, color: v.good)),
        ],
      ),
    );
  }
}

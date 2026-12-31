// An automatic exam in steps, like making a timetable: back and next, any step can be opened from the list, and the draft is kept as it goes (in the school,
// so it can be gone on with later, on another device too). The system Back button goes one step back. Steps: name and dates, grades, subjects and papers,
// what each paper covers, days and times, rooms and invigilators, rules, and the check before the exam timetable is made.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../screens/office_a_common.dart' show narrow;
import '../screens/office_b_common.dart' show Field;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'generate_exam.dart';
import 'plan.dart';
import 'plan_check.dart';
import 'solver.dart' show XRules;
import 'steps_cover.dart';
import 'steps_ctl.dart';
import 'steps_days.dart';
import 'steps_rooms.dart';
import 'steps_subjects.dart';
import 'types_data.dart';

const _lastStep = 7;
const _dayMs = 86400000;

class ExamStepsPage extends StatefulWidget {
  const ExamStepsPage({super.key, this.term, this.termName, this.exam, this.ctl});

  /// A new exam for this term; or an exam being gone on with.
  final String? term;
  final String? termName;
  final String? exam;

  /// Steps already read (tests).
  final StepsCtl? ctl;
  @override
  State<ExamStepsPage> createState() => _ExamStepsPageState();
}

class _ExamStepsPageState extends State<ExamStepsPage> {
  StepsCtl? _c;

  StepsCtl _make(SchoolCtx s) {
    if (widget.ctl != null) return widget.ctl!;
    final db = s.db;
    if (widget.exam != null) {
      final e = db.first('SELECT * FROM exams WHERE id = ?', [bytesOf(widget.exam!)]);
      final u = db.first('SELECT step, plan FROM exam_setups WHERE exam = ?', [bytesOf(widget.exam!)]);
      final term = e == null ? null : hexOf(e['term']);
      final plan = ExamPlan.decode(u?['plan'] as String?);
      final c = StepsCtl(s, exam: widget.exam, term: term, plan: plan, name: (e?['name'] as String?) ?? '', starts: (e?['starts'] as int?) ?? 0, ends: (e?['ends'] as int?) ?? 0, step: ((u?['step'] as int?) ?? 0).clamp(0, _lastStep));
      final supp = examTypeOf(e) == typeSupplementary;
      if (supp && plan.suppExam == null) {
        c.plan = suppPlan(db, widget.exam!, termNumber: c.termNumber);
      } else if (plan.grades.isEmpty && plan.subjects.isEmpty) {
        final fresh = startingPlan(db, termNumber: c.termNumber);
        c.plan = fresh;
      } else if (!supp) {
        refreshPlan(db, plan, c.termNumber);
      }
      return c;
    }
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch;
    final c = StepsCtl(s, term: widget.term, plan: ExamPlan(), name: '', starts: today + 7 * _dayMs, ends: today + 18 * _dayMs);
    c.plan = startingPlan(db, termNumber: c.termNumber);
    return c;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= _make(School.of(context));
  }

  @override
  void dispose() {
    _c?.finish();
    super.dispose();
  }

  void _go(int to) {
    final c = _c!;
    // A supplementary exam has no step for the grades: they are those of the exam it is a second chance for.
    if (c.plan.suppExam != null && to == 1) to = c.step >= 2 ? 0 : 2;
    if (to < 0 || to > _lastStep) return;
    if (c.step == 0 && to > 0 && !c.ready) {
      toast(c.name.trim().isEmpty ? 'Give the exam a name first.' : (c.term == null ? 'Choose the term first.' : 'The last day cannot come before the first day.'), bad: true);
      return;
    }
    c.step = to;
    c.plan.reached = c.plan.reached < to ? to : c.plan.reached;
    c.keep();
    c.changed();
    final scroll = PrimaryScrollController.maybeOf(context);
    if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c!;
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = School.of(context);
        final step = c.step;
        final order = [for (var i = 0; i <= _lastStep; i++) if (!(c.plan.suppExam != null && i == 1)) i];
        final pos = order.indexOf(step) < 0 ? 0 : order.indexOf(step);
        final issues = checkPlan(s.db, c.plan, starts: c.starts, ends: c.ends, name: c.name, term: c.term);
        final body = switch (step) {
          0 => _nameStep(context),
          1 => _gradesStep(context),
          2 => [SubjectsStep(c)],
          3 => [CoverStep(c)],
          4 => [DaysStep(c)],
          5 => [RoomsStep(c)],
          6 => _rulesStep(context),
          _ => _checkStep(context, issues),
        };
        final steps = Group(
          title: 'Steps',
          top: wide ? 0 : 22,
          children: [
            for (final i in order)
              Item(
                icon: i == step ? Icons.radio_button_checked : (issues.any((x) => x.step == i && x.problem) && i <= c.plan.reached ? Icons.warning_amber_rounded : (i < step || i <= c.plan.reached ? Icons.check_circle_outline : Icons.radio_button_unchecked)),
                tint: i == step ? Tint.ink : (issues.any((x) => x.step == i && x.problem) && i <= c.plan.reached ? Tint.amber : (i <= c.plan.reached ? Tint.teal : Tint.muted)),
                title: '${order.indexOf(i) + 1}. ${stepWords[i]}',
                onTap: () => _go(i),
              ),
          ],
        );
        return PopScope(
          canPop: step == 0,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _go(order[(pos - 1).clamp(0, order.length - 1)]);
          },
          child: DrillPage(
            title: c.name.trim().isEmpty ? 'New exam' : c.name.trim(),
            subtitle: 'Step ${pos + 1} of ${order.length} · ${stepWords[step]}',
            nav: StepNav(first: pos == 0, last: pos == order.length - 1, onPrevious: () => _go(order[(pos - 1).clamp(0, order.length - 1)]), onNext: () => _go(order[(pos + 1).clamp(0, order.length - 1)]), onSave: () => _make2(context, issues), save: 'Make the exam timetable', nextTip: 'Continue'),
            rail: wide ? narrow([steps]) : const [],
            children: [
              if (!wide) _Dots(step: pos, count: order.length),
              const SizedBox(height: 14),
              ...body,
            ],
          ),
        );
      },
    );
  }

  Future<void> _make2(BuildContext context, List<PlanIssue> issues) async {
    final c = _c!;
    final bad = issues.where((i) => i.problem).toList();
    if (bad.isNotEmpty) {
      toast(bad.first.words, bad: true);
      return _go(bad.first.step);
    }
    if (!c.keep()) return;
    await goReplace<void, void>(context, ExamGeneratePage(exam: c.exam!));
  }

  // ---------- 1 name and dates ----------

  List<Widget> _nameStep(BuildContext context) {
    final c = _c!;
    final s = School.of(context);
    final terms = s.db.select('SELECT id, name FROM terms ORDER BY starts');
    final from = DateTime.fromMillisecondsSinceEpoch(c.starts, isUtc: true), to = DateTime.fromMillisecondsSinceEpoch(c.ends, isUtc: true);
    return [
      Field(
        label: 'Name',
        child: ExTextField(
          key: const ValueKey('exam-name'),
          controller: _nameCtl ??= TextEditingController(text: c.name),
          decoration: const InputDecoration(hintText: 'For example: End of term'),
          maxLength: 60,
          onChanged: (v) {
            c.name = v;
            c.changed();
          },
        ),
      ),
      ExSelect<String>(
        label: 'Term',
        choices: [for (final t in terms) ExChoice(hexOf(t['id']), (t['name'] as String?) ?? 'Term')],
        value: c.term,
        hint: 'Choose the term',
        onChanged: (v) {
          c.term = v;
          c.changed();
        },
      ),
      const SizedBox(height: 14),
      LayoutBuilder(
        builder: (context, box) {
          final a = ExDateField(
            label: 'First day',
            value: from,
            first: DateTime(2000),
            last: DateTime(2100),
            onChanged: (d) {
              c.starts = DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch;
              if (c.ends < c.starts) c.ends = c.starts;
              c.changed();
            },
          );
          final b = ExDateField(
            label: 'Last day',
            value: to,
            first: DateTime(2000),
            last: DateTime(2100),
            onChanged: (d) {
              c.ends = DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch;
              c.changed();
            },
          );
          return box.maxWidth >= 520
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 14), Expanded(child: b)])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 14), b]);
        },
      ),
      const SizedBox(height: 10),
      const Note('Papers are put on the school days between these two days. You choose which days later.', tint: Tint.muted),
    ];
  }

  TextEditingController? _nameCtl;

  // ---------- 2 grades ----------

  List<Widget> _gradesStep(BuildContext context) {
    final c = _c!;
    final s = School.of(context);
    final grades = gradesWithClasses(s.db);
    return [
      const Note('Only grades the school has classes in. Every class is in the exam; take a class out if it does not sit it.', tint: Tint.muted),
      if (grades.isEmpty) const Padding(padding: EdgeInsets.only(top: 14), child: Note('The school has no classes with students yet.', tint: Tint.amber, icon: Icons.warning_amber_rounded)),
      for (final (g, name) in grades)
        Group(
          title: name,
          top: 20,
          trailing: ExSwitch(
            semanticLabel: 'Include $name',
            value: c.plan.grades.contains(g),
            onChanged: (v) {
              if (v) {
                c.plan.grades = [for (final x in grades) if (x.$1 == g || c.plan.grades.contains(x.$1)) x.$1];
                if (!c.plan.subjects.containsKey(g) || c.plan.subjects[g]!.isEmpty) {
                  final fresh = startingPlan(s.db, termNumber: c.termNumber);
                  c.plan.subjects[g] = fresh.subjects[g] ?? [];
                  c.plan.cover.addAll({for (final p in (fresh.subjects[g] ?? const <PlanSubject>[]).expand((x) => x.papers)) p.id: fresh.cover[p.id] ?? Cover()});
                }
              } else {
                c.plan.grades.remove(g);
              }
              c.changed();
            },
          ),
          children: [
            for (final cl in classesOfGrade(s.db, g))
              Item(
                icon: c.plan.grades.contains(g) && !c.plan.leftOut.contains(cl.id) ? Icons.check_box : Icons.check_box_outline_blank,
                tint: c.plan.grades.contains(g) && !c.plan.leftOut.contains(cl.id) ? Tint.teal : Tint.muted,
                title: cl.name,
                meta: '${plural(cl.students, 'student')}${c.plan.leftOut.contains(cl.id) ? ' · not in this exam' : ''}',
                onTap: !c.plan.grades.contains(g)
                    ? null
                    : () {
                        c.plan.leftOut.contains(cl.id) ? c.plan.leftOut.remove(cl.id) : c.plan.leftOut.add(cl.id);
                        c.changed();
                      },
              ),
          ],
        ),
    ];
  }

  // ---------- 7 rules ----------

  List<Widget> _rulesStep(BuildContext context) {
    final c = _c!;
    final r = c.plan.rules;
    void set(XRulesChange f) {
      c.plan.rules = f(r);
      c.changed();
    }

    return [
      const Note('Good values are filled in. The exam timetable follows these; when something cannot be placed, it says which rule had to be let go.', tint: Tint.muted),
      const SizedBox(height: 14),
      ExSelect<int>(
        label: 'Papers a day, at most',
        choices: [for (final n in [1, 2, 3, 4]) ExChoice(n, '$n')],
        value: r.maxPerDay,
        searchAbove: 99,
        onChanged: (v) => set((x) => XRules(maxPerDay: v ?? 2, restMinutes: x.restMinutes, heavyApart: x.heavyApart, subjectApart: x.subjectApart, practicalAlone: x.practicalAlone)),
      ),
      const SizedBox(height: 14),
      ExSelect<int>(
        label: 'Rest between papers of a student',
        choices: [for (final n in [0, 15, 30, 45, 60, 90]) ExChoice(n, n == 0 ? 'None' : '$n minutes')],
        value: r.restMinutes,
        searchAbove: 99,
        onChanged: (v) => set((x) => XRules(maxPerDay: x.maxPerDay, restMinutes: v ?? 30, heavyApart: x.heavyApart, subjectApart: x.subjectApart, practicalAlone: x.practicalAlone)),
      ),
      const SizedBox(height: 10),
      ExSwitchTile(
        title: Text('Heavy subjects on different days', style: Ex.text(size: 15, weight: FontWeight.w600)),
        subtitle: Text('Mathematics and the sciences are not on one day for the same students.', style: Ex.text(size: 13, color: kMuted)),
        value: r.heavyApart,
        onChanged: (v) => set((x) => XRules(maxPerDay: x.maxPerDay, restMinutes: x.restMinutes, heavyApart: v, subjectApart: x.subjectApart, practicalAlone: x.practicalAlone)),
      ),
      ExSwitchTile(
        title: Text('A subject\'s papers on different days', style: Ex.text(size: 15, weight: FontWeight.w600)),
        subtitle: Text('Paper 1 and Paper 2 of one subject are not on the same day.', style: Ex.text(size: 13, color: kMuted)),
        value: r.subjectApart,
        onChanged: (v) => set((x) => XRules(maxPerDay: x.maxPerDay, restMinutes: x.restMinutes, heavyApart: x.heavyApart, subjectApart: v, practicalAlone: x.practicalAlone)),
      ),
      ExSwitchTile(
        title: Text('Practicals by themselves', style: Ex.text(size: 15, weight: FontWeight.w600)),
        subtitle: Text('A practical has a session of its own: no other paper at that time.', style: Ex.text(size: 13, color: kMuted)),
        value: r.practicalAlone,
        onChanged: (v) => set((x) => XRules(maxPerDay: x.maxPerDay, restMinutes: x.restMinutes, heavyApart: x.heavyApart, subjectApart: x.subjectApart, practicalAlone: v)),
      ),
    ];
  }

  // ---------- 8 check ----------

  List<Widget> _checkStep(BuildContext context, List<PlanIssue> issues) {
    final c = _c!;
    final s = School.of(context);
    final room = roomFor(c.plan, c.starts, c.ends);
    final problems = issues.where((i) => i.problem).toList(), warnings = issues.where((i) => !i.problem).toList();
    return [
      Tiles([
        TileData('Papers', '${room.papers}', note: plural(c.plan.grades.length, 'grade')),
        TileData('Days', '${room.days}', note: '${room.sessions} sessions'),
        TileData('Time', room.enough ? 'Enough' : 'Not enough', tint: room.enough ? Tint.teal : Tint.amber, note: room.enough ? 'For every paper' : 'See below'),
      ]),
      const SizedBox(height: 14),
      Note(
        problems.isEmpty ? 'Everything is in place. Making the exam timetable takes a few seconds, and nothing is shown to anyone until you publish it.' : '${plural(problems.length, 'thing')} to fix before the exam timetable can be made.',
        tint: problems.isEmpty ? Tint.teal : Tint.amber,
        icon: problems.isEmpty ? Icons.check_circle_outline : Icons.warning_amber_rounded,
      ),
      if (problems.isNotEmpty || warnings.isNotEmpty)
        Group(
          title: 'To look at',
          top: 20,
          children: [
            for (final i in [...problems, ...warnings])
              Item(icon: Icons.warning_amber_rounded, tint: i.problem ? Tint.red : Tint.amber, title: i.words, meta: 'Step ${i.step + 1}: ${stepWords[i.step]}', onTap: () => _go(i.step)),
          ],
        ),
      QuestionsCheck(c, onFix: () => _go(3)),
      const SizedBox(height: 4),
      if (s.access.anywhere('exam_work', 'timetable')) const SizedBox.shrink(),
    ];
  }
}

typedef XRulesChange = XRules Function(XRules r);

class _Dots extends StatelessWidget {
  const _Dots({required this.step, required this.count});
  final int step;
  final int count;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Step ${step + 1} of $count',
    child: Row(
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Container(
              height: 5,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(color: i <= step ? Ex.ink : Ex.line3, borderRadius: BorderRadius.circular(3)),
            ),
          ),
      ],
    ),
  );
}

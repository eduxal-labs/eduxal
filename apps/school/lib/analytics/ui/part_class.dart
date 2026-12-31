// A class: its mean, spread and place among the classes of its grade, its subjects from strongest to weakest, and its full mark list.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import 'print.dart';
import '../model.dart';
import '../series.dart';
import 'common.dart';
import 'env.dart';
import 'marklist.dart';
import 'part_grade.dart' show fewClass;

class ClassPart extends StatelessWidget {
  const ClassPart(this.env, {super.key});
  final Env env;

  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final e = sel.exam, gid = sel.grade;
    if (e == null || gid == null) return const SizedBox.shrink();
    final g = c.lens.grade(e, gid);
    if (g == null) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('This exam has no marks for this grade.', tint: Tint.muted));
    final v = Viz.of(context);
    final mine = c.classes(gid);
    if (sel.cls == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Choose a class', style: Ex.heading(size: 18, color: v.ink)),
            const SizedBox(height: 8),
            Group(
              title: '',
              top: 0,
              children: [
                for (final k in mine)
                  Item(
                    icon: LucideIcons.users,
                    title: k.name,
                    meta: g.classes[k.id] == null ? 'No marks' : '${students(g.classes[k.id]!.stat.n)} · mean ${pc(g.classes[k.id]!.stat.mean, digits: 1)}',
                    chevron: true,
                    onTap: () => env.to((s) => s.copy(cls: k.id)),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    final cr = g.classes[sel.cls];
    final cls = c.ds.cls(sel.cls!);
    if (cr == null || cls == null) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('This class has no marks in this exam.', tint: Tint.muted));
    final whole = c.reach.seesClass(cls.id);
    final gradeSeen = c.reach.seesGrade(gid);
    final beforeExam = c.lens.before(e, gid);
    final prev = beforeExam == null ? null : c.lens.grade(beforeExam.id, gid);
    final prevClass = prev?.classes[cls.id];
    final change = prevClass == null || prevClass.stat.n == 0 || cr.stat.n == 0 ? null : cr.stat.mean - prevClass.stat.mean;
    final seen = [for (final s in c.subjects(e, gid, cls: cls.id)) s];
    final withMean = g.classes.values.where((k) => k.stat.n >= fewClass).length;
    final subs = [for (final s in seen) if (cr.subjects[s.id]?.stat.n != null && cr.subjects[s.id]!.stat.n > 0) s]..sort((a, b) => cr.subjects[b.id]!.stat.mean.compareTo(cr.subjects[a.id]!.stat.mean));
    final changes = prev == null ? <String, int>{} : studentChange(g, prev, cls: cls.id);
    final rows = markRows(cr, changes);
    final attended = cr.entered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        if (whole)
          FigureGrid([
            Figure(
              label: g.second ? 'Mean of the second marks' : 'Class mean',
              value: cr.stat.n == 0 ? '—' : pc(cr.stat.mean, digits: 1),
              change: change,
              note: g.second ? 'Of the students on the list' : beforeExam == null ? (g.blend ? 'Worked out from other exams' : 'First exam with marks') : 'Since ${c.ds.examTitle(beforeExam)}',
              fig: Fig('Mean of ${cls.name}', pc(cr.stat.mean, digits: 1), [
                'The mean of ${students(cr.stat.n)}\'s means.',
                if (prevClass != null && prevClass.stat.n > 0) '${c.ds.examTitle(beforeExam!)}: ${pc(prevClass.stat.mean, digits: 1)} over ${students(prevClass.stat.n)}.',
                if (prev != null) 'The same students in both exams: ${signed(meanMoved(g, prev, cls: cls.id).mean, digits: 1)} points.',
              ]),
            ),
            if (gradeSeen && cr.place != null && cr.stat.n >= fewClass)
              Figure(
                label: 'Place among classes',
                value: '${cr.place} of $withMean',
                note: 'of ${g.grade.name}, by mean',
                fig: Fig('Place among the classes', '${cr.place} of $withMean', [
                  for (final k in g.classes.values.where((k) => k.stat.n >= fewClass).toList()..sort((a, b) => b.stat.mean.compareTo(a.stat.mean))) '${k.cls.name}: ${pc(k.stat.mean, digits: 1)}',
                  'Classes of fewer than $fewClass students are not placed.',
                ]),
              ),
            Figure(
              label: 'Spread',
              value: cr.stat.n == 0 ? '—' : '${(cr.stat.iqr / 100).toStringAsFixed(0)} pts',
              note: cr.stat.n == 0 ? null : 'Middle half: ${pc(cr.stat.q1)} to ${pc(cr.stat.q3)}',
              fig: Fig('Spread', '${(cr.stat.iqr / 100).toStringAsFixed(1)} points', ['Lower quarter ${pc(cr.stat.q1, digits: 1)}, middle ${pc(cr.stat.median, digits: 1)}, upper quarter ${pc(cr.stat.q3, digits: 1)}.', 'Least ${pc(cr.stat.min)}, most ${pc(cr.stat.max)}.']),
            ),
            Figure(
              label: 'Marks in',
              value: '$attended of ${cr.students.length}',
              note: cr.missing > 0 ? '${cr.missing} ${cr.missing == 1 ? 'mark' : 'marks'} missing' : (cr.absentStudents > 0 ? '${cr.absentStudents} absent' : 'Every mark is in'),
              color: cr.missing > 0 ? v.bad : null,
              fig: Fig('Marks in', '$attended of ${cr.students.length}', ['$attended students have a mark.', '${cr.absentStudents} were absent from every paper.', '${cr.missing} marks are missing.']),
            ),
          ])
        else
          const Note('You see the subjects you teach in this class. The whole class, its totals and positions belong to its class teacher.', tint: Tint.muted),
        if (whole)
          Block(
            title: 'How the grades are spread',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StackRow(label: cls.name, sub: students(cr.stat.n), parts: bandParts(v, g.scale, cr.bands)),
                if (prevClass != null) StackRow(label: c.ds.examTitle(beforeExam!), sub: students(prevClass.stat.n), parts: bandParts(v, g.scale, prevClass.bands)),
                const SizedBox(height: 6),
                BandKey(g.scale),
              ],
            ),
          ),
        Block(
          title: 'Subjects, strongest first',
          about: gradeSeen && !g.second ? 'Mean of each subject in ${cls.name}; the ◆ is the mean of the whole grade in that subject.' : 'Mean of each subject you see in ${cls.name}.',
          child: HBars(
            rows: [
              for (final s in subs)
                BarRow(
                  s.name,
                  cr.subjects[s.id]!.stat.mean / 100,
                  sub: [
                    students(cr.subjects[s.id]!.stat.n),
                    if (gradeSeen && !g.second && g.subjects[s.id] != null) '${signed(cr.subjects[s.id]!.stat.mean - g.subjects[s.id]!.grade.stat.mean, digits: 1)} against the grade',
                  ].join(' · '),
                  note: pc(cr.subjects[s.id]!.stat.mean, digits: 1),
                  before: gradeSeen && !g.second && g.subjects[s.id] != null ? g.subjects[s.id]!.grade.stat.mean / 100 : null,
                  onTap: () => env.open(PageTab.subject, subject: s.id),
                ),
            ],
            beforeLabel: gradeSeen && !g.second ? 'Grade mean in the subject' : null,
            summary: 'Subjects of ${cls.name} from strongest to weakest: ${subs.map((s) => '${s.name} ${pc(cr.subjects[s.id]!.stat.mean)}').join(', ')}.',
          ),
        ),
        Block(
          title: 'Mark list',
          about: whole ? '${g.second ? 'The students on the list' : 'Every student'} by subject. Tap a heading to sort. The letter is the grade; ${g.blend ? '"none" means too little was there to work a mark out.' : '"abs" is absent, "none" is a mark not in yet.'}' : 'The students of the subjects you teach. Tap a heading to sort.',
          trailing: whole && rows.isNotEmpty
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Save for a spreadsheet',
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: () => saveMarkList(context, ds: c.ds, g: g, cr: cr, subjects: [for (final s in seen) s.id], before: prev, exam: c.ds.exam(e)!.name),
                      icon: const Icon(LucideIcons.fileSpreadsheet, size: 22),
                    ),
                  ],
                )
              : null,
          child: rows.isEmpty
              ? const Text('No students.')
              : MarkList(
                  rows: rows,
                  subjects: [for (final s in seen) s.id],
                  ds: c.ds,
                  scale: g.scale,
                  whole: whole,
                  ranks: g.scale.ranks,
                  onStudent: (id) => env.open(PageTab.student, student: id),
                ),
        ),
      ],
    );
  }
}

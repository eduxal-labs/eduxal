// A subject: its mean, spread and change, set against the other classes, and against what the SAME students did in their other subjects and
// before (value added); Paper 1 against Paper 2. A teacher is named only to those who may see it, and a class of few students is not judged.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, Stat;
import 'package:material_ui/material_ui.dart' hide Icons;

import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../engine.dart';
import '../insights.dart';
import '../model.dart';
import '../series.dart';
import '../value.dart';
import 'common.dart';
import 'env.dart';

class SubjectPart extends StatelessWidget {
  const SubjectPart(this.env, {super.key});
  final Env env;

  @override
  Widget build(BuildContext context) {
    final c = env.c, sel = env.sel;
    final e = sel.exam, gid = sel.grade;
    if (e == null || gid == null) return const SizedBox.shrink();
    final g = c.lens.grade(e, gid);
    final subs = c.subjects(e, gid, cls: sel.cls);
    if (g == null || subs.isEmpty) return const Padding(padding: EdgeInsets.only(top: 20), child: Note('There is no subject here that you may see.', tint: Tint.muted));
    final v = Viz.of(context);
    final sid = subs.any((s) => s.id == sel.subject) ? sel.subject! : subs.first.id;
    final sr = g.subjects[sid];
    if (sr == null) return const SizedBox.shrink();
    final name = sr.subject.name;
    final beforeExam = c.lens.before(e, gid);
    final prev = beforeExam == null ? null : c.lens.grade(beforeExam.id, gid);
    final cls = sel.cls;
    final visible = [for (final k in c.classes(gid)) if (c.reach.seesSubject(k.id, sid) && g.classes[k.id] != null) g.classes[k.id]!];
    final gradeSeen = c.reach.seesGrade(gid);
    final stat = cls != null ? (sr.byClass[cls]?.stat ?? Stat.empty) : (gradeSeen ? sr.grade.stat : Stat.of([for (final k in visible) ...?sr.byClass[k.cls.id]?.scores]));
    final scores = cls != null ? (sr.byClass[cls]?.scores ?? const <int>[]) : (gradeSeen ? sr.grade.scores : [for (final k in visible) ...?sr.byClass[k.cls.id]?.scores]);
    final moved = prev == null ? Moved.none : subjectMoved(c.ds, g, prev, sid, cls: cls);
    final sentences = subjectInsights(c.lens, e, gid, sid, cls: cls, reach: c.reach).take(3).toList();
    final what = cls == null ? g.grade.name : c.name(cls);
    double? marks;
    if (sr.outOf != null) {
      var sum = 0, n = 0;
      for (final s in g.students) {
        if (cls != null && s.cls != cls) continue;
        if (cls == null && !gradeSeen && !c.reach.seesSubject(s.cls, sid)) continue;
        final l = s.lines[sid];
        if (l != null) {
          sum += l.got;
          n++;
        }
      }
      marks = n == 0 ? null : sum / n;
    }
    final under = scores.where((x) => x < 4000).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        ExSelect<String>(
          label: 'Subject',
          value: sid,
          choices: [for (final s in subs) ExChoice(s.id, s.name)],
          onChanged: (x) => env.to((s) => s.copy(subject: x)),
        ),
        if (sentences.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (final i in sentences) Padding(padding: const EdgeInsets.only(bottom: 8), child: SentenceCard(i)),
        ],
        const SizedBox(height: 8),
        FigureGrid([
          Figure(
            label: 'Mean in $name',
            value: stat.n == 0 ? '—' : pc(stat.mean, digits: 1),
            change: moved.n >= fewStudents ? moved.mean : null,
            note: marks != null && sr.outOf != null ? '${marks.toStringAsFixed(1)} of ${sr.outOf} marks' : (moved.n >= fewStudents && beforeExam != null ? 'Since ${c.ds.examTitle(beforeExam)}, same students' : null),
            fig: Fig('Mean in $name, $what', stat.n == 0 ? '—' : pc(stat.mean, digits: 1), [
              'The mean of ${students(stat.n)}\'s scores in $name.',
              if (marks != null) 'In marks: ${marks.toStringAsFixed(1)} of ${sr.outOf}.',
              if (moved.n > 0) 'The ${moved.n} students who sat it both times: ${signed(moved.mean, digits: 1)} points (${moved.up} up, ${moved.down} down).',
              if (moved.n > 0 && moved.n < fewStudents) 'Too few to read much into.',
            ]),
          ),
          Figure(
            label: 'Spread',
            value: stat.n == 0 ? '—' : '${(stat.iqr / 100).toStringAsFixed(0)} pts',
            note: stat.n == 0 ? null : 'Middle half: ${pc(stat.q1)} to ${pc(stat.q3)}',
            fig: Fig('Spread in $name', '${(stat.iqr / 100).toStringAsFixed(1)} points', ['Lower quarter ${pc(stat.q1, digits: 1)}, middle ${pc(stat.median, digits: 1)}, upper quarter ${pc(stat.q3, digits: 1)}.', 'Least ${pc(stat.min)}, most ${pc(stat.max)}.']),
          ),
          Figure(
            label: 'Under 40%',
            value: '$under',
            note: stat.n == 0 ? null : '${(under * 100 / stat.n).round()}% of ${students(stat.n)}',
            color: stat.n > 0 && under * 4 >= stat.n ? v.bad : null,
            fig: Fig('Under 40%', '$under', ['Students whose score in $name is under 40%, of ${stat.n}.']),
          ),
        ]),
        if (g.second) _FirstSecond(env: env, g: g, sid: sid, cls: cls),
        if (sr.byPaper.length > 1) _Papers(env: env, sr: sr, g: g, cls: cls, gradeSeen: gradeSeen, visible: visible),
        if (!g.second && (visible.length > 1 || (visible.length == 1 && cls == null)))
          Block(
            title: 'Classes side by side',
            about: 'Mean in $name of each class${prev == null ? '' : ', with a ◆ for the exam before'}.',
            child: HBars(
              rows: [
                for (final k in [...visible]..sort((a, b) => (sr.byClass[b.cls.id]?.stat.mean ?? 0).compareTo(sr.byClass[a.cls.id]?.stat.mean ?? 0)))
                  if (sr.byClass[k.cls.id] case final st?)
                    BarRow(
                      k.cls.name,
                      st.stat.n == 0 ? null : st.stat.mean / 100,
                      sub: [students(st.stat.n), ?c.teacher(k.cls.id, sid, gid)].join(' · '),
                      note: st.stat.n == 0 ? '—' : pc(st.stat.mean, digits: 1),
                      before: _beforeMean(c, prev, sid, k.cls.id),
                      onTap: () => env.to((s) => s.copy(cls: k.cls.id)),
                    ),
              ],
              reference: gradeSeen ? sr.grade.stat.mean / 100 : null,
              referenceLabel: 'Grade mean',
              beforeLabel: prev == null ? null : 'In ${c.ds.examTitle(beforeExam!)}',
              summary: 'Classes in $name: ${visible.map((k) => '${k.cls.name} ${pc(sr.byClass[k.cls.id]?.stat.mean)}').join(', ')}.',
            ),
          ),
        if (visible.isNotEmpty && !g.second) _ValueAdded(env: env, g: g, sid: sid, prev: prev, classes: cls == null ? visible : [for (final k in visible) if (k.cls.id == cls) k]),
        Block(
          title: 'How the grades are spread',
          about: 'Students of $name in each grade.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final k in (cls == null ? visible : [for (final k in visible) if (k.cls.id == cls) k]))
                if (sr.byClass[k.cls.id] case final st?) StackRow(label: k.cls.name, sub: students(st.stat.n), parts: bandParts(v, g.scale, st.bands)),
              if (cls == null && gradeSeen) StackRow(label: g.grade.name, sub: students(sr.grade.stat.n), parts: bandParts(v, g.scale, sr.grade.bands)),
              const SizedBox(height: 6),
              BandKey(g.scale, subject: sid),
            ],
          ),
        ),
        Block(
          title: 'Spread of the scores',
          child: Spread(
            rows: [
              for (final k in (cls == null ? visible : [for (final k in visible) if (k.cls.id == cls) k]))
                if (sr.byClass[k.cls.id]?.stat case final s? when s.n > 0) SpreadRow(k.cls.name, s.min / 100, s.q1 / 100, s.median / 100, s.q3 / 100, s.max / 100, s.mean / 100, n: s.n),
            ],
            summary: 'Spread of the scores in $name.',
          ),
        ),
      ],
    );
  }

  double? _beforeMean(Ctx c, GradeResult? prev, String sid, String cls) {
    if (prev == null) return null;
    final key = subjectKey(c.ds.subject(sid)?.name ?? '');
    for (final e in prev.subjects.entries) {
      if (subjectKey(c.ds.subject(e.key)?.name ?? '') == key) {
        final st = e.value.byClass[cls]?.stat;
        return st == null || st.n == 0 ? null : st.mean / 100;
      }
    }
    return null;
  }
}

/// A supplementary exam: the first and the second mark of the same students in this subject.
class _FirstSecond extends StatelessWidget {
  const _FirstSecond({required this.env, required this.g, required this.sid, required this.cls});
  final Env env;
  final GradeResult g;
  final String sid;
  final String? cls;
  @override
  Widget build(BuildContext context) {
    final all = secondChance(env.c.ds, g, cls: cls, sees: (k, s) => s == sid && env.c.reach.seesSubject(k, s));
    final a = all.firstMean, b = all.secondMean;
    return Block(
      title: 'First and second mark',
      about: 'The mean of ${students(all.both.length)} with both marks.',
      child: HBars(
        rows: [
          BarRow('First', a == null ? null : a / 100, note: a == null ? '—' : pc(a, digits: 1)),
          BarRow('Second', b == null ? null : b / 100, note: b == null ? '—' : pc(b, digits: 1)),
        ],
        summary: 'First ${pc(a)} and second ${pc(b)}.',
      ),
    );
  }
}

class _Papers extends StatelessWidget {
  const _Papers({required this.env, required this.sr, required this.g, required this.cls, required this.gradeSeen, required this.visible});
  final Env env;
  final SubjectResult sr;
  final GradeResult g;
  final String? cls;
  final bool gradeSeen;
  final List<ClassResult> visible;
  @override
  Widget build(BuildContext context) {
    final c = env.c;
    final rows = <BarRow>[];
    final lines = <String>[];
    for (final p in c.ds.papersOf(env.sel.exam!)) {
      if (p.subject != sr.subject.id || p.grade != g.grade.id) continue;
      final xs = <int>[
        for (final s in c.ds.sittingsOf(p.id))
          if (s.counts && g.byStudent[s.student] != null && (cls == null ? (gradeSeen || c.reach.seesSubject(g.byStudent[s.student]!.cls, sr.subject.id)) : g.byStudent[s.student]!.cls == cls)) paperPercent(s.score, p.marks),
      ];
      final st = Stat.of(xs);
      rows.add(BarRow('${p.formatName ?? 'Paper'} · ${p.marks} marks', st.n == 0 ? null : st.mean / 100, sub: students(st.n), note: st.n == 0 ? '—' : pc(st.mean, digits: 1)));
      lines.add('${p.formatName ?? 'Paper'}: ${st.n == 0 ? 'no marks' : pc(st.mean)}');
    }
    return Block(
      title: 'Papers side by side',
      about: 'Mean of each paper as a percent of its own marks, so papers with different marks can be compared.',
      child: HBars(rows: rows, summary: 'Papers: ${lines.join(', ')}.'),
    );
  }
}

class _ValueAdded extends StatelessWidget {
  const _ValueAdded({required this.env, required this.g, required this.sid, required this.prev, required this.classes});
  final Env env;
  final GradeResult g;
  final String sid;
  final GradeResult? prev;
  final List<ClassResult> classes;
  @override
  Widget build(BuildContext context) {
    final c = env.c;
    final v = Viz.of(context);
    final name = c.ds.subject(sid)?.name ?? '';
    final rows = <Widget>[];
    for (final k in classes) {
      final va = valueAdded(c.ds, g, sid, k.cls.id, before: prev);
      final teacher = c.teacher(k.cls.id, sid, g.grade.id);
      String say;
      if (va.n == 0) {
        say = 'No marks in other subjects to compare with.';
      } else if (va.few) {
        say = 'Only ${students(va.n)}: too few to judge.';
      } else if (va.vsOthers == null) {
        say = 'Not enough marks in other subjects to compare.';
      } else {
        final d = va.vsOthers!;
        say = d.abs() < 100 || !va.clearOthers
            ? 'About the same as in their other subjects (${signed(d, digits: 1)}), within the usual ups and downs.'
            : '${(d.abs() / 100).toStringAsFixed(1)} points ${d > 0 ? 'better' : 'worse'} than in their other subjects, compared with the whole grade.';
      }
      final before = va.nBefore >= fewStudents && va.vsBefore != null
          ? ' Against their own marks last time: ${va.vsBefore! > 0 ? 'ahead' : 'behind'} by ${(va.vsBefore!.abs() / 100).toStringAsFixed(1)} points compared with the grade${va.clearBefore ? '' : ' (within the usual ups and downs)'}.'
          : '';
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(teacher == null ? k.cls.name : '${k.cls.name} · $teacher', style: Ex.text(size: 14, weight: FontWeight.w700, color: v.ink)),
              const SizedBox(height: 2),
              Text('$say$before', style: Ex.text(size: 13.5, height: 1.4, color: v.ink)),
              if (!va.few && va.vsOthers != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: InkWell(
                    onTap: () => showProof(context, title: 'Value added: ${k.cls.name}, $name', figs: [
                      Fig('Against other subjects', signed(va.vsOthers, digits: 1), [
                        'For each of the ${va.n} students: their $name score minus the mean of their other subjects.',
                        'The class\'s average of that minus the whole grade\'s average: ${signed(va.vsOthers, digits: 1)} points.',
                        'The usual wobble of such a figure is about ${(va.seOthers / 100).toStringAsFixed(1)} points. It counts as clear only when it is more than twice that.',
                      ]),
                      if (va.vsBefore != null)
                        Fig('Against last time', signed(va.vsBefore, digits: 1), [
                          'For each of ${va.nBefore} students: $name now minus $name in the exam before.',
                          'The class\'s average of that minus the grade\'s average: ${signed(va.vsBefore, digits: 1)} points.',
                        ]),
                    ]),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Align(alignment: Alignment.centerLeft, child: Text('${arrow(va.vsOthers)} points · what is this made of?', style: Ex.text(size: 13, weight: FontWeight.w700, color: changeColor(v, va.clearOthers ? va.vsOthers : 0)))),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Block(
      title: 'Value added',
      about: 'What the class did in $name compared with what the same students did in their other subjects, set against the whole grade. It takes the hardness of the subject and the strength of the students out of the comparison.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}

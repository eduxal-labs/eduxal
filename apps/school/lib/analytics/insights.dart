// The few things that matter, as plain sentences from fixed rules on the numbers. Nothing is invented and no service is asked: every
// sentence carries the figures it was made from, so a tap shows its proof. What a person may not see is never written.

import 'attention.dart';
import 'dataset.dart';
import 'engine.dart';
import 'model.dart';
import 'rights.dart';
import 'series.dart';
import 'student.dart';
import 'topics.dart';
import 'value.dart';

enum Mood { good, watch, bad, info }

/// The parts of the page a sentence can open.
enum Part { grade, klass, subject, topics, student, attention, compare }

class Insight {
  Insight(this.id, this.mood, this.text, this.part, this.proof, this.weight, {this.cls, this.subject, this.student, this.why});
  final String id;
  final Mood mood;
  final String text;
  final Part part;
  final String? cls;
  final String? subject;
  final String? student;
  final Why? why;

  /// What the sentence was made of: shown when it is tapped.
  final List<Fig> proof;
  final double weight;
}

/// Points of percent from hundredths, with one decimal when small.
String pp(num h) {
  final v = h.abs() / 100;
  return v < 10 ? v.toStringAsFixed(1) : v.toStringAsFixed(0);
}

String _upDown(num h) => h >= 0 ? 'up' : 'down';

class Basis {
  /// Subject means of a set, for proof lines.
  static String subjectLine(Dataset ds, String subject, Stat s) => '${ds.subject(subject)?.name ?? ''}: ${pc(s.mean, digits: 1)} over ${plural(s.n, 'student')}';
}

String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';

/// The sentences for a grade in one exam (and a class of it, if one is asked for), most important first.
List<Insight> gradeInsights(
  Lens lens,
  String exam,
  String grade, {
  String? cls,
  required Reach reach,
  Verdict? verdict,
  int limit = 8,
}) {
  final ds = lens.ds;
  final g = lens.grade(exam, grade);
  final e = ds.exam(exam);
  if (g == null || e == null) return const [];
  if (e.second) return secondInsights(lens, g, cls: cls, reach: reach);
  final out = <Insight>[];
  final prevExam = lens.before(exam, grade);
  final prev = prevExam == null ? null : lens.grade(prevExam.id, grade);
  final wholeGrade = reach.seesGrade(grade);
  final cr = cls == null ? null : g.classes[cls];
  final stat = cr?.stat ?? g.stat;
  final what = cr == null ? g.grade.name : cr.cls.name;
  final seen = [for (final c in g.classes.values) if (reach.seesClass(c.cls.id)) c];
  if (seen.isEmpty && !reach.everything) return const [];

  // 1. marks still missing: said first, because every other number depends on it
  final scope = cr == null ? g.students : cr.students;
  final miss = scope.fold<int>(0, (a, s) => a + s.missing);
  final papers = scope.fold<int>(0, (a, s) => a + s.lines.values.fold<int>(0, (b, l) => b + l.marksIn) + s.misses.length);
  if (miss > 0 && g.blend) {
    // nothing is sat here: a mark is missing when too little of the exams it is made of is there
    final who = scope.where((s) => s.missing > 0).length;
    final share = papers == 0 ? 0.0 : miss / papers;
    out.add(Insight('missing', share >= 0.05 ? Mood.bad : Mood.watch, '${plural(miss, 'mark')} could not be worked out for $what (${plural(who, 'student')}): too little is there in the exams this one is made of.', Part.attention,
        [Fig('Marks not worked out', '$miss', ['Subjects a student takes with no mark here: $miss of $papers.', 'A mark is worked out when enough of the exams it is made of have one; the school chose how much is enough.', 'They are left out of every mean, never counted as 0.'])],
        share >= 0.05 ? 100 : 60));
  } else if (miss > 0) {
    final by = <String, int>{};
    for (final s in scope) {
      for (final m in s.misses) {
        if (!m.absent) by[ds.subject(m.subject)?.name ?? ''] = (by[ds.subject(m.subject)?.name ?? ''] ?? 0) + 1;
      }
    }
    final top = by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final share = papers == 0 ? 0.0 : miss / papers;
    out.add(Insight('missing', share >= 0.05 ? Mood.bad : Mood.watch,
        '${plural(miss, 'mark')} ${miss == 1 ? 'is' : 'are'} still missing for $what: ${top.take(2).map((x) => '${x.key} ${x.value}').join(', ')}. Means can still change.', Part.attention,
        [Fig('Marks missing', '$miss', ['Papers a student should have a mark for and has none (not counting those said to be absent): $miss of $papers.', ...top.take(5).map((x) => '${x.key}: ${x.value}')])],
        share >= 0.05 ? 100 : 60));
  }

  if (stat.n > 0) {
    // 2. against the exam before
    if (prev != null && prevExam != null) {
      final before = cr == null ? prev.stat : prev.classes[cls]?.stat;
      final moved = meanMoved(g, prev, cls: cls);
      if (before != null && before.n > 0) {
        final d = stat.mean - before.mean;
        if (d.abs() >= 200) {
          final same = moved.n >= 10 ? ' (the same ${moved.n} students: ${signed(moved.mean, digits: 1)})' : '';
          out.add(Insight('change', d > 0 ? Mood.good : Mood.bad, 'The mean of $what went ${_upDown(d)} ${pp(d)} points, from ${pc(before.mean, digits: 1)} in ${ds.examTitle(prevExam)} to ${pc(stat.mean, digits: 1)}$same.', cls == null ? Part.grade : Part.klass,
              [
                Fig('Change in the mean', signed(d, digits: 1), ['Now: ${pc(stat.mean, digits: 1)} over ${plural(stat.n, 'student')} (${ds.examTitle(e)}).', 'Before: ${pc(before.mean, digits: 1)} over ${plural(before.n, 'student')} (${ds.examTitle(prevExam)}).', 'The groups of students differ a little; the same students only: ${moved.n == 0 ? 'none in both' : '${moved.n}, ${signed(moved.mean, digits: 1)}'}.']),
              ],
              60 + d.abs() / 100,
              cls: cls));
        }
      }
    }
    // 3. against last year
    if (cls == null) {
      final ly = lens.lastYear(exam, grade);
      if (ly != null && ly.grade.stat.n > 0) {
        final d = stat.mean - ly.grade.stat.mean;
        if (d.abs() >= 300) {
          out.add(Insight('year', d > 0 ? Mood.good : Mood.watch, 'Against ${ds.examTitle(ly.exam)} last year the mean is ${_upDown(d)} ${pp(d)} points (${pc(ly.grade.stat.mean, digits: 1)} then, ${pc(stat.mean, digits: 1)} now). Different students, so read it gently.', Part.compare,
              [Fig('Against last year', signed(d, digits: 1), ['Now: ${pc(stat.mean, digits: 1)} over ${plural(stat.n, 'student')}.', 'Last year: ${pc(ly.grade.stat.mean, digits: 1)} over ${plural(ly.grade.stat.n, 'student')} (${ds.examTitle(ly.exam)}).'])], 40));
        }
      }
    }
    // 4. strongest and weakest subject against the grade
    final subs = <(String, double, double)>[]; // subject, class/grade mean, grade mean
    for (final sr in g.subjects.values) {
      final s = cr?.subjects[sr.subject.id]?.stat ?? sr.grade.stat;
      if (cr != null && !reach.seesSubject(cr.cls.id, sr.subject.id)) continue;
      if (cr == null && !wholeGrade && seen.every((c) => !reach.seesSubject(c.cls.id, sr.subject.id))) continue;
      if (s.n >= 3) subs.add((sr.subject.id, s.mean, sr.grade.stat.mean));
    }
    if (subs.length >= 2) {
      subs.sort((a, b) => a.$2.compareTo(b.$2));
      final w = subs.first, b = subs.last;
      if (cr == null) {
        if (stat.mean - w.$2 >= 500) {
          out.add(Insight('weakest', Mood.watch, '${ds.subject(w.$1)?.name} is the weakest subject: ${pc(w.$2, digits: 1)} against a mean of ${pc(stat.mean, digits: 1)} for all subjects.', Part.subject, [
            Fig('Weakest subject', pc(w.$2, digits: 1), [for (final x in subs) '${ds.subject(x.$1)?.name}: ${pc(x.$2, digits: 1)}']),
          ], 55, subject: w.$1));
        }
        if (b.$2 - stat.mean >= 500) {
          out.add(Insight('strongest', Mood.good, '${ds.subject(b.$1)?.name} is the strongest subject: ${pc(b.$2, digits: 1)}.', Part.subject, [
            Fig('Strongest subject', pc(b.$2, digits: 1), [for (final x in subs) '${ds.subject(x.$1)?.name}: ${pc(x.$2, digits: 1)}']),
          ], 30, subject: b.$1));
        }
      } else {
        // in a class: against the grade
        final gap = [for (final x in subs) (x.$1, x.$2 - x.$3)]..sort((a, b) => a.$2.compareTo(b.$2));
        if (gap.first.$2 <= -500) {
          final x = gap.first;
          out.add(Insight('classweak', Mood.watch, 'In ${cr.cls.name}, ${ds.subject(x.$1)?.name} is ${pp(x.$2)} points under the grade (${pc(subs.firstWhere((s) => s.$1 == x.$1).$2, digits: 1)}).', Part.subject, [
            Fig('Class against the grade', signed(x.$2, digits: 1), [for (final y in gap) '${ds.subject(y.$1)?.name}: ${signed(y.$2, digits: 1)} against the grade']),
          ], 55, cls: cls, subject: x.$1));
        }
        if (gap.last.$2 >= 500) {
          final x = gap.last;
          out.add(Insight('classstrong', Mood.good, 'In ${cr.cls.name}, ${ds.subject(x.$1)?.name} is ${pp(x.$2)} points above the grade.', Part.subject, [
            Fig('Class against the grade', signed(x.$2, digits: 1), [for (final y in gap) '${ds.subject(y.$1)?.name}: ${signed(y.$2, digits: 1)} against the grade']),
          ], 25, cls: cls, subject: x.$1));
        }
      }
    }
    // 5. classes side by side
    if (cls == null && wholeGrade && g.classes.length > 1) {
      final placed = [for (final c in g.classes.values) if (c.stat.n >= fewStudents) c]..sort((a, b) => b.stat.mean.compareTo(a.stat.mean));
      if (placed.length >= 2 && placed.first.stat.mean - placed.last.stat.mean >= 500) {
        final a = placed.first, z = placed.last;
        out.add(Insight('classes', Mood.info, '${z.cls.name} is ${pp(a.stat.mean - z.stat.mean)} points behind ${a.cls.name} (${pc(z.stat.mean, digits: 1)} against ${pc(a.stat.mean, digits: 1)}).', Part.grade, [
          Fig('Classes', pp(a.stat.mean - z.stat.mean), [for (final c in placed) '${c.cls.name}: ${pc(c.stat.mean, digits: 1)} over ${plural(c.stat.n, 'student')}']),
        ], 35, cls: z.cls.id));
      } else if (cr == null && g.classes.length > 1 && placed.length < g.classes.length) {
        // some classes are too small to be set against others
      }
    }
    // 6. girls and boys
    final gi = cr?.girls ?? g.girls, bo = cr?.boys ?? g.boys;
    if (gi.n >= 10 && bo.n >= 10 && (gi.mean - bo.mean).abs() >= 500) {
      final d = gi.mean - bo.mean;
      out.add(Insight('gender', Mood.info, '${d > 0 ? 'Girls' : 'Boys'} are ${pp(d)} points ahead of ${d > 0 ? 'boys' : 'girls'} (${pc(gi.mean, digits: 1)} girls, ${pc(bo.mean, digits: 1)} boys).', cls == null ? Part.grade : Part.klass,
          [Fig('Girls and boys', signed(d, digits: 1), ['Girls: ${pc(gi.mean, digits: 1)} over ${plural(gi.n, 'student')}.', 'Boys: ${pc(bo.mean, digits: 1)} over ${plural(bo.n, 'student')}.'])], 30, cls: cls));
    }
    // 7. a few marks from the next grade, failing in several
    final att = attentionFor(ds, g, before: prev, onlyClass: cls, sees: cr != null && !reach.seesClass(cr.cls.id) ? (s) => reach.seesSubject(cr.cls.id, s) : null);
    final close = att.count(Why.close, cls: cls), failing = att.count(Why.failing, cls: cls);
    final fell = att.count(Why.fell, cls: cls);
    if (close >= 3) {
      out.add(Insight('close', Mood.info, '${plural(close, 'student')} ${close == 1 ? 'is' : 'are'} within 3 points of the next grade. A few marks would lift them.', Part.attention, [Fig('Close to the next grade', '$close', ['Students whose mean is under 3 points from the next grade line.', 'See the list for each name and the subject where marks are easiest to win.'])], 45, cls: cls, why: Why.close));
    }
    if (failing >= 1) {
      out.add(Insight('failing', Mood.bad, '${plural(failing, 'student')} ${failing == 1 ? 'is' : 'are'} under ${pc(passLine)} in several subjects and need${failing == 1 ? 's' : ''} help.', Part.attention, [Fig('Below the pass line in several subjects', '$failing', ['A student with three subjects under ${pc(passLine)}, or at least half of their subjects (two or more).'])], 70 + failing.clamp(0, 20).toDouble(), cls: cls, why: Why.failing));
    }
    if (fell >= 3) {
      out.add(Insight('fell', Mood.watch, '${plural(fell, 'student')} fell by 5 points or more since ${(prevExam == null ? 'the exam before' : ds.examTitle(prevExam))}.', Part.attention, [Fig('Fell by 5 points or more', '$fell', ['Mean of this exam against the exam before, for students who sat both.'])], 50, cls: cls, why: Why.fell));
    }
    // 8. value added: a class that did better or worse in a subject than the same students did in their other subjects
    for (final c in (cr == null ? seen : [cr])) {
      for (final sr in g.subjects.values) {
        if (!reach.seesSubject(c.cls.id, sr.subject.id)) continue;
        final judged = reach.mayJudgeTeachers(grade) || reach.seesClass(c.cls.id);
        if (!judged && !ds.teachersOf(c.cls.id, sr.subject.id).any(reach.teacherIds.contains)) continue;
        final va = valueAdded(ds, g, sr.subject.id, c.cls.id, before: prev);
        if (va.few || va.vsOthers == null || !va.clearOthers || va.vsOthers!.abs() < 400) continue;
        out.add(Insight('value${c.cls.id}${sr.subject.id}', va.vsOthers! > 0 ? Mood.good : Mood.watch,
            'In ${c.cls.name}, ${ds.subject(sr.subject.id)?.name} is ${pp(va.vsOthers!)} points ${va.vsOthers! > 0 ? 'higher' : 'lower'} than the same students did in their other subjects, set against the whole grade.', Part.subject, [
              Fig('Value added', signed(va.vsOthers, digits: 1), [
                'For each of the ${va.n} students: the subject score minus the mean of their other subjects.',
                'The class\'s average of that, minus the same average for the whole grade, is ${signed(va.vsOthers, digits: 1)} points.',
                'The usual wobble of such a figure is about ${pp(va.seOthers)} points; this is more than twice that, so it is probably not chance.',
              ]),
            ], 40 + va.vsOthers!.abs() / 100, cls: c.cls.id, subject: sr.subject.id));
      }
    }
    // 9. questions
    if (verdict != null && !verdict.empty) {
      if (verdict.reteach.isNotEmpty) {
        final t = verdict.reteach.first;
        out.add(Insight('reteach', Mood.watch, 'Worth teaching again: ${t.name}. ${pc((t.ratio * 10000).round())} of its marks were won, and ${plural(t.under, 'student')} got under half.', Part.topics, [
          Fig('Topic', pc((t.ratio * 10000).round()), ['${plural(t.students, 'student')} answered ${plural(t.questions, 'question')} of this topic.', '${t.under} of them won under half of its marks.']),
        ], 50, subject: t.subject));
      }
      if (verdict.worst.isNotEmpty) {
        final q = verdict.worst.first;
        out.add(Insight('worstq', Mood.info, 'Question ${q.number == 0 ? '' : '${q.number} '}went worst: only ${pc((q.ratio * 10000).round())} of its marks were won, by ${plural(q.n, 'student')}.', Part.topics, [
          Fig('Worst question', pc((q.ratio * 10000).round()), ['${q.n} answers; ${(q.full * 100).round()}% won every mark, ${(q.zero * 100).round()}% won none.']),
        ], 30));
      }
    }
  }
  out.sort((a, b) => b.weight.compareTo(a.weight));
  return out.take(limit).toList();
}

/// The sentences for a supplementary exam: how the second chance went for those on its list, and nothing that sets them against a class.
List<Insight> secondInsights(Lens lens, GradeResult g, {String? cls, required Reach reach}) {
  final ds = lens.ds;
  final sc = secondChance(ds, g, cls: cls, sees: reach.seesSubject);
  if (sc.rows.isEmpty) return const [];
  final out = <Insight>[];
  final n = sc.rows.length;
  out.add(Insight('second', Mood.info, '${sc.sat} of $n second chances ${sc.sat == 1 ? 'has' : 'have'} a mark${sc.absent > 0 ? ', ${sc.absent} ${sc.absent == 1 ? 'was' : 'were'} missed' : ''}${sc.waiting > 0 ? ', ${sc.waiting} still to come' : ''}.', Part.klass,
      [Fig('Second chances', '${sc.sat} of $n', ['A second chance is one student in one subject on the list of this exam.', 'Said to be absent: ${sc.absent}. No mark yet: ${sc.waiting}.'])], 80));
  final a = sc.firstMean, b = sc.secondMean;
  if (a != null && b != null) {
    out.add(Insight('secondmean', b >= a ? Mood.good : Mood.watch, 'The second mark is ${pp(b - a)} points ${b >= a ? 'higher' : 'lower'} than the first on average: ${pc(a, digits: 1)} the first time, ${pc(b, digits: 1)} now.', Part.subject,
        [Fig('First and second mark', signed(b - a, digits: 1), ['Only those with both marks are counted: ${sc.both.length}.', 'First: ${pc(a, digits: 1)} on average. Second: ${pc(b, digits: 1)}.'])], 70));
  }
  if (sc.raised > 0) {
    out.add(Insight('raised', Mood.good, '${plural(sc.raised, 'mark')} ${sc.raised == 1 ? 'counts' : 'count'} for more than before.', Part.subject,
        [Fig('Marks that rose', '${sc.raised}', ['The mark that counts now against the first mark, after the school\'s own rule for this exam.', if (sc.lowered > 0) '${plural(sc.lowered, 'mark')} ${sc.lowered == 1 ? 'counts' : 'count'} for less, because the second mark replaces the first.'])], 60));
  }
  return out;
}

/// The sentences for one subject in one class (or the whole grade) for a teacher or a head.
List<Insight> subjectInsights(Lens lens, String exam, String grade, String subject, {String? cls, required Reach reach}) {
  final ds = lens.ds;
  final g = lens.grade(exam, grade);
  final sr = g?.subjects[subject];
  if (g == null || sr == null) return const [];
  final out = <Insight>[];
  final name = ds.subject(subject)?.name ?? '';
  final st = cls == null ? sr.grade : sr.byClass[cls];
  if (st == null || st.stat.n == 0) return const [];
  final what = cls == null ? g.grade.name : g.classes[cls]?.cls.name ?? '';
  final prevExam = lens.before(exam, grade);
  final prev = prevExam == null ? null : lens.grade(prevExam.id, grade);
  if (prev != null) {
    final m = subjectMoved(ds, g, prev, subject, cls: cls);
    if (m.n >= fewStudents && m.mean.abs() >= 200) {
      out.add(Insight('schange', m.mean > 0 ? Mood.good : Mood.bad, '$name in $what went ${_upDown(m.mean)} ${pp(m.mean)} points since ${ds.examTitle(prevExam!)} for the ${m.n} students who sat both.', Part.subject, [
        Fig('Change', signed(m.mean, digits: 1), ['Each student\'s $name score now minus last time, averaged over ${m.n} students.', '${m.up} went up, ${m.down} went down.']),
      ], 60, cls: cls, subject: subject));
    }
  }
  if (cls != null && !g.second) {
    final others = [for (final e in sr.byClass.entries) if (e.key != cls && e.value.stat.n >= fewStudents) e.value.stat];
    if (st.stat.n >= fewStudents && others.isNotEmpty) {
      var sum = 0.0, n = 0;
      for (final o in others) {
        sum += o.mean * o.n;
        n += o.n;
      }
      final d = st.stat.mean - sum / n;
      if (d.abs() >= 300) {
        out.add(Insight('sclass', d > 0 ? Mood.good : Mood.watch, '$name in $what is ${pp(d)} points ${d > 0 ? 'above' : 'below'} the other classes of the grade (${pc(st.stat.mean, digits: 1)} against ${pc(sum / n, digits: 1)}).', Part.subject, [
          Fig('Against other classes', signed(d, digits: 1), ['$what: ${pc(st.stat.mean, digits: 1)} over ${plural(st.stat.n, 'student')}.', 'The others together: ${pc(sum / n, digits: 1)} over ${plural(n, 'student')}.']),
        ], 45, cls: cls, subject: subject));
      }
    }
    final va = valueAdded(ds, g, subject, cls, before: prev);
    if (va.n == 0) {
      // nobody here has another subject to set it against: nothing to say
    } else if (va.few) {
      out.add(Insight('few', Mood.info, 'Only ${plural(va.n, 'student')} in $what: too few to judge $name against the others.', Part.subject, [Fig('Too few', '${va.n}', ['At least $fewStudents students are needed before a class is compared with the rest.'])], 20, cls: cls, subject: subject));
    } else if (va.vsOthers != null && va.clearOthers) {
      out.add(Insight('svalue', va.vsOthers! > 0 ? Mood.good : Mood.watch,
          'The same students did ${pp(va.vsOthers!)} points ${va.vsOthers! > 0 ? 'better' : 'worse'} in $name than in their other subjects, compared with the whole grade.', Part.subject, [
            Fig('Value added', signed(va.vsOthers, digits: 1), ['For each of ${va.n} students: $name minus the mean of their other subjects; the class\'s average minus the grade\'s average.', 'Wobble ${pp(va.seOthers)}: the figure is more than twice it.']),
          ], 50, cls: cls, subject: subject));
    }
  }
  // papers side by side
  if (sr.byPaper.length >= 2) {
    final ps = sr.byPaper.entries.where((e) => e.value.n >= fewStudents).toList()..sort((a, b) => a.value.mean.compareTo(b.value.mean));
    if (ps.length >= 2 && ps.last.value.mean - ps.first.value.mean >= 800) {
      out.add(Insight('papers', Mood.info, '${sr.paperNames[ps.first.key]} went ${pp(ps.last.value.mean - ps.first.value.mean)} points worse than ${sr.paperNames[ps.last.key]} (${pc(ps.first.value.mean, digits: 1)} against ${pc(ps.last.value.mean, digits: 1)}).', Part.subject, [
        Fig('Papers', pp(ps.last.value.mean - ps.first.value.mean), [for (final p in ps) '${sr.paperNames[p.key]}: ${pc(p.value.mean, digits: 1)} over ${plural(p.value.n, 'student')}']),
      ], 35, subject: subject));
    }
  }
  final under = st.scores.where((x) => x < passLine).length;
  if (st.stat.n >= fewStudents && under * 4 >= st.stat.n) {
    out.add(Insight('sunder', Mood.bad, '${plural(under, 'student')} (${(under * 100 / st.stat.n).round()}%) are under ${pc(passLine)} in $name.', Part.attention, [Fig('Under the pass line', '$under', ['Of ${st.stat.n} students in $what.'])], 65, cls: cls, subject: subject));
  }
  if (st.stat.n >= fewStudents && st.stat.sd >= 2000) {
    out.add(Insight('spread', Mood.info, 'The marks in $name are far apart: the middle half of the students lie between ${pc(st.stat.q1)} and ${pc(st.stat.q3)}.', Part.subject, [Fig('Spread', pp(st.stat.iqr), ['Lower quarter ${pc(st.stat.q1, digits: 1)}, middle ${pc(st.stat.median, digits: 1)}, upper quarter ${pc(st.stat.q3, digits: 1)}.', 'Standard spread ${pp(st.stat.sd)} points.'])], 25, cls: cls, subject: subject));
  }
  out.sort((a, b) => b.weight.compareTo(a.weight));
  return out;
}

/// Kind and useful sentences about one student. [staff]: names the class and may compare with it; a family reads only their own child's numbers.
List<Insight> studentInsights(List<HistoryPoint> history, String first, {required bool staff, String? upTo, List<String> topicsToWork = const [], String Function(AExam)? title}) {
  String t(AExam e) => title == null ? e.name : title(e);
  final p = profileOf(history, upTo: upTo);
  final last = p.latest;
  if (last == null || last.mean == null) return const [];
  final out = <Insight>[];
  final name = first;
  if (p.change != null) {
    final prev = p.points[p.points.length - 2];
    final d = p.change!;
    if (d >= 200) {
      out.add(Insight('s-up', Mood.good, '$name\'s mean went up ${pp(d)} points since ${t(prev.exam)}, from ${pc(prev.mean)} to ${pc(last.mean)}. Well done.', Part.student, [Fig('Change', signed(d, digits: 1), ['${last.exam.name}: ${pc(last.mean, digits: 1)}.', '${t(prev.exam)}: ${pc(prev.mean, digits: 1)}.'])], 60));
    } else if (d <= -200) {
      out.add(Insight('s-down', Mood.watch, '$name\'s mean is ${pp(d)} points lower than in ${t(prev.exam)} (${pc(prev.mean)} then, ${pc(last.mean)} now). It is worth finding out what changed.', Part.student, [Fig('Change', signed(d, digits: 1), ['${last.exam.name}: ${pc(last.mean, digits: 1)}.', '${t(prev.exam)}: ${pc(prev.mean, digits: 1)}.'])], 60));
    } else {
      out.add(Insight('s-same', Mood.info, '$name\'s mean stayed about the same (${pc(last.mean)}).', Part.student, [Fig('Change', signed(d, digits: 1), ['${last.exam.name}: ${pc(last.mean, digits: 1)}.', '${t(prev.exam)}: ${pc(prev.mean, digits: 1)}.'])], 30));
    }
  }
  if (p.strongest != null) {
    final s = p.strongest!;
    out.add(Insight('s-strong', Mood.good, '${s.name} is $name\'s strongest subject (${pc(s.score)}${s.band == null ? '' : ', ${s.band}'}).', Part.student, [Fig('Strongest subject', pc(s.score, digits: 1), [for (final x in p.subjects) '${x.name}: ${pc(x.score, digits: 1)}'])], 35));
  }
  if (p.weakest != null && p.subjects.length > 1 && p.strongest!.score - p.weakest!.score >= 500) {
    final s = p.weakest!;
    out.add(Insight('s-weak', Mood.watch, '${s.name} needs the most practice (${pc(s.score)}).${topicsToWork.isEmpty ? '' : ' Topics to go over: ${topicsToWork.take(3).join(', ')}.'}', Part.student,
        [Fig('Weakest subject', pc(s.score, digits: 1), [for (final x in p.subjects) '${x.name}: ${pc(x.score, digits: 1)}', if (topicsToWork.isNotEmpty) 'Topics under half mastered: ${topicsToWork.take(5).join(', ')}.'])], 55));
  }
  if (staff) {
    final lows = [for (final s in p.subjects) if (s.vsClass != null && s.vsClass! <= -1000) s];
    if (lows.isNotEmpty) {
      final s = lows.last;
      out.add(Insight('s-class', Mood.watch, '${s.name} is ${pp(s.vsClass!)} points under the class mean.', Part.student, [Fig('Against the class', signed(s.vsClass, digits: 1), [for (final x in p.subjects) if (x.vsClass != null) '${x.name}: ${signed(x.vsClass, digits: 1)}'])], 45));
    }
  }
  final f = forecast([for (final x in p.points) if (x.mean != null) x.mean!]);
  if (f != null) {
    out.add(Insight('s-next', Mood.info, 'If things carry on, the next exam is likely to be between ${pc(f.low)} and ${pc(f.high)}, most likely about ${pc(f.expected)} (${f.sureWords}).', Part.student, [
      Fig('Forecast', pc(f.expected, digits: 1), ['Made from the last ${f.n} exams: ${p.points.map((x) => pc(x.mean)).join(', ')}.', 'Only part of the trend is carried forward, and the range is wide while there are few exams.', 'It is a guide, not a promise.']),
    ], 20));
  }
  out.sort((a, b) => b.weight.compareTo(a.weight));
  return out;
}

// What a part of the page needs to know: the school's rows, what this person may see, and what is chosen now (exam, grade, class, subject, student).


import '../../ui/scope.dart';
import '../dataset.dart';
import '../engine.dart';
import '../insights.dart';
import '../load.dart';
import '../rights.dart';
import '../series.dart';
import '../topics.dart';

enum PageTab {
  overview('What matters'),
  grade('Grade'),
  klass('Class'),
  subject('Subject'),
  topics('Topics'),
  student('Student'),
  attention('Attention'),
  compare('Compare');

  const PageTab(this.title);
  final String title;
}

class Sel {
  const Sel({this.exam, this.grade, this.cls, this.subject, this.student});
  final String? exam, grade, cls, subject, student;

  Sel copy({Object? exam = _same, Object? grade = _same, Object? cls = _same, Object? subject = _same, Object? student = _same}) => Sel(
    exam: identical(exam, _same) ? this.exam : exam as String?,
    grade: identical(grade, _same) ? this.grade : grade as String?,
    cls: identical(cls, _same) ? this.cls : cls as String?,
    subject: identical(subject, _same) ? this.subject : subject as String?,
    student: identical(student, _same) ? this.student : student as String?,
  );
}

const Object _same = Object();

/// The school's rows and rights, with the questions a page asks of them.
class Ctx {
  Ctx(this.s, this.an, this.reach) : ds = an.dataset, lens = an.lens;
  final SchoolCtx s;
  final Analytics an;
  final Dataset ds;
  final Lens lens;
  final Reach reach;
  final _verdicts = <String, Verdict>{};

  /// Grades this person sees something of, in the school's order.
  List<AGrade> get grades => [
    for (final g in [...ds.grades]..sort((a, b) => a.position.compareTo(b.position)))
      if (reach.everything || reach.seesGrade(g.id) || ds.classes.any((c) => c.grade == g.id && !c.group && reach.touchesClass(c.id))) g,
  ];

  /// Classes of a grade this person sees something of.
  List<AClass> classes(String grade) => [
    for (final c in [...ds.classes]..sort((a, b) => a.name.compareTo(b.name)))
      if (c.grade == grade && !c.group && !c.closed && (reach.everything || reach.touchesClass(c.id))) c,
  ];

  /// Subjects of a grade with papers in [exam] that this person sees in at least one class (or in [cls]).
  List<ASubject> subjects(String exam, String grade, {String? cls}) {
    final ids = {for (final p in ds.papersOf(exam)) if (p.grade == grade) p.subject};
    return [
      for (final s in ds.subjects.where((s) => ids.contains(s.id)).toList()..sort((a, b) => a.position.compareTo(b.position)))
        if (reach.everything || (cls == null ? classes(grade).any((c) => reach.seesSubject(c.id, s.id)) : reach.seesSubject(cls, s.id))) s,
    ];
  }

  /// Exams this person can look at: those with papers for a grade they see and some mark, newest first.
  List<AExam> get exams {
    final seen = {for (final g in grades) g.id};
    return [
      for (final e in ds.examsInOrder.reversed)
        if (ds.papersOf(e.id).any((p) => seen.contains(p.grade)) && seen.any((g) => (lens.grade(e.id, g)?.entered ?? 0) > 0)) e,
    ];
  }

  /// The first exam, grade and class to show when nothing was asked for.
  Sel start({String? exam, String? grade, String? cls, String? subject, String? student}) {
    final ex = exams;
    final e = exam ?? (ex.isEmpty ? null : ex.first.id);
    var g = grade;
    if (g == null && cls != null) g = ds.cls(cls)?.grade;
    if (g == null && student != null) g = _gradeOfStudent(student, e);
    g ??= grades.isEmpty ? null : grades.first.id;
    var c = cls;
    if (c == null && g != null && !reach.seesGrade(g) && !reach.everything) {
      final mine = classes(g);
      if (mine.length == 1) c = mine.first.id;
    }
    return Sel(exam: e, grade: g, cls: c, subject: subject, student: student);
  }

  String? _gradeOfStudent(String student, String? exam) {
    for (final p in ds.placements) {
      if (p.student == student) return ds.cls(p.stream)?.grade;
    }
    return null;
  }

  String name(String? id) => id == null ? '' : (ds.cls(id)?.name ?? ds.subject(id)?.name ?? ds.grade(id)?.name ?? '');

  /// The teacher of a subject in a class, written only for those who may judge teachers (or for the teacher themself).
  String? teacher(String cls, String subject, String grade) {
    final ts = ds.teachersOf(cls, subject);
    if (ts.isEmpty) return null;
    if (!reach.mayJudgeTeachers(grade) && !ts.any(reach.teacherIds.contains)) return null;
    return ts.map((t) => reach.teacherIds.contains(t) ? 'You' : (ds.teachers[t] ?? '')).where((x) => x.isNotEmpty).join(' and ');
  }

  /// What the answers of an exam say for a grade (nothing when the school has none).
  Verdict verdict(String exam, String grade) => _verdicts.putIfAbsent('$exam|$grade', () {
    final g = lens.grade(exam, grade);
    if (g == null) return analyseAnswers(ds, GradeResult(ds.grade(grade)!, ds.scaleOf(grade)), const []);
    return analyseAnswers(ds, g, loadAnswers(s.db, exam));
  });

  /// Insights, kept with the rest until the rows change.
  List<Insight> sentences(Sel sel, {int limit = 8}) {
    final e = sel.exam, g = sel.grade;
    if (e == null || g == null) return const [];
    return an.keep('insights|${reach.hashCode}|$e|$g|${sel.cls}|$limit', () => gradeInsights(lens, e, g, cls: sel.cls, reach: reach, verdict: verdict(e, g), limit: limit));
  }
}

/// What the person has of the page: a family sees their child only; staff the parts their rights reach.
List<PageTab> availableTabs(Ctx c, Sel sel) {
  final r = c.reach;
  final g = sel.grade;
  final out = <PageTab>[PageTab.overview];
  if (g != null && (r.everything || r.seesGrade(g))) out.add(PageTab.grade);
  out.add(PageTab.klass);
  out.add(PageTab.subject);
  out.add(PageTab.topics);
  if (g != null && (r.everything || c.classes(g).any((x) => r.seesClass(x.id)))) out.add(PageTab.student);
  out.add(PageTab.attention);
  out.add(PageTab.compare);
  return out;
}

class Env {
  Env(this.c, this.sel, this._update, this.tab);
  final Ctx c;
  final Sel sel;
  final PageTab tab;
  final void Function(Sel Function(Sel), {PageTab? tab}) _update;

  /// Change what is chosen, and perhaps the part shown.
  void to(Sel Function(Sel) f, {PageTab? tab}) => _update(f, tab: tab);
  void open(PageTab t, {String? cls, String? subject, String? student, String? grade}) => _update((s) => s.copy(cls: cls ?? s.cls, subject: subject ?? s.subject, student: student ?? s.student, grade: grade ?? s.grade), tab: t);
}


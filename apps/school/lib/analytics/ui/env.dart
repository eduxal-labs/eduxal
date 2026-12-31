// What a part of the page needs to know: the school's rows, what this person may see, and what is chosen now (exam, grade, class, subject, student).


import '../../exams/types_data.dart' show weightText;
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

  /// Subjects of a grade that are in [exam] that this person sees in at least one class (or in [cls]).
  List<ASubject> subjects(String exam, String grade, {String? cls}) {
    final ids = ds.subjectsIn(exam);
    return [
      for (final s in ds.subjects.where((s) => s.grade == grade && ids.contains(s.id)).toList()..sort((a, b) => a.position.compareTo(b.position)))
        if (reach.everything || (cls == null ? classes(grade).any((c) => reach.seesSubject(c.id, s.id)) : reach.seesSubject(cls, s.id))) s,
    ];
  }

  /// Exams this person can look at: those of a grade they see with some mark, of every type, newest first.
  List<AExam> get exams {
    final seen = {for (final g in grades) g.id};
    return [
      for (final e in ds.allExams.reversed)
        if (ds.gradesIn(e.id).any((g) => seen.contains(g) && has(e.id, g))) e,
    ];
  }

  /// Has this exam a mark for this grade?
  bool has(String exam, String grade) => (lens.grade(exam, grade)?.entered ?? 0) > 0;

  /// The first exam, grade and class to show when nothing was asked for.
  Sel start({String? exam, String? grade, String? cls, String? subject, String? student}) {
    final ex = exams;
    var g = grade;
    if (g == null && cls != null) g = ds.cls(cls)?.grade;
    if (g == null && student != null) g = _gradeOfStudent(student, exam);
    // the newest exam of that grade; one for a few students only (supplementary) is not the first thing to show
    final mine = g == null ? ex : [for (final x in ex) if (has(x.id, g)) x];
    final e = exam ?? (mine.where((x) => !x.second).firstOrNull ?? mine.firstOrNull ?? ex.firstOrNull)?.id;
    g ??= e == null ? null : gradeFor(e, null);
    g ??= grades.isEmpty ? null : grades.first.id;
    var c = cls;
    if (c == null && g != null && !reach.seesGrade(g) && !reach.everything) {
      final mine = classes(g);
      if (mine.length == 1) c = mine.first.id;
    }
    return Sel(exam: e, grade: g, cls: c, subject: subject, student: student);
  }

  /// The grade to show for an exam: the one chosen when it is in the exam, else the first that has marks in it.
  String? gradeFor(String exam, String? grade) => grade != null && has(exam, grade) ? grade : ([for (final g in grades) if (has(exam, g.id)) g.id].firstOrNull ?? grade);

  /// What a consolidated exam, a year average or a supplementary exam is, in a sentence for the top of its analysis; null for a written test.
  String? about(String exam) {
    final e = ds.exam(exam);
    if (e == null || e.written) return null;
    String name(String id) => ds.exam(id) == null ? 'an exam that is no longer here' : ds.examTitle(ds.exam(id)!);
    if (e.second) return 'Supplementary exam${e.sources.isEmpty ? '' : ', a second chance for ${name(e.sources.first)}'}. Only the students on its list are here, so nothing is set against a whole class and nobody has a position.';
    final kind = e.type == 4 ? 'Year average' : 'Consolidated exam';
    if (e.sources.isEmpty) return '$kind. The school typed its marks. It has no papers or questions.';
    return '$kind, worked out from ${[for (var i = 0; i < e.sources.length; i++) '${name(e.sources[i])} (${weightText(e.weights[i])}%)'].join(', ')}. It has no papers or questions, and it is not counted again beside these exams over time.';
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
  final e = sel.exam == null ? null : c.ds.exam(sel.exam!);
  final out = <PageTab>[PageTab.overview];
  if (e != null && e.second) {
    // a second chance is about its own students: no whole grade, no lists by class, nothing to compare
    out.addAll([PageTab.klass, PageTab.subject, PageTab.topics]);
    if (g != null && (r.everything || c.classes(g).any((x) => r.seesClass(x.id)))) out.add(PageTab.student);
    return out;
  }
  if (g != null && (r.everything || r.seesGrade(g))) out.add(PageTab.grade);
  out.add(PageTab.klass);
  out.add(PageTab.subject);
  if (e == null || !e.blend) out.add(PageTab.topics);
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


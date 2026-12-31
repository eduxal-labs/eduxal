// Who may see what in the analysis: exactly what the school's rights give today (Access), nothing more.
//  - the owner and those with the right over the whole school or a whole grade see everything of it;
//  - a class teacher (or whoever holds reports for the class) sees the whole class;
//  - a teacher sees the subjects they teach, in the classes they teach them in, and nothing of the rest of the class (no total, no position);
//  - a student or a guardian sees only their own child, only what was published on report cards, with no one else's marks or names.
// Rights are read once for a school's data and kept in a [Reach].

import '../data/access.dart';
import '../data/catalogue.dart' show Paths;
import 'dataset.dart';

class Reach {
  Reach({
    this.everything = false,
    this.wholeClasses = const {},
    this.subjectsIn = const {},
    this.wholeGrades = const {},
    this.children = const [],
    this.me = '',
    this.teacherIds = const {},
  });

  /// The owner: all of it.
  final bool everything;

  /// Classes seen whole (every subject, totals and positions).
  final Set<String> wholeClasses;

  /// Class -> the subjects seen there when not seen whole.
  final Map<String, Set<String>> subjectsIn;

  /// Grades seen whole: every class of them is seen whole.
  final Set<String> wholeGrades;

  /// Students this person is the guardian of (or is), as a family.
  final List<String> children;
  final String me;

  /// The ids this person is as a teacher (their own user id).
  final Set<String> teacherIds;

  static Reach nobody = Reach();

  bool get family => children.isNotEmpty;
  bool get staff => everything || wholeClasses.isNotEmpty || subjectsIn.values.any((s) => s.isNotEmpty);
  bool get any => staff || family;

  bool seesClass(String cls) => everything || wholeClasses.contains(cls);
  bool seesGrade(String grade) => everything || wholeGrades.contains(grade);
  bool seesSubject(String cls, String subject) => seesClass(cls) || (subjectsIn[cls]?.contains(subject) ?? false);

  /// Sees something of this class (the whole of it or a subject).
  bool touchesClass(String cls) => seesClass(cls) || (subjectsIn[cls]?.isNotEmpty ?? false);

  /// May compare teachers: only those who see the whole grade; a teacher sees their own lines only.
  bool mayJudgeTeachers(String grade) => seesGrade(grade);

  /// Sees the school over all its grades.
  bool seesSchool(Dataset ds) => everything || (ds.grades.isNotEmpty && ds.grades.every((g) => seesGrade(g.id) || !ds.classes.any((c) => c.grade == g.id && !c.group)));

  bool ownChild(String student) => children.contains(student);

  /// May open the marks of this student as staff: sees their class whole.
  bool seesStudent(Dataset ds, String student, String grade) {
    final cls = ds.classOf(student, grade);
    return cls != null && seesClass(cls);
  }
}

bool _family(Grant g) {
  const own = {Rel.guardian, Rel.student};
  if (own.contains(g.rule) || own.contains(g.guard)) return true;
  if (g.path == null) return false;
  final by = Paths.relationship(g.path!);
  return by.startsWith('guardians.user') || by.startsWith('students.user');
}

bool _teachesOnly(Grant g) => g.rule == Rel.teaches || (g.path != null && Paths.relationship(g.path!).startsWith('allocations.teacher'));

/// Does a grant of the school cover this place: the school, or one of the places in the chain, with its condition and no row guard.
bool _covers(Access a, Grant g, List<Place> chain) =>
    g.guard == null &&
    (g.scope == Scope.school || chain.any((c) => c.scope == g.scope && c.object == g.object)) &&
    (g.rule == null || a.relation(g.rule!).on(chain)) &&
    (g.path == null || g.storeLimit || a.pathFacts(g.path!).on(chain));

/// May this person see all of a class (not only the subjects they teach in it)?
bool _wholeClass(Access a, String cls, String grade) {
  if (a.owner) return true;
  final chain = <Place>[(scope: Scope.stream, object: cls), (scope: Scope.grade, object: grade)];
  for (final table in const ['reports']) {
    final r = a.catalogue.table(table);
    final act = r?.action('view');
    if (r == null || act == null) continue;
    for (final g in a.grants) {
      if (g.resource != r.id || g.action != act.id || _family(g) || _teachesOnly(g)) continue;
      if (_covers(a, g, chain)) return true;
    }
  }
  return false;
}

/// What this person may see of the school's marks, from their rights and the school's classes.
Reach reachOf(Access a, Dataset ds) {
  final family = [...a.children];
  if (a.owner) return Reach(everything: true, children: family, me: a.me, wholeGrades: {for (final g in ds.grades) g.id});
  final whole = <String>{};
  final subjectsIn = <String, Set<String>>{};
  final wholeGrades = <String>{};
  for (final g in ds.grades) {
    final open = [for (final c in ds.classes) if (c.grade == g.id && !c.group && !a.shut.contains(c.id)) c];
    var all = open.isNotEmpty;
    for (final c in open) {
      if (_wholeClass(a, c.id, g.id)) {
        whole.add(c.id);
      } else {
        all = false;
        final seen = <String>{};
        for (final s in ds.subjects) {
          if (s.grade != g.id) continue;
          final chain = <Place>[(scope: Scope.stream, object: c.id), (scope: Scope.subject, object: s.id), (scope: Scope.grade, object: g.id)];
          if (a.canAsStaff('results', 'view', chain) && (a.teaching.any((t) => t.stream == c.id && t.subject == s.id) || a.canFully('results', 'view', chain))) seen.add(s.id);
        }
        if (seen.isNotEmpty) subjectsIn[c.id] = seen;
      }
    }
    if (all) wholeGrades.add(g.id);
  }
  return Reach(wholeClasses: whole, subjectsIn: subjectsIn, wholeGrades: wholeGrades, children: family, me: a.me, teacherIds: {a.me});
}

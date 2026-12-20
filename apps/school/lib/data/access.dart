// What this user can do in one school, computed on the device from the school's own tables and its
// last Ready frame. A role is a list of permission lines (permissions) and a list of holders
// (relations: kind 0 a user, 1 a department, 2 everyone in the school). A line may carry an "only
// where" condition (the relation in Ready.can[].rule): it then applies only where the user has
// that relationship (guardian of the student, teaches the class and subject, class teacher, head
// of the department, a teacher here, on the staff here), worked out here from guardians,
// allocations, placements, relations, assignments, teachers and staff. Row guards (own row,
// author, colleague) are left to the school. Sections come from this, never from role names,
// because schools edit and clone roles.

import 'catalogue.dart';
import 'db.dart';
import 'ids.dart';

/// Scopes a role can be held at (relations.resource).
abstract final class Scope {
  static const school = 0;
  static const grade = 1;
  static const stream = 2;
  static const subject = 3;
  static const student = 4;
  static const department = 5;
}

/// Who holds a role (relations.kind).
abstract final class Holder {
  static const user = 0;
  static const department = 1;

  /// Everyone in the school; the holder is the school id.
  static const everyone = 2;
}

/// Relationships (catalogue.relations). 1, 2, 3, 5, 6 and 7 are "only where" conditions on a
/// line; 0, 4 and 9 are row guards.
abstract final class Rel {
  static const self = 0;
  static const guardian = 1;
  static const teaches = 2;
  static const klass = 3;
  static const author = 4;
  static const department = 5;
  static const teacher = 6;
  static const staff = 7;
  static const member = 8;
  static const colleague = 9;
}

/// What one relationship covers for this user. `universal` true = everything, false = nothing
/// (not a teacher, not on the staff); null = the sets decide.
class RelFacts {
  bool? universal;
  final students = <String>{};
  final streams = <String>{};
  final grades = <String>{};
  final subjects = <String>{};
  final departments = <String>{};

  /// "stream|subject" pairs, for "teaches" (per subject).
  Set<String>? pairs;

  /// Holds somewhere at all.
  bool get any => universal ?? (students.isNotEmpty || streams.isNotEmpty || grades.isNotEmpty || subjects.isNotEmpty || departments.isNotEmpty);

  /// Holds for a target described by `chain` (the target and the places above it).
  bool on(List<({int scope, String object})> chain) {
    if (universal != null) return universal!;
    if (chain.isEmpty) return any;
    if (chain.any((c) => c.scope == Scope.school)) return true;
    final subject = chain.where((c) => c.scope == Scope.subject).map((c) => c.object).firstOrNull;
    final inStreams = chain.where((c) => c.scope == Scope.stream).map((c) => c.object).toList();
    if (pairs != null && subject != null && inStreams.isNotEmpty) return inStreams.any((st) => pairs!.contains('$st|$subject'));
    return chain.any(
      (c) => switch (c.scope) {
        Scope.student => students.contains(c.object),
        Scope.stream => streams.contains(c.object),
        Scope.grade => grades.contains(c.object),
        Scope.subject => subjects.contains(c.object),
        Scope.department => departments.contains(c.object),
        _ => false,
      },
    );
  }
}

typedef Place = ({int scope, String object});

class Held {
  const Held(this.role, this.scope, this.object, this.expires, {this.kind = Holder.user});
  final String role;
  final int scope;
  final String object;
  final int? expires;

  /// relations.kind: held as a person, through a department, or by everyone in the school.
  final int kind;
  bool get everyone => kind == Holder.everyone;
}

/// Office areas: the name the user sees and the tables behind each.
class Area {
  const Area(this.key, this.title, this.tables);
  final String key;
  final String title;
  final List<String> tables;
}

const areas = [
  Area('people', 'People', ['memberships', 'staff', 'teachers', 'departments', 'assignments']),
  Area('roles', 'Roles and access', ['roles', 'relations', 'permissions']),
  Area('students', 'Students', ['students', 'placements', 'identifiers', 'guardians']),
  Area('terms', 'Terms and timetable', ['terms', 'streams', 'schedules', 'periods', 'timetables', 'slots', 'allocations']),
  Area('exams', 'Exams and reports', ['exams', 'papers', 'reports', 'lines']),
  Area('fees', 'Fees', ['structures', 'fees', 'invoices', 'items', 'waivers', 'payments', 'settlements', 'requests']),
  Area('notices', 'Notices', ['notices', 'targets']),
  Area('health', 'Health', ['conditions', 'visits']),
  Area('discipline', 'Discipline', ['incidents']),
];

/// One grant from the school's Ready frame: may do `action` on `resource` at `scope` (on
/// `object`), only where the user has the relationship `rule` (the line's "only where" condition,
/// e.g. only students they are a guardian of), narrowed to single rows by the row `guard` (own
/// row, rows they authored, colleagues).
class Grant {
  const Grant(this.resource, this.action, this.scope, this.object, this.guard, this.rule);
  final int resource;
  final int action;
  final int scope;
  final String? object;
  final int? guard;
  final int? rule;

  factory Grant.fromJson(Map j) => Grant(j['r'] as int, j['a'] as int, j['s'] as int, j['o'] as String?, j['g'] as int?, j['u'] as int?);
  Map<String, Object?> toJson() => {'r': resource, 'a': action, 's': scope, 'o': object, 'g': guard, 'u': rule};
}

class Access {
  Access._(this.me, this.owner, this.grants, this.held, this.children, this.teaching, this.classStreams, this.catalogue, this._rel);

  final String me;
  final bool owner;

  /// What the school says this user may do (from its last Ready frame).
  final List<Grant> grants;

  /// Roles held, with scope (for the plain-words role line). Includes roles held by everyone in
  /// the school (`everyone`).
  final List<Held> held;

  /// Students this user is a guardian of (hex).
  final List<String> children;

  /// Allocations this user teaches: (allocation, stream, subject) hex.
  final List<({String allocation, String stream, String subject})> teaching;

  /// Streams held through a role given on that stream (class teacher, register cover), with expiry.
  final Map<String, int?> classStreams;

  final Catalogue catalogue;

  /// What each relationship covers for this user, by relation id.
  final Map<int, RelFacts> _rel;

  /// `ready` is the stored Ready frame ({owner, can: [grant json]}); null before the first sync.
  static Access compute(Db db, String meHex, Catalogue catalogue, [Map<String, dynamic>? ready]) {
    final me = bytesOf(meHex);
    final now = DateTime.now().millisecondsSinceEpoch;
    final owner = ready?['owner'] == true || db.count('SELECT count(*) FROM memberships WHERE user = ? AND owner = 1 AND status = 1', [me]) > 0;
    final grants = [for (final g in (ready?['can'] as List? ?? const [])) Grant.fromJson(g as Map)];

    final held = <Held>[];
    for (final r in db.select(
      'SELECT r.role, r.resource, r.object, r.kind, r.expires FROM relations r JOIN roles o ON o.id = r.role WHERE o.enabled = 1 AND (r.expires IS NULL OR r.expires > ?) '
      'AND (r.kind = 2 OR (r.kind = 0 AND r.holder = ?) OR (r.kind = 1 AND r.holder IN (SELECT department FROM assignments WHERE staff = ?)))',
      [now, me, me],
    )) {
      held.add(Held(hexOf(r['role']), r['resource'] as int, hexOf(r['object']), r['expires'] as int?, kind: (r['kind'] as int?) ?? 0));
    }
    final teaching = [
      for (final a in db.select('SELECT id, stream, subject FROM allocations WHERE teacher = ?', [me]))
        (allocation: hexOf(a['id']), stream: hexOf(a['stream']), subject: hexOf(a['subject'])),
    ];
    final children = [for (final g in db.select('SELECT student FROM guardians WHERE user = ?', [me])) hexOf(g['student'])];
    final classStreams = <String, int?>{};
    for (final h in held) {
      if (h.scope == Scope.stream && !h.everyone) classStreams[h.object] = h.expires;
    }

    // Only the relationships the grants use.
    final used = {for (final g in grants) ?g.rule};
    final rel = <int, RelFacts>{};
    if (used.isNotEmpty) {
      final streamGrade = {for (final r in db.select('SELECT id, grade FROM streams')) hexOf(r['id']): r['grade'] == null ? null : hexOf(r['grade'])};
      final studentStreams = <String, List<String>>{};
      final streamStudents = <String, List<String>>{};
      for (final r in db.select('SELECT stream, student FROM placements WHERE "left" IS NULL')) {
        studentStreams.putIfAbsent(hexOf(r['student']), () => []).add(hexOf(r['stream']));
        streamStudents.putIfAbsent(hexOf(r['stream']), () => []).add(hexOf(r['student']));
      }
      void addStreams(RelFacts f, Iterable<String> streams) {
        for (final st in streams) {
          f.streams.add(st);
          final g = streamGrade[st];
          if (g != null) f.grades.add(g);
          f.students.addAll(streamStudents[st] ?? const []);
        }
      }

      for (final id in used) {
        final f = rel[id] = RelFacts();
        switch (id) {
          case Rel.guardian:
            f.students.addAll(children);
            for (final c in children) {
              for (final st in studentStreams[c] ?? const <String>[]) {
                f.streams.add(st);
                final g = streamGrade[st];
                if (g != null) f.grades.add(g);
              }
            }
            for (final a in db.select('SELECT stream, subject FROM allocations')) {
              if (f.streams.contains(hexOf(a['stream']))) f.subjects.add(hexOf(a['subject']));
            }
          case Rel.teaches:
            f.pairs = {for (final t in teaching) '${t.stream}|${t.subject}'};
            f.subjects.addAll(teaching.map((t) => t.subject));
            addStreams(f, {for (final t in teaching) t.stream});
          case Rel.klass:
            addStreams(f, classStreams.keys);
          case Rel.department:
            f.departments.addAll([for (final r in db.select('SELECT department FROM assignments WHERE staff = ? AND head = 1', [me])) hexOf(r['department'])]);
          case Rel.teacher:
            f.universal = db.count('SELECT count(*) FROM teachers t JOIN staff s ON s.user = t.user WHERE t.user = ? AND s.status <> 2', [me]) > 0;
          case Rel.staff:
            f.universal = db.count('SELECT count(*) FROM staff WHERE user = ? AND status <> 2', [me]) > 0;
          case Rel.member:
            f.universal = true;
          default:
            // Not a condition the device knows: trust the school, which sent the grant.
            f.universal = true;
        }
      }
    }
    return Access._(meHex, owner, grants, held, children, teaching, classStreams, catalogue, rel);
  }

  /// What relationship `id` covers for this user (empty when no grant uses it).
  RelFacts relation(int id) => _rel[id] ?? RelFacts();

  /// A grant can apply somewhere: no condition, or the user has that relationship somewhere.
  bool applies(Grant g) => g.rule == null || relation(g.rule!).any;

  Iterable<Grant> _for(String table, String action) {
    final r = catalogue.table(table);
    final a = r?.action(action);
    if (r == null || a == null) return const [];
    return grants.where((g) => g.resource == r.id && g.action == a.id);
  }

  /// May do `action` on `table` somewhere at all (decides whether a list or button shows).
  bool anywhere(String table, String action) => owner || _for(table, action).any(applies);

  /// May do `action` on `table` at one of `chain` (the target and the places above it), or
  /// school-wide. A line with an "only where" condition counts only where the user has that
  /// relationship to the target (with no target: anywhere they have it). Row guards (own row,
  /// author, colleague) are enforced by the school.
  bool can(String table, String action, [List<Place> chain = const []]) {
    if (owner) return true;
    return _for(table, action).any(
      (g) =>
          (g.scope == Scope.school || chain.any((c) => c.scope == g.scope && c.object == g.object)) &&
          (g.rule == null || relation(g.rule!).on(chain)),
    );
  }

  /// Holds `action` on `resource` over the whole school, unconditionally or with the same
  /// condition and guard, so they may put it on a role or hand on a role that has it (the
  /// school's own rule).
  bool holdsFully(int resource, int action, {int? guard, int? relation}) =>
      owner ||
      grants.any((g) => g.resource == resource && g.action == action && g.scope == Scope.school && (g.rule == null || g.rule == relation) && (g.guard == null || g.guard == guard));

  /// Holds a write on any of `tables` for the whole school, with no guard and no condition that
  /// narrows it to some places.
  bool _writesSchoolWide(List<String> tables) {
    for (final t in tables) {
      final r = catalogue.table(t);
      if (r == null) continue;
      for (final g in grants) {
        if (g.resource != r.id || g.scope != Scope.school || g.guard != null) continue;
        if (g.rule != null && relation(g.rule!).universal != true) continue;
        if (!(r.actionId(g.action)?.read ?? true)) return true;
      }
    }
    return false;
  }

  /// Office areas this user holds, in a fixed order.
  List<Area> get officeAreas => owner ? areas : [for (final a in areas) if (_writesSchoolWide(a.tables)) a];

  bool get hasChildren => children.isNotEmpty;
  bool get hasClasses => teaching.isNotEmpty || classStreams.isNotEmpty;
  bool get hasOffice => officeAreas.isNotEmpty;

  /// Streams on the Classes page: taught or held, each once.
  Set<String> get streams => {...teaching.map((t) => t.stream), ...classStreams.keys};
}

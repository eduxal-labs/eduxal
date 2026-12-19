// What this user can do in one school, computed on the device from the school's own tables:
// memberships (owner), relations (roles held, with scope and expiry), roles with a source
// (allocations -> subject teacher, guardians -> guardian, department heads), and permissions.
// Sections come from this, never from role names, because schools edit and clone roles.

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

/// Role sources (roles.source).
abstract final class Source {
  static const manual = 0;
  static const allocations = 1;
  static const guardians = 2;
  static const heads = 3;
}

typedef Place = ({int scope, String object});

class Held {
  const Held(this.role, this.scope, this.object, this.expires);
  final String role;
  final int scope;
  final String object;
  final int? expires;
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
/// `object`), narrowed by a relation `guard` (e.g. only children they are a guardian of).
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
  Access._(this.me, this.owner, this.grants, this.held, this.children, this.teaching, this.classStreams, this.catalogue);

  final String me;
  final bool owner;

  /// What the school says this user may do (from its last Ready frame).
  final List<Grant> grants;

  /// Roles held, with scope (for the plain-words role line).
  final List<Held> held;

  /// Students this user is a guardian of (hex).
  final List<String> children;

  /// Allocations this user teaches: (allocation, stream, subject) hex.
  final List<({String allocation, String stream, String subject})> teaching;

  /// Streams held through a role at stream scope (class teacher, register cover), with expiry.
  final Map<String, int?> classStreams;

  final Catalogue catalogue;

  /// `ready` is the stored Ready frame ({owner, can: [grant json]}); null before the first sync.
  static Access compute(Db db, String meHex, Catalogue catalogue, [Map<String, dynamic>? ready]) {
    final me = bytesOf(meHex);
    final now = DateTime.now().millisecondsSinceEpoch;
    final owner = ready?['owner'] == true || db.count('SELECT count(*) FROM memberships WHERE user = ? AND owner = 1 AND status = 1', [me]) > 0;
    final grants = [for (final g in (ready?['can'] as List? ?? const [])) Grant.fromJson(g as Map)];

    final roles = {for (final r in db.select('SELECT id, source FROM roles WHERE enabled = 1')) hexOf(r['id']): (r['source'] as int?) ?? 0};
    final held = <Held>[];
    for (final r in db.select(
      'SELECT role, resource, object, expires FROM relations WHERE (expires IS NULL OR expires > ?) '
      'AND ((kind = 0 AND holder = ?) OR (kind = 1 AND holder IN (SELECT department FROM assignments WHERE staff = ?)))',
      [now, me, me],
    )) {
      final role = hexOf(r['role']);
      if (roles.containsKey(role)) held.add(Held(role, r['resource'] as int, hexOf(r['object']), r['expires'] as int?));
    }
    final teaching = [
      for (final a in db.select('SELECT id, stream, subject FROM allocations WHERE teacher = ?', [me]))
        (allocation: hexOf(a['id']), stream: hexOf(a['stream']), subject: hexOf(a['subject'])),
    ];
    final children = [for (final g in db.select('SELECT student FROM guardians WHERE user = ?', [me])) hexOf(g['student'])];
    final classStreams = <String, int?>{};
    for (final h in held) {
      if (h.scope == Scope.stream && roles[h.role] == Source.manual) classStreams[h.object] = h.expires;
    }
    return Access._(meHex, owner, grants, held, children, teaching, classStreams, catalogue);
  }

  Iterable<Grant> _for(String table, String action) {
    final r = catalogue.table(table);
    final a = r?.action(action);
    if (r == null || a == null) return const [];
    return grants.where((g) => g.resource == r.id && g.action == a.id);
  }

  /// May do `action` on `table` somewhere at all (decides whether a list or button shows).
  bool anywhere(String table, String action) => owner || _for(table, action).isNotEmpty;

  /// May do `action` on `table` at one of `chain` (the target and the places above it), or
  /// school-wide. Relation guards (e.g. only their own child) are enforced by the school; here a
  /// guarded grant counts for any target.
  bool can(String table, String action, [List<Place> chain = const []]) {
    if (owner) return true;
    return _for(table, action).any(
      (g) => g.guard != null || (g.scope == Scope.school) || chain.any((c) => c.scope == g.scope && c.object == g.object),
    );
  }

  /// Holds a write on any of `tables` for the whole school, with no guard.
  bool _writesSchoolWide(List<String> tables) {
    for (final t in tables) {
      final r = catalogue.table(t);
      if (r == null) continue;
      for (final g in grants) {
        if (g.resource != r.id || g.scope != Scope.school || g.guard != null) continue;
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

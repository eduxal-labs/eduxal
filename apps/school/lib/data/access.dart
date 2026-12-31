// What this user can do in one school, computed on the device from the school's own tables and its
// last Ready frame. A role is a list of permission lines (permissions) and a list of holders
// (relations: kind 0 a user, 1 a department, 2 everyone in the school). A line may carry an "only
// where" condition (the relation in Ready.can[].rule): it then applies only where the user has
// that relationship (guardian of the student, teaches the class and subject, class teacher, head
// of the department, a teacher here, on the staff here), worked out here from guardians,
// allocations, placements, relations, assignments, teachers and staff. Row guards (own row,
// author, colleague) are left to the school. Sections come from this, never from role names,
// because schools edit and clone roles.
//
// A line can instead carry an open condition (`path`, "route@relationship": "only where I am
// guardian of a student"). The device does not walk arbitrary routes. It judges such a line by its
// relationship alone, mapped onto the same facts as the older conditions: guardians.user.student
// (and its primary/fees/pickup kinds) like "guardian of the student", allocations.teacher.* like
// "teaches the class / subject / class and subject", assignments.staff.department(+head) like
// "member / head of the department". Relationships it cannot judge here (author of a row, reader
// of a notice, anything new) count as "may apply": actions show and the school, which enforces
// every route exactly, refuses what does not hold. A path line never counts as school-wide for
// Office sections or role management.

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
  static const student = 10;
  static const belongs = 11;
  static const heads = 12;
  static const deputies = 13;
  static const deputy = 14;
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
    // Decided at the most specific place given: a student is judged as that student (being the
    // guardian of a child in the same grade must not count), a class as that class, and so on.
    // The places above the target only matter when nothing more specific is named.
    for (final level in const [Scope.student, Scope.stream, Scope.subject, Scope.grade, Scope.department]) {
      final at = chain.where((c) => c.scope == level).map((c) => c.object).toList();
      if (at.isEmpty) continue;
      final set = switch (level) {
        Scope.student => students,
        Scope.stream => streams,
        Scope.subject => subjects,
        Scope.grade => grades,
        _ => departments,
      };
      return at.any(set.contains);
    }
    return false;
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
  Area('people', 'Staff', ['memberships', 'staff', 'teachers', 'departments', 'assignments']),
  Area('roles', 'Roles', ['roles', 'relations', 'permissions']),
  Area('students', 'Students', ['students', 'placements', 'identifiers', 'guardians']),
  Area('terms', 'Timetable', ['terms', 'streams', 'schedules', 'periods', 'timetables', 'slots', 'allocations']),
  Area('exams', 'Exams and reports', ['exams', 'papers', 'reports', 'lines']),
  Area('fees', 'Fees', ['structures', 'fees', 'invoices', 'items', 'waivers', 'payments', 'settlements', 'requests']),
  Area('notices', 'Notices', ['notices', 'targets']),
  Area('health', 'Health', ['conditions', 'visits']),
  Area('discipline', 'Discipline', ['incidents', 'cases']),
  Area('charges', 'Charges', ['damages']),
];

/// A kind of records with a page of its own (the old Records page was split into these): its key, name, and the
/// tables whose list a person must be allowed to read for it to show.
class RecordArea {
  const RecordArea(this.key, this.title, this.reads);
  final String key;
  final String title;
  final List<String> reads;
}

const recordAreas = [
  RecordArea('library', 'Library', ['books', 'loans']),
  RecordArea('labs', 'Laboratories', ['labs', 'bookings']),
  RecordArea('boarding', 'Boarding', ['houses', 'beds']),
  RecordArea('kitchen', 'Kitchen', ['meals', 'menus']),
  RecordArea('stores', 'Stores', ['stores', 'stock']),
  RecordArea('equipment', 'Equipment', ['assets']),
];

/// Store kinds (stores.kind) that have no area of their own: General and Dispensary stock is listed in Stores (Boarding stock too
/// while Boarding is switched off, so it stays reachable).
const storesOwnKinds = [0, 4];

/// One grant from the school's Ready frame: may do `action` on `resource` at `scope` (on
/// `object`), only where the user has the relationship `rule` (the line's "only where" condition,
/// e.g. only students they are a guardian of), narrowed to single rows by the row `guard` (own
/// row, rows they authored, colleagues).
class Grant {
  const Grant(this.resource, this.action, this.scope, this.object, this.guard, this.rule, {this.path});
  final int resource;
  final int action;
  final int scope;
  final String? object;
  final int? guard;
  final int? rule;

  /// The open "only where" condition (Ready.can[].path), "route@relationship".
  final String? path;

  /// A store limit (guard 11): `path` lists the store kinds the line covers, "3" or "1,5", not a route.
  bool get storeLimit => guard == storeGuard;

  /// The store kinds a store limit names.
  Set<int> get storeKinds => storeLimit ? {for (final k in (path ?? '').split(',')) ?int.tryParse(k.trim())} : const {};

  /// Has an "only where" condition of either kind (a store limit is not one).
  bool get conditioned => rule != null || (path != null && !storeLimit);

  /// An open condition to judge by relationship: a path that is not a store limit.
  bool get routed => path != null && !storeLimit;

  factory Grant.fromJson(Map j) => Grant(j['r'] as int, j['a'] as int, j['s'] as int, j['o'] as String?, j['g'] as int?, j['u'] as int?, path: j['p'] as String?);
  Map<String, Object?> toJson() => {'r': resource, 'a': action, 's': scope, 'o': object, 'g': guard, 'u': rule, if (path != null) 'p': path};
}

/// Guard 11 (catalogue guards): the line covers only stores of the kinds its `path` names.
const storeGuard = 11;

class Access {
  Access._(this.me, this.owner, this.grants, this.held, this.children, this.teaching, this.classStreams, this.catalogue, this._rel, this._paths, {this.shut = const {}, this.self, this.online = false, this.offline = true, this.test = false, this.teacher = false, this.staff = false, this.boarding = false, this.published = false});

  /// This is the online school (lib/online/), and whether I am one of its teachers.
  final bool online;

  /// The school has the ordinary school features (terms, classes and fees run by the school): Offline, not Online.
  final bool offline;
  final bool teacher;

  /// I am on the school's staff (a staff row that is not marked left): teachers are staff too. Staff have their own Pay page.
  final bool staff;

  /// The school's boarding setting is on (keeping.boarding): Boarding shows only then.
  final bool boarding;

  /// A timetable is published and has lessons: everyone may see it (Academics > Timetable).
  final bool published;

  /// A Test school (either type): shows the Test tools. It shows exactly its own type's screens.
  final bool test;

  /// My own student record when I am a student of this school (students.user); also in [children].
  final String? self;

  /// A student who only sees their own records (no children of their own here).
  bool get studentOnly => self != null && children.length == 1;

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

  /// Classes the school has deleted (closed): they stay in the school's records, but not on anyone's list of classes.
  final Set<String> shut;

  /// What this user teaches in classes that are still open (the lists of classes and work leave out deleted ones).
  List<({String allocation, String stream, String subject})> get liveTeaching => [for (final t in teaching) if (!shut.contains(t.stream)) t];

  /// Streams held through a role given on that stream (class teacher, register cover), with expiry.
  final Map<String, int?> classStreams;

  final Catalogue catalogue;

  /// What each relationship covers for this user, by relation id.
  final Map<int, RelFacts> _rel;

  /// What each open condition's relationship covers for this user, by relationship key.
  final Map<String, RelFacts> _paths;

  /// `ready` is the stored Ready frame ({owner, can: [grant json]}); null before the first sync.
  static Access compute(Db db, String meHex, Catalogue catalogue, [Map<String, dynamic>? ready, bool online = false, bool offline = true, bool test = false]) {
    final me = bytesOf(meHex);
    final now = DateTime.now().millisecondsSinceEpoch;
    final owner = ready?['owner'] == true || db.count('SELECT count(*) FROM memberships WHERE user = ? AND owner = 1 AND status = 1', [me]) > 0;
    final sent = [for (final g in (ready?['can'] as List? ?? const [])) Grant.fromJson(g as Map)];

    final held = <Held>[];
    for (final r in db.select(
      'SELECT r.role, r.resource, r.object, r.kind, r.expires FROM relations r JOIN roles o ON o.id = r.role WHERE o.enabled = 1 AND (r.expires IS NULL OR r.expires > ?) '
      'AND (r.kind = 2 OR (r.kind = 0 AND r.holder = ?) OR (r.kind = 1 AND r.holder IN (SELECT department FROM assignments WHERE staff = ?)))',
      [now, me, me],
    )) {
      held.add(Held(hexOf(r['role']), r['resource'] as int, hexOf(r['object']), r['expires'] as int?, kind: (r['kind'] as int?) ?? 0));
    }
    // A grant on a place (a class, a grade) comes from a role held there. The Ready frame does not
    // say until when, so drop those whose holding has ended since (register cover that expired);
    // the school refuses them already, and sends a fresh Ready on the next connect.
    final places = {for (final h in held) '${h.scope}|${h.object}'};
    final grants = [for (final g in sent) if (g.scope == Scope.school || places.contains('${g.scope}|${g.object}')) g];
    final teaching = [
      for (final a in db.select('SELECT id, stream, subject FROM allocations WHERE teacher = ?', [me]))
        (allocation: hexOf(a['id']), stream: hexOf(a['stream']), subject: hexOf(a['subject'])),
    ];
    // the student record that is me (a student who signs in), listed like a child of mine
    String? self;
    try {
      final r = db.first('SELECT id FROM students WHERE user = ? AND status = 0 LIMIT 1', [me]);
      if (r != null) self = hexOf(r['id']);
    } catch (_) {
      // data from before students could sign in
    }
    final children = [?self, for (final g in db.select('SELECT student FROM guardians WHERE user = ?', [me])) if (hexOf(g['student']) != self) hexOf(g['student'])];
    final classStreams = <String, int?>{};
    for (final h in held) {
      if (h.scope == Scope.stream && !h.everyone) classStreams[h.object] = h.expires;
    }

    // Only the relationships the grants use.
    final used = {for (final g in grants) ?g.rule};
    final usedPaths = {for (final g in grants) if (g.routed) Paths.relationship(g.path!)};
    final rel = <int, RelFacts>{};
    final paths = <String, RelFacts>{};
    if (used.isNotEmpty || usedPaths.isNotEmpty) {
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
          case Rel.guardian || Rel.student:
            // guardian: my children; student: the student I am
            final mine = id == Rel.student ? [?self] : [for (final c in children) if (c != self) c];
            f.students.addAll(mine);
            for (final c in mine) {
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
          case Rel.belongs:
            f.departments.addAll([for (final r in db.select('SELECT department FROM assignments WHERE staff = ?', [me])) hexOf(r['department'])]);
          case Rel.deputy:
            f.departments.addAll([for (final r in db.select('SELECT department FROM assignments WHERE staff = ? AND deputy = 1', [me])) hexOf(r['department'])]);
          case Rel.heads || Rel.deputies:
            // the departments they head (or are deputy of), and every one beneath them
            final parent = {for (final r in db.select('SELECT id, parent FROM departments WHERE parent IS NOT NULL')) hexOf(r['id']): hexOf(r['parent'])};
            final mine = {for (final r in db.select('SELECT department FROM assignments WHERE staff = ? AND ${id == Rel.heads ? 'head' : 'deputy'} = 1', [me])) hexOf(r['department'])};
            f.departments.addAll(mine);
            for (final d in parent.keys) {
              String? up = d;
              for (var n = 0; up != null && n < 20; n++, up = parent[up]) {
                if (mine.contains(up)) {
                  f.departments.add(d);
                  break;
                }
              }
            }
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

      // Open conditions, by relationship (see the note at the top).
      for (final key in usedPaths) {
        final f = paths[key] = RelFacts();
        final plus = key.indexOf('+');
        final base = plus < 0 ? key : key.substring(0, plus);
        final flag = plus < 0 ? null : key.substring(plus + 1);
        switch (base) {
          case 'guardians.user.student':
            final kids = flag == null || !const {'primary', 'fees', 'pickup'}.contains(flag)
                ? [for (final c in children) if (c != self) c]
                : [for (final g in db.select('SELECT student FROM guardians WHERE user = ? AND "$flag" = 1', [me])) hexOf(g['student'])];
            f.students.addAll(kids);
            for (final c in kids) {
              for (final st in studentStreams[c] ?? const <String>[]) {
                f.streams.add(st);
                final g = streamGrade[st];
                if (g != null) f.grades.add(g);
              }
            }
          case 'students.user.id':
            f.students.addAll([?self]);
            for (final st in studentStreams[self] ?? const <String>[]) {
              f.streams.add(st);
              final g = streamGrade[st];
              if (g != null) f.grades.add(g);
            }
          case 'allocations.teacher.id':
            f.pairs = {for (final t in teaching) '${t.stream}|${t.subject}'};
            f.subjects.addAll(teaching.map((t) => t.subject));
            addStreams(f, {for (final t in teaching) t.stream});
          case 'allocations.teacher.stream':
            addStreams(f, {for (final t in teaching) t.stream});
          case 'allocations.teacher.subject':
            f.subjects.addAll(teaching.map((t) => t.subject));
          case 'assignments.staff.department':
            f.departments.addAll([
              for (final r in db.select('SELECT department FROM assignments WHERE staff = ?${flag == 'head' ? ' AND head = 1' : ''}', [me])) hexOf(r['department']),
            ]);
          default:
            // Author of a row, reader of a notice, or a relationship this app does not know yet:
            // may apply; the school decides row by row.
            f.universal = true;
        }
      }
    }
    final shut = {for (final r in db.select('SELECT id FROM streams WHERE closed IS NOT NULL')) hexOf(r['id'])};
    return Access._(meHex, owner, grants, held, children, teaching, classStreams, catalogue, rel, paths, shut: shut, self: self, online: online, offline: offline, test: test, boarding: _boardingSetting(db), published: _anyPublished(db), teacher: online && db.count('SELECT count(*) FROM teachers WHERE user = ?', [me]) > 0, staff: db.count('SELECT count(*) FROM staff WHERE user = ? AND status <> 2', [me]) > 0);
  }

  /// A published timetable with lessons in it (one with none would open empty).
  static bool _anyPublished(Db db) {
    try {
      return db.count('SELECT count(*) FROM timetables t WHERE t.status = 1 AND EXISTS (SELECT 1 FROM slots sl JOIN allocations a ON a.id = sl.allocation WHERE sl.timetable = t.id)') > 0;
    } catch (_) {
      return false;
    }
  }

  static bool _boardingSetting(Db db) {
    try {
      return (db.value('SELECT boarding FROM keeping LIMIT 1') as int?) == 1;
    } catch (_) {
      return false;
    }
  }

  /// May read the list of this kind of records over the whole school (not just their own child's loans or one class), whatever the
  /// boarding setting says.
  bool mayRead(String key) => switch (key) {
    'library' => _readsAll('books') || _readsAll('loans'),
    'labs' => _readsAll('labs') || _readsAll('bookings'),
    'boarding' => _readsAll('houses') || _readsAll('beds'),
    'kitchen' => _readsAll('meals') || _readsAll('menus'),
    // Stores: stock no other area shows. A cook who may read only kitchen stock has Kitchen, not Stores.
    'stores' => [...storesOwnKinds, if (!boarding) 5].any((k) => can('stock', 'list', const [], k)),
    'equipment' => _readsAll('assets'),
    _ => false,
  };

  /// A grant to list `table` over the whole school with no condition and no row guard (not only one's own rows or one's own child's).
  bool _readsAll(String table) => owner || _for(table, 'list').any((g) => g.scope == Scope.school && g.guard == null && !g.conditioned);

  /// The pages of records this user may open now (Boarding only while the school's boarding setting is on), in a fixed order.
  List<RecordArea> get recordsHeld => [for (final r in recordAreas) if (mayRead(r.key) && (r.key != 'boarding' || boarding)) r];

  /// What relationship `id` covers for this user (empty when no grant uses it).
  RelFacts relation(int id) => _rel[id] ?? RelFacts();

  /// What an open condition's relationship covers for this user (judged by relationship only;
  /// unknown relationships may apply).
  RelFacts pathFacts(String path) => _paths[Paths.relationship(path)] ?? (RelFacts()..universal = true);

  /// A grant can apply somewhere: no condition, or the user has that relationship somewhere.
  bool applies(Grant g) => (g.rule == null || relation(g.rule!).any) && (!g.routed || pathFacts(g.path!).any);

  Iterable<Grant> _for(String table, String action) {
    final r = catalogue.table(table);
    final a = r?.action(action);
    if (r == null || a == null) return const [];
    return grants.where((g) => g.resource == r.id && g.action == a.id);
  }

  /// May do `action` on `table` somewhere at all (decides whether a list or button shows).
  bool anywhere(String table, String action) => owner || _for(table, action).any(applies);

  /// May do `action` on `table` at one of `chain` (the target and the places above it), or
  /// school-wide. `store` is the kind of the store the stock row is about (stores.kind): a line
  /// with a store limit covers it only when its kinds name that one, and a row about no store is
  /// refused, as the school does. A line with an "only where" condition counts only where the user has that
  /// relationship to the target (with no target: anywhere they have it). Row guards (own row,
  /// author, colleague) are enforced by the school.
  bool can(String table, String action, [List<Place> chain = const [], int? store]) {
    if (owner) return true;
    return _for(table, action).any((g) => _covers(g, chain, store));
  }

  bool _covers(Grant g, List<Place> chain, [int? store]) =>
      (g.scope == Scope.school || chain.any((c) => c.scope == g.scope && c.object == g.object)) &&
      (g.rule == null || relation(g.rule!).on(chain)) &&
      (!g.storeLimit || (store != null && g.storeKinds.contains(store))) &&
      (!g.routed || pathFacts(g.path!).on(chain));

  /// [can], but not counting what someone holds as a guardian or as the student: those lines are about their own child or themselves, never
  /// about the class. For pages made for the school's staff (a piece of work with its questions, answers and papers).
  bool canAsStaff(String table, String action, [List<Place> chain = const []]) => owner || _for(table, action).any((g) => !_family(g) && _covers(g, chain));

  static bool _family(Grant g) {
    const own = {Rel.guardian, Rel.student};
    if (own.contains(g.rule) || own.contains(g.guard)) return true;
    if (!g.routed) return false;
    final by = Paths.relationship(g.path!);
    return by.startsWith('guardians.user') || by.startsWith('students.user');
  }

  /// Like [can], but only lines with no row guard (a line for the author of a row, or for the person named on it, does not count): what a
  /// person may do to any row of the place, not only to rows that name them.
  bool canFully(String table, String action, [List<Place> chain = const []]) {
    if (owner) return true;
    return _for(table, action).any((g) => g.guard == null && (g.scope == Scope.school || chain.any((c) => c.scope == g.scope && c.object == g.object)) && (g.rule == null || relation(g.rule!).on(chain)) && (!g.routed || pathFacts(g.path!).on(chain)));
  }

  /// May read the timetable of the whole school. A line that comes only with being a teacher, a guardian, a student or a class's teacher does
  /// not count: they see their own lessons (schools made before this still give every teacher that line).
  bool wholeTimetable({bool draft = false}) {
    if (owner) return true;
    const everyone = {Rel.staff, Rel.member, Rel.colleague};
    return _for('slots', draft ? 'drafts' : 'view').any(
      (g) => g.guard == null && !g.routed && g.scope == Scope.school && (g.rule == null || (everyone.contains(g.rule) && relation(g.rule!).on(const []))),
    );
  }

  /// Holds `action` on `resource` over the whole school, unconditionally or with the same
  /// condition and guard, so they may put it on a role or hand on a role that has it (the
  /// school's own rule).
  bool holdsFully(int resource, int action, {int? guard, int? relation, String? path}) =>
      owner ||
      grants.any(
        (g) =>
            g.resource == resource &&
            g.action == action &&
            g.scope == Scope.school &&
            (!g.conditioned || (g.rule != null && g.rule == relation && path == null) || (g.path != null && g.path == path && relation == null)) &&
            (g.guard == null || g.guard == guard) &&
            (!g.storeLimit || g.path == path),
      );

  /// Holds a write on any of `tables` for the whole school, with no guard and no condition that
  /// narrows it to some places.
  bool _writesSchoolWide(List<String> tables) {
    for (final t in tables) {
      final r = catalogue.table(t);
      if (r == null) continue;
      for (final g in grants) {
        // a store limit only narrows to kinds of store: a nurse who receives dispensary stock holds Records
        if (g.resource != r.id || g.scope != Scope.school || (g.guard != null && !g.storeLimit) || g.routed) continue;
        if (g.rule != null && relation(g.rule!).universal != true) continue;
        if (!(r.actionId(g.action)?.read ?? true)) return true;
      }
    }
    return false;
  }

  /// Office areas this user holds, in a fixed order.
  List<Area> get officeAreas => owner ? areas : [for (final a in areas) if (_writesSchoolWide(a.tables)) a];

  bool get hasChildren => children.isNotEmpty;
  bool get hasClasses => streams.isNotEmpty;
  bool get hasOffice => officeAreas.isNotEmpty || recordsHeld.isNotEmpty;

  /// Streams on the Classes page: taught or held, each once.
  Set<String> get streams => {...liveTeaching.map((t) => t.stream), ...classStreams.keys.where((k) => !shut.contains(k))};
}

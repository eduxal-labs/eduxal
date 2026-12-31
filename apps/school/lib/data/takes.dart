// Which subjects a student takes, worked out on the device from the school's synced rows exactly as the school works it out: every
// compulsory subject; the optional ones chosen for them (`takes`); and of a joint subject the member they chose (a joint subject with
// one member needs no choice). Dropping a subject keeps old marks: this only decides what lists show from now on.

import 'db.dart';
import 'ids.dart';

class Takes {
  Takes._(this._optional, this._takes, this._streams, this._jointsOf, this._jointClasses, this._memberOf, this._members, this._enrolled);

  final Map<String, bool> _optional;

  /// student|subject of the classes that have one subject (the online school): being in the class is taking it.
  final Set<String> _enrolled;
  final Set<String> _takes;
  final Map<String, Set<String>> _streams;
  final Map<String, Set<String>> _jointsOf;
  final Map<String, Set<String>> _jointClasses;

  /// joint|student -> the member id they chose
  final Map<String, String> _memberOf;

  /// joint -> [(member, subject)]
  final Map<String, List<(String, String)>> _members;

  static Takes of(Db db) {
    final optional = <String, bool>{};
    for (final r in db.select('SELECT id, optional FROM subjects')) {
      optional[hexOf(r['id'])] = r['optional'] == 1 || r['optional'] == true;
    }
    final takes = <String>{};
    final streams = <String, Set<String>>{};
    final jointsOf = <String, Set<String>>{}, jointClasses = <String, Set<String>>{}, memberOf = <String, String>{};
    final members = <String, List<(String, String)>>{};
    if (db.hasTable('takes')) {
      for (final r in db.select('SELECT student, subject FROM takes')) {
        takes.add('${hexOf(r['student'])}|${hexOf(r['subject'])}');
      }
    }
    for (final r in db.select('SELECT student, stream FROM placements WHERE "left" IS NULL')) {
      (streams[hexOf(r['student'])] ??= {}).add(hexOf(r['stream']));
    }
    final enrolled = <String>{
      for (final r in db.select('SELECT p.student, s.subject FROM placements p JOIN streams s ON s.id = p.stream WHERE p."left" IS NULL AND s.subject IS NOT NULL'))
        '${hexOf(r['student'])}|${hexOf(r['subject'])}',
    };
    if (db.hasTable('joints')) {
      for (final r in db.select('SELECT id, joint, subject FROM joint_members')) {
        (jointsOf[hexOf(r['subject'])] ??= {}).add(hexOf(r['joint']));
        (members[hexOf(r['joint'])] ??= []).add((hexOf(r['id']), hexOf(r['subject'])));
      }
      for (final r in db.select('SELECT joint, stream FROM joint_classes')) {
        (jointClasses[hexOf(r['joint'])] ??= {}).add(hexOf(r['stream']));
      }
      for (final r in db.select('SELECT joint, student, member FROM joint_students')) {
        memberOf['${hexOf(r['joint'])}|${hexOf(r['student'])}'] = hexOf(r['member']);
      }
    }
    return Takes._(optional, takes, streams, jointsOf, jointClasses, memberOf, members, enrolled);
  }

  /// Does this student take this subject (now)?
  bool takes(String student, String subject) {
    if (!_optional.containsKey(subject) || _enrolled.contains('$student|$subject')) return true;
    final mine = _streams[student] ?? const <String>{};
    for (final joint in _jointsOf[subject] ?? const <String>{}) {
      if (!mine.any((s) => (_jointClasses[joint] ?? const <String>{}).contains(s))) continue;
      final chosen = _memberOf['$joint|$student'];
      final members = _members[joint] ?? const [];
      if (chosen != null) return members.any((m) => m.$1 == chosen && m.$2 == subject);
      return members.length == 1 && members.first.$2 == subject;
    }
    if (_optional[subject] != true) return true;
    return _takes.contains('$student|$subject');
  }

  /// Is this student in this member of a joint subject? With two teachers for one subject each has their own students.
  bool inMember(String student, String member) {
    for (final e in _members.entries) {
      if (!e.value.any((m) => m.$1 == member)) continue;
      return e.value.length == 1 || _memberOf['${e.key}|$student'] == member;
    }
    return false;
  }

  /// Is a lesson (or any allocation) of this subject one the student sits in? [member]: the joint subject's member it belongs to.
  bool attends(String student, String subject, String? member) => member == null ? takes(student, subject) : inMember(student, member);

  /// Is this subject one that students choose (or a member of a joint subject)?
  bool chosen(String subject) => _optional[subject] == true || (_jointsOf[subject]?.isNotEmpty ?? false);

  /// A student in a joint subject's classes who has not chosen a member yet (and there is more than one to choose from).
  bool missingChoice(String joint, String student) {
    final members = _members[joint] ?? const [];
    if (members.length < 2) return false;
    final inside = (_streams[student] ?? const <String>{}).any((s) => (_jointClasses[joint] ?? const <String>{}).contains(s));
    return inside && !_memberOf.containsKey('$joint|$student');
  }
}

/// Who, of a class, is taught in this allocation: null when that is the whole class (a compulsory subject outside any joint subject).
/// [all] hands over the school's choices when many allocations are asked about in a row: they are read once, and only when one needs them.
bool Function(String student)? takersOf(Db db, String allocation, {Takes Function()? all}) {
  final a = db.first('SELECT subject, member FROM allocations WHERE id = ?', [bytesOf(allocation)]);
  if (a == null) return null;
  final subject = hexOf(a['subject']);
  if (a['member'] == null && !_chosen(db, a['subject'])) return null;
  final takes = all == null ? Takes.of(db) : all();
  if (a['member'] != null) {
    final member = hexOf(a['member']);
    return (st) => takes.inMember(st, member);
  }
  return (st) => takes.takes(st, subject);
}

/// [Takes.chosen] of one subject, without reading everybody's choices.
bool _chosen(Db db, Object? subject) =>
    db.count('SELECT count(*) FROM subjects WHERE id = ? AND optional = 1', [subject]) > 0 ||
    (db.hasTable('joints') && db.count('SELECT count(*) FROM joint_members WHERE subject = ?', [subject]) > 0);

/// The same for a piece of work (an assessment or homework).
bool Function(String student)? takersOfWork(Db db, String item) {
  final a = db.value('SELECT allocation FROM assessments WHERE id = ? UNION ALL SELECT allocation FROM homeworks WHERE id = ?', [bytesOf(item), bytesOf(item)]);
  return a == null ? null : takersOf(db, hexOf(a));
}

/// Who a piece of work is for: those who take its subject (for a joint subject, its member), and whoever has a paper, a page, a mark or an absence
/// of it already, so a student who stopped taking the subject is still shown with what they have. Null when it is the whole class.
bool Function(String student)? workStudentsOf(Db db, String item) => withKept(db, item, takersOfWork(db, item));

/// [takes] and whoever has something of this piece of work already.
bool Function(String student)? withKept(Db db, String item, bool Function(String student)? takes) {
  if (takes == null) return null;
  final b = bytesOf(item);
  final kept = <String>{
    for (final t in const ['picks', 'results', 'sheets', 'absences'])
      for (final r in db.select('SELECT DISTINCT student FROM $t WHERE item = ? AND student IS NOT NULL', [b])) hexOf(r['student']),
  };
  return (st) => takes(st) || kept.contains(st);
}

/// SQL: this subject row (alias [t]) may have exams, marks and report cards (only a subject the school made itself can be without).
String withExams(String t) => '(coalesce($t.own, 0) = 0 OR coalesce($t.exams, 1) = 1)';

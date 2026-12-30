// Which subjects a student takes, worked out on the device from the school's synced rows exactly as the school works it out: every
// compulsory subject; the optional ones chosen for them (`takes`); and of a joint subject the member they chose (a joint subject with
// one member needs no choice). Dropping a subject keeps old marks: this only decides what lists show from now on.

import 'db.dart';
import 'ids.dart';

class Takes {
  Takes._(this._optional, this._takes, this._streams, this._jointsOf, this._jointClasses, this._memberOf, this._members);

  final Map<String, bool> _optional;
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
    return Takes._(optional, takes, streams, jointsOf, jointClasses, memberOf, members);
  }

  /// Does this student take this subject (now)?
  bool takes(String student, String subject) {
    if (!_optional.containsKey(subject)) return true;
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

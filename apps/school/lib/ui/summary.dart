// One line per school for the home screen: the user's roles in plain words
// ("Owner · Class teacher 7 Blue · Maths 7 Red · Parent of Amina and Juma"), how many things
// need them, and how many changes wait to sync.

import '../data/access.dart';
import '../data/catalogue.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../sync/school.dart';
import 'package:eduxal_core/eduxal_core.dart' show hasOffline;

import '../online/online_data.dart' show isOnline, isTestSchool, schoolKind;
import 'today_items.dart';

class SchoolSummary {
  const SchoolSummary(this.roles, this.needs, this.waiting);
  final String roles;
  final int needs;
  final int waiting;

  static SchoolSummary of(SchoolSync sync, String me) {
    final db = sync.db;
    if (me.isEmpty || !db.hasTable('roles')) return SchoolSummary('', 0, sync.waiting);
    try {
      // the same access the open school gets (its type and Test flag), so the number matches what its Today lists
      final a = Access.compute(db, me, Catalogue.current!, sync.ready, isOnline(sync.id, sync.ready), hasOffline(schoolKind(sync.id, sync.ready)), isTestSchool(sync.id, sync.ready));
      return SchoolSummary(rolesLine(db, a), needsCount(db, a, school: sync.id), sync.waiting);
    } catch (_) {
      return SchoolSummary('', 0, sync.waiting);
    }
  }
}

String _names(List<String> n) => n.length <= 1 ? n.join() : '${n.sublist(0, n.length - 1).join(', ')} and ${n.last}';

String streamName(Db db, String hex) {
  final r = db.first('SELECT s.name, g.name AS grade FROM streams s LEFT JOIN grades g ON g.id = s.grade WHERE s.id = ?', [bytesOf(hex)]);
  if (r == null) return 'a class';
  final g = (r['grade'] as String?) ?? '';
  final digits = RegExp(r'\d+').firstMatch(g)?.group(0);
  return '${digits ?? g} ${r['name']}'.trim();
}

String rolesLine(Db db, Access a) {
  final parts = <String>[];
  if (a.owner) parts.add('Owner');
  final roleNames = {for (final r in db.select('SELECT id, name FROM roles')) hexOf(r['id']): r['name'] as String};
  final seen = <String>{};
  for (final h in a.held) {
    // Roles held by everyone (Guardian, Subject teacher, …) show as what they rest on, below.
    final r = roleNames[h.role];
    if (r == null || h.everyone) continue;
    final where = h.scope == Scope.stream ? ' ${streamName(db, h.object)}' : '';
    final s = '$r$where';
    if (seen.add(s)) parts.add(s);
  }
  final bySubject = <String, List<String>>{};
  for (final t in a.liveTeaching) {
    final sub = (db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(t.subject)]) as String?) ?? 'Teaching';
    bySubject.putIfAbsent(sub, () => []).add(streamName(db, t.stream));
  }
  bySubject.forEach((s, streams) => parts.add('$s ${streams.join(', ')}'));
  if (a.children.isNotEmpty) {
    final names = [for (final c in a.children) ((db.value('SELECT name FROM students WHERE id = ?', [bytesOf(c)]) as String?) ?? '').split(' ').first];
    parts.add('Parent of ${_names(names.where((n) => n.isNotEmpty).toList())}');
  }
  if (parts.isEmpty) {
    // no role yet: say what the school calls them (Librarian, Cook …) rather than "Member"
    final title = db.value('SELECT title FROM staff WHERE user = ?', [bytesOf(a.me)]) as String?;
    return title == null || title.trim().isEmpty ? 'Member' : title.trim();
  }
  return parts.toSet().join(' · ');
}

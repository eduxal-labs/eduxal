// Children who transferred out (requirements: Home "Past" group). While the guardian still belongs
// to the old school, its transfers rows say a child of theirs is leaving; the app keeps a note in the
// user file (kv "past:{transfer}") and a copy of the read-only transfer package on this device
// (past/{transfer}.json), so the record stays readable after the guardian leaves that school.
// The package can also be fetched again from either school (GET .../files/transfers/{id}/package).

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:path/path.dart' as p;

import '../api.dart';
import '../sync/school.dart';
import 'ids.dart';
import 'user_store.dart';

class PastKid {
  PastKid(this.transfer, this.j);
  final String transfer;
  final Json j;
  String get school => j.str('school');
  String get schoolName => j.str('schoolName');
  String get name => j.str('name');
  String get to => j.str('to');
  int get status => (j['status'] as int?) ?? 0;
  int get time => (j['time'] as int?) ?? 0;
}

/// Records this school's approved or finished transfers of the user's own children.
/// Returns the transfers whose package is not on this device yet.
List<String> notePast(SchoolSync s, UserStore store) {
  final me = store.getJson('ready:${s.id}')?['user'] as String?;
  if (me == null) return const [];
  final rows = s.db.select(
    '''SELECT t.id, t.school, t.status, t.updated, st.name FROM transfers t
       JOIN guardians g ON g.student = t.student AND g.user = ?
       LEFT JOIN students st ON st.id = t.student
       WHERE t.way = 0 AND t.status IN (2, 3, 4)''',
    [bytesOf(me)],
  );
  final schoolName = (store.school(s.id)?['name'] as String?) ?? '';
  final missing = <String>[];
  for (final r in rows) {
    final id = hexOf(r['id']);
    final old = store.getJson('past:$id');
    final next = {
      'school': s.id,
      'schoolName': schoolName.isNotEmpty ? schoolName : (old?['schoolName'] ?? ''),
      'name': (r['name'] as String?) ?? (old?['name'] ?? ''),
      'to': (r['school'] as String?) ?? (old?['to'] ?? ''),
      'status': r['status'],
      'time': r['updated'],
      'saved': old?['saved'] ?? false,
    };
    if (old == null || old['status'] != next['status'] || old['name'] != next['name'] || old['to'] != next['to']) store.putJson('past:$id', next);
    if (next['saved'] != true && (r['status'] as int) >= 3) missing.add(id);
  }
  return missing;
}

/// Children who left a school the user no longer belongs to, newest first.
List<PastKid> pastKids(UserStore store) {
  final active = {for (final s in store.schools()) if (s['membership'] == 1) s['id'] as String};
  final out = [
    for (final e in store.jsonWith('past:').entries)
      if (!active.contains(e.value.str('school')) && ((e.value['status'] as int?) ?? 0) >= 3) PastKid(e.key.substring(5), e.value),
  ];
  out.sort((a, b) => b.time.compareTo(a.time));
  return out;
}

File _file(String dir, String transfer) => File(p.join(dir, 'past', '$transfer.json'));

/// The package from this device, else from the old school, else from any school the user is in
/// (the new school keeps it too). Saved on this device once fetched.
Future<Json?> pastPackage(String dir, UserStore store, String transfer) async {
  final f = _file(dir, transfer);
  if (await f.exists()) {
    try {
      return (jsonDecode(await f.readAsString()) as Map).cast<String, dynamic>();
    } catch (_) {}
  }
  final note = store.getJson('past:$transfer');
  final tries = [?note?['school'] as String?, for (final s in store.schools()) if (s['membership'] == 1) s['id'] as String];
  for (final school in {...tries}) {
    try {
      final j = await api.transferPackage(school, transfer);
      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode(j));
      if (note != null) store.putJson('past:$transfer', {...note, 'saved': true});
      return j;
    } catch (_) {}
  }
  return null;
}

Future<void> wipePast(String dir) async {
  final d = Directory(p.join(dir, 'past'));
  if (await d.exists()) await d.delete(recursive: true);
}

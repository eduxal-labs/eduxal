// Entries of minutes that the school could not take where they were written, because somebody else was quicker: another device had started a draft of the
// same minutes, or published this one, while this device had no connection. What was written is not lost: it goes into the draft there is, or (when it was
// published) into a draft of the next version that starts from the published one. Nothing here publishes anything.

import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import 'school.dart';

/// The id an entry of a published version has in the draft [of] it: always the same one, so that several changes to it meet.
Uint8List _idIn(List<int> of, List<int> entry) => Uint8List.fromList([for (var i = 0; i < entry.length; i++) entry[i] ^ of[i % of.length] ^ 0x5a]);

/// Called after a refused `dept_minutes` action was undone here. True when what was written has another place now (nothing is refused then).
bool rescueMinutes(SchoolSync sync, String action, List<int> args, String code, {required List<int>? me}) {
  final db = sync.db;
  if (action != 'write') {
    if (code == 'not_found' && action == 'publish') {
      // the draft never came to be at the school (its entries went into another one): undoing "publish" put it back here
      final id = Uint8List.fromList(DeptMinutesPublish.fromBuffer(args).id);
      db.execute('DELETE FROM dept_minutes WHERE id = ?', [id]);
      db.touch({'dept_minutes'});
    }
    return false;
  }
  if (code != 'draft_exists' && code != 'already_published') return false;
  final a = DeptMinutesWrite.fromBuffer(args);
  final from = Uint8List.fromList(a.id), meeting = Uint8List.fromList(a.meeting);
  final draft = db.first('SELECT id FROM dept_minutes WHERE meeting = ? AND status = 0 AND id <> ? ORDER BY version DESC', [meeting, from])?['id'] as Uint8List?;
  if (draft == null && (code == 'draft_exists' || me == null)) return false;
  final to = draft ?? newId();
  final put = <String, DeptMinutesWrite_EntriesItem>{};
  if (draft == null) {
    for (final r in db.select('SELECT * FROM dept_entries WHERE minutes = ? ORDER BY pos, at, id', [from])) {
      final id = _idIn(to, r['id'] as Uint8List);
      put[hexOf(id)] = DeptMinutesWrite_EntriesItem(
        id: id,
        pos: Int64(put.length),
        person: r['person'] as Uint8List?,
        said: r['said'] as String,
        kind: Int64(r['kind'] as int),
        who: r['who'] as Uint8List?,
        due: r['due'] == null ? null : Int64(r['due'] as int),
        at: Int64(r['at'] as int),
      );
    }
  }
  var last = put.length - 1;
  if (draft != null) last = (db.value('SELECT max(pos) FROM dept_entries WHERE minutes = ?', [to]) as int?) ?? -1;
  var changed = false;
  Map<String, Object?>? published(List<int> id) => code != 'already_published' ? null : db.first('SELECT * FROM dept_entries WHERE id = ? AND minutes = ?', [Uint8List.fromList(id), from]);
  for (final e in a.entries) {
    final was = published(e.id);
    // only moved: the published order stays
    if (was != null && was['said'] == e.said && was['kind'] == e.kind.toInt() && _same(was['person'], e.hasPerson() ? e.person : null) && _same(was['who'], e.hasWho() ? e.who : null) && was['due'] == (e.hasDue() ? e.due.toInt() : null)) continue;
    changed = true;
    final id = was == null ? Uint8List.fromList(e.id) : _idIn(to, e.id);
    final there = put[hexOf(id)]?.pos.toInt() ?? db.value('SELECT pos FROM dept_entries WHERE id = ? AND minutes = ?', [id, to]) as int?;
    put[hexOf(id)] = e.deepCopy()
      ..id = id
      ..pos = Int64(there ?? ++last);
  }
  final gone = <Uint8List>[];
  for (final x in a.removed) {
    final id = published(x) == null ? Uint8List.fromList(x) : _idIn(to, x);
    changed = true;
    if (put.remove(hexOf(id)) == null) gone.add(id);
  }
  if (!changed) return true;
  // a version that would hold nothing is not made
  if (put.isEmpty && draft == null) return true;
  final now = DateTime.now().millisecondsSinceEpoch;
  sync.act(
    'dept_minutes',
    'write',
    DeptMinutesWrite(id: to, meeting: meeting, entries: put.values, removed: gone),
    what: 'Keep what you wrote in the minutes',
    local: (l) {
      if (draft == null) {
        final version = ((db.value('SELECT max(version) FROM dept_minutes WHERE meeting = ?', [meeting]) as int?) ?? 0) + 1;
        l.put('dept_minutes', {'id': to, 'meeting': meeting, 'version': version, 'body': '-', 'status': 0, 'author': Uint8List.fromList(me!), 'created': now, 'updated': now});
      }
      for (final id in gone) {
        l.remove('dept_entries', {'id': id});
        l.remove('dept_tasks', {'id': id});
      }
      for (final e in put.values) {
        final id = Uint8List.fromList(e.id), who = e.hasWho() ? Uint8List.fromList(e.who) : null, due = e.hasDue() ? e.due.toInt() : null;
        l.put('dept_entries', {
          'id': id,
          'minutes': to,
          'meeting': meeting,
          'pos': e.pos.toInt(),
          'person': e.hasPerson() ? Uint8List.fromList(e.person) : null,
          'said': e.said,
          'kind': e.kind.toInt(),
          'who': who,
          'due': due,
          'at': e.at.toInt(),
          'created': now,
          'updated': now,
        });
        if (who == null) {
          l.remove('dept_tasks', {'id': id});
        } else {
          l.put('dept_tasks', {'id': id, 'meeting': meeting, 'minutes': to, 'what': e.said, 'who': who, 'due': due, 'created': now, 'updated': now});
        }
      }
    },
  );
  sync.onKept(draft == null ? 'The minutes were published meanwhile. What you wrote is in a draft of the next version.' : 'Somebody else had started these minutes. What you wrote was added to their draft.');
  return true;
}

bool _same(Object? a, List<int>? b) => a == null || b == null ? a == null && b == null : hexOf(a) == hexOf(b);

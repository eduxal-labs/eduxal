// The minutes of a meeting as a list of entries: who spoke (one of those invited, or nobody for the whole meeting), what was said, and a kind (said, a
// decision, a task with the person who does it and a date). Every change is written on this device at once and sent to the school after it, so nothing is
// lost when the app closes or there is no connection. The school keeps the old text fields (the entries as plain text) so that apps that do not know entries
// show the minutes in full.

import 'package:fixnum/fixnum.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/scope.dart';
import 'dept_files.dart';

/// One entry. [person] null = about the whole meeting. [who] and [due] are for a task.
class MinuteEntry {
  MinuteEntry({required this.id, required this.pos, this.person, required this.said, this.kind = 0, this.who, this.due, required this.at});
  final String id;
  int pos;
  String? person;
  String said;

  /// 0 said · 1 decision · 2 task
  int kind;
  String? who;
  int? due;

  /// When it was written (ms).
  int at;

  MinuteEntry copy({String? id, int? pos, int? at}) => MinuteEntry(id: id ?? this.id, pos: pos ?? this.pos, person: person, said: said, kind: kind, who: who, due: due, at: at ?? this.at);
}

/// Someone invited to the meeting, with how they answered (0 invited, 1 present, 2 absent, 3 apology).
class Invitee {
  const Invitee(this.id, this.name, this.attendance, this.note);
  final String id;
  final String name;
  final int attendance;
  final String? note;
}

List<Invitee> inviteesOf(Db db, String meeting) => [
  for (final r in db.select('SELECT i.user, i.attendance, i.note, u.name FROM dept_invites i LEFT JOIN users u ON u.id = i.user WHERE i.meeting = ? ORDER BY u.name', [bytesOf(meeting)]))
    Invitee(hexOf(r['user']), (r['name'] as String?) ?? 'Someone', (r['attendance'] as int?) ?? 0, r['note'] as String?),
];

/// The entries of one version, in order.
List<MinuteEntry> entriesOf(Db db, String minutes) => [
  for (final r in db.select('SELECT id, pos, person, said, kind, who, due, at FROM dept_entries WHERE minutes = ? ORDER BY pos, at, id', [bytesOf(minutes)]))
    MinuteEntry(
      id: hexOf(r['id']),
      pos: (r['pos'] as int?) ?? 0,
      person: r['person'] == null ? null : hexOf(r['person']),
      said: (r['said'] as String?) ?? '',
      kind: (r['kind'] as int?) ?? 0,
      who: r['who'] == null ? null : hexOf(r['who']),
      due: r['due'] as int?,
      at: (r['at'] as int?) ?? 0,
    ),
];

/// The entries as the school writes them in the old text fields.
String plainOf(List<MinuteEntry> entries, String Function(String user) name) => [
  for (final e in entries) '${e.person == null ? '' : '${name(e.person!)}: '}${e.kind == 1 ? 'Decision: ' : e.kind == 2 ? 'Task: ' : ''}${e.said}',
].join('\n');

/// The longest an entry may be, and how many a version may have (the school's limits).
const maxEntryText = 4000;
const maxEntries = 500;

/// Writes the entries of one version of the minutes, here first and then to the school: the draft is made on this device with its first entry.
class MinutesWriter {
  MinutesWriter(this.s, {required this.meeting, required this.minutes});
  final SchoolCtx s;
  final String meeting;
  final String minutes;

  /// Adds or changes [put] and takes away [remove] (by id). The tasks follow: an entry of kind task is a task of the same id.
  void write({List<MinuteEntry> put = const [], List<String> remove = const [], String? what}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'dept_minutes',
      'write',
      DeptMinutesWrite(
        id: bytesOf(minutes),
        meeting: bytesOf(meeting),
        entries: [
          for (final e in put)
            DeptMinutesWrite_EntriesItem(
              id: bytesOf(e.id),
              pos: Int64(e.pos),
              person: e.person == null ? null : bytesOf(e.person!),
              said: e.said,
              kind: Int64(e.kind),
              who: e.kind == 2 && e.who != null ? bytesOf(e.who!) : null,
              due: e.kind == 2 && e.due != null ? Int64(e.due!) : null,
              at: Int64(e.at),
            ),
        ],
        removed: [for (final id in remove) bytesOf(id)],
      ),
      what: what ?? 'Write the minutes',
      local: (l) {
        if (s.db.first('SELECT id FROM dept_minutes WHERE id = ?', [bytesOf(minutes)]) == null) {
          final version = ((s.db.value('SELECT max(version) FROM dept_minutes WHERE meeting = ?', [bytesOf(meeting)]) as int?) ?? 0) + 1;
          l.put('dept_minutes', {'id': bytesOf(minutes), 'meeting': bytesOf(meeting), 'version': version, 'body': '-', 'status': 0, 'author': bytesOf(s.me), 'created': now, 'updated': now});
        }
        for (final id in remove) {
          l.remove('dept_entries', {'id': bytesOf(id)});
          l.remove('dept_tasks', {'id': bytesOf(id)});
        }
        for (final e in put) {
          l.put('dept_entries', {
            'id': bytesOf(e.id),
            'minutes': bytesOf(minutes),
            'meeting': bytesOf(meeting),
            'pos': e.pos,
            'person': e.person == null ? null : bytesOf(e.person!),
            'said': e.said,
            'kind': e.kind,
            'who': e.kind == 2 && e.who != null ? bytesOf(e.who!) : null,
            'due': e.kind == 2 ? e.due : null,
            'at': e.at,
            'created': now,
            'updated': now,
          });
          if (e.kind == 2 && e.who != null) {
            l.put('dept_tasks', {'id': bytesOf(e.id), 'meeting': bytesOf(meeting), 'minutes': bytesOf(minutes), 'what': e.said.length > 300 ? e.said.substring(0, 300) : e.said, 'who': bytesOf(e.who!), 'due': e.due, 'created': now, 'updated': now});
          } else {
            l.remove('dept_tasks', {'id': bytesOf(e.id)});
          }
        }
      },
    );
  }
}

/// A long text in pieces no longer than an entry may be, cut at the end of a line (or a word) where there is one: nothing is left out.
List<String> piecesOf(String text) {
  final out = <String>[];
  var rest = text.trim();
  while (rest.length > maxEntryText) {
    var cut = rest.lastIndexOf('\n', maxEntryText);
    if (cut < maxEntryText ~/ 2) cut = rest.lastIndexOf(' ', maxEntryText);
    if (cut < maxEntryText ~/ 2) {
      cut = maxEntryText;
      // never between the two halves of one character
      if ((rest.codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut--;
    }
    out.add(rest.substring(0, cut).trim());
    rest = rest.substring(cut).trim();
  }
  if (rest.isNotEmpty) out.add(rest);
  return out;
}

/// Minutes written as one text, as entries: the text first, then its decisions and its tasks. [same] keeps the ids of the tasks, for going on with that
/// very draft; a new version gets tasks of its own.
List<MinuteEntry> entriesOfText(Db db, MinutesVersion from, {bool same = false}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final out = <MinuteEntry>[];
  void add(String said, {int kind = 0, String? id, String? who, int? due}) => out.add(MinuteEntry(id: id ?? freshId(), pos: out.length, said: said, kind: kind, who: who, due: due, at: now));
  if (from.body.trim() != '-') piecesOf(from.body).forEach(add);
  for (final line in (from.decisions ?? '').split('\n')) {
    for (final p in piecesOf(line)) {
      add(p, kind: 1);
    }
  }
  for (final t in tasksOf(db, from.id)) {
    add(t.what, kind: 2, id: same ? t.id : null, who: t.who, due: t.due);
  }
  return out;
}

/// A new id as hex.
String freshId() => hexOf(newId());

/// One version of the minutes of a meeting: a draft (status 0) or a published one (1). Written before entries, [entries] is empty and [body] is all there is.
class MinutesVersion {
  MinutesVersion(this.id, this.version, this.body, this.decisions, this.status, this.author, this.published, this.files, [this.entries = const []]);
  final String id;
  final int version;
  final String body;
  final String? decisions;
  final int status;
  final String author;
  final int? published;
  final List<DeptFile> files;
  final List<MinuteEntry> entries;
}

class TaskRow {
  TaskRow(this.id, this.what, this.who, this.whoName, this.due, this.done);
  final String id;
  final String what;
  final String who;
  final String whoName;
  final int? due;
  final int? done;
}

/// The versions of a meeting's minutes, newest first, each with its entries.
List<MinutesVersion> versionsOf(Db db, String meeting) => [
  for (final r in db.select('SELECT id, version, body, decisions, status, author, published, files FROM dept_minutes WHERE meeting = ? ORDER BY version DESC', [bytesOf(meeting)]))
    MinutesVersion(
      hexOf(r['id']),
      (r['version'] as int?) ?? 1,
      (r['body'] as String?) ?? '',
      r['decisions'] as String?,
      (r['status'] as int?) ?? 0,
      hexOf(r['author']),
      r['published'] as int?,
      deptFilesOf(r['files']),
      entriesOf(db, hexOf(r['id'])),
    ),
];

/// The tasks of one version, by date.
List<TaskRow> tasksOf(Db db, String minutes) => [
  for (final t in db.select('SELECT t.id, t.what, t.who, t.due, t.done, u.name FROM dept_tasks t LEFT JOIN users u ON u.id = t.who WHERE t.minutes = ? ORDER BY t.due IS NULL, t.due, t.what', [bytesOf(minutes)]))
    TaskRow(hexOf(t['id']), (t['what'] as String?) ?? '', hexOf(t['who']), (t['name'] as String?) ?? '', t['due'] as int?, t['done'] as int?),
];

/// Who is who: the names of the people of the meeting, and of anyone else the entries name.
String Function(String id) namesOf(Db db) {
  final seen = <String, String>{};
  return (id) => seen.putIfAbsent(id, () => (db.value('SELECT name FROM users WHERE id = ?', [bytesOf(id)]) as String?) ?? 'Someone');
}

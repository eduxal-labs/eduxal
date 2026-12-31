// The papers made for a piece of work, kept on this device so that they open at once the next time, also offline. A finished PDF is kept under a KEY made of
// everything that changes the page: the students, their questions and the VERSIONS of them, the title, date, time and subject, the layout (answer space or
// compact), the school's name and logo, and the version of the paper's design. When any of these changes the key is another, and the papers are made again;
// when none does, the kept file is opened and nothing is made.
//
// The folder is the school's own under the app's folder (papers/<school>/): the PDF as <key>.pdf and a small note beside it, <key>.json, saying what it is
// (which work, whose, which versions). The space is limited (the oldest go first) and never counted on: a file that cannot be written is skipped and the
// papers are simply made again next time. A file is written whole or not at all (to a name of its own, then moved into place), and one that is not
// whole (no note beside it, a size that does not match) is never opened. Nothing is kept for someone who may not see the work or its marking scheme, and
// everything goes at sign out, when the school is left or reset (session.dropSchool), and when the person's right to see a work ends (prune).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../session.dart';
import '../data/ids.dart';
import '../screens/classes_data.dart' show WorkRights, workById;
import '../ui/scope.dart';

/// The version of how a paper is drawn. Raise it when the design of a page changes, so the papers kept before are made again.
const paperDesign = 2;

/// All the kept papers of a school together may take this much room, and this many files; the oldest (least recently opened) go first.
const keptMaxBytes = 120 * 1024 * 1024;
const keptMaxFiles = 60;

/// What a kept PDF is: for the whole class, one student, or the marking scheme.
enum PaperScope { whole, student, scheme }

class KeptNote {
  const KeptNote({required this.key, required this.item, required this.scope, required this.student, required this.space, required this.made, required this.bytes, required this.pins, this.pages = const {}});
  final String key;
  final String item;
  final PaperScope scope;
  final String? student;
  final bool space;

  /// When it was made, and how big the file is.
  final int made;
  final int bytes;

  /// Each student's questions as they were when it was made: student -> "question/version" in paper order.
  final Map<String, List<String>> pins;

  /// How many pages each student's paper has.
  final Map<String, int> pages;

  Map<String, Object?> toJson() => {'key': key, 'item': item, 'scope': scope.name, 'student': student, 'space': space, 'made': made, 'bytes': bytes, 'pins': pins, 'pages': pages, 'design': paperDesign};

  static KeptNote? of(Object? j) {
    try {
      final m = (j as Map).cast<String, dynamic>();
      return KeptNote(
        key: m['key'] as String,
        item: m['item'] as String,
        scope: PaperScope.values.byName(m['scope'] as String),
        student: m['student'] as String?,
        space: m['space'] == true,
        made: (m['made'] as num).toInt(),
        bytes: (m['bytes'] as num).toInt(),
        pins: {for (final e in (m['pins'] as Map).entries) e.key as String: [for (final x in e.value as List) '$x']},
        pages: {for (final e in ((m['pages'] as Map?) ?? const {}).entries) e.key as String: (e.value as num).toInt()},
      );
    } catch (_) {
      return null;
    }
  }
}

/// The key of a page: the same everything gives the same key, and any change gives another.
String paperKey({
  required PaperScope scope,
  required bool space,
  required String school,
  required String logo,
  required String title,
  required String subject,
  required String item,
  String? due,
  int? minutes,
  required Map<String, ({String name, String number, String klass, List<String> questions})> students,
}) {
  final lines = [
    'design $paperDesign',
    scope.name,
    scope == PaperScope.scheme ? 'scheme' : (space ? 'space' : 'compact'),
    school,
    'logo $logo',
    title,
    subject,
    item,
    due ?? '',
    '${minutes ?? ''}',
    for (final e in (students.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) '${e.key}|${e.value.name}|${e.value.number}|${e.value.klass}|${e.value.questions.join(',')}',
  ];
  return sha256.convert(utf8.encode(lines.join('\n'))).toString().substring(0, 40);
}

class KeptPapers {
  KeptPapers(this.school, {Directory? folder}) : _folder = folder;
  final String school;
  final Directory? _folder;

  /// Tests put their own folder here.
  @visibleForTesting
  static Directory Function(String school)? folderFor;

  Directory get dir => _folder ?? folderFor?.call(school) ?? Directory('${session.dir}/papers/$school');

  File _pdf(String key) => File('${dir.path}/$key.pdf');
  File _note(String key) => File('${dir.path}/$key.json');

  /// The kept PDF with this key, or null when there is none or it is not whole. Opening it counts as use (it goes last).
  Future<Uint8List?> open(String key) async {
    try {
      final n = KeptNote.of(jsonDecode(await _note(key).readAsString()));
      final f = _pdf(key);
      if (n == null || n.key != key || !await f.exists() || await f.length() != n.bytes || n.bytes < 100) return null;
      final bytes = await f.readAsBytes();
      if (bytes.length != n.bytes || String.fromCharCodes(bytes.take(5)) != '%PDF-') return null;
      try {
        await f.setLastModified(DateTime.now());
      } catch (_) {}
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// The note of a kept PDF, or null.
  Future<KeptNote?> noteOf(String key) async {
    try {
      return KeptNote.of(jsonDecode(await _note(key).readAsString()));
    } catch (_) {
      return null;
    }
  }

  /// Keeps a finished PDF. Best effort: when the device has no room or the folder cannot be written, nothing is kept and nothing is said.
  Future<bool> keep(KeptNote note, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > keptMaxBytes ~/ 2) return false;
    try {
      await dir.create(recursive: true);
      final pdf = File('${_pdf(note.key).path}.tmp'), meta = File('${_note(note.key).path}.tmp');
      await pdf.writeAsBytes(bytes, flush: true);
      await meta.writeAsString(jsonEncode(note.toJson()), flush: true);
      // The PDF first, its note last: a PDF without a note is never opened.
      await pdf.rename(_pdf(note.key).path);
      await meta.rename(_note(note.key).path);
      await _trim(keep: note.key);
      return true;
    } catch (_) {
      try {
        for (final f in [File('${_pdf(note.key).path}.tmp'), File('${_note(note.key).path}.tmp')]) {
          if (await f.exists()) await f.delete();
        }
      } catch (_) {}
      return false;
    }
  }

  /// What is kept, with each file's note; files that are not whole (a half-written one, a note without its PDF) are taken away on the way.
  Future<List<KeptNote>> list() async {
    final out = <KeptNote>[];
    try {
      if (!await dir.exists()) return out;
      final names = {for (final f in await dir.list().toList()) if (f is File) f.uri.pathSegments.last};
      for (final name in names) {
        if (name.endsWith('.tmp')) {
          await _drop(File('${dir.path}/$name'));
        } else if (name.endsWith('.json')) {
          final key = name.substring(0, name.length - 5);
          final n = KeptNote.of(jsonDecode(await File('${dir.path}/$name').readAsString().catchError((_) => 'null')));
          if (n == null || n.key != key || !names.contains('$key.pdf') || await _pdf(key).length() != n.bytes) {
            await _drop(File('${dir.path}/$name'));
            await _drop(_pdf(key));
          } else {
            out.add(n);
          }
        } else if (name.endsWith('.pdf') && !names.contains('${name.substring(0, name.length - 4)}.json')) {
          await _drop(File('${dir.path}/$name'));
        }
      }
    } catch (_) {}
    return out;
  }

  Future<List<KeptNote>> of(String item) async => [for (final n in await list()) if (n.item == item) n]..sort((a, b) => b.made.compareTo(a.made));

  Future<void> _drop(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> remove(KeptNote n) async {
    await _drop(_pdf(n.key));
    await _drop(_note(n.key));
  }

  /// Takes away the oldest files until the folder is within its limits (the one just written stays).
  Future<void> _trim({String? keep}) async {
    final notes = await list();
    final used = <(KeptNote, DateTime)>[];
    for (final n in notes) {
      try {
        used.add((n, await _pdf(n.key).lastModified()));
      } catch (_) {}
    }
    used.sort((a, b) => a.$2.compareTo(b.$2));
    var bytes = used.fold<int>(0, (t, e) => t + e.$1.bytes), count = used.length;
    for (final (n, _) in used) {
      if (bytes <= keptMaxBytes && count <= keptMaxFiles) break;
      if (n.key == keep) continue;
      await remove(n);
      bytes -= n.bytes;
      count--;
    }
  }

  /// Everything of this school, now.
  Future<void> removeAll() async {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  static final _pruning = <String, SchoolCtx?>{};

  /// Prunes whenever what a person may see changes while the app is open (the school's shell calls it), one run at a time and always once more for the
  /// latest change.
  static Future<void> pruneSoon(SchoolCtx s) async {
    if (_pruning.containsKey(s.id)) {
      _pruning[s.id] = s;
      return;
    }
    SchoolCtx? next = s;
    try {
      while (next != null) {
        _pruning[s.id] = null;
        await KeptPapers(s.id).prune(next);
        next = _pruning[s.id];
      }
    } catch (_) {
      // the school was closed meanwhile (signing out removes everything anyway)
    } finally {
      _pruning.remove(s.id);
    }
  }

  /// Takes away what this person may not have: the papers of work they may no longer see, and the marking scheme where they may not see the answers.
  Future<int> prune(SchoolCtx s) async {
    var gone = 0;
    for (final n in await list()) {
      final w = workById(s.db, s.access, n.item);
      final may = w != null && WorkRights(s.access, w).papers;
      final scheme = w != null && mayHaveScheme(s, w);
      if (!may || (n.scope == PaperScope.scheme && !scheme)) {
        await remove(n);
        gone++;
      }
    }
    return gone;
  }
}

/// May this person see the marking scheme of the work (the answers and rubric)? The same as who may open the questions with their rubric.
bool mayHaveScheme(SchoolCtx s, dynamic w) {
  final r = WorkRights(s.access, w);
  return r.papers && (r.questions || r.edit || r.scan || r.score);
}

/// What has changed in a work's questions since its papers were last made: one line each, or none. [kept] is what was made, [now] the questions pinned now
/// (student -> "question/version" in paper order); [name] says what a question is called.
List<String> changedSince(KeptNote kept, Map<String, List<String>> now, String Function(String question) name) {
  final was = <String, Set<String>>{}, is_ = <String, Set<String>>{};
  for (final e in kept.pins.entries) {
    for (final x in e.value) {
      (was[x.split('/').first] ??= {}).add(x.split('/').last);
    }
  }
  for (final e in now.entries) {
    if (!kept.pins.containsKey(e.key)) continue;
    for (final x in e.value) {
      (is_[x.split('/').first] ??= {}).add(x.split('/').last);
    }
  }
  final out = <String>[];
  for (final q in {...was.keys, ...is_.keys}) {
    final a = was[q] ?? const <String>{}, b = is_[q] ?? const <String>{};
    if (a.length == b.length && a.containsAll(b)) continue;
    out.add(a.isEmpty ? '${name(q)} was added.' : (b.isEmpty ? '${name(q)} was taken out.' : '${name(q)} has a new version.'));
  }
  return out;
}

/// Hex of a student's id used in notes (kept the same as everywhere else).
String noteId(Object? id) => hexOf(id);

// A teacher corrects a question. The school's server keeps every version (nothing is changed or removed) and says which one the school uses: its own
// question's current version; its correction of one of Eduxal's questions, which belongs to this school alone; else Eduxal's. This file is what the app
// does around that: the checks the server makes (so a fault is said before saving), the rights, the history, and the actions, each written on the device
// first and sent when there is a connection. Work that holds an older version is asked about (`question_news`): the app works out the same rows at once
// (`raiseLocal`), and the school's own answer replaces them. Nothing changes on a paper until a teacher chooses.

import 'dart:convert';

import 'package:fixnum/fixnum.dart';

import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart' show takersOfWork;
import '../proto/actions.pb.dart';
import '../sync/school.dart' show Local;
import '../ui/scope.dart';
import 'question_diff.dart' show Body, changedParts;
export 'question_diff.dart' show Body;
import 'store.dart';

/// A deep copy, so editing never touches the version it started from.
Body copyBody(Object? b) => (jsonDecode(jsonEncode(b)) as Map).cast<String, dynamic>();

final _html = RegExp(r'<\/?[a-zA-Z][a-zA-Z0-9-]*(\s[^<>]*)?\/?>');

/// What is wrong with a question, in plain words; empty when it can be saved. The same rules as the school's own (school/src/formats.ts `checkQuestion`), so
/// a fault is told here and not by a refusal later.
List<String> bodyProblems(Body c) {
  final out = <String>[];
  void text(String at, Object? v, {int max = 5000, bool optional = false}) {
    if (v == null) {
      if (!optional) out.add('$at is missing.');
      return;
    }
    if (v is! String) {
      out.add('$at must be text.');
      return;
    }
    if (v.trim().isEmpty) {
      out.add('$at is empty.');
      return;
    }
    if (v.length > max) out.add('$at is longer than $max letters.');
    if (_html.hasMatch(v)) out.add('$at has HTML in it. Use plain words, Markdown and \$maths\$ only.');
  }

  for (final k in c.keys) {
    if (!const {'stem', 'media', 'figures', 'parts'}.contains(k)) out.add('"$k" is not part of a question.');
  }
  text('The question', c['stem'], max: 10000);
  final parts = c['parts'];
  if (parts is! List || parts.isEmpty || parts.length > 26) {
    out.add('A question has 1 to 26 parts.');
    return out;
  }
  final labels = <String>{};
  for (final (i, raw) in parts.indexed) {
    final p = raw is Map ? raw.cast<String, dynamic>() : <String, dynamic>{};
    final at = parts.length == 1 ? 'The question' : 'Part ${p['label'] ?? i + 1}';
    for (final k in p.keys) {
      if (!const {'label', 'text', 'figures', 'marks', 'options', 'answer', 'rubric', 'space', 'mistakes'}.contains(k)) out.add('$at: "$k" is not part of a question.');
    }
    if (parts.length > 1) {
      final label = p['label'];
      if (label is! String || !RegExp(r'^[a-z0-9ivx]{1,4}$', caseSensitive: false).hasMatch(label)) {
        out.add('Part ${i + 1} needs a label (a, b, i, ii …).');
      } else if (!labels.add(label)) {
        out.add('The label "$label" is used twice.');
      }
    }
    if (p['text'] != null) text('$at: the words', p['text'], max: 10000, optional: true);
    final marks = p['marks'];
    if (marks is! int || marks < 1 || marks > 200) out.add('$at: marks must be a whole number from 1 to 200.');
    final options = p['options'];
    if (options != null) {
      if (options is! List || options.length < 2 || options.length > 8) {
        out.add('$at: give 2 to 8 options.');
      } else {
        for (final (k, o) in options.indexed) {
          text('$at: option ${String.fromCharCode(65 + k)}', o, max: 1000);
        }
        final a = p['answer'];
        if (a is! int || a < 0 || a >= options.length) out.add('$at: say which option is right.');
      }
    } else if (p['answer'] != null) {
      text('$at: the answer', p['answer']);
    }
    final rubric = p['rubric'];
    if (rubric is! List || rubric.isEmpty || rubric.length > 50) {
      out.add('$at: give 1 to 50 marking points.');
    } else {
      var sum = 0;
      for (final (j, r) in rubric.indexed) {
        final m = r is Map ? r.cast<String, dynamic>() : <String, dynamic>{};
        for (final k in m.keys) {
          if (!const {'marks', 'point', 'accept'}.contains(k)) out.add('$at: marking point ${j + 1} has "$k", which is not part of one.');
        }
        final pm = m['marks'];
        if (pm is! int || pm < 1 || pm > 200) {
          out.add('$at: marking point ${j + 1} needs marks from 1 to 200.');
        } else {
          sum += pm;
        }
        text('$at: marking point ${j + 1}', m['point'], max: 1000);
        final accept = m['accept'];
        if (accept != null) {
          if (accept is! List || accept.length > 20) {
            out.add('$at: marking point ${j + 1} has at most 20 other answers it accepts.');
          } else {
            for (final a in accept) {
              text('$at: an accepted answer of marking point ${j + 1}', a, max: 500);
            }
          }
        }
      }
      if (marks is int && sum != marks) out.add('$at: the marking points add up to $sum but the part is worth $marks.');
    }
    final mistakes = p['mistakes'];
    if (mistakes != null) {
      if (mistakes is! List || mistakes.length > 20) {
        out.add('$at: at most 20 common mistakes.');
      } else {
        for (final m in mistakes) {
          text('$at: a common mistake', m, max: 500);
        }
      }
    }
  }
  return out;
}

/// The total marks of a question as written.
int bodyMarks(Body c) => [for (final p in (c['parts'] as List? ?? const [])) ((p as Map)['marks'] as num?)?.toInt() ?? 0].fold(0, (a, b) => a + b);

// ---- who, and where a question stands ----

/// The places a lesson sits in: its subject and grade (what the right to correct is judged by).
List<Place> lessonChain(Db db, String lesson) {
  final r = db.first('SELECT s.id AS subject, s.grade FROM lessons l JOIN topics t ON t.id = l.topic JOIN subjects s ON s.id = t.subject WHERE l.id = ?', [bytesOf(lesson)]);
  if (r == null) return const [];
  return [(scope: Scope.subject, object: hexOf(r['subject'])), if (r['grade'] != null) (scope: Scope.grade, object: hexOf(r['grade']))];
}

/// May this person correct the questions of this lesson? Only what they teach (or everything, for the principal and owners): the school decides again.
bool mayCorrect(SchoolCtx s, String? lesson) {
  if (lesson == null || lesson.isEmpty) return false;
  final chain = lessonChain(s.db, lesson);
  return chain.isNotEmpty && s.access.can('question_fixes', 'correct', chain);
}

/// May this person see the history and the choices of this lesson's questions?
bool maySeeVersions(SchoolCtx s, String? lesson) {
  if (lesson == null || lesson.isEmpty) return false;
  final chain = lessonChain(s.db, lesson);
  return chain.isNotEmpty && s.access.can('question_versions', 'list', chain);
}

/// Where a question stands in this school.
class Stand {
  const Stand({required this.question, this.own, this.fix, this.lesson});
  final String question;

  /// The school's own question (its row), when it is one.
  final Rec? own;

  /// The school's correction of one of Eduxal's questions, when there is one (status 1 = Eduxal's is used again).
  final Rec? fix;
  final String? lesson;

  bool get isOwn => own != null;
  bool get corrected => fix != null && fix!['status'] == 0;

  /// The version the school uses, or null when it is Eduxal's as it stands (the topic list names it).
  String? get version => isOwn ? hexOf(own!['version']) : (corrected ? hexOf(fix!['version']) : null);

  /// Eduxal published a later version of a question the school corrected, and nobody has chosen yet.
  String? get newer => corrected && fix!['newer'] != null ? hexOf(fix!['newer']) : null;
}

Stand standOf(Db db, String question, {String? lesson}) {
  final own = db.first('SELECT * FROM own_questions WHERE id = ?', [bytesOf(question)]);
  final fix = own == null ? db.first('SELECT * FROM question_fixes WHERE question = ?', [bytesOf(question)]) : null;
  return Stand(question: question, own: own, fix: fix, lesson: lesson ?? (own != null ? hexOf(own['lesson']) : (fix != null ? hexOf(fix['lesson']) : null)));
}

// ---- the history ----

class VersionLine {
  const VersionLine({required this.version, required this.parent, required this.who, required this.author, required this.at, required this.marks, required this.changes, required this.restored, required this.stem});
  final String version;
  final String? parent;
  final String who;
  final String author;
  final int at;
  final int marks;

  /// Plain names: wording, options, answer, marks, rubric, other, new, eduxal.
  final List<String> changes;
  final String? restored;
  final String stem;
  bool get backToEduxal => changes.contains('eduxal');
}

/// The versions the school made of a question, the newest first.
List<VersionLine> historyOf(Db db, String question) => [
  for (final r in db.select('SELECT v.*, u.name AS who FROM question_versions v LEFT JOIN users u ON u.id = v.author WHERE v.question = ? ORDER BY v.created DESC, v.version DESC', [bytesOf(question)]))
    VersionLine(
      version: hexOf(r['version']),
      parent: r['parent'] == null ? null : hexOf(r['parent']),
      who: (r['who'] as String?) ?? 'Someone at the school',
      author: hexOf(r['author']),
      at: (r['created'] as int?) ?? 0,
      marks: (r['marks'] as int?) ?? 0,
      changes: [for (final c in (r['changes'] == null ? const [] : jsonDecode(r['changes'] as String) as List)) '$c'],
      restored: r['restored'] == null ? null : hexOf(r['restored']),
      stem: (r['stem'] as String?) ?? '',
    ),
];

/// "The wording and the marks were changed", from the names the school keeps.
String changesWords(List<String> changes) {
  const names = {'wording': 'the wording', 'options': 'the options', 'answer': 'the answer', 'marks': 'the marks', 'rubric': 'the marking points', 'other': 'the pictures or answer space'};
  final list = [for (final c in changes) ?names[c]];
  if (changes.contains('new') && list.isEmpty) return 'Written';
  if (changes.contains('eduxal')) return 'Went back to Eduxal\'s version';
  if (list.isEmpty) return 'Changed';
  final said = list.length == 1 ? list.first : '${list.take(list.length - 1).join(', ')} and ${list.last}';
  return 'Changed $said';
}

// ---- asking work about a version ----

/// One question that a piece of work holds at an older version than the school uses now.
class News {
  const News({required this.item, required this.question, required this.version, required this.old, required this.lesson, required this.teacher, required this.state, this.who, this.at, required this.created});
  final String item;
  final String question;
  final String version;
  final String old;
  final String lesson;
  final String? teacher;

  /// 0 asks, 1 keeps the version the work has, 2 uses the new one.
  final int state;
  final String? who;
  final int? at;
  final int created;
  bool get asks => state == 0;
}

News newsOf(Rec r) => News(
  item: hexOf(r['item']),
  question: hexOf(r['question']),
  version: hexOf(r['version']),
  old: hexOf(r['old']),
  lesson: hexOf(r['lesson']),
  teacher: r['teacher'] == null ? null : hexOf(r['teacher']),
  state: (r['state'] as int?) ?? 0,
  who: r['who'] == null ? null : hexOf(r['who']),
  at: r['at'] as int?,
  created: (r['created'] as int?) ?? 0,
);

/// What a piece of work is asked about, and what was chosen. The latest ask of each question only (an earlier one was replaced); the newest first.
List<News> newsFor(Db db, String item) {
  final all = [for (final r in db.select('SELECT * FROM question_news WHERE item = ? ORDER BY created, version', [bytesOf(item)])) newsOf(r)];
  final latest = <String, News>{};
  for (final n in all) {
    latest[n.question] = n;
  }
  return latest.values.toList();
}

/// How many pieces of work wait for a choice from this person (a count for the list of work).
int asksCount(Db db) => db.count('SELECT count(*) FROM question_news WHERE state = 0');

/// How many papers of a piece of work were printed or scanned already (they do not match a new version) and how many are scanned or marked (they keep theirs).
({int printed, int scanned, int total}) paperCounts(Db db, String item) {
  final key = bytesOf(item);
  final picks = db.select('SELECT student, pages FROM picks WHERE item = ?', [key]);
  final sheets = {for (final r in db.select('SELECT DISTINCT student FROM sheets WHERE item = ? AND student IS NOT NULL', [key])) hexOf(r['student'])};
  final marked = {for (final r in db.select('SELECT student FROM results WHERE item = ?', [key])) hexOf(r['student'])};
  final kept = {...sheets, ...marked};
  final printed = {for (final p in picks) if (p['pages'] != null) hexOf(p['student'])};
  return (printed: {...printed, ...kept}.length, scanned: kept.length, total: picks.length);
}

/// Is a piece of work finished with (a result released, or every student who sits it marked or absent)? Then it is not asked about, and its choice stays.
bool workClosed(Db db, String item) {
  final key = bytesOf(item);
  if (db.count('SELECT count(*) FROM results WHERE item = ? AND released IS NOT NULL', [key]) > 0) return true;
  final who = takersOfWork(db, item);
  final students = [for (final r in db.select('SELECT student FROM picks WHERE item = ?', [key])) hexOf(r['student'])].where((s) => who == null || who(s)).toList();
  if (students.isEmpty) return false;
  return students.every((s) => (db.value('SELECT status FROM results WHERE student = ? AND item = ?', [bytesOf(s), key]) as int? ?? 0) > 0 || db.count('SELECT count(*) FROM absences WHERE student = ? AND item = ?', [bytesOf(s), key]) > 0);
}

List<List<Object?>> _entries(String? list) => [for (final e in (list == null || list.isEmpty ? const [] : jsonDecode(list) as List)) List<Object?>.from(e as List)];

/// The versions of a question that a piece of work holds, in its own list and in each student's.
List<String> heldVersions(Db db, String item, String question) {
  final key = bytesOf(item);
  final out = <String>[];
  void read(String? list) {
    for (final e in _entries(list)) {
      if ('${e[0]}' == question) out.add('${e[1]}');
    }
  }

  read(db.value('SELECT list FROM assessments WHERE id = ? UNION ALL SELECT list FROM homeworks WHERE id = ?', [key, key]) as String?);
  for (final r in db.select('SELECT list FROM picks WHERE item = ?', [key])) {
    read(r['list'] as String?);
  }
  return out;
}

/// A list with a question's version swapped; null when nothing there changes.
String? swapVersion(String list, String question, String to, {String? only}) {
  var changed = false;
  final next = [
    for (final e in _entries(list))
      if ('${e[0]}' != question || '${e[1]}' == to || (only != null && '${e[1]}' != only))
        e
      else ...[
        () {
          changed = true;
          return [e[0], to, if (e.length > 2 && e[2] != null) e[2]];
        }(),
      ],
  ];
  return changed ? jsonEncode(next) : null;
}

/// The same asking the school does when a question gets a new version, written on the device at once: every piece of work that is not closed and holds an
/// older version gets a row that asks (the school's own rows replace these when its answer comes).
void raiseLocal(Local l, SchoolCtx s, String question, String version, String lesson) {
  final now = DateTime.now().millisecondsSinceEpoch, like = '%$question%';
  final items = <String>{
    for (final t in const ['assessments', 'homeworks']) for (final r in s.db.select('SELECT id FROM $t WHERE list LIKE ?', [like])) hexOf(r['id']),
    for (final r in s.db.select('SELECT DISTINCT item FROM picks WHERE list LIKE ?', [like])) hexOf(r['item']),
  };
  for (final item in items) {
    final al = s.db.value('SELECT allocation FROM assessments WHERE id = ? UNION ALL SELECT allocation FROM homeworks WHERE id = ?', [bytesOf(item), bytesOf(item)]);
    if (al == null || workClosed(s.db, item)) continue;
    final held = heldVersions(s.db, item, question);
    final older = held.where((v) => v != version).toList();
    final key = {'item': bytesOf(item), 'question': bytesOf(question)};
    if (older.isEmpty) continue;
    if (s.db.first('SELECT 1 FROM question_news WHERE item = ? AND question = ? AND version = ?', [key['item'], key['question'], bytesOf(version)]) != null) continue;
    for (final r in s.db.select('SELECT version FROM question_news WHERE item = ? AND question = ? AND state = 0', [key['item'], key['question']])) {
      l.remove('question_news', {...key, 'version': r['version']});
    }
    final teacher = s.db.value('SELECT teacher FROM allocations WHERE id = ?', [al]);
    l.put('question_news', {...key, 'version': bytesOf(version), 'old': bytesOf(older.first), 'lesson': bytesOf(lesson), 'teacher': teacher, 'state': 0, 'created': now, 'updated': now});
  }
}

/// Puts a version of a question on the lists of a piece of work, for every student whose paper has no page scanned and no result (those keep theirs).
/// Written on the device first; the school does the same and its answer replaces it.
({int moved, int kept}) retargetLocal(Local l, SchoolCtx s, String item, String question, String to, {String? only}) {
  final key = bytesOf(item);
  var moved = 0, kept = 0;
  for (final t in const ['assessments', 'homeworks']) {
    final r = s.db.first('SELECT id, list FROM $t WHERE id = ?', [key]);
    if (r == null) continue;
    final next = r['list'] == null ? null : swapVersion(r['list'] as String, question, to, only: only);
    if (next != null) l.put(t, {'id': key, 'list': next, 'pages': null, 'updated': DateTime.now().millisecondsSinceEpoch});
  }
  for (final p in s.db.select('SELECT student, list FROM picks WHERE item = ?', [key])) {
    final next = swapVersion(p['list'] as String, question, to, only: only);
    if (next == null) continue;
    final student = p['student'];
    if (s.db.count('SELECT count(*) FROM sheets WHERE student = ? AND item = ?', [student, key]) > 0 || s.db.count('SELECT count(*) FROM results WHERE student = ? AND item = ?', [student, key]) > 0) {
      kept++;
      continue;
    }
    l.put('picks', {'student': student, 'item': key, 'list': next, 'pages': null, 'updated': DateTime.now().millisecondsSinceEpoch});
    moved++;
  }
  return (moved: moved, kept: kept);
}

// ---- the actions ----

/// Why a body cannot be saved, or null.
String? _why(Body body) {
  final p = bodyProblems(body);
  return p.isEmpty ? null : p.first;
}

/// Saves a correction of a question (a new version). Returns what is wrong when it cannot be saved, else null. The body is kept on this device at once, so
/// the new version opens offline, and the school's answer follows.
Future<String?> correctQuestion(SchoolCtx s, {required String question, required String lesson, String? parent, required Body body, String? restoredFrom, int kind = 0, int difficulty = 0, String? base}) async {
  final why = _why(body);
  if (why != null) return why;
  if (!mayCorrect(s, lesson)) return 'You may not change this question.';
  final stand = standOf(s.db, question, lesson: lesson);
  if (stand.own != null && stand.own!['status'] != 0) return 'This question is archived. Restore it before changing it.';
  final version = newId(), v = hexOf(version);
  final now = DateTime.now().millisecondsSinceEpoch, marks = bodyMarks(body), stem = '${body['stem']}'.replaceAll(RegExp(r'\s+'), ' ').trim();
  final shortStem = stem.length > 200 ? stem.substring(0, 200) : stem;
  await contentStoreFor(s.id).keepVersion('questions', question, v, body);
  final changes = <String>[];
  final from = parent ?? stand.version;
  if (from != null) {
    try {
      changes.addAll(changedParts(await contentStoreFor(s.id).raw('questions', question, from), body));
    } catch (_) {}
  }
  final args = restoredFrom == null
      ? QuestionFixesCorrect(question: bytesOf(question), version: version, lesson: bytesOf(lesson), parent: from == null ? null : bytesOf(from), body: jsonEncode(body))
      : null;
  final restore = restoredFrom == null ? null : QuestionFixesRestore(question: bytesOf(question), version: version, lesson: bytesOf(lesson), old: bytesOf(restoredFrom));
  void local(Local l) {
    if (stand.own != null) {
      l.put('own_questions', {'id': bytesOf(question), 'version': version, 'marks': marks, 'stem': shortStem, 'updated': now});
    } else if (stand.fix != null) {
      l.put('question_fixes', {'question': bytesOf(question), 'version': version, 'marks': marks, 'stem': shortStem, 'status': 0, 'newer': null, 'updated': now});
    } else {
      l.put('question_fixes', {
        'question': bytesOf(question), 'lesson': bytesOf(lesson), 'version': version, 'base': base == null ? null : bytesOf(base), 'kind': kind, 'marks': marks, 'difficulty': difficulty, 'stem': shortStem,
        'status': 0, 'author': bytesOf(s.me), 'created': now, 'updated': now,
      });
    }
    l.put('question_versions', {
      'question': bytesOf(question), 'version': version, 'lesson': bytesOf(lesson), 'parent': from == null ? null : bytesOf(from), 'author': bytesOf(s.me), 'created': now, 'marks': marks,
      'changes': jsonEncode(changes), 'restored': restoredFrom == null ? null : bytesOf(restoredFrom), 'stem': shortStem,
    });
    raiseLocal(l, s, question, v, lesson);
  }

  s.sync.act('question_fixes', restore == null ? 'correct' : 'restore', restore ?? args, what: restore == null ? 'Corrected a question' : 'Made an older version of a question current again', local: local);
  return null;
}

/// Makes an older version current again, as a new version with its words.
Future<String?> restoreVersion(SchoolCtx s, {required String question, required String lesson, required String old}) async {
  final body = copyBody(await contentStoreFor(s.id).raw('questions', question, old));
  return correctQuestion(s, question: question, lesson: lesson, body: body, restoredFrom: old);
}

/// Goes back to Eduxal's version of a question the school corrected.
void useEduxal(SchoolCtx s, {required String question, required String lesson}) {
  final stand = standOf(s.db, question, lesson: lesson);
  if (!stand.corrected) return;
  s.sync.act(
    'question_fixes',
    'use_eduxal',
    QuestionFixesUseEduxal(question: bytesOf(question), lesson: bytesOf(lesson)),
    what: 'Went back to Eduxal\'s version of a question',
    local: (l) => l.put('question_fixes', {'question': bytesOf(question), 'status': 1, 'newer': null, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
}

/// Eduxal published a later version and the school stays with its own.
void keepOwn(SchoolCtx s, {required String question, required String lesson}) {
  s.sync.act(
    'question_fixes',
    'keep_own',
    QuestionFixesKeepOwn(question: bytesOf(question), lesson: bytesOf(lesson)),
    what: 'Kept the school\'s version of a question',
    local: (l) => l.put('question_fixes', {'question': bytesOf(question), 'newer': null, 'updated': DateTime.now().millisecondsSinceEpoch}),
  );
}

/// The teacher's choice for a piece of work: 1 keeps the version it has, 2 uses the new one. Can be changed until the work is closed.
String? chooseVersion(SchoolCtx s, News n, int choice) {
  if (workClosed(s.db, n.item)) return 'This work is finished, so its questions cannot be changed.';
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'question_news',
    'choose',
    QuestionNewsChoose(item: bytesOf(n.item), question: bytesOf(n.question), version: bytesOf(n.version), choice: Int64(choice)),
    what: choice == 2 ? 'Chose the new version of a question' : 'Kept the version of a question',
    local: (l) {
      if (choice == 2) {
        retargetLocal(l, s, n.item, n.question, n.version);
      } else {
        retargetLocal(l, s, n.item, n.question, n.old, only: n.version);
      }
      l.put('question_news', {'item': bytesOf(n.item), 'question': bytesOf(n.question), 'version': bytesOf(n.version), 'state': choice, 'who': bytesOf(s.me), 'at': now, 'updated': now});
    },
  );
  return null;
}

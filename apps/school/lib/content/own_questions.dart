// The school's own questions with a rubric (services school/docs/protocol.md, "The school's own questions"). This file is
// plain Dart: the draft a teacher edits, the checks the editor shows in plain words, and the body sent as the platform's
// content format (system/docs/content.md, plus `mistakes` on a part). The screens are in question_editor.dart.

import 'dart:convert';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show Json;
import 'package:fixnum/fixnum.dart';

import '../data/access.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/scope.dart';
import 'store.dart';

/// The kinds of question, as the platform numbers them.
const questionKinds = ['Choice', 'Short answer', 'Structured', 'Essay', 'Practical'];

const maxOptions = 8;
const maxParts = 26;

/// One marking point: marks, what earns them, and other answers that earn them too.
class DraftPoint {
  DraftPoint({this.marks = 1, this.point = '', List<String>? accept}) : accept = accept ?? [];
  int marks;
  String point;
  List<String> accept;
}

/// An answer space the editor offers: lines, answer or box.
class DraftSpace {
  DraftSpace(this.kind, {this.lines = 4, this.before = '', this.after = ''});
  final String kind; // lines | answer | box
  int lines; // lines: number of lines; box: height in lines
  String before;
  String after;

  Json toJson() => switch (kind) {
    'lines' => {'kind': 'lines', 'lines': lines.clamp(1, 40)},
    'box' => {'kind': 'box', 'height': lines.clamp(1, 40)},
    _ => {'kind': 'answer', if (before.trim().isNotEmpty) 'before': before.trim(), if (after.trim().isNotEmpty) 'after': after.trim()},
  };
}

class DraftPart {
  DraftPart({this.label = '', this.text = '', this.marks = 1, List<String>? options, this.answerIndex, this.answer = '', List<DraftPoint>? rubric, List<String>? mistakes, List<DraftSpace>? space, List<String>? figures})
    : options = options ?? [],
      rubric = rubric ?? [],
      mistakes = mistakes ?? [],
      space = space ?? [],
      figures = figures ?? [];
  String label;
  String text;
  int marks;

  /// Empty for a part that is not a choice.
  List<String> options;
  int? answerIndex;
  String answer;
  List<DraftPoint> rubric;
  List<String> mistakes;
  List<DraftSpace> space;
  List<String> figures;

  bool get isChoice => options.isNotEmpty;
  int get pointsTotal => rubric.fold(0, (a, r) => a + r.marks);
  bool get pointsAdd => pointsTotal == marks;

  /// "Points add up to 2 of 3 marks" while all is well or not; the editor shows it as a running total.
  String get totalWords => pointsAdd ? 'Points add up to $pointsTotal of $marks ${marks == 1 ? 'mark' : 'marks'}.' : 'Points add up to $pointsTotal, but this part is worth $marks.';
}

/// A picture of a question: its id (24 hex, made here), type and what to say instead of it.
class DraftPicture {
  DraftPicture(this.id, this.type, this.alt);
  final String id;
  final String type;
  String alt;
}

class OwnDraft {
  OwnDraft({this.kind = 2, this.difficulty = 2, this.stem = '', List<DraftPart>? parts, List<String>? figures, Map<String, DraftPicture>? pictures})
    : parts = parts ?? [DraftPart()],
      figures = figures ?? [],
      pictures = pictures ?? {};
  int kind;
  int difficulty;
  String stem;
  List<DraftPart> parts;
  List<String> figures;
  final Map<String, DraftPicture> pictures;

  int get marks => parts.fold(0, (a, p) => a + p.marks);

  /// A draft from a question already saved (to edit it).
  factory OwnDraft.of(Json j, {int kind = 2, int difficulty = 2}) {
    final media = Media.mapOf(j['media']);
    return OwnDraft(
      kind: kind,
      difficulty: difficulty,
      stem: (j['stem'] as String?) ?? '',
      figures: [for (final f in (j['figures'] as List?) ?? const []) '$f'],
      pictures: {for (final m in media.values) m.id: DraftPicture(m.id, m.type, m.alt ?? '')},
      parts: [
        for (final p in (j['parts'] as List?) ?? const [])
          () {
            final m = (p as Map).cast<String, dynamic>();
            final opts = [for (final o in (m['options'] as List?) ?? const []) '$o'];
            return DraftPart(
              label: (m['label'] as String?) ?? '',
              text: (m['text'] as String?) ?? '',
              marks: (m['marks'] as num?)?.toInt() ?? 1,
              options: opts,
              answerIndex: opts.isNotEmpty ? (m['answer'] as num?)?.toInt() : null,
              answer: opts.isEmpty && m['answer'] != null ? '${m['answer']}' : '',
              rubric: [
                for (final r in (m['rubric'] as List?) ?? const []) DraftPoint(marks: ((r as Map)['marks'] as num?)?.toInt() ?? 1, point: (r['point'] as String?) ?? '', accept: [for (final a in (r['accept'] as List?) ?? const []) '$a']),
              ],
              mistakes: [for (final x in (m['mistakes'] as List?) ?? const []) '$x'],
              space: [
                for (final s in (m['space'] as List?) ?? const [])
                  if (const {'lines', 'answer', 'box'}.contains((s as Map)['kind']))
                    DraftSpace(s['kind'] as String, lines: ((s['lines'] ?? s['height']) as num?)?.toInt() ?? 4, before: (s['before'] as String?) ?? '', after: (s['after'] as String?) ?? ''),
              ],
              figures: [for (final f in (m['figures'] as List?) ?? const []) '$f'],
            );
          }(),
      ],
    );
  }

  /// What is wrong, in plain words, in the order the editor shows it. Empty when it can be saved.
  List<String> problems() {
    final out = <String>[];
    if (stem.trim().isEmpty) out.add('Write the question.');
    if (parts.length > 1) {
      final seen = <String>{};
      for (final (i, p) in parts.indexed) {
        final l = p.label.trim();
        if (!RegExp(r'^[a-z0-9ivx]{1,4}$', caseSensitive: false).hasMatch(l)) {
          out.add('Part ${i + 1} needs a short label such as a, b or ii.');
        } else if (!seen.add(l.toLowerCase())) {
          out.add('The label $l is used twice.');
        }
      }
    }
    for (final (i, p) in parts.indexed) {
      final at = parts.length == 1 ? '' : 'Part ${p.label.trim().isEmpty ? i + 1 : p.label.trim()}: ';
      if (p.marks < 1 || p.marks > 200) out.add('${at}Marks must be from 1 to 200.');
      if (p.isChoice) {
        if (p.options.length < 2) out.add('${at}A choice needs at least 2 options.');
        if (p.options.any((o) => o.trim().isEmpty)) out.add('${at}Every option needs words.');
        if (p.answerIndex == null || p.answerIndex! >= p.options.length) out.add('${at}Pick the correct option.');
      } else if (p.answer.trim().isEmpty) {
        out.add('${at}Write the model answer.');
      }
      if (!p.isChoice || p.rubric.isNotEmpty) {
        if (p.rubric.isEmpty) out.add('${at}Add at least one marking point.');
        if (p.rubric.any((r) => r.point.trim().isEmpty)) out.add('${at}Every marking point needs words.');
        if (p.rubric.isNotEmpty && !p.pointsAdd) out.add('$at${p.totalWords}');
      }
    }
    return out;
  }

  /// The body to send, in the platform's content format. A choice part with no marking point gets one for its right option.
  Json toBody() {
    final single = parts.length == 1;
    return {
      'stem': stem.trim(),
      if (pictures.isNotEmpty) 'media': {for (final p in pictures.values) p.id: {'kind': 'image', 'type': p.type, if (p.alt.trim().isNotEmpty) 'alt': p.alt.trim()}},
      if (figures.isNotEmpty) 'figures': figures,
      'parts': [
        for (final p in parts)
          {
            if (!single || p.label.trim().isNotEmpty) 'label': p.label.trim(),
            if (p.text.trim().isNotEmpty) 'text': p.text.trim(),
            if (p.figures.isNotEmpty) 'figures': p.figures,
            'marks': p.marks,
            if (p.isChoice) ...{'options': [for (final o in p.options) o.trim()], 'answer': p.answerIndex ?? 0} else if (p.answer.trim().isNotEmpty) 'answer': p.answer.trim(),
            'rubric': [
              for (final r in p.rubric.isEmpty && p.isChoice ? [DraftPoint(marks: p.marks, point: 'Option ${letter(p.answerIndex ?? 0)}')] : p.rubric)
                {'marks': r.marks, 'point': r.point.trim(), if (r.accept.any((a) => a.trim().isNotEmpty)) 'accept': [for (final a in r.accept) if (a.trim().isNotEmpty) a.trim()]},
            ],
            if (p.mistakes.any((m) => m.trim().isNotEmpty)) 'mistakes': [for (final m in p.mistakes) if (m.trim().isNotEmpty) m.trim()],
            if (p.space.isNotEmpty) 'space': [for (final s in p.space.take(6)) s.toJson()],
          },
      ],
    };
  }
}

/// A fresh 24-character hex id for a picture (the same layout as every id the app makes).
String newMediaId() => hexOf(newId());

// ---------- what the teacher may do ----------

/// The places a question of this lesson sits in, for the access rules: its subject and grade.
List<Place> lessonChain(SchoolCtx s, String lessonHex) {
  final r = s.db.first('SELECT t.subject, sub.grade FROM lessons l JOIN topics t ON t.id = l.topic LEFT JOIN subjects sub ON sub.id = t.subject WHERE l.id = ?', [bytesOf(lessonHex)]);
  return r == null ? const [] : topicChainOf(r);
}

/// The topic a lesson belongs to (hex), when this device has the lesson.
String? topicOfLesson(SchoolCtx s, String? lesson) {
  if (lesson == null) return null;
  final t = s.db.first('SELECT topic FROM lessons WHERE id = ?', [bytesOf(lesson)])?['topic'];
  return t == null ? null : hexOf(t);
}

/// The places of a topic.
List<Place> topicChain(SchoolCtx s, String topicHex) {
  final r = s.db.first('SELECT t.subject, sub.grade FROM topics t LEFT JOIN subjects sub ON sub.id = t.subject WHERE t.id = ?', [bytesOf(topicHex)]);
  return r == null ? const [] : topicChainOf(r);
}

List<Place> topicChainOf(Map<String, Object?> r) => [
  if (r['subject'] != null) (scope: Scope.subject, object: hexOf(r['subject'])),
  if (r['grade'] != null) (scope: Scope.grade, object: hexOf(r['grade'])),
];

/// May write a school question in this place (a teacher of the subject, a head, an owner).
bool mayAddOwn(SchoolCtx s, List<Place> chain) => s.access.can('own_questions', 'add', chain);

/// May edit, archive, restore or delete: the author, and heads and owners (the school's rule decides; this only decides what shows).
bool mayChangeOwn(SchoolCtx s, String action, List<Place> chain, String authorHex) {
  final a = s.access;
  if (a.owner) return true;
  final res = a.catalogue.table('own_questions');
  final act = res?.action(action);
  if (res == null || act == null) return false;
  return a.grants.any(
    (g) =>
        g.resource == res.id &&
        g.action == act.id &&
        (g.scope == Scope.school || chain.any((c) => c.scope == g.scope && c.object == g.object)) &&
        // guard 4: only rows they authored
        (g.guard == null || (g.guard == 4 && authorHex == a.me)) &&
        (g.rule == null || a.relation(g.rule!).on(chain)),
  );
}

/// May read and use the school's own questions of this place (teachers of the subject).
bool mayUseOwn(SchoolCtx s, List<Place> chain) => s.access.can('own_questions', 'use', chain);

// ---------- actions ----------

/// Saves a new question: the action goes through the normal sync (queued offline) and the body is kept on the device at once.
/// Returns (question id, version id) in hex.
Future<(String, String)> addOwn(SchoolCtx s, ContentStore store, {required String lesson, required OwnDraft draft}) async {
  final id = newId(), version = newId(), body = draft.toBody();
  await store.keepOwn(hexOf(id), hexOf(version), body);
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'own_questions',
    'add',
    OwnQuestionsAdd(id: id, lesson: bytesOf(lesson), kind: Int64(draft.kind), difficulty: Int64(draft.difficulty), version: version, body: jsonEncode(body)),
    what: 'Added a school question',
    local: (l) => l.put('own_questions', {
      'id': id,
      'lesson': bytesOf(lesson),
      'kind': draft.kind,
      'marks': draft.marks,
      'difficulty': draft.difficulty,
      'version': version,
      'status': 0,
      'author': s.meBytes,
      'stem': draft.stem.trim(),
      'used': 0,
      'created': now,
      'updated': now,
    }),
  );
  return (hexOf(id), hexOf(version));
}

/// Saves a new version of a question; the old versions stay for work that used them.
Future<String> editOwn(SchoolCtx s, ContentStore store, {required String id, required OwnDraft draft}) async {
  final version = newId(), body = draft.toBody();
  await store.keepOwn(id, hexOf(version), body);
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'own_questions',
    'edit',
    OwnQuestionsEdit(id: bytesOf(id), version: version, body: jsonEncode(body), kind: Int64(draft.kind), difficulty: Int64(draft.difficulty)),
    what: 'Changed a school question',
    local: (l) {
      final old = s.db.first('SELECT * FROM own_questions WHERE id = ?', [bytesOf(id)]);
      if (old != null) l.put('own_questions', {...old, 'version': version, 'kind': draft.kind, 'marks': draft.marks, 'difficulty': draft.difficulty, 'stem': draft.stem.trim(), 'updated': now});
    },
  );
  return hexOf(version);
}

/// Tells the school a question went on a paper, homework or assessment, so it cannot be deleted any more.
void useOwn(SchoolCtx s, Iterable<({String id, String version})> questions) {
  for (final q in {for (final x in questions) '${x.id}/${x.version}': x}.values) {
    s.sync.act('own_questions', 'use', OwnQuestionsUse(id: bytesOf(q.id), version: bytesOf(q.version)), what: 'Used a school question');
  }
}

void archiveOwn(SchoolCtx s, String id) => s.sync.act(
  'own_questions',
  'archive',
  OwnQuestionsArchive(id: bytesOf(id)),
  what: 'Archived a school question',
  local: (l) {
    final old = s.db.first('SELECT * FROM own_questions WHERE id = ?', [bytesOf(id)]);
    if (old != null) l.put('own_questions', {...old, 'status': 1});
  },
);

void restoreOwn(SchoolCtx s, String id) => s.sync.act(
  'own_questions',
  'restore',
  OwnQuestionsRestore(id: bytesOf(id)),
  what: 'Restored a school question',
  local: (l) {
    final old = s.db.first('SELECT * FROM own_questions WHERE id = ?', [bytesOf(id)]);
    if (old != null) l.put('own_questions', {...old, 'status': 0});
  },
);

/// Deletes a question nobody used. A question that was used is refused by the school (`in_use`); [usedHere] is what the device
/// knows, so the screen can offer Archive at once.
void deleteOwn(SchoolCtx s, String id) => s.sync.act('own_questions', 'delete', OwnQuestionsDelete(id: bytesOf(id)), what: 'Deleted a school question', local: (l) => l.remove('own_questions', {'id': bytesOf(id)}));

/// One of the school's own questions on this device (metadata only; the body is read through the content store).
class OwnRow {
  OwnRow(this.id, this.lesson, this.kind, this.marks, this.difficulty, this.version, this.archived, this.author, this.stem, this.used);
  final String id;
  final String lesson;
  final int kind;
  final int marks;
  final int difficulty;
  final String version;
  final bool archived;
  final String author;
  final String stem;
  final bool used;

  factory OwnRow.of(Map<String, Object?> r) => OwnRow(hexOf(r['id']), hexOf(r['lesson']), (r['kind'] as int?) ?? 0, (r['marks'] as int?) ?? 0, (r['difficulty'] as int?) ?? 0, hexOf(r['version']), r['status'] == 1, hexOf(r['author']), (r['stem'] as String?) ?? '', ((r['used'] as int?) ?? 0) != 0);
}

// Lesson and question content (mirrors dashboard/src/pages/content.tsx, data half): reading and writing
// the version JSON, the version cache, labels, and loading one item's versions (live, draft, in review).

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:material_ui/material_ui.dart' show IconData;

import '../api.dart';
import '../labels.dart';
import '../session.dart';

const approvalsNeeded = 3;
const contentStatus = lessonStatus;
const questionKind = <int, Label>{
  0: ('Multiple choice', Tone.info),
  1: ('Short answer', Tone.off),
  2: ('Structured', Tone.off),
  3: ('Essay', Tone.off),
  4: ('Practical', Tone.off),
};
const verdictLabel = <int, Label>{0: ('Approved', Tone.ok), 1: ('Changes requested', Tone.wait), 2: ('Rejected', Tone.bad)};

/// Review resource of a content kind: 7 lesson, 8 question.
int resourceOf(String kind) => kind == 'lessons' ? 7 : 8;

/// A version id is time-ordered: its first 4 bytes are the Unix time in seconds.
int versionTime(String v) => v.length < 8 ? 0 : (int.tryParse(v.substring(0, 8), radix: 16) ?? 0) * 1000;
String sourceName(Object? s) => s == 'ai' || s == 1 ? 'Claude (AI)' : 'Human';
String letter(int i) => String.fromCharCode(65 + i);
String marksText(int m) => '${n(m)} mark${m == 1 ? '' : 's'}';

/// The signed-in staff member's user id.
String? myId() => session.account?.s('id');

/// Level scopes of the curriculum tree (curriculum, grade, subject, topic, lesson).
const levelScopes = [0, 1, 2, 6, 7];

// ---------- version cache (content never changes; reviews on it do, so forget() after a verdict) ----------

final _cache = <String, Future<Json>>{};
int _generation = 0;

Future<Json> fetchVersion(String kind, String id, String version) {
  final key = '$_generation:$kind:$id:$version';
  return _cache.putIfAbsent(key, () {
    final f = api.version(kind, id, version);
    f.catchError((Object _) {
      _cache.remove(key);
      return <String, dynamic>{};
    });
    return f;
  });
}

void forget() {
  _generation++;
  _cache.clear();
}

// ---------- one item: versions, latest, live, draft, version in review ----------

class ItemData {
  ItemData({required this.vs, this.draft, this.liveDoc, this.review});
  final Json vs;
  final Json? draft;
  final Json? liveDoc;
  final Json? review;

  List<Json> get items => vs.list('items');
  Json? get latest => items.firstOrNull;
  String? get live => vs.s('current');
  int? get needed => vs.n('needed');
  int? get submitted => vs.obj('review')?.n('submitted');
  String? get reviewV => vs.obj('review')?.s('version');
  String? get draftV {
    final l = latest;
    return l != null && l.s('version') != live ? l.s('version') : null;
  }

  /// Reviewers sent the latest draft back (changes requested or rejected): it can't go to review again.
  bool get sentBack {
    final l = latest;
    if (draftV == null || l == null) return false;
    return (l.n('changes') ?? 0) > 0 || (l.n('rejections') ?? 0) > 0 || (draft?.list('reviews').any((r) => (r.n('verdict') ?? 0) > 0) ?? false);
  }

  /// A saved version newer than the live one.
  bool get pending => latest != null && latest!.s('version') != live;

  /// Verdicts to show: those on the version in review, or on the latest draft (why it was sent back).
  List<Json> get verdicts =>
      (reviewV != null
          ? review?.list('reviews')
          : draftV != null
          ? draft?.list('reviews')
          : null) ??
      const [];
}

Future<ItemData> loadItem(String kind, String id) async {
  final vs = await api.versions(kind, id);
  final probe = ItemData(vs: vs);
  // The draft and the version in review carry reviews that others add at any time: always fetch them fresh.
  final r = await Future.wait<Json?>([
    probe.draftV == null ? Future.value(null) : api.version(kind, id, probe.draftV!),
    probe.live == null ? Future.value(null) : fetchVersion(kind, id, probe.live!),
    probe.reviewV == null ? Future.value(null) : api.version(kind, id, probe.reviewV!),
  ]);
  return ItemData(vs: vs, draft: r[0], liveDoc: r[1], review: r[2]);
}

/// Whether the caller may review this version now: in review, on their scope, not their own, not reviewed yet.
bool canReview(List<Place> chain, int status, Json? version) {
  final me = myId();
  if (status != 1 || version == null || me == null) return false;
  if (version.s('author') == me || version.list('reviews').any((r) => r.s('staff') == me)) return false;
  return ['approve', 'request changes', 'reject'].any((a) => session.can('reviews', a, chain));
}

/// The hint under a field that takes wording (restricted Markdown with LaTeX maths).
const richHint = '**bold**, *italic*, - lists, | tables |, maths between \$ \$';

// ---------- lesson JSON (design/content-format.md) ----------

String _str(Object? v) => v is String ? v : (v is num ? _num(v) : '');
String _num(num v) => v is int || v == v.roundToDouble() && v.abs() < 1e15 ? '${v.toInt()}' : '$v';
Map<String, dynamic> _obj(Object? v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<String> _strs(Object? v) => v is List ? v.map(_str).toList() : <String>[];

/// Lesson block types, in menu order: (type, name, icon).
const blockTypes = <(String, String, IconData)>[
  ('heading', 'Heading', LucideIcons.heading),
  ('text', 'Text', LucideIcons.text),
  ('example', 'Worked example', LucideIcons.notebookPen),
  ('note', 'Note', LucideIcons.stickyNote),
  ('image', 'Image', LucideIcons.image),
  ('video', 'Video', LucideIcons.video),
];
(String, String, IconData) blockType(String t) => blockTypes.firstWhere((b) => b.$1 == t, orElse: () => blockTypes[1]);

class ContentBlock {
  ContentBlock(this.type, {this.text = '', this.title = '', this.level = 1, this.media, this.caption = ''});
  String type;
  String text;
  String title;
  int level;
  String? media;
  String caption;

  bool get isMedia => type == 'image' || type == 'video';
  ContentBlock copy() => ContentBlock(type, text: text, title: title, level: level, media: media, caption: caption);

  Map<String, dynamic> toJson() => switch (type) {
    'heading' => {'type': type, 'text': text.trim(), if (level != 1) 'level': level},
    'example' => {'type': type, if (title.trim().isNotEmpty) 'title': title.trim(), 'text': text.trim()},
    'image' || 'video' => {'type': type, 'media': media, if (caption.trim().isNotEmpty) 'caption': caption.trim()},
    _ => {'type': type, 'text': text.trim()},
  };

  static ContentBlock fromJson(Map<String, dynamic> o) {
    final t = _str(o['type']);
    final level = o['level'];
    return ContentBlock(
      blockTypes.any((b) => b.$1 == t) ? t : 'text',
      text: _str(o['text']),
      title: _str(o['title']),
      level: level is int && level >= 1 && level <= 3 ? level : 1,
      media: o['media'] is String ? o['media'] as String : null,
      caption: _str(o['caption']),
    );
  }
}

class LessonDoc {
  LessonDoc({required this.title, required this.objectives, required this.blocks, Map<String, Json>? media}) : media = media ?? {};
  final String title;
  final List<String> objectives;
  final List<ContentBlock> blocks;

  /// Every uploaded file the doc knows: { id: { kind, type, size, width?, height?, seconds?, alt?, poster? } }.
  final Map<String, Json> media;
}

/// The lesson with a video's voice swapped in (the voice contract): every video block that showed [videoId] shows
/// the joined video instead, and its media entry becomes the joined video's (id, size, seconds, script, silent
/// original) with the description, cover and source kept. Pass the current latest content as [base].
LessonDoc withVoice(LessonDoc base, String videoId, Json joined) {
  final id = '${joined['id']}';
  const own = {'size', 'width', 'height', 'seconds', 'script', 'silent'};
  final entry = <String, dynamic>{
    for (final e in (base.media[videoId] ?? const <String, dynamic>{}).entries)
      if (!own.contains(e.key)) e.key: e.value,
    'kind': 'video',
    'type': (joined['type'] as String?) ?? 'video/mp4',
    for (final k in own)
      if (joined[k] != null) k: joined[k],
  };
  return LessonDoc(
    title: base.title,
    objectives: base.objectives,
    blocks: [for (final b in base.blocks) b.type == 'video' && b.media == videoId ? (b.copy()..media = id) : b],
    media: {...base.media, id: entry},
  );
}

/// Reads lesson JSON (old { sections } drafts are read as heading and text blocks).
LessonDoc readLesson(Map<String, dynamic>? content, [String fallbackTitle = '']) {
  final c = content ?? const <String, dynamic>{};
  final blocks = <ContentBlock>[];
  if (c['blocks'] is List) {
    for (final b in c['blocks'] as List) {
      blocks.add(ContentBlock.fromJson(_obj(b)));
    }
  } else if (c['sections'] is List) {
    for (final s in c['sections'] as List) {
      final o = s is String ? {'body': s} : _obj(s);
      final h = _str(o['heading'] ?? o['title']), b = _str(o['body'] ?? o['text']);
      if (h.trim().isNotEmpty) blocks.add(ContentBlock('heading', text: h));
      if (b.trim().isNotEmpty) blocks.add(ContentBlock('text', text: b));
    }
  }
  final objectives = c['objectives'];
  final t = _str(c['title']);
  return LessonDoc(
    title: t.isNotEmpty ? t : fallbackTitle,
    objectives: (objectives is String ? objectives.split('\n') : _strs(objectives)).map((o) => o.trim()).where((o) => o.isNotEmpty).toList(),
    blocks: blocks,
    media: {for (final e in _obj(c['media']).entries) e.key: _obj(e.value)},
  );
}

Map<String, dynamic> writeLesson(LessonDoc d) {
  final blocks = [for (final b in d.blocks) b.toJson()];
  // Only media a block (or a used video's cover) uses: the API refuses unused files.
  final used = <String>{
    for (final b in d.blocks)
      if (b.isMedia && b.media != null) b.media!,
  };
  for (final id in [...used]) {
    final poster = d.media[id]?['poster'];
    if (poster is String) used.add(poster);
  }
  return {
    'title': d.title.trim(),
    'objectives': d.objectives.map((o) => o.trim()).where((o) => o.isNotEmpty).toList(),
    if (used.isNotEmpty)
      'media': {
        for (final id in used)
          if (d.media[id] != null) id: d.media[id],
      },
    'blocks': blocks,
  };
}

/// What a lesson still needs before it can be saved, or null.
String? lessonProblem(LessonDoc d) {
  if (d.title.trim().isEmpty) return 'Give the lesson a title.';
  if (d.blocks.isEmpty) return 'Add at least one block.';
  for (final (i, b) in d.blocks.indexed) {
    final name = '${blockType(b.type).$2} (block ${i + 1})';
    if (b.isMedia && b.media == null) return '$name has no file yet.';
    if (!b.isMedia && b.text.trim().isEmpty) return '$name is empty.';
  }
  return null;
}

// ---------- question JSON ----------

/// Answer space kinds, in menu order: (kind, name, icon).
const spaceKinds = <(String, String, IconData)>[
  ('lines', 'Lines', LucideIcons.alignJustify),
  ('answer', 'Answer line', LucideIcons.penLine),
  ('digits', 'Digit boxes', LucideIcons.binary),
  ('grid', 'Squares', LucideIcons.grid3x3),
  ('graph', 'Graph paper', LucideIcons.chartSpline),
  ('box', 'Box', LucideIcons.square),
  ('table', 'Table', LucideIcons.table),
  ('numberline', 'Number line', LucideIcons.ruler),
  ('choice', 'Choice bubbles', LucideIcons.circleDot),
  ('none', 'No space', LucideIcons.ban),
];
(String, String, IconData) spaceKind(String k) => spaceKinds.firstWhere((s) => s.$1 == k, orElse: () => spaceKinds.first);

/// A new answer space of a kind, with sensible settings.
Json newSpace(String kind) => switch (kind) {
  'lines' => {'kind': kind, 'lines': 4},
  'answer' => {'kind': kind},
  'digits' => {'kind': kind, 'count': 4},
  'grid' => {'kind': kind, 'rows': 10},
  'graph' => {'kind': kind, 'width': 12, 'height': 10},
  'box' => {'kind': kind, 'height': 6},
  'table' => {
    'kind': kind,
    'columns': ['', ''],
    'rows': 3,
  },
  'numberline' => {'kind': kind, 'min': 0, 'max': 10, 'step': 1},
  _ => {'kind': kind},
};

class Rubric {
  Rubric({this.marks = 1, this.point = '', List<String>? accept}) : accept = accept ?? [];
  int marks;
  String point;
  List<String> accept;
  Rubric copy() => Rubric(marks: marks, point: point, accept: [...accept]);
}

class Part {
  Part({this.label = '', this.text = '', List<String>? figures, this.options, this.correct, this.answer = '', List<Rubric>? rubric, List<Json>? space})
    : figures = figures ?? [],
      rubric = rubric ?? [Rubric()],
      space = space ?? [];
  String label;
  String text;
  List<String> figures;

  /// Choices (2-8), or null for a written answer.
  List<String>? options;
  int? correct;
  String answer;
  List<Rubric> rubric;
  List<Json> space;

  /// A part's marks are the sum of its marking points.
  int get marks => rubric.fold(0, (m, r) => m + r.marks);

  Part copy() => Part(
    label: label,
    text: text,
    figures: [...figures],
    options: options == null ? null : [...options!],
    correct: correct,
    answer: answer,
    rubric: [for (final r in rubric) r.copy()],
    space: [for (final s in space) Map<String, dynamic>.of(s)],
  );
}

class QuestionDoc {
  QuestionDoc({this.stem = '', Map<String, Json>? media, List<String>? figures, List<Part>? parts})
    : media = media ?? {},
      figures = figures ?? [],
      parts = parts ?? [Part()];
  String stem;
  final Map<String, Json> media;
  List<String> figures;
  List<Part> parts;

  int get marks => parts.fold(0, (m, p) => m + p.marks);
  QuestionDoc copy() => QuestionDoc(stem: stem, media: {...media}, figures: [...figures], parts: [for (final p in parts) p.copy()]);
}

QuestionDoc readQuestion(Map<String, dynamic>? content) {
  final c = content ?? const <String, dynamic>{};
  final parts = <Part>[];
  if (c['parts'] is List) {
    for (final x in c['parts'] as List) {
      final o = _obj(x);
      final options = o['options'] is List ? _strs(o['options']) : null;
      final answer = o['answer'];
      parts.add(
        Part(
          label: _str(o['label']),
          text: _str(o['text']),
          figures: _strs(o['figures']),
          options: options,
          correct: options != null && answer is int && answer >= 0 && answer < options.length ? answer : null,
          answer: options == null ? _str(answer) : '',
          rubric: o['rubric'] is List
              ? [
                  for (final r in o['rubric'] as List)
                    Rubric(marks: _obj(r)['marks'] is int ? _obj(r)['marks'] as int : 1, point: _str(_obj(r)['point']), accept: _strs(_obj(r)['accept'])),
                ]
              : [],
          space: [for (final s in (o['space'] is List ? o['space'] as List : const [])) _obj(s)],
        ),
      );
    }
  } else {
    // An old { stem, options?, answer?, scheme } draft: one part.
    final options = c['options'] is List ? _strs(c['options']) : null;
    final answer = c['answer'];
    parts.add(
      Part(
        options: options,
        correct: options != null && answer is int ? answer : null,
        answer: options == null ? _str(answer) : '',
        rubric: [if (_str(c['scheme']).trim().isNotEmpty) Rubric(point: _str(c['scheme']))],
      ),
    );
  }
  return QuestionDoc(
    stem: _str(c['stem']),
    media: {for (final e in _obj(c['media']).entries) e.key: _obj(e.value)},
    figures: _strs(c['figures']),
    parts: parts.isEmpty ? [Part()] : parts,
  );
}

Map<String, dynamic> writeQuestion(QuestionDoc d) {
  final single = d.parts.length == 1;
  final used = <String>{...d.figures, for (final p in d.parts) ...p.figures};
  return {
    'stem': d.stem.trim(),
    if (used.isNotEmpty)
      'media': {
        for (final id in used)
          if (d.media[id] != null) id: d.media[id],
      },
    if (d.figures.isNotEmpty) 'figures': d.figures,
    'parts': [
      for (final p in d.parts)
        {
          if (!single || p.label.trim().isNotEmpty) 'label': p.label.trim(),
          if (p.text.trim().isNotEmpty) 'text': p.text.trim(),
          if (p.figures.isNotEmpty) 'figures': p.figures,
          'marks': p.marks,
          if (p.options != null) ...{'options': p.options!.map((o) => o.trim()).toList(), 'answer': p.correct},
          if (p.options == null && p.answer.trim().isNotEmpty) 'answer': p.answer.trim(),
          'rubric': [
            for (final r in p.rubric)
              {
                'marks': r.marks,
                'point': r.point.trim(),
                if (r.accept.any((a) => a.trim().isNotEmpty)) 'accept': r.accept.map((a) => a.trim()).where((a) => a.isNotEmpty).toList(),
              },
          ],
          if (p.space.isNotEmpty) 'space': p.space,
        },
    ],
  };
}

/// Next part label after the ones used: a, b, c…
String nextLabel(List<Part> parts) {
  for (var i = 0; i < 26; i++) {
    final l = String.fromCharCode(97 + i);
    if (!parts.any((p) => p.label == l)) return l;
  }
  return '';
}

/// What a question still needs before it can be saved, or null.
String? questionProblem(QuestionDoc d) {
  if (d.stem.trim().isEmpty) return 'Write the question.';
  final many = d.parts.length > 1;
  final labels = <String>{};
  for (final (i, p) in d.parts.indexed) {
    final name = many ? 'Part ${p.label.isEmpty ? i + 1 : '(${p.label})'}' : 'The question';
    if (many) {
      if (!RegExp(r'^[a-z0-9ivx]{1,4}$', caseSensitive: false).hasMatch(p.label)) return '$name needs a short label (a, b, i, ii…).';
      if (!labels.add(p.label)) return 'Two parts are labelled (${p.label}).';
    }
    if (p.options != null) {
      if (p.options!.length < 2) return '$name needs at least 2 options.';
      if (p.options!.any((o) => o.trim().isEmpty)) return '$name has an empty option.';
      if (p.correct == null) return 'Mark the right option in ${name.toLowerCase()}.';
    }
    if (p.rubric.isEmpty) return '$name needs at least one marking point.';
    if (p.rubric.any((r) => r.point.trim().isEmpty)) return '$name has an empty marking point.';
    if (p.rubric.any((r) => r.marks < 1)) return 'Each marking point in ${name.toLowerCase()} is worth at least 1 mark.';
    if (p.space.length > 6) return '$name can have at most 6 answer spaces.';
  }
  return null;
}

/// Same JSON, for "unchanged" checks.
bool sameJson(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

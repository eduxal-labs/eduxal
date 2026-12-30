// Lesson and question content as agreed with Geek on Dec 22 2026 (services system/docs/content.md,
// /mnt/project-files/design/content-format.md). Versions are immutable JSON files; media belong to
// a lesson and are shared with its questions.

import '../api/client.dart' show Json;

/// An image or video file of a lesson.
class Media {
  Media(this.id, this.kind, this.type, {this.size, this.width, this.height, this.alt, this.seconds, this.poster, this.source, this.script = const [], this.silent});
  final String id;
  final String kind; // image | video
  final String type; // MIME
  final int? size;
  final int? width;
  final int? height;
  final String? alt;
  final int? seconds;
  final String? poster;

  /// The words of a narrated video: one line per picture, `at` in seconds on this video (empty when none).
  final List<ScriptLine> script;

  /// The untouched silent video a narrated one was made from (24-hex id); null when the video has no voice.
  final String? silent;

  /// A video with a voice recorded for it.
  bool get narrated => silent != null;

  /// Where a file taken from the web came from, for reviewers: { url, credit?, licence? } (System fills it in).
  final MediaSource? source;
  bool get isSvg => type == 'image/svg+xml';

  static Map<String, Media> mapOf(Object? m) => {
    for (final e in ((m as Map?) ?? const {}).entries)
      '${e.key}': () {
        final v = (e.value as Map).cast<String, dynamic>();
        return Media(
          '${e.key}',
          (v['kind'] as String?) ?? 'image',
          (v['type'] as String?) ?? 'image/png',
          size: (v['size'] as num?)?.toInt(),
          width: (v['width'] as num?)?.toInt(),
          height: (v['height'] as num?)?.toInt(),
          alt: v['alt'] as String?,
          seconds: (v['seconds'] as num?)?.toInt(),
          poster: v['poster'] as String?,
          source: MediaSource.of(v['source']),
          script: ScriptLine.listOf(v['script']),
          silent: v['silent'] is String && (v['silent'] as String).isNotEmpty ? v['silent'] as String : null,
        );
      }(),
  };
}

/// One line of a narrated video's words, from `at` seconds until the next line starts.
class ScriptLine {
  const ScriptLine(this.at, this.say);
  final double at;
  final String say;

  /// Old or odd content is fine: anything that is not a list of { at, say } gives what could be read, in time order.
  static List<ScriptLine> listOf(Object? v) {
    if (v is! List) return const [];
    final out = <ScriptLine>[];
    for (final e in v) {
      if (e is! Map) continue;
      final at = e['at'], say = e['say'];
      if (at is! num || say is! String || at < 0) continue;
      out.add(ScriptLine(at.toDouble(), say));
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }

  Map<String, dynamic> toJson() => {'at': at, 'say': say};
}

/// The web address a lesson file came from, with its credit and licence when known.
class MediaSource {
  MediaSource(this.url, {this.credit, this.licence});
  final String url;
  final String? credit;
  final String? licence;
  static MediaSource? of(Object? v) {
    if (v is! Map || v['url'] is! String || (v['url'] as String).isEmpty) return null;
    String? s(Object? x) => x is String && x.trim().isNotEmpty ? x.trim() : null;
    return MediaSource(v['url'] as String, credit: s(v['credit']), licence: s(v['licence']));
  }
}

/// One block of a lesson: heading, text, image, video, example or note.
class Block {
  Block(this.type, {this.text = '', this.level = 1, this.media, this.caption, this.title});
  final String type;
  final String text;
  final int level;
  final String? media;
  final String? caption;
  final String? title;

  factory Block.of(Json j) => Block(
    (j['type'] as String?) ?? 'text',
    text: (j['text'] as String?) ?? '',
    level: (j['level'] as num?)?.toInt() ?? 1,
    media: j['media'] as String?,
    caption: j['caption'] as String?,
    title: j['title'] as String?,
  );
}

class Lesson {
  Lesson({required this.title, this.objectives = const [], this.media = const {}, this.blocks = const []});
  final String title;
  final List<String> objectives;
  final Map<String, Media> media;
  final List<Block> blocks;

  factory Lesson.of(Json j) => Lesson(
    title: (j['title'] as String?) ?? '',
    objectives: [for (final o in (j['objectives'] as List?) ?? const []) '$o'],
    media: Media.mapOf(j['media']),
    blocks: [for (final b in (j['blocks'] as List?) ?? const []) Block.of((b as Map).cast<String, dynamic>())],
  );
}

/// An answer space under a part, in A4 units (lines 8 mm apart, grid squares 5 mm, graph in cm).
class Space {
  Space(this.kind, this.j);
  final String kind;
  final Json j;
  int n(String k, int def) => (j[k] as num?)?.toInt() ?? def;
  double d(String k, double def) => (j[k] as num?)?.toDouble() ?? def;
  String? s(String k) => j[k] as String?;
  Json? axis(String k) => (j[k] as Map?)?.cast<String, dynamic>();

  factory Space.of(Json j) => Space((j['kind'] as String?) ?? 'lines', j);
}

class Rubric {
  Rubric(this.marks, this.point, this.accept);
  final int marks;
  final String point;
  final List<String> accept;
}

class Part {
  Part({
    this.label,
    this.text = '',
    this.figures = const [],
    required this.marks,
    this.options = const [],
    this.answer,
    this.rubric = const [],
    this.space = const [],
  });
  final String? label;
  final String text;
  final List<String> figures;
  final int marks;
  final List<String> options;
  final Object? answer;
  final List<Rubric> rubric;
  final List<Space> space;

  /// The spaces to print: as given, or bubbles for options, or 4 lines.
  List<Space> get spaces => space.isNotEmpty
      ? space
      : [
          options.isNotEmpty ? Space('choice', const {}) : Space('lines', const {'lines': 4}),
        ];

  factory Part.of(Json j) => Part(
    label: j['label'] as String?,
    text: (j['text'] as String?) ?? '',
    figures: [for (final f in (j['figures'] as List?) ?? const []) '$f'],
    marks: (j['marks'] as num?)?.toInt() ?? 0,
    options: [for (final o in (j['options'] as List?) ?? const []) '$o'],
    answer: j['answer'],
    rubric: [
      for (final r in (j['rubric'] as List?) ?? const [])
        Rubric(((r as Map)['marks'] as num?)?.toInt() ?? 0, (r['point'] as String?) ?? '', [for (final a in (r['accept'] as List?) ?? const []) '$a']),
    ],
    space: [for (final s in (j['space'] as List?) ?? const []) Space.of((s as Map).cast<String, dynamic>())],
  );
}

class Question {
  Question({required this.stem, this.media = const {}, this.figures = const [], this.parts = const []});
  final String stem;
  final Map<String, Media> media;
  final List<String> figures;
  final List<Part> parts;
  int get marks => parts.fold(0, (a, p) => a + p.marks);

  factory Question.of(Json j) => Question(
    stem: (j['stem'] as String?) ?? '',
    media: Media.mapOf(j['media']),
    figures: [for (final f in (j['figures'] as List?) ?? const []) '$f'],
    parts: [for (final p in (j['parts'] as List?) ?? const []) Part.of((p as Map).cast<String, dynamic>())],
  );
}

/// Option letters: A, B, C …
String letter(int i) => String.fromCharCode(65 + i);

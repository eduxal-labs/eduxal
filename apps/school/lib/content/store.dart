// Published lessons and questions on this device. The school worker serves them to members
// (GET /schools/{school}/content/...); versions and media are immutable, so each file is fetched
// once and kept under content/ for offline use. A topic's list (which versions are published) is
// refreshed when online and the last copy is used offline.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../api.dart';
import '../env.dart';
import '../session.dart';
import 'demo_content.dart';
import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show Json;

/// A published item in a topic: a lesson or a question, with the version to show or print.
class Published {
  Published({required this.id, required this.version, this.name = '', this.position = 0, this.lesson, this.kind = 0, this.marks = 0, this.difficulty = 0, this.unreviewed = false, this.checkedByAi = false, this.school = false, this.author, this.stem = ''});
  final String id;
  final String version;
  final String name;
  final int position;
  final String? lesson;
  final int kind;
  final int marks;
  final int difficulty;

  /// Not reviewed by System yet: only a Test school is given these.
  final bool unreviewed;

  /// The AI checked this version and it was published without the three approvals (`checked_by: 'ai'` in the list). Older lists and
  /// older school servers do not have the field: then it is false and nothing is labelled.
  final bool checkedByAi;

  /// One of the school's own questions (shown with the label "School").
  final bool school;
  final String? author;
  final String stem;
}

/// `checked_by` of a list entry: only the text 'ai' counts; anything else (missing, null, another word, another type) means no label.
bool checkedByAiOf(Object? entry) => entry is Map && entry['checked_by'] is String && (entry['checked_by'] as String).toLowerCase() == 'ai';

class TopicContent {
  TopicContent(this.lessons, this.questions, {this.test = false});
  final List<Published> lessons;
  final List<Published> questions;

  /// A Test school's list: it holds the lessons and questions nobody has reviewed yet, labelled.
  final bool test;
  static TopicContent empty = TopicContent(const [], const []);

  factory TopicContent.of(Json j) => TopicContent(
    [
      // a lesson with no version has nothing to show (after Test is switched off, one that work stands on)
      for (final l in (j['lessons'] as List?) ?? const [])
        if ((l as Map)['version'] != null && '${l['version']}'.isNotEmpty)
          Published(id: '${l['id']}', version: '${l['version']}', name: (l['name'] as String?) ?? '', position: (l['position'] as num?)?.toInt() ?? 0, unreviewed: l['unreviewed'] == true, checkedByAi: checkedByAiOf(l)),
    ]..sort((a, b) => a.position.compareTo(b.position)),
    [
      for (final q in (j['questions'] as List?) ?? const [])
        Published(
          id: '${(q as Map)['id']}',
          version: '${q['version']}',
          lesson: q['lesson'] as String?,
          kind: (q['kind'] as num?)?.toInt() ?? 0,
          marks: (q['marks'] as num?)?.toInt() ?? 0,
          difficulty: (q['difficulty'] as num?)?.toInt() ?? 0,
          unreviewed: q['unreviewed'] == true,
          checkedByAi: checkedByAiOf(q),
          school: q['school'] == true,
          author: q['author'] as String?,
          stem: (q['stem'] as String?) ?? '',
        ),
    ],
    test: j['test'] == true,
  );
}

/// How screens open the store of a school; tests replace it with one that needs no files or network.
ContentStore Function(String school) contentStoreOf = ContentStore.new;

class ContentStore {
  ContentStore(this.school);
  final String school;

  static final _mem = <String, Future<Object?>>{};

  Directory get _dir => Directory('${session.dir}/content/$school');

  Future<File> _file(String name) async {
    await _dir.create(recursive: true);
    return File('${_dir.path}/$name');
  }

  /// What is published in a topic, with every version file (one call caches a whole topic for
  /// offline use); the copy on the device when offline.
  Future<TopicContent> topic(String topic) async {
    if (demoMode) return demoTopic(topic);
    final f = await _file('topic-$topic.json');
    try {
      final j = await api.topicContent(school, topic);
      final whole = j['answers'] != false;
      for (final (kind, list) in [('lessons', j['lessons']), ('questions', j['questions'])]) {
        for (final x in (list as List?) ?? const []) {
          final m = (x as Map).cast<String, dynamic>();
          final c = m.remove('content');
          if (c is Map) await _keepVersion(kind, '${m['id']}', '${m['version']}', c.cast<String, dynamic>(), whole: whole || kind == 'lessons');
        }
      }
      await f.writeAsString(jsonEncode(j));
      (_flags[school] ??= {}).addAll([for (final q in (j['questions'] as List?) ?? const []) if ((q as Map)['unreviewed'] == true) '${q['id']}']);
      _aiChecked[school]?.addAll(_aiKeys(j));
      return TopicContent.of(j);
    } catch (_) {
      if (await f.exists()) return TopicContent.of((jsonDecode(await f.readAsString()) as Map).cast<String, dynamic>());
      rethrow;
    }
  }

  /// Questions whose newest list entry said they are not reviewed, from the topic lists kept on this device (for screens that
  /// only know a question's id, like practice). Only a Test school's lists carry the flag.
  Future<bool> isUnreviewed(String question) async {
    final m = _flags[school] ??= await _readFlags();
    return m.contains(question);
  }

  static final _flags = <String, Set<String>>{};

  /// Whether this exact version of a lesson or question was checked by the AI and published without review, from the topic lists kept
  /// on this device (for screens that only know the id and version, like an open lesson). A list kept before the field existed says no.
  Future<bool> isCheckedByAi(String id, String version) async {
    final m = _aiChecked[school] ??= await _readAiChecked();
    return m.contains('$id/$version');
  }

  static final _aiChecked = <String, Set<String>>{};

  static Set<String> _aiKeys(Map j) => {
    for (final kind in const ['lessons', 'questions'])
      for (final x in (j[kind] as List?) ?? const [])
        if (checkedByAiOf(x)) '${(x as Map)['id']}/${x['version']}',
  };

  Future<Set<String>> _readAiChecked() async {
    final out = <String>{};
    if (demoMode || !await _dir.exists()) return out;
    await for (final f in _dir.list()) {
      final name = f.path.split('/').last;
      if (f is! File || !name.startsWith('topic-')) continue;
      try {
        out.addAll(_aiKeys(jsonDecode(await f.readAsString()) as Map));
      } catch (_) {}
    }
    return out;
  }

  Future<Set<String>> _readFlags() async {
    final out = <String>{};
    if (demoMode || !await _dir.exists()) return out;
    await for (final f in _dir.list()) {
      final name = f.path.split('/').last;
      if (f is! File || !name.startsWith('topic-')) continue;
      try {
        final j = jsonDecode(await f.readAsString()) as Map;
        for (final q in (j['questions'] as List?) ?? const []) {
          if ((q as Map)['unreviewed'] == true) out.add('${q['id']}');
        }
      } catch (_) {}
    }
    return out;
  }

  /// A question the school wrote (or edited) on this device: its body is kept at once, under the same name the version file
  /// would have, so it can be read and printed before it reaches the school. Staff only; never the student copy.
  Future<void> keepOwn(String id, String version, Json body) async {
    if (demoMode) {
      demoOwn['$id/$version'] = body;
    } else {
      final f = await _file('questions-$id-$version.json');
      await f.writeAsString(jsonEncode(body));
    }
    _mem['$school/questions/$id/$version'] = Future.value(body);
  }

  // People who don't work at the school get questions without answers and rubric: such a copy is
  // kept apart ("-part") so it is never taken for the whole question.
  Future<void> _keepVersion(String kind, String id, String version, Json j, {required bool whole}) async {
    final f = await _file('$kind-$id-$version${whole ? '' : '-part'}.json');
    if (!await f.exists()) await f.writeAsString(jsonEncode(j));
  }

  Future<Json> _version(String kind, String id, String version) async {
    final key = '$school/$kind/$id/$version';
    return (await _mem.putIfAbsent(key, () async {
          if (demoMode) return demoVersion(kind, id);
          final f = await _file('$kind-$id-$version.json');
          if (await f.exists()) return (jsonDecode(await f.readAsString()) as Map).cast<String, dynamic>();
          try {
            final j = await api.contentVersion(school, kind, id, version);
            final whole = kind == 'lessons' || [for (final p in (j['parts'] as List?) ?? const []) p as Map].any((p) => p.containsKey('rubric'));
            await _keepVersion(kind, id, version, j, whole: whole);
            return j;
          } catch (e) {
            final part = await _file('$kind-$id-$version-part.json');
            if (await part.exists()) return (jsonDecode(await part.readAsString()) as Map).cast<String, dynamic>();
            _mem.remove(key);
            rethrow;
          }
        }))!
        as Json;
  }

  /// A question version as the JSON it is kept in (to edit a school question).
  Future<Json> questionJson(String id, String version) => _version('questions', id, version);

  /// A picture chosen for a school question, kept at once so it shows before the school has it (the school serves it back with the lesson's media).
  Future<void> keepMedia(String media, Uint8List bytes) async {
    if (!demoMode) await (await _file('media-$media')).writeAsBytes(bytes);
    _mem['$school/media/$media'] = Future.value(bytes);
  }

  Future<Lesson> lesson(String id, String version) async => Lesson.of(await _version('lessons', id, version));
  Future<Question> question(String id, String version) async => Question.of(await _version('questions', id, version));

  /// With the right answer and marking points, for whoever sees the marked task it was in. Kept apart, so
  /// that the answer never comes along when the question is asked again.
  Future<Question> solved(String id, String version, String task) async {
    if (demoMode) return question(id, version);
    final f = await _file('solved-$id-$version.json');
    if (await f.exists()) return Question.of((jsonDecode(await f.readAsString()) as Map).cast<String, dynamic>());
    try {
      final j = await api.solvedQuestion(school, id, version, task);
      await f.writeAsString(jsonEncode(j));
      return Question.of(j);
    } catch (_) {
      return question(id, version);
    }
  }

  /// A lesson's image or video, kept for good once fetched.
  Future<Uint8List?> media(String lesson, String media) async {
    final key = '$school/media/$media';
    return (await _mem.putIfAbsent(key, () async {
          if (demoMode) return demoMedia(media);
          final f = await _file('media-$media');
          if (await f.exists()) return f.readAsBytes();
          try {
            final b = await api.contentMedia(school, lesson, media);
            await f.writeAsBytes(b);
            return b;
          } catch (_) {
            _mem.remove(key);
            return null;
          }
        }))
        as Uint8List?;
  }

  /// Fetches a lesson and all its media so it opens offline.
  Future<void> keep(String lesson, String version) async {
    final l = await this.lesson(lesson, version);
    for (final m in l.media.values) {
      await media(lesson, m.id);
    }
  }
}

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
  Published({required this.id, required this.version, this.name = '', this.position = 0, this.lesson, this.kind = 0, this.marks = 0, this.difficulty = 0, this.unreviewed = false, this.school = false, this.eduxal, this.newer});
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

  /// The school's own version (its own question, or its correction of one of Eduxal's), in place of Eduxal's.
  final bool school;

  /// For a correction: the version Eduxal has now, and a later one the school has not chosen about yet.
  final String? eduxal;
  final String? newer;
}

class TopicContent {
  TopicContent(this.lessons, this.questions);
  final List<Published> lessons;
  final List<Published> questions;
  static TopicContent empty = TopicContent(const [], const []);

  factory TopicContent.of(Json j) => TopicContent(
    [
      for (final l in (j['lessons'] as List?) ?? const [])
        Published(id: '${(l as Map)['id']}', version: '${l['version']}', name: (l['name'] as String?) ?? '', position: (l['position'] as num?)?.toInt() ?? 0),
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
          school: q['school'] == true,
          eduxal: q['eduxal'] as String?,
          newer: q['newer'] as String?,
        ),
    ],
  );
}

/// Makes the store of a school. Tests put their own here.
ContentStore Function(String school) contentStoreFor = ContentStore.new;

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
      return TopicContent.of(j);
    } catch (_) {
      if (await f.exists()) return TopicContent.of((jsonDecode(await f.readAsString()) as Map).cast<String, dynamic>());
      rethrow;
    }
  }

  // People who don't work at the school get questions without answers and rubric: such a copy is
  // kept apart ("-part") so it is never taken for the whole question.
  Future<void> _keepVersion(String kind, String id, String version, Json j, {required bool whole}) async {
    final f = await _file('$kind-$id-$version${whole ? '' : '-part'}.json');
    if (!await f.exists()) await _writeWhole(f, jsonEncode(j));
  }

  /// A file is written whole or not at all: to a name of its own first, then moved into place.
  static Future<void> _writeWhole(File f, String text) async {
    final tmp = File('${f.path}.tmp');
    try {
      await tmp.writeAsString(text, flush: true);
      await tmp.rename(f.path);
    } catch (_) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
    }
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

  /// The version as the school sent it (a plain map), for editing.
  Future<Json> raw(String kind, String id, String version) => _version(kind, id, version);

  /// Keeps a version written on this device (a correction), so it opens at once and offline; it is the school's to keep for good.
  Future<void> keepVersion(String kind, String id, String version, Json body) async {
    _mem['$school/$kind/$id/$version'] = Future<Object?>.value(body);
    if (demoMode) return;
    final f = await _file('$kind-$id-$version.json');
    await _writeWhole(f, jsonEncode(body));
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

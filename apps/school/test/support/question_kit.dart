// Shared by the tests of corrected questions: a school with a teacher, one question held by two pieces of work at its first version, and a store that
// keeps what is written on the device.
import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';

import 'class_school.dart';

final q = hexOf(cid(200)), v1 = hexOf(cid(201)), lesson = hexOf(cid(32)), item = hexOf(cid(70)), item2 = hexOf(cid(71));
const grants = [('question_fixes', 'correct'), ('question_fixes', 'list'), ('question_versions', 'list'), ('question_news', 'choose'), ('question_news', 'list'), ('assessments', 'list'), ('assessments', 'view'), ('results', 'view'), ('comments', 'send')];

Map<String, dynamic> body(String stem, {List<(int, String)> points = const [(1, 'one'), (1, 'two')], Object? answer = '3/4', List<String>? options, String? label}) => {
  'stem': stem,
  'parts': [
    {
      if (label != null) 'label': label,
      'text': 'Work it out',
      'marks': [for (final p in points) p.$1].fold<int>(0, (a, b) => a + b),
      if (options != null) 'options': options,
      'answer': answer,
      'rubric': [for (final p in points) {'marks': p.$1, 'point': p.$2}],
    },
  ],
};

/// What the device holds of questions: every version written or fetched.
class Kept extends ContentStore {
  Kept() : super('s');
  final versions = <String, Map<String, dynamic>>{};
  @override
  Future<Map<String, dynamic>> raw(String kind, String id, String version) async => versions['$id/$version'] ?? (throw StateError('not on this device'));
  @override
  Future<void> keepVersion(String kind, String id, String version, Map<String, dynamic> body) async => versions['$id/$version'] = body;
  @override
  Future<Question> question(String id, String version) async => Question.of(await raw('questions', id, version));
  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}

late Kept kept;

Future<SchoolCtx> school({bool owner = false, List<(String, String)> can = grants, bool own = false}) async {
  final s = await classSchool(role: owner ? 'owner' : 'teacher', grants: can, work: false, girls: 5, boys: 0, history: false);
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'lessons', {'id': cid(32), 'topic': cid(31), 'name': 'Adding fractions', 'position': 1});
  kept = Kept()..versions['$q/$v1'] = body('Add 1/2 and 1/4');
  contentStoreFor = (_) => kept;
  if (own) ins(s.db, 'own_questions', {'id': cid(200), 'lesson': cid(32), 'kind': 2, 'marks': 2, 'difficulty': 2, 'version': cid(201), 'status': 0, 'author': bytesOf(me), 'stem': 'Add 1/2 and 1/4', 'used': 0, 'created': now, 'updated': now});
  // two pieces of work hold the question at its first version; the first is the same for everyone and its students have their own rows
  for (final (id, shared) in [(70, true), (71, false)]) {
    final list = jsonEncode([[q, v1, lesson]]);
    ins(s.db, 'assessments', {'id': cid(id), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Quiz ${id - 69}', 'marks': 10, 'created': now, 'updated': now, 'shared': shared ? 1 : 0, 'accepted': now, if (shared) 'list': list});
    for (var i = 0; i < 5; i++) {
      ins(s.db, 'picks', {'student': cid(100 + i), 'item': cid(id), 'list': list, 'created': now, 'accepted': now, 'pages': 2});
    }
  }
  s.db.touch({'lessons', 'assessments', 'picks', 'own_questions'});
  return s;
}


List<Map<String, Object?>> sent(SchoolCtx s, String action) => [for (final r in s.db.select('SELECT "values" FROM changes WHERE status IN (0, 1)')) if ((r['values'] as String).contains(action)) {...r}];

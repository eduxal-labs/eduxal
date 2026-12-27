// Questions System has not reviewed yet, for papers made in a Test school. The school gives them only to a Test school; a paper that
// used one tells the school, so it can be printed again whatever the school becomes later.
import '../api.dart';
import '../ui/scope.dart';
import 'store.dart';

/// The label every such question carries where it is shown.
const unreviewedLabel = 'Not reviewed';

/// The unreviewed questions of a topic (the latest saved version of each), labelled.
Future<List<Published>> unreviewedOf(SchoolCtx s, String topic) async {
  final j = await api.testCall(s.id, 'GET', 'unreviewed/topics/$topic');
  return [
    for (final q in ((j['questions'] as List?) ?? const []).cast<Map<String, dynamic>>())
      Published(id: '${q['id']}', version: '${q['version']}', lesson: q['lesson'] as String?, kind: (q['kind'] as num?)?.toInt() ?? 0, marks: (q['marks'] as num?)?.toInt() ?? 0, difficulty: (q['difficulty'] as num?)?.toInt() ?? 0, unreviewed: true),
  ];
}

/// Tell the school which unreviewed versions the papers used.
Future<void> pinUnreviewed(SchoolCtx s, Iterable<dynamic> papers) async {
  final used = <String, Map<String, String>>{};
  for (final p in papers) {
    for (final q in p.questions) {
      if (q.unreviewed as bool) used['${q.id}/${q.version}'] = {'question': q.id as String, 'version': q.version as String};
    }
  }
  if (used.isNotEmpty) await api.testCall(s.id, 'POST', 'unreviewed/pin', {'questions': used.values.toList()});
}

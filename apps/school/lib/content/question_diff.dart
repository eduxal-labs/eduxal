// What differs between two versions of a question, for the history ("changed the wording and the marks") and for the choice a teacher makes (the old and the
// new side by side with the changes marked). Works on the plain map of a question, as the school keeps it.

import 'dart:convert';

typedef Body = Map<String, dynamic>;

bool _same(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

List<Map<String, dynamic>> _parts(Body? b) => [for (final p in (b?['parts'] as List? ?? const [])) (p as Map).cast<String, dynamic>()];

/// Plain names of what differs, the same the school writes in a version's history: wording, options, answer, marks, rubric, other. Empty when nothing does.
List<String> changedParts(Body? before, Body after) {
  if (before == null) return const [];
  final bp = _parts(before), ap = _parts(after);
  bool differs(Object? Function(Map<String, dynamic>) f) => !_same([for (final p in bp) f(p)], [for (final p in ap) f(p)]);
  return [
    if (before['stem'] != after['stem'] || differs((p) => [p['label'], p['text']]) || bp.length != ap.length) 'wording',
    if (differs((p) => p['options'])) 'options',
    if (differs((p) => p['answer'])) 'answer',
    if (differs((p) => p['marks'])) 'marks',
    if (differs((p) => [p['rubric'], p['mistakes']])) 'rubric',
    if (!_same(before['figures'], after['figures']) || !_same(before['media'], after['media']) || differs((p) => [p['figures'], p['space']])) 'other',
  ];
}

/// One thing of a question as it was and as it is. [old] or [now] null: it was not there, or it is gone.
class DiffRow {
  const DiffRow(this.label, this.old, this.now);
  final String label;
  final String? old;
  final String? now;
  bool get changed => old != now;
}

String _marks(Object? m) => m == null ? '' : '$m ${m == 1 ? 'mark' : 'marks'}';

/// The things of one part, in the order a teacher reads them.
Map<String, String> _lines(Map<String, dynamic>? p) {
  if (p == null) return const {};
  final options = [for (final o in (p['options'] as List? ?? const [])) '$o'];
  final right = p['answer'];
  return {
    if ('${p['text'] ?? ''}'.isNotEmpty) 'Words': '${p['text']}',
    if (options.isNotEmpty) 'Options': [for (final (i, o) in options.indexed) '${String.fromCharCode(65 + i)}. $o${right == i ? '  (right answer)' : ''}'].join('\n'),
    if (options.isEmpty && p['answer'] != null) 'Answer': '${p['answer']}',
    'Marks': _marks(p['marks']),
    'Marking points': [
      for (final r in (p['rubric'] as List? ?? const []))
        '${_marks((r as Map)['marks'])}: ${r['point']}${(r['accept'] as List? ?? const []).isEmpty ? '' : '  (also accepts ${(r['accept'] as List).join('; ')})'}',
    ].join('\n'),
    if ((p['mistakes'] as List? ?? const []).isNotEmpty) 'Common mistakes': (p['mistakes'] as List).join('\n'),
  };
}

/// Every thing of the question with how it was and how it is, in reading order. A part is matched by its place; a part that was added or taken out shows on one side.
List<DiffRow> diffBodies(Body? old, Body now) {
  final out = <DiffRow>[DiffRow('Question', old == null ? null : '${old['stem']}', '${now['stem']}')];
  final op = _parts(old), np = _parts(now);
  for (var i = 0; i < (op.length > np.length ? op.length : np.length); i++) {
    final a = i < op.length ? op[i] : null, b = i < np.length ? np[i] : null;
    final label = (b?['label'] ?? a?['label']);
    final head = (op.length > 1 || np.length > 1) ? 'Part ${label ?? i + 1}' : null;
    final la = _lines(a), lb = _lines(b);
    for (final k in [...lb.keys, ...la.keys.where((k) => !lb.containsKey(k))]) {
      out.add(DiffRow(head == null ? k : '$head · $k', old == null && a == null ? null : la[k], b == null ? null : lb[k]));
    }
  }
  return out;
}

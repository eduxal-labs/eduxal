// Lesson and question content (mirrors dashboard/src/pages/content.tsx, data half): reading and writing
// the version JSON, the version cache, labels, and loading one item's versions (live, draft, in review).

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart';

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
  final r = await Future.wait<Json?>([
    probe.draftV == null ? Future.value(null) : fetchVersion(kind, id, probe.draftV!),
    probe.live == null ? Future.value(null) : fetchVersion(kind, id, probe.live!),
    probe.reviewV == null ? Future.value(null) : fetchVersion(kind, id, probe.reviewV!),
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

// ---------- lesson JSON ----------

String _str(Object? v) => v is String ? v : (v is num ? _num(v) : '');
String _num(num v) => v is int || v == v.roundToDouble() && v.abs() < 1e15 ? '${v.toInt()}' : '$v';
Map<String, dynamic> _obj(Object? v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

class Section {
  Section({this.heading = '', this.body = '', Map<String, dynamic>? extra}) : extra = extra ?? {};
  String heading;
  String body;
  final Map<String, dynamic> extra;
}

class LessonDoc {
  LessonDoc({required this.title, required this.objectives, required this.sections, required this.extra});
  final String title;
  final List<String> objectives;
  final List<Section> sections;
  final Map<String, dynamic> extra;
}

/// Reads any lesson JSON into title, objectives and sections; keys it does not know are kept in extra.
LessonDoc readLesson(Map<String, dynamic>? content, [String fallbackTitle = '']) {
  final extra = {...?content}
    ..remove('title')
    ..remove('objectives')
    ..remove('sections');
  final title = content?['title'], objectives = content?['objectives'], sections = content?['sections'];
  final objs = objectives is List
      ? objectives.map(_str).toList()
      : objectives is String
      ? objectives.split('\n')
      : <String>[];
  var secs = sections is List
      ? sections.map((s) {
          if (s is String) return Section(body: s);
          final o = _obj(s);
          final rest = {...o}
            ..remove('heading')
            ..remove('title')
            ..remove('body')
            ..remove('text');
          return Section(heading: _str(o['heading'] ?? o['title']), body: _str(o['body'] ?? o['text']), extra: rest);
        }).toList()
      : <Section>[];
  if (secs.isEmpty && extra['body'] is String) {
    secs = [Section(body: extra['body'] as String)];
    extra.remove('body');
  }
  final t = _str(title);
  return LessonDoc(
    title: t.isNotEmpty ? t : fallbackTitle,
    objectives: objs.map((o) => o.trim()).where((o) => o.isNotEmpty).toList(),
    sections: secs,
    extra: extra,
  );
}

Map<String, dynamic> writeLesson(LessonDoc d) => {
  ...d.extra,
  'title': d.title.trim(),
  'objectives': d.objectives.map((o) => o.trim()).where((o) => o.isNotEmpty).toList(),
  'sections': d.sections
      .map((s) => <String, dynamic>{...s.extra, 'heading': s.heading.trim(), 'body': s.body.trim()})
      .where((s) => (s['heading'] as String).isNotEmpty || (s['body'] as String).isNotEmpty || s.length > 2)
      .toList(),
};

// ---------- question JSON ----------

class QuestionDoc {
  QuestionDoc({this.stem = '', List<String>? options, this.correct, this.answer = '', this.scheme = '', Map<String, dynamic>? extra})
    : options = options ?? [],
      extra = extra ?? {};
  final String stem;
  final List<String> options;
  final int? correct;
  final String answer;
  final String scheme;
  final Map<String, dynamic> extra;
}

/// { stem, options?, answer?, scheme }: for multiple choice, answer is the index of the correct option.
QuestionDoc readQuestion(Map<String, dynamic>? content) {
  final c = content ?? const <String, dynamic>{};
  final extra = {...c}
    ..remove('stem')
    ..remove('options')
    ..remove('answer')
    ..remove('scheme');
  final options = c['options'], answer = c['answer'], scheme = c['scheme'];
  final opts = options is List ? options.map((o) => o is Map ? _str(_obj(o)['text'] ?? _obj(o)['label']) : _str(o)).toList() : <String>[];
  int? correct;
  var ans = '';
  if (answer is num && opts.isNotEmpty) {
    correct = answer >= 0 && answer < opts.length && answer == answer.roundToDouble() ? answer.toInt() : null;
  } else if (answer is String && opts.isNotEmpty) {
    final a = answer.trim();
    final i = RegExp(r'^[A-Za-z]$').hasMatch(a) ? a.toUpperCase().codeUnitAt(0) - 65 : opts.indexWhere((o) => o.trim().toLowerCase() == a.toLowerCase());
    if (i >= 0 && i < opts.length) {
      correct = i;
    } else {
      ans = answer;
    }
  } else if (answer is String) {
    ans = answer;
  } else if (answer != null) {
    ans = jsonEncode(answer);
  }
  return QuestionDoc(
    stem: _str(c['stem']),
    options: opts,
    correct: correct,
    answer: ans,
    scheme: scheme is List ? scheme.map(_str).join('\n') : _str(scheme),
    extra: extra,
  );
}

Map<String, dynamic> writeQuestion(QuestionDoc d, int kind) {
  final out = <String, dynamic>{...d.extra, 'stem': d.stem.trim()};
  if (kind == 0) {
    out['options'] = d.options.map((o) => o.trim()).toList();
    out['answer'] = d.correct;
  } else if (d.answer.trim().isNotEmpty) {
    out['answer'] = d.answer.trim();
  }
  out['scheme'] = d.scheme.trim();
  return out;
}

/// Same JSON, for "unchanged" checks.
bool sameJson(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

// Generate on each page (Test schools, owners only). The school describes what each page can make (GET make), shows what a
// choice would make (preview), makes it in steps (POST make/{kind}, repeated until done) and takes it back (undo, clear).
// Plain Dart: the pages and the sheet only talk to a MakeService, so a screen test can stand in for the school with a
// MakeCall. The school decides who may use any of it; the app only hides what it would refuse.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:eduxal_core/eduxal_core.dart' show ApiError, toast;
import 'package:flutter/foundation.dart';

import '../api.dart';
import '../data/ids.dart';
import '../session.dart';
import 'test_school.dart' show Json, TestCall;

typedef MakeCall = TestCall;

/// The kinds the school can make, in the words of the contract. Where a kind is not listed by the school, + stays manual only.
const makeKinds = [
  'terms', 'grades', 'streams', 'subjects_teachers', 'class_teachers', 'students', 'placements', 'guardians', 'teachers', 'staff',
  'departments', 'bells', 'timetable', 'attendance', 'assessments', 'homework', 'exams', 'conditions', 'visits', 'stock', 'doses',
  'restocks', 'incidents', 'damages', 'structures', 'invoices', 'payments', 'waivers', 'expenses', 'purchases', 'payroll', 'books',
  'sponsorship', 'recon', 'loans', 'boarding', 'rolls', 'meals', 'labs', 'assets', 'notices', 'enrolments', 'meetings', 'practice',
];

/// The place a page's maker belongs to: the kind, and the page's own context (this student, this class, this structure …)
/// under the names the school knows: student, stream, grade, term, structure, store, exam.
class Make {
  const Make(this.kind, {this.context = const {}});
  final String kind;
  final Map<String, String> context;

  /// The same maker for another row (a student's page for guardians, a class for students).
  Make within(Map<String, String?> more) => Make(kind, context: {...context, for (final e in more.entries) if (e.value != null && e.value!.isNotEmpty) e.key: e.value!});

  @override
  bool operator ==(Object other) => other is Make && other.kind == kind && mapEquals(other.context, context);
  @override
  int get hashCode => Object.hash(kind, Object.hashAll([for (final e in context.entries.toList()..sort((a, b) => a.key.compareTo(b.key))) '${e.key}=${e.value}']));
}

class MakeNeed {
  MakeNeed(this.code, this.message, this.maker);
  factory MakeNeed.from(Object? j) {
    final m = j is Map ? j : const {};
    return MakeNeed('${m['code'] ?? ''}', '${m['message'] ?? 'Something is missing first.'}', m['maker'] == null ? null : '${m['maker']}');
  }
  final String code, message;

  /// The kind that makes the missing thing, when the school knows one.
  final String? maker;
}

class MakeChoice {
  MakeChoice(this.id, this.name, this.group);
  final String id, name;
  final String? group;
}

/// One thing to choose, as the school describes it. The form is drawn from these only.
class MakeField {
  MakeField({required this.key, required this.label, required this.type, this.def, this.min, this.max, this.choices = const [], this.left, this.right, this.hint});
  factory MakeField.from(Object? j) {
    final m = j is Map ? j : const {};
    return MakeField(
      key: '${m['key']}',
      label: '${m['label'] ?? m['key']}',
      type: '${m['type']}',
      def: m['default'],
      min: (m['min'] as num?)?.toInt(),
      max: (m['max'] as num?)?.toInt(),
      choices: [
        for (final c in (m['choices'] as List?) ?? const [])
          if (c is Map) MakeChoice('${c['id']}', '${c['name'] ?? c['id']}', c['group'] == null ? null : '${c['group']}'),
      ],
      left: m['left'] == null ? null : '${m['left']}',
      right: m['right'] == null ? null : '${m['right']}',
      hint: m['hint'] == null ? null : '${m['hint']}',
    );
  }

  final String key, label, type;
  final Object? def;
  final int? min, max;
  final List<MakeChoice> choices;

  /// A split's two ends: its value is the percent of [right].
  final String? left, right;
  final String? hint;

  static const known = {'int', 'percent', 'split', 'choice', 'multi', 'toggle', 'money', 'date'};

  /// False for a type a newer school sends that this app does not know: the form leaves it out and the school's default is used.
  bool get drawn => known.contains(type);
}

class Maker {
  Maker({required this.kind, required this.label, required this.ready, this.needs = const [], this.fields = const [], this.count = 0});
  factory Maker.from(Object? j) {
    final m = j is Map ? j : const {};
    return Maker(
      kind: '${m['kind']}',
      label: '${m['label'] ?? m['kind']}',
      ready: m['ready'] != false,
      needs: [for (final n in (m['needs'] as List?) ?? const []) MakeNeed.from(n)],
      fields: [for (final f in (m['fields'] as List?) ?? const []) if (f is Map && f['key'] != null) MakeField.from(f)],
      count: (m['count'] as num?)?.toInt() ?? 0,
    );
  }
  final String kind, label;
  final bool ready;
  final List<MakeNeed> needs;
  final List<MakeField> fields;

  /// What this kind has made here so far.
  final int count;

  /// The options the school starts from: every field's own default, including those this app does not draw.
  Json defaults() => {for (final f in fields) if (f.def != null) f.key: f.def};
}

class MakePreview {
  MakePreview({this.ready = true, this.needs = const [], this.total = 0, this.lines = const [], this.sample = const []});
  factory MakePreview.from(Json j) => MakePreview(
    ready: j['ready'] != false,
    needs: [for (final n in (j['needs'] as List?) ?? const []) MakeNeed.from(n)],
    total: (j['total'] as num?)?.toInt() ?? 0,
    lines: [for (final l in (j['lines'] as List?) ?? const []) if (l is Map) (label: '${l['label']}', count: (l['count'] as num?)?.toInt() ?? 0)],
    sample: [for (final s in (j['sample'] as List?) ?? const []) '$s'],
  );
  final bool ready;
  final List<MakeNeed> needs;
  final int total;
  final List<({String label, int count})> lines;
  final List<String> sample;
}

/// One run: what is being made, how far it is, and how it ended.
class MakeRun {
  MakeRun({required this.id, required this.kind, this.label = '', this.step = 0, this.total = 0, this.made = 0, this.done = false, this.error, this.summary = ''});
  final String id, kind;
  String label;
  int step, total, made;
  bool done;

  /// A plain sentence when the run stopped before the end.
  String? error;

  /// What the preview said this would make, for the message afterwards.
  String summary;
  double? get fraction => total <= 0 ? null : (step / total).clamp(0.0, 1.0);
}

class MadeItem {
  MadeItem({required this.run, required this.kind, required this.label, required this.made, required this.created, required this.done});
  factory MadeItem.from(Object? j) {
    final m = j is Map ? j : const {};
    return MadeItem(
      run: '${m['run']}',
      kind: '${m['kind']}',
      label: '${m['label'] ?? m['kind']}',
      made: (m['made'] as num?)?.toInt() ?? 0,
      created: (m['created'] as num?)?.toInt() ?? 0,
      done: m['done'] != false,
    );
  }
  final String run, kind, label;
  final int made, created;

  /// False while it was still being made (a run left half way).
  final bool done;
}

/// Plain words for an error from the school (or from the road to it).
String makeWords(Object e) {
  if (e is ApiError) {
    if (e.message.isNotEmpty && e.code != 'error') return e.message;
    if (e.status == 403) return 'Only the owner of a Test school can do this.';
    return e.message.isNotEmpty ? e.message : 'The school could not do that.';
  }
  return 'There is no connection to the school right now.';
}

/// An answer that says the school got the call and refused it (so repeating it will not help), not one that got lost.
bool _refused(Object e) => e is ApiError && e.status >= 400 && e.status < 500 && e.status != 408 && e.status != 429;

/// The run going on, which tells its listeners again each time it moves on (the same run changes under them).
class RunNotifier extends ChangeNotifier {
  MakeRun? _value;
  MakeRun? get value => _value;
  set value(MakeRun? v) {
    _value = v;
    notifyListeners();
  }

  void touch() => notifyListeners();
}

/// A message to the person; where there is no screen (a test of the calls alone) it is left unsaid.
void _say(String text, {bool bad = false, String? action, VoidCallback? onAction}) {
  try {
    toast(text, bad: bad, action: action, onAction: onAction);
  } catch (_) {}
}

/// The "Make" side of one school: what it can make, runs, and what has been made. One per school, shared by every page.
class MakeService extends ChangeNotifier {
  MakeService(this.school, this.call, {this.read, this.write, this.pause = const Duration(milliseconds: 600)});

  final String school;
  final MakeCall call;

  /// Where the list of kinds is kept between visits, so Generate still shows (and says it needs a connection) while offline.
  final String? Function(String key)? read;
  final void Function(String key, String value)? write;

  /// How long to wait before repeating a call whose answer was lost.
  final Duration pause;

  static final _all = <String, MakeService>{};

  /// For tests: how a school's service reaches the school.
  static MakeCall Function(String school)? stand;

  static MakeService of(String school) => _all.putIfAbsent(school, () {
    final c = stand?.call(school) ?? (String m, String p, [Json? b]) => api.testCall(school, m, p, b);
    return MakeService(
      school,
      c,
      read: (k) {
        try {
          return session.user.get(k);
        } catch (_) {
          return null;
        }
      },
      write: (k, v) {
        try {
          session.user.put(k, v);
        } catch (_) {}
      },
    );
  });

  /// For tests: forget every service.
  static void reset() => _all.clear();

  /// Set a service for a school (tests).
  static MakeService use(MakeService s) => _all[s.school] = s;

  Set<String>? _kinds;
  final _labels = <String, String>{};
  bool unsupported = false;
  Future<void>? _loading;
  DateTime? _loadedAt;

  /// The kinds of maker the school listed (or listed last time), null before anyone knows.
  Set<String>? get kinds => _kinds ?? _cached();

  Set<String>? _cached() {
    final raw = read?.call('make:$school');
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map;
      if (j['unsupported'] == true) return const {};
      for (final e in (j['labels'] as Map? ?? const {}).entries) {
        _labels['${e.key}'] = '${e.value}';
      }
      return {for (final k in (j['kinds'] as List)) '$k'};
    } catch (_) {
      return null;
    }
  }

  /// Does this school make this kind? False until the school has answered (or answered before), and for an older school
  /// that answers 404.
  bool offers(String kind) => !unsupported && (kinds?.contains(kind) ?? false);

  /// The kind's name in lower case ("students"), for tooltips and messages.
  String noun(String kind) => (_labels[kind] ?? kind.replaceAll('_', ' ')).toLowerCase();

  /// Asks the school what it can make, once in a while: pages call this as they appear.
  Future<void> ensure() {
    final at = _loadedAt;
    if (_loading != null) return _loading!;
    if (at != null && DateTime.now().difference(at) < const Duration(minutes: 5)) return Future.value();
    return _loading = _load().whenComplete(() => _loading = null);
  }

  /// Ask again now (after something was made or taken back, the lists of what is ready change).
  Future<void> refresh() {
    _loadedAt = null;
    return ensure();
  }

  Future<void> _load() async {
    try {
      final r = await call('GET', 'make');
      final list = [for (final m in (r['makers'] as List?) ?? const []) Maker.from(m)];
      _kinds = {for (final m in list) m.kind};
      for (final m in list) {
        _labels[m.kind] = m.label;
      }
      unsupported = false;
      _loadedAt = DateTime.now();
      write?.call('make:$school', jsonEncode({'kinds': _kinds!.toList(), 'labels': _labels}));
    } catch (e) {
      if (e is ApiError && e.status == 404) {
        unsupported = true;
        _kinds = const {};
        _loadedAt = DateTime.now();
        write?.call('make:$school', jsonEncode({'unsupported': true}));
      }
      // offline or a bad moment: what was known stays, and we ask again next time
    }
    notifyListeners();
  }

  static String _query(Map<String, String> context) => context.isEmpty ? '' : '?${context.entries.where((e) => e.value.isNotEmpty).map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&')}';

  /// The makers for a page's context, with their fields and what each still needs.
  Future<List<Maker>> makers(Map<String, String> context) async {
    final r = await call('GET', 'make${_query(context)}');
    return [for (final m in (r['makers'] as List?) ?? const []) Maker.from(m)];
  }

  Future<Maker?> maker(Make m) async => (await makers(m.context)).where((x) => x.kind == m.kind).firstOrNull;

  Future<MakePreview> preview(Make m, Json options) async => MakePreview.from(await call('POST', 'make/${m.kind}/preview', {'options': options, 'context': m.context}));

  // ---- runs ----

  /// The run going on now, for the sheet to show.
  final running = RunNotifier();

  /// What the last run finished with; the sheet reads it when it opens again.
  MakeRun? last;

  /// Makes it: the same call again and again until the school says done. [summary] is what the preview said, for the message.
  /// A lost answer repeats the very same call (same run id), which the school answers from where it was. Returns the run;
  /// its [MakeRun.error] says why it stopped early.
  Future<MakeRun> run(Make m, Json options, {String summary = '', String? id}) async {
    if (running.value != null) return running.value!;
    final run = MakeRun(id: id ?? hexOf(newId()), kind: m.kind, summary: summary);
    running.value = run;
    final body = {'run': run.id, 'options': options, 'context': m.context};
    var lost = 0;
    while (!run.done) {
      try {
        final r = await call('POST', 'make/${m.kind}', body);
        lost = 0;
        run
          ..label = '${r['label'] ?? run.label}'
          ..step = (r['step'] as num?)?.toInt() ?? run.step
          ..total = (r['total'] as num?)?.toInt() ?? run.total
          ..made = (r['made'] as num?)?.toInt() ?? run.made
          ..done = r['done'] == true;
        running.touch(); // the step moved on
      } catch (e) {
        if (_refused(e)) {
          run.error = makeWords(e);
          break;
        }
        if (++lost > 6) {
          run.error = 'The connection was lost. What was made so far is kept; Undo in Generated takes it back.';
          break;
        }
        await Future<void>.delayed(pause * math.min(lost, 4));
      }
    }
    last = run;
    running.value = null;
    unawaited(refresh());
    if (run.error == null) {
      _say(madeWords(run), action: 'Undo', onAction: () => unawaited(undo(run.id)));
    } else {
      _say(run.error!, bad: true);
    }
    return run;
  }

  /// "Made 30 students and 4 classes", from the preview; without one, the school's own count.
  String madeWords(MakeRun r) => r.summary.isNotEmpty ? 'Made ${r.summary}' : 'Made ${r.made} ${r.label.isEmpty ? noun(r.kind) : r.label.toLowerCase()}';

  // ---- what was made ----

  Future<List<MadeItem>> made() async {
    final r = await call('GET', 'made');
    return [for (final i in (r['items'] as List?) ?? const []) MadeItem.from(i)];
  }

  /// Takes one run back, in steps. Returns null when done, else the plain reason it could not (409 depends).
  Future<String?> undo(String run) async {
    try {
      Json r;
      do {
        r = await call('POST', 'made/$run/undo');
      } while (r['done'] != true && ((r['left'] as num?)?.toInt() ?? 0) > 0);
      _say('Taken back');
      unawaited(refresh());
      return null;
    } catch (e) {
      final why = makeWords(e);
      _say(why, bad: true);
      return why;
    }
  }

  /// Takes everything back.
  Future<String?> clear() async {
    try {
      Json r;
      do {
        r = await call('POST', 'made/clear');
      } while (r['done'] != true && ((r['left'] as num?)?.toInt() ?? 0) > 0);
      _say('Everything generated was taken back');
      unawaited(refresh());
      return null;
    } catch (e) {
      final why = makeWords(e);
      _say(why, bad: true);
      return why;
    }
  }
}

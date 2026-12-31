// The questions of a piece of work while they are being made and checked (the CHECK step), and when they are changed later.
//
// Same for everyone: one list, kept on the work (`list`). Different for each student: a list for each, kept in `picks`. Both are written to the
// school as they change (so leaving keeps the draft, on every device), and nothing is printed, saved or downloaded here.
//
// A swap replaces one question by another of the same marks from the topic's published questions: one that is not on this paper, was not
// refused for it already and is near the same difficulty. What was refused, what is kept (locked) and the swaps that can be undone are
// remembered on this device; the locks go to the school too, so a colleague's device keeps them.

import 'dart:convert';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show plural;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';

import '../content/compose.dart';
import '../content/pins.dart';
import '../content/store.dart';
import '../content/unreviewed.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/classes_data.dart';
import '../ui/scope.dart';

/// How far from a question's difficulty a swap may go.
const nearDifficulty = 1;

/// The key of the one paper of work that is the same for everyone.
const everyone = 'all';

/// What the teacher chose when making the work, kept on this device for the draft: own gaps, and (Test schools) unreviewed questions.
class DraftSettings {
  const DraftSettings({this.gaps = true, this.unreviewed = false});
  final bool gaps;
  final bool unreviewed;
}

String _key(String school, String item) => 'draft:$school:$item';

/// A question of a paper: what it is called in the list, its marks and difficulty, and its wording when it is on this device.
class DraftEntry {
  DraftEntry(this.pin, {this.meta, this.q, this.missing = false, this.unreviewed = false});
  final Pinned pin;
  final Published? meta;
  final Question? q;

  /// The wording is not on this device, and could not be fetched.
  final bool missing;
  final bool unreviewed;
  int get marks => q?.marks ?? meta?.marks ?? 0;
  int get difficulty => meta?.difficulty ?? 0;
  String get id => pin.question;
}

/// One paper in a draft: the one for everyone, or a student's own.
class DraftPaper {
  DraftPaper({required this.key, required this.name, required this.number, this.student, required this.entries, this.locked = const {}, this.accepted = false, this.warnings = const []});
  final String key;
  final String name;
  final String number;
  final String? student;
  List<DraftEntry> entries;
  Set<String> locked;
  bool accepted;
  List<String> warnings;
  int get marks => entries.fold(0, (a, e) => a + e.marks);
  List<Pinned> get list => [for (final e in entries) e.pin];
}

/// The published questions of the topics a draft draws from, fetched once.
class Pools {
  Pools(this.s, {this.unreviewed = false});
  final SchoolCtx s;
  final bool unreviewed;
  final _topics = <String, List<Published>>{};
  final _failed = <String>{};

  ContentStore get store => contentStoreFor(s.id);

  /// The published questions of a topic, or null when they are not on this device and cannot be fetched.
  Future<List<Published>?> topic(String id) async {
    if (_failed.contains(id)) return null;
    try {
      return _topics[id] ??= [...(await store.topic(id)).questions, ...?(unreviewed ? await unreviewedOf(s, id) : null)];
    } catch (_) {
      _failed.add(id);
      return null;
    }
  }

  String? topicOfLesson(String? lesson) {
    if (lesson == null || lesson.isEmpty) return null;
    final t = s.db.value('SELECT topic FROM lessons WHERE id = ?', [bytesOf(lesson)]);
    return t == null ? null : hexOf(t);
  }

  /// A question's published entry (marks, difficulty, lesson), looking in [topics] first and then in the topic of its lesson.
  Future<Published?> find(String question, String version, {String? lesson, Iterable<String> topics = const []}) async {
    for (final t in [...topics, ?topicOfLesson(lesson)]) {
      final p = (await topic(t))?.where((x) => x.id == question).firstOrNull;
      if (p != null) return Published(id: p.id, version: version, lesson: p.lesson ?? lesson, kind: p.kind, marks: p.marks, difficulty: p.difficulty, unreviewed: p.unreviewed);
    }
    return null;
  }
}

/// A swap's answer: the question that comes in, or why none can.
class SwapResult {
  const SwapResult.to(Published this.to) : why = null;
  const SwapResult.none(String this.why) : to = null;
  final Published? to;
  final String? why;
}

/// The question to put in place of [removed] on a paper that has [onPaper] (question ids): of the same marks and near the same difficulty,
/// not on the paper, not [refused] for it already, and, when [lesson] narrows the work, of that lesson. One the student did before ([seen]) comes
/// last. Deterministic, so the same swap gives the same question on every device.
SwapResult chooseSwap({required Published removed, required List<Published> pool, required Set<String> onPaper, required Set<String> refused, Set<String> seen = const {}, String? lesson, int salt = 0}) {
  final same = [for (final c in pool) if (c.marks == removed.marks && c.id != removed.id && !onPaper.contains(c.id) && !refused.contains(c.id) && (lesson == null || c.lesson == lesson)) c];
  if (same.isEmpty) return const SwapResult.none('There is no other question with the same marks to put here.');
  final near = [for (final c in same) if ((c.difficulty - removed.difficulty).abs() <= nearDifficulty) c];
  if (near.isEmpty) return const SwapResult.none('There is no other question of the same marks near this difficulty.');
  int hash(String s) => s.codeUnits.fold(salt + 7, (h, c) => (h * 31 + c) & 0x7fffffff);
  near.sort((a, b) {
    final x = (seen.contains(a.id) ? 100 : 0) + (a.difficulty - removed.difficulty).abs() * 10;
    final y = (seen.contains(b.id) ? 100 : 0) + (b.difficulty - removed.difficulty).abs() * 10;
    return x != y ? x.compareTo(y) : hash(a.id).compareTo(hash(b.id));
  });
  return SwapResult.to(near.first);
}

/// One paper's list before a swap. Swaps made with one tap have the same [group] and are undone together.
class _Undo {
  _Undo(this.key, this.list, this.group);
  final String key;
  final List<Pinned> list;
  final int group;
  Map<String, Object?> toJson() => {'key': key, 'list': pinsJsonOf(list), 'group': group};
  factory _Undo.of(Map j) => _Undo('${j['key']}', parsePins('${j['list']}'), (j['group'] as int?) ?? 0);
}

/// The draft of one piece of work: its papers, and what can be done to them. Listen to it to redraw.
class Draft extends ChangeNotifier {
  Draft(this.s, this.work, this.spec, {DraftSettings? settings, this.readOnly = false}) : settings = settings ?? _kept(s, work.id), pools = Pools(s, unreviewed: (settings ?? _kept(s, work.id)).unreviewed);

  final SchoolCtx s;
  Work work;
  final WorkSpec spec;
  final DraftSettings settings;
  final Pools pools;

  /// Only looking: nothing is made or written, a student with no questions yet shows none.
  final bool readOnly;

  /// The papers in the order shown: the one for everyone, or the students by name.
  List<DraftPaper> papers = [];
  bool loading = true;
  Object? error;

  /// Warnings that are about the whole work (few questions in a topic).
  List<String> general = [];

  final _refused = <String, Set<String>>{};
  final _undo = <_Undo>[];
  bool _disposed = false;

  static DraftSettings _kept(SchoolCtx s, String item) {
    final j = s.sync.store.getJson(_key(s.id, item));
    return DraftSettings(gaps: j?['gaps'] != false, unreviewed: j?['unreviewed'] == true);
  }

  static void keep(SchoolCtx s, String item, DraftSettings d) => s.sync.store.putJson(_key(s.id, item), {...?s.sync.store.getJson(_key(s.id, item)), 'gaps': d.gaps, 'unreviewed': d.unreviewed});

  static void forget(SchoolCtx s, String item) => s.sync.store.putJson(_key(s.id, item), {});

  void _save() => s.sync.store.putJson(_key(s.id, work.id), {
    'gaps': settings.gaps,
    'unreviewed': settings.unreviewed,
    'refused': {for (final e in _refused.entries) e.key: e.value.toList()},
    'undo': [for (final u in _undo.where((u) => u.group > _lastGroup - 20)) u.toJson()],
  });

  void _restore() {
    final j = s.sync.store.getJson(_key(s.id, work.id));
    if (j == null) return;
    for (final e in ((j['refused'] as Map?) ?? const {}).entries) {
      _refused['${e.key}'] = {for (final x in (e.value as List)) '$x'};
    }
    _undo
      ..clear()
      ..addAll([for (final u in (j['undo'] as List?) ?? const []) _Undo.of(u as Map)]);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  int get _lastGroup => _undo.isEmpty ? 0 : _undo.last.group;
  bool get canUndo => _undo.isNotEmpty;

  /// The papers the last swap was on: what [undo] changes.
  Set<String> get undoKeys => {for (final u in _undo) if (u.group == _lastGroup) u.key};

  /// A swap is being made: nothing else may change the questions until it is done.
  bool get busy => _busy;
  bool _busy = false;
  Future<T> _alone<T>(T meanwhile, Future<T> Function() f) async {
    if (_busy) return meanwhile;
    _busy = true;
    _changed();
    try {
      return await f();
    } finally {
      _busy = false;
      _changed();
    }
  }

  /// What the school's rows on this device say about a paper, to notice when a colleague (or a refusal) changed it while it is open here.
  String _row(String key) {
    final table = work.homework ? 'homeworks' : 'assessments', item = bytesOf(work.id);
    final w = s.db.first('SELECT list, locked, accepted IS NULL AS draft FROM $table WHERE id = ?', [item]);
    if (same) return '${w?['draft']}|${w?['list']}|${w?['locked']}';
    final p = s.db.first('SELECT list, locked, accepted IS NULL AS draft FROM picks WHERE student = ? AND item = ?', [bytesOf(key), item]);
    return '${w?['draft']}|${p?['draft']}|${p?['list']}|${p?['locked']}';
  }

  final _known = <String, String>{};
  void _know(Iterable<String> keys) => _known.addAll({for (final k in keys) k: _row(k)});

  /// Are these papers still as they are shown? When not (a colleague changed them meanwhile), they are read again and the answer is false:
  /// changing what is no longer there would undo the colleague's work.
  Future<bool> fresh(Iterable<String> keys) async {
    if (keys.every((k) => _known[k] == null || _known[k] == _row(k))) return true;
    await load();
    return false;
  }
  bool get same => work.shared;
  DraftPaper? paper(String key) => papers.where((p) => p.key == key).firstOrNull;

  /// Is every paper accepted?
  bool get accepted => !work.draft && papers.every((p) => p.accepted || same);

  // ---------- loading ----------

  /// Reads the draft from the school's rows on this device, making the lists that are not there yet (a new draft) and keeping them.
  Future<void> load() async {
    loading = true;
    error = null;
    _changed();
    try {
      _restore();
      work = workById(s.db, s.access, work.id) ?? work;
      // While nothing is accepted nobody has a paper yet: a draft is for those who take the subject, so one who stopped does not wait to be accepted.
      final students = classPicks(s.db, work.stream, work.streamName, item: work.id, kept: !work.draft);
      final lists = <String, List<Pinned>>{};
      final locks = <String, Set<String>>{};
      final accepted = <String, bool>{};
      if (same) {
        final row = s.db.first(work.homework ? 'SELECT list, locked FROM homeworks WHERE id = ?' : 'SELECT list, locked FROM assessments WHERE id = ?', [bytesOf(work.id)]);
        final list = row?['list'] as String?;
        if (list != null) lists[everyone] = parsePins(list);
        locks[everyone] = _locks(row?['locked'] as String?);
        accepted[everyone] = !work.draft;
      } else {
        for (final r in s.db.select('SELECT student, list, locked, accepted FROM picks WHERE item = ?', [bytesOf(work.id)])) {
          final id = hexOf(r['student']);
          lists[id] = parsePins('${r['list']}');
          locks[id] = _locks(r['locked'] as String?);
          accepted[id] = r['accepted'] != null;
        }
      }
      final lacking = [for (final k in same ? [everyone] : [for (final p in students) p.student]) if (lists[k] == null) k];
      if (lacking.isNotEmpty && !readOnly) await _compose(lacking, students, lists);
      final out = <DraftPaper>[];
      final who = same ? [Pick(everyone, 'Everyone', '', work.streamName)] : students;
      for (final p in who) {
        final entries = await _entries(lists[p.student] ?? const []);
        out.add(DraftPaper(key: p.student, name: p.name, number: p.number, student: same ? null : p.student, entries: entries, locked: locks[p.student] ?? {}, accepted: accepted[p.student] ?? false));
      }
      papers = out;
      _known.clear();
      _know([for (final p in out) p.key]);
      await _warn();
    } catch (e) {
      error = e;
    }
    loading = false;
    _changed();
  }

  Set<String> _locks(String? json) {
    if (json == null || json.isEmpty) return {};
    try {
      return {for (final x in jsonDecode(json) as List) '$x'};
    } catch (_) {
      return {};
    }
  }

  /// The first choice of questions for the students (or for everyone), made from the published questions and written to the school.
  Future<void> _compose(List<String> keys, List<Pick> students, Map<String, List<Pinned>> lists) async {
    final incomplete = <String>{};
    // Everyone's paper is made for nobody in particular: no mastery, no questions done before.
    final who = same ? [Pick('', 'Everyone', '', work.streamName)] : [for (final p in students) if (keys.contains(p.student)) p];
    final made = await composePapers(
      db: s.db,
      store: contentStoreFor(s.id),
      item: work.id,
      subject: spec.subject,
      topics: spec.topics,
      lesson: spec.lesson,
      students: who,
      marks: work.marks,
      gaps: settings.gaps && !same,
      unreviewed: settings.unreviewed ? (t) => unreviewedOf(s, t) : null,
      incomplete: incomplete,
    );
    for (final p in made) {
      lists[same ? everyone : p.student] = [for (final q in p.questions) (question: q.id, version: q.version, lesson: q.lesson)];
    }
    _write([for (final k in same ? [everyone] : [for (final p in made) p.student]) if ((lists[k] ?? const []).isNotEmpty) k], lists);
  }

  Future<List<DraftEntry>> _entries(List<Pinned> list) async {
    final out = <DraftEntry>[];
    for (final p in list) {
      Question? q;
      var missing = false;
      try {
        q = await contentStoreFor(s.id).question(p.question, p.version);
      } catch (_) {
        missing = true;
      }
      final meta = await pools.find(p.question, p.version, lesson: p.lesson, topics: spec.topics);
      out.add(DraftEntry(p, meta: meta, q: q, missing: missing, unreviewed: meta?.unreviewed ?? false));
    }
    return out;
  }

  // ---------- warnings ----------

  Set<String> _seen(String student) => {for (final r in s.db.select('SELECT DISTINCT question FROM answers WHERE student = ?', [bytesOf(student)])) hexOf(r['question'])};

  Future<void> _warn() async {
    general = [];
    var thin = false;
    for (final t in spec.topics) {
      final pool = await pools.topic(t);
      final name = (s.db.value('SELECT name FROM topics WHERE id = ?', [bytesOf(t)]) as String?) ?? 'the topic';
      if (pool == null) {
        general.add('The questions of $name are not on this device yet.');
      } else if (pool.length < 3) {
        thin = true;
        general.add('Few questions in $name: only ${pool.length} published.');
      }
    }
    final students = same ? classPicks(s.db, work.stream, work.streamName, item: work.id, kept: false) : const <Pick>[];
    for (final p in papers) {
      final w = <String>[];
      final m = p.marks;
      if (m < work.marks) w.add('Short of the marks: $m of ${work.marks}');
      if (p.entries.any((e) => e.missing)) w.add('Some questions are not on this device yet');
      if (same) {
        final did = [for (final st in students) if (_seen(st.student).intersection({for (final e in p.entries) e.id}).isNotEmpty) st.name];
        if (did.isNotEmpty) w.add('${did.length == 1 ? did.first : '${did.first} and ${did.length - 1} more'} did ${did.length == 1 ? 'one of these' : 'some of these'} before');
      } else {
        final n = _seen(p.student!).intersection({for (final e in p.entries) e.id}).length;
        if (n > 0) w.add('Repeats ${n == 1 ? 'a question' : '$n questions'} they did before');
      }
      if (thin && m < work.marks && !w.any((x) => x.startsWith('Few'))) w.add('Few questions in the topic');
      p.warnings = w;
    }
  }

  // ---------- writing ----------

  String _json(List<Pinned> l) => pinsJsonOf(l);

  /// Writes these papers' lists (and their locks) to the school, locally first.
  void _write(Iterable<String> keys, [Map<String, List<Pinned>>? lists]) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = bytesOf(work.id);
    final picks = <ResultsRepin_PicksItem>[];
    for (final k in keys) {
      final list = lists?[k] ?? paper(k)?.list ?? const [];
      final lock = paper(k)?.locked ?? <String>{};
      final locked = lock.isEmpty ? null : jsonEncode(lock.toList());
      final json = _json(list);
      if (same) {
        final table = work.homework ? 'homeworks' : 'assessments';
        s.sync.act(
          'results',
          'list',
          ResultsList(item: item, list: json, locked: locked),
          what: 'Changed the questions of ${work.title}',
          local: (l) => l.put(table, {'id': item, 'list': json, 'locked': locked, 'pages': null, 'updated': now}),
        );
        _know([k]);
      } else {
        picks.add(ResultsRepin_PicksItem(student: bytesOf(k), list: json, locked: locked));
      }
    }
    if (picks.isEmpty) return;
    s.sync.act(
      'results',
      'repin',
      ResultsRepin(item: item, picks: picks),
      what: 'Changed the questions of ${work.title}',
      local: (l) {
        for (final p in picks) {
          final before = s.db.first('SELECT created FROM picks WHERE student = ? AND item = ?', [p.student, item]);
          l.put('picks', {'student': p.student, 'item': item, 'list': p.list, 'locked': p.hasLocked() ? p.locked : null, 'created': before?['created'] ?? now, 'updated': now});
        }
      },
    );
    _know(keys);
  }

  // ---------- swapping ----------

  /// The topics a question may be swapped within: the one its lesson is in, else the work's.
  Iterable<String> _topicsOf(DraftEntry e) => [?pools.topicOfLesson(e.pin.lesson ?? e.meta?.lesson), ...spec.topics];

  /// Swaps the question at [index] of paper [key]. Returns what to say when there is nothing to swap it for, else null.
  Future<String?> swap(String key, int index) => _alone(null, () async {
    final p = paper(key);
    if (p == null || index < 0 || index >= p.entries.length) return null;
    if (p.locked.contains(p.entries[index].id)) return 'This question is kept. Unlock it to swap it.';
    final before = p.list;
    final why = await _swapAt(p, index);
    if (why == null) await _keepSwaps({p.key: before});
    return why;
  });

  Future<SwapResult> _chooseFor(DraftPaper p, DraftEntry out) async {
    final removed = out.meta;
    if (removed == null) return const SwapResult.none('This question is not on this device, so there is nothing to compare it with. Connect to the internet once and open this again.');
    String? why;
    for (final t in _topicsOf(out).toSet()) {
      final pool = await pools.topic(t);
      if (pool == null) {
        why = 'The questions of this topic are not on this device yet.';
        continue;
      }
      if (!pool.any((x) => x.id == out.id)) continue;
      final r = chooseSwap(
        removed: removed,
        pool: pool,
        onPaper: {for (final e in p.entries) e.id},
        refused: _refused[p.key] ?? const {},
        seen: same ? const {} : _seen(p.student!),
        lesson: spec.lesson != null && spec.topics.contains(t) ? spec.lesson : null,
        salt: p.entries.length,
      );
      if (r.to != null) return r;
      why = r.why;
    }
    return SwapResult.none(why ?? 'There is no other question to put here.');
  }

  /// Puts another question in place of the one at [index], on the paper as it is shown here only. Returns why not, or null.
  Future<String?> _swapAt(DraftPaper p, int index) async {
    final out = p.entries[index];
    final res = await _chooseFor(p, out);
    final to = res.to;
    if (to == null) return res.why;
    Question? q;
    var missing = false;
    try {
      q = await contentStoreFor(s.id).question(to.id, to.version);
    } catch (_) {
      missing = true;
    }
    (_refused[p.key] ??= {}).add(out.id);
    p.entries = [...p.entries]..[index] = DraftEntry((question: to.id, version: to.version, lesson: to.lesson), meta: to, q: q, missing: missing, unreviewed: to.unreviewed);
    return null;
  }

  /// Writes swapped papers to the school in one change, and keeps their lists from [before] as one step to undo.
  Future<void> _keepSwaps(Map<String, List<Pinned>> before) async {
    final group = _lastGroup + 1;
    _undo.addAll([for (final e in before.entries) _Undo(e.key, e.value, group)]);
    _save();
    _write(before.keys);
    await _warn();
  }

  /// Swaps every question that is not kept on these papers: how many went, and how many had nothing to swap with.
  Future<(int, int)> _swapPapers(List<DraftPaper> which) async {
    var did = 0, stuck = 0;
    final before = <String, List<Pinned>>{};
    for (final p in which) {
      final was = p.list;
      for (var i = 0; i < p.entries.length; i++) {
        if (p.locked.contains(p.entries[i].id)) continue;
        if (await _swapAt(p, i) != null) {
          stuck++;
        } else {
          did++;
          before[p.key] = was;
        }
      }
    }
    if (before.isNotEmpty) await _keepSwaps(before);
    return (did, stuck);
  }

  /// Swaps every question of a paper that is not kept. Says what happened.
  Future<String> swapAll(String key) => _alone('', () async {
    final p = paper(key);
    if (p == null) return '';
    final (did, stuck) = await _swapPapers([p]);
    if (did == 0) return stuck == 0 ? 'Every question is kept.' : 'No other questions with the same marks and difficulty to swap in.';
    return stuck == 0 ? 'Swapped ${plural(did, 'question')}.' : 'Swapped $did; ${plural(stuck, 'question')} had nothing to swap with.';
  });

  /// Swaps every question that is not kept on every paper.
  Future<String> swapEverything() => _alone('', () async {
    final (did, stuck) = await _swapPapers([...papers]);
    if (did == 0) return 'Nothing could be swapped.';
    return stuck == 0 ? 'Swapped ${plural(did, 'question')}.' : 'Swapped $did; $stuck had nothing to swap with.';
  });

  /// Undoes the last swap, or the last "swap all" (the questions that went come back, and may be swapped in again).
  Future<bool> undo() => _alone(false, () async {
    final group = _lastGroup;
    final steps = [for (final u in _undo) if (u.group == group && paper(u.key) != null) u];
    if (_undo.isEmpty) return false;
    _undo.removeWhere((u) => u.group == group);
    for (final u in steps) {
      final p = paper(u.key)!;
      final before = {for (final e in p.entries) '${e.pin.question}/${e.pin.version}': e};
      final entries = <DraftEntry>[];
      for (final pin in u.list) {
        entries.add(before['${pin.question}/${pin.version}'] ?? (await _entries([pin])).first);
      }
      // What came back may be swapped out again.
      _refused[p.key]?.removeAll([for (final pin in u.list) pin.question]);
      p.entries = entries;
      p.locked = p.locked.intersection({for (final e in entries) e.id});
    }
    _save();
    if (steps.isEmpty) return false;
    _write([for (final u in steps) u.key]);
    await _warn();
    return true;
  });

  /// Keeps a question (so "swap all" leaves it) or lets it go.
  void toggleLock(String key, int index) {
    final p = paper(key);
    if (p == null || index < 0 || index >= p.entries.length) return;
    final id = p.entries[index].id;
    p.locked = p.locked.contains(id) ? ({...p.locked}..remove(id)) : {...p.locked, id};
    _write([key]);
    _changed();
  }

  // ---------- accepting ----------

  /// Accepts these papers' questions (all of them when none are named: the school then takes the whole class as it is, so a student who joined
  /// meanwhile and has no questions yet is told, not left out). The school makes the work Ready once every paper is accepted.
  void accept({Set<String>? only}) {
    if (_busy) return;
    final item = bytesOf(work.id);
    final now = DateTime.now().millisecondsSinceEpoch;
    final students = only ?? (same ? <String>{} : {for (final p in papers) p.key});
    final keys = same ? [everyone] : students.toList();
    final w = work;
    s.sync.act(
      'results',
      'accept',
      ResultsAccept(item: item, students: [for (final k in same || only == null ? const <String>[] : keys) bytesOf(k)]),
      what: same || only == null ? 'Accepted the questions of ${w.title}' : 'Accepted the questions of ${plural(keys.length, 'paper')} of ${w.title}',
      local: (l) {
        final table = w.homework ? 'homeworks' : 'assessments';
        if (same) {
          l.put(table, {'id': item, 'accepted': now, 'updated': now});
          for (final p in classPicks(s.db, w.stream, w.streamName, item: w.id, kept: false)) {
            final list = s.db.first('SELECT list FROM $table WHERE id = ?', [item])?['list'];
            if (list != null) l.put('picks', {'student': bytesOf(p.student), 'item': item, 'list': list, 'created': now, 'accepted': now, 'updated': now});
          }
        } else {
          for (final k in keys) {
            l.put('picks', {'student': bytesOf(k), 'item': item, 'accepted': now, 'updated': now});
          }
          final every = classPicks(s.db, w.stream, w.streamName, item: w.id, kept: false).every((p) => keys.contains(p.student) || s.db.first('SELECT accepted FROM picks WHERE student = ? AND item = ?', [bytesOf(p.student), item])?['accepted'] != null);
          if (every) l.put(table, {'id': item, 'accepted': now, 'updated': now});
        }
      },
    );
    for (final p in papers) {
      if (same || keys.contains(p.key)) p.accepted = true;
    }
    _know([for (final p in papers) p.key]);
    _changed();
  }

  // ---------- reporting a mistake ----------

  /// Sends a mistake in a question to System (the school's comments route). Returns an error in words, or null.
  String? report(DraftEntry e, {required int reason, required String body}) {
    if (e.pin.lesson == null && e.meta?.lesson == null) return 'This question cannot be reported from here.';
    final lesson = e.pin.lesson ?? e.meta!.lesson!;
    s.sync.act(
      'comments',
      'send',
      CommentsSend(id: newId(), kind: Int64(1), lesson: bytesOf(lesson), item: bytesOf(e.pin.question), version: bytesOf(e.pin.version), reason: Int64(reason), body: body),
      what: 'Reported a mistake in a question',
    );
    return null;
  }
}

/// The list as the school keeps it: [[question, version, lesson?], ...].
String pinsJsonOf(List<Pinned> l) => jsonEncode([for (final q in l) [q.question, q.version, q.lesson]]);

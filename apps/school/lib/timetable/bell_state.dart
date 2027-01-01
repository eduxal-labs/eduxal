// The first step of making a timetable, without its widgets: the grades one after the other, each with a
// week (and classes that have times of their own), what is changed and not yet saved, and saving it.
//
// A grade whose classes already have bell times opens as they are. A grade with none opens as a copy of
// the grade before it (the first one of all: of the first grade that has some, or an empty week).
// Save (or Save and continue) keeps what was changed; nothing is kept by leaving: leaving with changes asks. Every change is a step of Undo. The app
// going to the background keeps the changes as a draft on the device (never as saved times), and they are there when the step opens again.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../session.dart';

import '../data/days.dart';
import '../data/ids.dart';
import '../ui/scope.dart';
import 'bell_plan.dart';
import 'bell_store.dart';

class BellGrade {
  BellGrade(this.id, this.name, this.classes);
  final String id;
  final String name;

  /// Open classes in school order: (id, name).
  final List<({String id, String name})> classes;
}

/// What the screen shows for a grade: the grade's week, the classes that have times of their own, and
/// whether the person changed anything (a copy that was only looked at is not saved when leaving).
class BellView {
  BellView(this.week, this.own, {this.touched = false, this.copiedFrom});
  final BWeek week;
  final Map<String, BWeek> own;
  final bool touched;

  /// The grade this one was copied from, while it has no times of its own.
  final String? copiedFrom;
  BellView with_({BWeek? week, Map<String, BWeek>? own, bool? touched}) => BellView(week ?? this.week, own ?? this.own, touched: touched ?? this.touched, copiedFrom: copiedFrom);
}

class BellController extends ChangeNotifier {
  BellController(this.s);
  final SchoolCtx s;

  BTables t = BTables();
  int teaching = 31;
  List<BellGrade> grades = [];

  /// What was changed and not saved yet, by grade.
  final drafts = <String, BellView>{};

  /// The steps of Undo and Redo: what [drafts] was before each change.
  final _undo = <Map<String, BellView>>[];
  final _redo = <Map<String, BellView>>[];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  void _snap() {
    _undo.add(Map.of(drafts));
    if (_undo.length > 200) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(Map.of(drafts));
    drafts
      ..clear()
      ..addAll(_undo.removeLast());
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(Map.of(drafts));
    drafts
      ..clear()
      ..addAll(_redo.removeLast());
    notifyListeners();
  }

  /// Drops every unsaved change.
  void discard() {
    drafts.clear();
    _undo.clear();
    _redo.clear();
    _forget();
    notifyListeners();
  }

  // ---------- the draft kept on the device ----------

  String get _key => 'bells:draft:${s.id}';

  static Map<String, Object?> _week(BWeek w) => {
    'd': [
      for (final d in w.days)
        {
          's': d.start,
          'l': [
            for (final x in d.slots) [x.kind, x.minutes, x.name, x.gap],
          ],
        },
    ],
  };

  static BWeek _unweek(Object? j) => BWeek([
    for (final d in (j as Map)['d'] as List)
      BDay(
        (d as Map)['s'] as int,
        [
          for (final x in d['l'] as List) BSlot((x as List)[0] as int, x[1] as int, name: x[2] as String?, gap: x[3] as int),
        ],
      ),
  ]);

  /// Keeps what was changed and not saved as a draft on this device (the app is going to the background). Never as saved times.
  void keepDraft() {
    final touched = {for (final e in drafts.entries) if (e.value.touched) e.key: e.value};
    if (touched.isEmpty) return _forget();
    try {
      session.user.put(
        _key,
        jsonEncode({
          for (final e in touched.entries) e.key: {'w': _week(e.value.week), 'o': {for (final o in e.value.own.entries) o.key: _week(o.value)}},
        }),
      );
    } catch (_) {}
  }

  void _forget() {
    try {
      session.user.put(_key, null);
    } catch (_) {}
  }

  /// Takes back a draft kept on the device, for the grades that are still there. Returns whether there was one.
  bool restoreDraft() {
    try {
      final raw = session.user.get(_key);
      if (raw == null) return false;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      var any = false;
      for (final e in m.entries) {
        if (!grades.any((g) => g.id == e.key) || drafts.containsKey(e.key)) continue;
        final v = e.value as Map;
        drafts[e.key] = BellView(_unweek(v['w']), {for (final o in (v['o'] as Map).entries) o.key as String: _unweek(o.value)}, touched: true);
        any = true;
      }
      return any;
    } catch (_) {
      _forget();
      return false;
    }
  }

  /// The grade shown, the class chosen (null: all classes), the weekday tab.
  int at = 0;
  String? klass;
  int weekday = 1;

  bool get can => bellCan(s);

  /// Reads the school's tables again (they changed here or on another device).
  void load() {
    _set(readBells(s.db), readDays(s.db));
    notifyListeners();
  }

  /// The page read the tables again (it is building): no one is told, the widgets below build from this state.
  void sync(BTables tables, int days) => _set(tables, days);

  void _set(BTables tables, int days) {
    t = tables;
    teaching = days & 127 == 0 ? 31 : days & 127;
    final byGrade = <String, List<BStream>>{};
    final order = <String>[];
    final names = <String, String>{};
    for (final c in t.streams.values) {
      if (c.closed) continue;
      final g = c.grade ?? '';
      if (!byGrade.containsKey(g)) order.add(g);
      byGrade.putIfAbsent(g, () => []).add(c);
      names[g] = c.gradeName.isEmpty ? 'Classes' : c.gradeName;
    }
    grades = [for (final g in order) BellGrade(g, names[g]!, [for (final c in byGrade[g]!) (id: c.id, name: c.name)])];
    drafts.removeWhere((id, _) => !byGrade.containsKey(id));
    if (at >= grades.length) at = grades.isEmpty ? 0 : grades.length - 1;
    if (klass != null && (grades.isEmpty || !grades[at].classes.any((c) => c.id == klass))) klass = null;
    if (weekday < 1 || weekday > 7 || teaching & (1 << (weekday - 1)) == 0) weekday = _firstDay;
  }

  int get _firstDay {
    for (var d = 1; d <= 7; d++) {
      if (teaching & (1 << (d - 1)) != 0) return d;
    }
    return 1;
  }

  List<int> get days => [
    for (var d = 1; d <= 7; d++)
      if (teaching & (1 << (d - 1)) != 0) d,
  ];

  BellGrade? get grade => grades.isEmpty ? null : grades[at];

  // ---------- what is stored ----------

  /// The week of a class as stored, null when it has none with lessons.
  BWeek? storedWeek(String classId) {
    final w = t.weekOf(t.streams[classId]?.schedule);
    return w == null || w.lessons == 0 ? null : w;
  }

  /// The week most of the grade's classes have (the first of them on a tie), null when none has times.
  BWeek? _gradeStored(BellGrade g) {
    final counts = <BWeek, int>{};
    for (final c in g.classes) {
      final w = storedWeek(c.id);
      if (w != null) counts[w] = (counts[w] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    BWeek? best;
    for (final e in counts.entries) {
      if (best == null || e.value > counts[best]!) best = e.key;
    }
    return best;
  }

  bool isSet(int i) => _gradeStored(grades[i]) != null;

  /// What grade [i] shows now.
  BellView view([int? i]) {
    final gi = i ?? at;
    final g = grades[gi];
    final d = drafts[g.id];
    if (d != null) return d;
    final stored = _gradeStored(g);
    if (stored != null) {
      return BellView(stored, {
        for (final c in g.classes)
          if (storedWeek(c.id) != null && storedWeek(c.id) != stored) c.id: storedWeek(c.id)!,
      });
    }
    // no times yet: a copy of the grade before it, or of the first grade that has some
    if (gi > 0) return BellView(view(gi - 1).week, {}, copiedFrom: grades[gi - 1].name);
    for (var k = 1; k < grades.length; k++) {
      final w = _gradeStored(grades[k]);
      if (w != null) return BellView(w, {}, copiedFrom: grades[k].name);
    }
    return BellView(BWeek.same(BDay.empty), {});
  }

  /// The week on the screen: all classes of the grade, or the chosen class.
  BWeek get shown {
    final v = view();
    final k = klass;
    return k == null ? v.week : (v.own[k] ?? v.week);
  }

  BDay get dayShown => shown.on(weekday);

  /// The chosen class has times of its own.
  bool get ownTimes => klass != null && view().own.containsKey(klass);

  bool get changed => drafts.values.any((v) => v.touched);

  /// Whether what grade [i] shows differs from what is stored for its classes.
  bool differs(int i) {
    final v = view(i);
    for (final c in grades[i].classes) {
      final want = v.own[c.id] ?? v.week;
      if (t.weekOf(t.streams[c.id]!.schedule) != want) return true;
    }
    return false;
  }

  // ---------- editing ----------

  void _write(BWeek Function(BWeek) f) {
    if (!can || grade == null) return;
    final v = view();
    final k = klass;
    final BellView next;
    if (k == null) {
      next = v.with_(week: f(v.week), touched: true);
    } else {
      final w = f(v.own[k] ?? v.week);
      final own = {...v.own};
      if (w == v.week) {
        own.remove(k);
      } else {
        own[k] = w;
      }
      next = v.with_(own: own, touched: true);
    }
    _snap();
    drafts[grade!.id] = next;
    notifyListeners();
  }

  void editDay(BDay Function(BDay) f) => _write((w) => setDay(w, weekday, f(w.on(weekday)), teaching));

  /// Copies another day's start and slots to the day shown.
  void copyDay(int from) => _write((w) => setDay(w, weekday, w.on(from), teaching));

  /// Puts the chosen class back to its grade's times.
  void resetClass() {
    final k = klass;
    if (k == null || grade == null) return;
    final v = view();
    _snap();
    drafts[grade!.id] = v.with_(own: {...v.own}..remove(k), touched: true);
    notifyListeners();
  }

  void pickDay(int d) {
    weekday = d;
    notifyListeners();
  }

  void pickClass(String? c) {
    klass = c;
    notifyListeners();
  }

  /// The days that differ from the day shown, for Copy: one of each kind of day.
  List<int> copyFrom() {
    final w = shown;
    final out = <int>[];
    for (final d in days) {
      if (d == weekday || w.on(d).lessons == 0 && w.on(d).slots.isEmpty) continue;
      if (w.on(d) == w.on(weekday)) continue;
      if (out.any((o) => w.on(o) == w.on(d))) continue;
      out.add(d);
    }
    return out;
  }

  // ---------- walking ----------

  void jump(int i) {
    if (i < 0 || i >= grades.length) return;
    at = i;
    klass = null;
    notifyListeners();
  }

  bool get firstGrade => at == 0;
  bool get lastGrade => at >= grades.length - 1;

  // ---------- saving ----------

  /// Saves grade [i]. Returns what is wrong in plain words, or null when it is saved (or there was nothing to save).
  String? commit(int i) {
    if (!can || i < 0 || i >= grades.length) return null;
    final g = grades[i];
    final v = view(i);
    final wants = [
      for (final c in g.classes) ClassWant(c.id, v.own[c.id] ?? v.week, v.own.containsKey(c.id) ? c.name : g.name),
    ];
    final BellPlan plan;
    try {
      plan = planBells(t, wants, teaching: teaching, newId: () => hexOf(newId()), may: bellMay(s));
    } on BellProblem catch (e) {
      return e.words;
    }
    drafts.remove(g.id);
    _undo.clear();
    _redo.clear();
    if (drafts.values.every((d) => !d.touched)) _forget();
    if (plan.actions.isNotEmpty) {
      final online = sendBells(s.sync, plan.actions, what: 'Bell times for ${g.name}');
      if (!online) lastOffline = true;
    }
    load();
    return null;
  }

  /// Set when the last save waited for a connection.
  bool lastOffline = false;

  /// Saves the grades that were changed, in school order. What cannot be saved stays as it is, to be put right. Returns the words of the first problem, if any.
  String? saveChanged() {
    String? problem;
    for (var i = 0; i < grades.length; i++) {
      final d = drafts[grades[i].id];
      if (d == null || !d.touched) continue;
      final p = commit(i);
      if (p != null) problem ??= '${grades[i].name}: $p';
    }
    return problem;
  }

  // ---------- words ----------

  /// "Copied from Grade 1. Press Continue if it is the same." and the like.
  String? note(int i) {
    final v = view(i);
    if (!can) return null;
    if (v.touched) return 'Changed, not saved yet. Press Save, or Save and continue.';
    if (v.copiedFrom != null) return 'Copied from ${v.copiedFrom}. Press Save and continue if it is the same.';
    return null;
  }

  /// Who follows whom, for a grade whose times are saved: "Grades 2 to 6 follow these times." or "Follows Grade 1."
  String? follows(int i) {
    final g = grades[i];
    String? sch;
    for (final c in g.classes) {
      sch = t.streams[c.id]!.schedule;
      if (sch != null) break;
    }
    if (sch == null || storedWeek(g.classes.first.id) == null && !isSet(i)) return null;
    final users = t.openUsers(sch);
    final gradesUsing = <String>[];
    for (final u in users) {
      final name = grades.where((x) => x.id == (u.grade ?? '')).map((x) => x.name).firstOrNull;
      if (name != null && !gradesUsing.contains(name)) gradesUsing.add(name);
    }
    if (gradesUsing.length < 2) return null;
    final order = [for (final x in grades) x.name];
    if (gradesUsing.first == g.name) return followWords(gradesUsing.skip(1).toList(), order);
    return 'Follows ${gradesUsing.first}. Change it to give ${g.name} its own times.';
  }
}

// What is changed on a timetable while Edit is on, before it is kept: dragged sizes of the grid and moved lessons. Nothing is kept or sent until Save.
// Every drag of a line and every move is one step; Undo and Redo walk the steps; Cancel drops them all. The moves are laid over the timetable as
// overrides of its slots, so the grid shows them at once and the next move is judged with the unsaved ones before it.

import 'package:flutter/foundation.dart';

import 'tt_arrange.dart';

/// One move of a whole lesson, or a swap of two, exactly as the school's action `slots.move` takes it.
class TtMoveStep {
  const TtMoveStep({
    required this.words,
    required this.what,
    required this.lesson,
    this.onto,
    required this.day,
    required this.stream,
    required this.starts,
    required this.ends,
    required this.slot,
    required this.periods,
    this.otherSlot,
    this.otherDay,
    this.otherPeriods,
  });

  /// What to say of it ("Maths moved to Mon 08:00.").
  final String words;

  /// What the sent action is called in the list of what is waiting.
  final String what;

  /// The first slot of the lesson picked up, of the one it was dropped onto (a swap), and where it was dropped: day, class, time.
  final String lesson;
  final String? onto;
  final int day;
  final String stream;
  final int starts, ends;

  /// What the action names: the slot and, for each slot of the lesson, the period it goes to on [day].
  final String slot;
  final Map<String, String> periods;

  /// For a swap, the other lesson: its slot, the day and the periods it goes to.
  final String? otherSlot;
  final int? otherDay;
  final Map<String, String>? otherPeriods;

  bool get isSwap => otherSlot != null;

  /// Where each slot stands after this step: slot -> (day, period).
  Map<String, ({int day, String period})> get after => {
    for (final e in periods.entries) e.key: (day: day, period: e.value),
    if (otherPeriods != null)
      for (final e in otherPeriods!.entries) e.key: (day: otherDay!, period: e.value),
  };
}

/// One step of Undo: a drag of a line (the sizes before and after) or a move.
class TtStep {
  const TtStep.size(this.view, {required TtArrange this.before, required TtArrange this.to}) : move = null, words = 'Sizes changed.';
  const TtStep.move(TtMoveStep this.move) : words = '', view = null, before = null, to = null;
  final String words;

  /// For a drag of a line: the view it is in, and the sizes before and after.
  final String? view;
  final TtArrange? before, to;
  final TtMoveStep? move;
  bool get isMove => move != null;
  String get say => move?.words ?? words;
}

class TtEdit extends ChangeNotifier {
  TtEdit();

  final _steps = <TtStep>[];
  int _at = 0;

  bool get canUndo => _at > 0;
  bool get canRedo => _at < _steps.length;

  /// Something is changed and not kept.
  bool get dirty => _at > 0;

  List<TtStep> get done => _steps.sublist(0, _at);

  void add(TtStep s) {
    _steps.removeRange(_at, _steps.length);
    _steps.add(s);
    _at = _steps.length;
    notifyListeners();
  }

  String? undo() {
    if (!canUndo) return null;
    final s = _steps[--_at];
    notifyListeners();
    return s.say;
  }

  String? redo() {
    if (!canRedo) return null;
    final s = _steps[_at++];
    notifyListeners();
    return s.say;
  }

  /// Drops everything, back to how it was.
  void clear() {
    _steps.clear();
    _at = 0;
    notifyListeners();
  }

  /// Keeps only these moves as the changes still to decide on (after a Save that could not take them all).
  void keepOnly(List<TtMoveStep> moves) {
    _steps
      ..clear()
      ..addAll(moves.map(TtStep.move));
    _at = _steps.length;
    notifyListeners();
  }

  /// The sizes of a view now, or null when nothing was dragged in it.
  TtArrange? sizes(String view) {
    for (var i = _at - 1; i >= 0; i--) {
      if (_steps[i].view == view) return _steps[i].to;
    }
    return null;
  }

  /// The views whose sizes were dragged, with their sizes now.
  Map<String, TtArrange> get allSizes => {
    for (final s in done)
      if (s.view != null) s.view!: sizes(s.view!)!,
  };

  bool get sizesChanged => done.any((s) => s.view != null);

  /// The moves now, in the order made.
  List<TtMoveStep> get moves => [for (final s in done) if (s.move != null) s.move!];

  /// Where each moved slot stands now: slot -> (day, period). The last move of a slot wins.
  Map<String, ({int day, String period})> get overrides {
    final o = <String, ({int day, String period})>{};
    for (final m in moves) {
      o.addAll(m.after);
    }
    return o;
  }

  /// What has changed, in a few words.
  String get summary {
    final n = moves.length;
    return [
      if (sizesChanged) 'Sizes changed',
      if (n > 0) n == 1 ? '1 lesson moved' : '$n moves',
    ].join(' · ');
  }
}

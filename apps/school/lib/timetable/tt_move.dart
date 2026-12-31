// Moving a lesson on the grid (Edit on, for those who may change the timetable): to a free time, or onto another lesson of the same class to swap
// them. Every place that would clash is refused with the reason in words: the class or a teacher already has a lesson then (a joint lesson counts all
// its classes and teachers), the room is taken, the time is a break or not in the class's bell times, a double would run over a break, or a rule of
// the school forbids it. A move is sent with the school's own action (slots.move), once for a lesson: a joint lesson moves as a whole, and a swap changes
// both in one go. The last moves can be undone. Only a draft can be changed (the school refuses anything else), so a published timetable has no moving.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';

import '../data/access.dart' show Scope;
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'limits.dart';
import 'solver.dart' show TtLimit;
import 'tt_data.dart';
import 'tt_grid.dart' show TtMover;
import 'tt_views.dart' show dayLabel, shortName;

class _Undo {
  const _Undo(this.words, this.back);
  final String words;
  final void Function() back;
}

final _stack = <String, List<_Undo>>{};

class _Spot {
  const _Spot({required this.day, required this.starts, required this.ends, required this.first});
  final int day;
  final int starts, ends;

  /// For each class of the lesson, the first period it takes there.
  final Map<String, TtPeriod> first;
}

class TtMoves implements TtMover {
  TtMoves(this.s, this.book, this.timetable);
  final SchoolCtx s;
  final TtBook book;
  final String timetable;

  List<_Undo> get _undos => _stack[timetable] ??= [];
  bool get canUndo => _undos.isNotEmpty;

  late final Map<String, ({String stream, String subject, String teacher})> _alloc = {
    for (final r in s.db.select('SELECT id, stream, subject, teacher FROM allocations')) hexOf(r['id']): (stream: hexOf(r['stream']), subject: hexOf(r['subject']), teacher: hexOf(r['teacher'])),
  };

  String _title(TtLesson l) => l.isJoint ? (book.jointNames[l.joint] ?? 'a joint lesson') : book.subjectName(l.subjects.first);
  String _time(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  /// Where the lesson would stand if it started at [col] on [day]: for each of its classes the period it starts in, or the reason it cannot.
  (_Spot?, String?) _spot(TtLesson l, int day, TtCol col) {
    if (!book.days.contains(day)) return (null, 'That is not a school day.');
    if (!col.lesson) return (null, 'That time is a ${(col.name ?? 'break').toLowerCase()}, not a lesson.');
    final first = <String, TtPeriod>{};
    var starts = col.starts, ends = col.ends;
    for (final st in l.streams) {
      final ps = book.periodsOf(st, day);
      final at = ps.indexWhere((p) => p.starts == col.starts && p.kind == 0);
      final label = book.streamLabel(st);
      if (at < 0) {
        return (null, ps.isEmpty ? '$label has no bell times on ${dayLabel(day)}.' : '$label has no lesson at ${_time(col.starts)} on ${dayLabel(day)}.');
      }
      var last = ps[at];
      for (var k = 1; k < l.span; k++) {
        if (at + k >= ps.length) return (null, 'A double lesson does not fit there: the day ends.');
        final next = ps[at + k];
        if (next.kind != 0) return (null, 'A double lesson cannot run over the ${next.name.toLowerCase()}.');
        last = next;
      }
      first[st] = ps[at];
      if (first.length == 1) {
        starts = ps[at].starts;
        ends = last.ends;
      } else if (ps[at].starts != starts || last.ends != ends) {
        return (null, 'The classes of this lesson have other bell times there.');
      }
    }
    return (_Spot(day: day, starts: starts, ends: ends, first: first), null);
  }

  bool _weeks(TtLesson a, TtLesson b) => a.week == 0 || b.week == 0 || a.week == b.week;

  /// The reason a lesson cannot stand in [spot], leaving out the lessons that are being moved themselves.
  String? _clash(TtLesson l, _Spot spot, Set<TtLesson> moving, List<(TtLesson, _Spot)> placed) {
    for (final o in book.lessons) {
      if (moving.contains(o) || o.day != spot.day || !_weeks(l, o)) continue;
      if (!(o.starts < spot.ends && spot.starts < o.ends)) continue;
      final shared = [for (final st in l.streams) if (o.streams.contains(st)) st];
      if (shared.isNotEmpty) return '${book.streamLabel(shared.first)} already has ${_title(o)} then.';
      final tt = [for (final t in l.teachers) if (o.teachers.contains(t)) t];
      if (tt.isNotEmpty) return '${shortName(book.teacherName(tt.first))} is teaching ${o.streams.map(book.streamLabel).join(', ')} then.';
      if (l.room != null && l.room == o.room) return 'Room ${l.room} is used then.';
    }
    // the lessons moved together may not land on one another
    for (final (p, at) in placed) {
      if (identical(p, l) || at.day != spot.day || !_weeks(l, p)) continue;
      if (!(at.starts < spot.ends && spot.starts < at.ends)) continue;
      if (l.streams.any(p.streams.contains) || l.teachers.any(p.teachers.contains)) return 'The two lessons would stand on one another.';
    }
    return null;
  }

  /// A rule of the school that holds: no lesson at some times, or only at some times.
  String? _rules(TtLesson l, _Spot spot) {
    final limits = SyncedLimits(s).all().where((x) => x.strong).toList();
    if (limits.isEmpty) return null;
    for (var i = 0; i < l.allocations.length; i++) {
      final a = _alloc[l.allocations[i]];
      if (a == null) continue;
      final ps = book.periodsOf(a.stream, spot.day);
      final at = ps.indexWhere((p) => p.id == spot.first[a.stream]?.id);
      if (at < 0) continue;
      final positions = [for (var k = 0; k < l.span && at + k < ps.length; k++) ps[at + k].position];
      final grade = book.subjectGrades[a.subject];
      final rules = <TtLimit>[
        for (final x in limits)
          if (x.teacher != null ? x.teacher == a.teacher : (x.subject == a.subject && (x.grade == null || x.grade == grade) && (x.stream == null || x.stream == a.stream)))
            x.toTt({l.allocations[i]: (stream: a.stream, grade: grade, subject: a.subject, teacher: a.teacher)}, ''),
      ];
      var anyOnly = false, inOnly = false, banned = false;
      for (final r in rules) {
        for (final pos in positions) {
          if (r.never) {
            if (r.covers(spot.day, pos)) banned = true;
          } else {
            anyOnly = true;
            if (r.covers(spot.day, pos)) inOnly = true;
          }
        }
      }
      if (banned || (anyOnly && !inOnly)) {
        final who = rules.isEmpty ? '' : shortName(book.teacherName(a.teacher));
        return '${who.isEmpty ? book.subjectName(a.subject) : who} is not to have this lesson then, by a rule of the school.';
      }
    }
    return null;
  }

  /// The most lessons a class or a teacher may have in a day, where the school set it (counted as the school counts: every week, and the fuller of two weeks).
  String? _most(TtLesson l, _Spot spot, Set<TtLesson> moving, List<(TtLesson, _Spot)> placed) {
    final caps = s.db.first('SELECT load, lessons FROM settings LIMIT 1');
    final load = caps?['load'] as int?, lessons = caps?['lessons'] as int?;
    if ((load ?? 0) == 0 && (lessons ?? 0) == 0) return null;
    final there = [
      for (final o in book.lessons) if (o.day == spot.day && !moving.contains(o)) o,
      l,
      for (final (p, at) in placed) if (!identical(p, l) && at.day == spot.day) p,
    ];
    int count(bool Function(TtLesson) mine) {
      final d = [0, 0, 0];
      for (final o in there) {
        if (mine(o)) d[o.week.clamp(0, 2)] += o.span;
      }
      return d[0] + (d[1] > d[2] ? d[1] : d[2]);
    }

    if ((lessons ?? 0) > 0) {
      for (final st in l.streams) {
        if (count((o) => o.streams.contains(st)) > lessons!) return '${book.streamLabel(st)} would have more than $lessons lessons on ${dayLabel(spot.day)}.';
      }
    }
    if ((load ?? 0) > 0) {
      for (final t in l.teachers) {
        if (count((o) => o.teachers.contains(t)) > load!) return '${shortName(book.teacherName(t))} would have more than $load lessons on ${dayLabel(spot.day)}.';
      }
    }
    return null;
  }

  /// May this person change this lesson: the school lets them move lessons of every class it is in (school-wide, or of those classes or grades)?
  @override
  bool mayMove(TtLesson l) => l.streams.every((st) {
    final grade = book.streams[st]?.grade;
    return s.access.can('slots', 'move', [(scope: Scope.stream, object: st), if (grade != null && grade.isNotEmpty) (scope: Scope.grade, object: grade)]);
  });

  @override
  String? why(TtLesson l, TtRow row, TtCol col, {TtLesson? onto}) {
    if (book.status != 0) return 'Only a draft can be changed. This timetable is published.';
    if (!mayMove(l) || (onto != null && !mayMove(onto))) return 'You may not change the timetable of this class.';
    final day = row.day;
    final stream = row.stream;
    if (stream == null || !l.streams.contains(stream)) return 'A lesson stays with its own class.';
    if (onto == null) {
      if (day == l.day && col.starts == l.starts) return 'It is there already.';
      final (spot, why) = _spot(l, day, col);
      if (spot == null) return why;
      return _clash(l, spot, {l}, const []) ?? _rules(l, spot) ?? _most(l, spot, {l}, const []);
    }
    // a swap: each takes the other's place, and keeps its own length
    if (l.isJoint || onto.isJoint) return 'A joint lesson moves to a free time. It cannot swap.';
    if (!onto.streams.contains(stream) || !l.streams.contains(stream)) return 'Lessons swap only inside one class.';
    final colOfOnto = TtCol(onto.starts, onto.firstEnds, true, null);
    final colOfL = TtCol(l.starts, l.firstEnds, true, null);
    final (a, wa) = _spot(l, onto.day, colOfOnto);
    if (a == null) return '${_title(l)} cannot go there: $wa';
    final (b, wb) = _spot(onto, l.day, colOfL);
    if (b == null) return '${_title(onto)} cannot go to the other place: $wb';
    final moving = {l, onto};
    final placed = [(l, a), (onto, b)];
    return _clash(l, a, moving, placed) ?? _clash(onto, b, moving, placed) ?? _rules(l, a) ?? _rules(onto, b) ?? _most(l, a, moving, placed) ?? _most(onto, b, moving, placed);
  }

  /// Sends one move of a whole lesson (a joint lesson moves with all its classes from any one of its slots) and writes the same on the device at once.
  /// [other]: the two lessons change places in one go, as the school does it (one after the other would clash).
  void _send(TtLesson x, int day, Map<String, String> periods, String what, {TtLesson? other, int? otherDay, Map<String, String>? otherPeriods}) {
    final id = x.slots.firstWhere(periods.containsKey);
    s.sync.act(
      'slots',
      'move',
      SlotsMove(id: bytesOf(id), day: Int64(day), period: bytesOf(periods[id]!), other: other == null ? null : bytesOf(other.slots.first)),
      what: what,
      local: (w) {
        for (final e in periods.entries) {
          w.put('slots', {'id': bytesOf(e.key), 'day': day, 'period': bytesOf(e.value)});
        }
        for (final e in (otherPeriods ?? const <String, String>{}).entries) {
          w.put('slots', {'id': bytesOf(e.key), 'day': otherDay, 'period': bytesOf(e.value)});
        }
      },
    );
  }

  /// For each slot of a lesson, the period it takes in [spot].
  Map<String, String> _periodsAt(TtLesson x, _Spot spot) => {
    for (var i = 0; i < x.slots.length; i++)
      if (spot.first[_alloc[x.allocations[i]]?.stream] case final p?) x.slots[i]: p.id,
  };

  /// For each slot of a lesson, the period it has now.
  Map<String, String> _periodsNow(TtLesson x) => {
    for (final id in x.slots)
      if (s.db.first('SELECT period FROM slots WHERE id = ?', [bytesOf(id)]) case final r?) id: hexOf(r['period']),
  };

  @override
  Future<String?> move(TtLesson l, TtRow row, TtCol col, {TtLesson? onto}) async {
    if (why(l, row, col, onto: onto) != null) return null;
    final dayL = l.day, was = _periodsNow(l);
    final String words;
    final void Function() back;
    if (onto == null) {
      final to = _periodsAt(l, _spot(l, row.day, col).$1!);
      if (to.isEmpty || was.isEmpty) return null;
      words = '${_title(l)} moved to ${dayLabel(row.day)} ${_time(col.starts)}.';
      _send(l, row.day, to, 'Move ${_title(l)} to ${dayLabel(row.day)} ${_time(col.starts)}');
      back = () => _send(l, dayL, was, 'Undo: put a lesson back');
    } else {
      final dayO = onto.day, wasO = _periodsNow(onto);
      if (was.isEmpty || wasO.isEmpty) return null;
      // both are lessons of one class, so each takes exactly the period the other has
      final a = l.slots.first, b = onto.slots.first;
      final toL = {a: wasO[b]!}, toO = {b: was[a]!};
      words = '${_title(l)} and ${_title(onto)} swapped places.';
      _send(l, dayO, toL, 'Swap ${_title(l)} and ${_title(onto)}', other: onto, otherDay: dayL, otherPeriods: toO);
      back = () => _send(l, dayL, {a: was[a]!}, 'Undo: put two lessons back', other: onto, otherDay: dayO, otherPeriods: {b: wasO[b]!});
    }
    _undos.add(_Undo(words, back));
    toast(words, action: 'Undo', onAction: undo);
    return null;
  }

  /// Puts the last move back.
  void undo() {
    if (_undos.isEmpty) return;
    final u = _undos.removeLast();
    u.back();
    done('Put back: ${u.words}');
  }
}

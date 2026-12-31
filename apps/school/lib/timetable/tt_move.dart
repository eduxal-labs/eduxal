// Moving a lesson on the grid (Edit on, for those who may change the timetable): to a free time, or onto another lesson of the same class to swap
// them. Every place that would clash is refused with the reason in words: the class or a teacher already has a lesson then (a joint lesson counts all
// its classes and teachers), the room is taken, the time is a break or not in the class's bell times, a double would run over a break, or a rule of
// the school forbids it. A move is sent with the school's own action (slots.move), one for each slot of the lesson, so a joint lesson moves as a whole;
// the last moves can be undone. A published timetable asks first, once, because teachers and guardians see the change at once.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart' show BuildContext;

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

  /// For each slot: its id, and the day and period it came from.
  final List<(String, int, String)> back;
}

/// What is asked once for a published timetable, kept while its page is open.
final _published = <String>{};
final _stack = <String, List<_Undo>>{};

class _Spot {
  const _Spot({required this.day, required this.starts, required this.ends, required this.first});
  final int day;
  final int starts, ends;

  /// For each class of the lesson, the first period it takes there.
  final Map<String, TtPeriod> first;
}

class TtMoves implements TtMover {
  TtMoves(this.s, this.book, this.timetable, {required this.published, this.context});
  final SchoolCtx s;
  final TtBook book;
  final String timetable;
  final bool published;

  /// Where the question about a published timetable is asked.
  final BuildContext? context;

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

  /// May this person change this lesson: the school lets them move lessons of every class it is in (school-wide, or of those classes or grades)?
  @override
  bool mayMove(TtLesson l) => l.streams.every((st) {
    final grade = book.streams[st]?.grade;
    return s.access.can('slots', 'move', [(scope: Scope.stream, object: st), if (grade != null && grade.isNotEmpty) (scope: Scope.grade, object: grade)]);
  });

  @override
  String? why(TtLesson l, TtRow row, TtCol col, {TtLesson? onto}) {
    if (!mayMove(l) || (onto != null && !mayMove(onto))) return 'You may not change the timetable of this class.';
    final day = row.day;
    final stream = row.stream;
    if (stream == null || !l.streams.contains(stream)) return 'A lesson stays with its own class.';
    if (onto == null) {
      if (day == l.day && col.starts == l.starts) return 'It is there already.';
      final (spot, why) = _spot(l, day, col);
      if (spot == null) return why;
      return _clash(l, spot, {l}, const []) ?? _rules(l, spot);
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
    return _clash(l, a, moving, placed) ?? _clash(onto, b, moving, placed) ?? _rules(l, a) ?? _rules(onto, b);
  }

  @override
  Future<String?> move(TtLesson l, TtRow row, TtCol col, {TtLesson? onto}) async {
    if (why(l, row, col, onto: onto) != null) return null;
    final ctx = context;
    if (published && !_published.contains(timetable) && ctx != null && ctx.mounted) {
      final ok = await confirm(ctx, title: 'Change the published timetable?', body: 'Teachers and guardians see the change at once, on every device.', yes: 'Change it');
      if (!ok) return null;
      _published.add(timetable);
    }
    final back = <(String, int, String)>[];
    void put(TtLesson x, int day, TtCol c) {
      final (spot, _) = _spot(x, day, c);
      for (var i = 0; i < x.slots.length; i++) {
        final a = _alloc[x.allocations[i]];
        final p = a == null ? null : spot!.first[a.stream];
        if (p == null) continue;
        final old = s.db.first('SELECT day, period FROM slots WHERE id = ?', [bytesOf(x.slots[i])]);
        if (old == null) continue;
        back.add((x.slots[i], (old['day'] as int?) ?? x.day, hexOf(old['period'])));
        s.sync.act(
          'slots',
          'move',
          SlotsMove(id: bytesOf(x.slots[i]), day: Int64(day), period: bytesOf(p.id)),
          what: 'Move ${_title(x)} to ${dayLabel(day)} ${_time(spot!.starts)}',
          local: (w) => w.put('slots', {'id': bytesOf(x.slots[i]), 'day': day, 'period': bytesOf(p.id)}),
        );
      }
    }

    final words = onto == null ? '${_title(l)} moved to ${dayLabel(row.day)} ${_time(col.starts)}.' : '${_title(l)} and ${_title(onto)} swapped places.';
    if (onto == null) {
      put(l, row.day, col);
    } else {
      final dayL = l.day, startL = l.starts, firstEndsL = l.firstEnds;
      put(l, onto.day, TtCol(onto.starts, onto.firstEnds, true, null));
      put(onto, dayL, TtCol(startL, firstEndsL, true, null));
    }
    _undos.add(_Undo(words, back));
    toast(words, action: 'Undo', onAction: undo);
    return null;
  }

  /// Puts the last move back (every slot where it was).
  void undo() {
    if (_undos.isEmpty) return;
    final u = _undos.removeLast();
    for (final (id, day, period) in u.back.reversed) {
      s.sync.act(
        'slots',
        'move',
        SlotsMove(id: bytesOf(id), day: Int64(day), period: bytesOf(period)),
        what: 'Undo: put a lesson back',
        local: (w) => w.put('slots', {'id': bytesOf(id), 'day': day, 'period': bytesOf(period)}),
      );
    }
    done('Put back: ${u.words}');
  }
}

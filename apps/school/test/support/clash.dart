// The school's referee for a timetable (services/school/src/actions/classes.ts referee), for tests: a lesson sits in lesson
// periods that follow each other (next positions), takes the time from its first start to its last end, and a teacher or a class
// is never in two overlapping lessons (by clock time, so different bell times are compared fairly).
import 'package:eduxal_school/timetable/solver.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fails when [r] puts a teacher or a class in two places at once, or a lesson where it cannot be.
void expectNoClash(TtInput input, TtResult r) {
  final byStream = {for (final s in input.streams) s.id: s};
  final alloc = {for (final a in input.allocations) a.id: a};
  final busy = <String, List<(int, int, String)>>{};
  for (final p in r.placements) {
    final st = byStream[p.stream]!;
    final ps = [...st.on(p.day)]..sort((a, b) => a.position.compareTo(b.position));
    final i = ps.indexWhere((x) => x.id == p.period);
    expect(i, greaterThanOrEqualTo(0), reason: 'the lesson is in a period of the class on day ${p.day}');
    final first = ps[i];
    var last = first;
    for (var k = 0; k < p.span; k++) {
      final q = ps.where((x) => x.position == first.position + k).firstOrNull;
      expect(q, isNotNull, reason: 'a double runs past the end of the day');
      expect(q!.kind, 0, reason: '${q.id} is not a lesson period');
      last = q;
    }
    final a = alloc[p.allocation]!;
    for (final key in ['s${p.stream}|${p.day}', 't${a.teacher}|${p.day}']) {
      final list = busy.putIfAbsent(key, () => []);
      for (final o in list) {
        expect(o.$1 < last.ends && first.starts < o.$2, isFalse, reason: '$key: ${p.allocation} (${first.starts}-${last.ends}) overlaps ${o.$3} (${o.$1}-${o.$2})');
      }
      list.add((first.starts, last.ends, p.allocation));
    }
  }
}

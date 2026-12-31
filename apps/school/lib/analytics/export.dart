// The mark list of a class as a table of text: for the page, for a spreadsheet file and for print. One place makes it, so all three agree.

import 'dataset.dart';
import 'engine.dart';
import 'model.dart';
import 'series.dart';

class MarkTable {
  MarkTable(this.heads, this.rows);
  final List<String> heads;
  final List<List<String>> rows;
}

String _n(num? h) => h == null ? '' : (h / 100).toStringAsFixed(1);

/// The class's mark list: position, student, admission number, each subject (percent), total, mean, grade, points, change.
/// [subjects] are the columns, in order; nothing about subjects not in it is written. With [whole] false only the subject columns are made.
MarkTable markTable(Dataset ds, GradeResult g, ClassResult cr, List<String> subjects, {GradeResult? before, bool whole = true}) {
  final change = before == null ? const <String, int>{} : studentChange(g, before, cls: cr.cls.id);
  final heads = [
    if (whole && g.scale.ranks) 'Position',
    'Student',
    'Admission number',
    for (final s in subjects) '${ds.subject(s)?.name ?? ''} %',
    if (whole) ...['Total', 'Mean %', 'Grade', 'Points', if (before != null) 'Change'],
  ];
  final rows = <List<String>>[];
  for (final s in cr.students) {
    rows.add([
      if (whole && g.scale.ranks) s.rank == null ? '' : '${s.rank}',
      s.student.name,
      '${s.student.number}',
      for (final sub in subjects)
        if (s.lines[sub] case final l?)
          _n(l.score)
        else
          s.misses.where((m) => m.subject == sub).isEmpty ? '' : (s.misses.where((m) => m.subject == sub).every((m) => m.absent) ? 'absent' : 'missing'),
      if (whole) ...[
        s.hasMarks ? _n(s.total) : '',
        _n(s.mean),
        s.band?.label ?? '',
        s.hasMarks ? '${s.points}' : '',
        if (before != null) change[s.student.id] == null ? '' : signed(change[s.student.id], digits: 1),
      ],
    ]);
  }
  return MarkTable(heads, rows);
}

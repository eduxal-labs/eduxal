// The merit list of an exam for a grade or one class: students down, the subjects they take across, then total and grade.
// Nothing here draws anything: the page, the PDF and the spreadsheet file all read the same list, so they agree.
//
// Every sum comes from the engine (engine.dart): a cell is the line the engine worked out for that student and subject.
//  - A subject with one paper is shown in MARKS (out of that paper's marks); a subject with several papers, or in an exam that is worked
//    out from other exams, is shown as a PERCENT (out of 100), as the report cards do.
//  - A total adds the cells of the student's subjects and is shown out of the most those subjects could give.
//  - When every student has the same maximum, the total decides the order and the positions. When students took different subjects, or
//    a mark is missing, totals cannot be set against each other: the mean of the subjects decides, as on the report cards, and the
//    list says so.
//  - Absent is AB, a missing mark is a dash, and neither is ever 0. A subject the student does not take stays empty.
//  - Students with the same score share a position and the next one skips (as the school ranks). A curriculum that does not rank has no positions.
// Values are hundredths (a mark of 72 is 7200; 58.4% is 5840) so that marks and percents add up in whole numbers.

import 'dataset.dart';
import 'engine.dart';
import 'model.dart';

/// What a cell holds.
enum CellState {
  /// A mark.
  mark,

  /// Said to be absent in every paper of the subject.
  absent,

  /// A mark that has not been entered.
  missing,

  /// The student does not take the subject.
  none,
}

/// One subject column.
class MeritCol {
  const MeritCol(this.id, this.code, this.name, this.outOf);
  final String id;

  /// Three or four letters, the same in the list, the PDF and the file.
  final String code;
  final String name;

  /// The marks a cell is out of, or null when the column is a percent.
  final int? outOf;
  bool get percent => outOf == null;

  /// The most a cell of this column gives, in hundredths.
  int get unit => outOf == null ? 10000 : outOf! * 100;
}

class MeritCell {
  const MeritCell(this.state, {this.value, this.percent, this.label, this.partial = false});
  final CellState state;

  /// Hundredths of the column's unit (marks or percent).
  final int? value;

  /// The subject score as a percent in hundredths, whatever the column shows.
  final int? percent;

  /// The grade of the subject.
  final String? label;

  /// One of the subject's papers has no mark yet.
  final bool partial;
  static const empty = MeritCell(CellState.none);
}

class MeritRow {
  MeritRow(this.exam, this.className, this.cells, {this.total, this.possible});
  final StudentExam exam;
  final String className;
  final Map<String, MeritCell> cells;

  /// Hundredths; null when the student has no mark in the subjects shown (or the person may not see totals).
  final int? total;

  /// What the subjects the total is made of could give, in hundredths.
  final int? possible;
  AStudent get student => exam.student;
  int? get mean => exam.mean;
  String? get grade => exam.band?.label;
  bool get hasMarks => total != null;
  bool get hasAbsent => cells.values.any((c) => c.state == CellState.absent);
}

enum MeritBy { total, name, grade, subject }

/// How the list is put in order: by total, by name, by grade group, or by one subject.
class MeritOrder {
  const MeritOrder(this.by, [this.subject]);
  const MeritOrder.total() : this(MeritBy.total);
  const MeritOrder.name() : this(MeritBy.name);
  const MeritOrder.grade() : this(MeritBy.grade);
  const MeritOrder.of(String this.subject) : by = MeritBy.subject;
  final MeritBy by;
  final String? subject;

  @override
  bool operator ==(Object other) => other is MeritOrder && other.by == by && other.subject == subject;
  @override
  int get hashCode => Object.hash(by, subject);
  String get key => subject == null ? by.name : 'subject:$subject';
}

/// A row with its position in one ordering (null: no position).
class MeritLine {
  const MeritLine(this.row, this.position);
  final MeritRow row;
  final int? position;
}

class MeritView {
  const MeritView(this.order, this.lines, this.said, this.all);
  final MeritOrder order;
  final List<MeritLine> lines;

  /// Says how the list is ordered, in a plain sentence.
  final String said;

  /// How many students the list has before a search or a filter.
  final int all;
  bool get filtered => lines.length != all;
}

/// The list of one grade or one class of it.
class MeritList {
  MeritList._(this.ds, this.g, this.cols, this.rows, {required this.whole, required this.ranks, required this.comparable, required this.possible, required this.cls, required this.codes});
  final Dataset ds;
  final GradeResult g;
  final List<MeritCol> cols;

  /// By name.
  final List<MeritRow> rows;

  /// Total, grade and positions are given (the whole class is seen).
  final bool whole;
  final bool ranks;

  /// Every student with marks has the same maximum: their totals can be set against each other.
  final bool comparable;

  /// That maximum (hundredths), when [comparable].
  final int? possible;
  final String? cls;
  final Map<String, String> codes;

  bool get hasPercent => cols.any((c) => c.percent);
  bool get hasMarks => rows.any((r) => r.hasMarks);

  MeritCol? col(String id) {
    for (final c in cols) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The order to start with: by total for a curriculum that ranks, else by name. A teacher who sees only some subjects starts with the name.
  MeritOrder get start => whole && ranks ? const MeritOrder.total() : const MeritOrder.name();

  /// The choices of order, in the words of the page.
  List<(MeritOrder, String)> get orders => [
    if (whole && ranks) (const MeritOrder.total(), 'Total'),
    (const MeritOrder.name(), 'Name'),
    if (whole && !ranks) (const MeritOrder.grade(), 'Grade'),
    for (final c in cols) (MeritOrder.of(c.id), c.name),
  ];

  /// How the total is made, in a plain sentence, or null when the person sees no total.
  String? get totalNote {
    if (!whole) return null;
    final parts = <String>[];
    if (comparable) {
      parts.add('Total is the subjects added up, out of ${_n(possible)}.');
    } else {
      parts.add('Students took different subjects or have marks missing, so each total is shown out of its own maximum and positions follow the mean, as on the report cards.');
    }
    if (hasPercent) parts.add('A subject with more than one paper is shown as a percent out of 100.');
    return parts.join(' ');
  }

  /// The list in [order], narrowed by [query] (name or admission number), [absentOnly] and [band] (an overall grade). Positions are those of
  /// the whole list, so a search never changes who is first.
  MeritView view(MeritOrder order, {String query = '', bool absentOnly = false, String? band}) {
    var o = order;
    if (!orders.any((x) => x.$1 == o)) o = start;
    final positions = <MeritRow, int?>{};
    final ordered = _sorted(o, positions);
    final q = query.trim().toLowerCase();
    final lines = <MeritLine>[
      for (final r in ordered)
        if ((q.isEmpty || r.student.name.toLowerCase().contains(q) || '${r.student.number}'.contains(q)) &&
            (!absentOnly || r.hasAbsent) &&
            (band == null || r.grade == band))
          MeritLine(r, positions[r]),
    ];
    return MeritView(o, lines, _said(o), rows.length);
  }

  /// The overall grades that students have, best first, for the filter.
  List<String> get grades {
    final seen = <String, int>{};
    for (final r in rows) {
      final b = r.exam.band;
      if (b != null && whole) seen[b.label] = b.min;
    }
    return seen.keys.toList()..sort((a, b) => seen[b]!.compareTo(seen[a]!));
  }

  String _said(MeritOrder o) {
    switch (o.by) {
      case MeritBy.total:
        return comparable
            ? 'Ordered by total. Students with the same total share a position.'
            : 'Ordered by mean, because totals are out of different maximums. Students with the same mean share a position.';
      case MeritBy.name:
        return 'Ordered by name.${ranks ? '' : ' This curriculum does not rank students.'}';
      case MeritBy.grade:
        return 'Ordered by grade, then by name. This curriculum does not rank students.';
      case MeritBy.subject:
        final n = col(o.subject!)?.name ?? '';
        return 'Ordered by $n. Positions are for $n only.';
    }
  }

  List<MeritRow> _sorted(MeritOrder o, Map<MeritRow, int?> positions) {
    int byName(MeritRow a, MeritRow b) {
      final c = a.student.name.toLowerCase().compareTo(b.student.name.toLowerCase());
      return c != 0 ? c : a.student.number.compareTo(b.student.number);
    }

    List<MeritRow> byKey(int? Function(MeritRow) key, {required bool position}) {
      final have = [for (final r in rows) if (key(r) != null) r]..sort((a, b) {
        final c = key(b)!.compareTo(key(a)!);
        return c != 0 ? c : byName(a, b);
      });
      final rest = [for (final r in rows) if (key(r) == null) r]..sort(byName);
      if (position && ranks) {
        final pos = positionsOf([for (final r in have) key(r)!]);
        for (var i = 0; i < have.length; i++) {
          positions[have[i]] = pos[i];
        }
      }
      return [...have, ...rest];
    }

    switch (o.by) {
      case MeritBy.name:
        return [...rows]..sort(byName);
      case MeritBy.grade:
        return byKey((r) => r.exam.band?.min, position: false);
      case MeritBy.total:
        return comparable ? byKey((r) => r.total, position: true) : byKey((r) => r.mean, position: true);
      case MeritBy.subject:
        final id = o.subject!;
        return byKey((r) => r.cells[id]?.percent, position: true);
    }
  }
}

String _n(int? hundredths) {
  if (hundredths == null) return '';
  final whole = hundredths ~/ 100, frac = hundredths % 100;
  if (frac == 0) return '$whole';
  final s = (hundredths / 100).toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// A value in hundredths as the page writes it: 72, 58.4.
String meritNumber(int? hundredths) => _n(hundredths);

/// A total as the page writes it: "412" (out of a maximum that is said once), or "412/560" when [withMax].
String meritTotal(MeritRow r, {bool withMax = false}) => r.total == null ? '—' : (withMax ? '${_n(r.total)}/${_n(r.possible)}' : _n(r.total));

const _stop = {'and', 'of', 'the', 'for', 'in'};

/// Short codes for subject names: three letters from the name (initials of three words), and longer when two would be the same.
Map<String, String> subjectCodes(List<(String id, String name)> subjects) {
  String base(String name, int extra) {
    final words = [for (final w in name.split(RegExp(r'[^A-Za-z0-9]+'))) if (w.isNotEmpty && !_stop.contains(w.toLowerCase())) w];
    if (words.isEmpty) return '?';
    String cut(String w, int n) => w.length <= n ? w : w.substring(0, n);
    String s;
    if (words.length >= 3) {
      s = words.take(3).map((w) => w[0]).join();
    } else if (words.length == 2) {
      s = cut(words[0], 2 + extra) + words[1][0];
    } else {
      s = cut(words[0], 3 + extra);
    }
    return s.toUpperCase();
  }

  final out = <String, String>{};
  final used = <String>{};
  for (final (id, name) in subjects) {
    var extra = 0;
    var code = base(name, extra);
    while (used.contains(code) && extra < 4) {
      extra++;
      code = base(name, extra);
    }
    var n = 2;
    final first = code;
    while (used.contains(code)) {
      code = '$first$n';
      n++;
    }
    used.add(code);
    out[id] = code;
  }
  return out;
}

/// The merit list of a grade, or of one class of it when [cls] is given.
/// [subjects] narrows it to the subjects a person may see; with it, or with [whole] false, no total, grade or position is made of what is not seen.
MeritList meritList(Dataset ds, GradeResult g, {String? cls, Set<String>? subjects, bool whole = true}) {
  final visible = whole && subjects == null;
  final students = [for (final s in g.students) if (cls == null || s.cls == cls) s];
  // the columns: the subjects of this grade that these students take (or have a mark or an absence in)
  final present = <String>{};
  for (final s in students) {
    present.addAll(s.lines.keys);
    for (final m in s.misses) {
      present.add(m.subject);
    }
  }
  final ids = [
    for (final sr in g.subjects.values)
      if (present.contains(sr.subject.id) && (subjects == null || subjects.contains(sr.subject.id))) sr.subject,
  ]..sort((a, b) {
    final c = a.position.compareTo(b.position);
    return c != 0 ? c : a.name.compareTo(b.name);
  });
  final codes = subjectCodes([for (final s in ids) (s.id, s.name)]);
  final cols = [for (final s in ids) MeritCol(s.id, codes[s.id]!, s.name, g.subjects[s.id]!.outOf)];
  final byId = {for (final c in cols) c.id: c};
  final rows = <MeritRow>[];
  for (final se in students) {
    final cells = <String, MeritCell>{};
    var total = 0, possible = 0, any = false;
    for (final c in cols) {
      final line = se.lines[c.id];
      if (line != null) {
        final v = c.percent ? line.score : line.got * 100;
        cells[c.id] = MeritCell(CellState.mark, value: v, percent: line.score, label: line.band?.label, partial: line.partial);
        total += v;
        possible += c.unit;
        any = true;
        continue;
      }
      final miss = [for (final m in se.misses) if (m.subject == c.id) m];
      if (miss.isEmpty) {
        cells[c.id] = MeritCell.empty;
      } else if (miss.every((m) => m.absent)) {
        cells[c.id] = const MeritCell(CellState.absent);
      } else {
        cells[c.id] = const MeritCell(CellState.missing);
      }
    }
    final c = ds.cls(se.cls);
    rows.add(MeritRow(se, c?.name ?? '', cells, total: any && visible ? total : null, possible: any && visible ? possible : null));
  }
  rows.sort((a, b) => a.student.name.toLowerCase().compareTo(b.student.name.toLowerCase()));
  // can totals be set against each other?
  final maxima = {for (final r in rows) if (r.possible != null) r.possible!};
  final comparable = maxima.length <= 1;
  // a student without the right marks must not be set against the rest by a total
  return MeritList._(ds, g, cols, rows, whole: visible, ranks: g.scale.ranks, comparable: comparable, possible: comparable && maxima.isNotEmpty ? maxima.first : null, cls: cls, codes: {for (final e in byId.entries) e.key: e.value.code});
}

/// The lists as text, for a spreadsheet file: position, student, admission number, class, each subject, then total, out of, mean, grade.
({List<String> heads, List<List<String>> rows}) meritTable(MeritList l, MeritView v, {bool classes = false}) {
  String cell(MeritCell c) => switch (c.state) {
    CellState.mark => _n(c.value),
    CellState.absent => 'AB',
    CellState.missing => '',
    CellState.none => '',
  };
  final heads = [
    if (l.whole && l.ranks) 'Position',
    'Student',
    'Admission number',
    if (classes) 'Class',
    for (final c in l.cols) c.percent ? '${c.name} %' : '${c.name} /${c.outOf}',
    if (l.whole) ...['Total', 'Out of', 'Mean %', 'Grade'],
  ];
  final rows = [
    for (final line in v.lines)
      [
        if (l.whole && l.ranks) line.position == null ? '' : '${line.position}',
        line.row.student.name,
        '${line.row.student.number}',
        if (classes) line.row.className,
        for (final c in l.cols) cell(line.row.cells[c.id]!),
        if (l.whole) ...[
          line.row.total == null ? '' : _n(line.row.total),
          line.row.possible == null ? '' : _n(line.row.possible),
          line.row.mean == null ? '' : (line.row.mean! / 100).toStringAsFixed(1),
          line.row.grade ?? '',
        ],
      ],
  ];
  return (heads: heads, rows: rows);
}

/// One student's total in an exam of a grade, for a line on the student's page: the marks got and the most they could give (hundredths), or nulls.
({int? total, int? possible}) totalOf(GradeResult g, StudentExam se) {
  var total = 0, possible = 0;
  var any = false;
  for (final e in se.lines.entries) {
    final sr = g.subjects[e.key];
    final out = sr?.outOf;
    total += out == null ? e.value.score : e.value.got * 100;
    possible += out == null ? 10000 : out * 100;
    any = true;
  }
  return any ? (total: total, possible: possible) : (total: null, possible: null);
}

/// Mean of a subject over the rows of a list, in the unit of its column (hundredths), or null when nobody has a mark.
int? meritColumnMean(MeritList l, MeritView v, MeritCol c) {
  var sum = 0, n = 0;
  for (final line in v.lines) {
    final cell = line.row.cells[c.id];
    if (cell != null && cell.state == CellState.mark && cell.value != null) {
      sum += cell.value!;
      n++;
    }
  }
  return n == 0 ? null : roundUp(sum / n);
}

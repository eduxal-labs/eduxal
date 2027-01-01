// The four views of a timetable, as rows and times: Full (everything on one page: day, then grade, then class), Grades (one grade, its
// classes inside), Teacher (one teacher's lessons) and Subject (one subject's lessons). Each gives the times for the top row, the rows
// down the left, and the lessons that go in them.

import '../data/days.dart';
import 'tt_data.dart';
import 'tt_filter.dart';

enum TtViewKind { full, grades, classes, teacher, subject }

/// What a line of a view is: the band of a day, the quieter band of a grade under it, or a row (a class, or a day).
enum TtLineKind { day, grade, row }

class TtLine {
  const TtLine(this.kind, this.text, [this.row]);
  final TtLineKind kind;

  /// The words of a band.
  final String text;
  final TtRow? row;
}

class TtLayout {
  const TtLayout({required this.cols, required this.rows, required this.leftTitles});
  final List<TtCol> cols;

  /// The rows with lessons in them: a class, or a day. Each says which band (day, grade) starts before it.
  final List<TtRow> rows;

  /// The head of the names at the left ("Class", "Day").
  final List<String> leftTitles;
  bool get isEmpty => rows.every((r) => r.lessons.isEmpty);

  /// The rows with the bands between them, top to bottom: day band, grade band, its classes.
  List<TtLine> get lines => _lines ??= [
    for (final r in rows) ...[
      if (r.dayBand != null) TtLine(TtLineKind.day, r.dayBand!),
      if (r.gradeBand != null) TtLine(TtLineKind.grade, r.gradeBand!),
      TtLine(TtLineKind.row, r.labels.isEmpty ? '' : r.labels.last, r),
    ],
  ];

  static final _cache = Expando<List<TtLine>>();
  List<TtLine>? get _lines => _cache[this];
  set _lines(List<TtLine>? v) => _cache[this] = v;

  /// Does the view show bands (days and grades above their classes), or a day on each row?
  bool get banded => rows.any((r) => r.dayBand != null);
}

String dayLabel(int day) => dayNames[day - 1];

/// Every day, inside it every grade, inside it every class: a day band, a quieter grade band under it, a row for each class. A phone shows one
/// day ([onlyDay]) at a time.
TtLayout fullLayout(TtBook b, {int? onlyDay}) => _banded(b, b.classes(), onlyDay, null);

/// One grade: its days (or only [onlyDay]), and inside each day the grade's band and its classes.
TtLayout gradeLayout(TtBook b, String grade, {int? onlyDay}) => _banded(b, b.classes(grade: grade), onlyDay, grade);

TtLayout _banded(TtBook b, List<TtStream> classes, int? onlyDay, String? grade) {
  final days = [
    for (final d in b.days)
      if (onlyDay == null || d == onlyDay) d,
  ];
  final rows = <TtRow>[];
  for (final d in days) {
    var first = true;
    String? last;
    for (final c in classes) {
      final here = [
        for (final l in b.lessons)
          if (l.day == d && l.streams.contains(c.id)) l,
      ];
      rows.add(
        TtRow(
          labels: [c.name],
          lessons: here,
          day: d,
          stream: c.id,
          firstOfDay: first,
          firstOfGroup: last != c.grade,
          has: b.intervalsOf(c.id, d),
          dayBand: first ? dayLabel(d) : null,
          gradeBand: last != c.grade ? c.gradeName : null,
        ),
      );
      first = false;
      last = c.grade;
    }
  }
  return TtLayout(
    cols: b.columns(
      [
        for (final l in b.lessons)
          if ((onlyDay == null || l.day == onlyDay) && (grade == null || l.streams.any((s) => b.streams[s]?.grade == grade))) l,
      ],
      [for (final c in classes) c.id],
    ),
    rows: rows,
    leftTitles: const ['Class'],
  );
}

/// One teacher's week, a row for each day; [filter] keeps only a grade, a class or a day of it.
TtLayout teacherLayout(TtBook b, String teacher, {TtFilter filter = TtFilter.none}) => _byDay(b, [
  for (final l in b.lessons)
    if (l.teachers.contains(teacher) && filter.keeps(b, l)) l,
], day: filter.day);

/// One class's week, a row for each day (a student's too: the book is loaded for that student, so only what they take is in it). [day] keeps one day.
TtLayout classLayout(TtBook b, String stream, {int? day}) => _byDay(b, [
  for (final l in b.lessons)
    if (l.streams.contains(stream) && (day == null || l.day == day)) l,
], stream: stream, day: day);

TtLayout studentLayout(TtBook b, String stream) => classLayout(b, stream);

/// One subject's week, a row for each day; [filter] keeps only a grade, a class or a day of it.
TtLayout subjectLayout(TtBook b, String subject, {TtFilter filter = TtFilter.none}) => _byDay(b, [
  for (final l in b.lessons)
    if (l.subjects.contains(subject) && filter.keeps(b, l)) l,
], day: filter.day);

/// Days down the left, the lessons of a set along the top. With a [day] only that day's row.
TtLayout _byDay(TtBook b, List<TtLesson> mine, {String? stream, int? day}) {
  final rows = [
    for (final d in b.days)
      if (day == null || d == day)
        TtRow(
          labels: [dayLabel(d)],
          lessons: [
            for (final l in mine)
              if (l.day == d) l,
          ],
          day: d,
          stream: stream,
          firstOfDay: true,
          firstOfGroup: true,
          has: stream == null ? null : b.intervalsOf(stream, d),
        ),
  ];
  return TtLayout(cols: b.columns(mine, [for (final l in mine) ...l.streams]), rows: rows, leftTitles: const ['Day']);
}

/// A short form of a name for a cell: "Tom T."
String shortName(String full) {
  final parts = full.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) return full.trim();
  return '${parts.first} ${parts.last[0]}.';
}

/// A list of names for a cell: as many as fit, then "+2".
String shortList(List<String> names, {int max = 3}) {
  if (names.length <= max) return names.join(', ');
  return '${names.take(max).join(', ')} +${names.length - max}';
}

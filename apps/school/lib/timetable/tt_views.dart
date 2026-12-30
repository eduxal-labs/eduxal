// The four views of a timetable, as rows and times: Full (everything on one page: day, then grade, then class), Grades (one grade, its
// classes inside), Teacher (one teacher's lessons) and Subject (one subject's lessons). Each gives the times for the top row, the rows
// down the left, and the lessons that go in them.

import '../data/days.dart';
import 'tt_data.dart';

enum TtViewKind { full, grades, teacher, subject }

class TtLayout {
  const TtLayout({required this.cols, required this.rows, required this.leftTitles, required this.leftWidths});
  final List<TtCol> cols;
  final List<TtRow> rows;

  /// The heads of the columns on the left ("Day", "Grade", "Class").
  final List<String> leftTitles;
  final List<double> leftWidths;
  bool get isEmpty => rows.every((r) => r.lessons.isEmpty);
}

String dayLabel(int day) => dayNames[day - 1];

/// Phones show one day at a time in the Full view, so the left of a row is only the class.
TtLayout fullLayout(TtBook b, {int? onlyDay, bool narrow = false}) {
  final classes = b.classes();
  final days = [
    for (final d in b.days)
      if (onlyDay == null || d == onlyDay) d,
  ];
  final rows = <TtRow>[];
  for (final d in days) {
    var first = true;
    String? grade;
    for (final c in classes) {
      final here = [
        for (final l in b.lessons)
          if (l.day == d && l.streams.contains(c.id)) l,
      ];
      rows.add(
        TtRow(
          labels: narrow ? [c.label] : [first ? dayLabel(d) : '', grade == c.grade ? '' : c.gradeName, c.name],
          lessons: here,
          day: d,
          stream: c.id,
          firstOfDay: first,
          firstOfGroup: grade != c.grade,
          has: b.intervalsOf(c.id, d),
        ),
      );
      first = false;
      grade = c.grade;
    }
  }
  return TtLayout(
    cols: b.columns(
      [
        for (final l in b.lessons)
          if (onlyDay == null || l.day == onlyDay) l,
      ],
      [for (final c in classes) c.id],
    ),
    rows: rows,
    leftTitles: narrow ? const ['Class'] : const ['Day', 'Grade', 'Class'],
    leftWidths: narrow ? const [92] : const [108, 92, 96],
  );
}

/// One grade: its days, and inside each day its classes.
TtLayout gradeLayout(TtBook b, String grade, {int? onlyDay, bool narrow = false}) {
  final classes = b.classes(grade: grade);
  final days = [
    for (final d in b.days)
      if (onlyDay == null || d == onlyDay) d,
  ];
  final rows = <TtRow>[];
  for (final d in days) {
    var first = true;
    for (final c in classes) {
      rows.add(
        TtRow(
          labels: narrow ? [c.name] : [first ? dayLabel(d) : '', c.name],
          lessons: [
            for (final l in b.lessons)
              if (l.day == d && l.streams.contains(c.id)) l,
          ],
          day: d,
          stream: c.id,
          firstOfDay: first,
          firstOfGroup: first,
          has: b.intervalsOf(c.id, d),
        ),
      );
      first = false;
    }
  }
  return TtLayout(
    cols: b.columns(
      [
        for (final l in b.lessons)
          if (onlyDay == null || l.day == onlyDay)
            if (l.streams.any((s) => b.streams[s]?.grade == grade)) l,
      ],
      [for (final c in classes) c.id],
    ),
    rows: rows,
    leftTitles: narrow ? const ['Class'] : const ['Day', 'Class'],
    leftWidths: narrow ? const [76] : const [108, 96],
  );
}

/// One teacher's week, a row for each day.
TtLayout teacherLayout(TtBook b, String teacher) => _byDay(b, [
  for (final l in b.lessons)
    if (l.teachers.contains(teacher)) l,
]);

/// A student's week: the lessons of their class, a row for each day (the book is loaded for that student, so only what they take is in it).
TtLayout studentLayout(TtBook b, String stream) => _byDay(b, [
  for (final l in b.lessons)
    if (l.streams.contains(stream)) l,
]);

/// One subject's week, a row for each day.
TtLayout subjectLayout(TtBook b, String subject) => _byDay(b, [
  for (final l in b.lessons)
    if (l.subjects.contains(subject)) l,
]);

/// Days down the left, the lessons of a set along the top.
TtLayout _byDay(TtBook b, List<TtLesson> mine) {
  final rows = [
    for (final d in b.days)
      TtRow(
        labels: [dayLabel(d)],
        lessons: [
          for (final l in mine)
            if (l.day == d) l,
        ],
        day: d,
        firstOfDay: true,
        firstOfGroup: true,
      ),
  ];
  return TtLayout(cols: b.columns(mine, [for (final l in mine) ...l.streams]), rows: rows, leftTitles: const ['Day'], leftWidths: const [108]);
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

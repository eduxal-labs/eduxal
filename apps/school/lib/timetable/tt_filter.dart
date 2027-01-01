// What a timetable view is narrowed to: a grade, a class and a day, each alone or together. The same filter decides what the screen shows,
// what Print puts on paper and what the heading of the sheet says.

import '../data/days.dart' show dayNames;
import 'tt_data.dart';

class TtFilter {
  const TtFilter({this.grade, this.stream, this.day});

  /// Nothing narrowed: everything shows.
  static const none = TtFilter();

  final String? grade;
  final String? stream;

  /// The weekday (1 Monday), null for every day.
  final int? day;

  bool get isEmpty => grade == null && stream == null && day == null;

  TtFilter withDay(int? d) => TtFilter(grade: grade, stream: stream, day: d);

  /// A grade chosen drops the class if it is of another grade.
  TtFilter chooseGrade(TtBook b, String? g) {
    final st = stream;
    final keepStream = st != null && g != null && b.streams[st]?.grade == g;
    return TtFilter(grade: g, stream: keepStream ? st : null, day: day);
  }

  /// A class chosen also says its grade.
  TtFilter chooseStream(TtBook b, String? s) => TtFilter(grade: s == null ? grade : (b.streams[s]?.grade ?? grade), stream: s, day: day);

  /// Does a lesson stay in view? A joint lesson stays whole when any of its classes is in.
  bool keeps(TtBook b, TtLesson l) {
    if (stream != null && !l.streams.contains(stream)) return false;
    if (grade != null && !l.streams.any((s) => b.streams[s]?.grade == grade)) return false;
    if (day != null && l.day != day) return false;
    return true;
  }

  /// The filter as this book can still show it: a grade, class or day that is not in it any more is dropped.
  TtFilter valid(TtBook b) {
    final gs = {for (final g in b.grades) g.id};
    final g = grade != null && gs.contains(grade) ? grade : null;
    final cs = {for (final c in b.classes(grade: g)) c.id};
    final s = stream != null && cs.contains(stream) ? stream : null;
    final d = day != null && b.days.contains(day) ? day : null;
    return TtFilter(grade: g, stream: s, day: d);
  }

  /// The words of what is chosen, for a heading: "7", "7 Blue", "Monday" (the grade is left out when a class says it).
  List<String> words(TtBook b) => [
    if (stream != null) b.streamLabel(stream!) else if (grade != null) b.grades.where((g) => g.id == grade).map((g) => g.name).firstOrNull ?? '',
    if (day != null && day! >= 1 && day! <= dayNames.length) dayNames[day! - 1],
  ].where((x) => x.isNotEmpty).toList();

  String encode() => '${grade ?? ''}|${stream ?? ''}|${day ?? ''}';

  static TtFilter decode(String? s) {
    if (s == null) return none;
    final p = s.split('|');
    if (p.length != 3) return none;
    return TtFilter(grade: p[0].isEmpty ? null : p[0], stream: p[1].isEmpty ? null : p[1], day: int.tryParse(p[2]));
  }

  @override
  bool operator ==(Object other) => other is TtFilter && other.grade == grade && other.stream == stream && other.day == day;

  @override
  int get hashCode => Object.hash(grade, stream, day);
}

/// A heading for a sheet: what it is of, then what it was narrowed to ("Tom Odhiambo · 7 Blue · Monday").
String filteredTitle(TtBook b, String base, TtFilter f) => [base, ...f.words(b)].where((x) => x.isNotEmpty).join(' · ');

/// One line that says what a filter left nothing of: "No lessons for Tom Odhiambo in 7 Blue on Monday."
String nothingFor(TtBook b, String? who, TtFilter f) {
  final where = f.stream != null
      ? ' in ${b.streamLabel(f.stream!)}'
      : f.grade != null
      ? ' in ${b.grades.where((g) => g.id == f.grade).map((g) => g.name).firstOrNull ?? 'this grade'}'
      : '';
  final when = f.day != null && f.day! >= 1 && f.day! <= dayNames.length ? ' on ${dayNames[f.day! - 1]}' : '';
  return 'No lessons${who == null || who.isEmpty ? '' : ' for $who'}$where$when.';
}

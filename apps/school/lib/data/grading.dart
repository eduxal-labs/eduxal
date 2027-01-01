// Grading on this device: the grades a score gets. The curriculum has its bands (table `bands`); a school may have its own for a grade and a subject (`school_bands`; no subject =
// the grade's overall grade). Scores are hundredths of a percent, 0 to 10000. The same rules as the school's, so what is shown is what the school
// works out. A report keeps the id of the band its grade came from, and that id is in one table or the other: [bandLabels] looks in both.

import 'package:eduxal_core/eduxal_core.dart' show GradeColours;

import 'db.dart';
import 'ids.dart';

/// A table of every band id a report can point at (the curriculum's and the school's own) with its label, for a SQL join: `LEFT JOIN $bandLabels b ON b.id = r.band`.
const bandLabels = '(SELECT id, label FROM bands UNION ALL SELECT id, label FROM school_bands)';

/// One grade of a scale.
class ScaleBand {
  const ScaleBand(this.id, this.label, this.min, this.max, this.points, {this.own = false, this.colour});
  final String id;
  final String label;

  /// Lowest and highest score of the grade, in hundredths of a percent.
  final int min;
  final int max;
  final int points;

  /// From the school's own scale.
  final bool own;

  /// The swatch (0 to 47) chosen for the grade, or null: its colour comes from its place in the scale.
  final int? colour;
}

/// The scale that grades a subject (or, with no subject, the overall grade) of a grade: the school's own when it has made one for it, else the curriculum's. Best first.
List<ScaleBand> scaleOf(Db db, String grade, String? subject) {
  final own = ownBands(db, grade, subject);
  return own.isNotEmpty ? own : curriculumBands(db, grade, subject);
}

/// The school's own bands in force for a grade and a subject, best first.
List<ScaleBand> ownBands(Db db, String grade, String? subject) => [
  for (final r in db.select(
    'SELECT id, label, min, max, points, colour FROM school_bands WHERE grade = ? AND subject ${subject == null ? 'IS NULL' : '= ?'} AND retired IS NULL ORDER BY position',
    [bytesOf(grade), if (subject != null) bytesOf(subject)],
  ))
    ScaleBand(hexOf(r['id']), (r['label'] as String?) ?? '', (r['min'] as int?) ?? 0, (r['max'] as int?) ?? 0, (r['points'] as int?) ?? 0, own: true, colour: r['colour'] as int?),
];

/// The curriculum's bands for a grade and a subject: the subject's own list when the curriculum has one, else the overall list. Best first.
List<ScaleBand> curriculumBands(Db db, String grade, String? subject) {
  final c = db.value('SELECT curriculum FROM grades WHERE id = ?', [bytesOf(grade)]);
  if (c == null) return const [];
  List<ScaleBand> read(bool forSubject) => [
    for (final r in db.select(
      'SELECT id, label, min, max, points, colour FROM bands WHERE curriculum = ? AND subject ${forSubject ? '= ?' : 'IS NULL'} ORDER BY position',
      [c, if (forSubject) bytesOf(subject!)],
    ))
      ScaleBand(hexOf(r['id']), (r['label'] as String?) ?? '', (r['min'] as int?) ?? 0, (r['max'] as int?) ?? 0, (r['points'] as int?) ?? 0, colour: r['colour'] as int?),
  ];
  final own = subject == null ? const <ScaleBand>[] : read(true);
  return own.isNotEmpty ? own : read(false);
}

/// The colours of the grades of a scale, looked up by label: the swatch chosen for each grade, or else the one its place in the scale gives, always the same.
GradeColours coloursOf(List<ScaleBand> scale) => GradeColours([for (final b in scale) b.label], [for (final b in scale) b.colour]);

/// The colours of the scale that grades a subject (or, with no subject, the overall grade) of a grade: the school's own, or else the curriculum's.
GradeColours gradeColours(Db db, String grade, String? subject) => coloursOf(scaleOf(db, grade, subject));

/// The colour of a grade a report shows. A report keeps the id of the band its grade came from (see above); the colour is the one the grade has on the scale in force for its
/// grade and subject, so a grade looks the same everywhere, and when that scale has no such grade any more (the report was made by an earlier grading) the colour of the
/// band the report points at, chosen or worked out from its place on its own scale. Many reports are asked in a row: each scale is read once.
class BandColours {
  BandColours(this.db);
  final Db db;
  final _scales = <String, GradeColours>{};
  final _rows = <String, int?>{};
  final _gradeOf = <String, String?>{};

  /// The grade (hex) a class belongs to, or null.
  String? gradeOfStream(Object? stream) {
    if (stream == null) return null;
    final k = stream is String ? stream : hexOf(stream);
    return _gradeOf.putIfAbsent(k, () {
      final g = db.value('SELECT grade FROM streams WHERE id = ?', [bytesOf(k)]);
      return g == null ? null : hexOf(g);
    });
  }

  /// The swatch of [label] for a [grade] (hex) and [subject] (hex, none for an overall grade); [band] is the id the report keeps (a blob or hex), or null.
  int? of({String? grade, String? subject, String? label, Object? band}) {
    if (label == null || label.isEmpty) return null;
    if (grade != null) {
      final c = _scales.putIfAbsent('$grade|${subject ?? ''}', () => gradeColours(db, grade, subject));
      if (c.knows(label)) return c.swatchOf(label);
    }
    return band == null ? null : ofBand(band);
  }

  /// The swatch of one band row (the curriculum's or the school's own), or null when there is no such row.
  int? ofBand(Object id) {
    final k = id is String ? id : hexOf(id);
    return _rows.putIfAbsent(k, () => _rowSwatch(bytesOf(k)));
  }

  int? _rowSwatch(Object id) {
    final cur = db.select('SELECT curriculum, subject, label FROM bands WHERE id = ?', [id]);
    List<ScaleBand> siblings;
    String label;
    if (cur.isNotEmpty) {
      final r = cur.first;
      label = (r['label'] as String?) ?? '';
      siblings = [
        for (final x in db.select('SELECT id, label, min, max, points, colour FROM bands WHERE curriculum = ? AND subject ${r['subject'] == null ? 'IS NULL' : '= ?'} ORDER BY position', [r['curriculum'], if (r['subject'] != null) r['subject']]))
          ScaleBand(hexOf(x['id']), (x['label'] as String?) ?? '', (x['min'] as int?) ?? 0, (x['max'] as int?) ?? 0, (x['points'] as int?) ?? 0, colour: x['colour'] as int?),
      ];
    } else {
      final own = db.select('SELECT grade, subject, label, retired FROM school_bands WHERE id = ?', [id]);
      if (own.isEmpty) return null;
      final r = own.first;
      label = (r['label'] as String?) ?? '';
      siblings = [
        for (final x in db.select(
          'SELECT id, label, min, max, points, colour FROM school_bands WHERE grade = ? AND subject ${r['subject'] == null ? 'IS NULL' : '= ?'} AND retired ${r['retired'] == null ? 'IS NULL' : '= ?'} ORDER BY position',
          [r['grade'], if (r['subject'] != null) r['subject'], if (r['retired'] != null) r['retired']],
        ))
          ScaleBand(hexOf(x['id']), (x['label'] as String?) ?? '', (x['min'] as int?) ?? 0, (x['max'] as int?) ?? 0, (x['points'] as int?) ?? 0, own: true, colour: x['colour'] as int?),
      ];
    }
    return coloursOf(siblings).swatchOf(label);
  }
}

/// The band a score (hundredths of a percent) falls in on a scale, or null.
ScaleBand? bandAt(List<ScaleBand> scale, int score) {
  for (final b in scale) {
    if (score >= b.min && score <= b.max) return b;
  }
  return null;
}

/// The label of a band id, from either table.
String? bandLabel(Db db, Object? id) {
  if (id == null) return null;
  return (db.value('SELECT label FROM bands WHERE id = ?', [id]) ?? db.value('SELECT label FROM school_bands WHERE id = ?', [id])) as String?;
}

/// What is wrong with a scale written as rows of (label, low) best first, in words; null when it is fine. Each row runs from its low to just under the low of the row above, the
/// top row to 100 and the last row from 0, so there can be no gap and no overlap: what can be wrong is the order, a label, or the points.
String? scaleProblem(List<({String label, int low, int points})> rows) {
  if (rows.isEmpty) return 'Add at least one grade.';
  if (rows.length > 40) return 'A scale has at most 40 grades.';
  final seen = <String>{};
  for (final r in rows) {
    final l = r.label.trim();
    if (l.isEmpty) return 'Every row needs a grade.';
    if (l.length > 12) return '$l is too long for a grade.';
    if (!seen.add(l.toLowerCase())) return '$l is used twice.';
    if (r.points < 0 || r.points > 100) return '$l: points are 0 to 100.';
  }
  if (rows.last.low != 0) return 'The lowest row starts at 0.';
  for (var i = 1; i < rows.length; i++) {
    if (rows[i].low >= rows[i - 1].low) return '${rows[i].label.trim()} must start below ${rows[i - 1].label.trim()}.';
  }
  if (rows.first.low > 10000) return 'The top row starts at most at 100.';
  return null;
}

/// A ready set to start from.
class ReadySet {
  const ReadySet(this.name, this.about, this.rows);
  final String name;
  final String about;

  /// (label, low in hundredths, points), best first.
  final List<(String, int, int)> rows;
}

/// The two sets the curriculum of a school may lack: the 8-4-4 letters with their points, and the CBC levels.
const readySets = [
  ReadySet('Letters A to E', 'A to E with the minus and plus grades, 12 points down to 1', [
    ('A', 8000, 12), ('A-', 7500, 11), ('B+', 7000, 10), ('B', 6500, 9), ('B-', 6000, 8), ('C+', 5500, 7), ('C', 5000, 6), ('C-', 4500, 5), ('D+', 4000, 4), ('D', 3500, 3), ('D-', 3000, 2), ('E', 0, 1),
  ]),
  ReadySet('Levels EE to BE', 'EE1, EE2, ME1, ME2, AE1, AE2, BE1, BE2, 8 points down to 1', [
    ('EE1', 9000, 8), ('EE2', 7500, 7), ('ME1', 5800, 6), ('ME2', 4100, 5), ('AE1', 3100, 4), ('AE2', 2100, 3), ('BE1', 1100, 2), ('BE2', 0, 1),
  ]),
];

/// A percent written as people write it: 75, 79.99, 0.5.
String percentText(int hundredths) {
  final whole = hundredths ~/ 100, rest = hundredths % 100;
  if (rest == 0) return '$whole';
  return '$whole.${rest.toString().padLeft(2, '0').replaceFirst(RegExp(r'0$'), '')}';
}

/// What a person typed as a percent, in hundredths (75, 79.99, 79,5): null when it is not a number from 0 to 100.
int? parsePercent(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v < 0 || v > 100) return null;
  return (v * 100).round();
}

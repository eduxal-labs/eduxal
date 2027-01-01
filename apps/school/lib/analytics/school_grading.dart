// The school's own grading in the analysis: the scale of a grade that has grading of its own is the curriculum's scale with the school's bands put over it. An overall scale of the
// school's takes the place of the curriculum's overall bands; a subject's own bands take the place of the curriculum's for that subject (a scale finds the subject's own first).
// The analysis keeps these beside the curriculum's, under `g:` and the grade's id.

import 'model.dart';

/// The key of a grade's own scale in a dataset's scales.
String gradeScaleKey(String grade) => 'g:$grade';

/// Rows of the school's bands in force: (grade, subject or null, id, label, min, max, points, position, colour), best first. `base` are the curriculum scales by curriculum id and
/// `curriculumOf` says which curriculum a grade belongs to.
Map<String, Scale> schoolScales(List<List<Object?>> rows, Map<String, Scale> base, Map<String, String> curriculumOf) {
  final byGrade = <String, List<Band>>{};
  for (final r in rows) {
    final grade = r[0] as String? ?? '';
    (byGrade[grade] ??= []).add(Band(r[2] as String? ?? '', r[3] as String? ?? '', (r[4] as num?)?.toInt() ?? 0, (r[5] as num?)?.toInt() ?? 0, (r[6] as num?)?.toInt() ?? 0, (r[7] as num?)?.toInt() ?? 0, r[1] as String?, r.length > 8 ? (r[8] as num?)?.toInt() : null));
  }
  final out = <String, Scale>{};
  for (final e in byGrade.entries) {
    final curriculum = base[curriculumOf[e.key]] ?? Scale.none;
    final ownSubjects = {for (final b in e.value) if (b.subject != null) b.subject};
    final overall = e.value.where((b) => b.subject == null).toList();
    out[gradeScaleKey(e.key)] = Scale(
      [
        ...(overall.isNotEmpty ? overall : curriculum.bands.where((b) => b.subject == null)),
        ...curriculum.bands.where((b) => b.subject != null && !ownSubjects.contains(b.subject)),
        ...e.value.where((b) => b.subject != null),
      ],
      ranks: curriculum.ranks,
    );
  }
  return out;
}

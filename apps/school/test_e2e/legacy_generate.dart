// The words and numbers of the old all-at-once Generate (the page is gone from the app; the school still answers it), kept for the
// end-to-end test that fills a whole school in one go.
typedef Json = Map<String, dynamic>;

/// Plain words for a preview the server sent. Counts that are 0 (or missing) are left out.
List<String> previewLines(Json p) {
  const parts = <(String, String, String)>[
    ('teachers', 'teacher', 'teachers'),
    ('otherStaff', 'other staff member', 'other staff'),
    ('classTeachers', 'class teacher', 'class teachers'),
    ('classes', 'class', 'classes'),
    ('students', 'student', 'students'),
    ('guardians', 'guardian', 'guardians'),
    ('enrolments', 'enrolment', 'enrolments'),
    ('allocations', 'subject taught', 'subjects taught'),
    ('lessons', 'lesson', 'lessons'),
    ('homework', 'homework', 'homework'),
    ('exams', 'exam', 'exams'),
    ('assessments', 'assessment', 'assessments'),
    ('records', 'record', 'records'),
    ('rows', 'row in all', 'rows in all'),
  ];
  return [
    for (final (key, one, many) in parts)
      if (((p[key] as num?)?.toInt() ?? 0) > 0) '${(p[key] as num).toInt()} ${(p[key] as num).toInt() == 1 ? one : many}',
  ];
}

/// False only when a newer server says the school cannot be filled yet; an older server never says, so it is ready.
bool previewReady(Json p) => p['ready'] != false;

/// The plain sentences saying what is missing.
List<String> previewNeeds(Json p) => [for (final n in (p['needs'] as List?) ?? const []) '$n'];

/// True for the server's answer when the school has no curriculum.
bool isNoCurriculum(Object e) => '$e'.contains('no_curriculum');

const noCurriculumWords = 'This school has no curriculum yet. Eduxal adds one when the school is set up.';

/// A progress bar value from a step answer: step of total, or null when the server did not send them (older servers).
double? stepFraction(Json? s) {
  final step = (s?['step'] as num?)?.toDouble(), total = (s?['total'] as num?)?.toDouble();
  return step == null || total == null || total <= 0 ? null : (step / total).clamp(0.0, 1.0);
}

/// What the generate run is doing, in one word.
String runWord(Json? run) {
  if (run == null) return 'Empty';
  switch ((run['status'] as num?)?.toInt()) {
    case 0: return 'Making';
    case 1: return 'Done';
    case 2: return 'Stopped';
    case 3: return 'Clearing';
    default: return 'Empty';
  }
}


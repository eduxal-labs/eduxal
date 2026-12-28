// Test schools: what the Generate and Accuracy pages send and show. Plain Dart, so it can be tested without a screen.
// The server decides everything (only a Test school, only owners); these are the words and numbers the pages use.

typedef Json = Map<String, dynamic>;

/// How the pages reach the school: (method, path after /test/, body) -> the answer.
typedef TestCall = Future<Json> Function(String method, String path, [Json? body]);

/// The choices on the Generate page, with the upper limits the server also enforces.
class GenChoices {
  GenChoices({
    this.seed = 1,
    this.teachers = 5,
    this.perClass = 20,
    this.guardians = 1,
    this.streams = 1,
    this.subjects = 4,
    this.terms = 1,
    this.days = 10,
    this.assessments = 1,
    this.fees = 2,
    this.paid = 60,
    this.staff = true,
    this.timetable = true,
    this.work = true,
    this.records = true,
    List<String>? grades,
  }) : grades = grades ?? <String>[];

  int seed, teachers, perClass, guardians, streams, subjects, terms, days, assessments, fees, paid;

  /// What to make besides the school itself: other staff, the timetable and lessons, homework and exams, records. All on by default.
  bool staff, timetable, work, records;
  List<String> grades;

  static const limits = <String, List<int>>{
    'teachers': [0, 60],
    'perClass': [1, 60],
    'guardians': [0, 2],
    'streams': [1, 6],
    'subjects': [0, 12],
    'terms': [1, 3],
    'days': [0, 60],
    'assessments': [0, 5],
    'fees': [0, 6],
    'paid': [0, 100],
  };

  int get(String name) => toJson()[name] as int;
  void set(String name, int value) {
    final r = limits[name]!;
    final v = value.clamp(r[0], r[1]);
    switch (name) {
      case 'teachers': teachers = v;
      case 'perClass': perClass = v;
      case 'guardians': guardians = v;
      case 'streams': streams = v;
      case 'subjects': subjects = v;
      case 'terms': terms = v;
      case 'days': days = v;
      case 'assessments': assessments = v;
      case 'fees': fees = v;
      case 'paid': paid = v;
    }
  }

  Json toJson() => {
        'seed': seed, 'teachers': teachers, 'perClass': perClass, 'guardians': guardians, 'streams': streams, 'subjects': subjects,
        'terms': terms, 'days': days, 'assessments': assessments, 'fees': fees, 'paid': paid, 'grades': grades,
        'staff': staff, 'timetable': timetable, 'work': work, 'records': records,
      };
}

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

/// "3 left today", "none left today".
String runsLeftWords(Json limit) {
  final left = (limit['left'] as num?)?.toInt() ?? 0, of = (limit['limit'] as num?)?.toInt() ?? 0;
  return left == 0 ? 'No marking runs left today' : '$left of $of marking runs left today';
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

/// A percent for the Accuracy page: 0.75 -> "75%".
String percent(num v) => '${(v * 100).round()}%';

/// "too strict" or "too generous" for an average difference (given minus expected).
String leaning(num difference) => difference < -0.005 ? 'too strict' : difference > 0.005 ? 'too generous' : 'about right';

/// A person made up by Generate: the server only ever gives them numbers starting with +999.
bool isMadeUp(String? phone) => phone != null && RegExp(r'^\+999\d{8}$').hasMatch(phone);

const unreviewedLabel = 'Not reviewed';
const tuningNote = 'These settings change what marking is asked and how sure it must be. They do not train the model.';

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
    List<String>? grades,
  }) : grades = grades ?? <String>[];

  int seed, teachers, perClass, guardians, streams, subjects, terms, days, assessments, fees, paid;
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
      };
}

/// Plain words for a preview the server sent.
List<String> previewLines(Json p) {
  String n(String key, String one, String many) {
    final v = (p[key] as num?)?.toInt() ?? 0;
    return '$v ${v == 1 ? one : many}';
  }
  return [
    n('teachers', 'teacher', 'teachers'),
    n('classes', 'class', 'classes'),
    n('students', 'student', 'students'),
    n('guardians', 'guardian', 'guardians'),
    n('allocations', 'subject taught', 'subjects taught'),
    n('assessments', 'assessment', 'assessments'),
    n('rows', 'row in all', 'rows in all'),
  ];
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

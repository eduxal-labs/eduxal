// Students out of a file: which column holds what, and what each row says once read. Pure: the page (screens/import_students.dart)
// shows it and sends each student as an ordinary admission.

import 'table_file.dart';

/// What the system keeps about a new student, in the order the page asks for it.
enum StudentField {
  name('Full name', 'The whole name, or the first name when the file splits it', required: true),
  more('Other names', 'A second column of names, added after the first'),
  gender('Gender', 'Boy or girl, M or F, male or female', required: true),
  number('Admission number', 'Without it, the next free numbers are given'),
  born('Date of birth', null),
  learner('Official number', null),
  phone('Student\'s own phone', 'They get an invitation to sign in'),
  lodging('Day or boarding', 'Day or boarder; only where the school has boarding'),
  guardian('Guardian\'s name', null),
  guardianPhone('Guardian\'s phone', 'They get an invitation, as when you add a guardian yourself'),
  kind('Guardian\'s relationship', 'Mother, father, guardian or other'),
  subjects('Optional subjects', 'The names of the optional subjects they take, separated by commas');

  const StudentField(this.label, this.hint, {this.required = false});
  final String label;
  final String? hint;
  final bool required;
}

/// Where a field comes from: a column, or for the gender the same for every row.
sealed class Source {
  const Source();
}

class FromColumn extends Source {
  const FromColumn(this.column);
  final int column;
}

class AllSame extends Source {
  const AllSame(this.value);
  final String value;
}

String _squash(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '');

/// What each heading may be called, without spaces, dots or apostrophes. The best name of a field comes first.
const _names = <StudentField, List<String>>{
  StudentField.guardianPhone: [
    'guardianphone', 'guardiansphone', 'guardianphonenumber', 'guardianphoneno', 'guardiancontact', 'guardiansphonenumber', 'guardianmobile', 'guardiantel', 'guardianno', //
    'parentphone', 'parentsphone', 'parentphonenumber', 'parentphoneno', 'parentcontact', 'parentscontact', 'parentmobile', 'parenttel', 'parentno', //
    'parentguardianphone', 'parentguardiancontact', 'motherphone', 'mothersphone', 'fatherphone', 'fathersphone', 'contactphone', 'emergencycontact',
  ],
  StudentField.guardian: [
    'guardianname', 'guardiansname', 'guardianfullname', 'guardian', 'parentname', 'parentsname', 'parent', 'parentguardianname', 'parentguardian', //
    'mothername', 'mothersname', 'fathername', 'fathersname', 'nextofkin', 'contactname', 'contactperson',
  ],
  StudentField.kind: ['relationship', 'relation', 'guardianrelationship', 'guardiansrelationship', 'parentrelationship', 'guardianrelation', 'guardiankind', 'guardiantype'],
  StudentField.number: [
    'admissionnumber', 'admissionno', 'admno', 'admnumber', 'adm', 'admission', 'regno', 'registrationnumber', 'registrationno', 'studentnumber', 'studentno', 'studentid', 'number', //
  ],
  StudentField.learner: [
    'upi', 'upino', 'upinumber', 'nemisupi', 'nemis', 'nemisno', 'assessmentnumber', 'assessmentno', 'indexnumber', 'indexno', 'learnernumber', 'officialnumber', 'identifier', //
  ],
  StudentField.gender: ['gender', 'sex', 'boygirl', 'mf', 'studentgender', 'jinsia'],
  StudentField.lodging: ['dayorboarding', 'dayboarding', 'dayorboarder', 'dayboarder', 'boardingstatus', 'boarding', 'boarder', 'lodging', 'residence'],
  StudentField.subjects: ['optionalsubjects', 'subjectschosen', 'chosensubjects', 'electives', 'optionals', 'electivesubjects', 'subjectstaken', 'optionalsubject'],
  StudentField.born: ['dateofbirth', 'dob', 'birthdate', 'birthday', 'born', 'studentdob'],
  StudentField.phone: ['studentphone', 'studentsphone', 'studentphonenumber', 'learnerphone', 'studentmobile', 'phone', 'phonenumber', 'phoneno', 'mobile', 'telephone'],
  StudentField.name: [
    'fullname', 'name', 'names', 'studentname', 'studentsname', 'studentnames', 'studentfullname', 'nameofstudent', 'learnername', 'learnersname', 'nameoflearner', //
    'pupilname', 'pupilsname', 'nameofpupil', 'student', 'learner', 'pupil', 'jina', 'firstname', 'givenname', 'forename',
  ],
  StudentField.more: ['lastname', 'surname', 'othernames', 'othername', 'secondname', 'familyname', 'middlename'],
};

/// The columns whose headings say what they hold; the person can change every one.
Map<StudentField, Source> guess(TableFile t) {
  final out = <StudentField, Source>{};
  if (!t.headed) return out;
  final heads = [for (final c in t.columns) _squash(c)];
  final used = <int>{};
  for (final e in _names.entries) {
    for (final n in e.value) {
      final i = heads.indexOf(n);
      if (i < 0 || used.contains(i)) continue;
      out[e.key] = FromColumn(i);
      used.add(i);
      break;
    }
  }
  // "Surname" with no first name beside it is the name itself.
  if (!out.containsKey(StudentField.name)) {
    final only = out.remove(StudentField.more);
    if (only != null) out[StudentField.name] = only;
  }
  return out;
}

/// 0 a boy, 1 a girl, as the school keeps it; null when the word says neither.
int? genderOf(String v) => switch (_squash(v)) {
  'm' || 'male' || 'boy' || 'b' || 'me' || 'mvulana' => 0,
  'f' || 'female' || 'girl' || 'g' || 'ke' || 'msichana' => 1,
  _ => null,
};

/// 1 a boarder, 0 a day scholar; null when the word says neither.
int? lodgingOf(String v) => switch (_squash(v)) {
  'b' || 'boarder' || 'boarders' || 'boarding' || 'boards' || 'yes' => 1,
  'd' || 'day' || 'dayscholar' || 'dayscholars' || 'dayschool' || 'daystudent' || 'no' => 0,
  _ => null,
};

int kindOf(String v) => switch (_squash(v)) {
  'mother' || 'mum' || 'mom' || 'mama' => 0,
  'father' || 'dad' || 'baba' => 1,
  '' || 'guardian' || 'parent' => 2,
  _ => 3,
};

/// An international number, or null. A spreadsheet drops the 0 of 0712…; [prefix] is the country's, such as +254.
String? phoneOf(String v, {String prefix = '+254'}) {
  final first = v.split(RegExp(r'[/,;]| or ')).firstWhere((x) => x.trim().isNotEmpty, orElse: () => '').trim();
  if (RegExp('[a-zA-Z]').hasMatch(first)) return null;
  var d = first.replaceAll(RegExp(r'\D'), '');
  final p = prefix.replaceAll('+', '');
  if (d.startsWith('00')) {
    d = d.substring(2);
  } else if (!first.startsWith('+') && !(d.startsWith(p) && d.length > p.length + 7)) {
    d = '$p${d.replaceFirst(RegExp('^0+'), '')}';
  }
  if (d.startsWith('${p}0')) d = '$p${d.substring(p.length + 1)}'; // +254 0712…
  if (d.startsWith('254') && !RegExp(r'^254[17]\d{8}$').hasMatch(d)) return null;
  return d.length < 10 || d.length > 15 ? null : '+$d';
}

const _months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

/// A date however it was typed. 03/04/2014 is 3 April unless [monthFirst].
DateTime? dateOf(String v, {bool monthFirst = false}) {
  final t = v.trim().toLowerCase();
  DateTime? made(String year, int month, String day) {
    var y = int.parse(year);
    if (y < 100) y += y > DateTime.now().year % 100 ? 1900 : 2000;
    final d = int.parse(day), x = DateTime(y, month, d);
    return month >= 1 && month <= 12 && x.month == month && x.day == d ? x : null;
  }

  int named(String w) => _months.indexWhere(w.startsWith) + 1;
  var m = RegExp(r'^(\d{4})[-/. ](\d{1,2})[-/. ](\d{1,2})(?:[t ].*)?$').firstMatch(t);
  if (m != null) return made(m[1]!, int.parse(m[2]!), m[3]!);
  m = RegExp(r'^(\d{1,2})[-/. ](\d{1,2})[-/. ](\d{4}|\d{2})(?: .*)?$').firstMatch(t);
  if (m != null) return monthFirst ? made(m[3]!, int.parse(m[1]!), m[2]!) : made(m[3]!, int.parse(m[2]!), m[1]!);
  m = RegExp(r'^(\d{1,2})(?:st|nd|rd|th)?[-/. ]*([a-z]{3,9})[-/., ]*(\d{4}|\d{2})$').firstMatch(t);
  if (m != null) return made(m[3]!, named(m[2]!), m[1]!);
  m = RegExp(r'^([a-z]{3,9})[-/. ]*(\d{1,2})(?:st|nd|rd|th)?[-/., ]+(\d{4})$').firstMatch(t);
  return m == null ? null : made(m[3]!, named(m[1]!), m[2]!);
}

/// True when the dates can only be read month first: 03/25/2014 is there and nothing like 25/03/2014.
bool monthsFirst(Iterable<String> values) {
  var second = false;
  for (final v in values) {
    final m = RegExp(r'^(\d{1,2})[-/. ](\d{1,2})[-/. ]\d{2,4}').firstMatch(v.trim());
    if (m == null) continue;
    if (int.parse(m[1]!) > 12) return false;
    if (int.parse(m[2]!) > 12) second = true;
  }
  return second;
}

/// One row of the file as a student.
class ImportRow {
  ImportRow(this.line);

  /// The line of the file.
  final int line;
  String name = '';
  int gender = 0;
  int number = 0;
  int? born;
  String learner = '';
  String? phone;
  String guardian = '';
  String? guardianPhone;
  int kind = 2;

  /// 0 a day scholar, 1 a boarder, null when the file does not say.
  int? lodging;

  /// The names of the optional subjects in the file (matched to the grade's subjects when added).
  List<String> subjects = const [];

  /// Why it is left out; empty when it can be added.
  final problems = <String>[];

  /// Added all the same, without these parts.
  final notes = <String>[];
  bool get ready => problems.isEmpty;
}

/// Reads every row. [taken] holds the admission numbers in use with whose they are, [here] the names already in the class,
/// [learners] the official numbers in use; [checkLearner] says what is wrong with an official number.
List<ImportRow> readStudents(
  TableFile t,
  Map<StudentField, Source> from, {
  required Map<int, String> taken,
  Set<String> here = const {},
  Set<String> learners = const {},
  String? Function(String)? checkLearner,
  String prefix = '+254',
}) {
  final today = DateTime.now();
  final born = from[StudentField.born];
  final monthFirst = born is FromColumn && monthsFirst(t.rows.map((r) => r[born.column]));
  final numbers = <int, int>{}, official = <String>{}, seen = <String, int>{};
  final names = {for (final n in here) _squash(n)};
  final out = <ImportRow>[];
  for (final (i, cells) in t.rows.indexed) {
    String get(StudentField f) => switch (from[f]) {
      FromColumn(:final column) => cells[column],
      AllSame(:final value) => value,
      null => '',
    };
    final r = ImportRow(t.lineOf(i));
    r.name = [get(StudentField.name), get(StudentField.more)].where((x) => x.isNotEmpty).join(' ');
    // A row with nothing we use (a signature line at the bottom) is no student.
    if (StudentField.values.every((f) => from[f] is! FromColumn || get(f).isEmpty)) continue;
    if (r.name.isEmpty) {
      r.problems.add('No name');
    } else if (r.name.length > 200) {
      r.problems.add('The name is too long');
    } else if (!RegExp(r'\p{L}', unicode: true).hasMatch(r.name)) {
      r.problems.add('"${r.name}" is not a name');
    }
    final g = get(StudentField.gender), gender = genderOf(g);
    if (gender == null) {
      r.problems.add(g.isEmpty ? 'No gender' : 'Gender "$g" is not boy or girl');
    } else {
      r.gender = gender;
    }
    final n = get(StudentField.number);
    if (n.isNotEmpty) {
      // "ADM 1023" is 1023; "1023/2026" could be either, so the person decides.
      final parts = RegExp(r'\d+').allMatches(n).toList();
      final v = parts.length == 1 ? int.tryParse(parts.single[0]!) ?? 0 : 0;
      if (v < 1 || v > 99999) {
        r.problems.add('Admission number "$n" is not a whole number from 1 to 99999');
      } else if (taken.containsKey(v)) {
        r.problems.add('Admission number $v belongs to ${taken[v]}');
      } else if (numbers.containsKey(v)) {
        r.problems.add('Admission number $v is also on line ${numbers[v]}');
      } else {
        r.number = v;
        numbers[v] = r.line;
      }
    }
    final b = get(StudentField.born);
    if (b.isNotEmpty) {
      final d = dateOf(b, monthFirst: monthFirst);
      if (d == null || d.isAfter(today) || d.year < today.year - 100) {
        r.notes.add('Date of birth "$b" was not understood');
      } else {
        r.born = d.millisecondsSinceEpoch;
      }
    }
    final l = get(StudentField.learner);
    if (l.isNotEmpty) {
      final bad = checkLearner?.call(l);
      if (bad != null) {
        r.notes.add(bad);
      } else if (learners.contains(l) || !official.add(l)) {
        r.problems.add('Another student has the official number $l');
      } else {
        r.learner = l;
      }
    }
    final p = get(StudentField.phone);
    if (p.isNotEmpty) {
      r.phone = phoneOf(p, prefix: prefix);
      if (r.phone == null) r.notes.add('Student\'s phone "$p" was not understood');
    }
    final lg = get(StudentField.lodging);
    if (lg.isNotEmpty) {
      r.lodging = lodgingOf(lg);
      if (r.lodging == null) r.notes.add('Day or boarding "$lg" was not understood');
    }
    r.subjects = [for (final x in get(StudentField.subjects).split(RegExp(r'[,;/\n]'))) if (x.trim().isNotEmpty) x.trim()];
    r.guardian = get(StudentField.guardian);
    r.kind = kindOf(get(StudentField.kind));
    final gp = get(StudentField.guardianPhone);
    if (gp.isNotEmpty) {
      r.guardianPhone = phoneOf(gp, prefix: prefix);
      if (r.guardianPhone == null) {
        r.notes.add('Guardian\'s phone "$gp" was not understood, so no guardian is added');
      } else if (r.guardianPhone == r.phone) {
        r.phone = null;
        r.notes.add('Both phones are the same, so only the guardian gets it');
      }
    } else if (r.guardian.isNotEmpty) {
      r.notes.add('No phone for the guardian, so no guardian is added');
    }
    // The same file added twice must not make everyone twice.
    final key = _squash(r.name);
    if (key.isNotEmpty && r.ready) {
      if (names.contains(key)) {
        r.problems.add('Already in this class');
      } else if (r.number == 0 && seen.containsKey(key)) {
        r.problems.add('The same name is on line ${seen[key]}. Add an admission number to tell them apart');
      } else {
        seen[key] = r.line;
      }
    }
    out.add(r);
  }
  // Those without a number get the next free ones, in the order of the file.
  var next = [0, ...taken.keys, ...numbers.keys].reduce((a, b) => a > b ? a : b) + 1;
  for (final r in out) {
    if (r.ready && r.number == 0) r.number = next++;
    if (r.ready && r.number > 99999) r.problems.add('Admission numbers above 99999 are not possible');
  }
  return out;
}

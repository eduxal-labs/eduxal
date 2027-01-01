// Students out of a file: which column holds what, and what each row says once read. Pure: the page (screens/import_students.dart)
// shows it and sends each student as an ordinary admission, with the guardians the file names.

import 'guardian_headings.dart';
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
  guardian('Guardian\'s name', 'Without one, the guardian is named after the student'),
  guardianPhone('Guardian\'s phone', 'They get an invitation, as when you add a guardian yourself'),
  guardianPhone2('Second guardian\'s phone', 'A second person to call, with no name of their own'),
  motherName('Mother\'s name', null),
  motherPhone('Mother\'s phone', null),
  fatherName('Father\'s name', null),
  fatherPhone('Father\'s phone', null),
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

/// The heading words that say what a column is, for the fields that are not guardians' (those come from [roleOfHeading]).
/// The best name of a field comes first.
const _names = <StudentField, List<String>>{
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
  StudentField.phone: ['studentphone', 'studentsphone', 'studentphonenumber', 'learnerphone', 'studentmobile', 'studentcell'],
  StudentField.name: [
    'fullname', 'name', 'names', 'studentname', 'studentsname', 'studentnames', 'studentfullname', 'nameofstudent', 'learnername', 'learnersname', 'nameoflearner', //
    'pupilname', 'pupilsname', 'nameofpupil', 'student', 'learner', 'pupil', 'jina', 'firstname', 'givenname', 'forename',
  ],
  StudentField.more: ['lastname', 'surname', 'othernames', 'othername', 'secondname', 'familyname', 'middlename'],
};

/// What [guess] worked out, with what the person should check: which column was taken as a guardian's number, and why.
class Guess {
  const Guess(this.from, this.notes);
  final Map<StudentField, Source> from;
  final List<String> notes;
}

/// The columns whose headings or values say what they hold; the person can change every one.
Map<StudentField, Source> guess(TableFile t) => guessing(t).from;

Guess guessing(TableFile t) {
  final out = <StudentField, Source>{};
  final notes = <String>[];
  final used = <int>{};
  bool has(StudentField f) => out.containsKey(f);
  void take(StudentField f, int i) {
    out[f] = FromColumn(i);
    used.add(i);
  }

  if (t.headed) {
    final heads = [for (final c in t.columns) _squash(c)];
    for (final e in _names.entries) {
      for (final n in e.value) {
        final i = heads.indexOf(n);
        if (i < 0 || used.contains(i)) continue;
        take(e.key, i);
        break;
      }
    }
    // "Surname" with no first name beside it is the name itself.
    if (!has(StudentField.name)) {
      final only = out.remove(StudentField.more);
      if (only != null) out[StudentField.name] = only;
    }
    // Guardians and phones: what each heading says, in column order, the columns that say whose they are first.
    final roles = [for (final c in t.columns) roleOfHeading(c)];
    for (var i = 0; i < roles.length; i++) {
      if (used.contains(i)) continue;
      switch (roles[i]) {
        case HeadRole.guardianName when !has(StudentField.guardian):
          take(StudentField.guardian, i);
        case HeadRole.guardianPhone when !has(StudentField.guardianPhone):
          take(StudentField.guardianPhone, i);
        case HeadRole.guardianPhone when !has(StudentField.guardianPhone2):
          take(StudentField.guardianPhone2, i);
        case HeadRole.motherName when !has(StudentField.motherName):
          take(StudentField.motherName, i);
        case HeadRole.motherPhone when !has(StudentField.motherPhone):
          take(StudentField.motherPhone, i);
        case HeadRole.fatherName when !has(StudentField.fatherName):
          take(StudentField.fatherName, i);
        case HeadRole.fatherPhone when !has(StudentField.fatherPhone):
          take(StudentField.fatherPhone, i);
        case HeadRole.studentPhone when !has(StudentField.phone):
          take(StudentField.phone, i);
        case HeadRole.relation when !has(StudentField.kind):
          take(StudentField.kind, i);
        default:
          break;
      }
    }
    // A plain phone column ("Phone", "Tel", "Contact") is the guardian's, unless another column says whose the number is.
    final someoneElses = has(StudentField.guardianPhone) || has(StudentField.motherPhone) || has(StudentField.fatherPhone);
    for (var i = 0; i < roles.length; i++) {
      if (used.contains(i) || roles[i] != HeadRole.plainPhone) continue;
      final heading = t.columns[i];
      if (someoneElses) {
        if (!has(StudentField.phone)) {
          take(StudentField.phone, i);
          notes.add('"$heading" is taken as the student\'s own phone, because another column holds the guardian\'s');
        }
      } else if (!has(StudentField.guardianPhone)) {
        take(StudentField.guardianPhone, i);
        notes.add('"$heading" is taken as the guardian\'s phone, as its heading does not say whose it is');
      } else if (!has(StudentField.guardianPhone2)) {
        take(StudentField.guardianPhone2, i);
        notes.add('"$heading" is taken as a second guardian\'s phone');
      }
    }
  }
  // With no helpful heading, or none at all, a column most of whose cells are phone numbers is a guardian's.
  for (var i = 0; i < t.width; i++) {
    if (used.contains(i) || !_mostlyPhones(t, i)) continue;
    final heading = t.columns[i];
    if (!has(StudentField.guardianPhone)) {
      take(StudentField.guardianPhone, i);
      notes.add('"$heading" is taken as the guardian\'s phone, as most of its values are phone numbers');
    } else if (!has(StudentField.guardianPhone2)) {
      take(StudentField.guardianPhone2, i);
      notes.add('"$heading" is taken as a second guardian\'s phone, as most of its values are phone numbers');
    }
  }
  return Guess(out, notes);
}

bool _mostlyPhones(TableFile t, int column) {
  var filled = 0, phones = 0;
  for (final r in t.rows.take(200)) {
    final v = r[column].trim();
    if (v.isEmpty) continue;
    filled++;
    if (phonesOf(v).isNotEmpty) phones++;
  }
  return filled > 0 && phones * 5 >= filled * 3;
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

/// 0 mother, 1 father, 2 guardian (also when the file does not say), 3 other.
int kindOf(String v) => switch (_squash(v)) {
  'mother' || 'mum' || 'mom' || 'mama' => 0,
  'father' || 'dad' || 'baba' => 1,
  '' || 'guardian' || 'parent' => 2,
  _ => 3,
};

/// The phone numbers in a cell, in order: "0712 345 678 / 0733 000 111" is two. A spreadsheet's changed forms read too:
/// 712345678, 712345678.0 and 7.12345678E8. A number is the country's [prefix] when the file drops the 0 of 0712…
List<String> phonesOf(String v, {String prefix = '+254'}) {
  final s = v.trim();
  final out = <String>[];
  final pieces = RegExp(r'^\+?\d+(\.\d+)?[eE]\+?\d+$').hasMatch(s) ? [s] : s.split(RegExp(r'[/,;|&\n]| and | or ', caseSensitive: false));
  for (final piece in pieces) {
    var p = piece.trim();
    if (p.isEmpty) continue;
    p = _plainNumber(p);
    final whole = RegExp(r'^\+?[\d\s().-]+$').hasMatch(p) ? p : RegExp(r'\+?\d[\d\s().-]*\d').firstMatch(p)?.group(0) ?? '';
    final n = whole.isEmpty ? null : _oneNumber(whole, prefix);
    if (n != null) out.add(n);
  }
  return out;
}

/// "7.12345678E8" and "712345678.0" as the digits a person would have typed.
String _plainNumber(String p) {
  final e = RegExp(r'^(\+?)(\d+(?:\.\d+)?)[eE]\+?(\d+)$').firstMatch(p);
  if (e != null) {
    final value = double.tryParse('${e[2]}E${e[3]}');
    if (value != null && value < 1e15) return '${e[1]}${value.round()}';
  }
  return p.replaceFirst(RegExp(r'\.0+$'), '');
}

String? _oneNumber(String first, String prefix) {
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

/// The first phone number in a cell, or null. See [phonesOf].
String? phoneOf(String v, {String prefix = '+254'}) {
  final all = phonesOf(v, prefix: prefix);
  return all.isEmpty ? null : all.first;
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

/// A guardian a row brings: the number, the name the file gives (empty when none), and how the student's guardian is related.
class GuardianOf {
  GuardianOf({required this.phone, required this.name, required this.kind, required this.ordinal, required this.column});

  final String phone;

  /// The name the file gives; empty when it gives none. [resolve] fills in the name the school will use.
  String name;

  /// 0 mother, 1 father, 2 guardian, 3 other.
  final int kind;

  /// 0 for the first guardian of a row, 1 for a second one ("Yusuf's second guardian" when made up).
  final int ordinal;

  /// The heading of the column the number came from.
  final String column;

  /// The name is made up from the student's name (and not given by the file or by the school).
  bool madeUp = false;

  /// A person the school already has, with this number.
  bool known = false;

  /// The names of the other students of this file on the same number.
  List<String> also = const [];
}

/// A student the school already has, for a row that matches one: the same admission number and name, or the same name in this class.
class KnownStudent {
  const KnownStudent({required this.id, required this.name, this.number, this.inClass = false, this.guardianPhones = const {}});
  final String id;
  final String name;
  final int? number;

  /// In the class the file is for.
  final bool inClass;

  /// The numbers of the guardians the student has already.
  final Set<String> guardianPhones;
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
  int? lodging;

  /// The names of the optional subjects in the file (matched to the grade's subjects when added).
  List<String> subjects = const [];

  /// The guardians this row brings, each with its number.
  final guardians = <GuardianOf>[];

  /// Numbers in the row that could not be read, each with why.
  final unread = <String>[];

  /// The id of the student the school already has, when this row is one: the row then only adds the guardians it brings.
  String? existing;

  /// Why it is left out; empty when it can be added.
  final problems = <String>[];

  /// Added all the same, without these parts.
  final notes = <String>[];
  bool get ready => problems.isEmpty;
  bool get addsOnly => existing != null;
}

/// Reads every row. [taken] holds the admission numbers in use with whose they are, [here] the names already in the class,
/// [learners] the official numbers in use; [checkLearner] says what is wrong with an official number. [known] are the students the
/// school has (a row that is one of them adds its guardians only), [people] the phones of the people the school has, with their names.
List<ImportRow> readStudents(
  TableFile t,
  Map<StudentField, Source> from, {
  required Map<int, String> taken,
  Set<String> here = const {},
  Set<String> learners = const {},
  String? Function(String)? checkLearner,
  String prefix = '+254',
  List<KnownStudent> known = const [],
  Map<String, String> people = const {},
}) {
  final today = DateTime.now();
  final born = from[StudentField.born];
  final monthFirst = born is FromColumn && monthsFirst(t.rows.map((r) => r[born.column]));
  final numbers = <int, int>{}, official = <String>{}, seen = <String, int>{};
  final names = {for (final n in here) _squash(n)};
  final out = <ImportRow>[];
  String heading(StudentField f) => switch (from[f]) {
    FromColumn(:final column) => t.columns[column],
    _ => '',
  };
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
    final key = _squash(r.name);
    // A student the school already has: same admission number and name, or the same name in this class.
    final v = _admissionNumber(get(StudentField.number));
    KnownStudent? match;
    if (key.isNotEmpty) {
      for (final k in known) {
        if (v != null && k.number == v && _squash(k.name) == key) {
          match = k;
          break;
        }
      }
      for (final k in known) {
        if (k.inClass && _squash(k.name) == key) {
          match ??= k;
          break;
        }
      }
    }
    if (r.name.isEmpty) {
      r.problems.add('No name');
    } else if (r.name.length > 200) {
      r.problems.add('The name is too long');
    } else if (!RegExp(r'\p{L}', unicode: true).hasMatch(r.name)) {
      r.problems.add('"${r.name}" is not a name');
    }
    if (match != null) {
      r.existing = match.id;
      r.number = match.number ?? 0;
    } else {
      final g = get(StudentField.gender), gender = genderOf(g);
      if (gender == null) {
        r.problems.add(g.isEmpty ? 'No gender' : 'Gender "$g" is not boy or girl');
      } else {
        r.gender = gender;
      }
      final n = get(StudentField.number);
      if (n.isNotEmpty) {
        // "ADM 1023" is 1023; "1023/2026" could be either, so the person decides.
        if (v == null) {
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
      final lg = get(StudentField.lodging);
      if (lg.isNotEmpty) {
        r.lodging = lodgingOf(lg);
        if (r.lodging == null) r.notes.add('Day or boarding "$lg" was not understood');
      }
      if (key.isNotEmpty && r.ready) {
        if (names.contains(key)) {
          r.problems.add('Already in this class');
        } else if (r.number == 0 && seen.containsKey(key)) {
          r.problems.add('The same name is on line ${seen[key]}. Add an admission number to tell them apart');
        } else {
          seen[key] = r.line;
        }
      }
    }
    final p = get(StudentField.phone);
    if (p.isNotEmpty && match == null) {
      r.phone = phoneOf(p, prefix: prefix);
      if (r.phone == null) r.notes.add('Student\'s phone "$p" was not understood');
    }
    r.subjects = match == null ? [for (final x in get(StudentField.subjects).split(RegExp(r'[,;/\n]'))) if (x.trim().isNotEmpty) x.trim()] : const [];
    _guardiansOf(r, get, heading, kindOf(get(StudentField.kind)), prefix);
    // The guardians a student has already are not added again; a row with nothing new to add is left out.
    if (match != null) {
      final had = r.guardians.length;
      r.guardians.removeWhere((g) => match!.guardianPhones.contains(g.phone));
      if (r.guardians.isEmpty && r.problems.isEmpty) {
        r.problems.add(had > 0 ? 'Already has this guardian' : 'Already in the school');
      }
    }
    out.add(r);
  }
  // Those without a number get the next free ones, in the order of the file.
  var next = [0, ...taken.keys, ...numbers.keys].reduce((a, b) => a > b ? a : b) + 1;
  for (final r in out) {
    if (r.ready && r.existing == null && r.number == 0) r.number = next++;
    if (r.ready && r.existing == null && r.number > 99999) r.problems.add('Admission numbers above 99999 are not possible');
  }
  _resolveGuardians(out, people);
  return out;
}

/// A whole admission number from a cell, or null: "ADM 1023" is 1023, and a cell with two numbers is none.
int? _admissionNumber(String n) {
  if (n.isEmpty) return null;
  final parts = RegExp(r'\d+').allMatches(n).toList();
  final v = parts.length == 1 ? int.tryParse(parts.single[0]!) ?? 0 : 0;
  return v < 1 || v > 99999 ? null : v;
}

/// The guardians of one row: a mother, a father, the guardian, a second guardian's column; several numbers in one cell are several
/// guardians, the first the main one. The student's own number is never also a guardian.
void _guardiansOf(ImportRow r, String Function(StudentField) get, String Function(StudentField) heading, int kind, String prefix) {
  final slots = <(String name, int kind, StudentField cell)>[
    (get(StudentField.motherName), 0, StudentField.motherPhone),
    (get(StudentField.fatherName), 1, StudentField.fatherPhone),
    (get(StudentField.guardian), kind, StudentField.guardianPhone),
    ('', 2, StudentField.guardianPhone2),
  ];
  for (final (name, k, cell) in slots) {
    final value = get(cell);
    if (value.isEmpty) {
      if (name.isNotEmpty) r.notes.add('No phone for $name, so no guardian is added');
      continue;
    }
    final numbers = phonesOf(value, prefix: prefix);
    if (numbers.isEmpty) {
      r.unread.add('"$value" in "${heading(cell)}" is not a phone number, so no guardian is added from it');
      continue;
    }
    for (final (j, p) in numbers.indexed) {
      if (p == r.phone) {
        r.notes.add('That number is the student\'s own, so no guardian is added from it');
        continue;
      }
      if (r.guardians.any((g) => g.phone == p)) continue;
      // Several numbers in one cell: the first takes the column's name, the others are second guardians.
      final ordinal = r.guardians.length;
      r.guardians.add(GuardianOf(phone: p, name: j == 0 ? name : '', kind: j == 0 ? k : 2, ordinal: ordinal, column: heading(cell)));
    }
  }
}

/// Makes each guardian's name, from the file, from the school or made up, and lists the other students on the same number.
/// Only rows that will be added count: a left out row brings no guardian.
void _resolveGuardians(List<ImportRow> rows, Map<String, String> people) {
  final first = <String, ImportRow>{}, firstOrdinal = <String, int>{}, real = <String, String>{}, sharing = <String, List<ImportRow>>{};
  for (final r in rows) {
    if (!r.ready) continue;
    for (final g in r.guardians) {
      first.putIfAbsent(g.phone, () => r);
      firstOrdinal.putIfAbsent(g.phone, () => g.ordinal);
      if (g.name.isNotEmpty) real.putIfAbsent(g.phone, () => g.name);
      (sharing[g.phone] ??= []).add(r);
    }
  }
  for (final r in rows) {
    if (!r.ready) continue;
    for (final g in r.guardians) {
      final school = people[g.phone], given = real[g.phone];
      if (school != null && !_madeUp(school)) {
        g.name = school;
        g.known = true;
      } else if (school != null) {
        // The school's copy is made up: a real name from the file replaces it, otherwise it stays.
        g.name = given ?? school;
        g.known = true;
        g.madeUp = given == null;
      } else if (given != null) {
        g.name = given;
      } else {
        g.name = madeUpName(first[g.phone]!.name, firstOrdinal[g.phone]!);
        g.madeUp = true;
      }
      g.also = [for (final o in sharing[g.phone]!) if (!identical(o, r)) o.name];
    }
  }
}

bool _madeUp(String name) => RegExp(r"'s (second )?guardian$").hasMatch(name);

/// "Yusuf's guardian" after the student's first name; a second guardian of the row is "Yusuf's second guardian". A name that ends in s
/// takes the same form.
String madeUpName(String student, [int ordinal = 0]) {
  final first = student.trim().split(RegExp(r'\s+')).first;
  const words = ['', 'second ', 'third ', 'fourth ', 'fifth '];
  return "$first's ${words[ordinal.clamp(0, words.length - 1)]}guardian";
}

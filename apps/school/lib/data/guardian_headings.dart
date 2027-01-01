// What a column heading says about a guardian or a student, read word by word: in any order, with dots, slashes, brackets and
// plurals or possessives ("Parent/Guardian Tel. No.", "Mobile (Parent)", "Simu ya mzazi"). Pure Dart; the import reads the result.

/// What a column holds, as far as its heading says.
enum HeadRole { none, guardianName, guardianPhone, motherName, motherPhone, fatherName, fatherPhone, studentPhone, plainPhone, relation }

const _guardianWords = {'guardian', 'parent', 'mother', 'mum', 'mom', 'mama', 'father', 'dad', 'baba', 'mzazi', 'mlezi', 'kin', 'sponsor'};
const _motherWords = {'mother', 'mum', 'mom', 'mama'};
const _fatherWords = {'father', 'dad', 'baba'};
const _studentWords = {'student', 'learner', 'pupil', 'child', 'mwanafunzi'};
const _phoneWords = {'phone', 'tel', 'telephone', 'mobile', 'cell', 'cellphone', 'whatsapp', 'simu', 'msisdn', 'contact'};

/// Numbers the heading says only with a guardian ("Parent No.") or with a phone word; "No" alone is not a phone.
const _weakPhoneWords = {'no', 'number', 'num', 'digit'};
const _nameWords = {'name', 'person'};
const _relationWords = {'relationship', 'relation', 'relative'};

/// One word, without its plural: "parents" is "parent", "phones" is "phone". Short words and "ss" endings stay as they are.
String _singular(String w) => w.length > 3 && w.endsWith('s') && !w.endsWith('ss') ? w.substring(0, w.length - 1) : w;

/// The words of a heading, made of letters only.
Set<String> headingWords(String heading) => {
  for (final m in RegExp('[a-z]+').allMatches(heading.toLowerCase())) _singular(m[0]!),
}..removeWhere((w) => w.length < 2);

/// What a heading says. [none] when it says nothing about a guardian, a student or a phone.
HeadRole roleOfHeading(String heading) {
  final w = headingWords(heading);
  if (w.isEmpty) return HeadRole.none;
  final guardian = w.any(_guardianWords.contains);
  final mother = w.any(_motherWords.contains);
  final father = w.any(_fatherWords.contains);
  final student = w.any(_studentWords.contains);
  final name = w.any(_nameWords.contains);
  final phone = w.any(_phoneWords.contains) || (guardian && w.any(_weakPhoneWords.contains));
  if (w.any(_relationWords.contains)) return HeadRole.relation;
  // "Contact person" and "Parent name" are names, not numbers.
  if (phone && !name) {
    if (guardian) return mother ? HeadRole.motherPhone : father ? HeadRole.fatherPhone : HeadRole.guardianPhone;
    if (student) return HeadRole.studentPhone;
    return HeadRole.plainPhone;
  }
  if (guardian) return mother ? HeadRole.motherName : father ? HeadRole.fatherName : HeadRole.guardianName;
  return HeadRole.none;
}

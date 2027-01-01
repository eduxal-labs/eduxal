// Students out of a file: Excel, Word, CSV and JSON lists as schools write them, what each row becomes, and what is refused.
// The guardians a file names: which column is whose phone, the numbers in all their forms, one guardian per number, made-up names.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:eduxal_school/data/guardian_headings.dart';
import 'package:eduxal_school/data/student_import.dart';
import 'package:eduxal_school/data/table_file.dart';
import 'package:flutter_test/flutter_test.dart';

TableFile text(String t, [String name = 'list.csv']) => TableFile.read(Uint8List.fromList(utf8.encode(t)), name);
TableFile file(String name) => TableFile.read(File('test/support/$name').readAsBytesSync(), name);
List<ImportRow> read(
  TableFile t, {
  Map<int, String> taken = const {},
  Set<String> here = const {},
  Map<StudentField, Source>? from,
  List<KnownStudent> known = const [],
  Map<String, String> people = const {},
}) => readStudents(t, from ?? guess(t), taken: taken, here: here, known: known, people: people);
DateTime? day(ImportRow r) => r.born == null ? null : DateTime.fromMillisecondsSinceEpoch(r.born!);
int colOf(Source? s) => (s as FromColumn).column;

/// The guardians of a row as (name, phone, kind) for the expectations.
List<(String, String, int)> guardiansOf(ImportRow r) => [for (final g in r.guardians) (g.name, g.phone, g.kind)];

void main() {
  test('day or boarding: the usual words are read; a column "Day scholar" with yes in it is never taken for boarders', () {
    expect([for (final w in ['Boarder', 'DAY', 'day scholar', 'boarding', 'what']) lodgingOf(w)], [1, 0, 0, 1, null]);
    expect(guess(text('Name,Day scholar\nAmina Ali,yes\nBrian Kip,no\n')), isNot(contains(StudentField.lodging)));
  });

  test('Excel: a cover sheet and a title above the headings are passed over; dates and phones are read', () {
    final t = file('class_list.xlsx');
    expect(t.columns, ['Adm No.', 'Student Name', 'Sex', 'D.O.B', 'Parent / Guardian', 'Parent Phone']);
    final r = read(t);
    expect([for (final x in r) (x.name, x.number, x.gender)], [('Amina Wanjiru', 1023, 1), ('Brian Otieno', 1024, 0), ('Chege Mwangi', 1025, 0)]);
    expect([for (final x in r) day(x)], [DateTime(2014, 3, 12), DateTime(2013, 11, 3), DateTime(2014, 4, 3)]);
    expect([for (final x in r) guardiansOf(x).single.$2], ['+254712345678', '+254722000111', '+254733000222']);
    expect(r.every((x) => x.ready), isTrue);
  });

  test('Word: the table is read, and a name in two columns is put together', () {
    final t = file('class_list.docx');
    final r = read(t);
    expect([for (final x in r) (x.name, x.gender, x.learner, x.number)], [('Amina Ali', 1, 'AB12', 1), ('Brian Kip', 0, 'AB13', 2)]);
  });

  test('CSV: quotes, semicolons, Windows letters and a mark at the start', () {
    final t = text('\uFEFFName;Gender;Address\r\n"Ali; Amina";F;"Plot 4\r\nNairobi"\r\n"Kip ""KK"" Brian";M;\r\n');
    expect([for (final x in read(t)) x.name], ['Ali; Amina', 'Kip "KK" Brian']);
    expect(TableFile.read(Uint8List.fromList(latin1.encode('Name,Sex\nRenée,F\n')), 'x.csv').rows.first.first, 'Renée');
  });

  test('JSON: a list inside, with the guardian as a record of its own', () {
    final t = text('{"school":"X","students":[{"name":"Amina","gender":"female","guardian":{"name":"Grace","phone":"0712345678"}},{"name":"Brian","gender":"male","adm":7}]}', 'x.json');
    final r = read(t);
    expect((r[0].name, r[0].number), ('Amina', 8));
    expect(guardiansOf(r[0]), [('Grace', '+254712345678', 2)]);
    expect((r[1].name, r[1].number), ('Brian', 7));
    expect(r[1].guardians, isEmpty);
  });

  test('a list with no headings: the person says which column is which', () {
    final t = text('Amina Ali,F\nBrian Kip,M\n')..headed = false;
    expect(t.columns, ['Column 1', 'Column 2']);
    expect(guess(t), isEmpty);
    expect(read(t, from: const {StudentField.name: FromColumn(0), StudentField.gender: AllSame('girl')}).map((x) => (x.name, x.gender, x.line)), [('Amina Ali', 1, 1), ('Brian Kip', 1, 2)]);
  });

  test('what cannot be added says why, and numbers are given to the rest', () {
    final r = read(
      text('Adm,Name,Gender\n5,Taken Number,F\n9,First,F\n9,Same Number,M\nADM 12,Letters,M\n1/2026,Two Numbers,M\n,No Number,F\n,Here Already,M\n20,Odd Gender,x\n21,,F\n,No Number,M\n'),
      taken: {5: 'Old Student'},
      here: {'here already'},
    );
    expect([for (final x in r) x.ready], [false, true, false, true, false, true, false, false, false, false]);
    expect(r[0].problems.single, contains('Old Student'));
    expect(r[2].problems.single, contains('line 3'));
    expect(r[3].number, 12);
    expect(r[5].number, 22, reason: 'after every number in the file, so a corrected row can still have its own');
    expect(r[6].problems.single, 'Already in this class');
  });

  test('phones, dates and genders as people type them', () {
    expect([for (final p in ['0712345678', '712 345 678', '+254 712-345-678', '254712345678', '+2540712345678', '0112345678', '0712345678/0733000111', '+255712345678', '12345', 'n/a']) phoneOf(p)], [
      '+254712345678', '+254712345678', '+254712345678', '+254712345678', '+254712345678', '+254112345678', '+254712345678', '+255712345678', null, null, //
    ]);
    for (final d in ['2014-03-12', '12/3/2014', '12.03.14', '12 Mar 2014', '12th March 2014', 'March 12, 2014', '2014-03-12T00:00:00Z']) {
      expect(dateOf(d), DateTime(2014, 3, 12), reason: d);
    }
    expect([dateOf('31/02/2014'), dateOf('soon'), dateOf('')], [null, null, null]);
    expect(monthsFirst(['3/4/2014', '3/25/2014']), isTrue);
    expect(monthsFirst(['3/4/2014', '25/3/2014']), isFalse);
    expect([for (final g in ['F', 'girl', 'MALE', 'Boy', '?']) genderOf(g)], [1, 1, 0, 0, null]);
  });

  test('files that are no list are refused with the reason', () {
    String why(List<int> b, String n) {
      try {
        TableFile.read(Uint8List.fromList(b), n);
      } on TableFileError catch (e) {
        return e.message;
      }
      return 'read';
    }

    expect(why([], 'a.csv'), contains('empty'));
    expect(why([0xD0, 0xCF, 0x11, 0xE0, 1], 'a.xls'), contains('Save As'));
    expect(why(utf8.encode('%PDF-1.7'), 'a.pdf'), contains('PDF'));
    expect(why([0x50, 0x4B, 3, 4, 9, 9], 'a.xlsx'), contains('cannot be read'));
    expect(why([1, 0, 2, 0], 'a.bin'), contains('cannot be read'));
    expect(why(utf8.encode('{"a": '), 'a.json'), contains('not complete'));
    expect(why(utf8.encode('{"a": 1}'), 'a.json'), contains('No list'));
  });

  test('a column of optional subjects is read as a list of names', () {
    final t = text('Name,Gender,Optional subjects\nAmina Ali,F,"Music, French"\nBrian Kip,M,\nCarol Wanjiru,F,Art; Music\n');
    expect(guess(t)[StudentField.subjects], isA<FromColumn>());
    final rows = read(t);
    expect(rows.map((r) => r.subjects), [['Music', 'French'], <String>[], ['Art', 'Music']]);
    expect(rows.every((r) => r.ready), isTrue);
  });

  group('the heading says whose a number is', () {
    test('the words of a heading, in any order, with dots, slashes, brackets and plurals', () {
      final guardianPhones = ['Parent/Guardian Tel. No.', 'Mobile (Parent)', 'Simu ya mzazi', "Guardians' phones", 'Next of kin phone', "Father's cell", 'Mother tel', 'PARENT NO', 'Guardian Mobile No'];
      for (final h in guardianPhones) {
        expect(roleOfHeading(h), isIn([HeadRole.guardianPhone, HeadRole.motherPhone, HeadRole.fatherPhone]), reason: h);
      }
      expect(roleOfHeading("Father's cell"), HeadRole.fatherPhone);
      expect(roleOfHeading('Mother tel'), HeadRole.motherPhone);
      expect(roleOfHeading('Next of kin phone'), HeadRole.guardianPhone);
    });

    test('a plain phone column is the guardian\'s; a heading that says student or learner is the student\'s', () {
      expect(roleOfHeading('Phone'), HeadRole.plainPhone);
      expect(roleOfHeading('Tel'), HeadRole.plainPhone);
      expect(roleOfHeading('Contact'), HeadRole.plainPhone);
      expect(roleOfHeading('Mobile'), HeadRole.plainPhone);
      expect(roleOfHeading('Student phone'), HeadRole.studentPhone);
      expect(roleOfHeading('Learner mobile'), HeadRole.studentPhone);
    });

    test('names, relations and the words that say nothing', () {
      expect(roleOfHeading('Parent / Guardian'), HeadRole.guardianName);
      expect(roleOfHeading('Name of parent'), HeadRole.guardianName);
      expect(roleOfHeading('Mother'), HeadRole.motherName);
      expect(roleOfHeading('Relationship'), HeadRole.relation);
      expect(roleOfHeading('No.'), HeadRole.none, reason: 'a "No" alone is no phone');
      expect(roleOfHeading('Adm No.'), HeadRole.none);
      expect(roleOfHeading('Contact person'), HeadRole.none, reason: 'a name, not a number');
    });

    test('a plain phone column is the guardian\'s, and says so', () {
      final t = text('Name,Gender,Phone\nAmina Ali,F,0712345678\n');
      expect(colOf(guess(t)[StudentField.guardianPhone]), 2);
      expect(guess(t), isNot(contains(StudentField.phone)));
      expect(guessing(t).notes.single, contains('"Phone" is taken as the guardian\'s phone'));
    });

    test('with a guardian\'s phone named, a plain phone column is the student\'s', () {
      final t = text('Name,Gender,Phone,Parent Phone\nAmina Ali,F,0700000001,0712345678\n');
      final g = guess(t);
      expect((colOf(g[StudentField.phone]), colOf(g[StudentField.guardianPhone])), (2, 3));
      final r = read(t);
      expect(r.single.phone, '+254700000001');
      expect(guardiansOf(r.single).single.$2, '+254712345678');
    });

    test('mother and father columns give two guardians with the right relation', () {
      final t = text('Name,Gender,Mother name,Mother phone,Father name,Father phone\nAmina Ali,F,Grace Ali,0712345678,Hassan Ali,0722000111\n');
      final r = read(t).single;
      expect(guardiansOf(r), [('Grace Ali', '+254712345678', 0), ('Hassan Ali', '+254722000111', 1)]);
    });

    test('a file with no headings: the column whose cells are phone numbers is the guardian\'s; two such columns are two guardians', () {
      final t = text('Amina Ali,F,0712345678,0733000111\nBrian Kip,M,0722000222,\nCarol Wanjiru,F,0711000333,0700000444\n')..headed = false;
      final g = {...guess(t), StudentField.name: const FromColumn(0), StudentField.gender: const AllSame('girl')};
      expect((colOf(g[StudentField.guardianPhone]), colOf(g[StudentField.guardianPhone2])), (2, 3));
      final r = readStudents(t, g, taken: const {});
      expect([for (final x in r) x.guardians.length], [2, 1, 2]);
      expect(r[0].guardians[1].name, "Amina's second guardian");
    });

    test('a column with a heading nobody knows is taken by its values', () {
      final t = text('Name,Gender,Col X\nAmina Ali,F,0712345678\nBrian Kip,M,0722000222\nCarol Wanjiru,F,0711000333\n');
      expect(colOf(guess(t)[StudentField.guardianPhone]), 2);
      expect(guessing(t).notes.single, contains('most of its values are phone numbers'));
    });
  });

  group('numbers as spreadsheets and people write them', () {
    test('every form reads to one number, and a cell with two numbers gives two', () {
      expect(phonesOf('712345678'), ['+254712345678']);
      expect(phonesOf('7.12345678E8'), ['+254712345678']);
      expect(phonesOf('712345678.0'), ['+254712345678']);
      expect(phonesOf(' 0712 345-678 '), ['+254712345678']);
      expect(phonesOf('Mum 0712345678'), ['+254712345678']);
      expect(phonesOf('0712345678 (Dad)'), ['+254712345678']);
      expect(phonesOf('0712345678 / 0733000111'), ['+254712345678', '+254733000111']);
      expect(phonesOf('0712345678 and 0733000111'), ['+254712345678', '+254733000111']);
      expect(phonesOf('call the office'), isEmpty);
      expect(phonesOf('12345678'), isEmpty, reason: 'an id number is not a phone');
    });

    test('a spreadsheet\'s phone column with the changed numbers is read, and the unreadable ones say why', () {
      final t = text('Name,Gender,Parent Phone\nAmina Ali,F,7.12345678E8\nBrian Kip,M,712345678.0\nCarol Wanjiru,F,call the office\n');
      final r = read(t);
      expect([for (final x in r) guardiansOf(x).isEmpty ? null : guardiansOf(x).single.$2], ['+254712345678', '+254712345678', null]);
      expect(r[2].unread.single, contains('call the office'));
      expect(r[2].ready, isTrue, reason: 'the student is still added, without a guardian');
    });
  });

  group('who the guardian is, and how it is named', () {
    test('no name: the guardian is the student\'s first name with "\'s guardian"; a name ending in s takes the same form', () {
      expect(madeUpName('Yusuf Ali'), "Yusuf's guardian");
      expect(madeUpName('James Kimani'), "James's guardian");
      expect(madeUpName('Yusuf Ali', 1), "Yusuf's second guardian");
      final r = read(text('Name,Gender,Guardian phone\nYusuf Ali,M,0712345678\nJames Kimani,M,0722000111\n'));
      expect([for (final x in r) guardiansOf(x).single.$1], ["Yusuf's guardian", "James's guardian"]);
      expect(r.every((x) => x.guardians.single.madeUp), isTrue);
    });

    test('the file\'s name is used; with a name in any row of the file, it wins over the made-up one', () {
      final r = read(text('Name,Gender,Guardian,Guardian phone\nAmina Ali,F,,0712345678\nBrian Kip,M,Mary Wanjiru,0712345678\n'));
      expect([for (final x in r) guardiansOf(x).single.$1], ['Mary Wanjiru', 'Mary Wanjiru']);
      expect(r.first.guardians.single.madeUp, isFalse);
    });

    test('siblings: one guardian on a number shared by several students, named after the first', () {
      final r = read(text('Name,Gender,Guardian phone\nAmina Ali,F,0712345678\nBrian Kip,M,0712345678\nCarol Wanjiru,F,0733000111\n'));
      expect(r.map((x) => x.guardians.single.phone), ['+254712345678', '+254712345678', '+254733000111']);
      expect(r.first.guardians.single.name, "Amina's guardian");
      expect(r.first.guardians.single.also, ['Brian Kip']);
      expect(r[1].guardians.single.also, ['Amina Ali']);
      expect(r[2].guardians.single.also, isEmpty);
    });

    test('a person the school has already keeps their own name, even when the file gives another', () {
      final r = read(
        text('Name,Gender,Guardian,Guardian phone\nAmina Ali,F,Someone Else,0712345678\n'),
        people: const {'+254712345678': 'Grace Ali'},
      );
      expect(guardiansOf(r.single), [('Grace Ali', '+254712345678', 2)]);
      expect(r.single.guardians.single.known, isTrue);
    });

    test('a made-up name the school has is replaced by the real one the file gives', () {
      final r = read(
        text('Name,Gender,Guardian,Guardian phone\nAmina Ali,F,Grace Ali,0712345678\n'),
        people: const {'+254712345678': "Amina's guardian"},
      );
      expect(r.single.guardians.single.name, 'Grace Ali');
    });

    test('the student\'s own number is never also their guardian, and the row says so', () {
      final r = read(text('Name,Gender,Phone,Guardian phone\nAmina Ali,F,0712345678,0712345678\n'));
      expect(r.single.phone, '+254712345678');
      expect(r.single.guardians, isEmpty);
      expect(r.single.notes.join(' '), contains('student\'s own'));
    });

    test('two mothers\' numbers in one cell, and a guardian with no number is not added', () {
      final r = read(text('Name,Gender,Parent name,Parent phone\nAmina Ali,F,Grace Ali,0712345678 / 0733000111\nBrian Kip,M,Jane Kip,\n'));
      expect(guardiansOf(r[0]), [('Grace Ali', '+254712345678', 2), ("Amina's second guardian", '+254733000111', 2)]);
      expect(r[1].guardians, isEmpty);
      expect(r[1].notes.single, contains('No phone for Jane Kip'));
    });
  });

  group('students the school already has', () {
    final amina = KnownStudent(id: 'a1', name: 'Amina Ali', number: 1023, inClass: true);
    final brian = KnownStudent(id: 'b2', name: 'Brian Kip', number: 1024, inClass: true, guardianPhones: {'+254712345678'});

    test('a row that matches by admission number and name adds only its guardian', () {
      final r = read(
        text('Adm,Name,Gender,Guardian phone\n1023,Amina Ali,F,0722000111\n'),
        taken: {1023: 'Amina Ali'},
        here: {'amina ali'},
        known: [amina],
      );
      expect(r.single.existing, 'a1');
      expect(r.single.addsOnly, isTrue);
      expect(r.single.ready, isTrue);
      expect(guardiansOf(r.single), [("Amina's guardian", '+254722000111', 2)]);
    });

    test('a row matching by the same name in this class (no number) also only adds the guardian', () {
      final r = read(text('Name,Gender,Guardian phone\nAmina Ali,F,0722000111\n'), here: {'amina ali'}, known: [amina]);
      expect(r.single.existing, 'a1');
    });

    test('a guardian the student has already is not added again: the row is left out', () {
      final r = read(text('Adm,Name,Gender,Guardian phone\n1024,Brian Kip,M,0712345678\n'), taken: {1024: 'Brian Kip'}, known: [brian]);
      expect(r.single.ready, isFalse);
      expect(r.single.problems.single, 'Already has this guardian');
    });

    test('a row for a student already in the school with no guardian in it is left out', () {
      final r = read(text('Adm,Name,Gender\n1023,Amina Ali,F\n'), taken: {1023: 'Amina Ali'}, known: [amina]);
      expect(r.single.ready, isFalse);
      expect(r.single.problems.single, 'Already in the school');
    });

    test('an existing student with a gender missing is still matched: only the guardian is added', () {
      final r = read(text('Adm,Name,Gender,Guardian phone\n1023,Amina Ali,,0722000111\n'), taken: {1023: 'Amina Ali'}, known: [amina]);
      expect(r.single.ready, isTrue);
      expect(r.single.addsOnly, isTrue);
    });

    test('a number taken by another student is still refused', () {
      final r = read(text('Adm,Name,Gender,Guardian phone\n1023,Someone Else,M,0722000111\n'), taken: {1023: 'Amina Ali'}, known: [amina]);
      expect(r.single.ready, isFalse);
      expect(r.single.problems.single, contains('belongs to Amina Ali'));
    });
  });

  test('400 rows with guardians read in one go, each number once', () {
    final lines = StringBuffer('Adm,Name,Gender,Parent Phone\n');
    for (var i = 0; i < 400; i++) {
      lines.writeln('${2000 + i},Pupil $i,${i.isEven ? 'F' : 'M'},07${10000000 + i % 300}');
    }
    final r = read(text(lines.toString()));
    expect(r.length, 400);
    expect(r.every((x) => x.ready), isTrue);
    final phones = {for (final x in r) x.guardians.single.phone};
    expect(phones.length, 300, reason: 'siblings share a number: one guardian per number');
  });

  test('the check page can show what each number was read from', () {
    final t = text('Name,Gender,Parent Tel,Mother Phone\nAmina Ali,F,0712345678,0733000111\n');
    expect(guessing(t).notes, isEmpty, reason: 'the headings say whose they are: nothing to check');
    final r = read(t).single;
    expect(r.guardians.map((g) => g.column), ['Mother Phone', 'Parent Tel'], reason: 'mother first, then father, then the guardian');
  });
}

// Students out of a file: Excel, Word, CSV and JSON lists as schools write them, what each row becomes, and what is refused.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:eduxal_school/data/student_import.dart';
import 'package:eduxal_school/data/table_file.dart';
import 'package:flutter_test/flutter_test.dart';

TableFile text(String t, [String name = 'list.csv']) => TableFile.read(Uint8List.fromList(utf8.encode(t)), name);
TableFile file(String name) => TableFile.read(File('test/support/$name').readAsBytesSync(), name);
List<ImportRow> read(TableFile t, {Map<int, String> taken = const {}, Set<String> here = const {}, Map<StudentField, Source>? from}) =>
    readStudents(t, from ?? guess(t), taken: taken, here: here);
DateTime? day(ImportRow r) => r.born == null ? null : DateTime.fromMillisecondsSinceEpoch(r.born!);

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
    expect([for (final x in r) x.guardianPhone], ['+254712345678', '+254722000111', '+254733000222']);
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
    expect((r[0].name, r[0].guardian, r[0].guardianPhone, r[0].number), ('Amina', 'Grace', '+254712345678', 8));
    expect((r[1].name, r[1].number), ('Brian', 7));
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
}

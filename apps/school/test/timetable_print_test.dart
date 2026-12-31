// Printing a timetable: every view and every choice makes a PDF with the pages and the words it should: A4 or A3 on its side, in colour or
// plain, one grade or all grades, one teacher or all teachers; no "Lesson 1"; the joint lesson is named.
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_pdf.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

import 'support/shell_kit.dart';
import 'support/tt_school.dart';

/// Writes the PDF to a folder and reads it back with poppler: its text and its page sizes.
Future<({String text, int pages, String size})> read(WidgetTester t, List<int> bytes) async {
  final dir = Directory.systemTemp.createTempSync('ttprint');
  addTearDown(() => dir.deleteSync(recursive: true));
  final f = File('${dir.path}/t.pdf')..writeAsBytesSync(bytes);
  final text = Process.runSync('pdftotext', ['-layout', f.path, '-']).stdout as String;
  final info = Process.runSync('pdfinfo', [f.path]).stdout as String;
  final pages = int.parse(RegExp(r'Pages:\s+(\d+)').firstMatch(info)!.group(1)!);
  final size = RegExp(r'Page size:\s+([\d.]+) x ([\d.]+)').firstMatch(info)!;
  return (text: text, pages: pages, size: '${double.parse(size.group(1)!).round()}x${double.parse(size.group(2)!).round()}');
}

void main() {
  testWidgets('every view prints: pages, paper size, words, colour and plain', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    Future<Uint8List> make(List<TtSection> sections, {bool colour = true, PdfPageFormat format = PdfPageFormat.a4}) =>
        timetablePdf(b, school: 'Test School', sections: sections, colour: colour, format: format, useFonts: false, compress: false);

    await t.runAsync(() async {
      // Full: one table, all days and classes, on A4 and on A3, sideways both times
      final full = sectionsToPrint(b, kind: TtViewKind.full);
      expect(full.length, 1);
      final a4 = await read(t, await make(full));
      expect(a4.size, '842x595', reason: 'A4 on its side');
      expect(a4.pages, greaterThanOrEqualTo(1));
      for (final w in ['Test School', 'Term 1', 'Monday', 'Friday', 'Form 4', 'Form 3', 'Blue', 'Green', 'Red', 'Mathematics', 'ABC', 'Break']) {
        expect(a4.text, contains(w), reason: 'Full prints $w');
      }
      expect(a4.text.contains('Lesson 1'), isFalse, reason: 'no lesson numbers');
      expect(RegExp(r'\b08:00\b|8:00').hasMatch(a4.text), isTrue, reason: 'times along the top');
      final a3 = await read(t, await make(full, format: PdfPageFormat.a3));
      expect(a3.size, '1191x842', reason: 'A3 on its side');
      expect(a3.pages, lessThanOrEqualTo(a4.pages), reason: 'a bigger sheet needs no more pages');

      // plain and colour carry the same words
      final plain = await read(t, await make(full, colour: false));
      expect(plain.text, a4.text);
      final colour = await make(full, colour: true), mono = await make(full, colour: false);
      expect(String.fromCharCodes(colour).contains(' rg'), isTrue);
      expect(String.fromCharCodes(colour).length != String.fromCharCodes(mono).length, isTrue, reason: 'the two prints differ');

      // Grades: one grade, or every grade a page of its own
      final one = await read(t, await make(sectionsToPrint(b, kind: TtViewKind.grades, grade: hexOf(Ids.form4))));
      expect(one.text, contains('Form 4'));
      expect(one.text.contains('Red'), isFalse, reason: 'Form 3 is not in it');
      final allGrades = await read(t, await make(sectionsToPrint(b, kind: TtViewKind.grades, all: true)));
      expect(allGrades.pages, greaterThanOrEqualTo(2));
      expect(allGrades.text, contains('Form 3'));
      expect(allGrades.text, contains('Form 4'));

      // Teacher: one teacher's week, or one page for every teacher with lessons
      final tom = await read(t, await make(sectionsToPrint(b, kind: TtViewKind.teacher, teacher: hexOf(Ids.tom))));
      expect(tom.text, contains('Tom Odhiambo'));
      expect(tom.text.contains('Ben Kiprop'), isFalse);
      final everyone = await read(t, await make(sectionsToPrint(b, kind: TtViewKind.teacher, all: true)));
      expect(everyone.pages, greaterThanOrEqualTo(b.teachersWithLessons.length));
      for (final n in ['Tom Odhiambo', 'Tina Wanjiru', 'Ben Kiprop', 'Beth Achieng']) {
        expect(everyone.text, contains(n));
      }

      // Subject
      final maths = await read(t, await make(sectionsToPrint(b, kind: TtViewKind.subject, subject: hexOf(Ids.maths))));
      expect(maths.text, contains('Mathematics'));
      expect(maths.text, contains('Mo'), reason: 'the days down the left are two letters on a sheet');
      expect(maths.text, contains('Fr'));
      expect(maths.text, contains('F4'), reason: 'a subject sheet has the classes in the middle of its boxes, as codes');
      expect(maths.pages, greaterThanOrEqualTo(1));
    });
  });
}

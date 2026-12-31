// The report card as a PDF names the type and shows how the marks of a consolidated exam were worked out.
import 'package:eduxal_school/exams/report_parts.dart';
import 'package:eduxal_school/screens/children_data.dart';
import 'package:eduxal_school/screens/report_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('a report card of a consolidated exam: its type, what it is made of and the parts of each mark are in the PDF', () async {
    final kid = Kid('a' * 24, 'Amina Ali', 1042, null, null, 'Grade 7', 'Blue', null, null);
    final r = Report('b' * 24, 'Term 1 result report', 'Term 1', 7375, '', null, null, null, null, 1766000000000, 1766000000000, 'c' * 24, exam: 'd' * 24, type: 2);
    final lines = [ReportLine('Mathematics', 7450, '', '', ''), ReportLine('English', 7300, '', '', '')];
    final parts = [
      const CardPart('Mathematics', ['Opener: 80% × 20%', 'Mid term: 70% × 30%', 'End term: 75% × 50%']),
      const CardPart('English', ['Opener: 60% × 20%', 'End term: 80% × 50%', 'A mark was missing, so the others were scaled up.']),
    ];
    final plain = await reportPdf(school: 'Test School', kid: kid, r: r, lines: lines, att: Attendance(const [], 40));
    final full = await reportPdf(school: 'Test School', kid: kid, r: r, lines: lines, att: Attendance(const [], 40), kindName: 'Consolidated exam', intro: 'Made of Opener (20%), Mid term (30%), End term (50%).', parts: parts);
    expect(String.fromCharCodes(full.take(5)), '%PDF-');
    expect(full.length, greaterThan(plain.length), reason: 'the parts add to the page');
    expect(r.score(7450), '74.5%', reason: 'a type worked out from other exams shows a tenth');
    expect(Report('b' * 24, 'Opener report', 'Term 1', 7450, '', null, null, null, null, null, 0, 'c' * 24).score(7450), '75%', reason: 'a written test is shown whole, as always');
  });
}

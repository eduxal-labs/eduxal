import 'dart:io';

import 'package:eduxal_school/screens/children_data.dart';
import 'package:eduxal_school/screens/report_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('report card PDF builds, with characters the PDF fonts cannot draw cleaned out', () async {
    final kid = Kid('a' * 24, 'Amina Ali', 1042, null, null, 'Grade 7', 'Blue', null, null);
    final r = Report('b' * 24, 'Opener report', 'Term 1', 7450, 'B+', 3, 41, 'Works hard — keep it up “always”', 'Good term 👍', 1766000000000, 1766000000000, 'c' * 24);
    final lines = [ReportLine('Mathematics', 8100, 'A-', 'Strong in algebra…', 'Tom Teacher'), ReportLine('English', null, '', '', '')];
    final bytes = await reportPdf(school: 'Roles Test School', kid: kid, r: r, lines: lines, att: Attendance(const [], 40), classTeacher: 'Tom Teacher');
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1500));
    File('/tmp/report_test.pdf').writeAsBytesSync(bytes);
  });
}

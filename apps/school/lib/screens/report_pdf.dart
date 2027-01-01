// A report card as a PDF (requirements: guardians can keep or print the report card). Built on the
// device from the synced report, so it works offline. Set in the app's own fonts (Inter, Plus
// Jakarta Sans); if they cannot be loaded, the built-in Latin-1 fonts are used and text is cleaned
// of characters they cannot draw.

import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../analytics/pdf.dart' show pdfGradeChip;
import '../ui/kit.dart';
import '../exams/report_parts.dart';
import 'children_data.dart';

bool _unicode = false;
String _latin(String s) => _unicode ? s.replaceAll(RegExp(r'[\u{10000}-\u{10FFFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true), '') : s
    .replaceAll('—', '-')
    .replaceAll('–', '-')
    .replaceAll('’', "'")
    .replaceAll('‘', "'")
    .replaceAll('“', '"')
    .replaceAll('”', '"')
    .replaceAll('…', '...')
    .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

Future<Uint8List> reportPdf({
  required String school,
  required Kid kid,
  required Report r,
  required List<ReportLine> lines,
  required Attendance att,
  String? classTeacher,
  String? kindName,
  String? intro,
  List<CardPart> parts = const [],
}) async {
  final ink = PdfColor.fromInt(0xFF141A4A);
  final muted = PdfColor.fromInt(0xFF6B7280);
  final line = PdfColor.fromInt(0xFFE5E7EB);
  final teal = PdfColor.fromInt(0xFF00897B);
  String pct(int? x) => x == null ? '-' : r.score(x);
  pw.Widget tile(String label, String value, String note, {pw.Widget? big}) => pw.Expanded(
    child: pw.Container(
      margin: const pw.EdgeInsets.symmetric(horizontal: 4),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: line), borderRadius: pw.BorderRadius.circular(8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label.toUpperCase(), style: pw.TextStyle(fontSize: 8, color: muted, letterSpacing: 0.6)),
          pw.SizedBox(height: 4),
          big ?? pw.Text(_latin(value), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: ink)),
          pw.Text(_latin(note), style: pw.TextStyle(fontSize: 8, color: muted)),
        ],
      ),
    ),
  );

  pw.ThemeData? theme;
  try {
    final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
    theme = pw.ThemeData.withFont(base: base, bold: bold);
    _unicode = true;
  } catch (_) {
    _unicode = false;
  }
  final doc = pw.Document(theme: theme, title: _latin('${kid.name} - ${r.title}'), author: _latin(school), creator: 'Eduxal');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      footer: (c) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(_latin('Made with Eduxal on ${DateFormat('d MMM y').format(DateTime.now())}. This report stays live in the app: corrected marks update it.'), style: pw.TextStyle(fontSize: 7.5, color: muted)),
          pw.Text('${c.pageNumber}/${c.pagesCount}', style: pw.TextStyle(fontSize: 7.5, color: muted)),
        ],
      ),
      build: (c) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(_latin(school), style: pw.TextStyle(fontSize: 11, color: teal, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 4),
                  pw.Text(_latin(r.title), style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: ink)),
                  pw.Text(_latin([?kindName, kid.name, kid.cls, if (r.term.isNotEmpty) r.term].join('  ·  ')), style: pw.TextStyle(fontSize: 11, color: muted)),
                  if (intro != null) pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(_latin(intro), style: pw.TextStyle(fontSize: 9.5, color: muted))),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                if (kid.number > 0) pw.Text('Adm. no. ${kid.number}', style: pw.TextStyle(fontSize: 9, color: muted)),
                if (kid.official case (final label, final value)) pw.Text('$label $value', style: pw.TextStyle(fontSize: 9, color: muted)),
                if (r.published != null) pw.Text('Published ${DateFormat('d MMM y').format(DateTime.fromMillisecondsSinceEpoch(r.published!))}', style: pw.TextStyle(fontSize: 9, color: muted)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Divider(color: line),
        pw.SizedBox(height: 10),
        pw.Row(
          children: [
            tile('Mean', r.meanText.replaceAll('—', '-'), 'Overall'),
            tile('Grade', r.band.isEmpty ? '-' : r.band, 'Overall', big: r.band.isEmpty ? null : pw.Align(alignment: pw.Alignment.centerLeft, child: pdfGradeChip(r.band, r.bandSwatch, size: 16))),
            tile('Position', r.rank == null ? '-' : '${r.rank} of ${r.cohort ?? '-'}', r.rank == null ? 'Not ranked' : 'In ${kid.cls}'),
            tile('Attendance', '${att.pct}%', att.absent == 0 ? 'No days absent' : '${att.absent} ${att.absent == 1 ? 'day' : 'days'} absent'),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.TableHelper.fromTextArray(
          headers: const ['Subject', 'Score', 'Grade', 'Teacher', 'Comment'],
          data: [
            for (final l in lines) [_latin(l.subject), pct(l.score), l.band.isEmpty ? '' : pdfGradeChip(_latin(l.band), l.swatch, size: 8.5), _latin(l.teacher), _latin(l.comment)],
          ],
          border: pw.TableBorder(horizontalInside: pw.BorderSide(color: line), bottom: pw.BorderSide(color: line)),
          headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: muted),
          headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF5F6F8)),
          cellStyle: pw.TextStyle(fontSize: 9.5, color: ink),
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          columnWidths: {0: const pw.FlexColumnWidth(2.2), 1: const pw.FlexColumnWidth(0.9), 2: const pw.FlexColumnWidth(0.9), 3: const pw.FlexColumnWidth(1.8), 4: const pw.FlexColumnWidth(4)},
          cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight, 2: pw.Alignment.center, 3: pw.Alignment.centerLeft, 4: pw.Alignment.centerLeft},
          headerAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerRight, 2: pw.Alignment.center, 3: pw.Alignment.centerLeft, 4: pw.Alignment.centerLeft},
        ),
        if (lines.isEmpty) pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('The subject lines are not out yet.', style: pw.TextStyle(fontSize: 10, color: muted))),
        if (parts.isNotEmpty) ...[
          pw.SizedBox(height: 14),
          pw.Text('HOW THE MARKS WERE WORKED OUT', style: pw.TextStyle(fontSize: 8, color: muted, letterSpacing: 0.6)),
          pw.SizedBox(height: 4),
          pw.TableHelper.fromTextArray(
            headers: const ['Subject', 'Parts'],
            data: [for (final p in parts) [_latin(p.subject), _latin(p.lines.join('\n'))]],
            border: pw.TableBorder(horizontalInside: pw.BorderSide(color: line), bottom: pw.BorderSide(color: line)),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: muted),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF5F6F8)),
            cellStyle: pw.TextStyle(fontSize: 9, color: ink),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            columnWidths: {0: const pw.FlexColumnWidth(2), 1: const pw.FlexColumnWidth(7)},
            cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerLeft},
            headerAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerLeft},
          ),
        ],
        pw.SizedBox(height: 18),
        if ((r.comment ?? '').isNotEmpty) ...[
          pw.Text(_latin(classTeacher == null ? 'CLASS TEACHER' : 'CLASS TEACHER  ·  ${classTeacher.toUpperCase()}'), style: pw.TextStyle(fontSize: 8, color: muted, letterSpacing: 0.6)),
          pw.SizedBox(height: 4),
          pw.Text(_latin(r.comment!), style: pw.TextStyle(fontSize: 10.5, color: ink)),
          pw.SizedBox(height: 12),
        ],
        if ((r.remark ?? '').isNotEmpty) ...[
          pw.Text('HEAD TEACHER', style: pw.TextStyle(fontSize: 8, color: muted, letterSpacing: 0.6)),
          pw.SizedBox(height: 4),
          pw.Text(_latin(r.remark!), style: pw.TextStyle(fontSize: 10.5, color: ink)),
        ],
      ],
    ),
  );
  return doc.save();
}

/// Builds the PDF and asks where to save it.
Future<void> saveReportPdf({
  required String school,
  required Kid kid,
  required Report r,
  required List<ReportLine> lines,
  required Attendance att,
  String? classTeacher,
  String? kindName,
  String? intro,
  List<CardPart> parts = const [],
}) async {
  try {
    final bytes = await reportPdf(school: school, kid: kid, r: r, lines: lines, att: att, classTeacher: classTeacher, kindName: kindName, intro: intro, parts: parts);
    final name = '${kid.name}-${r.title}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final path = await FilePicker.platform.saveFile(dialogTitle: 'Save ${kid.first}\'s report card', fileName: '$name.pdf', type: FileType.custom, allowedExtensions: const ['pdf'], bytes: bytes);
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('Report card saved as a PDF.');
  } catch (e) {
    toast('Could not save the PDF: $e', bad: true);
  }
}

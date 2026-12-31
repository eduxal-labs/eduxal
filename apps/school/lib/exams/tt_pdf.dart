// Printing the exam timetable: a PDF made on the device, sideways on A4, with the school's name and the view at the top. A table that has few rows is
// stretched so that the page is filled; one with many goes on to more pages, each with its head row, the rows shared evenly so no page is nearly empty.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// One table to print: its title, a line under it, the columns (name and how much of the width) and the rows.
class PdfTable {
  const PdfTable({required this.title, this.subtitle = '', required this.columns, required this.widths, required this.rows, this.bold = const {0}, this.breakOn});
  final String title;
  final String subtitle;
  final List<String> columns;
  final List<double> widths;
  final List<List<String>> rows;

  /// Columns whose words are bold (the date, the time).
  final Set<int> bold;

  /// A column whose change starts a new page when the table has to be split (a date).
  final int? breakOn;
}

String _latin(String s) => s
    .replaceAll('—', '-')
    .replaceAll('–', '-')
    .replaceAll('’', "'")
    .replaceAll('‘', "'")
    .replaceAll('“', '"')
    .replaceAll('”', '"')
    .replaceAll('…', '...')
    .replaceAll('·', '-')
    .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

/// Pages of a table: how many rows each takes. A table that fits is one page; a larger one is cut into equal parts.
List<int> pageSizes(int rows, int perPage) {
  if (rows <= perPage) return [rows];
  final pages = (rows / perPage).ceil();
  final each = (rows / pages).ceil();
  return [for (var i = 0; i < pages; i++) math.min(each, rows - i * each)];
}

Future<Uint8List> examTablesPdf({required String school, required List<PdfTable> tables, PdfPageFormat format = PdfPageFormat.a4, bool useFonts = true, bool compress = true}) async {
  pw.ThemeData? theme;
  var unicode = false;
  if (useFonts) {
    try {
      final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
      final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
      theme = pw.ThemeData.withFont(base: base, bold: bold);
      unicode = true;
    } catch (_) {
      unicode = false;
    }
  }
  String t(String s) => unicode ? s.replaceAll(RegExp(r'[\u{10000}-\u{10FFFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true), '') : _latin(s);
  final doc = pw.Document(theme: theme, title: t('$school - exam timetable'), author: t(school), creator: 'Eduxal', compress: compress);
  final page = format.landscape;
  final margin = 28.0;
  final line = PdfColor.fromInt(0xFF6B7088), muted = PdfColor.fromInt(0xFF4A4F63);
  for (final table in tables) {
    if (table.columns.isEmpty) continue;
    final usable = page.width - 2 * margin;
    final total = table.widths.fold<double>(0, (a, b) => a + b);
    final colW = [for (final w in table.widths) usable * w / total];
    final font = math.min(10.0, math.max(6.0, usable / (table.columns.length * 11)));
    final headH = font * 2.6;
    final minRow = font * 2.5;
    const top = 58.0;
    final avail = page.height - 2 * margin - top - headH - 12;
    final perPage = math.max(1, (avail / minRow).floor());
    final sizes = pageSizes(table.rows.length, perPage);
    var at = 0;
    for (var pi = 0; pi < math.max(1, sizes.length); pi++) {
      final n = table.rows.isEmpty ? 0 : sizes[pi];
      final rows = table.rows.sublist(at, at + n);
      at += n;
      final rowH = n == 0 ? minRow : math.min(math.max(minRow, avail / n), font * 5.5);
      doc.addPage(
        pw.Page(
          pageFormat: page,
          margin: pw.EdgeInsets.all(margin),
          build: (c) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(child: pw.Text(t(table.title), style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold))),
                  pw.Text(t(school), style: pw.TextStyle(fontSize: 10, color: muted)),
                ],
              ),
              pw.SizedBox(height: 3),
              if (table.subtitle.isNotEmpty) pw.Text(t(table.subtitle), style: pw.TextStyle(fontSize: 10.5, color: muted)),
              pw.SizedBox(height: 10),
              pw.Container(
                height: headH,
                decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFE9EBF0), border: pw.Border.all(color: line, width: 0.6)),
                child: pw.Row(
                  children: [
                    for (var i = 0; i < table.columns.length; i++)
                      pw.Container(width: colW[i], padding: const pw.EdgeInsets.symmetric(horizontal: 5), alignment: pw.Alignment.centerLeft, child: pw.Text(t(table.columns[i]), style: pw.TextStyle(fontSize: font, fontWeight: pw.FontWeight.bold))),
                  ],
                ),
              ),
              for (final r in rows)
                pw.Container(
                  height: rowH,
                  decoration: pw.BoxDecoration(border: pw.Border(left: pw.BorderSide(color: line, width: 0.6), right: pw.BorderSide(color: line, width: 0.6), bottom: pw.BorderSide(color: line, width: 0.4))),
                  child: pw.Row(
                    children: [
                      for (var i = 0; i < table.columns.length; i++)
                        pw.Container(
                          width: colW[i],
                          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          alignment: pw.Alignment.centerLeft,
                          child: pw.Text(t(i < r.length ? r[i] : ''), maxLines: 3, style: pw.TextStyle(fontSize: font, fontWeight: table.bold.contains(i) ? pw.FontWeight.bold : pw.FontWeight.normal)),
                        ),
                    ],
                  ),
                ),
              if (table.rows.isEmpty) pw.Padding(padding: const pw.EdgeInsets.only(top: 12), child: pw.Text('Nothing to show.', style: pw.TextStyle(fontSize: font, color: muted))),
              pw.Spacer(),
              pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('Page ${pi + 1} of ${math.max(1, sizes.length)}', style: pw.TextStyle(fontSize: 8, color: muted))),
            ],
          ),
        ),
      );
    }
  }
  return doc.save();
}

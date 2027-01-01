// The merit list as a PDF (landscape, the page filled, the head and the column heads repeated on every page, page numbers) and as a file for a
// spreadsheet. Both are made from the same MeritList and MeritView as the page, so what is printed is what was seen.

import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../analytics/cohort.dart';
import '../../analytics/merit.dart';
import '../../analytics/model.dart';
import '../../analytics/pdf.dart' show pdfGradeChip, pdfTheme;
import '../../screens/fin_pdf.dart' as fin show xlsxOf;

final _ink = PdfColor.fromInt(0xFF141A4A);
final _muted = PdfColor.fromInt(0xFF5B6075);
final _line = PdfColor.fromInt(0xFFD5D9E0);
final _zebra = PdfColor.fromInt(0xFFF4F6F9);
final _head = PdfColor.fromInt(0xFFE8EBEF);
final _orange = PdfColor.fromInt(0xFFB35400);
final _teal = PdfColor.fromInt(0xFF00695C);

String _t(String s) => s.replaceAll('−', '-').replaceAll('—', '-').replaceAll('–', '-').replaceAll('·', '.');

/// What the printed page says about itself.
class MeritPrint {
  const MeritPrint({required this.school, this.logo, required this.exam, required this.grade, this.cls, required this.list, required this.view, required this.cohort, this.grades = false, this.mean = false});
  final String school;
  final Uint8List? logo;
  final String exam;
  final String grade;

  /// The class, or null for the whole grade (a column with each student's class is then written).
  final String? cls;
  final MeritList list;
  final MeritView view;
  final Cohort cohort;
  final bool grades;
  final bool mean;
}

/// The PDF of the list, in the order of [MeritPrint.view] (without a search or a filter: what is printed is the whole list).
Future<Uint8List> meritPdf(MeritPrint p) async {
  final l = p.list, lines = p.view.lines;
  final showPos = l.whole && l.ranks;
  final classes = p.cls == null;
  final showMean = l.whole && (p.mean || !l.comparable);
  final doc = pw.Document(theme: await pdfTheme(), title: '${p.exam} ${p.grade} merit list', author: p.school, creator: 'Eduxal');
  const pageW = 842.0 - 2 * 26;
  // the columns: fixed ones, then the subjects share what is left
  const posW = 24.0, admW = 40.0, classW = 44.0;
  final totW = l.comparable ? 34.0 : 44.0;
  const meanW = 32.0, gradeW = 30.0;
  final nSub = l.cols.length;
  final fixed = (showPos ? posW : 0) + admW + (classes ? classW : 0) + (l.whole ? totW + gradeW : 0) + (showMean ? meanW : 0);
  var nameW = 128.0;
  var subW = nSub == 0 ? 0.0 : (pageW - fixed - nameW) / nSub;
  if (subW < 30 && nSub > 0) {
    nameW = 100;
    subW = (pageW - fixed - nameW) / nSub;
  }
  if (nSub > 0 && subW > 44) {
    // few subjects: the name takes the room that is left over, up to a point
    nameW = (pageW - fixed - 44.0 * nSub).clamp(128.0, 220.0);
    subW = (pageW - fixed - nameW) / nSub;
  }
  final font = subW >= 34 || nSub == 0 ? 9.0 : (subW >= 29 ? 8.0 : 7.0);
  final gradeSize = font - 1.5;

  pw.Widget cellBox(pw.Widget child, {pw.Alignment align = pw.Alignment.center, PdfColor? fill}) => pw.Container(
    alignment: align,
    padding: const pw.EdgeInsets.symmetric(horizontal: 2.5, vertical: 2.6),
    color: fill,
    child: child,
  );
  pw.Widget text(String s, {bool bold = false, PdfColor? color, double? size, pw.TextAlign align = pw.TextAlign.center}) =>
      pw.Text(_t(s), textAlign: align, maxLines: 1, style: pw.TextStyle(fontSize: size ?? font, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color ?? _ink));

  final widths = <int, pw.TableColumnWidth>{};
  var ci = 0;
  if (showPos) widths[ci++] = const pw.FixedColumnWidth(posW);
  widths[ci++] = pw.FixedColumnWidth(nameW);
  widths[ci++] = const pw.FixedColumnWidth(admW);
  if (classes) widths[ci++] = const pw.FixedColumnWidth(classW);
  for (var i = 0; i < nSub; i++) {
    widths[ci++] = pw.FixedColumnWidth(subW);
  }
  if (l.whole) widths[ci++] = pw.FixedColumnWidth(totW);
  if (showMean) widths[ci++] = const pw.FixedColumnWidth(meanW);
  if (l.whole) widths[ci++] = const pw.FixedColumnWidth(gradeW);

  pw.Widget headCell(String s, {String? sub, pw.Alignment align = pw.Alignment.center}) => cellBox(
    pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: align == pw.Alignment.centerLeft ? pw.CrossAxisAlignment.start : pw.CrossAxisAlignment.center,
      children: [
        text(s, bold: true, size: font - 0.5, align: align == pw.Alignment.centerLeft ? pw.TextAlign.left : pw.TextAlign.center),
        if (sub != null && sub.isNotEmpty) text(sub, color: _muted, size: font - 2),
      ],
    ),
    align: align,
    fill: _head,
  );

  final head = pw.TableRow(
    repeat: true,
    verticalAlignment: pw.TableCellVerticalAlignment.full,
    children: [
      if (showPos) headCell('Pos'),
      headCell('Student', align: pw.Alignment.centerLeft),
      headCell('Adm no', align: pw.Alignment.centerLeft),
      if (classes) headCell('Class', align: pw.Alignment.centerLeft),
      for (final c in l.cols) headCell(c.code, sub: c.percent ? '%' : '/${c.outOf}'),
      if (l.whole) headCell('Total', sub: l.comparable && l.possible != null ? '/${meritNumber(l.possible)}' : ''),
      if (showMean) headCell('Mean', sub: '%'),
      if (l.whole) headCell('Grade'),
    ],
  );

  pw.Widget markCell(MeritCell c, String subject) {
    switch (c.state) {
      case CellState.none:
        return cellBox(pw.SizedBox());
      case CellState.absent:
        return cellBox(text('AB', bold: true, color: _orange));
      case CellState.missing:
        return cellBox(text('-', color: _muted));
      case CellState.mark:
        final s = '${meritNumber(c.value)}${c.partial ? '*' : ''}';
        if (!p.grades || c.label == null) return cellBox(text(s));
        return cellBox(pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [text(s), pw.SizedBox(height: 1.5), pdfGradeChip(c.label!, l.g.scale.swatchByLabel(c.label, subject), size: gradeSize, bold: false)]));
    }
  }

  final rows = <pw.TableRow>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i], r = line.row;
    final fill = i.isOdd ? _zebra : null;
    rows.add(
      pw.TableRow(
        decoration: fill == null ? null : pw.BoxDecoration(color: fill),
        children: [
          if (showPos) cellBox(text(line.position == null ? '' : '${line.position}', bold: true)),
          cellBox(text(r.student.name, bold: true, align: pw.TextAlign.left), align: pw.Alignment.centerLeft),
          cellBox(text('${r.student.number}', color: _muted, align: pw.TextAlign.left), align: pw.Alignment.centerLeft),
          if (classes) cellBox(text(r.className, color: _muted, align: pw.TextAlign.left), align: pw.Alignment.centerLeft),
          for (final c in l.cols) markCell(r.cells[c.id] ?? MeritCell.empty, c.id),
          if (l.whole)
            cellBox(l.comparable || r.total == null
                ? text(r.total == null ? '-' : meritNumber(r.total), bold: true)
                : pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [text(meritNumber(r.total), bold: true), text('/${meritNumber(r.possible)}', color: _muted, size: gradeSize)])),
          if (showMean) cellBox(text(r.mean == null ? '-' : (r.mean! / 100).toStringAsFixed(1))),
          if (l.whole) cellBox(r.grade == null ? text('-', bold: true) : pdfGradeChip(r.grade!, l.g.scale.swatchByLabel(r.grade), size: gradeSize + 1)),
        ],
      ),
    );
  }
  // the mean of each subject over the list
  final mean = pw.TableRow(
    decoration: pw.BoxDecoration(color: _head),
    children: [
      if (showPos) cellBox(pw.SizedBox()),
      cellBox(text('Mean of the list', bold: true, align: pw.TextAlign.left), align: pw.Alignment.centerLeft),
      cellBox(pw.SizedBox()),
      if (classes) cellBox(pw.SizedBox()),
      for (final c in l.cols) cellBox(text(meritNumber(meritColumnMean(l, p.view, c)), bold: true)),
      if (l.whole) cellBox(pw.SizedBox()),
      if (showMean) cellBox(pw.SizedBox()),
      if (l.whole) cellBox(pw.SizedBox()),
    ],
  );

  final who = p.cls == null ? p.grade : '${p.grade} - ${p.cls}';
  final now = DateFormat('d MMM y').format(DateTime.now());
  pw.Widget pageHead(pw.Context c) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (p.logo != null) pw.Container(width: 30, height: 30, margin: const pw.EdgeInsets.only(right: 10), child: pw.Image(pw.MemoryImage(p.logo!), fit: pw.BoxFit.contain)),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(_t(p.school), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _teal)),
              pw.Text(_t('${p.exam}: merit list of $who'), style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _ink)),
              pw.Text(_t(p.view.said), style: pw.TextStyle(fontSize: 8.5, color: _muted)),
            ],
          ),
        ),
        pw.Text(now, style: pw.TextStyle(fontSize: 8.5, color: _muted)),
      ],
    ),
  );

  pw.Widget pageFoot(pw.Context c) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 6),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(_t('${p.school} - ${p.exam} - $who'), style: pw.TextStyle(fontSize: 7.5, color: _muted)),
        pw.Text('Page ${c.pageNumber} of ${c.pagesCount}', style: pw.TextStyle(fontSize: 8, color: _muted)),
      ],
    ),
  );

  // small figures at the end
  final co = p.cohort;
  final best = bestOf(l);
  pw.Widget tile(String label, String value) => pw.Container(
    margin: const pw.EdgeInsets.only(right: 8),
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: pw.BoxDecoration(border: pw.Border.all(color: _line), borderRadius: pw.BorderRadius.circular(6)),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(_t(value), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _ink)),
      pw.Text(label, style: pw.TextStyle(fontSize: 8, color: _muted)),
    ]),
  );
  final figures = l.whole
      ? pw.Wrap(
          runSpacing: 6,
          children: [
            tile('Students', '${co.students.length}'),
            tile('Sat', '${co.sat}'),
            tile('Mean', co.stat.n == 0 ? '-' : pc(co.stat.mean, digits: 1)),
            tile('Mean grade', co.meanBand?.label ?? '-'),
            tile('Passed', co.passRate == null ? '-' : '${(co.passRate! * 100).round()}%'),
            if (best != null) tile('Best', '${best.student.name}${l.comparable ? ', ${meritNumber(best.total)}' : ''}'),
          ],
        )
      : pw.SizedBox();
  final codes = [for (final c in l.cols) '${c.code} ${c.name}'].join('   ');

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.fromLTRB(26, 22, 26, 22),
      header: pageHead,
      footer: pageFoot,
      build: (c) => [
        if (lines.isEmpty)
          pw.Padding(padding: const pw.EdgeInsets.only(top: 20), child: pw.Text('No students.', style: pw.TextStyle(fontSize: 11, color: _muted)))
        else
          pw.Table(
            columnWidths: widths,
            border: pw.TableBorder(horizontalInside: pw.BorderSide(color: _line, width: 0.4), bottom: pw.BorderSide(color: _line, width: 0.6), top: pw.BorderSide(color: _line, width: 0.6)),
            children: [head, ...rows, if (l.cols.isNotEmpty) mean],
          ),
        pw.SizedBox(height: 12),
        pw.Wrap(children: [figures]),
        pw.SizedBox(height: 8),
        if (l.totalNote != null) pw.Text(_t(l.totalNote!), style: pw.TextStyle(fontSize: 8, color: _muted)),
        pw.Text('AB absent.  - no mark yet.  * a paper of the subject has no mark yet.  Students with the same score share a position.', style: pw.TextStyle(fontSize: 8, color: _muted)),
        pw.SizedBox(height: 3),
        pw.Text(_t(codes), style: pw.TextStyle(fontSize: 8, color: _muted)),
      ],
    ),
  );
  return doc.save();
}

/// The list as a spreadsheet file (.xlsx): the same rows and order as the page.
Uint8List meritFile(MeritList list, MeritView view, {required bool classes}) {
  final t = meritTable(list, view, classes: classes);
  return fin.xlsxOf('Merit list', t.heads, t.rows);
}

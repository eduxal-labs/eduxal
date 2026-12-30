// Printing a timetable: a PDF made on the device (so it works offline), sideways on A4 or A3, with the school's name, the term and the view at the
// top. The times and the days are bold. In colour each lesson has its soft gradient; plain is black on white with clear borders, so it reads as well
// from a black-and-white printer. The table is made to fit the page: a view with more rows than fit goes on to further pages, each with its head row.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../screens/office_a_common.dart' show hm;
import '../ui/kit.dart';
import 'tt_data.dart';
import 'tt_grid.dart' show cellLines;
import 'tt_views.dart';

/// One printed section: a table on its own page (or pages).
class TtSection {
  const TtSection(this.title, this.layout, this.kind);
  final String title;
  final TtLayout layout;
  final TtViewKind kind;
}

/// Bold words. The app's fonts are variable ones, and a PDF draws those at their lightest, so the strokes of the letters are drawn too.
class _Bold extends pw.SingleChildWidget {
  _Bold(pw.Text text) : _size = text.text.style?.fontSize ?? 10, super(child: text);
  final double _size;

  @override
  void paint(pw.Context context) {
    super.paint(context);
    if (!_unicode) return paintChild(context);
    context.canvas
      ..saveContext()
      ..setStrokeColor(PdfColors.black)
      ..setLineWidth(_size * 0.05);
    paintChild(context);
    context.canvas.restoreContext();
  }
}

bool _unicode = false;
PdfTextRenderingMode? get _strokes => _unicode ? PdfTextRenderingMode.fillAndStroke : null;
String _latin(String s) => _unicode
    ? s.replaceAll(RegExp(r'[\u{10000}-\u{10FFFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true), '')
    : s
          .replaceAll('—', '-')
          .replaceAll('–', '-')
          .replaceAll('’', "'")
          .replaceAll('‘', "'")
          .replaceAll('“', '"')
          .replaceAll('”', '"')
          .replaceAll('…', '...')
          .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

PdfColor _pdf(Color c) => PdfColor(c.r, c.g, c.b);

/// The PDF of these sections. [useFonts] false keeps the built-in fonts (the tests read the words from them).
Future<Uint8List> timetablePdf(
  TtBook book, {
  required String school,
  required List<TtSection> sections,
  required bool colour,
  PdfPageFormat format = PdfPageFormat.a4,
  bool useFonts = true,
  bool compress = true,
}) async {
  pw.ThemeData? theme;
  _unicode = false;
  if (useFonts) {
    try {
      final base = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/Inter.ttf'));
      final bold = pw.Font.ttf(await rootBundle.load('packages/eduxal_core/fonts/PlusJakartaSans.ttf'));
      theme = pw.ThemeData.withFont(base: base, bold: bold);
      _unicode = true;
    } catch (_) {
      _unicode = false;
    }
  }
  final doc = pw.Document(theme: theme, title: _latin('$school - ${book.name}'), author: _latin(school), creator: 'Eduxal', compress: compress);
  final page = format.landscape;
  final margin = format.width > 1000 ? 30.0 : 22.0;
  final ink = PdfColors.black;
  final muted = PdfColor.fromInt(0xFF4A4F63);
  final line = PdfColor.fromInt(0xFF6B7088);
  for (final sec in sections) {
    final lay = sec.layout;
    if (lay.cols.isEmpty) continue;
    final usableW = page.width - 2 * margin;
    final leftW = lay.leftWidths.fold<double>(0, (a, b) => a + b) * 0.62;
    final colW = (usableW - leftW) / lay.cols.length;
    final font = math.min(8.5, math.max(4.8, colW / 9.5));
    final headH = font * 4.2;
    final minRow = math.max(font * 3.9, 15.0);
    final top = 62.0;
    final avail = page.height - 2 * margin - top - headH - 14;
    final perPage = math.max(1, (avail / minRow).floor());
    // pages: whole days where they fit, else as many rows as fit
    final pages = <List<TtRow>>[];
    var current = <TtRow>[];
    final byDay = <List<TtRow>>[];
    for (final r in lay.rows) {
      if (r.firstOfDay || byDay.isEmpty) byDay.add([]);
      byDay.last.add(r);
    }
    // a view that fits whole stays on one page; a larger one breaks between days
    if (lay.rows.length <= perPage) {
      pages.add(lay.rows);
    } else {
      for (final d in byDay) {
        if (d.length > perPage) {
          if (current.isNotEmpty) pages.add(current);
          current = [];
          for (var i = 0; i < d.length; i += perPage) {
            pages.add(d.sublist(i, math.min(d.length, i + perPage)));
          }
          continue;
        }
        if (current.length + d.length > perPage) {
          pages.add(current);
          current = [];
        }
        current.addAll(d);
      }
      if (current.isNotEmpty) pages.add(current);
    }
    for (var pi = 0; pi < pages.length; pi++) {
      final rows = pages[pi];
      final rowH = math.min(math.max(minRow, avail / rows.length), font * 7.5);
      doc.addPage(
        pw.Page(
          pageFormat: page,
          margin: pw.EdgeInsets.all(margin),
          build: (c) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _Bold(pw.Text(
                _latin(school),
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: muted),
              )),
              pw.SizedBox(height: 2),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: _Bold(pw.Text(
                      _latin(sec.title),
                      style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: ink),
                    )),
                  ),
                  pw.Text(
                    _latin([if (book.termName != null) book.termName!, book.name, if (pages.length > 1) 'page ${pi + 1} of ${pages.length}'].join('  ·  ')),
                    style: pw.TextStyle(fontSize: 9, color: muted),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              // the head row: the heads of the left columns, then the times
              pw.Container(
                height: headH,
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFE9EAEE),
                  border: pw.Border.all(color: line, width: 0.6),
                ),
                child: pw.Row(
                  children: [
                    for (var i = 0; i < lay.leftTitles.length; i++)
                      pw.Container(
                        width: lay.leftWidths[i] * 0.62,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 3),
                        alignment: pw.Alignment.centerLeft,
                        decoration: pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: line, width: 0.4)),
                        ),
                        child: _Bold(pw.Text(
                          _latin(lay.leftTitles[i]),
                          style: pw.TextStyle(fontSize: font, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: ink),
                        )),
                      ),
                    for (final col in lay.cols)
                      pw.Container(
                        width: colW,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 2),
                        alignment: pw.Alignment.center,
                        decoration: pw.BoxDecoration(
                          border: pw.Border(left: pw.BorderSide(color: line, width: 0.4)),
                        ),
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            _Bold(pw.Text(
                              hm(col.starts),
                              style: pw.TextStyle(fontSize: font, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: ink),
                            )),
                            _Bold(pw.Text(
                              hm(col.ends),
                              style: pw.TextStyle(fontSize: font, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: ink),
                            )),
                            if (!col.lesson && col.name != null)
                              pw.Text(
                                _latin(col.name!),
                                style: pw.TextStyle(fontSize: font * 0.85, color: muted),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              for (final r in rows) _row(book, r, lay, sec.kind, colour, colW, rowH, font, ink, muted, line),
            ],
          ),
        ),
      );
    }
  }
  if (doc.document.pdfPageList.pages.isEmpty) {
    doc.addPage(
      pw.Page(
        pageFormat: page,
        build: (c) => pw.Center(child: pw.Text('No lessons to print.')),
      ),
    );
  }
  return doc.save();
}

pw.Widget _row(
  TtBook b,
  TtRow r,
  TtLayout lay,
  TtViewKind kind,
  bool colour,
  double colW,
  double rowH,
  double font,
  PdfColor ink,
  PdfColor muted,
  PdfColor line,
) {
  final cols = lay.cols;
  final sorted = [...r.lessons]..sort((a, c) => a.starts.compareTo(c.starts));
  final laneEnd = <int>[];
  final lanes = <int>[];
  for (final l in sorted) {
    var lane = laneEnd.indexWhere((e) => e <= l.starts);
    if (lane < 0) {
      laneEnd.add(l.ends);
      lane = laneEnd.length - 1;
    } else {
      laneEnd[lane] = l.ends;
    }
    lanes.add(lane);
  }
  final n = math.max(1, laneEnd.length);
  final leftW = lay.leftWidths.fold<double>(0, (a, c) => a + c) * 0.62;
  final cells = <pw.Widget>[];
  for (var i = 0; i < sorted.length; i++) {
    final l = sorted[i];
    final span = columnsOf(cols, l);
    if (span == null) continue;
    final first = span.$1, last = span.$2;
    final lines = cellLines(b, l, kind);
    final h = rowH / n;
    final gradient = colour ? _gradient(b, l) : null;
    cells.add(
      pw.Positioned(
        left: leftW + first * colW + 0.8,
        top: lanes[i] * h + 0.8,
        child: pw.Container(
          width: (last - first + 1) * colW - 1.6,
          height: h - 1.6,
          padding: const pw.EdgeInsets.symmetric(horizontal: 2.5, vertical: 1.5),
          decoration: pw.BoxDecoration(
            color: colour ? null : PdfColors.white,
            gradient: gradient,
            borderRadius: pw.BorderRadius.circular(2.5),
            border: pw.Border.all(color: colour ? line : PdfColors.black, width: l.isJoint ? 1.1 : 0.55),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              _Bold(pw.Text(
                _latin(lines[0]),
                maxLines: 2,
                style: pw.TextStyle(fontSize: font, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: ink),
              )),
              if (lines.length > 1 && lines[1].isNotEmpty)
                pw.Text(
                  _latin(lines[1]),
                  maxLines: n > 1 ? 1 : 2,
                  style: pw.TextStyle(fontSize: font * 0.88, color: ink),
                ),
              if (lines.length > 2 && lines[2].isNotEmpty && n == 1 && rowH > font * 4.6)
                pw.Text(
                  _latin(lines[2]),
                  maxLines: 1,
                  style: pw.TextStyle(fontSize: font * 0.8, color: muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
  return pw.Container(
    height: rowH,
    decoration: pw.BoxDecoration(
      border: pw.Border(
        left: pw.BorderSide(color: line, width: 0.6),
        right: pw.BorderSide(color: line, width: 0.6),
        bottom: pw.BorderSide(color: line, width: 0.4),
        top: r.firstOfDay ? pw.BorderSide(color: PdfColors.black, width: 1.0) : pw.BorderSide.none,
      ),
    ),
    child: pw.Stack(
      children: [
        // the break columns shaded, the left labels
        pw.Row(
          children: [
            for (var i = 0; i < r.labels.length; i++)
              pw.Container(
                width: lay.leftWidths[i] * 0.62,
                height: rowH,
                padding: const pw.EdgeInsets.symmetric(horizontal: 3),
                alignment: pw.Alignment.centerLeft,
                decoration: pw.BoxDecoration(
                  border: pw.Border(right: pw.BorderSide(color: line, width: 0.4)),
                ),
                child: _Bold(pw.Text(
                  _latin(r.labels[i]),
                  maxLines: 2,
                  style: pw.TextStyle(fontSize: font, fontWeight: pw.FontWeight.bold, renderingMode: _strokes, color: i == 1 && r.labels.length == 3 ? muted : ink),
                )),
              ),
            for (final col in cols)
              pw.Container(
                width: colW,
                height: rowH,
                decoration: pw.BoxDecoration(
                  color: (!col.lesson || (r.has != null && !r.has!.contains((col.starts, col.ends)))) ? PdfColor.fromInt(0xFFE4E5EA) : null,
                  border: pw.Border(left: pw.BorderSide(color: line, width: 0.3)),
                ),
              ),
          ],
        ),
        ...cells,
      ],
    ),
  );
}

pw.LinearGradient _gradient(TtBook b, TtLesson l) {
  final colours = <int>[];
  void add(int? c) {
    if (c != null && !colours.contains(c)) colours.add(c);
  }

  for (final t in l.teachers) {
    add(b.colours.teacher[t]);
  }
  for (final s in l.subjects) {
    add(b.colours.subject[s]);
  }
  for (final s in l.streams) {
    add(b.streams[s]?.colour);
  }
  if (l.joint != null) add(b.colours.joint[l.joint]);
  final amount = l.isJoint ? 0.4 : 0.3;
  final tints = [for (final c in colours.take(9)) _pdf(swatchTint(c, amount))];
  if (tints.length == 1) tints.add(tints.first);
  return pw.LinearGradient(begin: pw.Alignment.topLeft, end: pw.Alignment.bottomRight, colors: tints);
}

/// The sections to print for what the person chose.
List<TtSection> sectionsToPrint(TtBook b, {required TtViewKind kind, String? grade, String? teacher, String? subject, bool all = false}) {
  switch (kind) {
    case TtViewKind.full:
      return [TtSection('Full timetable', fullLayout(b), kind)];
    case TtViewKind.grades:
      final gs = all
          ? b.grades
          : [
              for (final g in b.grades)
                if (g.id == grade) g,
            ];
      return [for (final g in gs) TtSection(g.name, gradeLayout(b, g.id), kind)];
    case TtViewKind.teacher:
      final ts = all ? b.teachersWithLessons : [?teacher];
      return [for (final t in ts) TtSection(b.teacherName(t), teacherLayout(b, t), kind)];
    case TtViewKind.subject:
      return [if (subject != null) TtSection(b.subjectName(subject), subjectLayout(b, subject), kind)];
  }
}

/// Asks what to print (Colour or Plain, the paper, and for Grades and Teacher whether to print them all), then makes the PDF and asks where to keep it.
Future<void> printTimetable(
  BuildContext context,
  TtBook book, {
  required TtViewKind kind,
  String? grade,
  String? teacher,
  String? subject,
  required List<int> days,
  required String school,
  required bool whole,

  /// What to print instead of the view's own sections (a student's week).
  List<TtSection>? sections,
}) async {
  var colour = true, a3 = false, all = false;
  final go = await openSheet<bool>(
    context,
    title: 'Print',
    action: 'Make the PDF',
    onAction: (c) async => true,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Colour or plain?',
              style: Ex.text(size: 13.5, weight: FontWeight.w700, color: kMuted),
            ),
            const SizedBox(height: 8),
            Segments<bool>(items: const [(true, 'Colour'), (false, 'Plain')], value: colour, onChanged: (v) => set(() => colour = v)),
            const SizedBox(height: 16),
            Text(
              'Paper',
              style: Ex.text(size: 13.5, weight: FontWeight.w700, color: kMuted),
            ),
            const SizedBox(height: 8),
            Segments<bool>(items: const [(false, 'A4 sideways'), (true, 'A3 sideways')], value: a3, onChanged: (v) => set(() => a3 = v)),
            if (kind == TtViewKind.grades && book.grades.length > 1) ...[
              const SizedBox(height: 16),
              Segments<bool>(
                items: const [(false, 'This grade'), (true, 'All grades, each on its own page')],
                value: all,
                onChanged: (v) => set(() => all = v),
              ),
            ],
            if (kind == TtViewKind.teacher && whole && book.teachersWithLessons.length > 1) ...[
              const SizedBox(height: 16),
              Segments<bool>(
                items: const [(false, 'This teacher'), (true, 'All teachers, each on its own page')],
                value: all,
                onChanged: (v) => set(() => all = v),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (go != true || !context.mounted) return;
  try {
    final bytes = await timetablePdf(
      book,
      school: school,
      sections: sections ?? sectionsToPrint(book, kind: kind, grade: grade, teacher: teacher, subject: subject, all: all),
      colour: colour,
      format: a3 ? PdfPageFormat.a3 : PdfPageFormat.a4,
    );
    final name = '${book.name}-${kind.name}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save the timetable',
      fileName: '$name.pdf',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      bytes: bytes,
    );
    if (path == null) return;
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) await f.writeAsBytes(bytes);
    done('Timetable saved as a PDF.');
  } catch (e) {
    toast('Could not save the PDF: $e', bad: true);
  }
}
